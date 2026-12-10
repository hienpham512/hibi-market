# HIBI Market — Asset Pipeline

How every piece of 3D art is made. **Part A (sections 1–11): characters** (humans, spirits, tsukumogami helpers,
animals). **Part B (sections 12–20): environment and props** (buildings, stalls, farm objects, nature, water,
terrain, decorations). This doc applies the art bible (`art-bible.md`) to production; read both. Where things go in
the world: `world.md`.

# Part A — Characters

## 1. The core rule: who makes what

Scripted Blender characters built from primitives look crude: code can't judge appeal, proportion or silhouette.
So **shapes come from an artist or an AI 3D tool; Claude Code does the technical work around them.**

| Step | Who | Notes |
| --- | --- | --- |
| Concept art (front, side, back) | Owner / artist | Hibi Town's painted chibi style; the source of truth for each character |
| Base shape (the mesh) | Artist, AI image-to-3D tool, or the owner in Blender | Never Claude Code from primitives (except throwaway blockouts) |
| Cleanup, scale, orientation, poly reduction | Claude Code (Blender scripts) or artist | Scripted and repeatable |
| Painted textures in the palette | Artist / owner; Claude Code may paint flat palette fills and simple strokes | AI textures are always repainted |
| Painted face sheets (expressions) | Owner / artist; Claude Code may draft from Hibi Town faces | Faces carry the cuteness: highest priority for quality |
| Rig and skin weights | Claude Code (Rigify / scripted) or artist | Shared skeleton per body type |
| Animations | Artist or library (Universal Animation Library), retargeted by Claude Code | Then tuned for timing |
| Toon material, face system, Godot import, LOD, tests | Claude Code | Fully scripted |
| Final review | Owner | Checklist in section 9 |

Claude Code may still build **blockouts** (rough grey shapes for scale and camera tests). Blockouts never ship and are
named `*_blockout`.

## 2. Style targets (from the art bible, made concrete)

- **Proportions (humans):** soft stylized figures with **fixed proportion classes by age and height** (table in
  `cast.md`), scaled from the approved model `art_source/characters/_reference/approved_proportions_child.png`
  (child, about 3.8 heads): small child 3.5, child 3.8, teen 4, adult 4.25 (1.35 m), elders 4–4.25, large and tall
  adults 4.25–4.5. After rigging, the head bone may be scaled within
  ±15% to match the class; the line-up test checks every character against the height chart.
- **Head:** large and round with soft rounded cheeks and full soft hair volume; a gently flattened face area where
  the painted face layers sit. Never square or box-shaped.
- **Body:** small torso, slim short limbs, simple hands (thumb + fingers as one or two shapes), small feet or sandals.
- **Clothes:** simple volumes (kimono, yukata, happi, aprons, hakama) with painted folds and patterns, not modelled wrinkles.
- **Hair:** full, soft volume in a few large painted clumps; strong silhouette; no thin strands.
- **Spirits:** folklore shapes, slightly stranger proportions allowed (long tails, floating, oversized ears or masks),
  same finish. Kitsune and tanuki on four legs or upright depending on the design; decide per spirit in concept.
- **Tsukumogami:** the object first (umbrella, lantern, teapot, sandal), then a painted face and small stubby limbs.
- **Animals:** chibi, rounded-box bodies, painted faces, same rules.
- **Silhouette test:** filled black, every character is recognisable at game zoom from the default camera and from all
  4 corners.
- **Light and shading:** the project's toon material (three soft steps, warm plum shadows, warm key + bounce) and the
  no outline (D38, D56: no outline shells in the models, no painted outlines on cards). No textures with baked shading or highlights; light comes from the shader.

## 3. Choosing a source per character

| Source | Use for | Quality | Speed | Cost |
| --- | --- | --- | --- | --- |
| A. Free CC0 models (Quaternius) | Placeholders, rig and animation tests | Off-style | Immediate | Free |
| B. AI image-to-3D from our concept art | Customers, spirits, helpers when no artist | Good after cleanup | Fast | Tool subscription |
| C. Commissioned 3D artist | Base bodies, hero spirits, the whole cast if budget allows | Best | Slow | Highest |
| D. Owner models in Blender | Any, when time allows | Full control | Slow | Free |

