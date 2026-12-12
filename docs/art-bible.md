# HIBI Market — Art Bible

> **D115 (the owner, 9 Dec): the art direction changes.** All the world's art is redrawn in a soft stylized-realistic
> style, at the quality of the owner's Oboro no Ichi reference screenshot (quality and feel only; we design our own,
> D24): textured materials (tiles with depth, plaster, grained wood, worn stone), warm light from many sources with
> deep teal-green shadows, dense plants between buildings, no camera blur, no Japanese text outside Japanese. The
> toon rules below stay for the characters until their own decision; for the world they are replaced by the section
> "The soft style (D115)" at the end. Done as a test street first, then the market, then the farm.

Goal (before D115): a 3D world that looks like Hibi Town's illustrated style. Ghibli-like warmth, never realistic.
Hibi Town's own style guide (`kayba/hibi-town/docs/art_style_guide.md`) applies to every picture; this file adds
the rules for real-time 3D. Why these rules: see `hibi-town-lessons.md` §1.

> Reference: Hibi Town's world art is stylised 3D rendered in Blender ("way A": `tools/art_pass_3/blender/toon_kit.py`,
> `style_a.py`) and its characters are painted chibi ("way C"). HIBI Market reproduces way A in real time for
> everything, characters included: chibi characters as 3D models with painted faces.

## References and inspiration
- Primary: Hibi Town (its style guide and art) and real Japanese places.
- Mood inspiration only: Oboro no Ichi (lantern-lit spirit market, calm drifting spirits, water and boats). Never copy its art; see `inspiration-oboro.md`.
- Where things are in the world: `world.md`.

## Buildings and the look of the market (D111, 9 Dec)
The owner: "When I said the buildings have roofs, it does not mean I want the roof removed when zooming in. I want a
redesign, like Oboro no Ichi's design." The roof-lifting (`RoofReveal`, D106) is **removed**: **roofs are always on**.
Goods and life must be visible **because the buildings are designed open at the front**, not by cutting them open.

Oboro no Ichi is the **look target for quality and feel**; we design every building, prop and layout ourselves
(D24: no copying its models, textures, layouts or UI, and no tracing its images).

### What makes that look work (the qualities to reach)
- **Open-fronted shops:** wide open fronts under **deep eaves**; counters pushed forward to the edge; goods on
  **tiered shelves, racks, baskets and trays at the front and on the porch**, readable from the high camera without
  removing anything; wooden **engawa** decks and steps; small **yatai** stalls with their own little roof and a lit
  counter.
- **Two-storey machiya and shops** for a dense old-town feel: dark wood frames, cream plaster and **shoji panels that
  glow warm from inside** at night, balconies with railings, hanging noren and banners.
- **Roofs as a feature:** heavy tiled roofs with visible tile rows, ridge caps and gentle curves, in muted
  **teal-blue and slate**, some thatch or wood shingle for variety; deep overhangs that cast soft shadows.
- **A dense, cozy composition:** buildings close together around small plazas and lanes; **cobbled stone paths**,
  stepping stones, wooden boardwalks; lots of small clutter (crates, barrels, benches, parasols, potted plants,
  signs).
- **Lush nature between buildings:** full soft trees in yellow-greens, bamboo groves, red and purple flowers, moss,
  stone lanterns.
- **Light is the star:** many **paper lanterns** (on posts, hanging from eaves, in strings), warm interior light,
  soft **bloom**, warm orange light against deep green and teal shadows; a soft bounce light so nothing is black.
- **Small characters:** customers and spirits about a quarter of a shop's height, so the town feels big and busy.
- **Camera:** a high three-quarter view with a gentle **tilt-shift depth of field** (soft blur at the top and bottom
  of the screen).

### How HIBI Market does it (our version)
- Every shop type gets an **open-front design** at each level: lv1 yatai (cart or stand with a small roof), lv2 open
  stall under a deep roof, lv3 shop with a wide open ground floor and goods spilling onto the porch, lv4 two-storey
  shop with a lit upper floor and balcony.
- **Goods visible from above:** front shelves tilted toward the camera, goods modelled or painted as chunky piles
  (cards) large enough to read at the default zoom; shelves empty as stock sells.
