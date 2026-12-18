"""The fixed cast's Tripo models (docs/cast.md) made into test characters: the cast pipeline test (docs/npc-prompts.md
section 8, asset-pipeline Part A). Not final art: the generated texture is kept, nothing is repainted.

  blender -b --factory-startup --python tools/blender/cast_character.py -- c01_hana [c02_kenta ...]

For each id it reads art_source/characters/<id>/raw/<id>_raw.glb and:
  1. reports what came out of Tripo (triangles, height, heads tall, pose, materials, texture sizes, islands, holes);
  2. cleans it up: merges the split seams, keeps the colour texture only (1024 px), reduces it to the budget, flattens
     painted features off the face (where CAST says so), feet on the ground at the origin, facing -Y;
  3. measures its joints (slicing the mesh: shoulders, wrists, neck, hips, feet) and lays our shared skeleton (KayKit's
     Rig_Medium, the one every character uses) along them (built where the skeleton's poses are written, its hips at
     the skeleton's hips); weights it automatically (bone heat) and gives it our animations (idle, walk, sit, wave,
     and the cast test's look at the stall and buy); then the whole character goes back to the size Tripo made it;
  4. lays the layered painted face (FaceLayers__face_layers_cast) on the bare skin of the face, found by colour;
  5. checks the weights: how far any edge stretches in each pose, where the feet go while walking (sliding, sinking),
     and the walking speed that keeps them planted;
then exports assets/models/characters/<id>/char_customer_<id>.glb and writes the numbers to
docs/screenshots/cast_test/data/<id>.json (read by the cast test scene) with a picture of the fitted skeleton.
"""
import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import market_kit as k  # noqa: E402
import hibi_body as hb  # noqa: E402

U = hb.U
RAW = "art_source/characters/{id}/raw/{id}_raw.glb"
OUT = "assets/models/characters/{id}/char_{kind}_{id}.glb"  # (asset-pipeline 6.6: char_<type>_<id>.glb)
KINDS = {"c": "customer", "s": "seller", "f": "farmer", "x": "special", "y": "spirit", "h": "helper", "a": "animal",
         "e": "event"}  # (D1109: the market events' thieves, guards and giants)
DATA = "docs/screenshots/cast_test/data"
WORK = "art_source/characters/{id}/work"  # cleaned texture and the fitted-skeleton pictures (outside Godot: .gdignore)
FACE_ATLAS = "face_{id}"  # each character its own painted face (tools/paint/paint_cards.py CAST_FACES)
FACE_PNG = "assets/models/characters/{id}/face_{id}.png"  # (docs/faces.md: next to the model)
CHARACTER_DATA = "data/characters/{id}.tres"  # CastCharacterData, read by the game
TEXTURE_SIZE = 1024  # (D195: back from 2048, the owner found the game too heavy)

# Proportion classes (docs/cast.md): heads tall and the height in the game (the owner, 7 Dec: scale each character to
# its class height; on 6 Dec it was "keep the original size").
CLASSES = {"small_child": (3.5, 0.85), "child": (3.8, 1.0), "teen": (4.0, 1.2), "adult": (4.25, 1.35),
           "big_adult": (4.25, 1.45), "tall": (4.5, 1.5), "elder": (4.0, 1.2), "tall_elder": (4.25, 1.3),
           # the helpers and animals (Phase A3: chibi creatures standing on two legs; cast.md gives them no class)
           "helper": (2.0, 0.55), "pet": (2.3, 0.6), "animal": (2.5, 0.85)}
HEAD_LIMIT = 0.15  # the head bone may scale the head by at most this much either way (D43)
NOT_PEOPLE = ("helper", "pet", "animal")
# D194, the owner (10 Dec): "take Hana (the new model) as the standard size; scale each head by the character's height,
# weight and age from cast.md". The new Hana measures exactly her class's 4 heads (crown 0.93 of her height, her
# ribbon left out), so the class table (age and height) stands as written, anchored on her; the build in cast.md's
# "Character:" line nudges it (a heavier, rounder build a fuller head; a thin or wiry one a little smaller). The head
# bone reaches its target whatever the model's own head (no +-15% hold-back, which left heads all sizes: D192's cause).
HANA_HEADS = 3.97  # the new Hana's own heads tall (measured, crown 0.93), against her class's 4.0
HEAD_RANGE = (0.45, 1.8)
BUILD_HEAD = ((r"\b(very big|very sturdy|stocky|round|plump|chubby|jolly|sturdy|broad|big|soft)\b", 1.04),
              (r"\b(thin|wiry|slim|slender|graceful)\b", 0.97))
# D192/D194: "don't worry about triangles, you can increase them to 100,000-500,000": no reduction below the raw
# model, then smoothed by subdivision (before the armature, so the skin follows) at export: two levels for the ~10k
# models, one for the dense new ones (Hana, 50k).
SUBDIVIDE_LEVELS = 0  # (D195: off; D192 made every character ~20 MB)
DENSE_RAW = 25000


def resize_head(body, img, j, s, region, k):
    """D194: the head brought to its class size in the mesh itself, before the skeleton goes on (a head bone scaled to
    half left the hair below the chin, bound to the chest, full size: wings by Kenta's neck, Akane's hair bigger than
    her head). Everything above the chin scales about the chin; hair hanging below it (the hair's colour, out past the
    neck or behind it) scales with it across and down but keeps its depth (so it stays clear of the back and chest);
    the neck blends from the head's scale to none over a short band. Returns how many vertices moved."""
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    uv = body.data.uv_layers.active.data
    col = np.zeros((len(body.data.vertices), 3), dtype=np.float32)
    for loop in body.data.loops:
        u, v = uv[loop.index].uv
        col[loop.vertex_index] = px[min(h - 1, max(0, int(v * h))), min(w - 1, max(0, int(u * w))), :3]
    co = np.array([vv.co for vv in body.data.vertices])
    chin, cx, H = region["chin"], region["cx"], region.get("head_height", 0.3 * s)
    neck = co[(np.abs(co[:, 2] - chin) < 0.02 * s) & (np.abs(co[:, 0] - cx) < 0.05 * s)]
    ny = float(np.median(neck[:, 1])) if len(neck) else 0.0
    nx = float(np.ptp(neck[:, 0]) / 2) if len(neck) else 0.04 * s
    top = (j.get("crown_at") or j["top"]) * s
    crown = (co[:, 2] > top - 0.05 * s) & (co[:, 2] < top + 0.01 * s) & (np.abs(co[:, 0] - cx) < 0.08 * s)
    hair = np.median(col[crown], axis=0) if crown.sum() > 5 else None
    band = 0.06 * H
    torso = j.get("torso_x", j["shoulder_x"]) * s
    t, az, ay, tip = j["arm_thick"] * s, j["arm_z"] * s, j.get("arm_y", 0.0) * s, j["tip"] * s
    arm_top = az + 0.75 * t
    # the arm's depth front to back along it (hair hanging beside it, behind or in front, is still the head's)
    bins = np.linspace(torso, tip, 11)
    inband = np.abs(co[:, 2] - az) < 0.6 * t
    depth = []
    for b0, b1 in zip(bins[:-1], bins[1:]):
        m = inband & (np.abs(co[:, 0]) >= b0) & (np.abs(co[:, 0]) < b1)
        depth.append(1.4 * float(np.median(np.abs(co[m, 1] - ay))) if m.sum() > 8 else 0.6 * t)
    moved = 0
    for i, vv in enumerate(body.data.vertices):
        x, y, z = co[i]
        if abs(x - cx) > 1.05 * torso and z < arm_top:  # (the T-posed arms, level with a chibi's chin: never)
            hairy_here = hair is not None and float(np.abs(col[i] - hair).max()) < 0.12
            kb = int(np.clip(np.searchsorted(bins, abs(x)) - 1, 0, len(depth) - 1))
            outside = abs(y - ay) > max(0.6 * t, depth[kb]) or z < az - 1.2 * t
            if not (hairy_here and outside and abs(x) < 0.7 * tip and z > j["hip_z"] * s):
                continue
        if z >= chin:
            kk, keep_y = k, False
        elif (hair is not None and float(np.abs(col[i] - hair).max()) < 0.12 and z > j["hip_z"] * s
              and (abs(x - cx) > 1.3 * nx or y > ny + 0.02 * s)):
            kk, keep_y = k, True
        elif z > chin - band:
            kk, keep_y = 1.0 + (k - 1.0) * (z - (chin - band)) / band, False
        else:
            continue
        nxv = cx + (x - cx) * kk
        nyv = y if keep_y else ny + (y - ny) * kk
        nzv = chin + (z - chin) * kk
        vv.co = Vector((nxv, nyv, nzv))
        moved += 1
    body.data.update()
    return moved


def class_head_correction(j, crown, heads, build=1.0):
    """The head bone's scale that brings the head to the class's heads tall (anchored on Hana), a fuller head for a
    heavier build: k = chin / ((heads - 1) H), heads divided by the build factor."""
    heads = heads * (HANA_HEADS / 4.0) / build
    head = (crown if crown is not None else j["top"]) - j["neck_z"]
    want = j["neck_z"] / ((heads - 1.0) * head)
    return float(np.clip(want, *HEAD_RANGE)), float(want)


def cast_md():
    """Each character's name, role and proportion class from docs/cast.md."""
    import re
    out, cid = {}, None
    roles = {}
    for line in open("docs/cast.md", encoding="utf-8"):
        m = re.match(r"\| `([a-z]\d\d_[a-z_]+)` \| ([^|]+) \| ([^|]+) \|", line)
        if m:
            roles[m.group(1)] = m.group(3).strip()
        m = re.match(r"### ([a-z]\d\d_[a-z_]+) — ([^(]+?)\s*(?:\((.+)\))?\s*$", line)
        if m:
            cid = m.group(1)
            out[cid] = {"name": m.group(2).strip(), "name_ja": (m.group(3) or "").strip()}
        m = re.search(r"Character: ([^.]*)", line)
        if m and cid and "female" not in out[cid] and "{who}" not in m.group(1):
            out[cid]["female"] = bool(re.search(r"\b(girl|schoolgirl|woman|maiden|lady)\b", m.group(1)))
            build = 1.0  # (D194: the head nudged by the build)
            for pattern, k in BUILD_HEAD:
                if re.search(pattern, m.group(1)):
                    build = k
                    break
            out[cid]["build"] = build
        m = re.search(r"Proportion class: \*\*([a-z_]+)\*\*", line)
        if m and cid:
            out[cid]["class"] = m.group(1)
    for cid, v in out.items():
        v["role"] = roles.get(cid, "")
    return out


# Per character, where the measurement needs help or the model needs care:
#   narrow: the feet this share of the model's own stance apart (the owner, 6 Dec: "for the female, the legs should be
#     closer together"; Tripo stands them legs apart). 1 = as modelled.
#   triangles: the budget (asset-pipeline 6.2: customer 3-6k, child 2.5-5k).
#   flatten: paint the skin colour over eyes Tripo painted on the face ("eyes": only the dark lines in the band of
#     the eyes, so white hair, brows and a beard stay; False, the default: the face is left as Tripo made it, which
#     keeps a fringe its hair colour; the owner, 7 Dec: hair in front of the face had turned skin-coloured).
#   chin / crown: where to look for the chin (refined to the jaw step; with "beard", used as given: the step is the
#     beard's) and the top of the head (a hat or topknot left out), fractions of the model's height, read off
#     docs/screenshots/cast_test/import_sheet.jpg.
#   arms_below: the arms are measured only below this height (fraction of the model): a hat's brim wider than the
#     arms was taken for them (Kaito, 7 Dec).
#   turn: the face-on-the-back check is wrong for this model: do the opposite (Sanzo).
#   keep_eyes: the card's eye line is read from the model's own painted eyes (tried on 7 Dec; it put Hiro's and Tama's
#     eyes under the fringe; kept for later). Painted closed eyes are now painted over with flatten "lines" (only thin
#     dark lines with skin all round, so a fringe strand keeps its colour), and the card paints its own eyes.
#   sleeves: wide hanging sleeves go to the arm bones whole (sleeves_follow_arms).
#   arms_out: every pose holds the arms this far open (1 = a little), so huge sleeves hang as modelled.
#   no_face: no painted face card; the model keeps the face Tripo painted (the owner, 7 Dec: Tetsu).
#   face: the face card's size and height on the bare face (fractions of the face's width; 1, 0 = as measured).
TUNE = {
    "c01_hana": {"narrow": 0.55, "crown": 0.93, "painted_face": True},  # (D194: the new Hana, the standard; her ribbon left out of the head)
    "c02_kenta": {"triangles": 4500},
    "c03_mio": {"narrow": 0.55, "triangles": 4500},
    "c04_fumi": {"waist_shoulder": True, "narrow": 0.55, "flatten": "lines"},
    "c05_genzo": {"chin": 0.63, "beard": True, "face": (0.8, 0.04), "face_on_front": True},  # (on his glasses, the eyes inside the rims)
    "c06_yui": {"narrow": 0.55, "chin": 0.68},  # (a hint: her hair parting reads as the face)
    "c07_sota": {"crown": 0.95},
    "c08_tetsu": {"chin": 0.62, "beard": True, "no_face": True},
    "c09_kaito": {"chin": 0.58, "crown": 0.92, "arms_below": 0.68},  # (a hint below the hat's brim)
    "c10_sakura": {"waist_shoulder": True, "narrow": 0.55, "crown": 0.93},
    "c12_daichi": {"narrow": 0.55},  # (the owner, 7 Dec: his legs closer when walking)
    "c13_akane": {"narrow": 0.55, "hair_locks": True, "cut": [(0.105, 0.22, 0.635, 0.72)]},  # (her paper hair tie)
    "c14_shun": {"chin": 0.72},  # (a hint: his bald scalp is skin too)
    "c15_chiyo": {"waist_shoulder": True, "narrow": 0.55},
    "c16_haru": {"crown": 0.87},
    "c17_kotaro": {"crown": 0.92},
    "c19_midori": {"narrow": 0.55},
    "c20_riku": {"crown": 0.92},
    "c21_emi": {"narrow": 0.55},
    "c22_goro": {"chin": 0.62, "beard": True, "flatten": "lines"},  # (his own brows and beard; painted eyes, mouth)
    # the sellers and farm workers (Phase A1, 7 Dec), from docs/screenshots/cast_a1/import_sheet.jpg
    "s01_okane": {"narrow": 0.55, "chin": 0.69, "flatten": "lines"},
    "s02_momo": {"narrow": 0.55, "chin": 0.69},
    "s03_shizu": {"narrow": 0.55, "face": (1.0, -0.09)},
    "s07_benji": {"arms_below": 0.56},  # (his wide hair was taken for the arms)
    "s08_kiku": {"narrow": 0.55, "chin": 0.7},  # (a hint: her braid down the front fooled the jaw)
    "s09_toshi": {"sleeves": 1.0},  # (his wide sleeves follow the arms)
    "s10_sanzo": {"turn": True},
    "s11_natsu": {"narrow": 0.55, "crown": 0.95, "face": (1.0, -0.09)},  # (her straw hat left out)
    "s12_ishida": {"face_on_front": True, "face": (1.15, -0.1)},  # (modelled spectacles, low on his nose: eyes in them)
    "f01_hiro": {"flatten": "lines"},
    "f02_ume": {"waist_shoulder": True, "narrow": 0.55, "crown": 0.86, "flatten": "lines", "face": (1.15, 0.04)},
    "f03_kazu": {"chin": 0.69, "beard": True, "flatten": "lines"},  # (his own brows and beard; painted eyes, mouth)
    "f04_nana": {"narrow": 0.55},
    "f05_tama": {"narrow": 0.55, "flatten": "lines", "face": (1.15, 0.04)},
    "f06_iwao": {"chin": 0.73, "beard": True, "face": (1.2, 0.03)},
    # the special characters and spirits (Phase A2, 7 Dec), from docs/screenshots/cast_a2/import_sheet.jpg
    "x01_kuroda": {"flatten": "lines"},  # (painted closed eyes and a moustache: eyes painted, the moustache stays)
    "x02_funaki": {"flatten": "lines"},
    "x03_kinzo": {},  # (the automatic facing was right: a "turn" here put him backwards)
    "x06_ferryman": {"hood": True},  # (no face: the hood's inside night-blue, a glow card: faces.md 3c)
    "y01_kitsune_lady": {"narrow": 0.55},
    "y03_tanuki": {"turn": True, "sleeves": 1.0, "arms_out": 1.0, "no_face": True},  # (his coat sleeves folded to the arms; a whole
    # painted face: closed eyes in tanuki patches, nose, blush, mouth)
    "y04_bakeneko": {"narrow": 0.55, "keep_head": True},  # (a shrunk head left skin showing over her side locks)
    "y05_nekomata": {"narrow": 0.55, "chin": 0.63, "face": (1.45, -0.05)},  # (a hint: her hair hangs to mid-face)
    "y06_tsuru": {"narrow": 0.55, "arms_out": 1.0, "sleeves": 1.0, "squeeze": False},  # (her full sleeves follow the arms)  # (her wide feather sleeves hang as modelled)
    "y07_tengu": {"arms_front": True, "wings": True, "reach": (0.375, 0.28)},  # (his wings: out of the arm measure, on the chest)
    "y08_moon_rabbit": {"narrow": 0.55, "chin": 0.52, "skin_any": True},  # (pale skin by white hair: not found alone)
    "y11_kame": {"beard": True, "chin": 0.62, "crown": 0.8, "face": (1.2, 0.22), "no_repaint": True},  # (eyes up under his brows)  # (the straw hat left out: it passed for skin)
    "y13_kappa": {"no_face": True, "keep_head": True, "arm_slope": 0.39},  # (the model's own proportions; arms along their slope)
    "y19_hitotsume": {"chin": 0.66},  # (a hint: his modelled eye fooled the jaw; he measured 8 heads)  # (a whole painted face: dot eyes and a smile)
    "y14_zashiki": {"narrow": 0.55},
    "y15_yuki": {"narrow": 0.55, "chin": 0.7, "no_repaint": True},  # (the skin repaint took her pale hair)  # (a hint: pale skin by white hair)
    "y21_amabie": {"narrow": 0.55, "swim": True},  # (a mermaid: her tail swims instead of walking)
    "y24_nurarihyon": {"prop": ("hand", -0.6, -0.15, 0.13)},  # (his pipe in his hand)
    "y22_ao_oni": {"skin_any": True, "prop": ("back", 0.13, 0.6, 0.1)},  # (his club off the ground, on his back)
    "y10_mujina": {},
    "y12_komainu": {"arms_below": 0.54, "keep_head": True},  # (his mane was taken for the arms; his own proportions)
    "y23_aka_oni": {"skin_any": True, "arms_below": 0.55},  # (his spiky hair was taken for the arms)
    "c23_asa": {"narrow": 0.55, "triangles": 4500, "face": (0.95, -0.05)},  # (the owner, 7 Dec: lower, cuter)
    # the market events (D1109, docs/cast.md section 10): people with a face card, spirits with their own faces
    "e01_guard_a": {"beard": True, "flatten": "lines", "triangles": 6000},
    "e02_guard_b": {"flatten": "lines", "triangles": 6000},
    "e03_pickpocket": {"triangles": 6000},
    "e04_cat_burglar": {"narrow": 0.55, "triangles": 6000},
    "e05_master_thief": {"sleeves": 1.0, "triangles": 6000},
    # D1111 (the owner: "Bake-danuki's rig is a bit special, check it carefully and rerig it better"): his big tail to
    # his left pulled the bounding box 0.12 m off his body and was measured as his left arm; centred on his feet, the
    # tail left out of the arm measure (behind the back), and his joints read off the gridded front and side views
    # (fractions of his height, 1.45 m): short arms hanging down and out (shoulder 0.66 m, paw 0.40 m, slope 0.7),
    # hips 0.22 m, feet 0.2 m apart, the neck under his huge head at 0.78 m
    "e06_tanuki": {"no_face": True, "keep_head": True, "triangles": 6000, "centre_feet": True, "arms_front": True,
                   "walk_speed": 0.26,  # (D1121: his short legs measured 0.18 m/s, under the tests' sane range)
                   # (D1113, the owner: "keep their fat body and the arms need to be correct": the arms from where they
                   # leave his body, ±0.27 m at 0.64 m, down to the paws, ±0.5 m at 0.38 m; feet ±0.2 m)
                   "joints": {"tip": 0.345, "wrist_x": 0.303, "shoulder_x": 0.186, "torso_x": 0.22, "arm_y": -0.034,
                              "arm_thick": 0.05, "arm_slope": -1.13, "arm_z": 0.394, "hip_z": 0.15, "crotch": 0.09,
                              "foot_x": 0.138, "toe_y": -0.11, "neck_z": 0.54, "top": 1.0}},
    "e07_daidarabotchi": {"no_face": True, "keep_head": True, "triangles": 8000},
    "e08_mikoshi_nyudo": {"no_face": True, "keep_head": True, "sleeves": 1.0, "chin": 0.8, "triangles": 8000},  # (his bald scalp passes for skin)
    "e10_ogama": {"no_face": True, "keep_head": True, "triangles": 8000},
    # D1113: his level icy arms from his round body's edge (±0.30 m) to their tips (±0.76 m) at 0.72 m, the head above
    # the collar (0.88 m), legs ±0.16 m (fractions of his 1.45 m)
    "e11_yuki_nyudo": {"no_face": True, "keep_head": True, "triangles": 8000,
                       "joints": {"tip": 0.523, "wrist_x": 0.447, "shoulder_x": 0.206, "torso_x": 0.24, "arm_y": 0.0,
                                  "arm_thick": 0.08, "arm_slope": 0.0, "arm_z": 0.471, "hip_z": 0.24, "crotch": 0.2,
                                  "foot_x": 0.11, "toe_y": -0.04, "neck_z": 0.606, "top": 1.0}},
}
CAST = {cid: dict({"narrow": 1.0, "triangles": 5000, "flatten": False, "face": (1.0, 0.0)}, **v, **TUNE.get(cid, {}))
        for cid, v in cast_md().items() if v.get("class") or TUNE.get(cid, {}).get("class")}  # (the two-legged cast)
# D1112 (the owner: "Yuki, you detected him opposite, his back became his front; for all the new models just detect
# the head and body, nothing else"): every market-event model faces +X as Tripo made it (seen in the raw renders), so
# its facing is given, not guessed from the feet (round snow feet) or the skin colour (snow-white reads as skin)
for _cid in [c for c in CAST if c.startswith("e")]:
    CAST[_cid].setdefault("facing", "+X")
CAST["c01_hana"]["triangles"] = 15000  # (D195: the new Hana model, light enough for the game; D192's 60000 was too heavy)


def out_path(cid):
    return OUT.format(id=cid, kind=KINDS[cid[0]])

# poses for the cast test (Hibi Town's pixels, like hibi_body.hibi_action): looking over the stall, and buying
LOOK_SECONDS, BUY_SECONDS = 0.9, 0.3


def cast_action(name):
    j = hb.hibi_pose(0)

    def arm(side, elbow, hand):
        j[side + "_elbow"], j[side + "_hand"] = elbow, hand
    if name in ("look_a", "look_b"):  # hands held together in front, the head bent over the goods, turning a little
        for side, sg in (("l", -1), ("r", 1)):
            arm(side, (sg * 4.4, 16.0, 2.0), (sg * 1.9, 14.6, 4.6))
        j["head"] = (0.35 if name == "look_a" else -0.35, -0.3, 1.1)
    elif name in ("buy_a", "buy_b"):  # both hands out to take the goods, then a happy little hop holding them
        hop = 1.0 if name == "buy_b" else 0.0
        for side, sg in (("l", -1), ("r", 1)):
            arm(side, (sg * 4.4, 17.4 + hop * 1.6, 3.4), (sg * 2.8, 18.6 + hop * 2.4, 6.6 - hop * 1.2))
        if hop:
            j["shift"] = (0.0, 0.9, 0.0)
            j["head"] = (0.0, 0.3, -0.4)
    elif name in WORK_POSES:
        for side in ("l", "r"):
            arm(side, *WORK_POSES[name][side])
        j["head"] = WORK_POSES[name].get("head", j["head"])
        j["shift"] = WORK_POSES[name].get("shift", j["shift"])
        j["bend"] = WORK_POSES[name].get("bend", 0.0)
    else:
        return ORIGINAL_ACTION(name)
    return j


# The sellers' and farm workers' poses (asset-pipeline 6.5 and the owner's request, 7 Dec: sellers idle behind the
# counter, serve, call out and wave; farm workers loop their work), in Hibi Town's pixels like the others: per arm
# (elbow, hand) as (own right, up, forward) from the old shoulder (3.5, 20.3); "head" (tilt, lift, nod); "bend": the
# spine bent forward (radians); "shift" moves the body.
def _both(elbow, hand):
    return {"r": (elbow, hand), "l": ((-elbow[0], elbow[1], elbow[2]), (-hand[0], hand[1], hand[2]))}