Recommended mix: **A now** for look-dev and code; **C or B for the base bodies** (one human base, one spirit base);
then the rest of the fixed cast (`cast.md`), one character at a time.

## 4. Route A — CC0 placeholders (now)

- **Quaternius Universal Base Characters** (CC0, glTF, ~13k tris, Godot-ready) for human rig and animation tests,
  with the **Universal Animation Library** for idle, walk and gestures.
- Their proportions are not chibi. For look-dev they may get a scaled-up head (about 1.3×) and shorter legs through bone
  scale, accepted as placeholders only.
- Give them our toon material and a painted face plane, so code, camera and lighting can be tested.
- Quaternius' **Stylized Nature MegaKit** (CC0) may be used for reference or placeholder props only; shipped world art
  follows the art bible.
- Keep a `LICENSES.md` entry for every third-party file (source page, licence, date). Name placeholders
  `*_placeholder`. Nothing from route A ships without a decision in `decisions.md`.

## 5. Route B — AI image-to-3D from our concept art

### 5.1 Prepare the input image
- One character per image, full body, front view (add side and back views if the tool accepts several).
- A- or T-pose, arms slightly away from the body, legs apart, feet flat.
- **No face details** (or a very simple neutral face): the face is painted later as a face sheet.
- Flat colours in the palette, clear shapes, no cast shadows, plain light background.
- Hibi Town's painted chibi art is a good starting point; redraw it in A-pose if needed.

### 5.2 Generate
- Use a tool that exports glTF/FBX with a low-poly or quad mesh option (e.g. Tripo, Meshy, Rodin). Target 8–15k tris
  out of the tool; it gets reduced in cleanup.
- Generate 2–4 versions, pick the one with the cleanest silhouette, not the most detail.
- Check the tool's licence allows commercial use and ownership of the output. Steam asks developers to disclose
  AI-generated content on the store page: record every AI-made asset in `LICENSES.md` with the tool and date.

### 5.3 Clean up in Blender (Claude Code can script most of this)
1. Import, set scale (meters; height per section 2), feet at origin, facing −Y in Blender (glTF export makes it −Z
   forward in Godot).
2. Remove floating bits and internal faces; merge by distance; recalculate normals.
3. Mirror for symmetry where the design is symmetric.
4. **Flatten the face area** into a smooth, slightly flat front; delete any sculpted eyes, nose or mouth.
5. Reduce to budget (section 6): decimate or retopologise; keep clean edge loops at shoulders, elbows, hips, knees, neck.
6. Separate material zones: body/skin, clothes, hair, accessories; then UV unwrap into one atlas.
7. **Repaint the texture:** AI textures are noisy and photographic. Replace with flat palette fills plus painted
   strokes (folds, patterns, wood grain), no baked light. Keep the colour IDs from the concept.
8. Add the face plane (section 6.3).
9. Rig and skin (section 6.4), test-pose, fix weights.
10. Export glTF (section 6.6), run the import checks (section 8).

## 6. Technical specification

### 6.1 Scale, axes, pivots
- Meters. Origin at the feet, centred. Forward = −Y in Blender → −Z in Godot. +Z up in Blender → +Y in Godot.
- Apply all transforms before export.

### 6.2 Budgets
| Type | Tris | Texture atlas | Bones |
| --- | --- | --- | --- |
| Customer (human) | 3–6k | 1024² | ≤ 40 |
| Child | 2.5–5k | 1024² | ≤ 40 |
| Spirit | 3–8k | 1024² | ≤ 55 (tails, ears) |
| Tsukumogami helper | 1.5–4k | 512² | ≤ 25 |
| Small animal | 1.5–4k | 512² | ≤ 30 |
| Face sheet | 4 quads (face plane) | 512² (expressions atlas) | — |