- **Rendering upgrade (Forward+):** keep the hand-painted textures and our palette, but move the world toward soft
  stylized-realistic light: SDFGI or VoxelGI for bounce light, SSAO, glow/bloom on lanterns and shoji, warm emissive
  interiors, volumetric fog light at night, tilt-shift DOF on the market camera. The toon ramp stays for characters if
  it reads better; a look-dev comparison decides.
- **Roofs never lift.** If something is hidden behind a building, the camera's 4-corner rotation and the front view
  (game-flow 3.3) show it; buildings very close to the camera fade slightly (dither) only if they block the view.
- Performance: test the lighting at night with a full market on the Windows PC (60 fps target).

## Camera
- Default view: about 35–45° down, like Hay Day; perspective with a narrow field of view (20–30°).
- **Zoom:** from the whole market down to close-up on one stall (about 3–4× range).
- **Rotate:** in 90° steps (4 corners) in normal play, smooth; free rotation in decoration and photo modes.
- **Pan:** drag across farm and market; the camera stays inside the map.
- **Tilt:** limited range (e.g. 30–60° down); never level with the ground, so the painted sky and the look hold.
- **Saved views:** the player can save favourite camera spots and jump back to them.
- Because the player can rotate and zoom in, **every model needs finished sides and back** and must hold up at close-up zoom (textures painted at enough resolution for the closest zoom).
- Judge every asset from the default angle, from all 4 corners, and at the closest zoom.
- Characters and spirits are full 3D models, so they look right from every angle and zoom.

## Palette
- Warm, slightly desaturated naturals: soft greens, straw yellows, wood browns, cream whites, vermilion (朱色) accents.
- Shadows are colored: warm plum/brown on objects, blue/violet/teal in the landscape and atmosphere. Never black or neutral grey.
- Cream instead of pure white; deep warm brown or navy instead of pure black.
- Night: deep indigo and teal, with warm lantern orange as the main accent.
- Avoid pure white, pure black and fully saturated colors.
- Keep a palette swatch file in `assets/textures/palette.png`; every texture samples from it.

## Shape language
- Simple silhouettes you know at a glance: bevelled boxes, planks, tapered thick roofs with overhang, chunky posts.
- Round only where it matters (heads, bodies, bushes); flat where a thing is flat. Never a ball where a box would do.
- Slightly uneven and hand-made: roofs sag a little, wood is slightly crooked, fences lean.
- Silhouettes read clearly from the game camera.
- Buildings are a little oversized and chunky compared with reality (cozy, toy-like scale, but not chibi).

## Materials and textures
- Hand-painted textures with visible brush strokes. No photo textures, no realistic PBR.
- Texel density: one value for the whole game (start at 256 px per meter; tune in look-dev).
- Detail is painted in, not modeled: wood grain, roof tiles, cloth patterns.
- Roughness/metallic barely used; the toon shader does the work.