WORK_POSES = {
    # behind the counter: hands resting on it, a slow sway
    "counter_a": _both((4.6, 16.8, 2.0), (2.6, 15.6, 6.0)),
    "counter_b": dict(_both((4.6, 16.9, 2.1), (2.7, 15.7, 6.1)), head=(0.25, 0.0, 0.2), shift=(0.2, 0.1, 0.0)),
    # serving: both hands out, palms up, then a little bow handing it over
    "serve_a": _both((4.2, 17.6, 3.6), (2.2, 18.4, 7.4)),
    "serve_b": dict(_both((4.0, 17.8, 4.4), (2.0, 18.2, 8.6)), head=(0.0, -0.3, 0.6), bend=0.12),
    # calling out: the right hand cupped at the mouth, the left waving high, the head lifted
    "call_a": {"r": ((4.6, 20.4, 4.0), (2.0, 24.6, 7.2)), "l": ((-6.4, 22.4, 0.4), (-8.0, 26.6, 0.6)), "head": (0.0, 0.4, -0.4)},
    "call_b": {"r": ((4.6, 20.4, 4.0), (2.0, 24.6, 7.2)), "l": ((-6.4, 22.4, 0.4), (-9.2, 25.0, 0.8)), "head": (-0.2, 0.4, -0.4)},
    # hoeing (Hiro) and chopping (Iwao): the tool up high in both hands, then down in front, bending
    "hoe_up": dict({"r": ((4.4, 23.0, 3.0), (1.0, 27.0, 5.0)), "l": ((-4.4, 21.5, 3.0), (-1.0, 25.0, 5.5))}, head=(0.0, 0.2, -0.2)),
    "hoe_down": dict({"r": ((4.2, 16.0, 3.5), (1.0, 12.5, 7.0)), "l": ((-4.2, 16.5, 3.0), (-1.0, 14.0, 6.5))}, bend=0.35, head=(0.0, -0.2, 0.5)),
    "chop_up": dict({"r": ((5.0, 24.0, 1.5), (1.5, 29.0, 2.0)), "l": ((-5.0, 23.0, 1.5), (-1.5, 28.0, 2.5))}, head=(0.0, 0.3, -0.2)),
    "chop_down": dict({"r": ((4.0, 17.0, 4.0), (1.0, 14.0, 8.0)), "l": ((-4.0, 17.5, 3.5), (-1.0, 15.0, 7.5))}, bend=0.25, head=(0.0, -0.2, 0.5)),
    # planting rice (Ume): bent low, the right hand down to the water, the left holding the seedlings at the waist
    "plant_a": dict({"r": ((4.0, 15.0, 4.0), (2.5, 9.0, 7.5)), "l": ((-4.2, 16.0, 3.0), (-2.0, 15.5, 6.0))}, bend=0.6, head=(0.0, -0.3, 0.4)),
    "plant_b": dict({"r": ((4.2, 15.6, 3.4), (3.5, 12.0, 5.5)), "l": ((-4.2, 16.0, 3.0), (-2.0, 15.5, 6.0))}, bend=0.55, head=(0.0, -0.3, 0.4)),
    # pruning (Kazu): reaching up to a branch, the other hand on the hip, looking up
    "prune_a": {"r": ((5.0, 23.0, 3.0), (4.0, 28.0, 5.0)), "l": ((-6.0, 16.0, -1.0), (-3.6, 14.0, 0.5)), "head": (0.0, 0.5, -0.6)},
    "prune_b": {"r": ((4.6, 23.2, 3.4), (3.0, 27.0, 6.0)), "l": ((-6.0, 16.0, -1.0), (-3.6, 14.0, 0.5)), "head": (0.2, 0.5, -0.6)},
    # feeding the chickens (Nana): a bowl at the belly, the right hand scattering grain out
    "feed_a": {"r": ((4.4, 16.6, 3.0), (1.8, 17.2, 6.0)), "l": ((-4.2, 16.4, 3.0), (-1.2, 16.8, 5.8)), "head": (0.0, -0.3, 0.4)},
    "feed_b": {"r": ((5.4, 18.4, 4.0), (7.0, 17.0, 8.0)), "l": ((-4.2, 16.4, 3.0), (-1.2, 16.8, 5.8)), "head": (0.2, -0.1, 0.2)},
    # stirring a pot (Tama): the left hand on the rim, the right going round
    "stir_a": {"r": ((4.2, 16.8, 3.0), (1.2, 15.4, 6.8)), "l": ((-4.4, 16.2, 3.0), (-2.4, 15.2, 6.4)), "head": (0.0, -0.3, 0.4)},
    "stir_b": {"r": ((4.4, 16.6, 2.6), (2.6, 15.0, 5.6)), "l": ((-4.4, 16.2, 3.0), (-2.4, 15.2, 6.4)), "head": (0.0, -0.3, 0.4)},
    "stir_c": {"r": ((4.0, 16.8, 3.4), (1.6, 14.8, 7.6)), "l": ((-4.4, 16.2, 3.0), (-2.4, 15.2, 6.4)), "head": (0.0, -0.3, 0.4)},
}
# Each character's own act (the owner, 7 Dec: "each character has its own personality and act"), from cast.md:
# poses in the same terms as WORK_POSES, and the face it shows (MarketCharacter.FaceExpression's name).
_HIP_L = ((-6.0, 16.0, -1.0), (-3.6, 14.0, 0.5))  # the left hand on the hip
_DOWN_L = ((-4.8, 16.4, -0.35), (-5.25, 13.0, 0.7))  # the left arm hanging
SPECIAL_POSES = {
    # Hana, the bright schoolgirl, sees the sweets: hands clasped by her cheek, then a happy little hop
    "hana_a": {"r": ((4.6, 18.6, 3.4), (2.0, 22.6, 6.4)), "l": ((-3.6, 18.0, 4.0), (0.8, 22.2, 6.8)),
               "head": (0.4, 0.1, 0.0)},
    "hana_b": {"r": ((4.6, 18.8, 3.4), (2.0, 22.8, 6.4)), "l": ((-3.6, 18.2, 4.0), (0.8, 22.4, 6.8)),
               "head": (-0.3, 0.3, -0.2), "shift": (0.0, 0.6, 0.0)},
    # Kenta, the boy who always runs: crouched ready with fists up, then a jump punching the air
    "kenta_a": dict(_both((5.0, 17.6, 1.0), (3.0, 19.0, 4.0)), head=(0.0, -0.1, 0.3), bend=0.15),
    "kenta_b": {"r": ((6.2, 23.6, 0.8), (4.6, 29.0, 1.0)), "l": ((-5.0, 17.6, 1.0), (-3.0, 19.0, 4.0)),
                "head": (0.0, 0.5, -0.5), "shift": (0.0, 0.9, 0.0)},
    # Mio, the shy little girl: hides her face behind her hands, then peeks out over them
    "mio_a": dict(_both((4.4, 20.8, 5.0), (1.4, 26.0, 8.0)), head=(0.0, -0.3, 0.4)),
    "mio_b": dict(_both((4.4, 19.4, 4.6), (1.8, 23.0, 7.6)), head=(0.4, 0.2, 0.0)),
    # Grandma Fumi, who knows every recipe: the basket on her left arm, wagging a finger as she explains
    "fumi_a": {"r": ((5.0, 18.6, 3.0), (3.6, 22.0, 6.4)), "l": ((-5.0, 16.4, 1.0), (-4.2, 15.6, 4.0)),
               "head": (0.3, 0.0, 0.2), "bend": 0.08},
    "fumi_b": {"r": ((5.0, 18.6, 3.0), (4.8, 22.2, 6.0)), "l": ((-5.0, 16.4, 1.0), (-4.2, 15.6, 4.0)),
               "head": (0.1, 0.0, 0.2), "bend": 0.08},
    # Yui, the busy young mother: reaching back over her shoulder to pat the baby, bouncing it gently
    "yui_a": {"r": ((6.6, 20.6, 1.0), (4.6, 22.4, -2.4)), "l": ((-4.4, 17.6, 2.6), (-1.6, 19.0, 4.6)),
              "head": (0.4, 0.0, 0.0)},
    "yui_b": {"r": ((6.6, 20.8, 1.0), (4.6, 22.8, -2.4)), "l": ((-4.4, 17.8, 2.6), (-1.6, 19.2, 4.6)),
              "head": (0.5, 0.1, -0.1), "shift": (0.0, 0.3, 0.0)},
    # Sota, saving for a fishing rod: dreams of it, the rod drawn back over his shoulder, then cast out far
    "sota_a": {"r": ((6.4, 21.6, 0.5), (4.0, 25.0, 1.0)), "l": ((-3.0, 19.6, 3.0), (2.4, 23.4, 2.0)),
               "head": (0.0, 0.3, -0.2)},
    "sota_b": {"r": ((4.6, 18.6, 4.4), (2.0, 19.0, 8.4)), "l": ((-3.4, 18.2, 4.2), (0.6, 18.4, 7.8)),
               "head": (0.0, 0.4, -0.4), "bend": 0.1},
    # Old Tetsu tells his fishing stories: hands spread wide for the one that got away, then even wider
    "tetsu_a": dict(_both((6.2, 18.6, 2.6), (9.0, 19.0, 4.6)), head=(0.2, 0.2, -0.1)),
    "tetsu_b": dict(_both((6.6, 18.8, 2.2), (10.0, 19.4, 3.8)), head=(-0.2, 0.4, -0.3), shift=(0.0, 0.2, 0.0)),
    # Kaito, the merchant who buys in bulk: counting on his fingers, then a big sweep of the arm, "all of it"
    "kaito_a": {"r": ((3.6, 17.0, 3.4), (0.4, 18.4, 6.6)), "l": ((-3.4, 16.8, 3.4), (-1.0, 18.0, 6.4)),
                "head": (0.0, -0.3, 0.5)},
    "kaito_b": {"r": ((6.6, 19.6, 3.0), (9.4, 20.4, 5.4)), "l": ((-3.4, 16.8, 3.4), (-1.0, 18.0, 6.4)),
                "head": (0.3, 0.3, -0.2)},
    # Sakura, the painter: framing the river between her fingers, tilting her head to find the view
    "sakura_a": {"r": ((5.0, 21.0, 4.0), (2.6, 26.0, 7.6)), "l": ((-5.0, 20.4, 4.0), (-2.6, 24.0, 7.6)),
                 "head": (0.3, 0.2, 0.0)},
    "sakura_b": {"r": ((5.0, 20.6, 4.2), (2.8, 25.4, 7.8)), "l": ((-5.0, 20.8, 4.2), (-2.4, 24.6, 7.8)),
                 "head": (-0.3, 0.2, 0.0), "shift": (0.2, 0.0, 0.0)},
    # Ren, the street musician: playing his bamboo flute held out to the right, swaying with the tune
    "ren_a": {"r": ((6.6, 19.8, 2.6), (5.4, 23.8, 6.0)), "l": ((-3.6, 20.2, 4.6), (0.6, 24.2, 7.6)),
              "head": (0.4, 0.0, 0.1)},
    "ren_b": {"r": ((6.6, 20.0, 2.6), (5.4, 24.0, 6.0)), "l": ((-3.6, 20.4, 4.6), (0.6, 24.4, 7.6)),
              "head": (0.2, 0.2, -0.1), "shift": (-0.3, 0.0, 0.0)},
    # Daichi, the carpenter: holding a nail with the left hand, the hammer up by his head, then down on it
    "daichi_a": {"r": ((6.4, 22.0, 1.5), (5.0, 25.5, 3.5)), "l": ((-4.2, 16.6, 3.4), (-1.4, 16.0, 7.0)),
                 "head": (0.0, -0.3, 0.5), "bend": 0.15},
    "daichi_b": {"r": ((5.0, 18.0, 4.0), (2.4, 16.4, 7.6)), "l": ((-4.2, 16.6, 3.4), (-1.4, 16.0, 7.0)),
                 "head": (0.0, -0.3, 0.6), "bend": 0.2},
    # Akane, the shrine maiden: sweeping the ground with a broom, the left hand above the right, side to side
    "akane_a": {"r": ((4.6, 16.0, 2.6), (2.5, 14.4, 6.4)), "l": ((-4.0, 17.6, 2.6), (-1.0, 18.2, 5.0)),
                "head": (0.2, -0.3, 0.4), "bend": 0.15},
    "akane_b": {"r": ((4.8, 16.0, 2.4), (5.0, 14.0, 5.0)), "l": ((-3.8, 17.6, 2.8), (1.0, 18.0, 5.0)),
                "head": (-0.2, -0.3, 0.4), "bend": 0.15, "shift": (0.3, 0.0, 0.0)},
    # Shun, the quiet young monk: palms together before the chest, then a slow deep bow
    "shun_a": dict(_both((3.8, 16.8, 3.2), (0.45, 19.8, 5.4)), head=(0.0, -0.2, 0.3)),
    "shun_b": dict(_both((3.8, 16.8, 3.2), (0.45, 19.8, 5.4)), head=(0.0, -0.4, 0.5), bend=0.4),
    # Chiyo, the elegant lady: hiding a laugh behind her sleeve, the other hand under her elbow, shoulders shaking
    "chiyo_a": {"r": ((4.4, 20.2, 4.6), (1.2, 24.0, 7.4)), "l": ((-4.2, 17.0, 3.0), (2.0, 17.4, 5.0)),
                "head": (0.4, -0.1, 0.2)},
    "chiyo_b": {"r": ((4.4, 20.2, 4.6), (1.2, 23.8, 7.4)), "l": ((-4.2, 17.0, 3.0), (2.0, 17.4, 5.0)),
                "head": (0.3, 0.1, 0.0), "shift": (0.0, 0.25, 0.0)},
    # Haru, the tired pilgrim: both hands resting on his staff, then wiping his brow with the left
    "haru_a": {"r": ((4.4, 17.4, 4.0), (0.6, 19.0, 7.0)), "l": ((-4.0, 17.0, 4.0), (-0.6, 18.0, 7.0)),
               "head": (0.0, -0.2, 0.3), "bend": 0.2},
    "haru_b": {"r": ((4.4, 17.4, 4.0), (1.0, 18.6, 7.0)), "l": ((-4.6, 21.5, 4.0), (-2.0, 27.0, 6.8)),
               "head": (-0.1, 0.2, -0.1), "bend": 0.1},
    # Kotaro, the sumo apprentice: crouched with his hands on his thighs, then up flexing both arms
    "kotaro_a": dict(_both((5.6, 15.6, 1.0), (4.4, 11.8, 3.0)), head=(0.0, 0.1, -0.1), bend=0.3),
    "kotaro_b": dict(_both((7.4, 20.6, 0.6), (6.6, 24.8, 1.2)), head=(0.0, 0.3, -0.3), shift=(0.0, 0.3, 0.0)),
    # Nao, the quiet poet: tapping his chin, looking aside for the next line of his haiku
    "nao_a": {"r": ((4.4, 18.6, 4.0), (1.6, 22.6, 7.0)), "l": ((-4.2, 17.0, 3.0), (2.0, 17.4, 5.0)),
              "head": (0.4, 0.3, -0.2)},
    "nao_b": {"r": ((4.4, 18.8, 4.0), (1.6, 23.0, 7.0)), "l": ((-4.2, 17.0, 3.0), (2.0, 17.4, 5.0)),
              "head": (-0.3, 0.3, -0.3)},
    # Midori-sensei, the strict kind teacher: pushing up her spectacles, then a finger raised to correct
    "midori_a": {"r": ((4.2, 21.6, 4.8), (0.8, 26.6, 7.6)), "l": ((-4.6, 15.4, -2.0), (-1.4, 14.6, -3.4)),
                 "head": (0.0, 0.1, 0.1)},
    "midori_b": {"r": ((5.4, 20.4, 2.8), (4.6, 25.0, 4.2)), "l": ((-4.6, 15.4, -2.0), (-1.4, 14.6, -3.4)),
                 "head": (0.3, 0.2, -0.1)},
    # Riku, the town clerk on his lunch break: reading his notebook, then ticking something off
    "riku_a": dict(_both((4.2, 18.6, 3.8), (1.6, 20.4, 7.2)), head=(0.0, -0.3, 0.4)),
    "riku_b": {"r": ((4.4, 18.0, 4.0), (1.0, 19.6, 7.8)), "l": ((-4.2, 18.6, 3.8), (-1.6, 20.4, 7.2)),
               "head": (0.2, -0.3, 0.5)},
    # Goro, the grumpy woodcutter: arms crossed, turning his head away with a huff, then a sideways glance back
    "goro_a": {"r": ((4.6, 17.4, 3.0), (-2.0, 18.4, 5.2)), "l": ((-4.6, 17.2, 3.0), (2.0, 17.8, 5.0)),
               "head": (0.5, -0.1, 0.4)},
    "goro_b": {"r": ((4.6, 17.6, 3.0), (-2.0, 18.6, 5.2)), "l": ((-4.6, 17.4, 3.0), (2.0, 18.0, 5.0)),
               "head": (-0.3, 0.2, 0.0), "shift": (0.0, 0.2, 0.0)},
    # Little Asa, running her sick father's errands: clutching the coin purse at her chest, then a brave fist
    "asa_a": dict(_both((3.8, 17.4, 3.0), (0.6, 18.6, 5.4)), head=(0.0, -0.3, 0.5)),
    "asa_b": {"r": ((5.6, 18.0, 2.0), (4.6, 22.0, 3.5)), "l": ((-3.8, 17.4, 3.0), (-0.6, 18.6, 5.4)),
              "head": (0.0, 0.3, -0.3), "shift": (0.0, 0.3, 0.0)},
    # Yoshi, the shy noble boy: fidgeting with his hands low in front, then a small, shy bow
    "yoshi_a": dict(_both((4.4, 16.0, 2.4), (1.0, 15.0, 5.2)), head=(0.3, -0.4, 0.5)),
    "yoshi_b": dict(_both((4.4, 16.2, 2.4), (0.8, 15.4, 5.4)), head=(0.1, -0.4, 0.6), bend=0.25),
    # Okane-san gives everyone an extra daikon: holding it out, up, generous
    "okane_a": {"r": ((4.6, 19.0, 4.0), (3.0, 21.5, 8.5)), "l": _HIP_L, "head": (0.3, 0.2, 0.0)},
    "okane_b": {"r": ((4.8, 20.0, 4.0), (3.4, 23.0, 8.4)), "l": _HIP_L, "head": (0.3, 0.3, -0.1), "shift": (0.0, 0.3, 0.0)},
    # Shizu pours tea: the pot tilting over the cup, a small bow
    "shizu_a": {"r": ((4.2, 17.4, 3.4), (1.6, 18.6, 6.8)), "l": ((-4.0, 17.0, 3.2), (-1.2, 17.6, 6.4)), "head": (0.0, -0.2, 0.4)},
    "shizu_b": {"r": ((4.2, 17.0, 3.8), (2.2, 17.2, 7.6)), "l": ((-4.0, 17.0, 3.2), (-1.2, 17.6, 6.4)), "head": (0.0, -0.3, 0.6), "bend": 0.1},
    # Jiro, up before dawn: a big yawn and a stretch
    "jiro_a": {"r": ((6.0, 23.5, 0.5), (3.0, 28.5, 0.5)), "l": ((-6.0, 23.5, 0.5), (-3.0, 28.5, 0.5)), "head": (0.0, 0.5, -0.6)},
    "jiro_b": {"r": ((4.6, 20.4, 4.0), (2.0, 24.6, 7.2)), "l": _DOWN_L, "head": (0.2, 0.2, -0.2)},
    # Ryo, proud of his broth: arms crossed, chin up
    "ryo_a": {"r": ((4.6, 17.6, 3.0), (-2.0, 18.6, 5.2)), "l": ((-4.6, 17.4, 3.0), (2.0, 18.0, 5.0)), "head": (0.0, 0.3, -0.3)},
    "ryo_b": {"r": ((4.6, 17.6, 3.0), (-2.0, 18.6, 5.2)), "l": ((-4.6, 17.4, 3.0), (2.0, 18.0, 5.0)), "head": (0.0, 0.1, 0.3)},
    # Masa's booming voice: both hands cupped at the mouth, leaning into it
    "masa_a": dict(_both((4.4, 20.6, 4.2), (1.4, 24.6, 7.4)), head=(0.0, 0.5, -0.5)),
    "masa_b": dict(_both((4.4, 20.4, 4.6), (1.4, 24.2, 7.8)), head=(0.0, 0.3, -0.2), bend=0.15),
    # Benji fans the charcoal and hums: the fan low in front, the head swaying
    "benji_a": {"r": ((4.6, 16.4, 3.0), (3.0, 14.0, 7.0)), "l": _HIP_L, "head": (0.4, 0.0, 0.0)},
    "benji_b": {"r": ((4.8, 16.6, 3.0), (5.0, 15.0, 6.0)), "l": _HIP_L, "head": (-0.4, 0.0, 0.0)},
    # Kiku paints an umbrella: held in the left hand, brush strokes with the right
    "kiku_a": {"r": ((4.2, 18.4, 3.6), (1.8, 20.6, 7.2)), "l": ((-3.6, 17.2, 3.6), (-1.0, 18.6, 6.8)), "head": (0.0, -0.3, 0.5)},
    "kiku_b": {"r": ((4.2, 17.8, 3.8), (2.6, 17.6, 7.6)), "l": ((-3.6, 17.2, 3.6), (-1.0, 18.6, 6.8)), "head": (0.1, -0.3, 0.5)},
    # Sanzo, a little forgetful: scratching his head, puzzled
    "sanzo_a": {"r": ((7.4, 24.2, 1.6), (5.2, 29.6, 2.6)), "l": _DOWN_L, "head": (0.4, 0.0, 0.2)},
    "sanzo_b": {"r": ((7.4, 24.2, 1.6), (6.0, 29.2, 1.8)), "l": _DOWN_L, "head": (0.5, 0.0, 0.2)},
    # Ishida counts everything twice: the abacus in the left hand, the right finger tapping
    "ishida_a": {"r": ((3.6, 16.8, 3.4), (1.4, 17.2, 6.8)), "l": ((-3.0, 16.4, 3.6), (-0.8, 16.6, 6.6)), "head": (0.0, -0.3, 0.5)},
    "ishida_b": {"r": ((3.6, 16.6, 3.4), (1.6, 16.6, 6.8)), "l": ((-3.0, 16.4, 3.6), (-0.8, 16.6, 6.6)), "head": (0.0, -0.3, 0.5)},
    # Hiro sings while he works: a hand on the heart, the other out, swaying
    "hiro_a": {"r": ((4.6, 17.0, 3.0), (1.2, 19.2, 5.0)), "l": ((-6.4, 19.0, 1.0), (-9.0, 19.5, 2.0)), "head": (0.4, 0.3, -0.3)},
    "hiro_b": {"r": ((4.6, 17.0, 3.0), (1.2, 19.2, 5.0)), "l": ((-6.4, 19.6, 1.0), (-9.0, 20.5, 2.0)), "head": (-0.4, 0.3, -0.3)},
    # Ume, steady and patient: wiping her brow
    "ume_a": {"r": ((4.6, 21.5, 4.0), (2.0, 27.0, 6.8)), "l": _HIP_L, "head": (0.0, 0.1, 0.0)},
    "ume_b": {"r": ((4.8, 21.5, 4.0), (3.4, 27.0, 6.4)), "l": _HIP_L, "head": (0.1, 0.1, 0.0)},
    # Kazu talks to the persimmon trees: an open palm, the other hand behind his back, looking up
    "kazu_a": {"r": ((5.0, 18.6, 4.0), (5.6, 20.4, 8.0)), "l": ((-4.6, 15.4, -2.0), (-1.4, 14.6, -3.4)), "head": (0.2, 0.4, -0.4)},
    "kazu_b": {"r": ((4.6, 19.0, 4.4), (3.8, 19.8, 8.4)), "l": ((-4.6, 15.4, -2.0), (-1.4, 14.6, -3.4)), "head": (-0.1, 0.4, -0.4)},
    # Nana names every chicken: hugging one, rocking
    "nana_a": dict(_both((4.6, 17.0, 3.6), (0.8, 17.0, 6.4)), head=(0.4, -0.2, 0.4)),
    "nana_b": dict(_both((4.6, 17.2, 3.6), (0.8, 17.2, 6.4)), head=(-0.4, -0.2, 0.4), shift=(0.2, 0.0, 0.0)),
    # Tama, round and warm: a hearty laugh, hands on the tummy, bouncing
    "tama_a": dict(_both((5.0, 15.8, 2.8), (2.4, 14.6, 5.4)), head=(0.0, 0.5, -0.7)),
    "tama_b": dict(_both((5.0, 16.2, 2.8), (2.4, 15.0, 5.4)), head=(0.0, 0.4, -0.5), shift=(0.0, 0.4, 0.0)),
    # Iwao, the silent gentle giant: hands on the small of his back, a slow stretch, then a quiet nod
    "iwao_a": dict(_both((5.2, 16.2, -2.0), (2.0, 15.4, -3.6)), head=(0.0, 0.4, -0.5), bend=-0.18),
    "iwao_b": dict(_both((5.2, 16.2, -2.0), (2.0, 15.4, -3.6)), head=(0.0, -0.2, 0.5)),
    # Chief Kuroda, formal and proud: hands behind his back, chin up, then a slow dignified nod
    "kuroda_a": dict(_both((5.2, 16.2, -2.0), (2.0, 15.4, -3.6)), head=(0.0, 0.3, -0.3)),
    "kuroda_b": dict(_both((5.2, 16.2, -2.0), (2.0, 15.4, -3.6)), head=(0.0, -0.2, 0.5), bend=0.12),
    # Captain Funaki, jolly, rings the ferry bell: the bell held up high, swung side to side, the left hand on the hip
    "funaki_a": {"r": ((6.4, 23.6, 1.0), (6.0, 28.6, 1.6)), "l": _HIP_L, "head": (0.2, 0.3, -0.3)},
    "funaki_b": {"r": ((7.4, 23.4, 1.0), (8.4, 27.6, 1.4)), "l": _HIP_L, "head": (-0.2, 0.3, -0.3),
                 "shift": (0.0, 0.2, 0.0)},
    # Kinzo, the shrewd but fair trader: rubbing his hands together over a good deal, the head tilted slyly
    "kinzo_a": {"r": ((4.0, 17.4, 3.2), (0.9, 18.8, 5.6)), "l": ((-4.0, 17.2, 3.2), (-0.3, 18.2, 5.8)),
                "head": (0.3, -0.1, 0.2)},
    "kinzo_b": {"r": ((4.0, 17.2, 3.2), (0.3, 18.2, 5.8)), "l": ((-4.0, 17.4, 3.2), (-0.9, 18.8, 5.6)),
                "head": (0.3, -0.1, 0.2)},
    # Matsuri-san, loud festival master: beating the little taiko at his hip, right and left in turn, bouncing
    "matsuri_a": {"r": ((5.6, 21.0, 2.4), (4.0, 24.0, 5.0)), "l": ((-4.4, 16.0, 3.0), (-2.4, 14.6, 6.4)),
                  "head": (0.2, 0.3, -0.2), "bend": 0.1},
    "matsuri_b": {"r": ((4.4, 16.0, 3.0), (2.4, 14.6, 6.4)), "l": ((-5.6, 21.0, 2.4), (-4.0, 24.0, 5.0)),
                  "head": (-0.2, 0.3, -0.2), "bend": 0.1, "shift": (0.0, 0.3, 0.0)},
    # Hayato, the postman always slightly late: reading an address on a letter, then a startled hop, letter up high
    "hayato_a": dict(_both((4.2, 18.8, 3.8), (1.6, 20.8, 7.2)), head=(0.3, -0.3, 0.4)),
    "hayato_b": {"r": ((6.4, 23.0, 1.0), (6.4, 27.8, 1.6)), "l": ((-4.6, 17.6, 1.0), (-3.4, 19.4, 4.0)),
                 "head": (0.0, 0.4, -0.3), "shift": (0.0, 0.8, 0.0)},
    # Lantern Ferryman, silent and kind: slowly raising his lantern in front, then a slow bow
    "ferryman_a": {"r": ((5.0, 20.6, 4.0), (3.0, 23.0, 8.0)), "l": _DOWN_L, "head": (0.0, 0.1, 0.0)},
    "ferryman_b": {"r": ((4.6, 17.6, 3.6), (2.6, 18.8, 7.0)), "l": _DOWN_L, "head": (0.0, -0.3, 0.4), "bend": 0.3},
    # Lady Byakko, graceful messenger of Inari: one hand raised, fingers up, calling fox fire (VFX adds the flames),
    # the other hand under her sleeve, the head turning slowly
    "byakko_a": {"r": ((5.6, 19.6, 3.0), (5.0, 23.6, 5.4)), "l": ((-4.2, 17.0, 3.0), (2.0, 17.4, 5.0)),
                 "head": (0.4, 0.1, 0.0)},
    "byakko_b": {"r": ((5.4, 20.6, 3.2), (4.6, 25.0, 5.0)), "l": ((-4.2, 17.0, 3.0), (2.0, 17.4, 5.0)),
                 "head": (-0.3, 0.2, -0.1)},
    # Konta, the little fox who pays with leaves: crouched with paws up, then a pounce forward
    "konta_a": dict(_both((4.0, 17.0, 3.0), (2.0, 19.0, 5.4)), head=(0.0, -0.1, 0.2), bend=0.3),
    "konta_b": dict(_both((4.2, 19.6, 4.4), (2.4, 21.0, 8.0)), head=(0.0, 0.3, -0.3), shift=(0.0, 0.9, 0.4)),
    # Ponkichi, the jolly tanuki: drumming his big belly, belly out, right and left in turn
    "ponkichi_a": {"r": ((4.8, 16.2, 3.0), (2.0, 15.2, 6.6)), "l": ((-5.2, 17.8, 3.0), (-3.2, 17.6, 7.4)),
                   "head": (0.2, 0.3, -0.3), "bend": -0.15},
    "ponkichi_b": {"r": ((5.2, 17.8, 3.0), (3.2, 17.6, 7.4)), "l": ((-4.8, 16.2, 3.0), (-2.0, 15.2, 6.6)),
                   "head": (-0.2, 0.3, -0.3), "bend": -0.15, "shift": (0.0, 0.2, 0.0)},
    # Tama-neko, the playful cat: the beckoning paw (maneki-neko) at head height, bending down and up
    "tamaneko_a": {"r": ((5.6, 20.0, 3.0), (4.4, 24.8, 5.0)), "l": ((-3.8, 17.4, 3.0), (-1.4, 18.6, 5.6)),
                   "head": (0.3, 0.1, 0.0)},
    "tamaneko_b": {"r": ((5.6, 20.0, 3.2), (4.4, 23.4, 6.4)), "l": ((-3.8, 17.4, 3.0), (-1.4, 18.6, 5.6)),
                   "head": (0.4, 0.0, 0.1)},
    # Mother Nekomata, the wise old cat: licking a paw, washing her face with it, then a slow yawn
    "nekomata_a": {"r": ((4.4, 19.8, 4.2), (1.2, 23.4, 7.4)), "l": _DOWN_L, "head": (0.3, -0.1, 0.3)},
    "nekomata_b": {"r": ((4.6, 21.0, 4.6), (1.8, 26.0, 7.4)), "l": _DOWN_L, "head": (0.3, 0.0, 0.2)},
    "nekomata_c": {"r": ((4.6, 20.4, 4.0), (2.0, 24.6, 7.2)), "l": _DOWN_L, "head": (0.0, 0.5, -0.6)},
    # Tsuru, the quiet crane: a slow wing-like lift of both arms, then a bow with the arms folded back
    "tsuru_a": dict(_both((7.0, 21.6, 0.4), (10.0, 23.0, 0.6)), head=(0.0, 0.3, -0.2)),
    "tsuru_b": dict(_both((5.0, 16.6, -1.0), (5.6, 13.6, -1.6)), head=(0.0, -0.3, 0.4), bend=0.35),
    # Kurobane, the young tengu who brags about flying: flapping his arms like wings, chin up, hopping
    "kurobane_a": dict(_both((6.8, 22.6, 0.0), (9.6, 25.0, -0.4)), head=(0.0, 0.4, -0.4)),
    "kurobane_b": dict(_both((6.6, 17.8, 0.0), (9.6, 15.6, -0.4)), head=(0.0, 0.4, -0.4), shift=(0.0, 0.6, 0.0)),
    # Usagi, the moon rabbit: pounding mochi, the mallet up high in both hands, then down into the mortar
    "usagi_a": {"r": ((5.0, 23.4, 2.0), (1.6, 28.4, 3.0)), "l": ((-5.0, 23.0, 2.0), (-1.0, 28.0, 3.2)),
                "head": (0.0, 0.3, -0.2)},
    "usagi_b": {"r": ((4.2, 17.0, 4.0), (1.0, 14.0, 8.0)), "l": ((-4.2, 17.4, 3.6), (-1.0, 14.8, 7.6)),
                "head": (0.0, -0.2, 0.5), "bend": 0.3},
    # Hayate, the weasel wind spirit who never stands still: a whirl, the arm swept high across, then a slash down
    "hayate_a": {"r": ((4.0, 22.0, 4.0), (-2.0, 25.0, 6.0)), "l": ((-5.4, 16.6, -1.4), (-6.4, 14.0, -2.6)),
                 "head": (-0.4, 0.1, 0.0), "shift": (-0.4, 0.3, 0.0)},
    "hayate_b": {"r": ((6.4, 17.6, 2.4), (9.4, 15.0, 3.0)), "l": ((-4.0, 18.0, 3.0), (-1.0, 19.0, 5.4)),
                 "head": (0.4, 0.0, 0.1), "shift": (0.5, 0.0, 0.0), "bend": 0.1},
    # Old Mujina, the sleepy badger: hands on his belly, dozing off, a lazy pat and a nod
    "mujina_a": dict(_both((5.0, 15.8, 2.8), (2.4, 14.6, 5.4)), head=(0.0, -0.3, 0.6)),
    "mujina_b": {"r": ((5.0, 16.6, 2.8), (2.6, 16.0, 5.6)), "l": ((-5.0, 15.8, 2.8), (-2.4, 14.6, 5.4)),
                 "head": (0.2, -0.4, 0.7)},
    # Grandfather Kame, slow and kind: hands folded at his belly, the neck stretched slowly forward, a gentle nod
    "kame_a": dict(_both((4.6, 16.2, 2.6), (1.2, 15.4, 5.4)), head=(0.0, 0.4, -0.5), bend=0.25),
    "kame_b": dict(_both((4.6, 16.2, 2.6), (1.2, 15.4, 5.4)), head=(0.0, -0.2, 0.5)),
    # Koma, the proud guardian lion-dog: one arm forward palm out, the other fist on the hip, settling into his stance
    "koma_a": {"r": ((4.6, 19.6, 4.4), (3.6, 21.0, 8.6)), "l": _HIP_L, "head": (0.0, 0.3, -0.2), "bend": -0.05},
    "koma_b": {"r": ((4.6, 19.8, 4.6), (3.8, 21.4, 9.0)), "l": _HIP_L, "head": (0.2, 0.3, -0.3),
               "shift": (0.0, -0.3, 0.0)},
    # Kappa-kun, polite river kappa: a careful bow, head kept level so the water stays, then a happy splash
    "kappa_a": dict(_both((4.6, 16.4, 0.6), (4.0, 13.4, 2.6)), head=(0.0, -0.1, 0.1)),
    "kappa_b": dict(_both((4.6, 16.4, 0.6), (4.0, 13.4, 2.6)), head=(0.0, 0.3, -0.2), bend=0.3),
    "kappa_c": dict(_both((6.4, 21.0, 1.4), (8.6, 23.8, 3.0)), head=(0.0, 0.3, -0.2), shift=(0.0, 0.5, 0.0)),
    # Zashiki-warashi, the shy house spirit child: peek-a-boo, hands over the face, then open with a little hop
    "zashiki_a": dict(_both((4.4, 20.8, 5.0), (1.4, 26.0, 8.0)), head=(0.0, -0.2, 0.3)),
    "zashiki_b": dict(_both((5.6, 21.0, 3.6), (6.6, 24.0, 6.0)), head=(0.4, 0.2, -0.1), shift=(0.0, 0.3, 0.0)),
    # Yuki, the calm snow spirit: breathing cold air into her cupped hands, then opening them a little forward
    "yuki_a": dict(_both((4.0, 20.0, 4.6), (0.8, 23.8, 7.6)), head=(0.0, -0.1, 0.3)),
    "yuki_b": dict(_both((4.2, 19.6, 4.8), (1.4, 22.6, 8.6)), head=(0.2, 0.1, 0.0)),
    # Ichi, the mischievous one-eyed monk boy: sneaking up, hands by his chin, peeking, then a "boo!" hop
    "ichi_a": dict(_both((4.0, 19.4, 4.4), (1.6, 22.4, 7.0)), head=(0.5, 0.0, 0.2), bend=0.25),
    "ichi_b": dict(_both((6.4, 22.4, 2.0), (8.0, 25.6, 4.0)), head=(0.0, 0.3, -0.2), shift=(0.0, 0.6, 0.0)),
    # Amabie, the sea spirit of good health: palms open at the chest, then both lifted up and out in blessing
    "amabie_a": dict(_both((4.4, 17.6, 3.6), (2.6, 19.0, 7.0)), head=(0.0, -0.2, 0.3)),
    "amabie_b": dict(_both((6.6, 22.8, 2.0), (7.0, 26.8, 3.6)), head=(0.0, 0.4, -0.3)),
    # Ao, the big gentle blue oni, shy about his size: a small wave close to his body, scratching the back of his head
    "ao_a": {"r": ((5.0, 19.0, 3.0), (4.4, 22.6, 5.2)), "l": ((-7.0, 24.0, 0.4), (-4.0, 28.0, -1.0)),
             "head": (0.3, -0.2, 0.3)},
    "ao_b": {"r": ((5.0, 19.0, 3.0), (5.6, 22.4, 5.0)), "l": ((-7.0, 24.0, 0.4), (-4.0, 28.0, -1.0)),
             "head": (0.4, -0.2, 0.3)},
    # Akko, the cheerful little red oni: fists pumped at the chest, then a bounce with both fists up
    "akko_a": dict(_both((5.4, 17.6, 1.6), (3.6, 20.0, 4.0)), head=(0.0, 0.0, 0.2), bend=0.1, shift=(0.0, -0.2, 0.0)),
    "akko_b": dict(_both((6.4, 22.6, 1.0), (6.0, 26.8, 2.0)), head=(0.0, 0.4, -0.3), shift=(0.0, 0.9, 0.0)),
    # Nurarihyon, the elegant elder of the yokai: serenely stroking his chin, the other hand behind his back
    "nurarihyon_a": {"r": ((4.4, 20.0, 4.4), (1.4, 23.2, 7.2)), "l": ((-4.6, 15.4, -2.0), (-1.4, 14.6, -3.4)),
                     "head": (0.2, 0.2, -0.1)},
    "nurarihyon_b": {"r": ((4.4, 19.8, 4.4), (1.6, 22.6, 7.2)), "l": ((-4.6, 15.4, -2.0), (-1.4, 14.6, -3.4)),
                     "head": (-0.2, 0.1, 0.2)},
}
WORK_POSES.update(SPECIAL_POSES)
# D1109 (docs/events.md, the market events): the guards', thieves' and giants' moves, in the same terms. Running,
# patrolling and fleeing are the walk played faster and leaning (the game's), so they need no clip of their own.
EVENT_POSES = {
    # guards: alert (crouched, hands ready, looking about), the net throw (wound up high, then flung forward), the
    # grab (lunging low, then pulling in), escorting (a hand on the thief's shoulder), the salute
    "alert_a": dict(_both((5.6, 17.8, 2.0), (3.6, 19.4, 5.4)), bend=0.2, head=(0.4, -0.1, 0.2), shift=(0.0, -0.6, 0.0)),
    "alert_b": dict(_both((5.6, 17.8, 2.0), (3.6, 19.4, 5.4)), bend=0.2, head=(-0.4, -0.1, 0.2), shift=(0.0, -0.6, 0.0)),
    "throw_up": dict(_both((5.0, 23.5, -1.0), (4.0, 27.5, -3.0)), head=(0.0, 0.3, -0.3), bend=-0.1),
    "throw_out": dict(_both((4.0, 21.0, 5.0), (3.0, 22.0, 10.0)), bend=0.2, head=(0.0, 0.1, 0.1)),
    "grab_a": dict(_both((4.4, 17.0, 4.5), (2.6, 16.0, 9.0)), bend=0.35, head=(0.0, -0.2, 0.4), shift=(0.0, -0.4, 0.0)),
    "grab_b": dict(_both((4.2, 17.6, 3.6), (2.0, 17.0, 6.4)), bend=0.15, head=(0.0, 0.0, 0.2)),
    "escort_a": {"r": ((4.4, 17.2, 4.0), (2.2, 16.6, 8.0)), "l": _DOWN_L, "head": (0.3, 0.0, 0.0)},
    "salute": {"r": ((7.0, 22.0, 2.0), (2.8, 26.6, 5.0)), "l": _DOWN_L, "head": (0.0, 0.2, -0.2)},
    # thieves: sneaking (bent low on tiptoe, peeking side to side), stealing (a hand out, then tucked behind), dodging
    # side to side, a jump (crouch, spring up), giving up (hands up, head down)
    "sneak_a": dict(_both((4.6, 16.0, 3.0), (3.0, 15.0, 6.5)), bend=0.35, head=(0.3, -0.1, 0.2), shift=(0.0, -1.0, 0.0)),
    "sneak_b": dict(_both((4.6, 16.0, 3.0), (3.0, 15.0, 6.5)), bend=0.35, head=(-0.3, -0.1, 0.2), shift=(0.0, -1.0, 0.0)),
    "steal_a": {"r": ((4.6, 18.0, 4.6), (3.6, 17.0, 10.0)), "l": _DOWN_L, "bend": 0.2, "head": (0.0, -0.1, 0.3)},
    "steal_b": {"r": ((5.0, 17.0, 0.0), (4.0, 15.0, -2.0)), "l": _DOWN_L, "bend": 0.1, "head": (0.4, 0.0, 0.0)},
    "dodge_a": dict(_both((6.4, 19.6, 0.0), (9.0, 19.0, 0.5)), head=(0.5, 0.0, 0.0), shift=(1.5, -0.4, 0.0)),
    "dodge_b": dict(_both((6.4, 19.6, 0.0), (9.0, 19.0, 0.5)), head=(-0.5, 0.0, 0.0), shift=(-1.5, -0.4, 0.0)),
    "jump_a": dict(_both((4.6, 16.4, -1.5), (4.6, 14.0, -3.0)), bend=0.3, shift=(0.0, -1.2, 0.0)),
    "jump_b": dict(_both((6.0, 23.4, 0.8), (5.0, 28.4, 1.0)), shift=(0.0, 2.4, 0.0), head=(0.0, 0.4, -0.4)),
    "giveup_a": dict(_both((6.0, 23.0, 0.5), (6.2, 28.2, 0.6)), head=(0.0, -0.2, 0.3)),
    "giveup_b": dict(_both((6.0, 22.6, 0.5), (6.4, 27.6, 0.6)), head=(0.3, -0.2, 0.4), shift=(0.0, -0.8, 0.0)),
    # giants: looking around, catching food (reaching up, then to the mouth), pushed back (flailing, leaning back)
    "look_left": {"r": ((6.0, 16.0, -1.0), (3.6, 14.0, 0.5)), "l": _HIP_L, "head": (0.6, 0.2, 0.0)},
    "look_right": {"r": ((6.0, 16.0, -1.0), (3.6, 14.0, 0.5)), "l": _HIP_L, "head": (-0.6, 0.2, 0.0)},
    "catch_a": dict(_both((5.4, 22.0, 3.0), (3.0, 25.0, 7.0)), head=(0.0, 0.4, -0.4)),
    "catch_b": dict(_both((4.4, 19.6, 4.6), (1.2, 22.4, 6.6)), head=(0.0, 0.0, 0.2)),
    "pushed_a": dict(_both((6.4, 20.0, -2.0), (8.0, 22.0, -3.0)), bend=-0.25, head=(0.0, 0.3, -0.5), shift=(0.0, 0.0, -1.0)),
    "pushed_b": dict(_both((6.0, 21.0, -1.0), (8.4, 24.0, -1.0)), bend=-0.15, head=(0.2, 0.3, -0.4)),
}
WORK_POSES.update(EVENT_POSES)
GUARD_ACTIONS = {"alert": (["alert_a", "alert_b"], 0.6), "net_throw": (["throw_up", "throw_out", "throw_out"], 0.25),
                 "grab": (["grab_a", "grab_b"], 0.3), "escort": (["escort_a"], 1.0), "salute": (["salute"], 1.0)}
