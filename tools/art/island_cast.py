"""The Lighthouse Island's twelve people (D834): each a cast body (its model and face) with its own clothes, the base's
colour texture repainted: skin and hair kept, the clothes' colours moved to the island's palette (sea indigo, salt
white, kelp green, coral, driftwood grey…) by hue, saturation and value. Writes
assets/models/characters/<id>/char_customer_<id>_colour.png and data/characters/<id>.tres.
  python3 tools/art/island_cast.py
"""
import colorsys
import glob
import os

from PIL import Image

# id, name, role, base cast id, (hue to, saturation x, value x) for the clothes
CAST = [
    ("i01_isamu", "Isamu", "The island's ferryman", "c12_daichi", (0.62, 1.1, 0.85)),
    ("i02_shio", "Shio", "The salt-maker", "c06_yui", (0.10, 0.45, 1.15)),
    ("i03_ami", "Ami", "The net-mender", "c21_emi", (0.58, 0.9, 0.9)),
    ("i04_umi", "Umi", "The pearl diver", "c13_akane", (0.52, 0.5, 1.2)),
    ("i05_nagi", "Grandma Nagi", "The island's cook", "c04_fumi", (0.07, 1.0, 0.9)),
    ("i06_hikari", "Hikari", "The lighthouse keeper's grandchild", "c02_kenta", (0.65, 1.0, 1.0)),
    ("i07_kai", "Kai", "A young fisherman", "c07_sota", (0.47, 0.9, 0.9)),
    ("i08_tsuru", "Granny Tsuru", "Gathers shells on the shore", "c19_midori", (0.33, 0.6, 0.95)),
    ("i09_minato", "Minato", "The harbour master", "c20_riku", (0.60, 0.7, 0.75)),
    ("i10_kaede", "Kaede", "The island's herbalist", "c10_sakura", (0.28, 0.8, 0.95)),
    ("i11_rokuro", "Rokuro", "The boat builder", "c22_goro", (0.08, 0.5, 0.8)),
    ("i12_nami", "Little Nami", "A girl of the island", "c03_mio", (0.95, 0.7, 1.1)),
]


def skin_or_hair(h, s, v):
    """Skin (warm, light, soft) and hair (dark, or very dull) stay as they are."""
    if v < 0.22:
        return True  # (black hair, shadows)
    if 0.0 <= h <= 0.13 and 0.12 <= s <= 0.62 and v > 0.55:
        return True  # (skin tones)
    if s < 0.10:
        return v < 0.5  # (greys: dark ones are hair; light ones are cloth, repainted below)
    return False


def repaint(src, dst, to):
    hue, sat_k, val_k = to
    im = Image.open(src).convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if skin_or_hair(h, s, v):
                continue
            if s < 0.10:  # (a light grey or white cloth: tinted a little)
                nh, ns, nv = hue, 0.12 * sat_k, v * min(1.1, val_k)
            else:
                nh, ns, nv = (hue + (h - 0.5) * 0.08) % 1.0, min(1.0, s * sat_k), min(1.0, v * val_k)
            nr, ng, nb = colorsys.hsv_to_rgb(nh, ns, nv)
            px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
    im.save(dst)


def main():
    for cid, name, role, base, to in CAST:
        src_files = glob.glob("assets/models/characters/%s/*colour*.png" % base)
        if not src_files:
            print("NO TEXTURE", base)
            continue
        os.makedirs("assets/models/characters/%s" % cid, exist_ok=True)
        dst = "assets/models/characters/%s/char_customer_%s_colour.png" % (cid, cid)
        repaint(src_files[0], dst, to)
        base_data = open("data/characters/%s.tres" % base, encoding="utf-8").read()
        def field(k, default):
            for line in base_data.splitlines():
                if line.startswith(k + " = "):
                    return line.split(" = ", 1)[1]
            return default
        model = [l for l in base_data.splitlines() if 'id="2_model"' in l][0]
        lines = ['[gd_resource type="Resource" script_class="CastCharacterData" load_steps=4 format=3]', "",
                 '[ext_resource type="Script" path="res://src/world/characters/cast_character_data.gd" id="1_data"]',
                 model,
                 '[ext_resource type="Texture2D" path="res://%s" id="3_tex"]' % dst, "", "[resource]",
                 'script = ExtResource("1_data")', 'id = &"%s"' % cid, 'display_name = "%s"' % name, 'role = "%s"' % role]
        for k_ in ("proportion_class", "height_m"):
            lines.append("%s = %s" % (k_, field(k_, "")))
        lines.append('model = ExtResource("2_model")')
        for k_ in ("keeps_model_face", "special_face", "walk_speed_m_s", "seat_height_m", "head_scale"):
            v = field(k_, None)
            if v is not None:
                lines.append("%s = %s" % (k_, v))
        lines.append('colour_texture = ExtResource("3_tex")')
        face = [l for l in base_data.splitlines() if l.startswith("face_atlas = ")]
        if face:  # (the base's painted face, its own resource line carried over)
            fid = face[0].split('"')[1]
            lines.insert(4, [l for l in base_data.splitlines() if 'id="%s"' % fid in l][0])
            lines.append(face[0])
            lines[0] = lines[0].replace("load_steps=4", "load_steps=5")
        open("data/characters/%s.tres" % cid, "w", encoding="utf-8").write("\n".join(lines) + "\n")
        print("CAST", cid, "from", base)


if __name__ == "__main__":
    main()