## Shading
- Custom toon shader with a soft ramp of three smooth steps (not hard anime cel shading).
- Warm plum shadow ramp; soft ambient occlusion in corners; a light darkening at the rim.
- Light: warm key from the top left + warm bounce + warm sky. **No cool fill, no white rim spark, nothing glossy.**
- **No outlines** (D38, the owner's choice, closer to Ghibli's painted look). Objects separate from each other and
  from the ground by **colour and value contrast**, the soft darkening at their edges (the toon shader's rim), their
  cast shadows and soft contact shadows, never by a drawn line. Light objects on light ground (stone on a sandy
  plaza) get a slightly darker base colour or a contact shadow so they still read. No outline shells in any model and
  no painted outlines on cards (D56: removed everywhere).

## Nature
- Trees: 3D trunk and branches + clusters of painted leaf cards in the crown (classic Ghibli trees).
- Grass: shader grass, wind sway, color variation patches.
- Flowers and crops: painted leaf clusters (cards), slightly flat; **never modelled balls**; gentle sway.
- Water: stylized, painted reflections and soft foam lines.
- Sky: painted gradient and painted clouds; see `lighting.md`.

## Characters and spirits (3D models)
- **Every character is a 3D model**, in the same style and shader as the world: humans, spirits, tsukumogami helpers and animals.
- Proportions: **soft stylized figures with fixed proportion classes by age and height** (`cast.md`), scaled from the owner's approved model `art_source/characters/_reference/approved_proportions_child.png` (Mio: about 3.8 heads, head about 26% of the height): small child 3.5 heads (0.85 m), child 3.8 (1.0 m), teen 4 (1.2 m), adult 4.25 (1.35 m), large adult 4.25 (1.45 m, broad), tall adult 4.5 (1.5 m), elder 4 (1.2 m, slightly bent), tall elder 4.25 (1.3 m). A big round head but not huge, a natural small body with a visible neck, simple hands with fingers. Every character has a **large round head with soft rounded cheeks** and full soft hair, slim short limbs, like the owner's reference model `anime_boy_3d_model.glb`; same painted finish as the world.
- Heads are round and soft, never square or box-shaped. Bodies and clothes are simple readable volumes with painted folds; avoid the smooth plastic "doll" look (painted textures, toon ramp).
- **Faces are painted, not sculpted** (a small soft nose and the ears may be modelled, as in the owner's character
  references, D39): big simple eyes with a shine, blush and a small mouth, painted on texture or face cards, so they stay cute and readable at game zoom. Expressions swap face textures (happy, surprised, sleepy, blink).
- Same toon shader (three soft steps, warm plum shadows) as the world, no outlines (D38): faces, hair and clothes read
  by soft shapes and colour, as in Ghibli's films.
- Hair as chunky painted clumps; no strands.
- Spirits follow folklore shapes (kitsune, tanuki, kappa, zashiki-warashi, lantern spirits, moon rabbits) in the same finish; they may be less chibi and more mysterious, with shader effects: glow, transparency, floating, flicker. See `vfx.md`.
- Tsukumogami are their objects come alive (umbrella, lantern, teapot) with painted faces and small limbs.
- Polygon budget (starting values): customer 3–6k tris, spirit 3–8k, helper 1.5–4k; one texture atlas per character.
- A fixed cast of unique characters (`cast.md`): each has one body and one outfit that never change; no variants.
- Check every character at the closest zoom and from all 4 corners.
- **How characters are produced (sources, AI image-to-3D, artists, rig, face system, export, review): `asset-pipeline.md`.** Characters are never final when built from primitives by a script.

### Avoid (the Hibi Town 3D lesson)
Hibi Town's first 3D attempt failed with a smooth "rounded doll" character: it read as a plastic toy, its small
sculpted face lost all cuteness at game size, and cool fill light made it look "too 3D". HIBI Market's characters must use
the painted faces, warm light and toon ramp above. Test one human and one spirit in the look-dev scene before
making the rest.

## Blender modeling rules
- Units: meters, real-ish scale (a stall is about 2.5 m wide).
- Low to medium poly; soft bevels instead of sharp edges.
- Polygon budget (starting values): small prop 300–800 tris, stall 2–5k, large building 5–15k, tree trunk 1–2k + leaf cards.
- One material per object where possible; texture atlases for small props.
- Pivot at the base center; forward axis consistent; export as glTF (.glb) to `assets/models/`.
- Check every model from the game camera before export.

## Do / Don't
| Do | Don't |
| --- | --- |
| Soft painted textures | Photo textures, realistic PBR |
| Colored shadows | Black or grey shadows |
| Slightly uneven, hand-made shapes | Perfect, machine-like geometry |
| Warm lantern light at night | Cold, harsh white lights |
| Clear silhouettes from the game camera | Tiny details only visible up close |
| 3D chibi characters with painted faces | Smooth plastic "doll" characters with sculpted faces |
| Bevelled boxes, leaf cards | Spheres for trees, bushes or crops |
| No outlines: shapes read by colour, value, soft edges and shadows | Black or heavy drawn outlines |
| Warm key + warm bounce | Cool fill light, white rim, gloss |
| Art made at 2–3× its shown size | Pixel art, or small art scaled up |

## Style test first
Before producing art for the whole game, build the look-dev scene (see `mvp-roadmap.md`) and compare it side by side
with Hibi Town at game zoom, day and night, as Hibi Town did in art pass 3.

## Asset naming
`type_name_variant` in lowercase, e.g. `stall_sweets_lv2.glb`, `tree_maple_a.glb`, `tex_roof_tiles.png`.


## The soft style (D115)
What the owner's reference does, and how we do it:
| Quality | Ours |
| --- | --- |
| Materials with depth: tile rows, plaster, wood grain, cobbles | `soft.gdshader`: Godot's own lighting, roughness, and per-family detail textures (albedo variation + normal map, object-space triplanar) generated by `tools/textures/world_detail.py` |
| Warm, many-source light; teal-green shadows | RichLight: SSIL bounce, SSAO, lantern light pool; a darker, warmer grade; lit shoji and interiors |
| Lush nature | dense trees, bamboo, flowers and moss between buildings and on roofs |
| Sharp view | no depth of field |
| Characters | keep the toon look for now (a separate decision) |

## Icons match the world (polish-01 item 29, D294)
Every new icon matches the current art style: the soft stylized-realistic world (D115), not the old toy kit. Real
parts and proportions, the world's textured materials and warm light, the same palette; never a different-looking
"game icon" set. Full art is rendered from models made the world's way; line icons (level 1) stay simple white
outlines. The redraw of the existing icons is listed in `docs/requests/icon-redraw.md`.
**At the crops' and trees' level of detail (D302, the owner):** real surface texture on every part (grain, glaze,
scales, speckle, fibres, char, pores, patina), many small real parts (single grains, strands, flakes, seeds, rays),
colour varying inside every surface, and each piece its own unevenness. A smooth one-colour primitive is never finished.

## Polish-02 art rules (D333, D336–D341)
- Insects and animals too are built from smooth lofted parts (`_tube`, `_segment`, `_leg2`, `_antenna2`, `_wing2`,
  the "chitin" surface in tools/blender/item_icons_real.py); never balls and sticks.
- World models made the same detailed way go through `_world` (no icon subdivision: light enough for the world):
  sea plants, sea fish, wakame racks, the sengoku-bune, the fisherman's rod, float, creel and net rack.
- Thin sheets (petals, bracts) are solid (a solidify), never one flat face: one face disappears from behind.
- Blender's +Y becomes Godot's −Z on export: a part modelled along +Y lies along −Z in the game.

## Farmhouse furniture (polish-03 #29, D352)

`tools/blender/furniture_real.py` builds every piece from real parts with the goods' painted surfaces (grain, glaze,
paper fibre, metal; item_icons_real.py), at real size, ≤ 3.3 MB each (2–4 cm detail; many small flat parts left plain).
Moving parts are separate nodes named `Anim*` with their pivots set (AnimSwing from the top, AnimWave from the shoulder,
AnimSpin round the bowl's axis, AnimTail from the body, AnimFlicker in place); the game moves them. No model refers
to an outside texture. Pictures: `furniture_<id>` by tools/capture_icons.sh.

## Polish-04 art (D373–D375)
- **Animals and bugs** (tools/blender/animals_real.py) are built like the crops and trees: real parts at real size,
  painted surfaces (speckled fur, chitin), each with its head, legs, tail and wings as separate `Anim*` parts turning
  round their joints, moved by AnimalMotion (walk, look about, eat, sleep; bugs flutter and hop). Nothing moves off
  screen or past 42 m.
- **The tea roaster** (tools/blender/factory_real.py): a timber shed with plank walls each its own shade, a grey tile
  roof laid in runs, the roasting table, iron pan and baskets of single tea leaves: the model for redrawing the other
  factories.
- **Factory and animal pictures** come from their own models (`fac_<id>`, `animal_<id>`), like the goods'.
- **The luxury ship** (item_icons_real.py `ship_gozabune`): black lacquer, vermilion and gold, a two-storey pavilion.
- **Maps**: the World Map is a 3D miniature (MapDiorama) with its own light, water and life; the land office shows the
  real market live from above.
- **Fonts** (D372): M PLUS Rounded 1c for body and titles (soft round gothic), Noto Sans SC and Gowun Dodum as the
  Chinese and Korean bases; Yuji Syuku (brush) stays for signs.