THIEF_ACTIONS = {"sneak": (["sneak_a", "sneak_b"], 0.6), "steal": (["steal_a", "steal_b"], 0.35),
                 "dodge": (["dodge_a", "dodge_b"], 0.25), "jump": (["jump_a", "jump_b", "jump_a"], 0.2),
                 "give_up": (["giveup_a", "giveup_b"], 0.4)}
GIANT_ACTIONS = {"look_around": (["look_left", "look_right"], 1.0), "catch_eat": (["catch_a", "catch_b", "catch_b"], 0.35),
                 "pushed_back": (["pushed_a", "pushed_b"], 0.3), "eat": (["eat_hold", "eat_bite"], 0.5)}
EVENT_GROUPS = {"e01_guard_a": GUARD_ACTIONS, "e02_guard_b": GUARD_ACTIONS, "e03_pickpocket": THIEF_ACTIONS,
                "e04_cat_burglar": THIEF_ACTIONS, "e05_master_thief": THIEF_ACTIONS, "e06_tanuki": THIEF_ACTIONS,
                "e07_daidarabotchi": GIANT_ACTIONS, "e08_mikoshi_nyudo": GIANT_ACTIONS, "e10_ogama": GIANT_ACTIONS,
                "e11_yuki_nyudo": GIANT_ACTIONS}
# per character: (poses in turn, seconds each, face); Genzo, Emi, Momo, Toshi and Natsu use Hibi Town's drink,
# dance, eat, pray and cheer
SPECIALS = {
    "c01_hana": (["hana_a", "hana_b"], 0.35, "HAPPY"), "c02_kenta": (["kenta_a", "kenta_b"], 0.3, "HAPPY"),
    "c03_mio": (["mio_a", "mio_b"], 0.6, "HAPPY"), "c04_fumi": (["fumi_a", "fumi_b"], 0.3, "TALKING_A"),
    "c05_genzo": (["drink_low", "drink_sip", "drink_sip"], 0.7, "SLEEPY"),
    "c06_yui": (["yui_a", "yui_b"], 0.5, "HAPPY"),
    "c07_sota": (["sota_a", "sota_b"], 0.5, "NEUTRAL"), "c08_tetsu": (["tetsu_a", "tetsu_b"], 0.5, "TALKING_A"),
    "c09_kaito": (["kaito_a", "kaito_b"], 0.45, "TALKING_A"), "c10_sakura": (["sakura_a", "sakura_b"], 0.7, "HAPPY"),
    "c11_ren": (["ren_a", "ren_b"], 0.4, "HAPPY"), "c12_daichi": (["daichi_a", "daichi_b"], 0.25, "HAPPY"),
    "c13_akane": (["akane_a", "akane_b"], 0.45, "NEUTRAL"), "c14_shun": (["shun_a", "shun_b"], 0.9, "SLEEPY"),
    "c15_chiyo": (["chiyo_a", "chiyo_b"], 0.3, "HAPPY"), "c16_haru": (["haru_a", "haru_b"], 0.8, "WORRIED"),
    "c17_kotaro": (["kotaro_a", "kotaro_b"], 0.45, "HAPPY"), "c18_nao": (["nao_a", "nao_b"], 0.7, "NEUTRAL"),
    "c19_midori": (["midori_a", "midori_b"], 0.5, "TALKING_A"), "c20_riku": (["riku_a", "riku_b"], 0.5, "NEUTRAL"),
    "c21_emi": (["dance_a", "dance_b"], 0.4, "HAPPY"), "c22_goro": (["goro_a", "goro_b"], 0.8, "NEUTRAL"),
    "c23_asa": (["asa_a", "asa_b"], 0.5, "HAPPY"), "c24_yoshi": (["yoshi_a", "yoshi_b"], 0.8, "WORRIED"),
    "s01_okane": (["okane_a", "okane_b"], 0.4, "HAPPY"), "s02_momo": (["eat_hold", "eat_bite"], 0.5, "HAPPY"),
    "s03_shizu": (["shizu_a", "shizu_b"], 0.7, "SLEEPY"), "s04_jiro": (["jiro_a", "jiro_b"], 0.8, "SLEEPY"),
    "s05_ryo": (["ryo_a", "ryo_b"], 0.8, "HAPPY"), "s06_masa": (["masa_a", "masa_b"], 0.35, "TALKING_A"),
    "s07_benji": (["benji_a", "benji_b"], 0.3, "HAPPY"), "s08_kiku": (["kiku_a", "kiku_b"], 0.45, "NEUTRAL"),
    "s09_toshi": (["pray"], 1.0, "SLEEPY"), "s10_sanzo": (["sanzo_a", "sanzo_b"], 0.35, "WORRIED"),
    "s11_natsu": (["cheer_a", "cheer_b"], 0.3, "HAPPY"), "s12_ishida": (["ishida_a", "ishida_b"], 0.2, "NEUTRAL"),
    "f01_hiro": (["hiro_a", "hiro_b"], 0.5, "HAPPY"), "f02_ume": (["ume_a", "ume_b"], 0.5, "NEUTRAL"),
    "f03_kazu": (["kazu_a", "kazu_b"], 0.6, "TALKING_A"), "f04_nana": (["nana_a", "nana_b"], 0.6, "HAPPY"),
    "f05_tama": (["tama_a", "tama_b"], 0.25, "HAPPY"), "f06_iwao": (["iwao_a", "iwao_b"], 0.9, "SLEEPY"),
    "x01_kuroda": (["kuroda_a", "kuroda_b"], 0.8, "NEUTRAL"), "x02_funaki": (["funaki_a", "funaki_b"], 0.25, "HAPPY"),
    "x03_kinzo": (["kinzo_a", "kinzo_b"], 0.2, "HAPPY"), "x04_matsuri": (["matsuri_a", "matsuri_b"], 0.2, "HAPPY"),
    "x05_hayato": (["hayato_a", "hayato_a", "hayato_b"], 0.45, "SURPRISED"),
    "x06_ferryman": (["ferryman_a", "ferryman_b"], 1.0, "NEUTRAL"),
    # the spirits' signature moves (asset-pipeline 6.5)
    "y01_kitsune_lady": (["byakko_a", "byakko_b"], 0.9, "HAPPY"),
    "y02_kitsune_kit": (["konta_a", "konta_b"], 0.35, "HAPPY"),
    "y03_tanuki": (["ponkichi_a", "ponkichi_b"], 0.2, "HAPPY"),
    "y04_bakeneko": (["tamaneko_a", "tamaneko_b"], 0.3, "HAPPY"),
    "y05_nekomata": (["nekomata_a", "nekomata_b", "nekomata_a", "nekomata_c"], 0.6, "SLEEPY"),
    "y06_tsuru": (["tsuru_a", "tsuru_b"], 1.0, "NEUTRAL"),
    "y07_tengu": (["kurobane_a", "kurobane_b"], 0.25, "HAPPY"),
    "y08_moon_rabbit": (["usagi_a", "usagi_b"], 0.35, "HAPPY"),
    "y09_kamaitachi": (["hayate_a", "hayate_b"], 0.2, "HAPPY"),
    "y10_mujina": (["mujina_a", "mujina_b"], 0.9, "SLEEPY"),
    "y11_kame": (["kame_a", "kame_b"], 1.0, "HAPPY"),
    "y12_komainu": (["koma_a", "koma_b"], 0.6, "NEUTRAL"),
    "y13_kappa": (["kappa_a", "kappa_b", "kappa_c"], 0.5, "HAPPY"),
    "y14_zashiki": (["zashiki_a", "zashiki_b"], 0.45, "HAPPY"),
    "y15_yuki": (["yuki_a", "yuki_b"], 0.8, "NEUTRAL"),
    "y19_hitotsume": (["ichi_a", "ichi_b"], 0.45, "HAPPY"),
    "y21_amabie": (["amabie_a", "amabie_b"], 0.8, "HAPPY"),
    "y22_ao_oni": (["ao_a", "ao_b"], 0.4, "HAPPY"),
    "y23_aka_oni": (["akko_a", "akko_b"], 0.3, "HAPPY"),
    "y24_nurarihyon": (["nurarihyon_a", "nurarihyon_b"], 0.9, "NEUTRAL"),
}
# The human-shaped spirits that float instead of walking (id: height above the ground, metres). cast.md describes no
# human-shaped spirit as floating (only Ittan-momen, an object spirit, handled separately), so none for now. Not wired.
FLOATERS = {}
# the object spirits' acts are keyed in object_actions(); here only the face each shows
SPECIALS.update({"y16_chochin": ([], 0.5, "HAPPY"), "y17_karakasa": ([], 0.5, "HAPPY"),
                 "y18_ittan": ([], 0.5, "HAPPY"), "y20_kodama": ([], 0.5, "HAPPY")})
# The spirits' effects (vfx.md "Spirits"; the owner's request, 7 Dec; SpiritEffects in the game reads them):
# (effects, float height m, glow colour (r, g, b) or None for the effect's own, opacity)
_GLOW = (["glow"], 0.0, None, 1.0)
EFFECTS = {cid: _GLOW for cid in ("y02_kitsune_kit", "y03_tanuki", "y04_bakeneko", "y05_nekomata", "y06_tsuru", "y07_tengu",
                                  "y08_moon_rabbit", "y09_kamaitachi", "y10_mujina", "y11_kame", "y12_komainu", "y13_kappa",
                                  "y17_karakasa", "y19_hitotsume", "y21_amabie", "y22_ao_oni", "y23_aka_oni",
                                  "y24_nurarihyon")}
EFFECTS.update({
    "y01_kitsune_lady": (["glow", "foxfire"], 0.0, (0.78, 0.9, 1.0), 1.0),   # Lady Byakko's fox fire
    "y02_kitsune_kit": (["glow", "foxfire"], 0.0, None, 1.0),
    "y14_zashiki": (["glow", "translucent"], 0.0, None, 0.8),               # the house spirit, a little see-through
    "y15_yuki": (["glow", "frost"], 0.0, (0.75, 0.88, 1.0), 1.0),           # frost round the snow spirit
    "y16_chochin": (["glow", "lantern_glow", "float"], 0.1, None, 1.0),     # the lantern spirit's own light
    "y18_ittan": (["glow", "float"], 0.25, None, 1.0),                      # the cloth floats
    "y20_kodama": (["glow", "float"], 0.08, None, 1.0),                     # the little tree spirit floats
    "x06_ferryman": (["glow", "hood_glow"], 0.0, None, 1.0),                 # a soft glow inside the hood
    # the market events' spirits (D1109)
    "e06_tanuki": _GLOW, "e07_daidarabotchi": _GLOW, "e08_mikoshi_nyudo": _GLOW, "e10_ogama": _GLOW,
    "e11_yuki_nyudo": (["glow", "frost"], 0.0, (0.75, 0.88, 1.0), 1.0),
    "e09_umibozu": _GLOW,
    "e12_bakekujira": (["glow", "translucent"], 0.0, (0.75, 0.9, 1.0), 0.85),  # (the ghost whale, a little see-through)
})
# Per group, the actions on top of the shared ones (wave, look, buy): (poses in turn, seconds each)
SELLER_ACTIONS = {"idle_counter": (["counter_a", "counter_b"], 1.2), "serve": (["serve_a", "serve_b", "serve_b"], 0.35),
                  "call_out": (["call_a", "call_b"], 0.35)}
WORK_ACTIONS = {"f01_hiro": (["hoe_up", "hoe_down"], 0.45), "f02_ume": (["plant_a", "plant_b"], 0.5),
                "f03_kazu": (["prune_a", "prune_b"], 0.6), "f04_nana": (["feed_a", "feed_b"], 0.4),
                "f05_tama": (["stir_a", "stir_b", "stir_c"], 0.3), "f06_iwao": (["chop_up", "chop_down"], 0.55)}


