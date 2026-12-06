# HIBI Market — Art Bible

Goal: a 3D world that looks like Hibi Town's illustrated style. Ghibli-like warmth, never realistic.
Hibi Town's own style guide (`kayba/hibi-town/docs/art_style_guide.md`) applies to every picture; this file adds
the rules for real-time 3D. Why these rules: see `hibi-town-lessons.md` §1.

> Reference: Hibi Town's world art is stylised 3D rendered in Blender ("way A": `tools/art_pass_3/blender/toon_kit.py`,
> `style_a.py`) and its characters are painted chibi ("way C"). HIBI Market reproduces way A in real time.

## Camera
- Default view: about 35–45° down, like Hay Day; perspective with a narrow field of view (20–30°).
- **Zoom:** from the whole market down to close-up on one stall (about 3–4× range).
- **Rotate:** in 90° steps (4 corners) in normal play, smooth; free rotation in decoration and photo modes.
- **Pan:** drag across farm and market; the camera stays inside the map.
- **Tilt:** limited range (e.g. 30–60° down); never level with the ground, so the painted sky and outline style hold.
- **Saved views:** the player can save favourite camera spots and jump back to them.
- Because the player can rotate and zoom in, **every model needs finished sides and back** and must hold up at close-up zoom (textures painted at enough resolution for the closest zoom).
- Judge every asset from the default angle, from all 4 corners, and at the closest zoom.
- Characters are upright painted sprites that turn to face the camera (billboards), so rotation never shows a flat edge.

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
- **A thin warm-brown outline** (inverted hull), so objects read as illustration and stand off the ground. Never black.

## Nature
- Trees: 3D trunk and branches + clusters of painted leaf cards in the crown (classic Ghibli trees).
- Grass: shader grass, wind sway, color variation patches.
- Flowers and crops: painted leaf clusters (cards), slightly flat; **never modelled balls**; gentle sway.
- Water: stylized, painted reflections and soft foam lines.
- Sky: painted gradient and painted clouds; see `lighting.md`.

## Characters
- Humans and small animals are **painted chibi** 2D sprites, like Hibi Town, placed upright in the 3D world.
- Faces are drawn, not sculpted: big simple eyes with a shine, blush, a small mouth; readable at game zoom.
- Spirits follow folklore shapes in the same painted finish (they may be less chibi and more mysterious).
- Sprites are painted at 2–3× the size they are shown (masters larger); never pixel art.
- Spirits get shader effects: glow, transparency, floating, flicker. See `vfx.md`.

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
| Painted chibi 2D characters | Modelled 3D "doll" characters |
| Bevelled boxes, leaf cards | Spheres for trees, bushes or crops |
| Thin warm-brown outline | No outline, or black outlines |
| Warm key + warm bounce | Cool fill light, white rim, gloss |
| Art made at 2–3× its shown size | Pixel art, or small art scaled up |

## Style test first
Before producing art for the whole game, build the look-dev scene (see `mvp-roadmap.md`) and compare it side by side
with Hibi Town at game zoom, day and night, as Hibi Town did in art pass 3.

## Asset naming
`type_name_variant` in lowercase, e.g. `stall_sweets_lv2.glb`, `tree_maple_a.glb`, `tex_roof_tiles.png`.
