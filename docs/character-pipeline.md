# HIBI Market — Character Pipeline

How every 3D character is made: humans, spirits, tsukumogami helpers and animals.
This doc applies the art bible (`art-bible.md` "Characters and spirits") to production. Read both.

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
| Toon material, outline, face system, Godot import, variants, LOD, tests | Claude Code | Fully scripted |
| Final review | Owner | Checklist in section 9 |

Claude Code may still build **blockouts** (rough grey shapes for scale and camera tests). Blockouts never ship and are
named `*_blockout`.

## 2. Style targets (from the art bible, made concrete)

- **Proportions (humans):** chibi, about 2.5–3 heads tall. Height in the world about 1.1–1.3 m, so a customer reads
  clearly next to a 2.5 m stall at game zoom. Children shorter (2–2.5 heads).
- **Head:** large, soft box shape with rounded corners, a flatter front where the face sits. Never a perfect sphere.
- **Body:** rounded box torso, short tapered limbs, simple mitten-like hands (thumb + one shape), chunky feet or sandals.
- **Clothes:** simple volumes (kimono, yukata, happi, aprons, hakama) with painted folds and patterns, not modelled wrinkles.
- **Hair:** a few chunky painted clumps; strong silhouette; no strands or cards of thin hair.
- **Spirits:** folklore shapes, slightly stranger proportions allowed (long tails, floating, oversized ears or masks),
  same finish. Kitsune and tanuki on four legs or upright depending on the design; decide per spirit in concept.
- **Tsukumogami:** the object first (umbrella, lantern, teapot, sandal), then a painted face and small stubby limbs.
- **Animals:** chibi, rounded-box bodies, painted faces, same rules.
- **Silhouette test:** filled black, every character is recognisable at game zoom from the default camera and from all
  4 corners.
- **Light and shading:** the project's toon material (three soft steps, warm plum shadows, warm key + bounce) and the
  warm-brown outline shell. No textures with baked shading or highlights; light comes from the shader.

## 3. Choosing a source per character

| Source | Use for | Quality | Speed | Cost |
| --- | --- | --- | --- | --- |
| A. Free CC0 models (Quaternius) | Placeholders, rig and animation tests | Off-style | Immediate | Free |
| B. AI image-to-3D from our concept art | Customers, spirits, helpers when no artist | Good after cleanup | Fast | Tool subscription |
| C. Commissioned 3D artist | Base bodies, hero spirits, the whole cast if budget allows | Best | Slow | Highest |
| D. Owner models in Blender | Any, when time allows | Full control | Slow | Free |

Recommended mix: **A now** for look-dev and code; **C or B for the base bodies** (one human base, one spirit base);
then variants from those bases (section 7).

## 4. Route A — CC0 placeholders (now)

- **Quaternius Universal Base Characters** (CC0, glTF, ~13k tris, Godot-ready) for human rig and animation tests,
  with the **Universal Animation Library** for idle, walk and gestures.
- Their proportions are not chibi. For look-dev they may get a scaled-up head (about 1.3×) and shorter legs through bone
  scale, accepted as placeholders only.
- Give them our toon material, outline and a painted face plane, so code, camera and lighting can be tested.
- Quaternius' **Stylized Nature MegaKit** (CC0) may be used for reference or placeholder props only; shipped world art
  follows the art bible.
- Keep a `LICENSES.md` entry for every third-party file (source page, licence, date). Name placeholders
  `*_placeholder`. Nothing from route A ships without a decision in `decisions.md`.

## 5. Route B — AI image-to-3D from our concept art

### 5.1 Prepare the input image
- One character per image, full body, front view (add side and back views if the tool accepts several).
- A- or T-pose, arms slightly away from the body, legs apart, feet flat.
- **No face details** (or a very simple neutral face): the face is painted later as a face sheet.
- Flat colours in the palette, clear outlines, no cast shadows, plain light background.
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

### 6.3 Face system (painted faces)
- A separate face plane, slightly in front of the flattened face area, parented to the head bone.
- Its texture is an **expression atlas** (e.g. 4×2 grid): neutral, blink, happy, surprised, sleepy, worried, talking-a,
  talking-b. Changing expression = changing the UV cell (shader parameter), keyed from animations or code.
- Eyes: big, simple, with a shine; blush; small mouth. Painted at 2–3× the size shown (512² atlas cell ≥ 128 px).
- Warm dark brown or navy lines, never black. Face planes cast no shadow and use the toon material without ramp
  darkening (faces stay readable at night: they follow the scene tint, not the shadow band).
- Spirits may have masks, glowing eyes (emission in the face atlas) or no mouth.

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

## 7. Variety without customization
- Per body type: 2–3 base meshes (adult, child, elder) sharing one skeleton and one animation set.
- Outfits: swappable clothing meshes on the same skeleton (kimono, yukata, happi, apron, travel cloak).
- Colours: palette swap through material parameters (cloth colour A/B, pattern) within the palette.
- Faces: several face atlases per base (age, mood, glasses, freckles).
- Accessories: hats, baskets, umbrellas, masks as attached meshes on bone attachments.
- Combine in data (`data/characters/*.tres`): base + outfit + palette + face + accessory, so a new customer is a data
  file, not a new model.

## 8. Import into Godot (Claude Code)
- An import script assigns the project's toon materials, the outline shell and the face material, sets shadows
  (face plane off), builds the AnimationLibrary, and checks budgets (tris, bones, texture size) and fails loudly.
- `MarketCharacter` (`src/world/characters/`) reads the character data, applies variants and drives the face atlas.
- LOD: lower-poly mesh or fewer animated bones at far zoom; animation paused off screen.
- A test per character: loads, has the required animations, within budget, face parameter works.

## 9. Review checklist (every character, before it's accepted)
- [ ] Matches its concept art; silhouette readable at game zoom (black-fill test).
- [ ] Looks right from the default camera, all 4 corners, and the closest zoom.
- [ ] Day, golden hour, ōmagatoki and night: readable, warm, outline visible, face never lost in shadow.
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
   material, outline and painted face plane; keep testing camera, lighting and animation.
2. Owner picks route B or C for the **human base** and **one spirit** (kitsune).
3. Make those two to final quality; pass the checklist; compare with Hibi Town.
4. Lock the human skeleton and animation set; then produce variants (section 7).
5. Spirits one by one, then helpers, then animals, in MVP order (`mvp-roadmap.md`).