def group_actions(cid):
    """The shared actions plus the group's own (sellers: idle_counter, serve, call_out; farm workers: work)."""
    acts = dict(BASE_ACTIONS)
    if cid[0] == "s":
        acts.update(SELLER_ACTIONS)
    if cid in WORK_ACTIONS:
        acts["work"] = WORK_ACTIONS[cid]
    if cid[0] == "h":  # helpers (asset-pipeline 6.5): work, celebrate, sleep
        acts.update({"work": HELPER_WORK.get(cid, (["stir_a", "stir_b", "stir_c"], 0.3)),
                     "celebrate": (["cheer_a", "cheer_b"], 0.25), "sleep": (["pray"], 1.0)})
    if cid[0] == "a":  # animals: react
        acts["react"] = (["cheer_a", "cheer_b"], 0.2)
    if cid in SPECIALS:
        acts["special"] = SPECIALS[cid][:2]
    acts.update(EVENT_GROUPS.get(cid, {}))  # (D1109)
    return acts


# each helper's work loop, from poses already made for the cast
HELPER_WORK = {"h01_broom": (["akane_a", "akane_b"], 0.45), "h03_basket": (["nana_a", "nana_b"], 0.6),
               "h04_geta": (["cheer_a", "cheer_b"], 0.3), "h05_lantern": (["ferryman_a", "ferryman_b"], 0.8),
               "h06_ricebale": (["kotaro_a", "kotaro_b"], 0.45), "h07_wateringcan": (["shizu_a", "shizu_b"], 0.6),
               "h08_ricetub": (["stir_a", "stir_b", "stir_c"], 0.3)}


# The walk with bent knees and elbows (the owner, 6 Dec: "the walking is too straight, there are no knees or
# elbows"): Hibi Town's four keys (right foot down in front, passing, left foot down, passing), in its pixels. A leg
# goes: down in front nearly straight, bending a little as the body passes over it, pushing off behind, then swinging
# through with the knee up and the foot tucked under. The arms swing against the legs with the elbows bent, the
# forearm forward. (The hips' height at each key is set afterwards so the lowest foot is on the ground.)
LEG_PHASES = [((6.9, 2.0), (1.3, 2.9)),    # down in front
              ((6.6, 0.9), (1.3, 0.2)),    # under the body
              ((6.9, -1.3), (1.9, -2.6)),  # pushing off behind, the heel up
              ((7.7, 1.7), (3.5, -0.2))]   # swinging through: knee up, foot tucked under
ARM_PHASES = [((4.3, 16.9, -1.5), (4.5, 14.0, -0.3)),  # back
              ((4.4, 16.7, -0.2), (4.5, 13.9, 1.7)),   # down
              ((4.2, 16.9, 1.3), (3.9, 14.7, 3.7)),    # forward
              ((4.4, 16.7, -0.2), (4.5, 13.9, 1.7))]


def cast_pose(col):
    if not 1 <= col <= 4:
        return ORIGINAL_POSE(col)
    i = col - 1
    j = {"shift": (0.0, 0.0, 0.0), "head": (0.0, 0.0, 0.0)}
    for side, sg, offset in (("r", 1, 0), ("l", -1, 2)):
        (ky, kf), (ay, af) = LEG_PHASES[(i + offset) % 4]
        j[side + "_knee"], j[side + "_ankle"] = (sg * 1.95, ky, kf), (sg * 1.95, ay, af)
        (ex, ey, ef), (hx, hy, hf) = ARM_PHASES[(i + offset) % 4]  # the right arm back while the right foot is in front
        j[side + "_elbow"], j[side + "_hand"] = (sg * ex, ey, ef), (sg * hx, hy, hf)
    return j


STANCE_NARROW = [1.0]  # the character being built's "narrow" (CAST)


def leg_ik(rig, side, ankle):
    """Aims a leg's thigh and shin so its ankle reaches `ankle` (armature space), the knee bending forward."""
    from mathutils import Matrix  # noqa: F401
    bones = rig.data.bones
    hip = rig.pose.bones[f"upperleg.{side}"].head.copy()
    a, b = bones[f"upperleg.{side}"].length, bones[f"lowerleg.{side}"].length
    d_vec = ankle - hip
    d = min(d_vec.length, (a + b) * 0.999)
    along = d_vec.normalized()
    x = (a * a - b * b + d * d) / (2 * d)
    fwd = Vector((0, -1, 0))
    perp = (fwd - along * fwd.dot(along)).normalized()
    knee = hip + along * x + perp * math.sqrt(max(a * a - x * x, 0.0))
    hb._aim(rig, f"upperleg.{side}", knee)
    hb._aim(rig, f"lowerleg.{side}", hip + along * d)


ARMS_OUT = [0.0]  # the character being built's "arms_out" (CAST): every pose's arms held this far open


def cast_set_pose(rig, j):
    """Hibi Town's poses, then the spine bent forward (j["bend"], radians: the arms and head go with it), then
    (standing, for a narrow stance) the feet brought in toward the middle, each foot keeping the way it pointed."""
    if ARMS_OUT[0]:  # huge sleeves hang as modelled only with the arms a little open (Tsuru, Ponkichi, 7 Dec)
        j = dict(j)
        for side, sg in (("r", 1), ("l", -1)):
            ex, ey, ef = j[side + "_elbow"]
            hx, hy, hf = j[side + "_hand"]
            k = ARMS_OUT[0]
            j[side + "_elbow"] = (ex + sg * 2.0 * k, ey + 0.8 * k, ef)
            j[side + "_hand"] = (hx + sg * 4.0 * k, hy + 2.0 * k, hf)
    ORIGINAL_SET_POSE(rig, j)
    if j.get("bend"):
        from mathutils import Matrix
        bpy.context.view_layer.update()
        pb = rig.pose.bones["spine"]
        head = pb.head.copy()
        pb.matrix = Matrix.Translation(head) @ Matrix.Rotation(j["bend"], 4, "X") @ Matrix.Translation(-head) @ pb.matrix
        bpy.context.view_layer.update()
    k = STANCE_NARROW[0]
    if k >= 1.0 or j["shift"][1] < -2.0:
        return
    for side in "lr":
        foot = rig.pose.bones[f"foot.{side}"]
        bpy.context.view_layer.update()
        ankle, toe = foot.head.copy(), foot.tail - foot.head
        leg_ik(rig, side, Vector((ankle.x * k, ankle.y, ankle.z)))
        bpy.context.view_layer.update()
        hb._aim(rig, f"foot.{side}", rig.pose.bones[f"foot.{side}"].head + toe)


ORIGINAL_SET_POSE = hb._set_pose
hb._set_pose = cast_set_pose
ORIGINAL_POSE = hb.hibi_pose
hb.hibi_pose = cast_pose
ORIGINAL_ACTION = hb.hibi_action
hb.hibi_action = cast_action
BASE_ACTIONS = {"wave": hb.ACTIONS["wave"], "look": (["look_a", "look_b"], LOOK_SECONDS),
                "buy": (["buy_a", "buy_b"], BUY_SECONDS)}
hb.ACTIONS = dict(BASE_ACTIONS)


# --- 1 and 2: load, report, clean -------------------------------------------------------------------------------

def islands(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    seen, out = set(), []
    for start in bm.verts:
        if start.index in seen:
            continue
        stack, comp = [start], []
        seen.add(start.index)
        while stack:
            a = stack.pop()
            comp.append(a.index)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b.index not in seen:
                    seen.add(b.index)
                    stack.append(b)
        out.append(comp)
    holes = sum(1 for e in bm.edges if e.is_boundary)
    bm.free()
    return sorted(out, key=len, reverse=True), holes


def load(cid, rep):
    k.reset()
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(RAW.format(id=cid)))
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    rep["raw"] = {"objects": len(bpy.data.objects), "meshes": len(meshes),
                  "armature": any(o.type == "ARMATURE" for o in bpy.data.objects),
                  "animations": len(bpy.data.actions),
                  "triangles": sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes),
                  "materials": [m.name for m in bpy.data.materials],
                  "textures": {i.name.replace(cid + "_raw_", ""): list(i.size) for i in bpy.data.images if i.size[0]}}
    for o in [o for o in bpy.data.objects if o.type != "MESH"]:
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    fixed = CAST.get(cid, {}).get("facing")  # (D1112: the way the raw model faces, given: no feet or skin guess)
    rep["raw"]["facing"] = face_front(obj, fixed)
    if fixed:
        pass
    elif skin_behind(obj) != bool(CAST.get(cid, {}).get("turn") or OBJECTS.get(cid, {}).get("turn")):  # the face is on the back: the feet were fooled
        # (Chiyo's umbrella); or CAST says the check is fooled (Sanzo's long grey hair down his back reads as skin)
        obj.rotation_mode = "XYZ"
        obj.rotation_euler = (0.0, 0.0, math.pi)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
        rep["raw"]["facing"] += " (turned round: the face was on the back)"
    zs = [vv.co.z for vv in obj.data.vertices]
    rep["raw"]["height"] = round(max(zs) - min(zs), 4)
    rep["raw"]["vertices_split"] = len(obj.data.vertices)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0005)  # the UV seams' split vertices welded
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    parts, holes = islands(obj)
    co = np.array([vv.co for vv in obj.data.vertices])
    h = co[:, 2].max() - co[:, 2].min()
    rep["raw"]["vertices"] = len(co)
    rep["raw"]["islands"] = len(parts)
    rep["raw"]["small_islands"] = [{"vertices": len(p), "at": [round(float(x), 2) for x in (co[p].mean(0) - co[:, 2].min() * np.array([0, 0, 1])) / h],
                                    "size": round(float((co[p].max(0) - co[p].min(0)).max() / h), 3)} for p in parts[1:12]]
    rep["raw"]["open_edges"] = holes
    rep["raw"]["base"] = base_check(co)
    return obj


def face_front(obj, fixed=None):
    """Turns the model to face -Y (Tripo's second batch faces +X). The arms (T-pose) lie along the wider horizontal
    axis; the feet point forward of the legs. Returns the way it faced. `fixed` ("+X", "-X", "+Y", "-Y"): the way it
    faces, given (D1112), instead of the feet's guess."""
    if fixed:
        turn = {"+X": -90.0, "-X": 90.0, "+Y": 180.0, "-Y": 0.0}[fixed]
        if turn:
            obj.rotation_mode = "XYZ"
            obj.rotation_euler = (0.0, 0.0, math.radians(turn))
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
        return fixed + " (given)"
    co = np.array([vv.co for vv in obj.data.vertices])
    z0, h = co[:, 2].min(), co[:, 2].max() - co[:, 2].min()
    along_y = np.ptp(co[:, 1]) > np.ptp(co[:, 0])
    axis = 0 if along_y else 1
    near = np.abs(co[:, 1 - axis] - np.median(co[:, 1 - axis])) < 0.15 * h  # not a carried umbrella or a sleeve
    feet = co[near & (co[:, 2] < z0 + 0.03 * h)]
    legs = co[near & (co[:, 2] > z0 + 0.08 * h) & (co[:, 2] < z0 + 0.25 * h)]
    ahead = float(feet[:, axis].mean() - legs[:, axis].mean())
    facing = ("+X" if ahead > 0 else "-X") if along_y else ("+Y" if ahead > 0 else "-Y")
    turn = {"+X": -90.0, "-X": 90.0, "+Y": 180.0, "-Y": 0.0}[facing]
    if turn:
        obj.rotation_mode = "XYZ"  # (glTF objects come in quaternion mode, which ignores rotation_euler)
        obj.rotation_euler = (0.0, 0.0, math.radians(turn))
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    return facing


def skin_behind(obj):
    """True when rays at face height meet more skin from behind (+Y) than from the front (-Y)."""
    img = colour_texture(obj)
    if img is None:
        return False
    tex = Texels(obj, img)
    co = np.array([vv.co for vv in obj.data.vertices])
    z0, h = co[:, 2].min(), co[:, 2].max() - co[:, 2].min()
    cx = (co[:, 0].max() + co[:, 0].min()) / 2
    count = {1: 0, -1: 0}
    for d in (1, -1):
        for zz in np.linspace(z0 + 0.6 * h, z0 + 0.85 * h, 10):
            for xx in np.linspace(cx - 0.05 * h, cx + 0.05 * h, 5):
                hs = tex.hits(Vector((xx, -3.0 * d * h, zz)), Vector((0, d, 0)), most=1)
                if hs and is_skin(tex.colour(*tex.uv_at(hs[0][1], hs[0][0]))):
                    count[d] += 1
    return count[-1] > count[1] + 3


def base_check(co):
    """A base or ground plate shows as a wide flat layer under the feet."""
    h = co[:, 2].max() - co[:, 2].min()
    low = co[co[:, 2] < co[:, 2].min() + 0.01 * h]
    w = (low[:, 0].max() - low[:, 0].min()) / h
    d = (low[:, 1].max() - low[:, 1].min()) / h
    return {"bottom_width": round(float(w), 3), "bottom_depth": round(float(d), 3), "looks_like_base": bool(w > 0.5 and d > 0.3)}


def colour_texture(obj):
    """The base colour image (Tripo also sends roughness-metal and normal maps: dropped, the toon shader paints light)."""
    m = obj.data.materials[0]
    img = None
    for n in m.node_tree.nodes:
        if n.type == "TEX_IMAGE" and n.image and any(l.to_socket.name == "Base Color" for l in n.outputs[0].links):
            img = n.image
    return img