### 6.3 Face system (painted, layered, animated)
Every character **has eyes, eyebrows and a mouth**, and they **move**. They are painted, not sculpted, because
painted faces animate cleanly and stay cute at game zoom. (The AI tool generates a blank face only so the generated
geometry doesn't get in the way; the real face is added here.)

**Layers** (small planes or decals on the flattened face area, parented to the head bone, each with its own material):
| Layer | What it does | How it moves |
| --- | --- | --- |
| Eye whites / eye shape | the eye outline and white | flipbook: open, half, closed, happy arcs (^ ^), surprised, sleepy |
| Pupils (with shine) | where the character looks | slide inside the eye (UV offset or small offset bone): look at stall, at the player's cursor, at another customer |
| Eyebrows | emotion | small move and rotate (offset bones): worried, happy, cross, surprised |
| Mouth | expression and "talking" | flipbook: smile, open smile, small o, flat, wavy (nervous), chewing; talk loop alternates 2–3 shapes |
| Blush | warmth | fades in and out (opacity) |
| Extras | per character | sweat drop, sparkle in the eyes, sleepy "zzz", tears of joy (painted cards) |

- Each flipbook is a small atlas (e.g. 4×2 cells of 128 px at least, painted at 2–3× display size). Changing a shape
  = changing the cell index (shader parameter).
- **Blink** automatically every 3–6 s with variation; double blink sometimes.
- **Look-at:** pupils follow a target (stall, item, other character) within limits; the head bone turns a little too.
- **Expressions** are presets combining layers (happy = happy eyes + raised brows + open smile + blush), keyed in
  animations or set by code (on buy, on waiting, on a gift).
- **Talking** (picture-bubble moments): the mouth loops 2–3 shapes with a soft "mumble" sound; no lip sync needed.
- Spirits may differ: masks (no mouth), glowing eyes (emission), a single big eye (lantern spirit), animal muzzles
  with a painted mouth on the muzzle.
- Warm dark brown or navy lines, never black. Face layers cast no shadow and are not darkened by the shadow band, so
  faces stay readable at night.
- Why not sculpted faces with blend shapes: they cost much more to make for every NPC, AI-generated face geometry is
  messy to rig, and Hibi Town's sculpted-face test lost its cuteness at game size.

### 6.4 Rig
- **Human skeleton:** one shared skeleton for all human bodies, compatible with the Universal Animation Library naming
  so library animations retarget directly. Root at the feet; hips, spine (2), chest, neck, head, shoulders, arms,
  forearms, hands (thumb + one mitten bone), legs, shins, feet, toes.
- Extra bones only where needed: hair clump, sleeves (kimono), apron, ears, tail chain (3–5 bones), scarf.
- **Quadruped spirit skeleton** (kitsune, tanuki, animals): shared per body type, with tail chains.
- Helpers: tiny custom rigs (hop body, two arms, face).
- Godot: use a SkeletonProfile/BoneMap for the human skeleton so animations retarget at import.

### 6.5 Animations
| Character | Animations (loop = L) |
| --- | --- |
| Customer | idle L, walk L, look at stall, browse L, buy (happy), wait L, wave, leave turn, sit L (optional) |
| Child | idle L, run L, point, jump-happy |
| Spirit (each) | float/idle L, walk or glide L, appear, disappear, buy (happy), one signature move (tail swish, belly drum, lantern bob) |
| Helper | idle L, hop-walk L, work L, celebrate, sleep L |
| Animal | idle L, walk L, sit L, react |

- Timing: strong key poses, slight squash and stretch through bone scale, overlap on ears, tails, sleeves, hair.
- Try a stepped 12 fps sampling for a hand-animated feel in look-dev; keep it only if it reads better.
- Walk cycles 0.8–1.0 s; loops seamless; root motion off (paths move the character).
- Expression keys (blink every 3–6 s with variation, happy on buy) live on the face parameter, not in the mesh.

### 6.6 Export (glTF)
- `.glb`, +Y up, apply modifiers, include animations as separate actions (NLA strips), no cameras or lights, no
  embedded shading textures beyond the base colour atlas.
- Names: `char_<type>_<id>.glb` (e.g. `char_customer_farmer.glb`), `spirit_<kind>_<id>.glb`, `helper_<object>.glb`,
  `animal_<kind>.glb`. Face atlases: `face_<id>.png`.
- Source files stay outside the Godot project: `art_source/characters/<id>/` (with a `.gdignore`), tracked with Git LFS.

## 7. A fixed cast (no variants)
- The game has a fixed cast of unique characters (`cast.md`); each one keeps one body and one outfit forever.
- No outfit swapping, palette swapping or random combinations: each character is its own model and texture.
- Shared skeletons per body type (adult, child, spirit-humanoid, creature) keep animations reusable.
- Character data (`data/characters/<id>.tres`) holds the model, face atlas, voice "mumble" pitch, schedule
  (day/night, season), favourite goods and regular story id.

## 8. Import into Godot (Claude Code)
- An import script assigns the project's toon materials and the face material, sets shadows
  (face plane off), builds the AnimationLibrary, and checks budgets (tris, bones, texture size) and fails loudly.
- `MarketCharacter` (`src/world/characters/`) reads the character data and drives the face atlas.
- **Textures are imported at 512 px** (D238): every `.png.import` in `assets/models/characters/<id>/` sets
  `process/size_limit=512`. Paint and export at 1024, which stays in `art_source/` and the `.png`; the game uses 512.
  `test_character_textures_import_at_512` fails for a new character until its imports are set.
- LOD: lower-poly mesh or fewer animated bones at far zoom; animation paused off screen.
- A test per character: loads, has the required animations, within budget, face parameter works.

## 9. Review checklist (every character, before it's accepted)
- [ ] Matches its concept art; silhouette readable at game zoom (black-fill test).
- [ ] Looks right from the default camera, all 4 corners, and the closest zoom.
- [ ] Day, golden hour, ōmagatoki and night: readable, warm, silhouette clear, face never lost in shadow.
- [ ] No sphere/"plastic doll" look; shapes are rounded boxes and tapered forms; no sculpted face.
- [ ] Textures painted, no baked light, palette colours only.
- [ ] Face sheet: eyes, shine and blush read at game zoom; blink works.
- [ ] Within budget (tris, texture, bones).
- [ ] All required animations, loops seamless, timing snappy.
- [ ] Side by side with Hibi Town's characters: same world, same charm.
- [ ] Licence and origin recorded in `LICENSES.md` (CC0, AI tool, or artist contract).

## 10. Commissioning an artist (route C)
Give the artist:
- `art-bible.md`, this doc, Hibi Town character references and our look-dev screenshots.
- Concept art per character (or ask them to draw it first, approved by the owner).
- Deliverables: concept turnaround → blockout (approve at game camera) → final mesh + painted atlas → face atlas →
  rig on our skeleton → animations (or retarget-ready).
- Specs: section 6 (scale, budgets, face system, skeleton naming, export settings, names).
- Rights: full commercial rights and ownership transferred to the owner (work-for-hire or written licence), no AI use
  unless agreed, source files included.
- Review points at blockout and before rigging, always in the game's camera with our toon shader.

## 11. Order of work
1. Now: replace the current scripted characters with route A placeholders (one human, one spirit) using our toon
   material and painted face plane; keep testing camera, lighting and animation.
2. Owner picks route B or C for the **human base** and **one spirit** (kitsune).
3. Make those two to final quality; pass the checklist; compare with Hibi Town.
4. Lock the human skeleton and animation set; then produce the rest of the cast (`cast.md`).
5. Spirits one by one, then helpers, then animals, in MVP order (`mvp-roadmap.md`).

# Part B — Environment and props

## 12. Why props are different from characters
Buildings, stalls and props are mostly boxes, planks, posts and roofs, which code builds well. Hibi Town's world art
(its "way A") was made exactly this way, with Blender scripts plus painted cards, and the owner approved it. So for
environment art **a scripted Blender kit is a real production route**, as long as it follows the art bible and is
checked visually. Organic or sculptural objects (statues, guardian lions, pottery, food sculptures) follow the
character routes instead (AI image-to-3D or an artist).

## 13. Sources by object type
> Update (owner, 6 Dec): Tripo is also used for buildings, stalls, workshops, decorations, boats and nature, with
> the cleanup in `object-prompts.md` section 5. The scripted kit stays for modular grid pieces (pier planks,
> boardwalk, long fences, walls, paths) and for repairs. Prompts: `object-prompts.md`.

| Object | Route | Notes |
| --- | --- | --- |
| Stalls, stores, workshops, farm buildings, storehouse | **1. Scripted kit** | Hibi Town toon-kit rules; reference image required |
| Fences, crates, barrels, signs, lanterns, benches, bridges, piers, boardwalks | **1. Scripted kit** | Modular pieces on the grid |
| Crops, flowers, leaves, grass tufts, food on shelves, noren, banners, patterns | **2. Painted cards** (code-painted at 8×, shipped 2–4×) | `tools/paint/` |
| Trees and bushes | **1 + 2**: scripted trunk/branches + painted leaf cards | Never sphere crowns |
| Rocks, bushes, background filler | **3. CC0 packs, restyled** (Quaternius Stylized Nature MegaKit, Kenney) | Our material, palette |
| Statues (jizō, komainu, kitsune, tanuki), pottery, lucky cats | **4. AI image-to-3D**, cleaned like characters | Painted texture, simple shapes |
| Hero pieces: market gate (torii/鳥居 arch), shrine, final store levels, the big bridge | **5. Artist**, or route 1 with extra care and owner review | The places players look at most |
| Water, terrain, sky | **6. Shaders + painted textures** (section 17) | Claude Code |

## 14. Route 1 — the scripted Blender kit (rules)
- **Start from Hibi Town's kit** (`kayba/hibi-town/tools/art_pass_3/blender/toon_kit.py`, `style_a.py`): bevelled boxes,
  planks, tapered thick roofs with overhang, lathed pots (its inverted-hull outline is not used: D56). Port its shape helpers into
  `tools/blender/market_kit.py`; never edit Hibi Town.
- **Every object starts from a reference:** a concept sketch by the owner, or reference photos of real Japanese
  buildings and stalls (Edo-period shotengai, lakeside villages, Kyoto machiya, fishing villages, summer festival
  stalls). The reference goes into `art_source/env/<id>/ref/`. No reference, no model.
- **Proportions:** chunky and slightly oversized (cozy, toy-like scale): thick posts, deep eaves, big lanterns,
  doors ~1.6× a customer's height. Never thin or realistic.
- **Hand-made feel:** each script adds small randomness: planks of uneven length, a leaning post, a sagging roof
  ridge (1–3°), slightly irregular tiles. Seeded so results are repeatable.
- **Detail is painted, not modelled:** wood grain, roof tiles, cloth patterns, signs and kanji are texture work.
- **Modular:** stores are built from shared parts (base platform, posts, counter, roof types, awning, noren,
  sign board, shelves) so upgrades swap parts (lv1 cart → lv2 stall → lv3 shop → lv4 two-storey shop).
- **Visual check (mandatory):** after each build, render the object from the game camera (default + 4 corners +
  closest zoom) with the toon material and compare with the reference. Use Blender MCP viewport screenshots where
  available, or the capture tool. Iterate until it matches; record the screenshots in the progress file.

## 15. Route 2 — painted cards
- Painted in code at 8× master size with soft gouache strokes, palette colours, warm-brown linework, cream highlights.
- Shipped at 2–4× display size with mipmaps; alpha-cut edges slightly irregular (no vector-clean edges).
- Used as: leaf clusters (crossed or fanned cards), crop stages, flower heads, food piles on stall counters,
  noren curtains, banners (のぼり), shop signs, festival decorations, falling petals and leaves.
- Food is glossy and warm: shiny highlights, steam where hot (art style guide).
- Each card has a pivot at its base for wind sway (vertex shader).

## 16. Routes 3–5 — restyled packs, AI objects, artists
- **Restyled packs:** reimport, apply our toon material, repaint vertex/texture colours into the palette,
  remove any glossy or realistic material, rescale to our chunky proportions. Record in `LICENSES.md`.
- **AI image-to-3D objects:** same cleanup as characters (section 5.3): simplify, fix normals, flatten fine detail,
  repaint texture, our material.
- **Artist commissions:** same brief rules as section 10, with section 18 specs.

## 17. Water, terrain and sky (route 6)
- **Water** (the market sits on a river, lake and beach, see `world.md`):
  - One stylized water shader with parameters per body of water: river (flow direction and speed), lake (calm,
    gentle swell), sea-side beach (small waves on the sand).
  - Painted look: a few flat colour bands (shallow teal near the shore → deeper blue), soft painted foam lines along
    shores and around posts, gentle highlight streaks; **no realistic reflections or refraction**.
  - Lanterns at night: painted light streaks on the water under each lantern (cheap glow cards), plus a soft
    screen-space reflection only if it stays painterly and fast.
  - Rain: ring ripples; wind: ruffle; seasons: sakura petals drifting in spring, floating leaves in autumn, a
    thin ice edge in winter coves.
  - Shoreline: a foam/wet-sand band on the beach that moves with the waves.
- **Terrain:** painted ground textures blended by a splat map (grass, soil, path stone, sand, wet sand, moss), with
  grass tufts as cards and MultiMesh. Paths and plazas as separate painted meshes for crisp edges.
- **Sky:** the painted gradient sky and cloud layers from `lighting.md`; distant hills and mountains as painted
  layered cards with atmospheric haze (bluer and lighter with distance).

## 18. Technical specification (environment)
| Type | Tris | Texture |
| --- | --- | --- |
| Small prop (crate, lantern, sign) | 100–800 | shared prop atlas (2048²) |
| Decoration (bench, statue, planter) | 300–2,000 | shared atlas or 512² |
| Stall (lv1–lv2) | 1.5–5k | 1024² |
| Store (lv3–lv4) / workshop | 4–12k | 1024²–2048² |
| Hero building (gate, shrine) | 8–20k | 2048² |
| Tree | 1–2k trunk + leaf cards | leaf card atlas |
| Bridge, pier piece | 500–3,000 | shared wood atlas |

- Meters; origin at the base centre; grid size 1 m (decorations snap to 0.5 m); footprints in whole cells.
- Every placeable object declares its footprint, front cell (where customers stand) and whether it may stand on a
  pier/boardwalk.
- Names: `stall_<store>_lv<n>.glb`, `store_<store>_lv<n>.glb`, `farm_<building>_lv<n>.glb`, `decor_<id>.glb`,
  `nature_<id>.glb`, `water_<id>`, `pier_<piece>.glb`. Sources in `art_source/env/<id>/` with `.gdignore`, Git LFS.
- Import script: toon material, shadow settings (small cards no shadow, D20), collision footprint, LOD for
  large buildings, budget checks that fail loudly.

## 19. Review checklist (environment)
- [ ] Matches its reference; chunky, cozy proportions; reads at game zoom.
- [ ] Default camera, 4 corners and closest zoom all look finished (backs and sides too).
- [ ] Day, golden hour, ōmagatoki, night (lanterns), rain: warm, readable, silhouette clear.
- [ ] Hand-made unevenness present; no perfect machine geometry; no spheres for foliage.
- [ ] Painted textures, palette only, no baked light; food glossy and warm.
- [ ] Footprint, front cell and grid snapping correct; customers can reach it.
- [ ] Within budget; licence/origin in `LICENSES.md` for anything not made in-house.
- [ ] Side by side with Hibi Town: same world.

## 20. Order of work (environment)
1. Port Hibi Town's kit shape helpers; rebuild the look-dev stall with them (reference first).
2. Water shader + one stretch of river bank and beach in the look-dev scene (the market's identity).
3. Modular store kit (lv1–lv4) for the three MVP stores; farm buildings for the MVP (see `world.md`).
4. Trees and nature set; terrain splat; restyled filler.
5. Decorations in MVP order; hero pieces last, with the owner's review.