def simple_material(obj, img, name):
    """One plain material with the colour texture (ToonMaterials turns it into the toon look with its texture)."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = 1.0
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    obj.data.materials.clear()
    obj.data.materials.append(m)


def reduce(obj, triangles):
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    dec = obj.modifiers.new("Budget", "DECIMATE")
    dec.ratio = min(1.0, triangles / tris)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier="Budget")
    for p in obj.data.polygons:
        p.use_smooth = True
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


# --- texture lookups (where the bare skin is) -------------------------------------------------------------------

class Texels:
    def __init__(self, obj, img):
        self.obj, self.img = obj, img
        self.w, self.h = img.size
        self.px = np.array(img.pixels[:]).reshape(self.h, self.w, 4)
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        self.uv = bm.loops.layers.uv.active
        bm.faces.ensure_lookup_table()
        self.bm = bm
        self.tree = BVHTree.FromBMesh(bm)

    def uv_at(self, face_index, where):
        f = self.bm.faces[face_index]
        a, b, c = (l.vert.co for l in f.loops)
        ua, ub, uc = (l[self.uv].uv for l in f.loops)
        from mathutils.geometry import barycentric_transform
        p = barycentric_transform(where, a, b, c, Vector((ua.x, ua.y, 0)), Vector((ub.x, ub.y, 0)), Vector((uc.x, uc.y, 0)))
        return p.x, p.y

    def colour(self, u, v):
        x = min(self.w - 1, max(0, int(u * self.w)))
        y = min(self.h - 1, max(0, int(v * self.h)))  # Blender pixels start at the bottom row, like UV v
        return self.px[y, x, :3]

    def hits(self, start, direction, most=4):
        out, at = [], Vector(start)
        for _ in range(most):
            loc, _n, idx, dist = self.tree.ray_cast(at, direction)
            if loc is None:
                break
            out.append((loc, idx))
            at = loc + direction * 1e-4
        return out


def is_skin(c):
    """Warm light skin (as Tripo paints it): reddish, lighter than hair, not grey."""
    r, g, b = c
    return r > 0.55 and r > g > b and 0.12 < r - b < 0.55 and g > 0.35


# --- 3: joints ---------------------------------------------------------------------------------------------------

SHOULDER_MAX = 0.15  # of the height (the day customers measure 0.07-0.146)


SHOULDER_OF_WAIST = 0.7  # the shoulder joint's distance out over the waist's half-width (measure)
SHOULDER_UP = 0.3  # the arms' turning line above the arm's middle, in arm thicknesses (fit_rig)
FACE_COVER = 0.8   # the face card's width over the head's front width (the owner, 7 Dec: "the face need to cover 80%
                   # of front head"), at most FACE_COVER_SKIN of the bare skin's width (never onto big hair or a mane)
FACE_COVER_SKIN = 1.5


def j_hip_guess(z, arm_z):
    """Where the hips are, roughly, before they are measured (a little over half way up to the arms)."""
    return 0.52 * arm_z


def measure(co, tree, arms_below=None, arms_front=False, shoulder=None, waist_shoulder=False):
    """Joints of a T-posed figure (height 1, feet at 0, facing -Y, its right at -X), by slicing the mesh. The arms
    are looked for below `arms_below` when given (a hat's brim is wider than them)."""
    x, y, z = co[:, 0], co[:, 1], co[:, 2]
    if arms_below is not None:  # (a hat's brim moved out of the arms' way for their measures: far off to the side)
        x = np.where(z > arms_below, x * 0.05, x)
    if arms_front:  # wings behind the arms (Kurobane): only the front half of the figure counts for the arms
        x = np.where(y > np.median(y) + 0.05, x * 0.05, x)  # (the wings behind the back)
    tip = np.abs(x).max()
    arm = np.abs(x) > 0.62 * tip
    arm_z = float(np.median(z[arm & (np.abs(x) < 0.85 * tip)]))
    sl = lambda x0, x1: (np.abs(x) >= x0) & (np.abs(x) < x1) & (np.abs(z - arm_z) < 0.2)
    thick = lambda m: (z[m].max() - z[m].min()) if m.any() else 0.0
    t_arm = np.median([thick(sl(a, a + 0.01)) for a in np.linspace(0.62 * tip, 0.8 * tip, 6)])
    # the shoulder: rays from the front just under the armpit, stepping outward; the torso ends where a ray misses
    # or lands well behind the chest (on hair hanging down the back, or nothing)
    shoulder_x = 0.25 * tip
    under = arm_z - 1.2 * t_arm
    front0 = None
    for a in np.arange(0.0, 0.6 * tip, 0.004):
        hit = [tree.ray_cast(Vector((sg * a, -2.0, under)), Vector((0, 1, 0)))[0] for sg in (1, -1)]
        ys = [h.y for h in hit if h is not None]
        if front0 is None and ys:
            front0 = min(ys)
        if len(ys) < 2 or max(ys) - front0 > 0.06:
            shoulder_x = max(0.08 * tip, a - 0.01)
            break
    # never further out than this (wide kimono sleeves hanging under the arm read as torso: the shoulder landed half way
    # along the sleeve and the arms came only half down, Toshi and Ume, 7 Dec)
    # the shoulder from the waist (the owner, 7 Dec: the spirits' shoulders were wrong: the old search above stepped
    # out along wide sleeves, capes, manes and wings): the narrowest the body is between the hips and the arms, seen
    # from the front (a ray that lands well behind the front of the body is a cape or a shell on the back, not the
    # body), and the shoulder a little outside it
    front_y = front0 if front0 is not None else 0.0
    widths = []
    for zz in np.linspace(j_hip_guess(z, arm_z) + 0.04, arm_z - 0.08, 9):
        half = 0.0
        for a in np.arange(0.0, 0.3, 0.004):
            hit = [tree.ray_cast(Vector((sg * a, -2.0, zz)), Vector((0, 1, 0)))[0] for sg in (1, -1)]
            if any(h is None or h.y > front_y + 0.09 for h in hit):
                break
            half = a
        if half > 0.02:
            widths.append(half)
    waist = min(widths) if widths else shoulder_x / 1.15
    # the shoulder joint near the neck, for everyone (the owner, 7 Dec: "the shoulder should be near the neck, the
    # problem comes from putting the shoulder too far from the neck": the cloth between the neck and a far joint
    # stayed level as a shelf when the arm came down)
    shoulder_x = shoulder if shoulder is not None else float(np.clip(SHOULDER_OF_WAIST * waist, 0.05, 0.09))
    torso_x = float(np.clip(1.15 * waist, 0.06, 0.13))  # (the torso's edge: where sleeves, wings and locks begin)
    # the wrist: where a sleeve ends (the slice thins sharply toward the tip), else a fifth of the arm from the tip
    wrist_x = tip - 0.2 * (tip - shoulder_x)
    prof = [(a, thick(sl(a, a + 0.008))) for a in np.arange(tip - 0.012, shoulder_x + 0.4 * (tip - shoulder_x), -0.004)]
    hand_t = np.median([t for a, t in prof[:3]]) if prof else t_arm
    for a, t in prof:
        if t > 1.7 * hand_t:
            wrist_x = a + 0.004
            break
    # the neck: the face's front comes furthest forward (nose, cheeks); below it, the front of the figure sinks in
    # most under the chin (above a collar or the chest): rays straight down the middle, from the front
    def front(zz):
        ys = [h.y for h in (tree.ray_cast(Vector((xx, -2.0, zz)), Vector((0, 1, 0)))[0] for xx in (-0.012, 0.0, 0.012)) if h is not None]
        return min(ys) if ys else None
    zs_ = np.arange(arm_z + 0.01, 0.95, 0.004)
    fr = [(zz, front(zz)) for zz in zs_]
    fr = [(zz, f) for zz, f in fr if f is not None]
    face_z = min((f, zz) for zz, f in fr if zz > arm_z + 0.06)[1]
    below = [(f, zz) for zz, f in fr if zz < face_z - 0.02]
    neck_z = float(max(below)[1]) if below else arm_z + 0.06
    # the hips: just above the crotch for trousers; for a robe, about 0.55 of the shoulders
    crotch = None
    for zz in np.arange(0.12, arm_z * 0.75, 0.005):
        m = (np.abs(z - zz) < 0.004) & (np.abs(x) < 0.012)
        if m.any():
            crotch = float(zz)
            break
    hip_z = max(0.52 * arm_z, (crotch + 0.04) if crotch and crotch < 0.62 * arm_z else 0.0)
    root = (np.abs(x) > 0.62 * tip) & (np.abs(x) < 0.7 * tip)
    end = np.abs(x) > 0.92 * tip
    root = (np.abs(x) > 0.72 * tip) & (np.abs(x) < 0.78 * tip)
    drop = math.degrees(math.atan2(float(z[root].max() - z[end].max()), 0.17 * tip))  # the arms' top line
    feet = z < 0.035
    foot_x = float(np.median(np.abs(x[feet])))
    toe_y = float(y[feet].min())
    # the arms' slope (Kappa-kun holds his arms up at an angle): a straight line through the arm's middle, height
    # against distance out; flat (0) unless clearly sloped
    # (measured from the hands' height against the arm's middle: hanging sleeves tilted a straight-line fit)
    hands = np.abs(x) > 0.93 * tip
    mid = (np.abs(x) > 0.5 * tip) & (np.abs(x) < 0.65 * tip) & (np.abs(z - arm_z) < 0.12)
    slope = 0.0
    if waist_shoulder and hands.sum() > 5 and mid.sum() > 5:  # (the specials and spirits only)
        slope = (float(np.median(z[hands])) - float(np.median(z[mid]))) / (0.365 * tip)
        slope = float(slope) if 0.3 < abs(slope) < 1.2 else 0.0
    # D194: the arm's own centre line front to back (the bones laid along it, not on the body's middle plane)
    on_arm = (np.abs(x) > 0.62 * tip) & (np.abs(x) < 0.85 * tip) & (np.abs(z - arm_z) < 0.6 * t_arm)
    arm_y = float(np.median(y[on_arm])) if on_arm.sum() > 10 else 0.0
    arm_y = float(np.clip(arm_y, -0.04, 0.04))
    return {"arm_y": arm_y, "tip": float(tip), "arm_z": arm_z, "arm_thick": float(t_arm), "arm_slope": slope, "shoulder_x": float(shoulder_x), "torso_x": torso_x, "wrist_x": float(wrist_x),
            "neck_z": neck_z, "hip_z": hip_z, "crotch": crotch, "foot_x": foot_x, "toe_y": toe_y,
            "top": float(z.max()), "arm_drop_deg": round(drop, 1)}


def centre_on_feet(body):
    """D1111: moves the mesh so the middle of its feet (the lowest 4% of it, side to side and front to back) is at
    x = y = 0: the body's own middle, where a tail or a bag to one side pulls the bounding box off it."""
    co = np.array([vv.co for vv in body.data.vertices])
    low = co[:, 2] < co[:, 2].min() + 0.04 * (co[:, 2].max() - co[:, 2].min())
    shift = np.array([(co[low, 0].max() + co[low, 0].min()) / 2, (co[low, 1].max() + co[low, 1].min()) / 2, 0.0])
    for vv, c in zip(body.data.vertices, co):
        vv.co = Vector(c - shift)
    body.data.update()
    return [round(float(v), 4) for v in shift]


def fit_rig(rig, j, s):
    """Lays the shared skeleton's bones on the measured joints (`s`: model units per measured unit)."""
    V = lambda xx, yy, zz: Vector((xx * s, yy * s, zz * s))
    hip_x = j["foot_x"] * 0.85
    ank, knee_z = 0.06, (j["hip_z"] + 0.06) * 0.5
    chest_z = j["hip_z"] + 0.62 * (j["arm_z"] - j["hip_z"])
    bones = {"hips": (V(0, 0, j["hip_z"] - 0.02), V(0, 0, j["hip_z"] + 0.05)),
             "spine": (V(0, 0, j["hip_z"] + 0.05), V(0, 0, chest_z)),
             "chest": (V(0, 0, chest_z), V(0, 0, j["neck_z"])),
             "head": (V(0, 0, j["neck_z"]), V(0, 0, j["neck_z"] + 0.6 * (j["top"] - j["neck_z"])))}
    for sg, side in ((-1, "r"), (1, "l")):  # its right at -X
        sh, wr, tip = j["shoulder_x"], j["wrist_x"], j["tip"]
        el = sh + 0.5 * (wr - sh)
        az = j["arm_z"]
        sl = j.get("arm_slope", 0.0)
        # the arm turns about a line toward the top of the arm, not its middle (the owner, 7 Dec: shoulders looked
        # wrong in idle on Fumi, Sakura, Chiyo, Ume, Byakko...; turning about the middle swung the top of a wide
        # sleeve up into a square shelf by the neck); always under the chin
        up = max(0.0, min(SHOULDER_UP * j["arm_thick"], 0.035, j["neck_z"] - 0.03 - az))
        zf = lambda xx: az + up + sl * (xx - 0.62 * tip)  # (the arm's height at a distance out: flat unless sloped)
        hx = wr + 0.3 * (tip - wr)
        ay = j.get("arm_y", 0.0)  # (D194: along the arm's own centre, front to back)
        bones.update({f"upperarm.{side}": (V(sg * sh, ay * 0.5, zf(sh)), V(sg * el, ay, zf(el))),
                      f"lowerarm.{side}": (V(sg * el, ay, zf(el)), V(sg * wr, ay, zf(wr))),
                      f"wrist.{side}": (V(sg * wr, ay, zf(wr)), V(sg * hx, ay, zf(hx))),
                      f"hand.{side}": (V(sg * hx, ay, zf(hx)), V(sg * tip, ay, zf(tip))),
                      f"upperleg.{side}": (V(sg * hip_x, 0, j["hip_z"]), V(sg * j["foot_x"], -0.005, knee_z)),
                      f"lowerleg.{side}": (V(sg * j["foot_x"], -0.005, knee_z), V(sg * j["foot_x"], 0, ank)),
                      f"foot.{side}": (V(sg * j["foot_x"], 0, ank), V(sg * j["foot_x"], j["toe_y"] * 0.6, 0.02)),
                      f"toes.{side}": (V(sg * j["foot_x"], j["toe_y"] * 0.6, 0.02), V(sg * j["foot_x"], j["toe_y"], 0.02))})
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    eb = rig.data.edit_bones
    for name, (head, tail) in bones.items():
        eb[name].head, eb[name].tail = head, tail
        eb[name].roll = 0.0
    eb["root"].head, eb["root"].tail = Vector((0, 0, 0)), bones["hips"][0]
    for name in ("handslot.l", "handslot.r"):
        if name in eb:
            eb.remove(eb[name])
    bpy.ops.object.mode_set(mode="OBJECT")
    for b in rig.data.bones:
        b.use_deform = b.name != "root"


# --- 4: the face ------------------------------------------------------------------------------------------------

def jaw_step(tex, near, s):
    """The chin's underside: going down the middle from the front, where the surface steps back from the face to
    the neck (the first step of more than 2.5% of the height, from just above `near` to 6.5% below it: the jaw's curve
    is a few percent above the chin). None if there is none (a beard)."""
    zs = np.arange(near + 0.03 * s, near - 0.065 * s, -0.005 * s)
    ys = []
    for zz in zs:
        hit = tex.tree.ray_cast(Vector((0.0, -3.0 * s, zz)), Vector((0, 1, 0)))[0]
        ys.append(hit.y if hit is not None else 9.0 * s)
    for i in range(len(ys) - 1):
        if ys[i + 1] - ys[i] > 0.025 * s:
            return float(zs[i])
    return None


def face_region(tex, j, s, chin_at=None):
    """The bare skin of the face seen from the front (rays, coloured by the texture): its width, its chin and its
    centre (model units). The chin is the lowest row joined to the cheeks that is still most of their width (a bare
    neck below it is narrow, a collar or beard is not skin). Sets j["neck_z"] at the chin."""
    # the face's own skin colour: the first skin-coloured point straight down the middle from the top
    # the face's own skin colour: the most common skin-like colour straight down the middle (not the first: white
    # hair and straw hats pass for skin, but cover fewer rows than the face)
    start = (j.get("crown_at") or j["top"]) * s
    seen = []
    for zz in np.arange(start, j["arm_z"] * s, -0.005 * s):
        hs = tex.hits(Vector((0.0, -3.0 * s, zz)), Vector((0, 1, 0)), most=1)
        if hs:
            c = tex.colour(*tex.uv_at(hs[0][1], hs[0][0]))
            if (is_skin(c) and c[0] - c[1] > 0.1) or (j.get("skin_any") and np.mean(c) > 0.25):
                seen.append(np.array(c))  # (skin_any: a blue or red oni's face is its own colour)
    ref = max(seen, key=lambda c: sum(float(np.abs(o - c).max()) < 0.07 for o in seen)) if seen else None
    if ref is None:
        return None
    j["skin"] = [round(float(x), 3) for x in ref]
    near = lambda c: float(np.abs(c - ref).max()) < 0.07 and (c[0] - c[1] > 0.12 or j.get("skin_any"))  # not cream
    # cloth, not white hair
    rows = []
    xs_all = np.linspace(-0.22 * s, 0.22 * s, 67)
    mid = len(xs_all) // 2
    step = 0.006 * s
    for zz in np.arange((j["arm_z"] - 0.02) * s, j["top"] * s, step):
        ok = []
        for xx in xs_all:
            hs = tex.hits(Vector((xx, -3.0 * s, zz)), Vector((0, 1, 0)), most=1)
            ok.append(bool(hs) and near(tex.colour(*tex.uv_at(hs[0][1], hs[0][0]))))
        # the skin around the middle, bridging small gaps (a nose, a moustache, the bridge of glasses)
        idx = [i for i, o in enumerate(ok) if o]
        if not idx:
            continue
        runs, cur = [], [idx[0]]
        for i in idx[1:]:
            if i - cur[-1] <= 4:
                cur.append(i)
            else:
                runs.append(cur)
                cur = [i]
        runs.append(cur)
        run = min(runs, key=lambda r: 0 if r[0] <= mid <= r[-1] else min(abs(r[0] - mid), abs(r[-1] - mid)))
        if not (run[0] - 4 <= mid <= run[-1] + 4) or len(run) < 2:
            continue
        rows.append((float(zz), float(xs_all[run[0]]), float(xs_all[run[-1]])))
    rows = [r for r in rows if r[0] > j["arm_z"] * s]  # above the shoulders (a V-neck's skin is below them)
    if chin_at is not None:  # the chin given (CAST): the face is the skin from there up
        rows = [r for r in rows if r[0] >= chin_at * s - step]
    if not rows:
        return None
    # the face: the widest skin row (the cheeks) and the rows joined to it; the chin is where the skin narrows into
    # the neck (or stops at a collar or beard) going down from the cheeks
    widths = [r[2] - r[1] for r in rows]
    near = [i for i, r in enumerate(rows) if chin_at is None or r[0] <= (chin_at + 0.2) * s]
    ci = max(near or [0], key=lambda i: widths[i])
    width = widths[ci]
    lo = ci
    while lo > 0 and rows[lo - 1][0] > rows[lo][0] - 2.5 * step and widths[lo - 1] >= 0.6 * width:
        lo -= 1
    hi = ci
    while hi < len(rows) - 1 and rows[hi + 1][0] < rows[hi][0] + 2.5 * step:
        hi += 1
    if chin_at is not None:
        lo = 0
    face = [r for r in rows[lo:hi + 1] if r[2] - r[1] >= 0.5 * width]
    chin = rows[lo][0] if chin_at is None else chin_at * s
    if not j.get("beard"):  # the skin narrows at the jaw's curve; the chin's underside is the step back to the neck
        chin = jaw_step(tex, chin, s) or chin
    j["neck_z"] = chin / s
    cx = float(np.median([(r[1] + r[2]) / 2 for r in face])) if face else 0.0
    return {"width": width, "chin": chin, "cx": cx, "top": max(r[0] for r in face) if face else chin + width,
            "skin_ref": j["skin"], "rows": face, "beard": bool(j.get("beard"))}


FACE_CARD_WIDTH = 0.85  # of the head's widest: the card at most this wide
FACE_MIN_WIDTH = 0.72   # and at least this (the owner, 7 Dec: "big head needs big eyes")
FACE_SKIN_WIDTH = 1.25  # x the bare skin's width at the eyes
FACE_MIN_OF_HEIGHT = 0.62  # and at least this of the head's height ("long heads need big eyes too")
EYE_IN_SKIN = 0.42      # the eyes this far up the bare face (chin to hairline)
EYE_LOW, EYE_HIGH = 0.22, 0.33  # in head heights above the chin (the owner, 7 Dec: lower on big round heads, higher
# on long faces: the bare face's own height decides within these)
EYE_FLOOR = 0.19        # the eyes go no lower than this to clear a low fringe
EYE_X = 0.235           # (D194, the Hana style) each eye's centre from the middle, in card widths (paint_cards: ex)
EYE_REACH = 0.135       # the top of an eye with its lashes above the eye line, in card widths
WRAP_DEPTH = 0.75       # the card's wrapping axis this far (head widths) behind the front of the face
MOUTH_DROP = 0.25       # the mouth below the eye line, in card widths (paint_cards: y 0.654 on the card)
EYE_LINE = 0.27         # the eyes' height above the chin, in head heights (the owner, 7 Dec: "lower on the head, anime look")


def head_size(body, region, j, s, crown):
    """The head's height (chin to crown, a hat or bun left out: at most 1.3 x its width) and its width (the
    silhouette, hair included), model units; added to `region`."""
    co = np.array([vv.co for vv in body.data.vertices])
    chin = region["chin"]
    top = (crown if crown is not None else j["top"]) * s
    height = top - chin
    # the widest the head gets between a fifth and three fifths of the way up (temples, cheeks, hair at the sides),
    # within its own span (T-posed arms level with a short neck are not the head)
    upto = 0.45 if crown is not None else 0.6  # (under a hat's brim)
    band = co[(co[:, 2] > chin + 0.2 * height) & (co[:, 2] < chin + upto * height)
              & (np.abs(co[:, 0] - region["cx"]) < 0.62 * height)]
    width = float(np.ptp(band[:, 0])) if len(band) else region["width"]
    height = min(height, 1.3 * width)  # a bun, bow or topknot left out
    region["head_height"], region["head_width"] = float(height), float(width)
    return region


def lay_face(cid, body, rig, tex, region, size_k, lift_k, on_front=False, keep_eyes=False, fixed=None):
    """The face card, bound to the head bone: placed from the bare skin (the owner, 7 Dec: "the face position and size
    need to fit the head"), wrapped round the head (each point projected out from a vertical axis through the head's centre, so the far eye
    still lies on the surface when the game camera looks from the side: "eyes scratched on the side"), the eyes kept
    below the hairline (else the hair mask cut them: Hiro, Masa), with the fringe mask written along the same rays."""
    H, chin, hw = region["head_height"], region["chin"], region["head_width"]
    skin = np.asarray(region.get("skin_flat", region["skin_ref"]))
    face_skin = lambda loc, idx: float(np.abs(np.asarray(tex.colour(*tex.uv_at(idx, loc))) - skin).max()) < 0.2
    cx = region["cx"]
    # the eyes a little under half way up the bare face (chin to hairline), lower on big heads
    top = min(region["top"], chin + 0.7 * H)
    cz = chin + float(np.clip(EYE_IN_SKIN * (top - chin), EYE_LOW * H, EYE_HIGH * H)) + lift_k * H
    rows = region.get("rows") or []
    near = min(rows, key=lambda r: abs(r[0] - cz), default=None)
    skin_w = (near[2] - near[1]) if near else region["width"]
    if on_front:  # (modelled spectacles: sized to sit in them, the size given per character)
        w = float(np.clip(FACE_SKIN_WIDTH * skin_w, max(FACE_MIN_WIDTH * hw, FACE_MIN_OF_HEIGHT * H),
                          max(FACE_CARD_WIDTH * hw, FACE_MIN_OF_HEIGHT * H))) * size_k
    else:
        w = min(FACE_COVER * hw, FACE_COVER_SKIN * skin_w)
    # the hairline above the eyes: going up from the eye line at each eye, the first point where hair (a brim, a
    # band) is in front of the skin
    def hairline(width):
        found = chin + H
        for side in (-1, 1):
            for zz in np.arange(cz, chin + H, 0.01 * H):
                hs = tex.hits(Vector((cx + side * EYE_X * width, -50.0, zz)), Vector((0, 1, 0)), most=1)
                if hs and not face_skin(*hs[0]):
                    found = min(found, float(zz))
                    break
        return found
    if fixed:  # (an object spirit: its eye line and card width given, OBJECTS)
        cz, w = fixed
        on_front, keep_eyes = True, False
    if keep_eyes:  # the model's own painted eyes set the eye line: thin dark lines with skin above and below
        found = []
        for zz in np.arange(chin + 0.12 * H, chin + 0.6 * H, 0.005 * H):
            for xx in np.linspace(cx - 0.3 * hw, cx + 0.3 * hw, 25):
                hs = tex.hits(Vector((xx, -50.0, zz)), Vector((0, 1, 0)), most=1)
                if not hs or float(np.asarray(tex.colour(*tex.uv_at(hs[0][1], hs[0][0]))).mean()) > 0.4:
                    continue
                around = [tex.hits(Vector((xx, -50.0, zz + dz)), Vector((0, 1, 0)), most=1) for dz in (0.04 * H, -0.04 * H)]
                if all(h and face_skin(*h[0]) for h in around):
                    found.append(float(zz))
        if found:
            cz = float(np.median(found)) + lift_k * H
    elif not on_front and not fixed:
        hl = hairline(w)
        room = lambda width: hl - 0.02 * H - EYE_REACH * width  # where the eye line can be at most
        if cz > room(w):  # first lower the face, not below EYE_FLOOR
            cz = max(room(w), chin + EYE_FLOOR * H)
        # (never smaller: the face keeps its 80%; the fringe mask never hides the eyes)
    if not fixed and on_front:  # the mouth stays above the chin (glasses faces; the others keep their 80%)
        w = max(min(w, (cz - chin - 0.02 * H) / MOUTH_DROP), 0.9 * w if lift_k < 0 else 0.0)
    elif not fixed:  # (D194: the Hana mouth sits lower: the card no wider than keeps it on the face, at least 75%)
        w = max(min(w, (cz - chin - 0.03 * H) / MOUTH_DROP), 0.75 * w)
    # the head's centre: behind the front of the face at eye level by about half the head's width
    hs = tex.hits(Vector((cx, -50.0, cz)), Vector((0, 1, 0)), most=1)
    front_y = hs[0][0].y if hs else 0.0
    # (further back than the head's real centre: a gentler wrap keeps the far eye in view from the game camera's
    # three-quarter angle, the owner, 7 Dec: "a lot of them are missing eyes")
    centre = Vector((cx, front_y + WRAP_DEPTH * hw, chin + 0.45 * H))
    seg = 16
    dirs = np.zeros((seg + 1, seg + 1, 3))
    dist = np.full((seg + 1, seg + 1), np.nan)
    for jj in range(seg + 1):
        for ii in range(seg + 1):
            zz = cz + (jj / seg - 0.5) * w
            p = Vector((cx + (ii / seg - 0.5) * w, front_y, zz))
            # wrapped round a vertical axis through the head's centre: each point keeps its height (a ray from one
            # centre point slid the mouth down the receding chin), only turning round to the sides
            axis = Vector((centre.x, centre.y, zz))
            d = (p - axis).normalized()
            dirs[jj, ii] = d
            hs = tex.hits(axis + d * 4.0 * H, -d)
            if not hs:
                continue
            pick = hs[0][0]
            behind = next((loc for loc, idx in hs if face_skin(loc, idx)), None)
            # behind a fringe only (a skin hit much deeper is the inside of the head), and on the first surface where
            # CAST says so (modelled glasses)
            # (a beard below the nose: the card stays on it, so the mouth shows under the moustache: Iwao)
            on_beard = region.get("beard") and zz < cz - 0.08 * w
            if behind is not None and (pick - behind).length < 0.12 * w and not on_front and not on_beard:
                pick = behind
            dist[jj, ii] = (pick - axis).length
    # below the chin a ray meets the chest: those rows keep the chin row's distance
    chin_row = int(np.clip(np.ceil((chin - (cz - w / 2)) / w * seg), 0, seg))
    for jj in range(chin_row):
        dist[jj] = dist[chin_row]
    fill = np.nanmedian(dist) if np.isfinite(dist).any() else 0.5 * hw
    dist = np.where(np.isfinite(dist), dist, fill)
    for _ in range(2):  # soften the steps where the card goes from skin onto a fringe
        d_ = dist.copy()
        d_[1:-1, 1:-1] = (dist[1:-1, 1:-1] * 4 + dist[:-2, 1:-1] + dist[2:, 1:-1] + dist[1:-1, :-2] + dist[1:-1, 2:]) / 8
        dist = d_
    gap = 0.006 * w / 0.3
    mesh = bpy.data.meshes.new("Face")
    obj = bpy.data.objects.new("Face", mesh)
    bpy.context.scene.collection.objects.link(obj)
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    grid = []
    for jj in range(seg + 1):
        row = []
        for ii in range(seg + 1):
            zz = cz + (jj / seg - 0.5) * w
            at = Vector((centre.x, centre.y, zz)) + Vector(dirs[jj, ii]) * (dist[jj, ii] + gap)
            row.append((bm.verts.new(at), (ii / seg, jj / seg)))
        grid.append(row)
    for jj in range(seg):
        for ii in range(seg):
            quad = [grid[jj][ii], grid[jj][ii + 1], grid[jj + 1][ii + 1], grid[jj + 1][ii]]
            f = bm.faces.new([q[0] for q in quad])
            f.smooth = True
            for loop, q in zip(f.loops, quad):
                loop[uvl].uv = q[1]
    bm.to_mesh(mesh)
    bm.free()
    if not on_front:
        write_fringe_mask(cid, tex, centre, front_y, cx, cz, w, face_skin)
    mesh.materials.append(face_material(cid))
    obj.parent = rig
    obj.vertex_groups.new(name="head").add(range(len(mesh.vertices)), 1.0, "REPLACE")
    obj.modifiers.new("Rig", "ARMATURE").object = rig
    return obj, {"width_m": w, "centre": [cx, cz]}


MASK_CELL = 15  # the face atlas's spare cell (4 x 4; face_layers.gdshader FRINGE_MASK)


def write_fringe_mask(cid, tex, centre, front_y, cx, cz, w, face_skin, n=64):
    """Where hair (a brim, a beard) lies over the face, along the card's own rays from the head's centre, as a mask in
    the face atlas's spare cell: the face shader hides the painted face there, so hair always stays in front (the
    owner, 7 Dec). White = the face shows."""
    m = np.ones((n, n))
    H = 4.0 * w
    for jj in range(n):
        for ii in range(n):
            zz = cz + ((jj + 0.5) / n - 0.5) * w
            p = Vector((cx + ((ii + 0.5) / n - 0.5) * w, front_y, zz))
            axis = Vector((centre.x, centre.y, zz))
            d = (p - axis).normalized()
            hs = tex.hits(axis + d * H, -d, most=1)
            if hs and not face_skin(*hs[0]):
                m[jj, ii] = 0.0

    def grow(a, hide):  # 3 x 3 min (hide=True: hidden grows) or max
        p_ = np.pad(a, 1, mode="edge")
        st = np.stack([p_[y:y + n, x:x + n] for y in range(3) for x in range(3)])
        return st.min(0) if hide else st.max(0)
    m = grow(grow(m, False), True)  # specks of paint never hide the face
    m = grow(grow(m, True), False)
    m = grow(m, True)  # and a little more round the hair (the game camera looks from above and the side)
    k = np.ones(3) / 3  # a soft edge
    m = np.apply_along_axis(lambda r: np.convolve(np.pad(r, 1, mode="edge"), k, "valid"), 0, m)
    m = np.apply_along_axis(lambda r: np.convolve(np.pad(r, 1, mode="edge"), k, "valid"), 1, m)
    path = os.path.abspath(FACE_PNG.format(id=cid))
    img = bpy.data.images.load(path)
    W, Hh = img.size
    cell = W // 4
    px = np.array(img.pixels[:], dtype=np.float32).reshape(Hh, W, 4)
    big = np.kron(m, np.ones((cell // n, cell // n)))  # rows bottom-up like the card's (Blender's pixels too)
    col, row = MASK_CELL % 4, MASK_CELL // 4  # row counted from the top of the picture
    y0 = Hh - (row + 1) * cell
    px[y0:y0 + cell, col * cell:(col + 1) * cell, 0:3] = big[..., None]
    px[y0:y0 + cell, col * cell:(col + 1) * cell, 3] = 1.0
    img.pixels = px.ravel()
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    return float(1.0 - m.mean())


def face_material(cid):
    """"FaceLayers__<atlas>": the layered painted face (ToonMaterials -> face_layers.gdshader), embedded in the model."""
    atlas = FACE_ATLAS.format(id=cid)
    m = bpy.data.materials.new("FaceLayers__" + atlas)
    m.use_nodes = True
    nt = m.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.abspath(FACE_PNG.format(id=cid)))
    bsdf = nt.nodes.get("Principled BSDF")
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    return m


def erase_painted_face(tex, region, path):
    """D194, redone D199 (the owner: "Hana face is not good removing the face, and it scratches the hair too"): a model
    with a face Tripo painted on (the new Hana). The painted eyes, brows and mouth go, so only the layered face card
    shows; the hair is never touched.
    Tripo's texture keeps the face in many scattered pieces, so the face is read where it is whole: seen from the
    front, on a fine grid. There every mark that is not skin is grouped with the marks it touches:
    - a group that runs out past the bare skin's outline (the fringe, its strands, the hair at the sides) is hair and
      stays;
    - a group wholly inside it (an eye, a brow, the mouth, a freckle) is erased: first the marks not of the hair's
      colour, then any mark on its own, then the dark lines hugging what went (lashes touching the fringe).
    Only the texels under the erased points change, to the colour of the skin round them (no blocks).
    Saves the texture to `path`; returns how many points were erased."""
    skin = np.asarray(region.get("skin_flat", region["skin_ref"]))
    H, chin = region["head_height"], region["chin"]
    rows = sorted(region.get("rows") or [])
    if not rows:
        return None
    zs_rows = np.array([r[0] for r in rows])
    x_lo, x_hi = min(r[1] for r in rows) - 0.06 * H, max(r[2] for r in rows) + 0.06 * H
    z_lo, z_hi = rows[0][0] - 0.03 * H, chin + 0.9 * H
    step = H / 900.0  # (fine enough that every texel of a mark is under a point)
    gx = np.arange(x_lo, x_hi, step)
    gz = np.arange(z_lo, z_hi, step)
    h, w = len(gz), len(gx)
    col = np.zeros((h, w, 3))
    uvs = np.full((h, w, 2), -1.0)
    valid = np.zeros((h, w), dtype=bool)
    inside = np.zeros((h, w), dtype=bool)
    # each row as wide as the widest within a band round it (a painted eye cut its row short: the outline then ran
    # through the eye)
    band = 0.12 * H
    lefts = np.array([min(r2[1] for r2 in rows if abs(r2[0] - r[0]) < band) for r in rows])
    rights = np.array([max(r2[2] for r2 in rows if abs(r2[0] - r[0]) < band) for r in rows])
    for j, zz in enumerate(gz):
        # the outline between the measured rows (the painted eyes broke some rows: no gaps where they are)
        left, right = float(np.interp(zz, zs_rows, lefts)), float(np.interp(zz, zs_rows, rights))
        for i, xx in enumerate(gx):
            hs = tex.hits(Vector((xx, -50.0, zz)), Vector((0, 1, 0)), most=1)
            if not hs:
                continue
            u, v = tex.uv_at(hs[0][1], hs[0][0])
            uvs[j, i] = (u, v)
            col[j, i] = tex.colour(u, v)
            valid[j, i] = True
            inside[j, i] = left < xx < right and rows[0][0] < zz < chin + 0.85 * H
    mark = valid & (np.abs(col - skin).max(axis=2) > 0.14)
    outer = mark & ~inside
    hair = np.median(col[outer], axis=0) if outer.any() else np.array([0.15, 0.1, 0.08])
    hairish = mark & (np.abs(col - hair).max(axis=2) < 0.16)

    def groups(of):
        seen = np.zeros_like(of)
        found = []
        for sy in range(h):
            for sx in range(w):
                if not of[sy, sx] or seen[sy, sx] or not inside[sy, sx]:
                    continue
                group, stack, out = [], [(sy, sx)], False
                seen[sy, sx] = True
                while stack:
                    y, x = stack.pop()
                    group.append((y, x))
                    if not inside[y, x] or y in (0, h - 1) or x in (0, w - 1):
                        out = True
                    for dy in (-1, 0, 1):
                        for dx in (-1, 0, 1):
                            ny, nx = y + dy, x + dx
                            if 0 <= ny < h and 0 <= nx < w and of[ny, nx] and not seen[ny, nx]:
                                seen[ny, nx] = True
                                stack.append((ny, nx))
                found.append((group, out))
        return found

    # the cells next to the hair's colour (a group lying mostly along them is the hair's soft edge, not a mark)
    by_hair = hairish.copy()
    by_hair[1:, :] |= hairish[:-1, :]; by_hair[:-1, :] |= hairish[1:, :]
    by_hair[:, 1:] |= hairish[:, :-1]; by_hair[:, :-1] |= hairish[:, 1:]
    by_hair &= ~hairish
    erase = np.zeros_like(mark)
    for group, out in groups(mark & ~hairish):
        if out:
            continue
        edge = sum(1 for y, x in group if by_hair[y, x]) / len(group)
        if edge > 0.6:
            continue  # (the soft edge of a strand: the fringe keeps its outline)
        for y, x in group:
            erase[y, x] = True
    for group, out in groups(mark):
        if not out:
            for y, x in group:
                erase[y, x] = True
    near = erase.copy()
    for _ in range(4):
        g = near.copy()
        g[1:, :] |= near[:-1, :]; g[:-1, :] |= near[1:, :]; g[:, 1:] |= near[:, :-1]; g[:, :-1] |= near[:, 1:]
        near = g & (mark | erase) & inside
    erase |= near
    # the skin round each erased point, spread in from the edges (in the front view, where the face is whole)
    known = valid & ~erase & ~mark
    fill = col.copy()
    for _ in range(80):
        todo = erase & ~known
        if not todo.any():
            break
        acc = np.zeros_like(fill)
        n = np.zeros((h, w))
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            acc += np.roll(np.roll(fill * known[..., None], dy, 0), dx, 1)
            n += np.roll(np.roll(known, dy, 0), dx, 1)
        got = todo & (n > 0)
        fill[got] = acc[got] / n[got][:, None]
        known = known | got
    fill[erase & ~known] = skin
    px = tex.px.copy()
    if os.environ.get("ERASE_DEBUG"):  # (the front view: the face's outline blue, marks green, erased red)
        dbg = np.zeros((h, w, 4)); dbg[..., 3] = 1
        dbg[..., :3] = col * 0.6
        dbg[inside, 2] += 0.3
        dbg[mark, 1] = 0.7
        dbg[erase, 0] = 1.0
        di = bpy.data.images.new("dbg", w, h, alpha=True); di.pixels = np.clip(dbg, 0, 1).ravel()
        di.filepath_raw = os.environ["ERASE_DEBUG"]; di.file_format = "PNG"; di.save()
    W, Ht = tex.w, tex.h
    for y, x in zip(*np.nonzero(erase)):
        u, v = uvs[y, x]
        X, Y = min(W - 1, int(u * W)), min(Ht - 1, int(v * Ht))
        c = fill[y, x]
        px[Y, X, :3] = c  # (only the texel under the point: its neighbours in the texture may be another piece)
    img = bpy.data.images.new("erased", tex.w, tex.h, alpha=True)
    img.pixels = px.ravel()
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    # where the painted face was, seen from the front: smooth_face smooths the carvings there and nowhere else
    ey, ex = np.nonzero(erase)
    region["erased_points"] = [(float(gx[x]), float(gz[y])) for y, x in zip(ey[::2], ex[::2])]
    return int(erase.sum())


def smooth_face(body, tex, region, rounds=40):
    """D194: a model with its eyes, brows and mouth carved into the face (the new Hana): the bare skin facing front,
    inside the face's outline, relaxed smooth (its edge held, so it blends into the cheeks and the hairline), or the
    lit carvings show round the card's eyes. Returns how many vertices were smoothed."""
    import bmesh as _bm
    skin = np.asarray(region.get("skin_flat", region["skin_ref"]))
    H, hw, chin = region["head_height"], region["head_width"], region["chin"]
    rows = sorted(region.get("rows") or [])
    if not rows:
        return 0
    zs = np.array([r[0] for r in rows])
    uv = body.data.uv_layers.active.data
    col = np.zeros((len(body.data.vertices), 3))
    for loop in body.data.loops:
        u, v = uv[loop.index].uv
        col[loop.vertex_index] = tex.colour(u, v)
    co = np.array([vv.co for vv in body.data.vertices])
    crown = co[:, 2] > co[:, 2].max() - 0.04 * H
    hair = np.median(col[crown & (np.abs(co[:, 0] - region["cx"]) < 0.3 * hw)], axis=0) if crown.any() else None
    # D199 (the owner: "it scratches the hair too"): only the skin, never the hair. The painted face is already
    # erased to skin here, so skin-coloured means face; every point a ring away from anything else (a fringe strand,
    # its edge) stays too, so the sculpted fringe keeps its shape.
    ok = np.abs(col - skin).max(1) < 0.12
    bm = _bm.new()
    bm.from_mesh(body.data)
    bm.verts.ensure_lookup_table()
    # every point within a short distance of the hair (seen from the front) stays as it is: smoothing pushed the
    # skin out over the fringe's tips
    from mathutils.kdtree import KDTree as _KD
    hair_pts = [vt for vt in bm.verts if not ok[vt.index] and chin < vt.co.z < chin + H and vt.normal.y < 0.3]
    hair_tree = _KD(max(1, len(hair_pts)))
    for n, vt in enumerate(hair_pts):
        hair_tree.insert(Vector((vt.co.x, vt.co.z, 0.0)), n)
    hair_tree.balance()
    near_hair = {vt.index for vt in bm.verts if hair_pts and hair_tree.find(Vector((vt.co.x, vt.co.z, 0.0)))[2] < 0.035 * H}
    marks = None
    reach = 0.05 * H
    if region.get("erased_points"):
        from mathutils.kdtree import KDTree
        marks = KDTree(len(region["erased_points"]))
        for n, (mx, mz) in enumerate(region["erased_points"]):
            marks.insert(Vector((mx, mz, 0.0)), n)
        marks.balance()
    pick = []
    for vt in bm.verts:
        x, y, z = vt.co
        # (only round the painted face that was erased, where its eyes, nose and mouth are carved: the forehead stays
        # as sculpted; smoothing it pushed the skin out over the fringe's strands)
        if not (chin + 0.06 * H < z < chin + 0.9 * H) or vt.normal.y > 0.3 or not ok[vt.index] or vt.index in near_hair:
            continue
        if marks is not None and marks.find(Vector((x, z, 0.0)))[2] > reach:
            continue
        k = int(np.argmin(np.abs(zs - z)))
        if rows[k][1] + 0.04 * hw < x < rows[k][2] - 0.04 * hw:
            pick.append(vt)
    for _ in range(rounds):
        _bm.ops.smooth_vert(bm, verts=pick, factor=0.6, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(body.data)
    bm.free()
    body.data.update()
    return len(pick)


def flatten_face(body, tex, region, path, mode="face"):
    """Paints the face's skin colour over painted eyes, brows and mouth (the faces in an ellipse over the middle of
    the face, filled in texture space), so only the layered face shows; saves the texture to `path`."""
    w = region["width"]
    cx, cz = region["cx"], region["chin"] + 0.5 * w
    rx, rz = 0.42 * w, 0.4 * w
    if mode == "eyes":  # only the band of the eyes and brows (a painted beard or moustache stays)
        cz, rx, rz = region["chin"] + 0.62 * w, 0.46 * w, 0.2 * w
    elif mode == "lines":  # a narrow band at the eyes' height only (Okane's fringe strands above it stay hair)
        cz, rx, rz = region["chin"] + 0.27 * region["head_height"], 0.42 * region["head_width"], 0.07 * region["head_height"]
    elif mode == "cheeks":  # the cheeks and the lower face, under the eyes (no fringe comes this low)
        hh = region["head_height"]
        cz, rx, rz = region["chin"] + 0.12 * hh, 0.48 * region["head_width"], 0.17 * hh
    elif mode == "hood":  # the face inside a hood painted night-blue: the hood looks empty (the Ferryman)
        hh = region["head_height"]
        cz, rx, rz = region["chin"] + 0.45 * hh, 0.62 * region["head_width"], 0.62 * hh
    elif mode == "skin":  # the whole head, front and sides: only texels close to the skin colour (dust, grain)
        hh = region["head_height"]
        cz, rx, rz = region["chin"] + 0.45 * hh, 0.62 * region["head_width"], 0.62 * hh
    if mode in ("cheeks", "skin"):  # the face's measured skin (a sample could land on hair: Ishida's face went grey)
        skin = np.asarray(region.get("skin_flat", region["skin_ref"]))
    else:
        hs = tex.hits(Vector((cx + 0.3 * rx, -9.0, region["chin"] + 0.25 * w)), Vector((0, 1, 0)), most=1)
        skin = tex.colour(*tex.uv_at(hs[0][1], hs[0][0])) if hs else np.array([0.95, 0.8, 0.7])
    px = tex.px.copy()
    if mode == "lines":  # the share of skin-coloured texels within 9 px of each texel (a box filter on summed tables)
        ref = np.asarray(region["skin_ref"])
        sk = (np.abs(px[..., :3] - ref).max(-1) < 0.2).astype(np.float64)
        r_ = 9
        ii = np.pad(sk, ((r_ + 1, r_), (r_ + 1, r_))).cumsum(0).cumsum(1)
        skin_around = (ii[2 * r_ + 1:, 2 * r_ + 1:] - ii[:-2 * r_ - 1, 2 * r_ + 1:] - ii[2 * r_ + 1:, :-2 * r_ - 1]
                       + ii[:-2 * r_ - 1, :-2 * r_ - 1]) / float((2 * r_ + 1) ** 2)
    picks = []  # (a view into px, the texels to paint)
    for f in tex.bm.faces:
        c = f.calc_center_median()
        if ((c.x - cx) / rx) ** 2 + ((c.z - cz) / rz) ** 2 > 1.0 or f.normal.y > (0.5 if mode == "skin" else -0.2):
            continue
        uv = np.array([(l[tex.uv].uv.x * tex.w, l[tex.uv].uv.y * tex.h) for l in f.loops])
        x0, y0 = np.floor(uv.min(0)).astype(int) - 1
        x1, y1 = np.ceil(uv.max(0)).astype(int) + 1
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, tex.w - 1), min(y1, tex.h - 1)
        if x1 < x0 or y1 < y0:
            continue
        gy, gx = np.mgrid[y0:y1 + 1, x0:x1 + 1] + 0.5
        (ax, ay), (bx, by), (qx, qy) = uv
        den = (by - qy) * (ax - qx) + (qx - bx) * (ay - qy)
        if abs(den) < 1e-9:
            continue
        l1 = ((by - qy) * (gx - qx) + (qx - bx) * (gy - qy)) / den
        l2 = ((qy - ay) * (gx - qx) + (ax - qx) * (gy - qy)) / den
        inside = (l1 > -0.08) & (l2 > -0.08) & (1 - l1 - l2 > -0.08)  # a texel of margin: no seams of old paint
        sub = px[y0:y1 + 1, x0:x1 + 1]
        if mode == "eyes":  # only the painted lines (dark), never hair, brows or a beard (light)
            inside &= sub[..., :3].mean(-1) < 0.42
        elif mode == "lines":  # painted lines on the skin only: dark, and mostly skin around them (a fringe strand
            # is mostly hair around it, so it keeps its colour: the owner, 7 Dec)
            inside &= (sub[..., :3].mean(-1) < 0.38) & (skin_around[y0:y1 + 1, x0:x1 + 1] > 0.78)
        elif mode == "cheeks":  # only warm skin-like shades (blotches the repaint grouped with brown cloth, painted
            # lines): never dark hair, a white or grey beard, or red hair
            r, g, b = sub[..., 0], sub[..., 1], sub[..., 2]
            inside &= (r > g) & (g > b) & (r - b > 0.1) & (sub[..., :3].mean(-1) > 0.35) & (g > 0.3)
            # and near the face's own measured skin (Ishida: his glasses' and hair's browns are warm too, and his face
            # went dark)
            inside &= np.abs(sub[..., :3] - np.asarray(region["skin_ref"])).max(-1) < 0.25
        if mode == "hood":
            inside &= np.abs(sub[..., :3] - np.asarray(region["skin_ref"])).max(-1) < 0.2
        if mode == "skin":  # within a step of the face's skin (no hair, lips or cloth is this close)
            inside &= np.abs(sub[..., :3] - np.asarray(region["skin_flat"])).max(-1) < 0.16
        picks.append((sub, inside))
    if mode == "cheeks" and picks:  # the skin: the commonest of those shades (most of a cheek is clean skin)
        cols = np.concatenate([sub[inside, :3] for sub, inside in picks])
        if len(cols):
            keys, counts = np.unique(np.round(cols / 0.03).astype(int), axis=0, return_counts=True)
            best = keys[np.argmax(counts)]
            pick = cols[np.all(np.round(cols / 0.03).astype(int) == best, axis=1)].mean(0)
            if float(np.abs(pick - np.asarray(region["skin_ref"])).max()) < 0.2:
                skin = pick
    if mode == "hood":
        skin = np.array([0.1, 0.11, 0.2])
    for sub, inside in picks:
        sub[inside, :3] = skin
    region["skin_flat"] = [float(v) for v in skin]
    img = bpy.data.images.new("flat", tex.w, tex.h, alpha=True)
    img.pixels = px.ravel()
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    return img


def use_action(rig, name):
    ad = rig.animation_data
    act = bpy.data.actions[name]
    ad.action = act
    if hasattr(ad, "action_slot") and len(act.slots):
        ad.action_slot = act.slots[0]
    return act


def fcurves(act):
    """An action's F-curves (Blender 5 keeps them in layers, strips and channel bags)."""
    if hasattr(act, "layers") and len(act.layers):
        out = []
        for layer in act.layers:
            for strip in layer.strips:
                for bag in strip.channelbags:
                    out.extend(bag.fcurves)
        return out
    return list(act.fcurves)


def tune_actions(body, rig):
    """The sitting poses lowered or raised until the lowest point touches the ground (Hibi Town's seat drop is in its
    own pixels; these legs are other lengths)."""
    out = {}
    for name in ("sit", "sit_ground"):
        act = use_action(rig, name)
        bpy.context.scene.frame_set(0)
        dg = bpy.context.evaluated_depsgraph_get()
        low = min(vv.co.z for vv in body.evaluated_get(dg).data.vertices)
        for fc in fcurves(act):
            if fc.data_path == 'pose.bones["hips"].location' and fc.array_index == 1:
                for kp in fc.keyframe_points:
                    kp.co.y -= low
                    kp.handle_left.y -= low
                    kp.handle_right.y -= low
        out[name] = round(-low, 4)
    rig.animation_data.action = None
    return out


def pose_pictures(body, rig, cid, h):
    """The model in each test pose, from three-quarters front, untextured light grey with its texture: a strip."""
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.view_settings.view_transform = "Standard"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x, sc.render.resolution_y = 300, 400
    cd = bpy.data.cameras.new("pcam")
    cd.type = "ORTHO"
    cd.ortho_scale = h * 1.25
    cam = bpy.data.objects.new("pcam", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    d = Vector((0.55, -0.83, 0.12)).normalized()
    cam.location = Vector((0, 0, h * 0.5)) + d * 3 * h
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    shots = [("rest", None, 0), ("idle", "idle", 0), ("walk", "walk", 0), ("walk", "walk", 3), ("sit", "sit", 0),
             ("wave", "wave", 0), ("look", "look", 0), ("buy", "buy", 7)]
    for name, (poses, seconds) in hb.ACTIONS.items():  # the group's own actions: each of their poses
        if name not in BASE_ACTIONS:
            shots += [(name, name, n * max(1, round(seconds * 24))) for n in range(len(poses))]
    paths = []
    for n, (label, act, frame) in enumerate(shots):
        if act:
            use_action(rig, act)
        else:
            rig.animation_data.action = None
            for pb in rig.pose.bones:
                pb.rotation_quaternion = (1, 0, 0, 0)
                pb.location = (0, 0, 0)
        sc.frame_set(frame)
        p = os.path.abspath(os.path.join(WORK.format(id=cid), f"{cid}_pose_{n}_{label}.png"))
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        paths.append(p)
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    sc.frame_set(0)
    bpy.data.objects.remove(cam, do_unlink=True)
    return paths


# --- the walk -----------------------------------------------------------------------------------------------

WALK_CYCLE = 24      # frames (24 fps) for two steps: 1.0 s (animation.md: walk cycles 0.8-1.0 s)
WALK_KEY_EVERY = 2   # a key every other frame, straight between them (the planted foot stays still)
STANCE = 0.6         # the share of the cycle a foot is on the ground (both feet down at each change)


def smooth(t):
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


# The women's arms (the owner, 7 Dec: "female character arms need to look more gentle, not like male"): a small swing
# close to the body, the elbows softly bent with the hands in toward the front of the thighs, the shoulders turning
# less. (swing, elbow bend at rest, extra bend coming forward, upper arm out, forearm out, shoulder turn share)
ARMS_MALE = (24.0, 22.0, 28.0, 0.2, 0.12, 1.0)
ARMS_FEMALE = (9.0, 24.0, 22.0, 0.03, -0.14, 0.45)
# D194, the owner (10 Dec): "change the walk of the female characters, make it look better": a shorter, lighter
# step, the feet set down almost on one line (one in front of the other), a softer bounce, the hips swaying and
# rolling gently over the standing leg (the free side dipping), the shoulders nearly still, the head level.
# (stride in legs, lift, bob, sway, hip turn in degrees, hip roll in degrees, the feet's share of their stance apart)
GAIT_MALE = (1.4, 0.12, 0.035, 0.025, 7.0, 0.0, 1.0)
GAIT_FEMALE = (1.12, 0.085, 0.022, 0.04, 9.0, 4.0, 0.3)


def natural_walk(rig, female=False):
    """A walk worked out frame by frame from the character's own legs and arms (the owner, 6 Dec: "the walking still
    does not look natural"): each planted foot rolls from heel to toe and slides back under the body at an even pace
    (so it never slips on the ground), then swings through in a low arc with the knee bent (two-bone IK on the leg's
    own lengths); the hips dip at each footfall and rise over the standing leg, sway over it and turn with the
    forward leg, the shoulders turn against them, the head keeps looking ahead; the arms swing against the legs,
    the elbows bending more as the arm comes forward. Replaces Hibi Town's four-drawing walk."""
    from mathutils import Matrix
    ad = rig.animation_data
    for t in list(ad.nla_tracks):
        if t.name == "walk":
            ad.nla_tracks.remove(t)
    if "walk" in bpy.data.actions:
        bpy.data.actions.remove(bpy.data.actions["walk"])
    bones = rig.data.bones
    hip_h = bones["upperleg.r"].head_local.z
    L = hip_h - bones["foot.r"].head_local.z          # the leg, hip to ankle
    g_stride, g_lift, g_bob, g_sway, g_turn, g_roll, g_line = GAIT_FEMALE if female else GAIT_MALE
    stride = g_stride * L                              # the body's travel per cycle (two steps)
    reach = STANCE * stride / 2                        # a planted foot goes from +reach (front) to -reach (back)
    lift, bob, sway, turn = g_lift * L, g_bob * L, g_sway * L, math.radians(g_turn)
    roll = math.radians(g_roll)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    act = hb._new_action(rig, "walk")
    fwd = Vector((0, -1, 0))
    arm_swing, arm_bend, arm_fwd_bend, arm_out, fore_out, shoulder_k = ARMS_FEMALE if female else ARMS_MALE
    arm_out += 0.5 * ARMS_OUT[0]  # (arms a little open for huge sleeves: arms_out)
    fore_out += 0.4 * ARMS_OUT[0]
    for frame in range(0, WALK_CYCLE + 1, WALK_KEY_EVERY):
        t = (frame % WALK_CYCLE) / WALK_CYCLE          # 0: the right heel comes down in front
        for pb in rig.pose.bones:
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = (1, 0, 0, 0)
            pb.location = (0, 0, 0)
        bpy.context.view_layer.update()
        # the body: lowest just after each footfall, highest over the standing leg; over the standing foot; turning
        up = -0.04 * L - bob * 0.5 * (1 + math.cos(4 * math.pi * (t - 0.05)))
        side = -sway * math.cos(2 * math.pi * (t - 0.3))   # toward -X (its right) while the right foot stands
        yaw = turn * math.cos(2 * math.pi * t)             # the right hip forward with the right foot
        hips = rig.pose.bones["hips"]
        hips.location = (side, up, 0.0)                    # (hips: local X = X, Y = up, Z = forward)
        # (the hips roll over the standing leg: its side up, the free side dipping; D194, the women)
        tilt = roll * math.cos(2 * math.pi * (t - 0.3))
        hips.rotation_quaternion = (Matrix.Rotation(yaw, 4, "Y") @ Matrix.Rotation(tilt, 4, "Z")).to_quaternion()
        for name, k in (("spine", -0.8 * shoulder_k), ("chest", -0.9 * shoulder_k), ("head", 0.7 + 0.2 * (1 - shoulder_k))):
            # (the spine takes the hips' roll back, so the shoulders and head stay level)
            back = -tilt * (0.7 if name == "spine" else 0.3 if name == "chest" else 0.0)
            rig.pose.bones[name].rotation_quaternion = (Matrix.Rotation(yaw * k, 4, "Y") @ Matrix.Rotation(back, 4, "Z")).to_quaternion()
        bpy.context.view_layer.update()
        for side_name, sg, phase in (("r", -1, 0.0), ("l", 1, 0.5)):
            p = (t - phase) % 1.0
            ankle0 = bones[f"foot.{side_name}"].head_local.copy()
            toe0 = bones[f"foot.{side_name}"].tail_local - ankle0
            if p < STANCE:                                 # planted: back at an even pace; heel strike, flat, push off
                y = reach - 2 * reach * p / STANCE
                h = 0.0
                pitch = math.radians(14) * (1 - smooth(p / 0.12)) - math.radians(32) * smooth((p - 0.42) / (STANCE - 0.42))
            else:                                          # swinging through in a low arc
                q = (p - STANCE) / (1 - STANCE)
                y = -reach + 2 * reach * smooth(q)
                h = lift * math.sin(math.pi * min(1.0, q / 0.85)) ** 1.2
                pitch = -math.radians(32) * (1 - smooth(q / 0.5)) + math.radians(10) * smooth((q - 0.5) / 0.5)
            raise_heel = toe0.length * math.sin(-pitch) * 0.85 if pitch < 0 else 0.0
            apart = max(STANCE_NARROW[0] * g_line, 0.4) if female else STANCE_NARROW[0]
            pass_out = 0.3 * math.sin(math.pi * (p - STANCE) / (1 - STANCE)) if (female and p >= STANCE) else 0.0
            ankle = Vector((ankle0.x * (apart + pass_out), ankle0.y - y, ankle0.z + h + raise_heel))
            hip = rig.pose.bones[f"upperleg.{side_name}"].head.copy()
            a, b = bones[f"upperleg.{side_name}"].length, bones[f"lowerleg.{side_name}"].length
            d_vec = ankle - hip
            d = min(d_vec.length, (a + b) * 0.999)
            along = d_vec.normalized()
            x = (a * a - b * b + d * d) / (2 * d)
            perp = (fwd - along * fwd.dot(along)).normalized()   # the knee bends forward
            knee = hip + along * x + perp * math.sqrt(max(a * a - x * x, 0.0))
            ankle = hip + along * d
            hb._aim(rig, f"upperleg.{side_name}", knee)
            hb._aim(rig, f"lowerleg.{side_name}", ankle)
            foot = rig.pose.bones[f"foot.{side_name}"]
            hb._aim(rig, f"foot.{side_name}", foot.head + Matrix.Rotation(-pitch, 3, "X") @ toe0)
            toes = rig.pose.bones[f"toes.{side_name}"]
            hb._aim(rig, f"toes.{side_name}", toes.head + Vector((0, -1, -0.05)) * toes.length)  # flat on the ground
            # the arm on this side swings against this leg: back while this foot is in front
            swing = -math.radians(arm_swing) * math.cos(2 * math.pi * p)
            bend = math.radians(arm_bend) + math.radians(arm_fwd_bend) * max(0.0, math.sin(swing))
            out = Vector((sg, 0, 0))
            sh = rig.pose.bones[f"upperarm.{side_name}"]
            ua, fa = sh.length, rig.pose.bones[f"lowerarm.{side_name}"].length
            up_dir = (Vector((0, 0, -math.cos(swing))) + fwd * math.sin(swing) + out * arm_out).normalized()
            elbow = sh.head + up_dir * ua
            hb._aim(rig, f"upperarm.{side_name}", elbow)
            fore = (Vector((0, 0, -math.cos(swing + bend))) + fwd * math.sin(swing + bend) + out * fore_out).normalized()
            hb._aim(rig, f"lowerarm.{side_name}", rig.pose.bones[f"lowerarm.{side_name}"].head + fore * fa)
        hb._key_all(rig, frame)
    for fc in fcurves(act):
        for kp in fc.keyframe_points:
            kp.interpolation = "LINEAR"
    hb._to_track(rig, act)
    for pb in rig.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    bpy.ops.object.mode_set(mode="OBJECT")
    return stride / (WALK_CYCLE / 24.0)


def swim_walk(rig):
    """A mermaid's way of moving (the owner, 7 Dec: Amabie): her tail is one piece on both leg bones, so both legs
    move together in a wave from the hip down to the fin (a dolphin kick, each bone a little behind the one above),
    the body glides with a soft rise and fall and leans with the kick, the arms sway gently at her sides. Replaces
    the walk; the travel speed stays a slow glide."""
    from mathutils import Matrix
    ad = rig.animation_data
    for t in list(ad.nla_tracks):
        if t.name == "walk":
            ad.nla_tracks.remove(t)
    if "walk" in bpy.data.actions:
        bpy.data.actions.remove(bpy.data.actions["walk"])
    bones = rig.data.bones
    L = bones["upperleg.r"].head_local.z - bones["foot.r"].head_local.z
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    act = hb._new_action(rig, "walk")
    for frame in range(0, WALK_CYCLE + 1, WALK_KEY_EVERY):
        w = 2 * math.pi * (frame % WALK_CYCLE) / WALK_CYCLE
        for pb in rig.pose.bones:
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = (1, 0, 0, 0)
            pb.location = (0, 0, 0)
        hips = rig.pose.bones["hips"]
        hips.location = (0.0, 0.03 * L * math.sin(w), 0.0)          # (hips: local Y = up)
        hips.rotation_quaternion = Matrix.Rotation(math.radians(4) * math.sin(w + 0.6), 4, "X").to_quaternion()
        rig.pose.bones["chest"].rotation_quaternion = Matrix.Rotation(math.radians(-3) * math.sin(w + 1.2), 4, "X").to_quaternion()
        rig.pose.bones["head"].rotation_quaternion = Matrix.Rotation(math.radians(2) * math.sin(w + 1.8), 4, "X").to_quaternion()
        for side in ("r", "l"):
            for n, (name, amp) in enumerate((("upperleg", 9), ("lowerleg", 16), ("foot", 24))):
                ang = math.radians(amp) * math.sin(w - 0.9 * (n + 1))
                rig.pose.bones[f"{name}.{side}"].rotation_quaternion = Matrix.Rotation(ang, 4, "X").to_quaternion()
        bpy.context.view_layer.update()
        for side in ("r", "l"):
            sg = 1 if side == "l" else -1
            sway = math.radians(10) * math.sin(w + (0 if side == "l" else math.pi))
            sh = rig.pose.bones[f"upperarm.{side}"]
            down = Vector((0.35 * sg, -math.sin(sway), -1.0)).normalized()  # (down at her sides, a little open, swaying)
            hb._aim(rig, f"upperarm.{side}", sh.head + down * sh.length)
            lo = rig.pose.bones[f"lowerarm.{side}"]
            fore = Vector((0.25 * sg, -0.35 - math.sin(sway), -1.0)).normalized()
            hb._aim(rig, f"lowerarm.{side}", lo.head + fore * lo.length)
        hb._key_all(rig, frame)
    for fc in fcurves(act):
        for kp in fc.keyframe_points:
            kp.interpolation = "BEZIER"
    hb._to_track(rig, act)
    for pb in rig.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    bpy.ops.object.mode_set(mode="OBJECT")
    return 0.9 * L / (WALK_CYCLE / 24.0)


def tail_together(rig):
    """Every action of a mermaid with her two leg bones moved as one: the left leg copies the right (mirrored), so
    the tail never splits (sitting curls it forward as one piece)."""
    for act in bpy.data.actions:
        if act.name == "walk":
            continue
        curves = {fc.data_path + str(fc.array_index): fc for fc in fcurves(act)}
        for key, fc in list(curves.items()):
            if ".r\"]" not in fc.data_path or not any(b in fc.data_path for b in ("upperleg", "lowerleg", "foot", "toes")):
                continue
            other = curves.get(key.replace(".r\"]", ".l\"]"))
            if other is None:
                continue
            flip = -1.0 if fc.data_path.endswith("rotation_quaternion") and fc.array_index in (2, 3) else 1.0
            if fc.data_path.endswith("location") and fc.array_index == 0:
                flip = -1.0
            for a, b in zip(other.keyframe_points, fc.keyframe_points):
                a.co[1] = flip * b.co[1]
                a.handle_left[1] = flip * b.handle_left[1]
                a.handle_right[1] = flip * b.handle_right[1]


# --- 5: checks --------------------------------------------------------------------------------------------------

def stretch(body, rig, rest):
    """How far edges stretch or squash in the current pose (deformed length / rest length)."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = body.evaluated_get(dg).data
    now = np.array([vv.co for vv in ev.vertices])
    e = np.array([ed.vertices for ed in body.data.edges])
    r = np.linalg.norm(rest[e[:, 0]] - rest[e[:, 1]], axis=1)
    d = np.linalg.norm(now[e[:, 0]] - now[e[:, 1]], axis=1)
    ratio = d / np.maximum(r, 1e-6)
    return ratio, e, now


def region_of(body, vi):
    groups = body.vertex_groups
    best = max(body.data.vertices[vi].groups, key=lambda g: g.weight, default=None)
    return groups[best.group].name if best else "?"


def checks(body, rig, scale_to_world):
    rest = np.array([vv.co for vv in body.data.vertices])
    out = {}
    ad = rig.animation_data
    tracks = {t.name: t for t in ad.nla_tracks}
    for name, frames in (("idle", (0, 24)), ("walk", (0, 4, 8, 12, 16, 20)), ("sit", (0,)), ("wave", (0, 7)),
                         ("look", (0, 22)), ("buy", (0, 7))):
        act = bpy.data.actions[name]
        ad.action = act
        if hasattr(ad, "action_slot") and len(act.slots):
            ad.action_slot = act.slots[0]
        worst = []
        lows = []
        for f in frames:
            bpy.context.scene.frame_set(f)
            ratio, e, now = stretch(body, rig, rest)
            i = int(np.argmax(np.abs(np.log(ratio))))
            worst.append((float(ratio[i]), region_of(body, int(e[i][0]))))
            lows.append(float(now[:, 2].min()))
            out.setdefault("_ratios", {}).setdefault(name, []).append(ratio)
        allr = np.concatenate(out["_ratios"].pop(name))
        out[name] = {"stretch_p99": round(float(np.percentile(allr, 99)), 3), "squash_p1": round(float(np.percentile(allr, 1)), 3),
                     "worst": [round(worst[int(np.argmax([abs(math.log(w[0])) for w in worst]))][0], 2),
                               worst[int(np.argmax([abs(math.log(w[0])) for w in worst]))][1]],
                     "lowest_point_m": round(min(lows) * scale_to_world, 4)}
    out.pop("_ratios", None)
    # the walk's feet: each foot's lowest vertex, frame by frame, to find the planted foot's backward speed
    act = bpy.data.actions["walk"]
    ad.action = act
    if hasattr(ad, "action_slot") and len(act.slots):
        ad.action_slot = act.slots[0]
    feet = {s: [i for i, vv in enumerate(body.data.vertices) if any(body.vertex_groups[g.group].name in (f"foot.{s}", f"toes.{s}") and g.weight > 0.5 for g in vv.groups)] for s in "lr"}
    track = {s: [] for s in "lr"}
    for f in range(0, WALK_CYCLE + 1):
        bpy.context.scene.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get()
        ev = body.evaluated_get(dg).data
        for s in "lr":
            pts = np.array([ev.vertices[i].co for i in feet[s]]) if feet[s] else np.zeros((1, 3))
            track[s].append((float(pts[:, 1].mean()), float(pts[:, 2].min())))
    out["walk_track"] = {side: [(round(a * scale_to_world, 4), round(b * scale_to_world, 4)) for a, b in track[side]] for side in "lr"}
    speeds, slips, sinks = [], [], []
    for side in "lr":
        ys = np.array([t[0] for t in track[side]])
        zs = np.array([t[1] for t in track[side]])
        step = np.diff(ys) * 24.0  # model units per second, frame to frame (+Y = backward: the figure faces -Y)
        back = step[step > 0]      # the planted half: the foot moving back under the body
        if len(back) >= 2:
            speeds.append(float((ys.max() - ys.min()) / (len(back) / 24.0)))
            slips.append(float(back.max() - back.min()))
        sinks.append(float(zs.min()))
    speed = float(np.mean(speeds)) if speeds else 0.0
    out["walk_feet"] = {"speed_m_s": round(speed * scale_to_world, 3),
                        "slip_m_s": round(max(slips) * scale_to_world, 3) if slips else None,
                        "lift_m": round(max(max(t[1] for t in track[side]) - min(t[1] for t in track[side]) for side in "lr") * scale_to_world, 4),
                        "lowest_m": round(min(sinks) * scale_to_world, 4)}
    # the seat: the hips' height in the sitting pose
    act = bpy.data.actions["sit"]
    ad.action = act
    if hasattr(ad, "action_slot") and len(act.slots):
        ad.action_slot = act.slots[0]
    bpy.context.scene.frame_set(0)
    dg = bpy.context.evaluated_depsgraph_get()
    ev = body.evaluated_get(dg).data
    now = np.array([vv.co for vv in ev.vertices])
    hips = rig.pose.bones["hips"].head  # the seat: the lowest skin around the hips (within the hips' reach)
    near = np.linalg.norm(now[:, :2] - np.array([hips.x, hips.y]), axis=1) < 0.25 * (hb.HIP_UP * U)
    band = near & (now[:, 2] < hips.z + 0.1) & (now[:, 2] > hips.z - 0.6 * hb.HIP_UP * U)
    out["seat_m"] = round(float(now[band, 2].min()) * scale_to_world, 3) if band.any() else None
    out["sit_hips_m"] = round(float(hips.z) * scale_to_world, 3)
    ad.action = None
    for pb in rig.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    bpy.context.scene.frame_set(0)
    return out


def overlay(body, rig, cid, j, s):
    """A front and a side picture of the model with its fitted bones drawn over it (docs/screenshots/cast_test)."""
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.view_settings.view_transform = "Standard"
    sc.display.shading.light = "FLAT"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x, sc.render.resolution_y = 520, 620
    rig.show_in_front = True
    rig.data.display_type = "STICK"
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    h = j["top"] * s
    cd.ortho_scale = h * 1.15
    cam = bpy.data.objects.new("cam", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    paths = []
    # workbench does not draw armatures: draw the bones as thin cylinders for the picture
    marks = []
    for b in rig.data.bones:
        if not b.use_deform:
            continue
        a, c = b.head_local, b.tail_local
        bpy.ops.mesh.primitive_cylinder_add(radius=0.006 * h, depth=(c - a).length, location=(a + c) / 2)
        cyl = bpy.context.active_object
        cyl.rotation_euler = (c - a).to_track_quat("Z", "Y").to_euler()
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.012 * h, location=a)
        marks += [cyl, bpy.context.active_object]
    m = bpy.data.materials.new("bone")
    m.diffuse_color = (0.1, 1.0, 0.3, 1)
    for o in marks:
        o.data.materials.append(m)
        o.show_in_front = True
    sc.display.shading.color_type = "MATERIAL"
    body_mat = body.data.materials[0]
    body.data.materials[0].diffuse_color = (0.9, 0.9, 0.9, 1)
    sc.display.shading.show_xray = True
    sc.display.shading.xray_alpha = 0.55
    for name, d in (("front", Vector((0, -1, 0))), ("side", Vector((1, 0, 0)))):
        cam.location = Vector((0, 0, h / 2)) + d * 3 * h
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        p = os.path.abspath(os.path.join(WORK.format(id=cid), f"{cid}_bones_{name}.png"))
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        paths.append(p)
    sc.display.shading.show_xray = False
    for o in marks:
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.objects.remove(cam, do_unlink=True)
    return paths


# --- the whole run ----------------------------------------------------------------------------------------------

ARM_BONES = ("upperarm", "lowerarm", "wrist", "hand")


def head_owns_above_chin(body, chin, j, s):
    """Everything above the chin (hair, a hat's brim) follows the head only, rigidly: bone heat gives a wide hat brim
    to the arms, and it folds over the face when they move (Kaito, 7 Dec). The arms themselves are left alone where
    the chin is lower than the top of the sleeves (a big-headed child: the sleeves' tops followed the head and stayed
    up as fins when the arms came down, the owner, 7 Dec: "take all the hand"): out past the shoulders and no higher
    than the arm's top, a vertex is the arm's. Returns how many vertices changed."""
    head = body.vertex_groups.get("head")
    arm_top = (j["arm_z"] + max(1.0 * j.get("arm_thick", 0.06), 0.075)) * s  # (a wide sleeve is thicker than the hand: Akane)
    shoulder = j.get("torso_x", j["shoulder_x"]) * s
    changed = 0
    for vv in body.data.vertices:
        if vv.co.z <= chin or head is None:
            continue
        if abs(vv.co.x) > shoulder and vv.co.z < arm_top:  # the arm's only: no share of the head (Akane's sleeve
            if any(g.group == head.index for g in vv.groups):  # tops stayed up as a point by her neck, 7 Dec)
                head.remove([vv.index])
                if not any(g.weight > 0.0 for g in vv.groups):
                    body.vertex_groups["upperarm." + ("r" if vv.co.x < 0 else "l")].add([vv.index], 1.0, "REPLACE")
            continue
        others = [g.group for g in vv.groups if g.group != head.index and g.weight > 0.0]
        for gi in others:
            body.vertex_groups[gi].remove([vv.index])
        head.add([vv.index], 1.0, "REPLACE")
        changed += 1
    return changed


def sleeves_follow_arms(body, j, s, depth=1.0, squeeze=True):
    """Wide sleeves hanging under the arm (Ponkichi's coat, the owner, 7 Dec: "arms problem"): bone heat gave their
    lower part to the body, and they stayed out as stiff panels. Everything out past the shoulder within the sleeve's
    height band goes to the arm bones only, by how far out it is. Returns how many vertices changed."""
    groups = {g.name: g for g in body.vertex_groups}
    sh, wr, tip = j.get("torso_x", j["shoulder_x"]) * s, j["wrist_x"] * s, j["tip"] * s  # (sleeves begin at the torso)
    j_sh = j["shoulder_x"] * s
    el = j_sh + 0.5 * (wr - j_sh)  # (the elbow where the bones have it)
    top = min((j["arm_z"] + 1.8 * j["arm_thick"]) * s, j["neck_z"] * s)  # (never above the chin: hat brim, hair)
    low = max((j["arm_z"] - 2.2 * depth * j["arm_thick"]) * s, (j["hip_z"] + 0.05) * s)
    changed = 0
    for vv in body.data.vertices:
        x, z = abs(vv.co.x), vv.co.z
        if x <= sh * 1.05 or not (low < z < top):
            continue
        # the sleeve's cross-section squeezed toward the arm (a huge square sleeve becomes a stiff panel sticking out
        # once the arm comes down), full size again at the shoulder joint
        k = 0.4 + 0.6 * float(np.clip((sh * 1.5 - x) / (sh * 0.45), 0.0, 1.0)) if squeeze else 1.0
        az = j["arm_z"] * s
        vv.co.z = az + (z - az) * k
        side = "r" if vv.co.x < 0 else "l"  # (its right at -X)
        bone = "upperarm" if x < el else "lowerarm" if x < wr else "hand"
        for gi in [g.group for g in vv.groups]:  # (the ids first: removing shifts the list being read)
            body.vertex_groups[gi].remove([vv.index])
        groups[f"{bone}.{side}"].add([vv.index], 1.0, "REPLACE")
        changed += 1
    return changed


def wings_follow_chest(body, j, s, img):
    """Wings on the back (Kurobane, the owner, 7 Dec: "let the arms and wings work separately"): the wing feathers
    (dark in the texture, out past the torso or behind it, below the chin: not the hair, not the red sleeves) go to
    the chest only, so the wings stay on the back whatever the arms do."""
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    uv = body.data.uv_layers.active.data
    dark = np.zeros(len(body.data.vertices), dtype=bool)
    for loop in body.data.loops:
        u, v = uv[loop.index].uv
        c = px[min(h - 1, max(0, int(v * h))), min(w - 1, max(0, int(u * w))), :3]
        sat = (c.max() - c.min()) / max(c.max(), 1e-4)
        if c.max() < 0.7 and sat < 0.45:  # (grey or black feathers, lit or not; the red sleeves and the skin are coloured)
            dark[loop.vertex_index] = True
    co = np.array([vv.co for vv in body.data.vertices])
    mid_y = np.median(co[:, 1])
    sh, chin = j.get("torso_x", j["shoulder_x"]) * s, j["neck_z"] * s
    chest = body.vertex_groups.get("chest")
    changed = 0
    for vv in body.data.vertices:
        x, y, z = abs(vv.co.x), vv.co.y, vv.co.z
        far_out = x > max(sh * 1.5, j["tip"] * s * 0.45)  # (no hair or hat is this far out: the wings rise above the chin)
        past_hands = x > j["tip"] * s * 1.02  # (nothing past the hands is arm: all wing, lit edges too)
        if not past_hands and (not dark[vv.index] or not (far_out or (z < chin and (x > sh * 1.1 or y > mid_y)))):
            continue
        for gi in [g.group for g in vv.groups]:  # (the ids first: removing shifts the list being read)
            body.vertex_groups[gi].remove([vv.index])
        chest.add([vv.index], 1.0, "REPLACE")
        changed += 1
    return changed


def only_bone(body, verts, bone):
    """These vertices follow one bone only."""
    group = body.vertex_groups.get(bone) or body.vertex_groups.new(name=bone)
    for i in verts:
        for gi in [g.group for g in body.data.vertices[i].groups]:
            body.vertex_groups[gi].remove([i])
        group.add([i], 1.0, "REPLACE")


def move_prop(body, prop, j, s):
    """A prop Tripo laid on the ground beside the feet (the owner, 7 Dec: Ao's club "on his back, not on the ground",
    Nurarihyon's pipe "in his hand"): the vertices in its box (fractions of the height: x from, x to, z to) moved to
    the back (stood up at a slant behind the chest, following the chest) or into the right hand (following it).
    Returns (vertices, bone) for the weights once the skeleton is on."""
    where, x0, x1, z1 = prop
    vs = [vv for vv in body.data.vertices if x0 * s <= vv.co.x <= x1 * s and vv.co.z <= z1 * s]
    if not vs:
        return None
    ids = {vv.index for vv in vs}
    co = np.array([vv.co for vv in vs])
    mid = (co.max(axis=0) + co.min(axis=0)) / 2
    rest = np.array([vv.co for vv in body.data.vertices if vv.index not in ids])
    if where == "back":
        from mathutils import Matrix
        zc = 0.45 * j["top"] * s
        band = rest[np.abs(rest[:, 2] - zc) < 0.06 * s]
        back = band[:, 1].max() if len(band) else 0.1 * s
        turn = Matrix.Rotation(math.radians(62), 3, "Y")  # (the club lies along X: stood up at a slant)
        target = Vector((0.0, back + 0.035 * s, zc))
        bone = "chest"
    else:
        from mathutils import Matrix
        turn = Matrix.Rotation(math.radians(90), 3, "Z")  # (the stem forward, out of the fist)
        target = Vector((-(j["tip"] - 0.035) * s, -0.03 * s, (j["arm_z"] + 0.015) * s))
        bone = "hand.r"
    for vv in vs:
        vv.co = target + turn @ (vv.co - Vector(mid))
    body.data.update()
    # (marked with a group: the mesh is reduced before the skeleton goes on, which renumbers the vertices)
    body.vertex_groups.new(name="prop_piece").add(sorted(ids), 1.0, "REPLACE")
    return bone


def off_arm_follows_body(body, j, s, img):
    """D194, for everyone (the owner, 10 Dec: "re-rig all characters, it does not look right: where are the hands,
    arms, shoulders"): bone heat gives the arms whatever lies near them in the T-pose, so long hair, hair locks on
    the shoulders, a cape or a bag strap swung out with the arm. A vertex keeps its arm weights only inside the arm's
    tube (the arm and its sleeve, hanging below it included); out of it, it follows the chest (or the spine below):
      - out past the torso: behind or in front of the arm (more than 0.6 of its thickness from its centre line), or
        above it in the hair's colour (a lock resting on the shoulder);
      - over the torso, under the armpit: in the hair's colour (hair hanging down the back or the front);
    the hair's colour read at the crown. Returns how many vertices changed."""
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    uv = body.data.uv_layers.active.data
    col = np.zeros((len(body.data.vertices), 3), dtype=np.float32)
    for loop in body.data.loops:
        u, v = uv[loop.index].uv
        col[loop.vertex_index] = px[min(h - 1, max(0, int(v * h))), min(w - 1, max(0, int(u * w))), :3]
    co = np.array([vv.co for vv in body.data.vertices])
    top = (j.get("crown_at") or j["top"]) * s
    crown = (co[:, 2] > top - 0.05 * s) & (co[:, 2] < top + 0.01 * s) & (np.abs(co[:, 0]) < 0.08 * s)
    hair = np.median(col[crown], axis=0) if crown.sum() > 5 else None
    t, az, ay = j["arm_thick"] * s, j["arm_z"] * s, j.get("arm_y", 0.0) * s
    torso, chin, hip, tip = j.get("torso_x", j["shoulder_x"]) * s, j["neck_z"] * s, j["hip_z"] * s, j["tip"] * s
    chest_z = (j["hip_z"] + 0.62 * (j["arm_z"] - j["hip_z"])) * s
    arm_ids = {body.vertex_groups[f"{b}.{sd}"].index for b in ARM_BONES for sd in ("l", "r") if f"{b}.{sd}" in body.vertex_groups}
    chest, spine = body.vertex_groups.get("chest"), body.vertex_groups.get("spine")
    # the arm's own depth (front to back) along it: a deep sleeve is still arm (a jinbei's sleeve kept up as a flap
    # when only the arm's height was the measure: Kenta)
    bins = np.linspace(torso, 0.6 * tip, 9)
    band = np.abs(co[:, 2] - az) < 0.6 * t
    depth = []
    for b0, b1 in zip(bins[:-1], bins[1:]):
        m = band & (np.abs(co[:, 0]) >= b0) & (np.abs(co[:, 0]) < b1)
        depth.append(1.4 * float(np.median(np.abs(co[m, 1] - ay))) if m.sum() > 8 else 0.6 * t)
    changed = 0
    for vv in body.data.vertices:
        x, y, z = abs(vv.co.x), vv.co.y, vv.co.z
        if not (hip + 0.03 * s < z < chin) or x > 0.6 * tip:
            continue
        armw = sum(g.weight for g in vv.groups if g.group in arm_ids)
        if armw < 0.05:
            continue
        hairy = hair is not None and float(np.abs(col[vv.index] - hair).max()) < 0.12
        if not hairy:  # (only the hair: clothes stay with the arm)
            continue
        # (out past the torso the hair is left with the arm: hair lying along a sleeve in the T-pose stuck straight
        # out when bound to the chest, Akane; with the head resized in the mesh, little hair reaches the arms)
        off = x <= torso and z < az - 0.8 * t
        if not off:
            continue
        for gi in [g.group for g in vv.groups if g.group in arm_ids]:
            body.vertex_groups[gi].remove([vv.index])
        if not any(g.weight > 0.01 for g in vv.groups):
            (chest if z > chest_z else spine).add([vv.index], 1.0, "REPLACE")
        changed += 1
    return changed


def hair_follows_chest(body, j, s, img):
    """Long locks over the shoulders (Akane, the owner, 7 Dec: the hair broke near her shoulders when the arms went
    down): dark hair below the chin and inside the sleeves' reach follows the chest, not the arms."""
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    uv = body.data.uv_layers.active.data
    dark = np.zeros(len(body.data.vertices), dtype=bool)
    for loop in body.data.loops:
        u, v = uv[loop.index].uv
        c = px[min(h - 1, max(0, int(v * h))), min(w - 1, max(0, int(u * w))), :3]
        if c.max() < 0.3:
            dark[loop.vertex_index] = True
    sh, chin = j.get("torso_x", j["shoulder_x"]) * s, j["neck_z"] * s
    chest = body.vertex_groups.get("chest")
    mid_y = float(np.median([vv.co.y for vv in body.data.vertices]))
    ids = [vv.index for vv in body.data.vertices if dark[vv.index] and vv.co.z < chin and vv.co.z > (j["arm_z"] - 0.2) * s
           and (abs(vv.co.x) < 2.0 * sh or (vv.co.y > mid_y and abs(vv.co.x) < 0.6 * j["tip"] * s))]  # (and the back hair)
    for i in ids:
        for gi in [g.group for g in body.data.vertices[i].groups]:
            body.vertex_groups[gi].remove([i])
        chest.add([i], 1.0, "REPLACE")
    return len(ids)


def cut_parts(body, img, boxes):
    """Removes pieces of a Tripo model the owner doesn't want (Akane's white paper hair tie, 7 Dec: "cut Akane's hair
    tie"): the bright vertices inside each box (|x| from, |x| to, z from, z to: fractions of the height, x from the
    middle), and the faces they belong to. Returns how many vertices went."""
    import bmesh
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    uv = body.data.uv_layers.active.data
    bright = np.zeros(len(body.data.vertices))
    for loop in body.data.loops:
        u, v = uv[loop.index].uv
        bright[loop.vertex_index] = max(bright[loop.vertex_index], float(px[min(h - 1, max(0, int(v * h))), min(w - 1, max(0, int(u * w))), :3].min()))
    co = np.array([vv.co for vv in body.data.vertices])
    z0, hgt = co[:, 2].min(), co[:, 2].max() - co[:, 2].min()
    mid = (co[:, 0].max() + co[:, 0].min()) / 2
    xf, zf = np.abs(co[:, 0] - mid) / hgt, (co[:, 2] - z0) / hgt
    gone = np.zeros(len(co), dtype=bool)
    for x0, x1, zlo, zhi in boxes:
        gone |= (xf >= x0) & (xf <= x1) & (zf >= zlo) & (zf <= zhi) & (bright > 0.35)
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.verts[i] for i in np.nonzero(gone)[0]], context="VERTS")
    bm.to_mesh(body.data)
    bm.free()
    body.data.update()
    return int(gone.sum())


def heads_tall(j, crown=None):
    """Heads tall to the crown (a hat or topknot left out when CAST gives the crown): the height without the hat over
    the head's height from the chin."""
    top = crown if crown is not None else j["top"]
    return round(top / max(1e-6, top - j["neck_z"]), 2)


def head_correction(j, crown, heads):
    """The head bone's scale (within HEAD_LIMIT) that brings the head to the class's heads tall: the head (chin to
    crown, H) scaled by k gives (chin + H k) / (H k) = heads, so k = chin / ((heads - 1) H)."""
    head = (crown if crown is not None else j["top"]) - j["neck_z"]
    want = j["neck_z"] / ((heads - 1.0) * head)
    return float(np.clip(want, 1.0 - HEAD_LIMIT, 1.0 + HEAD_LIMIT)), float(want)


def scale_head(rig, k):
    """Keys the head bone's scale in every animation (the head, its hair and the face card scale from the neck)."""
    pb = rig.pose.bones["head"]
    for act in list(bpy.data.actions):
        use_action(rig, act.name)
        start = int(act.frame_range[0])
        pb.scale = (k, k, k)
        pb.keyframe_insert("scale", frame=start)
        for fc in fcurves(act):
            if fc.data_path == 'pose.bones["head"].scale':
                for kp in fc.keyframe_points:
                    kp.co.y = k
                    kp.interpolation = "CONSTANT"
    rig.animation_data.action = None
    pb.scale = (k, k, k)


def repaint(img, path, colours=28, keep=0.6):  # (D194: more of the model's own colour and painting kept)
    """The generated texture repainted as flat fills (asset-pipeline 5.3 step 7): its colours grouped into a few flat
    ones (k-means), each nudged into the art bible's palette (no pure white or black, no full saturation), with a
    little of the original left in (`keep`) so it still looks hand-painted; Tripo's soft baked shading goes."""
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    rgb = px[..., :3].reshape(-1, 3)
    rnd = np.random.default_rng(7)
    sample = rgb[rnd.choice(len(rgb), 40000, replace=False)]
    centres = sample[rnd.choice(len(sample), colours, replace=False)]
    for _ in range(14):
        lab = np.argmin(((sample[:, None, :] - centres[None]) ** 2).sum(-1), 1)
        for c in range(colours):
            if (lab == c).any():
                centres[c] = sample[lab == c].mean(0)
    out = centres.copy()
    for c, col in enumerate(centres):
        hi, lo = col.max(), col.min()
        sat = (hi - lo) / max(hi, 1e-6)
        if sat > 0.75:  # never fully saturated
            grey = col.mean()
            col = grey + (col - grey) * (0.75 / sat)
        if hi > 0.94 and sat < 0.1:  # cream, not white
            col = np.array([0.96, 0.93, 0.86], dtype=np.float32)
        elif hi < 0.1:  # deep warm brown or navy, not black
            col = np.array([0.12, 0.13, 0.2] if col[2] > col[0] else [0.17, 0.11, 0.1], dtype=np.float32)
        out[c] = col
    lab = np.empty(len(rgb), dtype=np.int32)
    for i in range(0, len(rgb), 262144):
        part = rgb[i:i + 262144]
        lab[i:i + 262144] = np.argmin(((part[:, None, :] - centres[None]) ** 2).sum(-1), 1)
    flat = out[lab] + keep * (rgb - centres[lab])
    px[..., :3] = np.clip(flat, 0, 1).reshape(h, w, 3)
    new = bpy.data.images.new("repainted", w, h, alpha=True)
    new.pixels = px.ravel()
    new.filepath_raw = path
    new.file_format = "PNG"
    new.save()
    return bpy.data.images.load(path), [[round(float(v), 3) for v in col] for col in out]


def write_character_data(cid, cfg, rep):
    """data/characters/<id>.tres: the character for the game (CastCharacterData)."""
    os.makedirs(os.path.dirname(CHARACTER_DATA.format(id=cid)), exist_ok=True)
    esc = lambda t: t.replace("\\", "\\\\").replace('"', '\\"')
    painted = not cfg.get("no_face")
    face_ext = f'[ext_resource type="Texture2D" path="res://{FACE_PNG.format(id=cid)}" id="3_face"]\n' if painted else ""
    face_line = 'face_atlas = ExtResource("3_face")\n' if painted else "keeps_model_face = true\n"
    special_line = f'special_face = &"{SPECIALS[cid][2]}"\n' if cid in SPECIALS else ""
    if cid[0] in "ha":  # helpers and animals: the face never changes with an action (the owner, 7 Dec)
        special_line += "still_face = true\n"
    if cid in EFFECTS:
        fx, fh, col, op = EFFECTS[cid]
        special_line += "effects = PackedStringArray(" + ", ".join(f'"{e}"' for e in fx) + ")\n"
        if fh:
            special_line += f"float_height_m = {fh}\n"
        if col:
            special_line += f"glow_color = Color({col[0]}, {col[1]}, {col[2]}, 1)\n"
        if op < 1.0:
            special_line += f"opacity = {op}\n"
    text = f'''[gd_resource type="Resource" script_class="CastCharacterData" load_steps={4 if painted else 3} format=3]

[ext_resource type="Script" path="res://src/world/characters/cast_character_data.gd" id="1_data"]
[ext_resource type="PackedScene" path="res://{out_path(cid)}" id="2_model"]
{face_ext}
[resource]
script = ExtResource("1_data")
id = &"{cid}"
display_name = "{esc(cfg["name"])}"
role = "{esc(cfg["role"])}"
proportion_class = &"{cfg["class"]}"
height_m = {rep["height_m"]}
model = ExtResource("2_model")
{face_line}{special_line}walk_speed_m_s = {cfg.get("walk_speed", rep["checks"]["walk_feet"]["speed_m_s"])}
seat_height_m = {rep["checks"]["seat_m"]}
head_scale = {round(rep["head"]["scale"], 3)}
'''
    with open(CHARACTER_DATA.format(id=cid), "w", encoding="utf-8") as f:
        f.write(text)


def build(cid):
    cfg = CAST[cid]
    rep = {"id": cid}
    os.makedirs(WORK.format(id=cid), exist_ok=True)
    body = load(cid, rep)
    img = colour_texture(body)
    if cfg.get("cut"):
        rep["cut_vertices"] = cut_parts(body, img, cfg["cut"])
    if cfg.get("centre_feet"):  # (D1111: a big tail to one side moved the bounding box off the body: centred on the feet)
        rep["centred_by_feet"] = centre_on_feet(body)
    co = np.array([vv.co for vv in body.data.vertices])
    co[:, 2] -= co[:, 2].min()
    hgt = co[:, 2].max()
    norm = co / hgt
    j = measure(norm, BVHTree.FromPolygons([Vector(c) for c in norm], [tuple(p.vertices) for p in body.data.polygons]),
                cfg.get("arms_below"), cfg.get("arms_front", False), cfg.get("shoulder"), cid[0] == "y" or cfg.get("waist_shoulder", False))
    # the arms' slope only where given (the owner, 7 Dec: the measured slope read kimono sleeves as raised arms)
    j["arm_slope"] = float(cfg.get("arm_slope", 0.0))
    if cfg.get("joints"):  # (D1111: joints read off the model by hand where slicing is fooled: the tanuki's tail)
        j.update(cfg["joints"])
    if cfg.get("reach"):  # (the hands' and wrists' reach measured by eye: wings past the hands fooled the measure)
        j["tip"], j["wrist_x"] = cfg["reach"]
    rep["raw"]["pose"] = pose_name(j)
    # normalise: hips where the shared skeleton's are (its poses are written for them), feet at 0, centred
    s = hb.HIP_UP * U / j["hip_z"]
    raw = np.array([vv.co for vv in body.data.vertices])
    centre = np.array([(raw[:, 0].max() + raw[:, 0].min()) / 2, (raw[:, 1].max() + raw[:, 1].min()) / 2, raw[:, 2].min()])
    if cfg.get("centre_feet"):  # (already centred on its feet: D1111)
        centre[0] = centre[1] = 0.0
    if cfg.get("prop"):  # (a prop lying on the ground beside the feet is left out of the centring)
        up = raw[:, 2] > raw[:, 2].min() + 0.15 * hgt
        centre[0] = (raw[up, 0].max() + raw[up, 0].min()) / 2
    for vv, c in zip(body.data.vertices, raw):
        vv.co = Vector((c - centre) / hgt * s)
    body.data.update()
    prop = move_prop(body, cfg["prop"], j, s) if cfg.get("prop") else None
    # texture: colour only, 1024 px, painted features off the face where needed
    img.scale(TEXTURE_SIZE, TEXTURE_SIZE)
    img.filepath_raw = os.path.abspath(os.path.join(WORK.format(id=cid), f"{cid}_colour.png"))
    img.file_format = "PNG"
    img.save()  # (a scaled packed image would export its old bytes, or none)
    img = bpy.data.images.load(img.filepath_raw)
    tex = Texels(body, img)
    j["crown_at"], j["beard"], j["skin_any"] = cfg.get("crown"), cfg.get("beard", False), cfg.get("skin_any", False)
    region = face_region(tex, j, s, cfg.get("chin"))
    if region:
        head_size(body, region, j, s, cfg.get("crown"))
    # D194: the head brought to its class's size (anchored on Hana) in the mesh, then everything measured again
    head_k = 1.0
    if region and cfg["class"] not in NOT_PEOPLE and not cfg.get("keep_head"):
        heads_c, _h = CLASSES[cfg["class"]]
        head_k, rep["head_wanted"] = class_head_correction(j, cfg.get("crown"), heads_c, cfg.get("build", 1.0))
        if abs(head_k - 1.0) > 0.02:
            rep["head_resized_vertices"] = resize_head(body, img, j, s, region, head_k)
            nz = j["neck_z"]
            j["top"] = nz + (j["top"] - nz) * head_k
            if cfg.get("crown") is not None:
                cfg["crown"] = nz + (cfg["crown"] - nz) * head_k
                j["crown_at"] = cfg["crown"]
            tex = Texels(body, img)
            region = face_region(tex, j, s, cfg.get("chin"))
            if region:
                head_size(body, region, j, s, cfg.get("crown"))
    rep["head_mesh_scale"] = round(head_k, 3)
    rep["face_region"] = {key: (round(val, 4) if isinstance(val, float) else val) for key, val in region.items()
                          if key != "rows"} if region else None
    if region is None and cfg.get("chin"):
        j["neck_z"] = cfg["chin"]
    crown = cfg.get("crown")
    rep["raw"]["heads_tall"] = heads_tall(j, crown)
    rep["joints"] = {key: (round(val, 3) if isinstance(val, float) else val) for key, val in j.items()}
    # repaint in flat palette fills, then paint over what Tripo drew on the face
    path = os.path.abspath(os.path.join(WORK.format(id=cid), f"{cid}_colour_flat.png"))
    img, rep["palette"] = repaint(img, path)
    tex = Texels(body, img)
    if cfg.get("painted_face") and region:  # (D194: Tripo painted this face: painted over, the card shows alone)
        rep["painted_face_points"] = erase_painted_face(tex, region, path)
        img = bpy.data.images.load(path)
        img.reload()
        tex = Texels(body, img)
        # the face measured again on the clean skin (the painted eyes broke its rows: the card sat under the fringe),
        # then its carved eyes smoothed away, then measured once more on the smooth face
        skin_flat = region.get("skin_flat")
        erased_points = region.get("erased_points")
        for _ in range(2):
            region = face_region(tex, j, s, cfg.get("chin")) or region
            head_size(body, region, j, s, cfg.get("crown"))
            if skin_flat:
                region["skin_flat"] = skin_flat
            if erased_points:
                region["erased_points"] = erased_points
            if "smoothed_face_vertices" not in rep:
                rep["smoothed_face_vertices"] = smooth_face(body, tex, region)
                tex = Texels(body, img)
    if cfg["flatten"] and region:
        flatten_face(body, tex, region, path, cfg["flatten"])
        img = bpy.data.images.load(path)
        img.reload()
        tex = Texels(body, img)
    if region and cfg.get("hood"):
        flatten_face(body, tex, region, path, "hood")
        img = bpy.data.images.load(path)
        img.reload()
        tex = Texels(body, img)
    elif region and not cfg.get("no_face") and not cfg.get("no_repaint"):  # the cheeks one even skin colour (the owner, 7 Dec: "something scratches
        # the cheeks and under them": brown blotches from the repaint and Tripo's painted lines)
        flatten_face(body, tex, region, path, "cheeks")
        img = bpy.data.images.load(path)
        img.reload()
        tex = Texels(body, img)
        # then the rest of the face and head skin one flat colour (the owner, 7 Dec: "the dust will be gone": the
        # repaint keeps 30% of Tripo's grain)
        flatten_face(body, tex, region, path, "skin")
        img = bpy.data.images.load(path)
        img.reload()
        tex = Texels(body, img)
    img.name = f"{cid}_colour"
    simple_material(body, img, f"Cast_{cid}__character")
    rep["triangles"] = reduce(body, cfg["triangles"])
    tex = Texels(body, img)
    body.name = body.data.name = "Body"
    # skeleton, weights, animations
    rig = hb.kaykit_rig()
    if cfg.get("joints"):  # (D1111: the hand-read joints win over the face's chin, set by face_region)
        j.update(cfg["joints"])
    fit_rig(rig, j, s)
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    rep["head_fixed_vertices"] = head_owns_above_chin(body, j["neck_z"] * s, j, s)
    if not cfg.get("sleeves") and not cfg.get("wings") and not os.environ.get("NO_OFF_ARM"):  # (D194: for everyone; the sleeve and wing fixes own theirs)
        rep["off_arm_vertices"] = off_arm_follows_body(body, j, s, img)
    if cfg.get("wings"):
        rep["wing_vertices"] = wings_follow_chest(body, j, s, img)
    if cfg.get("sleeves"):
        rep["sleeve_vertices"] = sleeves_follow_arms(body, j, s, float(cfg["sleeves"]), cfg.get("squeeze", True))
    if cfg.get("hair_locks"):
        rep["hair_lock_vertices"] = hair_follows_chest(body, j, s, img)
    if prop:
        pg = body.vertex_groups.get("prop_piece")
        ids = [vv.index for vv in body.data.vertices if any(g.group == pg.index and g.weight > 0.5 for g in vv.groups)]
        only_bone(body, ids, prop)
        body.vertex_groups.remove(pg)
        rep["prop_vertices"] = len(ids)
    rep["vertex_groups"] = len(body.vertex_groups)
    unweighted = sum(1 for vv in body.data.vertices if not any(g.weight > 0.01 for g in vv.groups))
    rep["unweighted_vertices"] = unweighted
    rep["bones"] = len([b for b in rig.data.bones if b.use_deform])
    face, finfo = (None, None)
    if region and not cfg.get("no_face"):
        face, finfo = lay_face(cid, body, rig, tex, region, *cfg["face"], on_front=cfg.get("face_on_front", False),
                               keep_eyes=cfg.get("keep_eyes", False))
        rep["face_triangles"] = sum(len(p.vertices) - 2 for p in face.data.polygons)
    STANCE_NARROW[0] = cfg.get("narrow", 1.0)
    ARMS_OUT[0] = cfg.get("arms_out", 0.0)
    hb.ACTIONS = group_actions(cid)
    hb.hibi_actions(rig)
    rep["walk_planned_speed_units"] = round(natural_walk(rig, cfg.get("female", False)), 4)
    if cfg.get("swim"):
        rep["walk_planned_speed_units"] = round(swim_walk(rig), 4)
        tail_together(rig)
    rep["female"] = cfg.get("female", False)
    rep["ground_fix_units"] = tune_actions(body, rig)
    # the head to its class's size (head bone, within +-15%), then the whole character to its class height
    heads, height = CLASSES[cfg["class"]]
    hk, want = head_correction(j, crown, heads)
    if cfg["class"] not in NOT_PEOPLE:  # (D194: the head already resized in the mesh: resize_head)
        hk, want = 1.0, head_k
    if cfg.get("keep_head"):  # (the model's own proportions kept: the owner, 7 Dec, Koma and Kappa-kun)
        hk = 1.0
    scale_head(rig, hk)
    top_after = j["neck_z"] + (j["top"] - j["neck_z"]) * hk  # (fractions of the raw height)
    crown_after = j["neck_z"] + ((crown if crown is not None else j["top"]) - j["neck_z"]) * hk
    rep["head"] = {"scale": round(hk, 3), "wanted": round(want, 3), "clamped": abs(want - hk) > 1e-3,
                   "heads_tall_after": round(crown_after / (crown_after - j["neck_z"]), 2), "class_heads": heads}
    rep["class"] = cfg["class"]
    rep["height_m"] = height  # its class height (the owner, 7 Dec), with any hat or topknot on top
    world = height / (crown_after * s)
    rep["height_with_hat_m"] = round(top_after * s * world, 3)
    rep["pose_pictures"] = pose_pictures(body, rig, cid, j["top"] * s)
    rep["checks"] = checks(body, rig, world)
    # the walking speed that keeps the planted foot still: the walk's own stride per cycle (the planted ankle moves
    # back at exactly this pace; the measured foot speed above also counts the heel-to-toe roll)
    rep["checks"]["walk_feet"]["speed_m_s"] = round(rep["walk_planned_speed_units"] * world, 3)
    rep["bone_pictures"] = overlay(body, rig, cid, j, s)
    rig.scale = (world, world, world)  # its height in the world (the poses' hip offsets scale with it)
    if SUBDIVIDE_LEVELS > 0:  # (D192: smoother, finer: subdivided before the armature, applied at export, weights carried)
        sub = body.modifiers.new("Smooth", "SUBSURF")
        sub.levels = sub.render_levels = 1 if rep["raw"]["triangles"] > DENSE_RAW else SUBDIVIDE_LEVELS
        sub.uv_smooth = "PRESERVE_CORNERS"
        while body.modifiers.find("Smooth") > 0:
            bpy.ops.object.select_all(action="DESELECT")
            body.select_set(True)
            bpy.context.view_layer.objects.active = body
            bpy.ops.object.modifier_move_up(modifier="Smooth")
    bpy.context.view_layer.update()
    out = os.path.abspath(out_path(cid))
    k.export(out)
    rep["glb"] = os.path.relpath(out)
    rep["texture"] = list(img.size)
    rep["face"] = {key: (round(val, 4) if isinstance(val, float) else [round(x, 4) for x in val]) for key, val in finfo.items()} if finfo else None
    rep["model_height_units"] = round(j["top"] * s, 4)
    rep["name"], rep["role"] = cfg["name"], cfg["role"]
    with open(os.path.join(DATA, cid + ".json"), "w") as f:
        json.dump(rep, f, indent=1)
    write_character_data(cid, cfg, rep)
    print("CAST", cid, json.dumps({"tris": rep["triangles"], "heads": rep["raw"]["heads_tall"], "head": rep["head"],
                                   "h": rep["height_m"], "walk": rep["checks"]["walk_feet"], "seat": rep["checks"]["seat_m"]}))


# --- the object spirits (not human-shaped): a body and a head bone, the whole object moving as one --------------

# Per object spirit (Phase A2): its height in the game (m), its eye line and face card width (fractions of the model's
# height), and how it moves: "float" (hovers and bobs: the lantern, the cloth), "hop" (the one-legged umbrella),
# "waddle" (the little tree spirit); its signature move (asset-pipeline 6.5; the owner's request, 7 Dec).
OBJECTS = {
    # the helpers and animals (Phase A3; the owner, 7 Dec: the human rig bent their big heads, caps and ears wrongly):
    # moving as one soft piece; a face card only on the helpers with a bare face; animals and pets keep their own
    "h01_broom": {"height": 0.6, "eye": 0.72, "card": 0.42, "move": "hop", "special": "swing"},
    "h02_teapot": {"height": 0.45, "eye": 0.55, "card": 0.4, "move": "waddle", "special": "rattle", "no_card": True},
    "h03_basket": {"height": 0.55, "eye": 0.6, "card": 0.42, "move": "waddle", "special": "swing"},
    "h04_geta": {"height": 0.55, "eye": 0.66, "card": 0.4, "move": "hop", "special": "spin"},  # (a face: the owner)
    "h05_lantern": {"height": 0.55, "eye": 0.55, "card": 0.36, "move": "waddle", "special": "ripple"},
    "h06_ricebale": {"height": 0.55, "eye": 0.62, "card": 0.42, "move": "waddle", "special": "rattle", "turn": True},
    "h07_wateringcan": {"height": 0.55, "eye": 0.7, "card": 0.4, "move": "waddle", "special": "swing", "no_card": True},
    "h08_ricetub": {"height": 0.5, "eye": 0.62, "card": 0.5, "move": "waddle", "special": "rattle"},
    "a01_chicken": {"height": 0.4, "eye": 0.7, "card": 0.35, "move": "waddle", "special": "rattle", "turn": True,
                    "no_card": True},
    "a02_cow": {"height": 0.85, "eye": 0.6, "card": 0.4, "move": "waddle", "special": "swing", "no_card": True},
    "a03_shiba": {"height": 0.6, "eye": 0.7, "card": 0.4, "move": "hop", "special": "rattle", "no_card": True},
    "a04_cat": {"height": 0.6, "eye": 0.72, "card": 0.4, "move": "waddle", "special": "swing", "no_card": True},
    "a05_duck": {"height": 0.4, "eye": 0.62, "card": 0.4, "move": "waddle", "special": "swing", "no_card": True},
    "a06_heron": {"height": 0.85, "eye": 0.78, "card": 0.3, "move": "hop", "special": "ripple", "no_card": True},
    "y16_chochin": {"height": 0.75, "eye": 0.55, "card": 0.62, "move": "float", "special": "swing", "float": 0.12},
    "y17_karakasa": {"height": 1.0, "eye": 0.6, "card": 0.4, "move": "hop", "special": "spin"},
    "y18_ittan": {"height": 1.3, "eye": 0.86, "card": 0.2, "move": "float", "special": "ripple", "float": 0.2},
    "y20_kodama": {"height": 0.45, "eye": 0.64, "card": 0.5, "move": "waddle", "special": "rattle"},
}


def object_actions(rig, h, cfg):
    """Every action under the shared names (idle, walk, sit, wave, look, buy, special), keyed on the body bone:
    location (bone Y = up), a turn about the up axis or a lean, and a squash."""
    from mathutils import Quaternion
    pb = rig.pose.bones["hips"]
    up = Vector((0, 1, 0))
    lean = Vector((1, 0, 0))   # forward / back (bone X)
    side = Vector((0, 0, 1))   # to the side (bone Z)
    base = 0.0  # (floating is the game's: SpiritEffects "float", EFFECTS)

    def key(act_name, frames):
        act = hb._new_action(rig, act_name)
        for f, (lift, rot, sq) in frames:
            pb.location = (0, base + lift * h, 0)
            pb.rotation_quaternion = rot
            pb.scale = (1 + (1 - sq) * 0.5, sq, 1 + (1 - sq) * 0.5)
            pb.keyframe_insert("location", frame=f)
            pb.keyframe_insert("rotation_quaternion", frame=f)
            pb.keyframe_insert("scale", frame=f)
        hb._to_track(rig, act)
    q0 = Quaternion()
    tilt = lambda axis, deg: Quaternion(axis, math.radians(deg))
    key("idle", [(0, (0.0, q0, 1.0)), (24, (0.02, q0, 1.0)), (48, (0.0, q0, 1.0))])
    move = cfg["move"]
    if move == "hop":  # one leg: hop, squash on landing
        walk = [(0, (0.0, q0, 0.85)), (4, (0.08, q0, 1.05)), (8, (0.12, q0, 1.0)), (12, (0.0, q0, 0.85))]
    elif move == "waddle":
        walk = [(0, (0.0, tilt(side, 8), 1.0)), (6, (0.03, q0, 1.0)), (12, (0.0, tilt(side, -8), 1.0)),
                (18, (0.03, q0, 1.0)), (24, (0.0, tilt(side, 8), 1.0))]
    else:  # float: a slow bob with a lean into the way it goes
        walk = [(0, (0.0, tilt(lean, 6), 1.0)), (12, (0.04, tilt(lean, 8), 1.0)), (24, (0.0, tilt(lean, 6), 1.0))]
    key("walk", walk)
    key("sit", [(0, (-0.02 - base / h, q0, 0.85)), (24, (-0.01 - base / h, q0, 0.87)), (48, (-0.02 - base / h, q0, 0.85))])
    key("wave", [(0, (0.0, tilt(side, 12), 1.0)), (7, (0.02, tilt(side, -12), 1.0)), (14, (0.0, tilt(side, 12), 1.0))])
    key("look", [(0, (0.0, tilt(lean, 10), 1.0)), (22, (0.0, tilt(lean, 14), 1.0)), (44, (0.0, tilt(lean, 10), 1.0))])
    key("buy", [(0, (0.0, q0, 0.85)), (4, (0.15, q0, 1.1)), (8, (0.2, q0, 1.0)), (12, (0.0, q0, 0.85))])
    sp = cfg["special"]
    if sp == "swing":  # the lantern swings like a pendulum
        special = [(0, (0.0, tilt(side, 15), 1.0)), (12, (0.0, tilt(side, -15), 1.0)), (24, (0.0, tilt(side, 15), 1.0))]
    elif sp == "spin":  # the umbrella spins on its leg with a hop
        special = [(0, (0.0, q0, 0.9)), (6, (0.1, tilt(up, 120), 1.05)), (12, (0.12, tilt(up, 240), 1.0)),
                   (18, (0.0, tilt(up, 359.9), 0.9))]
    elif sp == "ripple":  # the cloth ripples
        special = [(0, (0.0, tilt(lean, 10), 1.0)), (8, (0.03, tilt(lean, -10), 0.95)), (16, (0.0, tilt(lean, 10), 1.0))]
    else:  # rattle: the tree spirit's head rattling
        special = [(0, (0.0, tilt(up, 20), 1.0)), (3, (0.0, tilt(up, -20), 1.0)), (6, (0.0, tilt(up, 20), 1.0)),
                   (9, (0.0, tilt(up, -20), 1.0)), (12, (0.0, tilt(up, 20), 1.0))]
    key("special", special)
    # the helpers' and animals' group actions (asset-pipeline 6.5), as movements of the whole body
    key("work", special)
    key("celebrate", [(0, (0.0, q0, 0.85)), (5, (0.2, tilt(up, 180), 1.1)), (10, (0.22, tilt(up, 359.9), 1.0)),
                      (15, (0.0, q0, 0.85))])
    key("sleep", [(0, (-0.02, tilt(lean, 8), 0.92)), (36, (-0.03, tilt(lean, 10), 0.9)), (72, (-0.02, tilt(lean, 8), 0.92))])
    key("react", [(0, (0.0, q0, 0.85)), (3, (0.12, tilt(lean, -8), 1.08)), (8, (0.0, q0, 0.9)), (12, (0.0, q0, 1.0))])
    pb.location, pb.rotation_quaternion, pb.scale = (0, 0, 0), q0, (1, 1, 1)


def build_object(cid):
    """An object spirit (OBJECTS): cleaned and repainted like the others, its own small rig and moves, its face card
    where its face is, its character data."""
    cfg = dict(cast_md()[cid], **OBJECTS[cid])
    rep = {"id": cid}
    os.makedirs(WORK.format(id=cid), exist_ok=True)
    body = load(cid, rep)
    img = colour_texture(body)
    raw = np.array([vv.co for vv in body.data.vertices])
    hgt = raw[:, 2].max() - raw[:, 2].min()
    s = 2.0  # model units for its height (scaled to its game height on export)
    centre = np.array([(raw[:, 0].max() + raw[:, 0].min()) / 2, (raw[:, 1].max() + raw[:, 1].min()) / 2, raw[:, 2].min()])
    for vv, c in zip(body.data.vertices, raw):
        vv.co = Vector((c - centre) / hgt * s)
    body.data.update()
    img.scale(TEXTURE_SIZE, TEXTURE_SIZE)
    img.filepath_raw = os.path.abspath(os.path.join(WORK.format(id=cid), f"{cid}_colour.png"))
    img.file_format = "PNG"
    img.save()
    img = bpy.data.images.load(img.filepath_raw)
    path = os.path.abspath(os.path.join(WORK.format(id=cid), f"{cid}_colour_flat.png"))
    img, rep["palette"] = repaint(img, path)
    img.name = f"{cid}_colour"
    simple_material(body, img, f"Cast_{cid}__character")
    rep["triangles"] = reduce(body, 4000)
    tex = Texels(body, img)
    body.name = body.data.name = "Body"
    # the rig: root, hips (the whole body), head (the face card) above the eye line
    arm = bpy.data.armatures.new("Rig")
    rig = bpy.data.objects.new("Rig", arm)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    ez = cfg["eye"] * s
    root = arm.edit_bones.new("root")
    root.head, root.tail = Vector((0, 0, 0)), Vector((0, 0, 0.1 * s))
    hips = arm.edit_bones.new("hips")
    hips.head, hips.tail, hips.parent = Vector((0, 0, 0)), Vector((0, 0, 0.3 * s)), root
    head = arm.edit_bones.new("head")
    head.head, head.tail, head.parent = Vector((0, 0, ez - 0.1 * s)), Vector((0, 0, ez + 0.1 * s)), hips
    bpy.ops.object.mode_set(mode="OBJECT")
    for b in arm.bones:
        b.use_deform = b.name != "root"
    body.parent = rig
    body.vertex_groups.new(name="hips").add(range(len(body.data.vertices)), 1.0, "REPLACE")
    body.modifiers.new("Rig", "ARMATURE").object = rig
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
    # the face card on its front, the colour there taken as its "skin" (the hair mask: nothing to hide)
    hs = tex.hits(Vector((0.0, -50.0, ez)), Vector((0, 1, 0)), most=1)
    colour = list(tex.colour(*tex.uv_at(hs[0][1], hs[0][0]))) if hs else [0.9, 0.8, 0.7]
    region = {"chin": ez - 0.3 * s, "head_height": 0.6 * s, "head_width": cfg["card"] * s * 1.2, "cx": 0.0,
              "top": ez + 0.3 * s, "width": cfg["card"] * s, "skin_ref": colour, "rows": []}
    face, finfo = (None, None) if cfg.get("no_card") else lay_face(cid, body, rig, tex, region, 1.0, 0.0,
                                                                     fixed=(ez, cfg["card"] * s))
    object_actions(rig, s, cfg)
    world = cfg["height"] / s
    rig.scale = (world, world, world)
    bpy.context.view_layer.update()
    out = os.path.abspath(out_path(cid))
    k.export(out)
    walk = {"float": 0.35, "hop": 0.45, "waddle": 0.25}[cfg["move"]]
    rep.update({"height_m": cfg["height"], "class": "object", "head": {"scale": 1.0},
                "checks": {"walk_feet": {"speed_m_s": walk}, "seat_m": 0.0}, "name": cfg["name"], "role": cfg["role"],
                "face": {key: (round(val, 4) if isinstance(val, float) else [round(x, 4) for x in val])
                         for key, val in finfo.items()} if finfo else None})
    with open(os.path.join(DATA, cid + ".json"), "w") as f:
        json.dump(rep, f, indent=1)
    write_character_data(cid, dict(cfg, **{"class": "object", "no_face": cfg.get("no_card", False)}), rep)
    print("OBJECT", cid, json.dumps({"tris": rep["triangles"], "h": cfg["height"]}))


def pose_name(j):
    """From the arm span (hanging kimono sleeves fool the arms' angle): a T-pose spans most of the height."""
    span = 2 * j["tip"] / j["top"]
    return f"T-pose (arm span {span:.2f} of the height)" if span > 0.6 else (
        f"A-pose (arm span {span:.2f})" if span > 0.42 else f"arms down (span {span:.2f})")


def import_report(cid):
    """Step 1 only: what came out of Tripo (no cleanup, nothing exported)."""
    rep = {"id": cid}
    body = load(cid, rep)
    co = np.array([vv.co for vv in body.data.vertices])
    co[:, 2] -= co[:, 2].min()
    norm = co / co[:, 2].max()
    j = measure(norm, BVHTree.FromPolygons([Vector(c) for c in norm], [tuple(p.vertices) for p in body.data.polygons]),
                CAST[cid].get("arms_below"), CAST[cid].get("arms_front", False), CAST[cid].get("shoulder"), cid[0] == "y" or CAST[cid].get("waist_shoulder", False))
    rep["raw"]["pose"] = pose_name(j)
    img = colour_texture(body)
    if img is not None:
        s = hb.HIP_UP * U / j["hip_z"]
        for vv, c in zip(body.data.vertices, norm):
            vv.co = Vector((c - np.array([(norm[:, 0].max() + norm[:, 0].min()) / 2, (norm[:, 1].max() + norm[:, 1].min()) / 2, 0])) * s)
        body.data.update()
        j["crown_at"], j["beard"] = CAST[cid].get("crown"), CAST[cid].get("beard", False)
        region = face_region(Texels(body, img), j, s, CAST[cid].get("chin"))
        rep["face_region_found"] = bool(region)
        if region is None and CAST[cid].get("chin"):
            j["neck_z"] = CAST[cid]["chin"]
    rep["raw"]["heads_tall"] = heads_tall(j, CAST[cid].get("crown"))
    rep["class"] = CAST[cid]["class"]
    rep["joints"] = {key: (round(val, 3) if isinstance(val, float) else val) for key, val in j.items()}
    os.makedirs(os.path.join(DATA, "import"), exist_ok=True)
    with open(os.path.join(DATA, "import", cid + ".json"), "w") as f:
        json.dump(rep, f, indent=1)
    r = rep["raw"]
    print("IMPORT", cid, json.dumps({"tris": r["triangles"], "h": r["height"], "heads": r["heads_tall"], "pose": r["pose"],
                                     "islands": r["islands"], "open": r["open_edges"], "base": r["base"]["looks_like_base"],
                                     "tex": r["textures"], "face": rep.get("face_region_found")}))


def main():
    os.makedirs(DATA, exist_ok=True)
    args = sys.argv[sys.argv.index("--") + 1:]
    report = "--report" in args
    if "--data" in args:  # rewrite data/characters/<id>.tres from the last build's numbers (no model rebuilt)
        for cid in [a for a in args if not a.startswith("--")]:
            rep_ = json.load(open(os.path.join(DATA, cid + ".json")))
            cfg_ = dict(CAST[cid]) if cid in CAST else dict(cast_md()[cid], **OBJECTS[cid], **{"class": "object"})
            write_character_data(cid, cfg_, rep_)
        return
    ids = []  # ids, or a group's letter (c, s, f, x, y): all of that group; nothing: the day customers
    for a in (x for x in args if not x.startswith("--")):
        ids += [c for c in list(CAST) + list(OBJECTS) if c[0] == a] if len(a) == 1 else [a]
    ids = ids or [c for c in CAST if c[0] == "c"]
    for cid in ids:
        if cid in OBJECTS:
            build_object(cid)
        else:
            import_report(cid) if report else build(cid)


if __name__ == "__main__":
    main()
