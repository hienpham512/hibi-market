# HIBI Market — Decisions

Every decision that shapes a system, newest last. Search here before changing a system.
Format: date · what · why · (who decided).

## 2026-12-06 — Milestone 0 (project init)

**D1. Godot 4.7.2, Forward+, GDScript with static typing.** Untyped declarations are warnings
(`project.godot`). PC/Steam first, so Forward+ (Hibi Town uses Compatibility for Web and phones).
(From CLAUDE.md.)

**D2. UI base resolution 960×540, `canvas_items` stretch, window 1600×900.** Hibi Town's UiStyle
numbers were made for 640×360; at 960×540 they read at about two-thirds of Hibi Town's size on the
same screen, which suits a mouse on PC. 3D is rendered at the window's full resolution regardless.
Tunable in look-dev (Milestone 1). (Claude, to review with the owner.)

**D3. Two clocks, never mixed.** `GameClock` (autoload) is the time of day only: looks, music,
which customers come. `UtcClock` (a class, replaceable in tests) is "now" in UTC seconds for every
real timer (start + duration). (CLAUDE.md rule 5; docs/tech-architecture.md.)

**D4. Game clock = Hibi Town's.** 1 real second = 1 game minute, same epoch (Monday 2026-01-05 00:00
UTC, game minute 360 at the epoch), eased re-syncs (400 ms per second, snap above 2 minutes).
Periods from docs/lighting.md: night 19–5, dawn 5–7, morning 7–11, afternoon 11–16, golden hour
16–18, ōmagatoki 18–19. Spirits shop at night. One consequence: the day count is large
(day 20,136 in December 2026), so the HUD should not show it (Hibi Town hides it too); the
placeholder boot screen still does. (Claude; periods to tune in look-dev.)

**D5. Backend: an interface with a local implementation.** `BackendService` → `LocalBackend` now;
a Nakama RPC service later, pending the owner's yes. Every request carries a request id; the local
authority applies each id once and replays the stored answer on a retry, as the server will.
Gameplay and UI only call `await Backend.submit(...)`. (CLAUDE.md rule 6.)

**D6. Saves: one JSON file per slot** (`user://saves/<slot>.json`: `main`, later one per season),
`{version, saved_at, data}`, written to a temporary file and renamed. Old versions are migrated one
step at a time; migrations are never edited once released. Saves from a newer game are refused.
(docs/tech-architecture.md, "Saving".)

**D7. Localization: gettext `.po` files, English text as keys, loaded directly.** No compiled
`.translation` files yet (Hibi Town added them later for size; not needed at this text volume).
Texts are found explicitly by `tools/localization/update_po.py`: `tr()`, `GameLanguage.t()`,
`UiStyle.label/title/button()`, and any string on a line ending in `# i18n`. The game's name
"HIBI Market" is never translated. A device set to Traditional Chinese gets English until
Traditional Chinese is offered (not Simplified Chinese). Translations made in M0 are machine-made
and need native review before launch. (docs/ui-localization.md.)

**D8. CJK fonts: the system's fonts for now.** Baloo 2 and Nunito (from Hibi Town, SIL OFL) have no
Japanese, Chinese or Korean glyphs. Until the game's own fonts are chosen (docs: M PLUS Rounded 1c
for Japanese, a rounded Hangul font, a rounded Chinese font), `body_font.tres` and
`title_font.tres` fall back to system fonts: Hiragino Maru Gothic / Hiragino Sans GB / Apple SD
Gothic Neo on the Mac; Yu Gothic, Microsoft YaHei, Malgun Gothic on Windows; Noto CJK on Linux.
PingFang SC is left out: Godot 4.7.2 fails to load it on macOS. `tests/unit/test_fonts.gd` checks
every translated character has a glyph. (Claude; the owner picks the shipped fonts.)

**D9. No project-wide custom font in `project.godot`.** It made the very first import of a fresh
clone report errors (the font is read before it is imported). `UiStyle.install_theme()` sets the
same font when the game starts. (Claude.)

**D10. Audio buses Master → Music, Ambient, SFX, UI.** Defaults Master 80 %, Music 50 %, SFX 70 %
(Hibi Town's lessons); Ambient and UI 70 % (Claude's choice). Sound ids starting with `ui_` play on
the UI bus. Hibi Town's area music, night variants and seasonal themes are not brought over; music
is chosen by id (`Audio.play_music(&"...")`). (docs/music-sound.md.)

**D11. Tests run only in a synced copy.** `tools/run_tests.sh` checks translations, rsyncs the
project to `~/.cache/hibi-market-test-copy` (or `$HIBI_TEST_COPY`), imports and runs
`tests/run_tests.gd` there, never in the main folder. The `.uid` and `.import` files Godot
generates in the copy are copied back and committed (they are small and keep resource ids stable).
Tests can declare expected engine warnings (`expect_error`) and wait by real time
(`wait_until`), since one headless frame can jump a whole engine timer. (CLAUDE.md workflow 6.)

## 2026-12-06 — Milestone 1 (look-dev), first pass

**D12. Art pipeline = Hibi Town's way A, rebuilt for real time.** Models are built by a Blender
script (`tools/blender/market_kit.py`, adapted from Hibi Town's `toon_kit.py`: bevelled boxes, plank
walls, lathed pots, round-tile roofs) and exported as `.glb`. Material names carry the look
(`Wood__grain`, `Paper__glow`, `Card__<texture>`, `Outline`); `ToonMaterials.apply()` swaps them for
toon materials at runtime (no editor import script needed). (Claude.)

**D13. Toon shader values from Hibi Town's kit.** Ramp steps 0.05 / 0.22 / 0.55 (eased), lit side
×1.12, ±6 % painted noise, wood grain, rim darkening toward the outline colour, no specular.
Coloured shadows: the sun adds a tinted fill on the shaded side (warm plum on objects, cool blue on
plants and ground), strength from the preset (`shadow_fill`). (Claude.)

**D14. Outlines: inside-out shells, plus a small screen-space push.** The shell comes from Blender
(Hibi Town's method); the outline shader pushes it out by ~1.3 px more so the line keeps its width at
every zoom. Warm brown (0.20, 0.11, 0.07), never black. (Claude.)

**D15. Leaves, crops and grass are painted cards, painted by a program** (`tools/paint/paint_cards.py`,
in the spirit of Hibi Town's `paint_lib.py`). Tree crowns are leaf cards whose normals point out from
the crown's centre (a soft mass in the light); crops are crossed cards (they read from every corner);
grass is a MultiMesh of soft tufts swaying from their tips. (Art bible "Nature".)

**D16. Lighting presets as data, blended by the game clock.** Seven presets in `data/lighting/`
(dawn 6:00, morning 8:30, afternoon 13:00, golden hour 17:00, ōmagatoki 18:30, night 20:30, and night
again at 3:30 so night holds until dawn), smooth-stepped between neighbours. One sun/moon light,
one WorldEnvironment changed in place, at most 8 lantern lights (one per lantern, not per paper
window). (docs/lighting.md.)

**D17. The sun turns with the camera** (`DayLighting.follow_camera`, on). The lighting doc asks for
the warm key light at the top left of the screen; with a 4-corner camera a world-fixed sun would
light from a different side in each corner. Shadows swing with the 90° turn. Off = world-fixed.
**For the owner to judge in the look-dev.** (Claude.)

**D18. Camera = pivot + computed arm, no collisions.** Corner yaws 45° + 90°·n, zoom 8–30 m,
tilt 32° (near) to 42° (far), fov 26°, limits in `data/camera/market_camera.tres`. Input actions
are registered in code for now (`MarketCamera.ensure_actions()`); they move into project input
settings when key remapping arrives. Free rotation and saved views come with decoration and photo
modes. (docs/tech-architecture.md "Camera".)

**D19. Placeholder characters from Hibi Town's own sheets** (`assets/sprites/placeholder/`, made by
`tools/paint/compose_placeholders.py`): a monk and a farmer from its layered chibi sheets, a spirit
fox recoloured from its red fox. For the look-dev comparison only; not for release. Characters are
upright billboards (Y axis), tinted by the hour's `character_tint`; villagers fade out at night and
the spirit fades in. (Claude.)

## 2026-12-06 — Milestone 1 (look-dev), tuning round 1

**D20. Small cards cast no shadow** (`<Name>__noshadow`, the default for `crossed_card`). The
daikon cards' long thin shadows read as dark streaks on the soil. Tree crowns still cast shadows.
Also in this round: a lighter, creamier wood, a softer teal roof, lighter soil and stone; the tree
moved off the corner diagonals (it hid the stall from corner 1); night bluer (less grey), dawn a
warm pastel instead of brown-grey. (Claude.)

## 2026-12-06 — Owner's rule: characters are 3D

**D21. All characters are 3D models, not 2D sprites** (the owner's rule). Humans, spirits,
tsukumogami helpers and animals are 3D chibi models with painted faces, using the world's toon
shader and warm-brown outline, with skeletal animation (docs/art-bible.md "Characters and spirits",
docs/animation.md). This replaces the billboard approach: D19's sprite placeholders are temporary
and must be swapped for placeholder 3D characters (one human, one spirit) in the look-dev scene.
(Owner, written by Claude in chat.)

**D22. Character shapes come from artists or AI image-to-3D, not scripts** (the owner's decision, 6 Dec). Characters
built from primitives by Blender scripts looked crude. From now on: placeholders from CC0 packs (Quaternius) for
testing; final meshes from a commissioned artist or AI image-to-3D from our concept art, then cleaned, repainted,
rigged, given painted face sheets and imported by Claude Code. Full process: docs/asset-pipeline.md.
(Owner, written by Claude in chat.)

**D23. Two places: the farm and the market on the water** (the owner's decision, 6 Dec). The farm (hills; objects
and systems taken from Hibi Town's farm, made Japanese) and the market (river, lake and beach) are separate scenes
the player switches between at any time; both keep running. Full design: docs/world.md. The character pipeline
became docs/asset-pipeline.md with environment and props (Part B). (Owner, written by Claude in chat.)

**D24. Oboro no Ichi is mood and feel inspiration only** (the owner's rule, 6 Dec). Take inspiration from its
atmosphere and working loop and improve on it; never copy its art, UI, names, layouts, spirit designs, texts or
music. Rules and the inspiration-to-improvement table: docs/inspiration-oboro.md. (Owner, written by Claude in chat.)

## 2026-12-06 — Milestone 1: the river and the stall rebuilt (asset-pipeline Part B)

**D25. The stall is rebuilt from references with Hibi Town's kit rules.** References in
`art_source/env/stall_sweets/ref/` (an Utamaro print, public domain; an Edo soba-stall reconstruction, CC BY 2.5),
credited in its README and `LICENSES.md`, study only. Hibi Town's detail-kit helpers are ported into
`tools/blender/market_kit.py` (`tones`, `slats`, `stone_band`, `prism`, `board_roof`). Rules applied: only the masses
(posts, caps, counter, roof slabs, beams) carry the outline; detail pieces (slats, deck boards, stones, roof boards)
have no outline and no bevel, which also keeps the stall in budget (43k → 4.9k triangles without outline shells).
Painted cards for the checkered paper panel and the dango sign. (Claude.)

**D26. One stylized water shader, parameters per body of water** (`src/world/water/water.gdshader`, `data/water/*.tres`).
Painted colour bands and foam lines from the depth behind the surface (so any shore, wall, step or post gets foam
without extra work), streaks drifting with the flow, glints in the light's colour, a little of the sky's horizon
colour (a new global, `sky_horizon_colour`, set by `DayLighting`). The water ignores the scene's ambient light and
uses its own fill: the night ambient's strong blue saturated it. No reflections or refraction. (Claude.)

**D27. Outline shells cast no shadow.** The shell collapses in the shadow pass (`IN_SHADOW_PASS` in
`outline.gdshader`). Shadowing shells darkened whatever sat just inside them. (Claude.)

**D28. Model budgets are tested** (`tests/unit/test_toon_materials.gd`, asset-pipeline section 18), outline shells
not counted (they are the line, not the shape). Stall ≤ 5k, small prop ≤ 800, tree trunk ≤ 2k + its cards,
embankment and bank pieces ≤ 3k. The field plot has no category in the table yet and is not checked. (Claude.)

**D29. The river in the look-dev** (world.md section 13): 8 m embankment modules (`water_embankment_a`, one with
steps, `water_embankment_steps_a`), a far bank module (`water_bank_far_a`), a riverbed trough deepest in the middle so
the colour bands show, the near bank's top edge at z = 6 m, water 0.75 m below the street. Built in the look-dev
scene only; the market scene comes with Milestone 2. (Claude.)

**D30. Outlines in a darker tone of each object's own colour** (the owner's choice, 6 Dec; replaces D14's single
warm-brown line). `ToonMaterials` gives each object's outline shell the same hue as the object's main colour, a little
more saturated, at 30 % of its value, leaning 15 % toward the warm brown so lines stay a family; never black. The
outline now takes the scene's light flatly (no steps, no shadows), so it keeps its contrast at night. 42 % was tried
first and lost the line on light wood (crates). The screen-space width (D14) is unchanged. (Owner; tuned by Claude.)

**D31. The hour tints the water, as data** (`water_tint` in each lighting preset, alpha = amount; a global set by
`DayLighting`). Gold at golden hour, rose at ōmagatoki, a touch of pink at dawn. The tint lightly warms the water's
body and mostly drives denser, softly glowing streaks (the sun's path), so the water stays water: a flat tint read
as sand. (Claude.)

**D32. Lantern light on the water: painted glow cards** (`src/world/water/lantern_reflection.gdshader`), one per
lantern within 2.5 m of the bank: a warm, wavering streak added on top of the water, as bright as the lanterns are
lit, seen only from across the water. (asset-pipeline section 17.) (Claude.)

**D33. Willows on the river street** (`nature_willow_a.glb`): a scripted trunk leaning over the water and hanging
strands as painted cards (`willow_a/b`) falling from a dome over the crown. 528 triangles + 74 for the cards. (Claude.)

**D34. Captures never repeat stale frames.** macOS stops drawing a covered window; nine shots once came out as
copies of earlier ones. The capture window is now always on top, each shot forces a draw, a shot equal to the
previous one is retried and reported, and the contact-sheet step warns about identical files.
`tools/capture_lookdev.sh --only=16,17` renders just those shots. (Claude.)

**D35. CC0 placeholder characters replace the sprites in the look-dev** (D21, D22; asset-pipeline route A). A
customer from Quaternius' Universal Base Characters with the Universal Animation Library's idle and walk, and
Quaternius' Fox as the spirit, built by `tools/blender/placeholder_characters.py` (sources fetched to
`~/.cache/hibi-market-assets`, `tools/assets/fetch_itch.py`): flat palette colours by body region (the base
character's realistic texture is dropped), the outline shell (no rim faces), a flattened face area under a painted
face plane with an expression atlas (4 x 2 cells, `face.gdshader`, the cell chosen per character). `MarketCharacter`
drives expressions and a blink every 3-6 s, placeholder chibi proportions (`ChibiProportions`, head 1.35x, legs
0.85x, hips lowered to keep the feet down), size and the spirit's float. The sprite system and `character_tint` are
removed. Placeholders only: off-style (a realistic adult body), never shipped. (Owner's direction; built by Claude.)

**D36. Cute chibi placeholders; spirits are half-human and shape-shift** (the owner's direction, 6 Dec: "cute, round,
Ghibli style"; "spirits are not just animals, they are half human, half animal, as in the legends, and can turn into
their real animal form"). Replaces D35's Quaternius base character (a realistic adult body). The base is now KayKit
Adventurers (CC0, chibi and round, Rig_Medium with KayKit's animations), recoloured by texture region into Japanese
clothes, a flared robe or hakama, a flattened face under the painted face plane. The kitsune's human form wears
fox ears and a big tail; its animal form is the fox. `MarketCharacter` carries two forms: `transform_to()` swaps them in
a puff of smoke, and with `walk_as_animal` a spirit walks as the fox and takes its half-human shape when it stops.
`ChibiProportions` is gone (the base is chibi already). Placeholders only; finals still follow D22 (artist or AI from
concept art). (Owner's direction; built by Claude.)

**D37. Thinner outlines** (the owner's request, 6 Dec). The outline shader pulls every shell 7 mm back toward its
object and adds less screen-space width (0.0007 of the distance, was 0.0011), so lines are about half as thick
without rebuilding any model. (Owner; values by Claude.)

**D38. No outlines** (the owner's choice, 6 Dec: the stroke was not Ghibli-like; replaces D14, D30 and D37 for the
look). `ToonMaterials.DRAW_OUTLINES` is false: the outline shells stay in the models and draw nothing
(`hidden.gdshader`), so nothing needs rebuilding and the line can come back. Shapes now read by colour, value, the
toon shader's soft edge darkening and shadows; light props on light ground may need a darker base or a contact
shadow. Art bible updated. (Owner.)

**D39. Round characters built from the owner's references** (the owner, 6 Dec: "make it look like this", a male and a
female reference; replaces D36's KayKit bodies). For these, the owner asked Claude Code to build the shapes, an
exception to D22's "never from primitives". `tools/blender/round_characters.py`: smooth round bodies grown from a stick
figure (skin modifier + subdivision) fitted to KayKit's Rig_Medium (its idle and walk apply), weighted automatically;
soft round heads with ears and a small modelled nose (from the references; eyes, brows and mouth stay painted on the
face plane); chunky hair masses and buns; clothes as smooth shells with painted fabric patterns, laid on by the toon
shader (`__pattern_<name>`, three-sided projection in model space, no UVs); collars painted on the cloth. The male
villager (topknot, open yellow haori over a round belly, navy skirt with gold flowers, rope belt, sandals), the female
customer (top bun, big brown eyes, sakura kimono, obi), the kitsune's human form on the female body (white hair, fox
ears, tail, white kimono, red hakama). References in `art_source/characters/*/ref/`, study only. Still not final art:
finals follow D22 when the owner chooses an artist or AI tool. (Owner's direction; built by Claude.)

**D40. Tripo for world objects too** (the owner's decision, 6 Dec). Buildings, stalls, workshops, decorations,
boats, food props and nature shapes may be generated with Tripo from the prompts in docs/object-prompts.md, then
cleaned, reduced, repainted and given our material by Claude Code. Modular grid pieces stay scripted; crops,
flowers, signs and piles of goods stay painted cards. (Owner, written by Claude in chat.)

**D41. Character proportions follow the owner's reference model** (6 Dec). Stylized anime chibi, about 3.5 heads
tall, large round head with soft cheeks and full soft hair (reference: the Tripo test `anime_boy_3d_model.glb`),
replacing the "2.5 heads, box-shaped head" wording that made Tripo produce square heads. All prompts in
docs/npc-prompts.md regenerated. (Owner, written by Claude in chat.)

**D42. A fixed cast, no variants** (the owner's decision, 6 Dec). The game has 86 unique characters (24 day
customers incl. 6 regulars, 12 stall sellers, 6 farm workers, 6 special, 24 spirits, 8 helpers, 6 animals), each with
one body and outfit that never change. Replaces the base-body × outfit variant system. Cast and prompts:
docs/cast.md. Tripo prompts may now be up to 10,000 characters. (Owner, written by Claude in chat.)

**D43. Proportion classes by age and height** (the owner's request, 6 Dec). The first six Tripo customers came out with
random head sizes (Genzo's head far too big, Yui looking like a child, Kenta nearly adult). Every character now has a
proportion class (small child, child, teen, adult, big adult, tall, elder, tall elder) with exact heads-tall, head share
of height and game height, written into its prompt. Heads may be corrected after rigging by scaling the head bone within
±15%. Table and prompts: docs/cast.md. (Owner, written by Claude in chat.)

**D44. Approved proportions from the owner's Mio model** (6 Dec). The owner approved a Tripo result of Mio (child, about
3.8 heads tall, head about 26% of the height, round head that is big but not huge, visible neck, simple hands with
fingers, T-pose). Saved as art_source/characters/_reference/approved_proportions_child.png. All proportion classes are
rescaled from it (small child 3.5, child 3.8, teen 4, adult 4.25, big adult 4.25, tall 4.5, elder 4, tall elder 4.25
heads) and prompts now ask for a T-pose. Replaces the D41/D43 head numbers. (Owner, written by Claude in chat.)

**D45. Day-customer models moved to art_source; one face per character** (6–7 Dec). The 24 Tripo day-customer models
were moved from assets/models/characters/day_customers to art_source/characters/<id>/raw/<id>_raw.glb (Tripo normal
maps as <id>_raw_normal.jpg, Tripo concept images in <id>/ref/); the earlier c01–c06 raw files were kept as
<id>_raw_v1.glb. Each character gets its own painted face in the style of assets/refs/characters_body_and_face.png:
docs/faces.md. (Owner, written by Claude in chat.)

**D46. The cast is scaled to its class heights** (the owner's choice, 7 Dec). Each Tripo character is exported at
its proportion-class height from docs/cast.md (small child 0.85 m, child 1.0, teen and elder 1.2, tall elder 1.3,
adult 1.35, big adult 1.45, tall 1.5; a hat or topknot on top). Tripo makes every model about 0.98 m, so keeping its
size (the 6 Dec cast test, "keep it original") made children as tall as adults. Replaces that. (Owner, written by
Claude in chat.)

**D47. Heads corrected by the head bone, keyed in every animation** (7 Dec, follows D43). The pipeline measures each
head from chin to crown (hats left out), works out the head-bone scale that gives the class's heads tall and keys it
(constant) into every animation, so the head, hair and face card scale from the neck; the face stays on. Limited to
±15%; a model that needs more (Genzo, Tetsu, Kaito, Goro this round) keeps the limit and is listed for regeneration.
(Claude, from the owner's brief.)

**D48. Test repaint of Tripo textures by palette grouping** (7 Dec). Until textures are repainted by hand (asset
pipeline 5.3 step 7), the cast pipeline groups each texture's colours into 20 flat ones (k-means), nudges them into
the art bible's rules (cream for white, deep warm brown or navy for black, no full saturation) and keeps 30% of the
original detail so it still looks painted; Tripo's baked shading mostly goes. Then the skin colour is painted over
what Tripo drew on the face (only the eye band for painted beards). A stand-in for the look test, not final art.
(Claude.)

**D49. Character data in data/characters/<id>.tres; faces next to the models** (7 Dec). Each cast character is a
`CastCharacterData` resource (name, role, class, height, model, face atlas, walking speed, seat height, head scale)
written by tools/blender/cast_character.py, so adding a character needs no code; the cast test loads every file in
the folder. Each face atlas lives at assets/models/characters/<id>/face_<id>.png (docs/faces.md section 4).
(Claude, from the owner's brief.)

**D50. Tripo exports are turned to face -Y automatically** (7 Dec). The second Tripo batch faces +X (one faces -X).
The pipeline finds the arms' axis, turns the model so the feet point to -Y, and turns it round if rays at face height
meet more skin from behind (a carried umbrella fooled the feet). (Claude.)

**D51. Owner's fixes to the cast, 7 Dec (round 3)** (7 Dec). (1) Above the chin everything follows the head bone
rigidly, except the arms: out past the shoulders and no higher than the sleeve's top a vertex stays the arm's (the
sleeves' tops of big-headed children had gone to the head and stood up as fins). (2) The arms are measured below a
given height where a hat's brim is wider than them (Kaito). (3) The face card is drawn 1.2 cm toward the camera in its
shader, so the low-poly head no longer cuts the eyes into scratches. (4) The women walk with a small, close arm swing
and softly bent elbows (cast.md: girl, woman, maiden). (5) No open mouth by default: resting mouths are always
closed, happy is a closed smile; an open mouth only when talking or surprised, and never for Kenta. (6) Old Tetsu has
no face card and keeps Tripo's painted face (`keeps_model_face`). (The owner; Claude for how.)

**D52. Owner's face fixes, 7 Dec (round 4)** (7 Dec). (1) Hana's face card smaller (0.82); Asa's lower (−0.05 head)
and softer (rounder eyes, gentle arched brows); Genzo's eyes moved down inside his glasses' rims. (2) No painted
brows where the model has its own (Fumi, Genzo, Goro: `no_brows`). (3) A new mouth for everyone: one soft symmetric
curve, fuller in the middle, tapering to fine upturned ends, no tick at one end; talking mouths show no teeth.
(4) The cheek "scratches" had three causes, all fixed: grainy sun-shadow filtering (sun normal bias 2.5, bias 0.04,
high soft-shadow filter), the characters' own hair casting hard shadows on their faces (characters take the sun's
cast shadows at 40%: `__character` material, `received_shadow`), and brown blotches the repaint grouped into the
cheeks (the cheeks and lower face repainted in the face's commonest skin shade, warm shades only). The painted laugh
lines, deep wrinkles, stubble and dust are off: at game size they read as scratches. (The owner; Claude for how.)

**D53. Cuter faces, clean skin (round 5)** (7 Dec). Over each character's own face: a bigger shine in the eyes,
finer brows set a little higher, a smaller mouth closer under the eyes, a fuller soft blush just under the eyes, a
lighter lower lid. The eyes keep their earlier size (bigger was tried and the owner found it too big). The skin of the
whole head is flattened to the face's own skin colour (texels within 0.16 of it), and the characters' toon material
has no painted noise, so no "dust" is left. Daichi's painted brow scar is off (it read as a scratch). (The owner;
Claude for how.)

**D54. Customer rarity** (the owner's decision, 7 Dec). Every customer has a tier: Common, Uncommon, Rare, Epic, Mythic,
Legendary, setting appearance share, conditions, spending, gifts, visit limits and arrival effect, collected in the
Customer Book. Earned through play only, never purchasable. Design and per-customer table: docs/rarity.md.
(Owner, written by Claude in chat.)

**D55. World objects are built by Claude Code, not Tripo** (the owner's decision, 7 Dec). Tripo credits are kept for
characters. The 125 entries in docs/object-prompts.md become the spec list for the scripted Blender kit, matched to
the approved cast's look; Oboro no Ichi stays mood inspiration through docs/inspiration-oboro.md only (D24). Objects
that scripts can't do well may be listed for Tripo. Plan: docs/requests/2026-12-07-cast-objects-rarity.md.
(Owner, written by Claude in chat.)

**D56. No stroke outlines anywhere** (the owner, 7 Dec). D38 had switched the outline off but kept the shells in the
models. Now they are gone: market_kit makes no outline shells (the `outline=` option is removed), the look-dev
models and the fox placeholder are rebuilt without them, the painted cards have no painted outline, and Godot has no
outline or hidden-shell shader. Shapes read by colour, value, soft edges, the silhouette darkening in the toon shader
and shadows. (UI text keeps its legibility outline: that is type, not art.) (The owner.)

**D57. Phase A1: sellers and farm workers; faces fitted to the skin; hair masks; each character's own act** (7 Dec).
(1) The 12 sellers and 6 farm workers go through the day customers' pipeline (`cast_character.py -- s f`), exported as
`char_seller_<id>.glb` / `char_farmer_<id>.glb` with their data in `data/characters/`. (2) The face card is sized and
placed from the bare skin of the face (width at the eyes, chin to hairline) within the head's size, not from the
silhouette with its hair (the owner: "the face position and size need to fit the head"). (3) A fringe mask: rays from
the front mark where hair, a brim or a beard lies over the face; it is stored in the face atlas's spare cell 15 and the
face shader hides the face there, so hair always stays in front. (4) Arms: the shoulder is capped at 0.15 of the height
(wide sleeves had moved it out), and arms can be measured under a given height (Benji's hair, Kaito's hat). (5) Every
character has a "special" action from its personality (cast.md) with its own face (`special_face`); sellers also have
idle_counter, serve and call_out; each farm worker loops its own work. (The owner; Claude for how.)

**D58. Keep what the model has; faces wrapped round the head; eyes sized to the head** (7 Dec). (1) The owner: "if the
model already has a face or part of the face, just render what is missing": a painted mouth stays (paint_cards
`no_mouth`: Ren), a whole painted face gets no card (`no_face`: Tetsu). Thin painted closed eyes (Fumi, Hiro, Ume,
Tama, Okane, Kazu, Goro) read as brows or as no eyes (the owner), so they are painted over with flatten "lines" (a narrow
band at eye height, very dark lines with skin almost all round)
(only dark lines with skin all round: a fringe strand keeps its hair colour; the old eye-band flatten had turned their
fringes skin-coloured) and get painted eyes. (2) The face card is wrapped round a vertical axis through the head's
centre (each point keeps its height, so the mouth stays where it is planned; the far eye stays on the surface from the
side); the eyes stay under the hairline (the face lowered first, then up to 20% smaller), the mouth above the chin; the
eye line is lower on big heads (0.42 of the bare face, 0.22–0.27 of the head); the card is at least 0.72 of the head's
width and 0.62 of its height ("big head / long head needs big eyes"); the hair mask never hides the eyes or the mouth
(on a beard the card sits on the beard, so the mouth shows above or under the moustache); the narrowest elder eyes get a
minimum size. (3) Every capture also makes a game-angle sheet (`faces_angle_sheet.jpg`, from
above and to the side); `--cast-group` takes ids too. (The owner; Claude for how.)

**D59. Phase A2: special characters and spirits; object spirits; spirit effects** (7 Dec). (1) The 6 special
characters and 20 human-shaped spirits go through the same pipeline (`-- x y`); every one has its signature move
(`SPECIALS`). Faces follow D58: what the model has stays (Ichi's modelled eye: no painted eyes; Kappa-kun's whole
painted face: no card; Amabie's beak: no mouth); a blue or red oni's face is found by its own colour (`skin_any`); the
Lantern Ferryman's face inside the hood is painted night-blue and his card is only a glow (`hood`). (2) The four object
spirits (Chochin, Karakasa, Ittan-momen, Kodama) are not human-shaped: `OBJECTS`/`build_object` gives each a small rig
(a body and a head bone, moving as one), its own height, a face card where its face is, and every shared action keyed
as its own movement (float, hop, waddle; swing, spin, ripple, rattle), class "object". (3) Spirit effects are data
(`CastCharacterData.effects`, float height, glow colour, opacity), written from `EFFECTS` and applied by `SpiritEffects`
in the game: a soft night glow, fox fire (Byakko, Konta), frost (Yuki), a little see-through (Zashiki-warashi),
floating with a trail (Chochin, Ittan-momen, Kodama), a lantern light (Chochin), a glow in the hood (the Ferryman),
rising sparkles on appearing and disappearing. (4) Clips of each act: `--specials-only` capture, GIFs in
`docs/screenshots/cast_a2/specials/`. (The owner's request; Claude for how.)

**D60. Phase A3: helpers and animals as soft one-piece movers; sleeve and arm fixes; a character viewer** (7 Dec). The
helpers and animals came from Tripo as small chibi creatures; the human rig bent their big heads, caps, hats and ears
wrongly (the owner: "animal rig are so wrong"), so all 14 use the object builder (D59): they move as one soft piece
(waddle, hop, squash to sit, a bounce to react, a celebrate spin, a sleepy sway, each its own act). Animals and pets keep
their own painted faces, never a card; helpers with a bare face get dot eyes; neither changes face with an action
(`still_face`, the owner). Fixes from the owner's review: huge sleeves (Tsuru, Ponkichi) hang as modelled with the
arms held a little open (`arms_out`); Toshi's sleeves follow his arms (`sleeves`); no painted brows for Kuroda, Funaki
and Kame; Kame's eyes up under his brows, Nekomata's face bigger; characters take cast shadows at 20%. A character
viewer (`src/features/lookdev/cast_viewer.tscn`, F6): pick any character, turn and zoom, play every animation, set
expressions and the time of day (a helper agent built it). (The owner's request; Claude for how.)

**D61. Customer rarity as data: tiers and customer profiles apart from the character data** (7 Dec). The six tiers are
`RarityTier` resources (`data/rarity/<tier>.tres`: colour, badge, arrival effect, idle aura, base share, spend, tips,
gifts) and each of the 48 customers has a `CustomerProfile` (`data/customers/<id>.tres`: its character, tier, night or
day, regular, `CustomerConditions`, favourite goods, visit limit, book hint, first-visit gift). rarity.md section 7 had
the fields on `data/characters/<id>.tres`, but those files are rewritten by the art pipeline on every build; customers
are gameplay data, so they live in their own files and point at the character. `tools/data/customers_from_doc.py`
writes them from rarity.md (the hint column turned into structured conditions). Book hints and tier names are
translated (update_po reads `book_hint`). Spawn logic (weights, conditions, atmosphere shift) waits for Milestone 2.
(The owner's request; Claude for how.)

## D62 — Cast fix round after checkpoint A3 (7 Dec)
The owner's review of the viewer. Spirits' shoulders are measured from the waist (the narrowest the body is between
hips and arms, seen from the front, anything well behind the front being a cape or shell; shoulder = 1.15 × that,
0.06–0.13 of the height): the old outward search followed wide sleeves, capes, manes and wings ("the arms of spirits
is wrong rig, wrong shoulder position"). Day customers and specials keep the old measure (unchanged). Spirit arms
follow their slope (Kappa-kun's raised arms). Per-character overrides: `shoulder`, `reach` (hands and wrists by eye:
Kurobane's wings fooled the arm length), `keep_head` (Koma, Kappa-kun, Tama-neko keep their own head size), `swim`
(Amabie: a tail wave instead of a walk, both leg bones as one in every action). Fixed a bug where moving vertices to
one bone left every other old weight behind (wings, sleeves). A face moved lower keeps 90% of its size. Painted brows
are dropped where the model has its own (Hiro, Ume, Tama, Iwao, Okane, Ishida); the geta gets a face.
(The owner for what; Claude for how.)
Round 2 (7 Dec, the owner's second review): the shoulder joint sits near the neck for everyone (0.7 × the waist's
half-width, 0.05–0.09 of the height: "the problem comes from putting the shoulder too far from the neck"), the arm
line a little above the arm's middle (SHOULDER_UP) so wide sleeves drape instead of making a shelf; sleeves, wings,
locks and the head pass use the torso's edge (`torso_x`), not the joint. The measured arm slope is gone (it read
kimono sleeves as raised arms: Ponkichi, Yuki, Tsuru, Byakko); only Kappa-kun's is set by hand. Every face card is
80% of the head's front width (at most 1.5 × the bare skin; glasses faces keep their own size) and never shrinks
("the face needs to cover 80% of the front head"). Bearded characters have no mouth. Props Tripo laid on the ground
move onto the character (`prop`: Ao's club on his back, Nurarihyon's pipe in his hand). Tsuru's sleeves follow her
arms unsqueezed; Akane's locks and back hair follow the chest; Kame's and Yuki's face-skin repaint is off.

## D63 — Phase C starts: world objects in code, the market base (7 Dec)
The owner (napping): "keep working, make your own decision; when I wake up I want to see the game base work". The
first Phase C batch is built by script (`tools/blender/world_objects.py`, D55: no Tripo for objects): the three MVP
stores at lv1 (cart) to lv4 (two-storey shop), the market gate, a river railing module, two benches and a standing
lantern, all from object-prompts.md's descriptions with the look-dev stall's kit and palette. They are placed by data
(`data/market/market_base.tres`: MarketLayout, MarketStoreSlot, MarketPiece; written by
`tools/data/market_base_layout.py`) in a **market base** scene (`src/features/market/market_base.tscn`, now the
main scene) built on the look-dev world (LookDev's props, characters, grass gaps, camera start and limits became
methods a scene can replace; the look-dev itself is unchanged). The street is painted packed earth (ground shader
`street`). Demo visitors (not the Milestone 2 spawn rules) come in by the gate, humans by day and spirits by night,
picked by tier share with their rarity arrival, buy at one of three spots per store, may sit on a free bench, and
leave. The menu previews each store's level (upgrades stay Milestone 2 gameplay), sets the time and opens the Book
and the character tools. (The owner for what; Claude for how.)

## D64 — The farm base and the place switch: the game base (7 Dec)
Phase C batch 2 (the MVP farm set, world.md section 13) built in code: the farmhouse (kominka), the kura, the
water wheel on its mill hut (its wheel a separate node the game turns), the well, the signpost, the three
workshops at lv1-lv3, a rice paddy, a terrace wall, debris. They make the **farm base**
(`src/features/farm/farm_base.tscn`, data `data/farm/farm_base.tres`): six fields, two paddies, the stream, the
farm hands on their rounds (Hiro the fields, Ume the paddies, Kazu the trees, Nana the yard, Tama the workshops,
Iwao the debris; the watering-can helper; the farm cat and dog). The **main scene is now `places.tscn`**: the farm
and the market both kept, one shown at a time; the 畑 / 市 plaques at the top, Tab / F1 / F2, a noren curtain sweep
(a fade with reduced motion), each place keeping its camera and life (world.md 3.1). The hidden place is taken out
of the tree; game systems (Milestone 2) will live outside the places. Layout types are shared by both places
(PlaceLayout, BuildingSlot, PlacePiece; PlaceBase; PlaceMenu). (The owner for what; Claude for how.)

## D65 — The big world: terrain, water, forests, far mountains, a waterfall (7 Dec)
The owner: "make the market bigger, around the lake with the river and a port to the sea, forest and mountains
behind; the farm with a lake, the sea, mountains, a waterfall, a bigger map; cozy, mysterious, spiritual,
beautiful" (Hibi Town's map and Oboro's mood as references; Oboro mood only, D24). Each place now stands in a
**WorldTerrain** (`src/world/terrain/`, data `data/terrain/<place>_world.tres`): a height field from a few shapes
(playable flats kept at street level, hills, mountains, lake basins, river and channel cuts, the sea beyond a
coast, cliffs), one mesh with the ground shader's terrain colours (sand at the water, wet sand under it, rock on
steep faces, forest floor, cool peaks). One water level everywhere: the river's flowing water along the river
street, calm lake water elsewhere (data/water/lake.tres), out to the horizon; the water's depth bands show over
the real beds. **WorldForest**: thousands of painted trees (two shapes, MultiMesh, own greens, a little sway) on
the hills and mountains, off the playable areas. **WorldBackdrop**: three rings of far ranges paling with
distance, snow on the tallest, a lone snow-capped volcano, a gap toward the sea. **Depth fog** for the big places
(clear near, misty far). The market: the river runs on into a mirror lake (islet shrine, torii in the water, pier,
boardwalk, tea house on stilts), a channel to the sea and a port (quay, warehouses, lighthouse, a sengoku ship),
a beach. The farm: a cliff and **waterfall** behind it, the stream cut into the land past the water wheel down to
a lake, the sea beyond. Boats on the water (WaterLife): the ferry, fishing boats, the merchant boat from the sea,
lantern boats at night. The camera tilts toward the horizon when zoomed out (a panorama at the farthest zoom) and
keeps above the land. (The owner for what; Claude for how.)

## D66 — The market is a compact old town (7 Dec)
The owner: "the market should be like a town where the lake is the centre and the river runs around; stalls face
the lake and stalls face the river; more types of stall, restaurants, a town hall, temples, each with its own look,
iconic even when upgraded; crowded and living", then "the market map that big is not needed". The market town
(`tools/data/market_town.py` writes `data/terrain/market_world.tres` and `data/market/market_base.tres`) is about
80 × 70 m: a small lake in the middle (the great torii, the islet shrine, the tea house on stilts, a pier) ringed
by a promenade; restaurants and food stalls round it facing the water, the town hall on its north shore; shops on
the walkways inside a ring canal facing the water; the river street with the MVP stores on the south; the temple
across the north bridge, an Inari shrine across the east one, the port and a beach just to the south-east; earthen
streets everywhere inside. Every business is an upgradable BuildingSlot (lv1 cart to lv3 shop: 12 new stall types
in `tools/blender/stall_levels.py`, restaurants and shops in `tools/blender/town_objects.py`), each with a
signature that grows at every level, and an upgrade plays the light moment (UpgradeEffect). The crowd: TownFolk
walk the town's walking network (humans by day, spirits by night; story characters can join later); shop visitors
route along it (PlaceLayout.path). Oboro no Ichi's map was not looked at (D24): compactness comes from the brief.

## D67 — Chunkier, cozier art; decorations; the first playable (7 Dec)
The owner: "the art looks thin and stick-like: thicker and rounder so it looks cute"; "decorations, fences to
separate places, more trees, flowers, brick, grass and stone tiles"; "players will place stalls and decorations
themselves"; "the camera can turn 360°"; "bridges are under water"; then, before a nap: "when I wake up I want the
game to be playable at the basics".
- **Chunky pass** in the kit (`market_kit.py`: thin parts thicker, bevels ×1.7 with ≥2 segments, thicker roofs);
  every world object rebuilt (~1.3× triangles; budgets in tests raised to match).
- **Decorations**: 49 pieces (`tools/blender/decor_objects.py`): fences and walls (tiling 2 m modules), hedges,
  flower beds, pots, bushes, five trees, lantern strings, banners, stone lanterns, wind chimes, koi pond, tsukubai,
  jizō, roadside shrine, carts, barrels, ground tiles. Both places dressed with them; **paving** in the ground
  shader (stone flagstones, brick, cobbles per street).
- **Camera**: free 360° turning (right-drag, hold Q/E). **Bridges** no longer snap to the canal bed.
- **The first playable** (Milestone 2's core loop, started early at the owner's word): GameState (wallet, level,
  storehouse, fields, workshops, store shelves, building levels, decorations, the player's layout changes; saved to
  the main slot), MarketRules on the local Backend (every grant or spend a request: rule 6), GamePlay (click a field,
  a workshop, a store, a business: its panel), the HUD, BuildMode (pick up, move on a grid, turn, store, place from
  the shop: the layout changes are saved), the shop catalogue (data/catalog, decorations add atmosphere: more and
  rarer visitors), customers buy from the stores' shelves (coins by day, kitsunebi at night), other businesses tip,
  upgrades cost coins and kitsunebi and play the light moment. Data: data/items, data/recipes (economy.md, times
  shortened). (The owner for what; Claude for how.)

## D68 — Goals, orders, prices, helpers, the player's Customer Book, sounds, a title screen (7 Dec)
The owner: "continue, don't stop, finish the game". The pieces that make the first playable a game to play:
- **Goals** (data/goals, `tools/data/goals_data.py`): 19, the first ten teaching the loop in order; the HUD shows
  the next three; claiming is a request (`claim_goal`).
- **Merchant boat orders**: up to 3 at a time, made from unlocked goods; a whole order from the storehouse for about
  1.6× its value (`fill_order`); a new one 20–45 s later.
- **Prices**: each store cheap / normal / dear (pays 0.8 / 1.0 / 1.3; fewer customers buy when dear).
- **Helpers**: a store at level 3 or more restocks its shelves from the storehouse by itself.
- **The Customer Book** is the player's own: everyone who has come, how often (meeting counts for goals). The
  developer buttons only outside play.
- **Sounds** made in code (coin, harvest pop, upgrade chime, placing knock, fanfare, the boat's bell) until real
  recordings exist; played only after an accepted answer (rule 7).
- **Title screen**: Continue / New game / Settings (language, volumes, reduce motion) / Quit, the market turning
  behind. Scripted captures and playtests save to `user://test_saves/` and never touch the player's save.
- (D68, same day) The merchant boat in the port carries a sign "Orders (n)" and opens the orders when clicked; the
  market's developer menu (time buttons, character tools) is hidden in play (H shows it) and the HUD has a Book
  button; a new game starts at the farm with a word of welcome; dusk and night say the spirits are coming; dawn
  sums up the day before (sold, coins, kitsunebi). Labels over fields and stores fade out beyond 34–48 m.

## D69 — Progression to level 10, the game menu, the shop in every language (7 Dec)
- **Content to level 10**: 5 more crops (wheat 4, sweet potato 5, sesame 6, kabocha 7, strawberries 8) and 7 more
  recipes in the three workshops (senbei, hōjicha, imo yōkan, aburaage, taiyaki, sesame barley tea, ichigo daifuku,
  levels 4–9). Each later crop earns a little more per minute than the one before (coins and XP), and every product
  sells well above its ingredients (`tools/data/economy_data.py`). Stalls and the grander decorations now unlock
  across levels 1–9; 12 more goals up to market level 10.
- **The game menu** (Esc when nothing else takes it): Resume, Settings, Save and back to the title, Quit.
- **The shop's 84 names** are translated (the translation tool now reads the catalogue).
- The action panel starts to the right of the HUD's buttons.
- (D69, same day) **Sales while away**: on Continue, each stocked store has sold one good every 90 s since the last
  save (at most 8 hours counted), at the day's price; a request (`away_sales`), counted once; a toast sums it up.

## D70 — A new game flow: the town rebuilt, SimCity-style; icons, not words; bigger people who keep to the streets (7 Dec)
The owner: "I don't understand the flow… why only 3 stalls when the market is full of buildings… the characters are
too small… they walk on water and through buildings… the farm is too small, like Hibi Town's… too much text, no
icons… maybe take the SimCity idea… make it a cozy simulation everyone wants to play". The flow is in
`docs/game-flow.md` (the story of the Lantern Market, the loop, the town built on lots, the bigger farm, the
interface, phases). Phase 1, done here:
- **Icons**: 40 small models (every crop and product, coins, kitsunebi, the tools; `tools/blender/item_icons.py`)
  and the shop's 84 entries, rendered in the game's light (`tools/capture_icons.sh` → assets/textures/icons).
- **The HUD** in Hibi Town's style: counters with icons, round picture buttons, goals as cards with icons.
- **Action bubbles** over what is clicked (seeds, harvest, recipes, stock, prices, upgrade as round buttons); the
  shop, storehouse and orders as picture grids; ready crops, finished goods and empty shelves as bouncing icons
  instead of words.
- **People 1.55× bigger** in the places (a cozy-game scale; `Places.WORLD_CHARACTER_SCALE`).
- **Walking**: `tools/walk_check.sh` runs the places and finds anyone on water or inside a building. Fixed: the lake
  promenade ring moved to the dry promenade, benches face it, the central lane goes between the stores, the canal
  corners, buyers come straight to a counter outside the footprint, townsfolk keep within 0.5 m of the street line.
  From about 350 bad samples to under 40 in the market; the farm's are left for the farm rebuild (phase 3).
- (D70, phase 2) **The town on lots**: every business spot in the market is a lot; a new game starts with Okane-san's
  vegetable store, two homes (Grandma Fumi, Hana) and empty building sites (`town_lot.glb`). Click a lot: build a
  shop (sells one family of the farm's goods: vegetables, sweets, tea, tofu; its keeper restocks it from the
  storehouse), a home (residents move in: day customers who come back every day; more residents, more customers)
  or an attraction (visitors pay a little, atmosphere). 29 kinds (`data/town`, `tools/data/town_buildings.py`).
  Requests `build_lot` and `move_in` (rule 6). Tofu and aburaage are now their own family (the tofu shop).
- (D70, phase 3) **The big farm** (`tools/data/farm_base_layout.py` writes its layout, land and camera): an 80 x 56 m
  meadow, the waterfall and stream through the middle with a bridge; one big field of 24 plots (12 open, three blocks
  of 4 bought as land at levels 2, 4, 6: `buy_land`), four paddies, the three workshops in a row, the chicken coop
  (level 2) and the cow barn (level 4) with fenced paddocks and their animals (`build_farm`; they work like
  workshops: rice → eggs, cabbage → milk), the orchard, the tea terrace, paths the farm hands follow. New goods: eggs,
  milk, purin, matcha latte, castella (28 items, 17 recipes).
- (D70, phase 4) **The story** (`tools/data/story_data.py` → data/story, data/goals): eight chapters of the Lantern
  Market, each opened by a short scene (StoryScene: the speaker's portrait, name and lines; portraits of the story's
  cast by `portrait_capture.gd --portrait-cast=`), three or four goals (counted only in their chapter; level,
  residents and atmosphere read from the game), closing words, then the next chapter (`next_chapter`, a request).
  The old goal list is replaced. After chapter 8 the game goes on freely.

## D71 — A glass interface; residents' wishes and friendship; the level-up card; rewards that fly (7 Dec)
The owner: "the game looks ok but not detailed enough to attract players and keep them playing… I still don't like
the layout of the menu, buttons… maybe make the background transparent a bit, take references from other games".
- **Frosted glass** (`frosted_glass.gdshader`, GlassPanel): every window, the counters, the dock, the bubbles, the
  story box and the title menu blur and tint the world behind them (after the light, see-through interfaces of cozy
  games); round buttons are light faces with a coloured ring. New layout: level badge and one counter bar top left,
  clock and menu button top right, the chapter's goals on a card that folds away (left), the place switch bottom
  left, the dock bottom right; counters roll to their new value.
- **Residents' wishes** (game-flow.md): now and then a resident wants a good of a family they love: a picture over
  their head and in the "Requests and orders" window; give it (`give_request`) for coins and a heart. At 3, 6 and 10
  hearts their own words play (FriendStory, data/friends: the regulars' stories from cast.md; general words for the
  others); at 10 a gift.
- **The level-up card**: the new level and pictures of everything it unlocks.
- **Rewards fly** to their counters (coins, kitsunebi, the storehouse) after accepted answers (rule 7).

## D72 — The interface in washi and lacquer (7 Dec)
The owner: "the theme of the menus and buttons still doesn't fit the game's vibe, change it"; of three Japanese
directions offered, they chose **Washi & lacquer**. Replaces D71's glass. Every piece comes from
`tools/ui/make_washi_ui.py` (assets/ui/washi): windows of washi paper in dark lacquered frames with a gold line and
gold corner fittings (WashiPanel "window" / "small"), dark lacquer plaques with gold rims for the counters, clock,
dock, messages and the place switch ("plaque", cream-gold text), indigo noren cloth for section titles ("noren"),
round hanko-seal buttons (a lacquer ring round washi where the icon sits: dark for most, vermilion for the main
action, gold for buying), lacquer text buttons, a vermilion seal to close, gold-filled lacquer bars.

## D73 — A light, hand-drawn interface "like Spiritfarer" (7 Dec)
The owner rejected the washi-and-lacquer look ("I don't like this, change it") and, asked for a reference, chose
**Spiritfarer**; what bothered them: the colours didn't fit, too heavy and dark, the layout, the buttons and icons.
- **Pieces** (`tools/ui/make_paper_ui.py` → assets/ui/paper; PaperPanel): light watercolour paper in gently wobbly
  shapes with thin ink outlines and soft shadows; small hand-drawn circle buttons (paper, peach for the main action,
  soft gold for buying); a peach brush stroke under the place shown; a soft teal bar; an ink cross to close; muted
  colours from the world (sand, sage, teal, peach). No frames, plaques or lacquer.
- **Icons as flat illustrations** (`tools/ui/illustrate_icons.py`): the renders (now icons_raw) flattened to a few
  tones, muted, with an ink outline.
- **Less on screen**: the level and the place switch (two words, the stroke under the one shown) top left, the goals
  list under them, the counters, the clock and the menu top right, a slim row of small buttons bottom centre with
  nothing behind it, messages under the top row.

## D74 — Game flow v2: timed orders, the day-end report, river/lake/sea farming, boats and ships, decorations that draw customers (7 Dec)
The owner: the game starts with the farm; at the market customers ask for items with a time limit; orders bring coins
and EXP to upgrade the farm, build stalls, unlock boat stalls and ship trade; decorations attract rarer customers who
give more; the farm also has a river, a lake and the sea for seafood and river goods; every 24-minute game day ends
with a report. "Oboro no Ichi + Hay Day + SimCity". `docs/game-flow.md` rewritten as v2 (keeps D70's story, town
building and interface). (Owner, written by Claude in chat.)

## D75 — The market is built from scratch on fixed terrain (7 Dec)
The owner: like Oboro no Ichi, players build their market from scratch; keep the map (river, lake, sea) and let players
plan the tiles, decorations, stalls, restaurants and stores. The terrain is fixed; ground and path tiles, water-edge
tiles, bridges, stalls, stores, restaurants (new), boat stalls, homes, services and decorations are all placed by the
player on the grid, with free moving, blueprint mode and overlays. Only the story ruins (gate, pier, temple) are
pre-placed. Replaces D70's fixed lots. `docs/game-flow.md` section 9. (Owner, written by Claude in chat.)

## D76 — Icons in two levels: simple glowing line icons, full art for details (7 Dec)
The owner: all icons simple and minimal, "like Oboro, just the outline glowing", while details still show full art.
Level 1: outline-only, minimal, one stroke weight, rounded, with a soft warm glow; colour by state (ink/cream default,
gold active, vermilion alert, tier colours for rarity); SVG white strokes coloured by one IconGlow shader; used in the
HUD, buttons, bubbles, build tools, markers and menus. Level 2: the full painted illustration in item cards, the
catalogue, the Customer Book, rewards and story scenes. Replaces D73's flat-illustration icons for the interface; D73's
paper panels stay. Oboro is mood only (D24). `docs/ui-localization.md`. (Owner, written by Claude in chat.)

## D79 — The lantern-night interface; no more blinking or overlapping; names under buttons; tilt; hover glow (7 Dec)
(Renumbered twice, first from a second "D74", then from "D77" when the owner's D77 (game flow v3) took that number; first from a second "D74": the owner's D74–D76 came first. D76 says "D73's paper panels stay", but the owner
approved this lantern-night look afterwards, so the panels stay lantern-night; D76's line icons apply on top.)
The owner rejected the Spiritfarer-like paper ("I don't like the new theme, check how Oboro does it?"). Oboro's UI
was not looked at (D24: inspiration only, never copy its UI); the owner asked for "transparent, mysterious, not like
this one" and approved the result ("the theme, menu and buttons look better now").
- **Look** (UiPanel.style, one place): deep night-indigo you can see the world through, a thin warm edge, a soft
  lantern glow; lantern-red tags for titles; round buttons as dark see-through circles whose ring glows (red-orange
  for the main action, gold for buying) and brightens on hover; cream text in the game (UiStyle.night maps the ink
  colours); bright rendered icons (icons_raw).
- **Blinking fixed**: windows and bubbles rebuilt twice a second queued the old contents for deletion while adding
  the new ones in the same frame (two sets on screen for a frame); now built aside, swapped only when something
  changed, the old ones removed at once.
- **No more overlapping**: scenes and cards one at a time (a queue); a window closes the bubble and the other way
  round; the goals step aside while anything is open.
- **Names under buttons** (the dock, the menu, the bubbles' buttons; Icons.captioned).
- **Camera tilt**: right-drag up and down (sideways still turns), or Page Up / Page Down.
- **Hover glow**: what a click would act on glows warm (a pulsing rim) and the cursor becomes a hand.

## D78 — The line icon set and IconGlow built; every interface icon swapped (step 1 of the owner's 7-step plan, 7 Dec)
D76 carried out. 178 line icons (`tools/ui/line_icons.py` → assets/ui/icons/line/*.svg: white strokes, 3 px on the
64 px grid with a 4 px margin, rounded, outline only; every item, currency, tool, weather and tier, and the town's
buildings and the shop's entries from shared shapes), imported at 2x with mipmaps. One shader, IconGlow
(`src/ui/icons/icon_glow.gdshader`), colours them and adds the glow per state (Icons.STATES: default, hover, active,
disabled, alert with a pulse unless Reduce motion, ink for light backgrounds, the six tier colours). Level 1 (line)
in the HUD, the button row, bubbles, goals, amounts, world markers; level 2 (full art, re-rendered at 256 px into
assets/ui/art/items) in the shop and storehouse grids, opened order and request cards, the level-up card's unlocks,
the Customer Book and the story scenes. The panels stay lantern-night (D79). Review sheets:
docs/screenshots/icons/line_icons_{day,night}_{24,32,64}.png and line_icons_states.png; a test checks every id has
both levels. Removed: the illustrated and raw icon folders, the washi and paper pieces.

## D77 — Game flow v3: the owner's core loop, new game and tutorial, staff, the farm store, the day record with spending (7 Dec)
The owner's story of the game: build the first stall, farm and take orders by hand; earn coins and levels to upgrade
the farm and the market and unlock the river, lake and sea (boat stalls, ship stalls, crates); hire sellers (every
stall needs one, several allowed) and farm helpers (several); decorations raise the chance of rare customers with big
orders; taken orders have time limits and cost hearts and return chance when missed; orders only ask for goods
available at the player's level; a 24-minute day sends a record of income and spending; a farm store like Rosa's in
Hibi Town; new game → name the market and farm → optional tutorial. `docs/game-flow.md` rewritten as v3 (keeps the
story, D75 building, D74 waters and decoration draw, D76 icons). Changes v2's "nothing lost on expiry" to hearts and
return chance. (Owner, written by Claude in chat.)

## D80 — Paths painted into the ground, not square tiles (7 Dec)
The owner: "the tiles are square, it looks unnatural; any option like Oboro?" (Oboro not looked at, D24.) Of three
options offered (paint the paths into the ground, smart tile shapes, free-drawn paths) the owner chose painting.
The grid stays for building and walking; ground pieces with a paint kind (BuildPieceData.paint: earth, stone, brick,
cobbles, gravel, plaza stones; grass keeps the natural grass) draw no model: MarketWorld builds a coverage map (one
pixel a cell, smoothed up for soft round outlines) and a kind map, and the ground shader paints them with a gentle
wobble, rounded corners, joined surfaces and a soft darker rim. Boardwalks, piers and bridges stay as models.
Before/after: docs/screenshots/build/paths_before_after.jpg.

## D81 — Phase 0 of game flow v3: a new game, the name, the tutorial (7 Dec)
- **New game → name** (NameScreen): one name for the market and the farm, 2–16 letters of any supported language
  (spaces, apostrophes, dashes inside), a gentle word filter; a live preview of both signs ("%s Market" / "%s Farm",
  translated: ひびの市, ひびの畑…); the name on the market's old gate and the farm's signpost (PlaceBase.show_sign),
  saved (GameState.town_name).
- **Tutorial? Yes / Skip** (replayable from the game menu; skipping keeps the same starting items). Tutorial: Kuroda's
  bubble with his portrait, a glowing ring on the button or a bouncing marker on the place, steps that end when
  really done, crops and workshops in seconds while it runs (GameState.tutorial_active): build the vegetable stall by
  the gate (build mode opens on it) · Fumi's first order · go to the farm · plant and harvest daikon · make mochi ·
  deliver · Hana's order, the first level up and a lantern as a gift · the day's end. The story's chapter scene comes
  after it. Until phases 2–4: an order is a resident's wish (no patience ring yet), seeds are paid when planting
  (no farm store yet), the day's end is Kuroda's words (no record yet).
- **Stores restock themselves only with a hired seller** (v3: the player farms and delivers by hand first; sellers
  are phase 5): D70's automatic shopkeepers are off until then. New games start with rice only.

## D82 — A new market starts with a small old town, all movable (7 Dec)
The owner: "the market should have basic buildings like the town hall, temple, bridges, trees, some decorations that
the player can move after: the market empty looks weird." Changes D75's "only the ruins". On a new market's first
load (MarketWorld._seed_town, on the real terrain, through the grid's rules) it gets stone streets from the gate, a
plaza and lanes, the town hall, an Inari shrine and a rest pavilion, bridges over the canals, about a dozen trees and
lanterns, benches, flower beds, a well: about 100 pieces. Every one moves, turns and stores like the player's own; the
temple on its hill, its gate and the broken pier are movable too. Fixed: the old road, the old bridge it crosses, the
market gate. A spot by the gate is kept free for the tutorial's first stall. Old saves are not changed.

## D83 — Phase 2 of game flow v3: customers' orders (7 Dec)
- **Offers:** some customers walk in with an order (45% when a slot could take it; never during the tutorial): an
  order bubble over their head. Click: the goods (have / need), the reward (coins, EXP, kitsunebi from spirits,
  a heart) and the time it allows; **Take** or **Not today** (nothing lost; they smile and shop on).
- **What they ask for** (OrderRules): only goods the player can make at their level (crops unlocked, recipes
  unlocked) and only for stalls built (their goods family). Cheap goods in bigger numbers; pays ×1.5 the goods' price
  plus 10, times the tier's pay. Per tier in data/rarity (`order_goods`, `order_seconds`, `order_pay`): common 1–2
  goods, 3–4 min, ×1.0 … legendary 3–4 goods, 8–10 min, ×2.5 (game-flow 3.3). Rare and up favour made goods.
- **Taken orders:** 3 slots (GameState.order_slots; upgrades to 8 later), saved, UTC start and end (rule 5). Patience
  rings on the HUD above the dock (green → amber → red, time left; glowing when ready); the orders window lists them
  with Deliver. **Deliver** (request deliver_order): coins, EXP, kitsunebi, +1 heart; more than half the time left: a
  **speed tip** of 15%.
- **Run out** (request expire_orders): the customer leaves sad (cries), −1 heart, comes ×0.3 as often for three game
  days; a rare-or-better customer's lost order halves rare visits for a game day.
- **Relaxed orders** (settings, a device setting): every time limit doubled.
- The tutorial's two orders are real ones (take, ring of ten minutes, deliver). Residents' wishes (requests) stay as
  the regulars' requests (3.4); the merchant boat's orders stay until the port's crate orders (phase 7).

## D84 — Phase 3 of game flow v3: the day's record (日報) (7 Dec)
- A game day runs **06:00 → 06:00** (24 real minutes); at 06:00 it closes (GamePlay._check_day, not during the
  tutorial) into GameState.records (last 28 days, saved) and its **scroll** unrolls (DayRecordScroll: two glowing
  rods, the lantern-night panel of D79; one click or key closes it; "close by itself" setting, 10 s).
- **The ledger** (GameState.today, DayRecord): every accepted request that moves money writes to it. Income: orders,
  walk-in sales (and sales while away), tips (incl. speed tips), neighbours' requests, the merchant boat, goals;
  kitsunebi in and out. Spending: seeds, buildings (refunded when undone), upgrades, decorations, land; staff wages
  come with phase 5.
- **On the scroll:** income and spending by kind with totals, **profit of the day** against yesterday, customers by
  tier (tier jewels), orders delivered / run out, hearts won / lost, the best seller, new Customer Book pages,
  harvests, atmosphere, and **tomorrow**: a hint about a customer not met yet (rarer first, their Book hint).
  Weather, tide, moon, festivals and the ship's arrival join "tomorrow" when those exist.
- **Every seventh record:** the week's profit and a small bar chart of its seven days. No streaks, no penalties.
- The old dawn toast ("Yesterday: … sold") is replaced by the record.

## D85 — Pop-ups one at a time, farming by hovering, build mode's new layout (the owner, 8 Dec)
- **Pop-ups:** one at a time. Opening any pop-up (the bubble beside a thing, a window, the Customer Book, the build
  catalogue, the game menu, a card) closes every other (GameHud.close_popups and its `closers`); switching places
  closes them too. **An action done closes its pop-up** (a bubble's button, Deliver, Give, Fill the order, an upgrade).
  *(Replaced by D265, 11 Dec: no pop-up closes just because an action was done; each decides by situation.)*
- **Cards wait for the action's animation:** a level up, a story scene or the day's record shows only after what the
  player just did has played (GamePlay.hold_overlays: 0.9 s after any accepted request, the upgrade light's 2.6 s,
  1.4 s after a delivery).
- **Farming by hovering (Hibi Town's way):** choosing a seed beside a field, or Harvest, puts it **in hand** (its
  picture follows the mouse in a gold ring, "Right-click to put it away"). Moving the mouse over fields uses it on
  each field it fits, once per pass (a seed on an empty field of its kind, the sickle on a ripe crop); others are left
  alone; fields glow only where it fits; a click on a field it fits uses it; any other click opens the field's bubble.
  Right-click, Esc or switching places empties the hands; running out of money for the seed too. Same requests as the
  bubble (rule 6).
- **Build mode's layout:** a slim bar at the bottom (Pieces, Move, Store, Undo, Redo, More tools, Done); **the
  catalogue is a window** (categories as tabs on the left, the pieces as cards with their art, name and price, stored
  count or unlocking level; it opens when build mode starts, Tab opens it again); **More tools** holds blueprint mode,
  build all blueprints, copy, paste, the overlay and the night preview; while placing, a small chip shows the piece,
  its price and how to place it. The long help line is gone.

## D86 — Phase 4a of game flow v3: Tama's farm store, seed packets, fertilizer, workshop queues (8 Dec)
- **Tama's farm store** stands at the farm gate (a stall with her name over it; `farm_store` in the farm layout).
  Click it: a window with tabs — **Seeds** (every crop, packets of 5, locked ones show their level), **Farming items**
  (fertilizer, data/farm_items), **Animals** (the coop and the barn), **Workshops** (their upgrades), **Decorations**,
  **Sell** (surplus at the base price; "orders always pay more"). Buying seeds or an item closes the store and puts
  it in hand (D85); selling keeps it open (several goods in a row).
- **Seed packets** (GameState.seeds): planting uses a packet (request plant refuses `no_seeds`); the field's bubble
  shows the packets owned and **Buy seeds**. New farms start with daikon 6, rice 4, cabbage 4; old saves get the same.
  Seed spending moves to the store (on the day's record).
- **Fertilizer** (12銭, level 2): held and moved over growing crops (or from the field's bubble); each use takes
  away half of the crop's time left (request use_farm_item).
- **Workshop queues** (Hibi Town's factories): a workshop holds 1 + its level jobs; each queued job starts when the
  one before it ends, collected or not; Collect takes every finished job at once. The workshop's bubble shows the
  queue ("Queue 2/3" and what waits) and stays open while recipes are queued (the one exception to D85's
  "an action closes its pop-up").
- **Next, phase 4b:** the orchard (fruit trees and bushes, first fruit then regrow), gathering spots, animals fed and
  collected like Hibi Town's ranch; the store's Trees tab comes with the orchard.

## D87 — Full-art icons everywhere; lists as windows and grids (the owner, 8 Dec)
- "Use the full art icon, it is better": every icon is now the painted 256 px picture (assets/ui/art/items) wherever
  one exists (Icons.best, round_button, amount, line, the markers over the world, the HUD, the goals card, the held
  item, the order rings). The glowing line icons (D76/D78) stay only for controls that have no picture (undo, redo,
  turn, close, copy, paste, overlay, day/night, the tiers, fertilizer) and for small alerts over the world (an empty
  shelf's glowing shop line, so it doesn't hide the building's signboard).
- "No long horizontal lists; make every list like build mode": a shared **CatalogWindow** (tabs down the left side,
  cards in a 5-wide grid, notes and rows under them) now holds Tama's farm store and the storehouse (goods, seeds and
  farm items to take in hand, decorations and stored market pieces). The bubble beside a thing wraps its buttons at
  4 a line. At the farm, **Shop opens Tama's farm store only**; at the market it opens build mode's catalogue on
  Decorations (the market is built on its grid, D75).

## D88 — Softer, cuter trees; every building its own signboard (the owner, 8 Dec)
- **Trees redrawn** (tools/blender/soft_trees.py, same file names): crowns of soft, lumpy puffs in three tones (a
  darker core, the leaf colour, lighter tops) instead of leaf cards; chunky curved trunks with root flares; every tree
  stands on a round grassy patch with tufts and pebbles (its footprint reads on the ground, Hay Day's way). Japanese
  shapes: the pine as cloud-pruned pads (niwaki), the keyaki's broom crown, the willow's falling strands; seasons as
  accents (blossom dots, persimmons, maple reds, ginkgo gold). 3-6k triangles. This replaces art-bible's "leaf cards,
  not spheres" for trees only. Before/after: docs/screenshots/art/trees_before_after.jpg.
- **Signboards** (BuildingEmblem): Hay Day's big product sign over each building, made as a Japanese hanging kanban —
  a wooden board under a small tiled roof on two posts, a round cream plaque with the goods' picture (shops: their
  family's first good; farm workshops: their first product; Tama's store: a seed bag), the kanji brushed under it
  (菜 菓 茶 豆 麺 鮨 ゆ 宿…; TownBuildingData.emblem), red tassels, both faces painted, a gentle sway. Businesses
  without goods show their kanji large. Homes and ruins have none.

## D89 — Phase 4b of game flow v3: the orchard, the gathering edge, the storehouse's room (8 Dec)
- **The orchard:** six orchard plots on the terrace by the farmhouse (`ORCHARD` pieces, a soil mound in a stone ring).
  Saplings from Tama's store (**Trees** tab: ume 60銭 level 2, persimmon 90銭 level 3, mikan 110銭 level 4;
  data/orchard, TreeData) go in hand; click or hover an empty plot to plant. A sapling grows to full size until its
  first fruit, then bears again after each picking (ume 5 min then 3, persimmon 7 then 4, mikan 8 then 4½); fruit
  shows on the tree only when it bears, with its picture over it; pick with the sickle (hover works). New items: ume
  plums, persimmons, mikan (kind FRUIT; orders and the merchant boat ask for a fruit only once its tree grows).
- **The gathering edge:** fallen wood, rocks and two bamboo clumps at the farm's edge (`GATHER` pieces). A click
  gathers 2–3 wood, stone or bamboo (kind MATERIAL; the rules roll it); the spot shrinks and grows back in 10 minutes.
- **The storehouse's room:** 100 to start, +50 a level; harvests, workshop goods, fruit and gathering are refused
  when it is full ("sell or use some goods, or make it bigger"). Upgraded from the storehouse window's **Make it
  bigger** tab for coins, wood, bamboo and stone (more each level).
- **Animals:** the coop and the barn already work as feed and collect (rice → eggs, cabbage → milk) with the
  workshop queue (D86); building them is in the store's Animals tab.
- New full art: wood, bamboo, stone, ume, persimmon, mikan, sapling, fertilizer; the mikan tree model.

## D90 — Phase 5 of game flow v3: staff (8 Dec)
- **Hire** from the Staff window (a new **Staff** button on the dock; tabs: sellers, farm helpers, tsukumogami): cards
  with portrait, hiring price and daily wage; the hired listed under them with their level, a **job** to choose and
  **Let go**. Data: data/staff (tools/data/staff_data.py), StaffData. Unlocks: tsukumogami from level 3, sellers from
  5, farm workers from 6 (stage 2 starts the real hiring; the small spirits come a little earlier).
- **Sellers** (8 of the cast) work at a store (1 seller at store level 1–2, 2 at level 3, 3 at level 4). They
  restock its shelves from the storehouse (keeping what the player's own orders need), take **Common and Uncommon**
  customers' orders by themselves (one each, outside the player's 3 slots; rarer customers always come to the
  player) and deliver them when the goods are in the storehouse (no speed tip). They stand beside their counter.
- **Farm helpers** (Hiro, Ume, Kazu, Nana, Iwao): fields (harvest, replant the crop last grown there with the seeds
  owned), orchard (pick fruit), animals (feed and collect the coop and the barn), a workshop (collect, keep its queue
  going while under 20 of a good) or gathering. **Tsukumogami** do one fixed job, every other round: the broom and the
  lantern add atmosphere (6 a level each), the watering can tends fields, the basket gathers, the rice tub and the
  teapot keep the sweets kitchen and the tea roaster going, the rice bale adds 25 storehouse room a level, the geta
  runs the sellers' deliveries.
- **Work through the same requests** as the player, with "by": who — every job done teaches them (twice as fast at
  their favourite: a seller's goods family, a helper's job); 8 × level jobs make a level (to 5); from level 4 they do
  two things a round. A level up shows a toast.
- **Wages** are paid when each day closes (request pay_wages; as much as the purse holds, never debt) and show on the
  day's record with the hiring costs ("Staff wages", "Hiring").
- New portraits for the staff who had none (portrait_capture `--portrait-cast`).
- Not yet: staff friendship hearts and their small stories (section 4.3), helpers' rules beyond "replant the same
  crop" and "keep up to 20".

## D91 — Phase 6 of game flow v3: decorations draw customers; rarity's extras (8 Dec)
- **Attraction tags** on the market's pieces (tools/data/attraction.py → BuildPieceData.tags, 60 pieces): lantern,
  water, flowers, shrine, fox, cats, festive, calm, sweets, nature, moon, snow. Every customer **likes** 1–3 of them
  (CustomerProfile.likes). A customer's visit weight × (1 + 0.12 for each piece carrying a tag it likes, up to 6 a
  tag): decorating decides who comes, on top of atmosphere shifting visits to rarer tiers.
- **Decoration sets** (data/sets, DecorSetData): fox shrine, tea garden, festival street, water garden, flower lane.
  Complete (their pieces anywhere in the market): +8–12 atmosphere and its customers come ×3. Build mode's More
  tools → **Decoration sets** shows each set's pieces (have/need), its bonus and its customers (silhouettes until met).
- **Shown clearly:** a decoration in hand shows its tags with ↑ and the faces of up to five customers it draws
  (rarer first; silhouettes until met). The Customer Book shows a met customer's likes. The overlay shows each owned
  district's **atmosphere stars** (★ at 8, 20, 40, 65, 100 atmosphere from what stands in it).
- **Rarity's extras** (request customer_extras, rolled by the rules, at most every 10 minutes a customer): Rare+
  customers tip by their tier's chance (Mythic and Legendary always), give gifts by their chance (3 seed packets or
  2–5 kitsunebi), a Legendary's first visit leaves a unique decoration in the build inventory. **Visit limits:** Epic
  once a game day, Mythic once a real day, Legendary once a real week.
- customers_from_doc.py now also writes the tiers' order settings (D83) and the likes.

## D92 — Phase 7 of game flow v3: the waters (8 Dec)
- **Opening the waters** from Tama's store's new **Waters** tab (request open_water): the river (level 4, 300銭),
  then the lake (8, 900銭), then the sea cove (12, 2000銭).
- **Farm fishing spots** (`FISHING` pieces, little piers): one on the stream (river), one on the lake's shore, one
  in the cove. A lock over a closed water's spot (a click opens the Waters tab); its catch's picture when it bites;
  a click fishes (request fish: 1–2 of the water's catch, the finer one a third of the time; the spot rests 3, 5 or 7
  minutes). Catch (kind FISH, family "fish"): ayu (river); shijimi clams, carp (lake); nori, sea bream (cove).
  Farm helpers can be given **Fishing**.
- **The market:** the fishmonger and the sushi stall now sell fish (SHOP, family "fish"); piers, pier platforms and
  the lantern boat stall need the river open (BuildPieceData.needs_water; the catalogue card says "Needs: The
  river"); the port's land needs the sea. Customers order fish once its water is open.
- **The merchant ship:** with the sea open, 40% of the merchant's orders are **ship crates** (two more goods,
  ×2.2 pay, 3–6 kitsunebi, more EXP), marked in the orders window.
- Not yet (written in game-flow 9 for later): traps, nets, seaweed lines, oyster rafts, salt pans, the fishing boat,
  ship stalls, the one-tap timing catch, tides and weather in fishing, new dishes from the catch.

## D93 — Phase 8 of game flow v3: the story's goals tuned, the fun extras, achievements (8 Dec)
- **The story** (8 chapters with their scenes and goals, already in) stays; its two atmosphere goals are retuned to the
  market as it is now built (chapter 5: 220, chapter 8: 450; were 400 and 900).
- **Today's special:** each day one good the player can make sells for **double** walk-in (shown in the morning
  and on the HUD under the top-right buttons).
- **The market fair:** every 7th day: customers come ×1.7 as often (+3 at once); selling 30 goods that day wins a
  fair-only decoration (request fair_prize; once a fair). **Rush hours:** 11:30–13:30 and 17:30–19:30 bring ×1.6.
- **A spirit's favour:** a Mythic customer made happy (their extras, D91) blesses the farm until the next morning:
  crops grow ×1.5 faster, fishing spots rest half as long. Shown on the HUD.
- **Achievements** (14, counted from what was done: GameState.lifetime, and from the state: customers met, waters,
  staff, sets, atmosphere, coins, level), each +25 EXP and 3 kitsunebi (request earn_achievement); some give a
  **title** shown under the name on the market gate ("Hibi Market / Seaside"). The game menu's **Achievements**
  opens their window.
- Not yet: the recipe book and fish book collections, weather and tides, photo mode and the market tour, new dishes.

## D94 — The first dishes from the catch (8 Dec)
Nori onigiri (2 rice + 1 nori, the sweets kitchen, level 12, 40銭) and clam miso soup (2 shijimi + 1 soybeans, the tofu
press, level 8, 70銭): the waters' catch now feeds the workshops and the market (sweets and tofu stores). More dishes
(grilled ayu, eel bowl, sushi…) wait for their own workshops (the grill, the sushi bench: game-flow 9).

## D95 — Trees redrawn after the owner's painted reference (8 Dec)
The owner disliked D88's smooth puffs and sent a painted tree (soft clumps of small pointed leaves, sunny yellow-green
on top, deep blue-green underneath, a twisting trunk with roots on a mossy island): "make it like it, like Hay Day's
decoration art". Every tree is rebuilt (`tools/blender/soft_trees.py`, same file names, so every place gets them):
- **The crown:** soft clumps, each a small dark lumpy body under a shell of painted leaf-cluster cards
  (`tools/paint/leaf_cards.py`: leaves, blossoms, pine needles, willow strands, in light greys) that always face the
  camera, so the crown's edge is all leaf tips from any side.
- **Colour from vertex colours:** each clump sunny on top and deep underneath, the crown lighter toward its top.
- **The trunk and foot:** a chunky trunk swept along a curve, twisting, flaring into roots that grip a mossy mound.
  The willow stands on an island in a ring of water, like the reference.
- **New material flags** (`ToonMaterials`):
  - `__vcol` multiplies the colour by the vertex colours.
  - `__bill` makes a camera-facing card: its four corners sit at its centre and UV2 holds their offsets. The toon
    shader turns the card to the camera and nudges it toward the camera by its size, so it lies over the clump's body.
  - `__plant` gives the cool plant shadow.
- **Shadows and import settings:** the cards cast no shadow (the bodies cast the crown's shadow; card shadows
  streaked). The trees' imports turn off LOD generation (Godot's LODs merged the tiny card quads away) and mesh
  compression.
- The far forests (`WorldForest`) are unchanged; they're thousands of distant trees drawn in bulk.

Screenshots: `docs/screenshots/art/trees_v2/` (`compare_d88_vs_d95.jpg`).

## D96 — The owner's playtest notes of 8 Dec
- **The storehouse holds 1000 to start** (was 100: "too small, can not do anything"). Each upgrade adds 250; the rice
  bale helper adds 100 a level.
- **A new game starts with 1000 coins** (was 120: "too little money"), seeds for 12 daikon, 8 rice and 8 cabbage, and
  10 rice and 6 daikon in the storehouse.
- **Buildings place anywhere** ("why does it need the tiles? just place it normally"). A shop whose front touches no
  path is no longer refused. A free dirt path is laid from its front to the town's paths (shortest way over free land,
  at most 24 tiles: `MarketGrid.route_to_road`). Its cells show while placing, so customers still reach it. Blueprints
  and moving work the same way. If there is no way through, it is placed anyway (it glows red on the overlay).
  Undoing the building leaves its path.
- **"Ready" markers stay at any zoom:** crops to harvest, goods made and fruit to pick. Customers' markers still fade
  far away.
- **Goal guides:** clicking a goal on the HUD opens the goals window, built like build mode's catalogue: the open
  goals as tabs down the left. The chosen goal shows its progress, its reward, "How to do it" step by step (a picture
  and a line each: `GoalGuide`), Go to the farm or market, and Claim.
- Goal and story words changed to match: "Build the sweets store" and "Build houses wherever you like".

Screenshots: `docs/screenshots/playtest_fixes/`.

## D97 — The farm brought up to Hibi Town's (8 Dec)
The owner: "the farm is not on the level of HIBI Town yet, add HIBI Town farm features". From Hibi Town's ranch,
daily quests, pets and weather (its docs `ranch.md`, `pets.md`, `weather.md`, read only):
- **Animals, one by one:** a chicken eats a rice and lays an egg (4 min); a cow eats cow feed and gives milk (8 min).
  - Click an animal to feed it, to collect what it gives, or to see how long it has left. The coop's or barn's
    bubble feeds and collects them all and buys one more animal.
  - Over each animal: what it wants when hungry, its product when ready (ready markers stay at any zoom).
  - Pens grow from 3 to 6 to 9 chickens and from 2 to 4 to 6 cows (Hibi Town's "Expand"). Each animal bought costs
    25% more than the last (chickens 150, cows 450).
  - The old coop and barn recipes (eggs, milk) are gone; jobs from older saves are dropped.
  - Helpers on "Animals" collect and feed, and keep the feed mill going.
- **The feed mill:** a fourth workshop at the farm, built at level 4 for 300 (lv1 to lv3 models: a hand millstone,
  grain sacks, a feed trough; sign 飼). Cow feed: 2 cabbage + 1 daikon → 3, in 2 minutes.
- **Today's tasks** (Hibi Town's daily quests, a new "Today" button on the dock, with a dot when one can be claimed):
  - Every UTC day: "Visit your farm" and three tasks drawn from what the level and the farm allow: plant, harvest,
    collect, sell, deliver orders, gather, place decorations, feed animals, catch fish.
  - Targets come in a range; coins and XP grow with the target.
  - Progress counts what happened since the task was drawn. The draw is seeded by the day.
- **The farm cat and dog** (Hibi Town's pets, simplified): click to pet, once every half hour (a heart and 1 XP). The
  day's first pat brings a gift: 3 seed packets, a fertilizer, or 30 coins.
- **Seasons and weather** (a look only, never a rule, like Hibi Town's):
  - The season follows the real calendar.
  - Every real hour the weather is drawn from the season's odds: clear, cloudy, rain, snow, a blossom breeze, falling
    leaves. Rain, snow, petals and leaves come light or heavy.
  - Particles fall around the camera, rain and clouds dim the light, and each season tints the sun.
  - The clock's pill says "Winter · Heavy snow".
- Not taken from Hibi Town:
  - Tilling with a hoe after every harvest: friction the owner doesn't want (D96).
  - Farm visits and friends' help: online.
  - Pig pens and the fish pond: we have the waters' fishing.

Screenshots: `docs/screenshots/farm_v2/`.

## D98 — The books, the charcoal grill, feeding by hovering (8 Dec)
The game stays offline (the owner: "no friend visiting for now"); next from the not-done list:
- **Feeding by hovering:** clicking a hungry animal feeds it and keeps the feed in hand; moving over the other hungry
  ones feeds them too, until the feed runs out. Clicking a ready one gives a basket that collects from the others.
  Right-click empties the hand, like seeds over fields.
- **The Books** (game-flow 13 "Collections"): the dock's Customer Book button is now Books, with four tabs.
  - **Customer Book:** opens the book as before.
  - **Recipe Book:** every good made in a workshop, plus eggs and milk.
  - **Fish Book:** every catch.
  - **Harvest Book:** every crop and fruit.
  - An entry is found the first time it happens; unfound entries show only a dark shape.
  - Half a book pays 150 coins; the whole book pays 500 coins and 10 kitsunebi; each once.
  - Counted from new records: `grow_<id>` on harvests and picking, `catch_<id>` when fishing, and the existing
    `make_<id>`.
- **The charcoal grill (炭火焼き場):** a fifth farm workshop, built at level 3 for 250 (lv1 to lv3 models: a long
  hearth, ayu leaning over the coals, a hibachi, a smoke hood at lv3; sign 焼).
  - Tamagoyaki: 3 eggs, level 3.
  - Yaki onigiri: 2 rice + 1 soybeans, level 4.
  - Grilled ayu: 2 ayu, level 4.
  - Carp kabayaki: carp + soybeans, level 8.
  - Salt-grilled sea bream: 1 sea bream, level 12.
  - The egg and rice dishes sell at the sweets stores; the fish dishes at the fishmonger and sushi stall.
  - Helpers can work it. The feed mill and the grill take no jobs until built.
- **The store:** unbuilt workshops are offered under Tama's Workshops tab, the pens under Animals.

Screenshots: `docs/screenshots/books_grill/`.

## D99 — Fish traps and the sushi bench (8 Dec)
- **Fish traps** (Hay Day's way of fishing while away): Tama sells them under Farming items, 3 for 60, from level 4.
  - Hold one and click or move over an open water's fishing spot to set it (one a spot). The bamboo trap shows on
    the pier.
  - After 20 minutes it holds 3 of that water's catch (a finer one a third of the time); clicking empties it and uses
    it up.
  - Its catch counts for the Fish Book and today's "catch fish" task.
- **The sushi bench (寿司台):** a sixth farm workshop, built at level 6 for 500 (lv1 to lv3 models: a cypress
  counter, a rice tub, nigiri on a geta, stools from lv2; sign 寿).
  - Inari sushi: aburaage + 2 rice, level 6.
  - Ayu sushi: 2 ayu + 2 rice, level 6.
  - Sea bream nigiri: sea bream + 2 rice, level 12.
  - Norimaki: nori + 2 rice + daikon, level 12.
  - They sell at the fishmonger and sushi stall. Helpers can work it.
- The `TRAP` farm-item effect keeps traps out of the fertilizer's hover on growing crops.

Screenshots: `docs/screenshots/traps_sushi/`.

## D100 — The timing catch and photo mode (8 Dec)
- **The timing catch:** fishing at a spot opens a small bar with a float gliding back and forth and a lit zone where
  the fish bites. Click (or press Space) while the float is in it.
  - In the zone's gold middle: "perfect", 2 or 3 fish and the finer catch two times in three.
  - In the zone: "good", as before.
  - Outside, or after 4 seconds: "miss", but still 1 plain fish, never nothing (no friction: D96).
  - The client says how the strike went; the rules decide the catch. Helpers fish as "good"; traps are unchanged.
- **Photo mode** (game-flow 13): a Photo button by the Turn buttons, or the P key.
  - The interface, the place switch and every marker step away. The camera moves as always: drag, right-drag to turn
    and tilt, the wheel to zoom.
  - Day, Dusk and Night buttons set the light for the picture.
  - Take photo (Space) saves a PNG to the player's `photos` folder (`user://photos`) with a white flash and shows the
    path.
  - Done or Esc gives the real hour back. Clicks never act on the world while it's open.
- **Staff friendship stories are left for the owner:** every member's lines would need writing and 9 translations.
  They wait for the owner's go-ahead on the writing.

Screenshots: `docs/screenshots/catch_photo/`.

## D101 — The noodle stall and the smokehouse (8 Dec)
- **Two more farm buildings, built like the grill and the sushi bench** (a site until built, then three levels):
  - **The noodle stall** (麺): level 7, 600 coins. Udon (wheat 3), tsukimi udon (wheat 2, eggs 2), kitsune udon
    (wheat 2, aburaage 1), kabocha hōtō (wheat 2, kabocha 1, daikon 1). Sold at the tofu shop.
  - **The smokehouse** (燻): level 9, 800 coins. Iburigakko (daikon 4), smoked eggs (eggs 3), smoked ayu (ayu 3),
    smoked carp (carp 2). Sold at the fish stall.
  - Each dish pays a little more than its ingredients, like the sushi.
- **Where:** a new row south of the lower lane, at (-22, 24) and (-12, 24). They face north, toward the lane (yaw
  180), because the workshop row on the other side of the lane was full. The farm-hands test now checks each building's
  own front instead of assuming south.
- Staff can keep them going (`workshop:noodle_stall`, `workshop:smokehouse`), and their dishes appear in the Recipe Book.
- `tools/capture_icons.sh` takes a list of names (`tools/capture_icons.sh udon,houtou`) to render only those
  pictures.

Screenshots: `docs/screenshots/noodles_smokehouse/`.

## D102 — Game flow v4: prepare at the farm, then a market session of up to 24 minutes; queues; the building live view (8 Dec)
The owner: a new player enters the farm first, makes goods, then opens the market. The market runs at most 24
minutes and then sends the report; the player can play the full 24 minutes or end it early, and can end it when
everything is out of stock. While it runs, NPCs come and buy goods from the stalls, restaurants and stores, lining up
in front of a stall until their turn. Tapping a stall, restaurant or store shows its flow (sales history) and a front
view camera of it. `docs/game-flow.md` v4: section 2 (the loop), 3 (the market session: stocking, prices, queues,
serving, restocking, the live view and front camera, ending early or sold out), 4 (special requests now come from
regulars and rarer customers during the session), 6 (the market report), tutorial starts at the farm, phases in 18.
The farm has no time limit; one market opening = one market day. (Owner, written by Claude in chat.)

## D103 — Phase 2 of game flow v4: the market session, as built (8 Dec)
- **Open market / End market:** a sign at the bottom left with a ring that empties as the 24 minutes run.
  - `MarketRules.open_market` and `close_market` are requests; `GameState.market_open_at` is saved, so an open market
    stays open over a reload.
  - One market opening is one market day: `market_days` counts them, and the report's day number follows it. Older
    saves count their days from their records.
  - **End market** asks once ("Press again to end") while goods are left, and goes straight through when sold out.
  - The people in line are served first. Then everyone goes home, the report is shown, and the player is back at
    the farm.
- **Sold out** (game-flow 3.4) means every shelf is empty and the storehouse holds nothing the open places sell. A
  chime and a toast suggest ending; the sign glows.
- **The session's clock drives the day** at both places: `MarketRules.session_hour` uses keyframes of
  [real minute, hour]:
  - morning 7:30 at opening;
  - ōmagatoki at about minute 14;
  - night (spirits) from about minute 15 to minute 22;
  - dawn at minute 24.

  While closed, both places rest at a quiet 10:00 (the farm has no time limit). The light is set through
  `LookDev.preview_hour`. Photo mode still sets its own light.
- **Customers only while open.** Away sales count only the time the market was open while the game was closed.
- **Queues** (game-flow 3.2) at every place that sells the player's goods (`MarketVisitors`):
  - Customers line up 0.9 m apart on the path in front of the counter, at most 6 to a line. If a line is full, they
    go elsewhere.
  - The first in line is served by the place's sellers on their own. Pace: 6 s a customer for one level-1 seller,
    faster with more and better sellers.
  - Without a seller (stage 1), the player serves by clicking a waiting customer or with **Serve the next** in the
    stall window.
  - A served customer picks 1–2 goods whose price suits them, pays, and goes on.
  - Patience is 30–45 s, plus 6 s per tier. Out of patience, or when the shelf runs empty, a customer walks away with
    a sad face. Walk-aways are counted for the report.
  - A marker over a stall shows how many wait once a line forms.
- **Prices per good** (game-flow 3.1): lower (×0.8, always bought), suggested, or higher (×1.3, bought 70% of the
  time). `set_price {item, setting}`. Old per-store settings are dropped on load.
- **The stall window** replaces the stall's bubble. Its Stock tab shows:
  - shelf used / room, and how many wait;
  - Serve the next, Restock all, and Upgrade;
  - one row per good it sells: on the shelf and in the storehouse, its price with − and +, and Stock.

  Phase 3 adds the Sales, Queue, Staff and Front view tabs here.
- **Special requests** now come only from regulars (residents) and rarer customers (Rare and above), as in v4
  section 4.
- **When the market ends,** orders still waiting are let go without losing a heart. Wages are paid for the time
  open (a full day's wage for 24 minutes).
- **Captures and older demos** run with `GameState.market_always_open`, so they behave as before.
- More customers come during a session: one every 2–4.5 s, up to 5 + residents at once. Strolling townsfolk step out
  of their stroll to come shopping (they were using up every face before).
- **The tutorial** now starts at the farm (v4 section 0) with an Open market step. Its full v4 version, with the
  stock, live-view and End market steps, comes with phase 0.

Screenshots: `docs/screenshots/market_session/`.

## D104 — Phase 3 of game flow v4: a building's live view and the front view (8 Dec)
- **Clicking a stall, store or restaurant** opens its live view, a window with five tabs (game-flow 3.3):
  - **Sales:** this market day's totals here (sold, coins, kitsunebi, best seller), then each sale, newest first:
    the session's hour, the customer's portrait framed in their tier's colour, their name, the good, and the price.
  - **Stock:** as built in phase 2 (D103).
  - **Queue:** how many wait, the average wait, who walked away; each person in line with a patience bar ("in line"
    or "at the counter"); Serve the next when there is no seller.
  - **Staff:** the sellers working here, with portrait, level and mood (cheerful, or busy when more than 3 wait), and
    how many customers a minute they serve together. With no seller: how serving works, and Open Staff.
  - **Front view:** a short note and **Watch from the front**.

  The window opens on Sales while the market is open and on Stock while it is closed.
- **The sales log** is kept by the rules: every `sell` writes {place, session second, who, tier, good, paid,
  kitsunebi?} to `today.sales`, keeping the last 300. `MarketRules.sales_at(place)` reads it. The report (phase 4)
  will use it too.
- **Queue stats** are kept on today's record: `wait_sum`, `served_at` and `walked_at` per place.
- **The front view** (`FrontView`):
  - The market's own camera glides down to eye level in front of the place: 7 m out and 4.6 m to the side, so the
    line is seen at an angle. The interface, the place switch and the markers step away.
  - A small bar shows the place's name, how many wait, what it sold this market day (count and coins), and the last
    sale.
  - Buttons: Turn (also Q/E or the arrow keys), Serve the next (only without a seller), Photo (saved like photo
    mode's), and Back (Esc), which glides the camera back up.
  - It borrows the market camera (its rig is paused) instead of creating a second one.
- **Photo mode** gets **Front views**: each press puts the free camera low in front of the next place
  (`MarketCamera.look_from_front`).
- **Fixed:** a front view opened while the last one was still gliding back used to keep a reference to the freed
  one, and Godot crashed (signal 11) on its next call. Now the old one finishes at once, and the reference is
  cleared when a view closes.
- **Shopping tuned for sessions:** fewer bench breaks (20%), more second purchases (45%, at stocked places), shorter
  walks home, and up to 7 + residents customers at once.

Screenshots: `docs/screenshots/live_view/`.

## D105 — Phase 4 of game flow v4: the market report (8 Dec)
- **When it shows:** each time a market session ends, whether at 24 minutes or early. It is the same scroll as
  before, rebuilt as v4 section 6 describes, two columns wide.
- **Layout:**
  - The title "Market day N report · 市の報告", and how long the market was open.
  - Income and spending **since the last report**. Purchases made at the farm between markets land on the next
    report. The labels are "Queue sales" and "Special requests".
  - The profit of the market day, against the last market.
  - **The highlight:** the busiest place at its busiest moment, seen from the front, with "The busiest moment:
    <place>, <n> in line at <time>".
  - **By place:** each place's sales and coins (the best one starred), when it sold out, and how many walked away.
  - Customers served by tier (a customer who buys two goods counts once), walk-aways, special requests delivered
    and run out, hearts, the best seller, the best place, new Book pages, harvests, and atmosphere as 0–5 stars
    (1 star per 20).
  - **The next market:** the weather now, the moon, a fair, the next special, the merchant ship (once the sea is
    open), and a new face's Book hint.
  - Every seventh market day, **the last seven markets** chart.
  - A long report on a small screen is scaled down to fit.
- **The highlight picture:**
  - While the market is open, `GamePlay._watch_lines` notes each place's longest line. When a line beats its own
    record (2 or more waiting), `FrontView.capture` renders the front view once in a small second viewport on the
    same world. The player's camera never moves.
  - It captures only while the market is on screen, at most once every 5 s.
  - The report uses the best place's picture, or else the busiest place that has one.
  - Pictures are kept in memory only, so a report after a reload has none.
- **The data:** the rules write `today.sold_out_at` (the session second each place's shelf ran empty) beside the
  sales log (D104). `DayRecord.by_place`, `best_place` and `served_by_tier` read them.
- **The moon** follows the market days: an eight-day round, full on the fifth (`MarketRules.moon_phase`,
  `full_moon`). Customers marked "full moon only" (Usagi, the moon rabbit) now wait for it. Nothing enforced that
  condition before.
- **No tides yet:** the game has no tide system, so the forecast leaves tides out. Weather is the current hour's
  (it is drawn by the real hour).

Screenshots: `docs/screenshots/market_report/`.

## D106 — The cozy world pass, and the v4 tutorial (8–9 Dec, while the owner slept)
The owner: "the stalls and buildings don't look good: all have roofs that are not open, so open them with details
inside visible, cute, cozy… the crops need a stage of growing each with its art… make every detail cozy like Hibi
Town… more animation for customers buying… improve the action buttons and pop-ups so they make sense (no need to
close after every action)… make your own decisions." What was done:
- **Crops grow in their own art** (`tools/blender/crop_stages.py`): every crop has three stages laid on the field's
  ridges.
  - 1: sprouts.
  - 2: the young plant, with its own leaves.
  - 3: ripe, showing what it gives (white daikon shoulders, round cabbages, golden rice and wheat with nodding ears,
    red strawberries, kabocha on their vines, tea with a bright flush…).
  - Rice in the paddies has its own clumps.
  - Each model is joined by material, a few meshes per field. A new stage pops up.
  - The plot's watering can and hoe props are hidden: from above they read as clutter on every field.
- **Roofs open** (`RoofReveal`): when the camera is close (zoom under 0.5), the roofs of the buildings within 15 m of
  the view's middle lift up and fold away like a doll's house lid, along with upper floors and balconies. That shows
  the counters, shelves, goods and people inside; zoomed out, they come back down.
  - It works by part names (Roof*, Hisashi*, Gable*, Chimney*, Upper*, Balcony*…).
  - Landmarks keep their roofs, because they are solid inside: the hall, temples, gates, pagoda, bridges, shrines,
    the farmhouse and the kura.
  - Roofs stay on in the front view.
- **Stalls show their stock** (`StockDisplay`): the goods modelled on a stall (cabbages, carrots, dango, fish, tofu,
  cups…) show the share of the shelf that is full. An empty shelf gives an empty stall, and restocked goods pop back.
- **Buying is cute:** the served customer hops, smiles and a "♪" floats up; they carry a little paper bag off.
  Someone who gives up waiting looks worried.
- **Pop-ups decide by situation:** a bubble stays open after an action, refreshes, and closes by itself only when
  nothing more can be done there. Actions that hand a tool to sweep with (seeds, the sickle, fertilizer, saplings)
  or go elsewhere (the farm store) still close it, and so does crafting once the queue is full.
- **The countryside's life on the farm** (`tools/blender/farm_props.py`): a scarecrow among the fields, a hazakake
  rice rack hung with golden sheaves by the paddies, a roadside hokora with a red torii and two foxes, firewood under
  a little roof, and cosmos along the lanes. They are appended after the fields, so saved plots keep their indices.
- **Lantern strings over the market's streets** while it is open (`LanternStrings`): red and white chōchin on
  sagging cords, lit at dusk and night, up when the market opens and down when it closes.
- **The v4 tutorial** (game-flow section 0), 11 steps:
  - grow daikon, make mochi, go to the market, build the vegetable stall;
  - stock it, Open market, serve the first in line;
  - look closer (sales, front view);
  - Grandma Fumi's special request, with a level up and a lantern as gifts;
  - End market and the report, then back at the farm.

  Fumi asks for mochi, not daikon, because stocking puts all the daikon on the shelf. If the market is ended early,
  the tutorial asks to open it again. `TutorialDemo` plays it through.
- Not done, honestly:
  - The town's civic buildings have no modelled interiors (they keep their roofs).
  - No new character art.
  - No full repaint of every model in an Oboro-like hand-painted style: a much bigger art job than one night. Its
    first steps are the props, crops and lanterns above.

Screenshots: `docs/screenshots/cozy_world/`, `docs/screenshots/tutorial_v4/`.

## D107 — The rest of the v4 session: restaurant seats, today's likely visitors, build mode stands still (9 Dec)
- **Restaurants** (game-flow 3.2): the dango café, the sushi bar and the tea house.
  - Customers line up "waiting for a free seat". The first in line takes a free seat beside the front: 2 + the
    place's level seats, in two little rows, facing it.
  - They sit and eat for 6–10 s, then pay and smile, and the seat frees. Nobody serves at a counter, so the Serve
    buttons are hidden there, and clicking someone in that line says so.
  - When the market ends, those still in line get a quick bite to go and pay.
  - Their waits count on the Queue tab like any line.
- **Today's likely visitors** (game-flow 3.1, the preview): under the closed market's sign, "Likely today" shows the
  three most likely day customers and one night spirit.
  - They are weighted by the real visit rules (decorations' draw, the moon, visit limits), with rarer ones favoured
    as the news.
  - Each is framed in their tier's colour; customers not met yet show as silhouettes ("Someone new…").
- **Build mode stands everyone still** (game-flow 3.2: "build mode pauses customers"): while the builder is open,
  customers stop where they are and no one new comes. They walk on when it closes. That is simpler than pausing only
  those near the edit, and nothing walks through a change.

Screenshots: `docs/screenshots/session_extras/`.

## D108 — Ambient life: butterflies, fireflies, steam (9 Dec)
- **The world feels lived in** (`AmbientLife`, one per place, around where the camera looks, like the weather):
  - **Butterflies** by day: pale yellow, white and pink, drifting on the breeze. 26 at the farm, 6 at the market.
  - **Fireflies** at night: green dots blinking low over the grass.
  - **Steam** rising from the stalls, stores and restaurants that cook (sweets, tea, tofu, fish) while the market
    is open.
- A look only. Off with reduced motion.

Screenshots: `docs/screenshots/cozy_world/` (`c02_crops_close_butterflies`, `c05b_market_steam`,
`c08b_market_night_fireflies`).

## D109 — Stall charm, eating at the seats, and nobody in town twice (9 Dec)
- **Every stall, store and restaurant gets a little charm** (`StallDressing`):
  - two paper lanterns on short posts at its front corners, lit at dusk and night;
  - a wooden A-frame menu board by the path, showing the picture of what it sells right now (its first good on the
    shelf), or a dark closed mark when the shelf is empty.
- **Eating at a restaurant seat:** a red lacquer bowl in hand that goes up to the mouth and down, a happy face, and
  two little notes over the meal.
- **Fixed:** the same customer could be in town twice at once. The residents' shortcut in `pick_profile` didn't check
  who was already shopping; now nobody comes twice.

Screenshot: `docs/screenshots/session_extras/e02b_eating_lanterns_menu_boards.png`.

## D110 — A QA pass, and fewer draw calls (9 Dec)
- **Regression:** every v4 demo (tutorial, market day, live view, report, session extras, cozy world) runs to the end
  with no script errors or crashes. 229 tests pass; the old character triangle-budget test still fails.
- **Draw calls halved** (`MeshMerge`): placed models join their static parts into one mesh per material.
  - The roof is joined separately, so it still lifts away as one.
  - Kept apart: a stall's goods, a field's crop cards and props, nested moving groups (the water wheel) and
    camera-facing cards.
  - The farm went from about 2,300 to 1,300 draw calls; the market from 3,460 to 1,450 (3,660 to 1,620 at night).
- **The frame rate in the demos stayed near 30 fps** (Mac M4, 1600×900, editor binary). With draw calls halved, the
  limit is elsewhere. It may be the demo window running unfocused (macOS slows background windows), or the GPU side
  (shadows, grass, the toon shader).
- **Next, if needed:** measure in the focused game, then look at shadow distance, the grass MultiMesh density, and
  a lower particle count.

## D111 — Roofs always on: open-front building redesign in the quality of Oboro no Ichi; stall setup with goods and quantities (9 Dec)
The owner: the roof-lifting when zooming in (D106 RoofReveal) is not what they meant; they want a redesign like Oboro
no Ichi's buildings (shared a wallpaper of its night market). Decision: remove RoofReveal; roofs are always on;
buildings are redesigned with **open fronts, deep eaves, goods on front shelves and porches, glowing shoji, lantern
light, dense cobbled lanes and lush greenery**, with a rendering upgrade toward soft stylized-realistic light (GI,
SSAO, bloom, tilt-shift DOF). Oboro no Ichi is the quality and feel target only: we design our own buildings (D24).
Also: before and during a market, each stall/store/restaurant has a setup card to choose **which goods** and **how
many of each** to sell, with prices, capacity by level, reserved stock and shortcuts. `docs/art-bible.md` "Buildings
and the look of the market", `docs/game-flow.md` 3.1. (Owner, written by Claude in chat.)

## D112 — Open-front stalls (vegetable, sweets, tea lv1–4) and the lighting upgrade (9 Dec)
Built from D111.
- **RoofReveal is gone:** roofs always stay on. MeshMerge no longer keeps roofs apart, and the front view no longer
  switches it off.
- **Twelve new models** (`tools/blender/open_shops.py`): the vegetable, sweets and tea shops at levels 1–4.
  - lv1 is a yatai: a cart with its own little roof (shingle, slate tile or thatch), a tray of goods tipped toward the
    street, and a lit andon on the counter.
  - lv2 is an open stall under a deep roof, with the counter at the front edge and a rack of goods out on the street.
  - lv3 is a shop with a wide open front: a three-step display tipped toward the street, lit paper panels and shelves
    at the back, and a porch.
  - lv4 is a two-storey machiya: a curved pent roof (hisashi), a lit upper floor with a balcony, and lanterns along
    the hisashi.
  - The roofs are curved: lofted slopes that sag (sori) and lift at the corners, kawara tile rows with round ends,
    stacked ridges with end tiles, barge boards, rafters and a warm soffit under the front eave. Teal-blue and slate
    for tile; wood shingle and thatch for the small ones.
  - Every model fits its 4 × 4 m footprint, so shops can stand eave to eave like a real shopping street.
- **Measured from the real market camera (40–55° down):**
  - The first build had deep, low eaves that hid the goods.
  - The front eaves now sit at about 2.35 m and end at the porch's front edge, and the displays sit at the very front.
    Goods 0.5–1 m high are visible up to about 1.5 m behind the eave.
- **Goods are chunky piles**, each joined into one object named for its kind. StockDisplay still empties the shelves
  pile by pile.
- **Old stall dressing:** its lantern posts step aside when a model already has three or more lit parts. The menu
  board stays.
- **Emblem signs** (D88) are smaller over the new roofs: scale 1.0–1.4, was 1.1–1.9.
- **The lighting upgrade** (`RichLight` on every place, `DayLighting.rich`):
  - Screen-space indirect light, as bounce light (SSIL rather than SDFGI: cheaper, and enough at this camera).
  - Deeper SSAO.
  - A wider screen-blend bloom that grows at dusk and night.
  - A night grade: teal ambient light, a dimmer moon, and stronger lantern lights.
  - A pool of 14 lantern lights moved to the lit parts nearest the camera. Placed models register their lit parts in
    `PlaceBase.glow_points`.
  - Tilt-shift depth of field that follows the camera's distance.
  - `RichLight.enabled = false` gives the old look, for comparisons.
- **Frame rate** at night on the Mac, focused window: about 60–90 fps with the old light and 60–68 fps with the
  upgrade (1,400 draw calls). The Windows PC check from the art bible is still to do.

Screenshots: `docs/screenshots/open_front/` (levels, close-ups) and `docs/screenshots/open_front/compare/` (night and
day, before and after the lighting).

## D113 — The stall setup card (9 Dec)
Built from D111 and game-flow 3.1. The live view's Stock tab is now **Setup**: the place's setup card.
- **Goods:** what the place sells this market, from what its type sells and the storehouse holds. A restaurant's
  card calls them dishes on the menu.
- **Quantity:** − / + / Max for each good, up to the room and to what there is. The step is a tenth of the room per
  good. There is no slider, because the window rebuilds itself while open and would break a drag.
- **Price:** − / + as before (lower, suggested, higher).
- **Order:** ▲ / ▼. The first good sells first: 70% of customers take goods in the card's order, the rest at random.
- **Room by level** (`MarketRules.SHELF_ROOM` / `MENU_ROOM`, tunable):
  - stalls and stores: lv1 3 goods × 10, lv2 4 × 20, lv3 5 × 30, lv4 6 × 40;
  - restaurants: lv1 2 dishes × 8 portions, lv2 3 × 14, lv3 4 × 22, lv4 5 × 30.
  - `GameState.store_capacity` follows the stall table.
- **Reserved:** the `setup_stall` request moves goods between the storehouse and the shelf to match the card. It
  works before the market and while it runs.
- **Back after the market:** at the close, everything unsold goes back to the storehouse (the result's `returned`).
  The setups are kept in `last_setups`.
- **Head of the card:** goods used / room, the income if everything sells, and how long the stock may last. That
  uses today's pace at this place after 3 sales, otherwise a guess of 2.5 a minute; it says "lasts the whole market"
  when it will.
- **Shortcuts:** Same as last market, Fill from storehouse (the goods already out first, then the most plentiful),
  and Clear.
- **Sellers:** they restock only while the market is open, and only what the card asks for, up to its quantity. At
  the open they put their places' setups out at once.
- **Open market with nothing put out:** if no shelf has goods and no seller has a setup, the market doesn't open. A
  toast says why and the first stall's setup card opens.
- **Sold out:** the existing signs and the End market suggestion stay as they were (D102/D109).
- `GameState.setups` and `last_setups` are saved. 23 new strings are translated into the 10 languages.

Screenshots: `docs/screenshots/open_front/setup_card/`.

## D114 — A simpler setup card, no Japanese outside Japanese, no camera blur (9 Dec)
The owner: "the stall modal looks too complicated"; "I don't want Japanese text in the game when Japanese isn't the
chosen language"; "I don't like the focus and blurry camera either".
- **The setup card, simpler:**
  - One row for each place on the shelf: its number, picture and name, − count +, and the price as one chip.
  - The number moves a good to the front; tapping the chip cycles the price (suggested → dearer → cheaper).
  - Empty places show as "Empty place". The storehouse's goods are small pictures; one tap puts them out.
  - One line on top: shelf used, income, how long it lasts, and Fill shelf. "Same as last market" shows only when
    the shelf is empty.
  - Gone: the ▲▼ buttons, Max, Clear (lower a good to 0 instead), and Serve the next (it's on the Queue tab). The
    upgrade is a quiet line at the bottom with what the next level holds.
- **No Japanese outside Japanese** (`Money.t`): amounts are written "%d銭" / "%d狐火" in the code and become
  "coins" / "kitsunebi" in every other language. The other Japanese text now shows in Japanese only:
  - the Farm/Market switch's 畑 and 市;
  - the report's 市の報告;
  - the title's ひびの市;
  - rarity badges (the tier's name instead);
  - shop-sign kanji (the picture alone, or the shop's name when there's no picture).
  - Also fixed: a story line's "(市)", plus "만 銭" and "一万銭" in the Korean and Chinese files. Language names
    (日本語, 简体中文) stay as they are.
- **The tilt-shift depth of field is removed:** the whole view stays sharp.

Screenshots: `docs/screenshots/open_front/setup_card/` (before/after in `compare/`).

## D115 — The soft style: art direction changed, a test street first (9 Dec)
The owner shared a screenshot of Oboro no Ichi's night market: "all art needs to be redrawn following this art style,
the farm too". They confirmed it replaces the "match Hibi Town" rule (CLAUDE.md and the art bible are updated). It is
the quality and feel target only; the designs stay our own (D24).
- **Materials** (`src/world/toon/soft.gdshader`): Godot's own soft light (Burley diffuse, a little specular, real
  shadows, SSAO and SSIL) on every solid surface of the world.
  - Each material family lays a detail map and a normal map over its painted colour: roof tile courses, wood grain,
    plaster mottling, cobbles, straw fibres, paper and a plain fallback. They're projected from three sides in the
    model's own space, with darker dust at the foot of each surface.
  - The textures are made by `tools/textures/world_detail.py`, into `assets/textures/detail/`.
  - `ToonMaterials` picks the family from the material's name. Characters, leaf cards, plants and item icons keep
    the toon look for now.
- **Ground** (`ground.gdshader`, `soft`): deep olive grass, darker stone with mossy joints and rounded stones, and
  sand only at the water's edge. Grass tufts are deeper too.
- **Light:**
  - Filmic tonemapping.
  - The night is darker and greener: teal ambient, a green-teal moon.
  - Lantern lights and the pool are stronger, and shoji glow more.
- **Shop signs:** shops with their own hanging sign (the open-front models) no longer get the big sign on poles over
  the roof (D88) in the soft style.
- **Test street** (`--soft-street-demo=<dir> --new-game [--toon-world]`): a stone street with seven open-front shops
  facing it, trees, bamboo, shrubs and flowers behind, lanterns. Day and night, wide and close, before and after.
  It runs at 60 fps on the Mac.
- **Still to do:** the trees and plants (still toon cards), moss and vines on roofs, the other shop types, the farm,
  and then characters (their own decision).

## D116 — Soft style, round 2: plants, roof greenery, the forest, the grass (9 Dec)
- **Leaf cards** (`tools/paint/leaf_cards.py --soft`): `leafclump_a_soft` (700 small leaves in a ragged clump, shade
  deep inside, no dark outlines), `blossomclump_a_soft` (small five-petal flowers over leaves) and `bamboo_a_soft`
  (sprays of long narrow leaves). In the soft style, a card's `<name>_soft.png` replaces it when there is one.
- **Plants' light:** cards, crown bodies and mounds get wrapped soft light, no rim, and a deeper, less saturated
  grade. The mossy mounds under trees are graded deepest, so they stop reading as bright cartoon lumps.
- **Roof greenery** (`open_shops.py`): ferns and grass growing on the old tiles along the ridge and low on the slope,
  and ivy trailing from an eave corner, all as leaf cards. A first try with flat moss blobs read as green pancakes
  and was dropped.
- **Hill forest** (`forest.gdshader`, `soft`): crowns broken into leafy clumps by noise, deeper greens, wrapped
  light. The faceted low-poly look is gone.
- **Grass:** in the soft style, the ground grass is deeper olive with clover patches and tiny white, yellow and pink
  wild flowers. The grass tufts are deeper too.
- **Day grade:** exposure 1.0 and a little more saturation in the soft style (the first pass looked washed out).

Screenshots: `docs/screenshots/soft_style/plants/`; before/after in `compare/` (plants_*, market_night,
farm_fields).

## D117 — Hanging shop signs; the ground, water, banks, flowers and grass in the soft style (9 Dec)
The owner: "remove the banner on top, just a banner like a real ancient Japanese store; the ground, water, river,
bridge, flowers, grasses also need to be redrawn to match the reference."
- **Shop signs:** the sign on posts above the roof (D88) is now a kakekanban. It's a board with its picture (kanji
  only in Japanese) under a little roof, hanging on two cords from under the front eave, to one side of the way in,
  at about half the old size. Shops with their own hanging sign (the open-front models) get none. The stall markers
  now sit above the building's real height.
- **Water** (`water.gdshader`, `soft`): deep green-teal by depth with soft fades instead of bands, and real ripples (a
  moving normal). Sharp glints of lantern and sun light on the ripples, the sky mirrored at grazing angles, only a
  thin soft edge at the shore (no painted foam rings), less see-through. At night it settles to a deep green-black.
- **Banks** (`LookDev._build_shore`): clumps of tall reeds along every waterline and mossy stones half in the
  water. They are MultiMeshes, about 2,600 reeds and 500 stones.
- **Paths:** every kind has a soft version. Gravel is small stones packed in dark earth, slabs are worn with mossy
  joints, and packed earth has a scatter of pebbles (stone and cobbles were done in D115).
- **Grass and flowers:**
  - `grass_tuft_soft`: about 70 thin blades, dark at the foot and sunlit at the tips. It's used for the field grass
    and the reeds.
  - `hydrangea_a/b_soft` and `azalea_a_soft`: small leaves under heads of tiny florets. All are made by
    `tools/paint/leaf_cards.py --soft`.
- **Bridge:** it picks up the soft materials (wood grain, real light) with no model change.

Screenshots: `docs/screenshots/soft_style/ground_water/`.

## D118 — Soft style, the farm and the hill forest (9 Dec)
- **The farm's countryside** (`tools/data/farm_base_layout.py` `greenery()`): about 100 trees, bamboo, shrubs
  (azalea, hydrangea, hedge), cosmos, flower beds and rocks, in clumps.
  - Dense round the farm's edges, lighter between its parts. Never on a field, a path, the stream, a pen, the
    orchard or a building.
  - They're appended after every older piece, so saved field indices don't change. All are decorations.
- **The hill forest** (`forest_soft.gdshader`, `WorldForest.conifer_cards` / `broadleaf_cards`): in the soft style
  each tree is a trunk with a crown of leaf cards.
  - Firs are four tiers of needle cards tipped down and out like branches; broadleaves are 16 leaf-mass cards facing
    out round a ball.
  - Each tree keeps its own green, lighter toward the top, under a wrapped soft light. The same MultiMeshes are used,
    and the farm still runs at 60 fps.
- **Still water** (`ToonMaterials` family `water`): paddy and basin water are deep, glossy green-teal instead of
  pale panes.
- **Rock faces** (`ground.gdshader`, soft): layered dark stone with seams along the strata, cracks, and moss where the
  face leans back.
- **Tuning:** the soft grass is darker, the tufts deeper, thatch and straw less glaring, and the reeds come in
  sparser clumps (1,200 at most).
- `--soft-farm-demo=<dir> --new-game [--toon-world]` takes the farm on a summer day: wide, fields, the farmhouse
  yard, the stream and bridges, the hills.

Screenshots: `docs/screenshots/soft_style/farm/`; before/after in `compare/`. The "before" pictures already include
the new greenery: they compare the look, not the layout.

## D119 — Bridges cross the water; aged layered thatch (9 Dec)
The owner: "why does no bridge cross the river?"
- **The cause:** the bridge models are long along their X axis, but a bridge piece's footprint is long along the
  grid's Z (2 × 4 or 2 × 5 cells, its ends on the banks). Every placed bridge, the old bridge of a new game included,
  was drawn a quarter turn off its footprint, along the water.
  - The fix: `MarketWorld.model_yaw(d, turn)` turns a bridge's model a quarter more, both placed and as the build
    ghost.
  - The farm's stone bridge was placed at yaw 90; it's now 0, across the stream. Grass no longer grows on the farm's
    bridges.
  - The town layout's own bridges (`market_town.py`) were already right.
- **Thatch** (`world_objects.straw_roof`, used by the farmhouse, the farm workshops, the thatched stalls and the dango
  shop):
  - six lapping courses of straw in three tones;
  - a thick, darker cut edge at the eave;
  - a mossy ridge with ferns and grass seeded on it.
  - In the soft style straw is graded to an aged grey-brown.
  - Rebuilt: the farmhouse, all 24 workshop models, the 36 stall models and the dango shop.

Screenshots: `docs/screenshots/soft_style/bridges_thatch/`.

## D120 — A lighter game: about 3.5x fewer triangles (9 Dec)
The owner: "reduce the art ratio, it is too heavy now, reduce ~3x." Measured with the soft demos' frame logs (they
now print draw calls, triangles and video memory):
| View | Before | After |
| --- | --- | --- |
| Farm, whole | 2,649 k triangles, 1,132 draw calls | 762 k, 1,052 |
| Market test street at night | 3,349 k triangles, 2,401 draw calls | 924 k, 1,598 |

What changed:
- **Hill forest:** 40% as many trees, each 30% larger. Firs have 3 tiers of 5/5/4 needle cards, broadleaves 10
  larger leaf cards (was 16). The far trees cast no shadow.
- **Sun shadows:** two cascades instead of four, out to 45 m (was 60), with the medium soft filter.
- **Screen-space light:** SSIL and SSAO run at half resolution, low quality. The lantern pool is 8 lights (was 14).
- **Grass and banks:**
  - grass tufts at 70% on the farm, and 9,000 in the market (was 15,000);
  - reeds at most 500, bank stones 150.
- **Farm greenery:** lighter, and the cosmos patches (2,800 triangles each) are swapped for bushes.
- **Shops** (`open_shops.py`): curved roofs have fewer loft rows and tile ribs. Goods piles are fewer, chunkier
  pieces (heaps 4, cabbages 3, carrots 4, daikon 3), and baskets have 8 sides. That's 15–25% fewer triangles per
  shop.

The frame rate couldn't be compared fairly: the owner was running the game from the editor during the measurements.
The large white discs in the night street pictures are the winter snowfall (the real date), present before and
after.

## D121 — The farmhouse's layered roofs and veranda; no weather in front of the lens (9 Dec)
- **Farmhouse** (`world_objects.farm_farmhouse`), like a real kominka:
  - the thatch is raised over a dark board band;
  - a tiled skirt roof (hisashi) runs over the veranda on a row of posts, with three white paper lanterns under it;
  - the veranda carries baskets of daikon, cabbage and sweet potato, straw bundles, potted shrubs at its ends, and
    geta by the step.
  - It's now 14,300 triangles (was 9,800).
- **Weather:** snowflakes, raindrops, petals and leaves fade out within 4–9 m of the camera. Snowflakes are half
  the size. In the soft-style pictures, flakes passing right in front of the lens had shown as big white discs.

Screenshots: `docs/screenshots/soft_style/farmhouse/` (before, after).

## D122 — The storehouse and the farm workshops in the layered style (9 Dec)
- **Kura** (`farm_kura_storehouse`):
  - namako walls, with white grout in a diamond lattice over the dark base tiles;
  - a little tiled roof over the door on brackets;
  - a white crest on each gable (a plain mark, no text);
  - two barrels by the door.
- **Workshops** (`workshop_life`, for all 8 kinds at all 3 levels):
  - paper lanterns at the front corners from level 2 (red at level 3);
  - a warm-lit back wall at level 3, which reads at night;
  - sacks and a stack of firewood at one side, a potted shrub at the other, a straw mat at the way in.
  - About 8,000 triangles at level 3.
- The soft farm demo now also shoots the workshop row (after their upgrade light) and the storehouse.

Screenshots: `docs/screenshots/soft_style/kura_workshops/`.

## D123 — The farm mirrors Hibi Town's core; factories first (9 Dec)
The owner:
- "All the factories in the farm need to be open, with their own iconic design like Hibi Town; fix their modal to be
  clear like Hibi Town."
- "The farm needs a fish pond; remove fishing in the river."
- "The upgrade and function of all factories like Hibi Town; trees can be planted anywhere. Mirror the whole farm
  core and game flow of Hibi Town."
- "The market is just a place to sell goods to get money."

Choices (the owner, by question):
- **The market:** it keeps its stalls and customers buying from them. The farm features move to match Hibi Town.
- **The UI:** the first answer was Hibi Town's cream-and-wood UI. On seeing it the owner said to keep the
  lantern-night theme, so it was reverted. "Clear like Hibi Town" means clear layouts and roles, not its colours.
- **Order:** factories, then the fish pond, then trees anywhere, then the market.

**Factories, rules and window (this part):**
- **Upgrades** (`MarketRules.FACTORY_STEPS`), like Hibi Town's feed mill and bakery:
  - A factory starts at step 1 with 3 queue places. Seven upgrades add one place each (up to 10) and make recipes
    10–50% faster.
  - Each upgrade has a coin price (scaled by factory) and a player level: 400 coins at level 3, up to 11,000 at
    level 15.
  - A new look comes at steps 3 and 6 (look levels 2 and 3).
  - `upgrade_factory` request; `GameState.factory_steps`. Old saves map look level 1/2/3 to step 1/3/6.
- **Queue rules:** a craft uses the factory's own step, not a level sent by the game. Collect takes every finished
  job.
- **The factory window** (`open_workshop`, Hibi Town's RanchWindow, in our lantern-night theme). It stays open while
  you work.
  - **Make:** the queue size and speed, then Collect all (n). The queue shows as places (each job's picture with
    Ready, its timer or Waiting; free places empty). Each recipe is a row: picture, name, time, what it needs as
    have / need (green or red), and Make. Make is disabled with its reason: level, queue full, or what's still
    needed.
  - **Upgrade:** the current step, queue and speed; the next upgrade with its price (disabled with its reason); the
    whole ladder, done steps ticked.
- Tests: `test_workshop_queue` (3 places as built, one more after an upgrade) and
  `test_factory_upgrades_like_hibi_town` (the level, then the price, the looks at steps 3 and 6, seven upgrades, the
  old-save migration).

Screenshots: `docs/screenshots/factories/`.

**Factory designs (D123, part 2, redone).** The owner: "they don't all need to look like a house; they can be
outdoor. Check Hibi Town's farm and mirror it." In Hibi Town each building's shape is its product: a windmill on the
feed mill, a loaf for the bakery's roof, a pier for the fish pond. Ours follow that, with three looks each that
grow (`FACTORY_BUILDERS` in `tools/blender/world_objects.py`):

| Factory | Kind | Look, levels 1 → 3 |
| --- | --- | --- |
| Sweets kitchen | house | A wagashi house with a **giant dango skewer** on its ridge (its "loaf roof"): a straw shed, then a plank house, then a plaster house with a sakura-pink tiled roof. A steamer tower and a mochi usu beside it. |
| Feed mill | house | A mill hut with a **water wheel** on its side over a water race (its "windmill"); the wheel grows each level. Millstones and sacks inside. |
| Tea roaster | outdoor | A terrace: a roasting stove under a cloth, then a board pavilion, then a thatched one. Drying racks and clipped tea bushes behind. |
| Tofu press | outdoor | A lever press with a stone weight, soaking tubs and a tofu tank; a well from level 2, roofed at 3. |
| Grill | outdoor | A robata hearth with fish on skewers over the coals, a red lantern and a bench; an awning at 2, a chimney at 3. |
| Sushi bench | outdoor | A cypress counter under a red parasol, then a red cloth roof; an ice box, stools, and koi banners from level 2. |
| Noodle stall | outdoor | A yatai cart with its own roof and pot, plus a rack of drying noodles per level and a bench. |
| Smokehouse | outdoor | A smoke tower that grows each level (on a stone base at 3), with fish hung on poles before it and a log stack. |

Outdoor factories stand on a packed-earth yard: edged with stones from level 2, with a lantern post at level 3.

## D124 — Softer, cuter, chunkier factories (9 Dec)
The owner: "make the factories softer and cuter, like the Oboro reference", then "still odd, like sticks; thicker and
cuter".
- Every factory part is built inside `softened()` (`tools/blender/world_objects.py`):
  - Boxes and cylinders are rounded like pillows.
  - `plump()` thickens every long thin part (posts, beams, legs, poles) to at least 0.17 m.
  - Skewers, noodles, ropes, spokes and the like stay fine.
- The tea pavilion has a round straw-hat roof (`thatch_hat`). The smokehouse is a round clay kiln with rope bands
  and a straw hat. Outdoor yards are soft-edged earth patches.
- `greenery()`: grass, ferns, hydrangea, azalea and flowers, plus plump leafy bushes, round each factory's back and
  sides; more at each level.
  - Bushes use the green `leaves_a` / `leaves_b` cards; `leafclump_a` is a grey card meant for tinting.
  - Cards are named without `_soft`, because the game swaps in the soft paintings itself.
- In-game check: `--soft-farm-demo=<dir> --factories` shoots each factory at levels 1 and 3.

## D125 — Lanterns light their ground at every zoom (9 Dec)
The owner: "the light should always be on, not just when zoomed in". Real lights followed only the 8 glowing parts
nearest the camera, within 28 m, so zoomed out the lanterns glowed but lit nothing.
- `RichLight` now keeps 12 real lights, and their reach grows to 3× (84 m) as the camera pulls back.
- Every glowing part also lays a soft warm disc on the ground beneath it at night (`ground_glow.gdshader`, one
  MultiMesh of up to 600, additive, no shadows). The disc brightens with the night.
- The points are merged again only when the lanterns change.
- Screenshot: `docs/screenshots/lights/night_wide_lit.png`.

## D126 — Trees: leaves held by their branches (9 Dec)
The owner: "the tree leaves need to be more realistic, with a link between leaves and branches; right now everything
looks separate".
- `soft_trees.py`: `trunk()` remembers its curve. `Crown.build` grows a limb from the trunk point just under each
  leaf clump, bending up into it, and splits its end into 3–4 twigs that reach under the leaves to the clump's edge.
  Clumps are 10% fuller, so a crown reads as one mass.
- The limbs are light (7-sided limbs, 5-sided twigs), so the keyaki stays within its 6,000-triangle budget.
- Check in game: `--soft-farm-demo=<dir> --trees`. Screenshot: `docs/screenshots/trees/trees_with_limbs.jpg`.

## D127 — The farm's fish pond; no more fishing on the farm (9 Dec)
The owner: "the farm needs a fish pond; remove fishing in the river", and "mirror Hibi Town's farm".
- **The pond** works like Hibi Town's: a third animal building beside the coop and the barn
  (`MarketRules.ANIMALS.fish_pond`, `FARM_BUILD` 250 coins at level 4).
  - It starts with 3 fish, then 5 and 7 with Bigger pond.
  - Each fish eats 1 soybean and gives 1 ayu after 10 minutes. The ayu feeds the grill and the sushi bench.
- **Its model** (`farm_fish_pond`): soft stones round the rim, koi at the surface, lily pads with lotus, a little
  deck with a fish basket and a pail of feed, reeds and greenery. It sits south-east of the field by the lane, like
  Hibi Town's.
- **Fishing on the farm:** the three farm fishing spots (the river and two on the lake) are now decoration piers.
  They keep their places in the piece list, so saves are unchanged. The fishing rules stay for the market's waters.
- Tests: `test_fish_pond_like_hibi_town`; the farm's building list now includes the pond.
- Screenshots: `docs/screenshots/fish_pond/`.

## D128 — The coop and the barn in old-Japan style (9 Dec)
The owner: "cozy and cute like Hibi Town, but in ancient Japanese style". The cow barn was a red Western barn with
X-braced doors.
- **Cow barn:** now a Japanese cow stable (ushi-goya):
  - A stone footing and a dark timber frame, with plank lower walls and white plaster above.
  - A big puffy thatched roof with a mossy, ferny ridge.
  - The front open over a wooden rail, with straw-mat curtains rolled up under the beam.
  - Hay in the loft and bales beside it, a water tub, a lantern, flowers and bushes.
- **Chicken coop:** now a little thatched hen-house (toya) on chunky stilts:
  - A bamboo-lattice front and plaster back.
  - A cleated ramp up to the door, round straw-basket nests with an egg, a sack of rice, greenery.
- Both use `softened()` and `greenery()` (now sized per building) from `world_objects.py`.
- Screenshots: `docs/screenshots/animals/`.

## D129 — Trees planted anywhere on the farm (9 Dec)
The owner: "trees can be planted anywhere, like Hibi Town".
- **Rules** (`MarketRules._plant_tree`): besides the orchard plots, a sapling can be planted on free ground.
  - Its key is `tree:<x>:<z>` in decimetres (`free_tree_key` / `free_tree_position`).
  - It must be inside the farm's meadow (`FREE_TREE_AREA`) and at least 2 m from another tree. The refusals are
    `not_here` and `too_close`.
  - It bears like an orchard tree (the same `orchard` dictionary and timers), so saves need no change.
- **Planting:** with a sapling in hand, clicking open grass plants it. The game first checks the spot isn't water,
  near a building, on a field, paddy or orchard plot, by a tree or on a path (`free_ground`); otherwise a toast says
  why.
- **Growing:** the trees grow in Hibi Town's three stages (50%, 75%, then full size), keep their own mossy mound and
  show their fruit's picture when they bear.
- **Tapping a tree:** a ripe one is picked; otherwise a bubble shows its time.
- **The orchard helper** picks these trees first.
- The store's note and the toast now say "click open grass".
- Tests: `test_trees_planted_anywhere`. Screenshot: `docs/screenshots/trees/planted_anywhere.png`.

## D130 — Buildings sit in the ground (9 Dec)
The owner: "all the art looks separate, not realistic".
- Every building, and each big prop (decoration, tree, water wheel, gathering spot from 0.9 m to 14 m across), gets a
  soft shaded patch of ground under it (`PlaceBase.ground_contact`, `contact_shadow.gdshader`).
  - It is an ellipse 1.35× its footprint, multiplied over the ground in a shaded green-brown, darkest in the middle.
  - It is a child of the model, so it turns and moves with it.
  - Fences, bridges, piers, boats, water, paths, fields, paddies, railings and lots are skipped.
- It works with the SSAO and the trees' and buildings' own mounds and greenery (D124, D126).

## D131 — The farm's order board (9 Dec)
Hibi Town has an order board by the farm's path. Ours is a kōsatsu notice board (`farm_order_board`):
- Two chunky posts and a little board roof.
- Paper orders pinned up with red seals, a stone step, a lantern and flowers.
- It stands by the path junction below the farmhouse. Tapping it opens the orders, like the HUD's Orders button.
- It is added last in the farm's piece list, so older indices stay.

## D132 — The market: a place to sell (9 Dec)
The owner: "the market is just a place to sell goods to get money". Chosen by question: keep the stalls and their
customers, and drop the extras.
- One switch, `GamePlay.MARKET_EXTRAS = false`. The code stays, so true brings everything back.
  - **Orders** live on the farm (its order board, D131, and the HUD's Orders), not on the merchant boat. The boat
    sails on as scenery.
  - **Empty lots** build shops only: no homes (so no residents) and no attractions.
  - **The Books** keep recipes, fish and harvest; the Customer Book tab is hidden.
- Customers still come to the stalls and buy, with their prices, setups and the day-end record.

## D133 — The farm's buildings get chunky frames too (9 Dec)
The owner: "redraw everything like that style". The farmhouse, kura, well, water wheel and signpost are built inside
`softened(frame_only=True)`.
- Only their frame parts (posts, beams, legs, rails, poles, lintels, braces, stilts, pillars) are thickened and
  pillow-rounded. Their many tiles, planks and roof courses are left as they were.
- Rounding every part made them 3–4× heavier (the farmhouse went from about 19k to 95k triangles), against D120's
  lighter game. With frame-only, the farmhouse is 18k, the kura unchanged, the well 2k.

## D134 — The market's shops get chunky frames too (9 Dec)
`open_shops.py` builds every open-front shop (vegetable, sweets and tea, levels 1–4) inside
`softened(frame_only=True)`, like the farm's buildings (D133).
- Posts, beams and rails are thicker and rounded.
- 12–20% more triangles per shop (the vegetable shop at level 4 went from 22.6k to 26.4k); the test street stays at
  60 fps by night.
- Screenshots: `docs/screenshots/soft_style/market_frames/`.

## D135 — Hibi Town's field: 50 small plots (9 Dec)
The owner: "keep mirroring Hibi Town's farm, even the plots, crops, trees".
- **The field:** one big field of 10 columns × 5 rows of small square plots, 50 in all, inside its bamboo fence.
  - Each plot is `field_plot_small` (1.86 × 1.42 m): a soft soil bed with ridges, a rounded wooden edge and chunky
    corner posts.
  - Crop stage models are scaled to fit (`CROP_ON_SMALL_PLOT`).
- **Land:** plots open column by column from the west, 13 at first. Then land in pieces at Hibi Town's prices and
  levels (`LAND_BLOCKS` = [coins, level, plots]):

  | Piece | Coins | Level | Plots |
  | --- | --- | --- | --- |
  | 1 | 150 | 2 | 6 |
  | 2 | 450 | 4 | 6 |
  | 3 | 1,000 | 6 | 5 |
  | 4 | 1,800 | 8 | 10 |
  | 5 | 3,000 | 10 | 10 |

  The buy bubble and the toast say how many plots a piece opens.
- **Saves:** the old 24 plots keep their places in the piece list (saves key fields by index) and move into the new
  grid; the other 26 are added last. An old save's bought land now opens a little more.
- Tests: the field has `MarketRules.all_plots()` plots, 13 open, then 6 more.
- Screenshot: `docs/screenshots/hibi_farm/field_50_plots.png`.

## D136 — Till, plant, grow, harvest; the farm's tool bar (9 Dec)
Hibi Town's farming loop (its `farming.md`): till, plant, grow, harvest, and the plot is bare soil again.
- **Rules:**
  - After a harvest a field plot is bare soil (`GameState.untilled`). `till` (the hoe) makes it ready, and `plant`
    refuses bare soil (`not_tilled`).
  - Paddies need no hoe. Nor does the tutorial (its harvest leaves the plot tilled).
  - Plots start tilled (D96: no friction at the start). Old saves have no bare soil.
- **Playing:**
  - The hoe in hand tills every bare plot the mouse passes over (like seeds and the sickle).
  - A bare plot's bubble says "Bare soil" with Till with the hoe. Bare soil is flat; a tilled plot shows its ridges.
  - The field hand tills before replanting.
- **The tool bar** (`src/ui/game/farm_kit.gd`, Hibi Town's hotbar): round picture buttons above the dock, on the
  farm only. Sections: the hoe and the sickle, then each seed packet owned (with how many), then each sapling owned.
  A click puts it in hand, a second click puts it away, and the one in hand glows.
- Tests: `test_till_plant_harvest_like_hibi_town`.
- Screenshot: `docs/screenshots/hibi_farm/tool_bar_bare_soil.png`.

## D137 — Hibi Town's fruit trees and berry bushes (9 Dec)
Hibi Town has two fruit trees and two berry bushes, planted anywhere (its `farm_trees.md`). Ours, in Japanese kinds:
- **Three trees:** ume, persimmon, mikan.
- **Two new berry bushes:**
  - **Yusura** (Nanking cherry, red cherries), level 3.
  - **Kuwa** (mulberry, dark berries), level 5.
  - Each is a low leafy bush on a mossy mound (`bush_yusura_a`, `bush_kuwa_a`), with its berries showing when it
    bears.
  - Each has its fruit item, full-art icon and line icon.
- **Hibi Town's timings:** a tree's first fruit 30 minutes after planting, then every 15 minutes. A bush's 20, then
  every 10. Each picking gives 4 to 5 fruit.
- Saplings for all five come from Tama's farm store and appear on the tool bar.
- Screenshot: `docs/screenshots/hibi_farm/trees_and_bushes.png`.

## D138 — Hibi Town's crop art; no floating ready icon; more shade and shadow (9 Dec)
The owner: "for crops use the same art as Hibi Town; what is missing, generate in the same style; remove the floating
icon when a crop is ready", then "add more shade and shadow, make it look more realistic".
- **The painter:** `tools/paint/crops/` is a copy of Hibi Town's `tools/art_pass_3/paint_crops.py`, `paint_lib.py`
  and `paint_pets_vector.py`. Hibi Town itself is read, never changed.
  - Its style: chibi Ghibli plants with soft round shapes, flat warm colours and a thin outline in each colour's
    darker tone. Each crop has four stages (sprout, young, growing, ripe) in a 32 × 48 frame (32 × 64 for tall
    crops), painted at 8×.
  - Hibi Town's wheat and strawberry are painted as they are.
  - Ours are added in the same hand:
    - **Daikon:** a white shoulder out of the soil under upright leaves.
    - **Cabbage:** open outer leaves round a pale layered head.
    - **Soybeans:** trefoils, lilac flowers, fuzzy pods.
    - **Tea:** a clipped round bush with a bright first flush.
    - **Azuki:** yellow flowers, brown pods and red beans.
    - **Sweet potato:** heart leaves on vines, purple tubers.
    - **Sesame:** tall, with pale bell flowers, then pods.
    - **Kabocha:** Hibi Town's pumpkin vine with a squat dark green striped squash.
  - Pictures: `assets/textures/crops/<crop>_<0..3>.png`.
- **More shade (the paintings):** each piece's shade is deeper (0.72, was 0.84). A light pass lights each plant from
  above (top brighter, foot darker) and pools its own shade just above the soil.
- **On the field:** each plot holds four painted plants (2 × 2, 1.75 m frames) that stand upright facing the camera.
  - They take the world's light and cast real shadows; the stage is chosen from the growth (0 / 1 / 2 / ripe).
  - Rice in the paddies keeps its 3D stages.
- **No floating icon** over a ripe crop: the ripe art shows it.
- **More shadow (the world):** in the rich look by day the sun is 12% stronger (shadow opacity 1) and the shade's
  fill light 22% weaker. SSAO is deeper (intensity 2.1, power 1.6).
- Screenshots: `docs/screenshots/hibi_farm/crops_hibi_art.png`, `crop_paintings_sheet.jpg`, `deeper_shadows.png`.

## D139 — The crops in 3D, chunky and round (9 Dec)
The owner on D138's painted plants: "it looks 2D, make it 3D", then "all the art needs to be cute, chunky, round, soft".
- `tools/blender/crop_plants.py` models each crop's four painted stages (D138) as one 3D plant:
  - Curved, thick, puffy leaves, each folded along a raised midrib, in the paintings' round-tipped profile, 1.45×
    wider than drawn.
  - Stems 2.2× thicker, round fruit, and a soft soil mound in the plot's own soil colour.
  - Hibi Town's greens.
  - The light is painted into the vertex colours: the top brighter, the undersides in shade, a little shade on the
    soil round the foot.
- The ripe looks:
  - Daikon: white shoulders. Cabbage: wrapped heads. Soybeans: fuzzy pods.
  - Tea: a clipped bush with its first flush. Azuki: pods and red beans. Wheat: a sheaf with plump golden heads.
  - Strawberry: red berries. Sweet potato: a mound of round heart leaves and purple tubers.
  - Sesame: bells, then pods. Kabocha: a big ribbed dark green squash.
- Each plant is one mesh with one vertex-coloured material (`Crop__vcol__plant`), so one draw call per plant. About
  1,470 triangles on average, at most 4,800.
- On the field each plot holds four plants (`GamePlay._grow_3d`), each turned its own way and sized a little
  differently (1.45× with ±10%). They cast shadows and pop up at each new stage.
  - The D138 paintings stay as the fallback for a crop without a model. The paddies keep their rice.
- Screenshots: `docs/screenshots/hibi_farm/crops_3d_ripe.png`, `crops_3d_growing.png`.

## D140 — Chunky, round fences (9 Dec)
The owner: "all the art needs to be cute, chunky, round, soft". The field's bamboo fence and the paddocks' wooden
fence were thin sticks.
- **`fence_bamboo_a`:** fat bamboo posts (0.1 m) with round caps, two thick rails, five plump canes with round tops,
  big rope ties. 1,800 triangles.
- **`fence_wood_a`:** fat square posts with round caps, two thick rails, seven plump round-topped pickets. 3,600
  triangles.

## D141 — Crops in the owner's reference style; ripe crops twinkle like Hibi Town's (9 Dec)
The owner: "redraw the crops, cute, Ghibli style, more detail, blinking when ready like Hibi Town", with a reference
sheet of stylized low-poly 3D crops (a mood reference only: nothing copied).
- **The reference's look:**
  - Simple pointed leaves folded into a V along the midrib, few polygons and flat-shaded so their facets catch the
    light.
  - Bright yellow-greens, each leaf greener at its stem and yellower at its tip.
  - Faceted round fruit and gently curving stems that hold every leaf.
  - No soil mounds.
- **`crop_plants.py`:** its shared parts are redrawn in that look, so every crop changes:
  - `leaf()` is pointed, V-folded, double-sided and flat-shaded, with the gradient painted in.
  - `ball()` is a low-poly faceted sphere.
  - `stem()` bends in two segments.
  - `mound()` draws nothing.
- About 700 triangles a plant on average.
- **Ripe crops twinkle** (Hibi Town's `RipeSparkle`, in 3D): `src/world/farm/ripe_sparkle.gd` puts four little stars
  over a ripe plot.
  - Each flashes on its own beat: a quick twinkle, then dark a while.
  - `ripe_sparkle.gdshader` is additive and always faces the camera; it runs on the GPU, with no script per frame.
- Screenshot: `docs/screenshots/hibi_farm/crops_lowpoly_ripe_sparkle.png`.

## D142 — Trees lit like the owner's tree reference (9 Dec)
The owner's tree reference (mood only; kept uncommitted in `art_source/ref/mood/d142/` with the crop, building and
temple references) has crowns of separate round leafy clumps, each lit hard: a sunny yellow-green cap and a clear
darker green shade, with gaps showing the branches.
- `soft_trees.py`:
  - Each clump is lit from the sun's side, not just from above, with a near two-tone split (a soft edge between),
    painted into the crown's vertex colours.
  - The green palette is brighter and yellower on top; the maple is a warmer orange.
  - Clumps are 6% smaller than drawn (D126 had made them 10% bigger), so they stand apart and the limbs show.
- Screenshot: `docs/screenshots/trees/trees_two_tone.jpg`.

## D143 — Shops dressed like the owner's diorama reference (9 Dec)
The owner: "for all the buildings, take this as a ref". The reference is a lived-in corner food stall (mood only):
a giant cute food mascot on the roof, banners and signboards, lanterns, a warm interior, crates, stools and odds
and ends crowding its front. `open_shops.py` `dress()` gives every shop the same busy life, from its kind and level:
- **A roof mascot** from level 2: the shop's food, giant and smiling (closed happy eyes, pink cheeks, a small open
  mouth). A plump daikon with its leafy top for the vegetable shop, a dango skewer for the sweets shop, a teacup with
  green tea and curls of steam for the tea shop.
- **Nobori banners:** one, or two from level 3, in the shop's colours, each with a white circle mark (no text, so
  nothing shows in a language not chosen).
- **The front:** an A-frame menu board with cards, stools for sitters (more with the level), stacked crates, and a
  red parasol from level 3.
- About 20–30k triangles a shop at levels 3–4; the test street stays at 60 fps.
- Screenshots: `docs/screenshots/shops_dressed/`.

## D144 — The crops' greens made fresh (9 Dec)
The owner: "the crops' green colour doesn't look good".
- The cause: the crops' material (`Crop__vcol__plant`, no card) took the soft style's mound grade (0.46, 0.47, 0.36),
  which is meant for the deep mossy tree crown bodies. It darkened the crops and drained their blue into olive.
- Crops now have their own `CROP_GRADE` (0.94, 0.97, 0.94) in `ToonMaterials`.
- The palette is fresher and more saturated: greens from (52, 138, 66) in shade to (128, 196, 70), tips (184, 222,
  92), stems (92, 156, 70).
- Screenshot: `docs/screenshots/hibi_farm/crops_fresh_greens.png`.

## D145 — Goods like the owner's goods reference: smooth glossy toys (9 Dec)
The owner's goods reference (mood only) shows Japanese food as smooth, glossy, toy-like 3D: plump rounded shapes,
chunky rims, pastel colours, soft shine, a warm key light and a cool fill.
- **`item_icons.py`** `toy_smooth()`: every goods model is rounded like a toy. A soft bevel on each hard edge holds
  its outline, then one level of subdivision smooths it. The models only make the goods' pictures (and the fish
  trap), so they may be fine.
  - The taiyaki is remodelled: a plump fish-shaped cake lying on its paper, with a two-lobed tail, a fin, pressed
    scales, a baked rim, an eye and a smile.
- **`icon_capture.gd`:** goods are drawn as glossy toys:
  - Each surface keeps its colour, with roughness 0.32, a soft rim light and Burley diffuse.
  - A slightly stronger warm key light and a cool fill from the other side.
  - Shop and catalogue pictures keep the world's materials.
- All 81 goods pictures are re-rendered. Screenshots: `docs/screenshots/goods/`.

## D146 — The crops a bit softer (9 Dec)
The owner: "make the crops a bit softer".
- The leaves keep their pointed V-folded shape but are smooth-shaded, with a slightly rounded point.
- The fruit is a smoother, smooth-shaded sphere (14 × 9 segments, small parts 9 × 6).
- About 850 triangles a plant on average.
- Screenshot: `docs/screenshots/hibi_farm/crops_softer.png`.

## D147 — The market's temple after the owner's temple reference; smaller snow (9 Dec)
The owner's temple reference (mood only): a white temple hall on a stone base under curved red tiled roofs,
lanterns at the eave corners, a red gate with its own roof, red fences, stone lanterns and blossom trees on a lawn.
- **`temple_hall_a`** (`world_objects.py`):
  - A battered stone base with stones standing out and a big banded wooden door.
  - A white plaster storey with red-framed barred windows, red vents and red rafter ends all round.
  - A curved red-tiled hipped roof with upswept corners, a gable on top with stone faces and ridge finials, white
    paper lanterns hung from the eave corners.
  - A red gate with its own tiled roof and lanterns, standing in the fence's gap.
  - Low red fences, four stone lanterns, two benches, flowers in the grass.
  - Chunky frames (`softened`). About 45k triangles.
- **In the market:** it replaces the old main hall as the `ruin_temple` piece's model (same 8 × 8 footprint), so
  the old-town temple on its hill is now this one.
  - A new market also gets two cherries and a maple round it (`MarketWorld.STARTING`). These are the game's own tree
    pieces: merged into a model, the trees' camera-facing leaf cards break.
- **Snow:** 0.09 m flakes, a little see-through (they were 0.2 m, which read as big white discs from the high
  camera). Petals and leaves are smaller too.
- Screenshots: `docs/screenshots/temple/`. Demo: `--soft-street-demo=<dir> --temple`.

## D148 — The old temple back, with a red roof (9 Dec)
The owner: "I like the old temple more, just change the roof colour to red".
- `ruin_temple` is the old `temple_main_hall` again, and its roof is red tile (0.66, 0.16, 0.13). The ridge stays
  grey, with gold crests.
- D147's trees round the temple are taken out of `MarketWorld.STARTING`. `temple_hall_a` stays built but unused.
- The smaller snow from D147 stays.
- Screenshot: `docs/screenshots/temple/old_temple_red_roof.png`.

## D149 — Better crops: depth, bigger plants, bushier shapes (9 Dec)
The owner: "the crops still don't look good, make them better". Close up, they were one flat bright yellow-green
(plastic), small on big bare plots, and the furrows read like loaves; soybeans and sesame were stacks of blobs.
- **Depth painted in** (`crop_plants.py` `finish`):
  - Each plant's inside and foot sit in its own shade (by distance from its stem and by height), while its outer
    and upper leaves are lit.
  - Faces turned to the sun (above-left) catch more light.
  - Each leaf gets its own shade of the green.
- **Colour:** deeper, fresher greens, (46, 124, 62) to (112, 184, 68). Tips only a little lighter (45%, was 75%).
- **Shapes:**
  - Soybeans are a round bush of trefoils on stalks, with fat pods hanging under them.
  - Sesame is three leafy stems with bells, then fat pods.
  - Sweet potato leaves are flatter.
- **On the field:** two big plants a plot (2.1×, set diagonally), not four small ones, so a plot reads at a glance,
  like Hibi Town's one plant a plot.
- **Furrows:** low and soft, coloured like the bed.
- Screenshots: `docs/screenshots/hibi_farm/crops_bigger_depth*.png`.

## D150 — Crop details after the owner's reference (9 Dec)
The owner: "make the crops look like this, more details" (the same stylized crop sheet, sharper; mood only).
- **Leaves:** a crisp fold along every leaf's midrib (sharp edges there, smooth elsewhere), so one half catches the
  light and the other is in shade, as in the reference.
- **Light:** a clearer lit side and shade side.
- **Cabbage:** a full rosette of big leaves spread wide and cupped up at their edges, an upright inner ring, the pale
  head in the middle.
- **Kabocha:** vines trailing over the soil, big lobed leaves on stalks along them, curling tendrils, the ribbed
  squash.
- **Wheat:** heads of alternating pointed kernels, each with a whisker when ripe.
- About 1,000 triangles a plant on average, at most 6,200.
- Screenshots: `docs/screenshots/hibi_farm/crops_detail*.png`.

## D151 — Tea, wheat, pumpkin, strawberry and cabbage after the owner's close references (9 Dec)
The owner sent a close reference for each crop (mood only, in `art_source/ref/mood/d142/`) and said the tea "doesn't
look like tea at all".
- **Tea:** a clipped dome of small glossy dark-green oval leaves with pointed tips, set densely over woody twigs. When
  grown, pale new shoots on top, each two leaves and a bud.
- **Wheat:** a few thick stalks, each topped by a plump head of overlapping kernel scales (a third of the stalk, no
  whiskers), long ribbon leaves curving out. Green, then all golden.
- **Pumpkin:** a big orange, deeply ribbed pumpkin with a thick six-sided stem. A vine arches off the stem with round
  leaves on stalks and curling tendrils; two more vines trail over the soil.
  - The kabocha is orange now, like the reference (kabocha is also Japanese for pumpkin). Its item colour and goods
    picture changed too.
- **Strawberry:** a low bush of small oval leaflets on thin stalks, cone-shaped red berries with green caps tucked
  round it.
- **Cabbage:** round, petal-like outer leaves spread open and cupped at their edges, an inner ring, three inner leaves
  wrapping a greener head.

## D152 — The crop shows, not the leaves (9 Dec)
The owner: "every other crop has too much leaf, so it can't show what it is; redraw them".
- **Soybeans:** a short plant with three trefoils; when ripe, four clusters of big fat pods with their beans showing
  as bumps.
- **Azuki:** a small plant with three round leaves; when ripe, a bunch of long brown pods and a heap of shiny red
  beans at its foot.
- **Sesame:** a slim upright stem with four long leaves at its foot, bell flowers, then six big ribbed pods up the
  stem.
- **Sweet potato:** a few heart leaves on a short vine; when ripe, three big purple-red tubers lying out of the soil.
- **Strawberry:** fewer leaves, nine bigger berries.
- About 1,100 triangles a plant on average.
- Screenshots: `docs/screenshots/hibi_farm/crops_iconic.png`, `crops_refs_four.jpg`, `tea_bush.png`.

## D153 — Sturdier sesame; the paddies' rice in the new style (9 Dec)
- **Sesame:** three sturdy stems in a little clump, a long leaf low on each, pink-white bells, then fat ribbed pods
  crowded up the stems.
- **Rice** (`crop_plants.py` `rice`): a tuft of long thin blades. Then grain heads on stalks, green, then golden and
  drooping when ripe.
  - Each paddy shows 12 clumps in 3 rows (`GamePlay.PADDY_SPOTS`, 1.5×) in place of the old whole-paddy rice model.
- Screenshots: `docs/screenshots/hibi_farm/paddy_rice.png`, `crops_close_all.png`.

## D153b — Smooth goods: no creases (9 Dec)
- `item_icons.py` `toy_smooth()` clears the kit's sharp edges (its 40° rule) on every goods model. On a subdivided
  ball they showed as creases (the persimmon, mikan and kabocha looked faceted).
- Every goods picture is rendered again.

## D154 — Small plots, each filled by its plant, like Hibi Town's (9 Dec)
The owner: "the crops look odd because their quantity is too small for the plot size; in Hibi Town the plot is
small, so it looks full".
- **Plots:** `field_plot_small` is a 1.2 m square with three soft furrows. The field keeps its 50 plots (10 × 5),
  1.42 m apart, its fence drawn round them; saves are unchanged.
- **Plants:** one plant per plot, centred, 2.3×, sized to fill it (`CROP_FILL`):

  | Crop | Size |
  | --- | --- |
  | Soybeans, azuki | 1.45 |
  | Sweet potato | 1.4 |
  | Sesame | 1.3 |
  | Strawberry | 1.25 |
  | Tea | 1.1 |
  | Kabocha | 1.05 |
  | Cabbage | 0.85 |

- Ripe sparkles and the overgrown-land thicket are sized for the small plot.
- Screenshots: `docs/screenshots/hibi_farm/small_plots_filled.png`, `small_plots_field.png`.

## D155 — The rice paddies in one block (9 Dec)
The owner: "why are the rice plots separated?". They stood in a column 2.8 m apart (each 2 m deep), with gaps
between. They are now one 2 × 2 block, bank to bank (`PADDIES` in `farm_base_layout.py`), like real paddies sharing
their banks.
- Only their positions changed (saves keep their indices).
- Ume works them from the front and back banks.
- Screenshot: `docs/screenshots/hibi_farm/paddies_joined.png`.

## D156 — Cuter, the detail kept (9 Dec)
The owner: "all the art looks hard, not round, not cute; redraw it all".
- **Tried and dropped:**
  - Wider bevels on everything: 2–4× the triangles, hardly visible.
  - Subdividing whole buildings into toys: about 10× the triangles.
  - A round toy-style mock-up (puffy roof, round door): "no round, cute but still detailed like the old art".
- **Chosen by question:** all four touches, on the existing detailed art.
  - **Softer, warmer colours:** `ToonMaterials.warm()` on every solid world surface. Greys drawn toward a warm cream,
    saturation eased a little, the darkest darks lifted. No rebuild needed.
  - **Chunkier proportions** (market kit): thin parts grow more (`THICKEN` 1.65, poles 1.7) and roofs are thicker by
    default (gable 0.19 m, boards 0.21 m).
  - **Slightly rounded edges:** `ROUND` 2.1 (wider bevels, the same segments: no more triangles).
  - **Friendly little details** (`world_objects.cat`, `flower_box`):
    - A cat dozing on the farmhouse veranda, by each level-3 factory house, and on the shops (by the door at
      level 2, on the roof's edge from level 3), in ginger, white, grey or black.
    - Flower window boxes on the farmhouse, the factory houses and every shop.
- **Every building and prop rebuilt.** The old tree builders in `world_objects.py` (`tree_sakura`, `tree_pine`,
  `bamboo_clump`) and `decor_objects.py` (`tree_maple_a`…`tree_small_round_a`) are out of "build all": a full
  rebuild had overwritten the soft trees (D126, D142). The trees are back as they were, as the owner asked ("keep the
  trees the same").
- The farm went from 817k to 900k triangles. The fps can't be measured while the editor is open.
- Screenshots: `docs/screenshots/cute_pass/`.

## D157 — Trees redrawn after the owner's tree reference (9 Dec)
The owner: "redraw the trees like the reference I sent" (the stylized trees: clusters of many small leafy clumps
with dark gaps, deep greens with yellow light only on the sunny tops, a slender trunk branching through).
- `soft_trees.py`:
  - `Crown._split()` turns each big clump, after its limb has grown into it, into a smaller centre and three or four
    satellites round its upper half, spread apart, so gaps show between them.
  - Each leaf card gets its own little brightness (±0.11), so the lit side sparkles.
  - The green palette is deeper, the yellow kept for the lit tops.
  - Small clumps get a lighter core (an icosphere of level 1), so the keyaki stays within its 6,000-triangle budget.
- Built with `PYTHONHASHSEED=0` so the sparkle is the same on every build.
- Screenshot: `docs/screenshots/trees/trees_clustered.jpg`.

## D158 — The trees' leaves painted like the anime tree reference (9 Dec)
The owner: "build the tree" (our own, toward the stylized anime tree pack they showed; the pack itself is paid and
marked NoAI, so it is never downloaded or used).
- `tools/paint/leaf_cards.py` `_anime_clump` paints the soft style's leaf card (`leafclump_a_soft`) as a lit leaf
  ball:
  - A solid core, then 560 medium pointed leaves with crisp tips round a ragged outline.
  - Each leaf is lit by where it sits on the ball: sunny upper-left, deep lower-right, a soft cel step between.
  - A slightly darker copy under each leaf makes the gap between leaves (not an ink line).
  - A few small bright leaves on the lit rim are the painted highlights.
  - It replaces the 700 tiny leaves (D116) that read as fuzz.
- Every tree using leaf clumps changes; the models are unchanged.
- Repaint with `python3 tools/paint/leaf_cards.py --anime`.
- Screenshot: `docs/screenshots/trees/trees_anime_leaves.jpg`.

## D159 — Leafier tree crowns (9 Dec)
The owner: "make it look better, more leaf".
- `soft_trees.py`:
  - `LEAFY` 1.7 gives each clump 1.7× the leaf cards (at least 7), each 12 % bigger.
  - The split clumps sit closer (0.7 of the radius) and are bigger (0.5–0.58), so the crowns read full with only
    small gaps.
- `leaf_cards.py` `_anime_clump`: the leaf ball is drawn smaller inside its card (radius 0.32), so no leaves are cut
  off at the card's edge.
- All models stay within their triangle budgets.
- Screenshot: `docs/screenshots/trees/trees_leafier.jpg`.

## D160 — Trees with big readable leaves and a branch fan (9 Dec)
The owner rejected D159 ("very ugly") and sent an autumn tree reference (saved uncommitted in
`art_source/ref/mood/d142/tree_autumn_ref.png`): big leaves you can read one by one, and a fan of branches under the
crown. "More branch, details leaf?"
- **Leaves:** `leaf_cards.py` `_bigleaf_clump` paints `leafclump_a_soft`:
  - About 64 big leaves a card, each with a toothed edge, a lighter and a darker half, a midrib and four pairs of
    side veins.
  - Each leaf has its own shade and is lit by where it sits (sunny upper-left).
  - Replaces D158's 560 small leaves.
- **Colour mix:** each leaf card's brightness varies by ±0.18 along the palette, so a crown mixes its colours leaf by
  leaf (the maple: red, orange and yellow).
- **Branches:** `Crown._fan` grows five or six branches from the trunk's top out and up to the crown's underside,
  each forking in two. The pine is left out (its tiers hold their own limbs), and the keyaki's five old upright limbs
  are replaced by the fan.
- **Within budget:** two twigs a clump (the forks do the rest), lighter tubes, `LEAFY` 1.0. The keyaki is under its
  6,000 triangles.
- From the game's high camera, the crowns hide most of the branch fan; it shows from low angles and in the shadows.
- Screenshot: `docs/screenshots/trees/trees_big_leaves_branches.jpg`.

## D161 — A test tree modelled leaf by leaf (9 Dec)
The owner: "can't you make a tree model with the most detail, looking realistic?"
- `soft_trees.py` `tree_maple_real_a` builds a momiji branch by branch and leaf by leaf, after the owner's autumn tree
  reference. It is not in "build all": build it with `-- tree_maple_real_a`.
- **Branches:** the trunk opens into 7 limbs and a leader. Each limb carries 3–4 side branches, each with 3–4 twigs
  (172 twigs).
- **Leaves:** about 5,800 single leaves, each a cupped 4-triangle leaf turned its own way.
  - The textures are `leafatlas_a` (`leaf_cards.py --atlas`): four painted leaves, three toothed and one
    three-pointed, with veins.
  - Material: `Card__leafatlas_a__vcol__plant`, fixed leaves (not camera-facing) that sway and cast dappled shade.
- **Colour:** each leaf is coloured by where it sits: lit outside and on top, dark deep inside, plus its own shift
  along a crimson → pink-red → orange → yellow palette.
- **Cost:** about 34,700 triangles against 5,200 for the painted maple (about 6.6×). It's fine for a few hero trees;
  every tree on the farm would need LODs.
- To see it: `--soft-farm-demo=<dir> --real-tree` plants it beside the painted maple and takes game-view, close and
  side shots.
- Screenshot: `docs/screenshots/trees/real_maple_test.jpg`.
- Waiting for the owner's choice: keep the test only, use it as the maple, or redo every tree this way.

## D162 — Every tree modelled leaf by leaf (9 Dec)
The owner, on the D161 test maple: "looks so much better, do the same for other trees".
- **All trees rebuilt** in `soft_trees.py` with the shared helpers `real_branches`, `leaves` and `real_fruits`: the
  maple, sakura, plum, persimmon, ginkgo, small round tree, keyaki, mikan, pine, willow and both berry bushes. The
  old painted-clump builders are gone (kept in git).
- **Leaf sheets** (`leaf_cards.py --atlas`), each 2×2:
  - `leafatlas_a`: toothed and three-pointed leaves.
  - `leafatlas_ginkgo`: fans.
  - `leafatlas_blossom`: five-petal blossom clusters, for the sakura and plum.
  - `leafatlas_needle`: pine needle tufts.
  - `leafatlas_willow`: long narrow leaves.
- **Leaves:** each leaf is a quad folded along its midrib (4 triangles) covering a full atlas cell.
- **Each tree's character:**
  - The pine's cloud pads are flat twigs crowded with upright needle tufts.
  - The willow's arching limbs drop 44 strands of narrow leaves.
  - Fruit hangs under the outer twig tips (still named `Fruit*` for the orchard).
- **Cost:** about 8–26k triangles a tree; the farm went from 0.9M to 1.27M triangles and measured 48 fps. The budget
  test allows the keyaki 24k and the willow 14k.
- The D161 test maple and its `--real-tree` demo are removed: the real maple is now `tree_maple_a`.
- Screenshots: `docs/screenshots/trees/all_trees_leaf_by_leaf.png` and `farm_trees_leaf_by_leaf.jpg`.

## D163 — Canopies twice the size; a fuller willow (9 Dec)
The owner: "the willow: more branches and leaves; a real willow has a big canopy and long and short branches falling
down. And all the trees with a canopy twice the size."
- **Bigger crowns** (`soft_trees.py`):
  - `CANOPY` 2.0 doubles every crown's reach.
  - `LEAF_SCALE` 1.5 makes leaves bigger and 1.5× as many a twig, so the crowns stay full.
  - `TRUNK_SCALE` 1.3 thickens trunks and limbs to carry them.
  - The pine's cloud pads sit 1.6× further out and are 1.7× wider.
- **The willow:**
  - Nine arching limbs with more side branches.
  - About 240 hanging strands, from every twig tip and from 50 points along the branches.
  - Strand lengths are a random mix of short (0.5–1.1 m), medium (1.2–2 m) and long (2–3.2 m), always ending above
    the ground.
- **Cost:** the farm is at 1.5M triangles and measured 60 fps. Budgets: keyaki 32k, willow 40k.
- The tree lineup is spaced 6.5 m apart for the bigger crowns.
- Screenshots: `docs/screenshots/trees/trees_canopy_x2.png` and `farm_canopy_x2.png`.

## D164 — Three times the fruit on the fruit trees (9 Dec)
The owner: "for the trees that have fruit, show three times more fruit".
- Fruit counts: persimmon 36 (was 12), mikan 42 (was 14), each berry bush 48 (was 16).
- **Placement:** `real_fruits` sets the fruit on the crown's outer surface, pushed out from the crown's centre past
  the leaves round each outer twig tip. It was hidden under the D163 bigger leaves.
- **Size:** fruit is 1.6× larger to match the doubled crowns, and the mulberries are a brighter purple so they show on
  the leaves.
- The fruit is still named `Fruit*`, shown only when the tree bears in the orchard.
- The tree lineup takes close shots of the fruit trees.
- Screenshot: `docs/screenshots/trees/fruit_x3.jpg`.

## D165 — Realistic grass: modelled blades and wild flowers (9 Dec)
The owner: "I really like this realistic style, apply it to all the other art (buildings, houses, crops, grass,
water, flowers…)". The order: grass and flowers first (the same idea as the trees), then crops, buildings, water,
each shown before it goes everywhere.
- **The ground grass** (`lookdev.gd` `_build_grass`, `REAL_GRASS`) is a tuft of 14 modelled blades instead of the
  painted tuft on crossed cards:
  - Each blade is a thin tapering strip curving out from the root, with its own green and now and then a dry one.
  - Dark at the root, light at the tip.
  - About 40 triangles a tuft, scattered by the same MultiMesh rules.
- **Wild flowers** (`_build_wild_flowers`): about one tuft in six gets a clump of three small flowers on thin stems.
  Each has five petals round a yellow eye, tinted per clump (white, yellow, pink or violet) through the instance's
  custom colour.
- **Shader:** `src/world/toon/grass_blades.gdshader` takes vertex colours and keeps the old shader's wind sway and
  ground-matched light. Vertex alpha marks the petals.
- **Cost:** the farm is at 1.84M triangles and measured 58 fps.
- Screenshots: `docs/screenshots/realistic/grass_before_after.jpg` (before | after).

## D166–D167 — Full ground grass: short, with a few tall tufts, small flowers and mushrooms (9 Dec)
The owner: "can we try full ground grass?", then "too long; make it shorter so it feels like ground grass, only a few
random long ones, with small flowers and mushrooms".
- **The whole farm is grassed** (`farm_base.gd`): the area is 92 × 92 m, with 27,000 short grass patches.
  - Each patch is 20 blades 5–11 cm tall, spread over about half a metre.
  - Each blade is 3 triangles (one quad and the tip).
- **Among the short grass** (`lookdev.gd` `_build_extras`):
  - Tall tufts (16 blades, 22–44 cm) at 4 % of spots.
  - Small wild-flower clumps at 2.5 %.
  - Mushroom clumps (`_mushroom_clump`: 2–3 pale stems with domed caps, brown or now and then red with white spots)
    at 2.2 %.
  - Each is its own MultiMesh (`LongGrass`, `WildFlowers`, `Mushrooms`).
- **Kept off what stands on the ground:** `PlaceBase.clear_grass_under` (on when `clears_grass`, the farm only) hides
  the patches under each building's and piece's ground-reaching meshes, grown 0.2 m. It runs once the farm is built
  and on every building built or upgraded (`_build_building`). Fields, paths and water stay clear through `no_grass`
  as before.
- **Cost:** the farm is at 3.28M triangles and measured 54 fps.
- Screenshots: `docs/screenshots/realistic/ground_grass_*.png|jpg`.

## D168 — 100% grass: the ground painted as a dense lawn under the blades (9 Dec)
The owner: "full, 100%, no space, in the realistic style we made for the trees".
- **The lawn texture:** `assets/textures/ground/lawn_a.png` (`leaf_cards.py --lawn`) is a tileable lawn seen from
  above, 1.5 m a tile. It has deep shade between the blades, some 12,000 short blades in mixed greens (each with a
  darker half along its midrib and a sunlit tip) and a little clover. Imported with mipmaps.
- **In the ground shader:** `ground.gdshader` `use_lawn` (set in `lookdev.gd` when `REAL_GRASS` and the soft style
  are on) replaces the flat painted grass with the lawn. It blends two samples at different scales and angles to
  hide the repeat, varied by the large colour patches, and a touch less vivid.
- **The blades:** each 3D blade now has one half lit and one in shade, like a leaf's fold (the trees' style).
- **Frame rate:** the measurements are noisy while the editor is open. The same scene read 15–54 fps across runs,
  and switching the lawn off read lower, not higher. The farm stays at 3.28M triangles.
- Screenshots: `docs/screenshots/realistic/lawn_*.png|jpg`.

## D169 — Realistic hedge, hydrangea, azalea and flower bed (9 Dec)
The owner: "OK, continue" (the realistic restyle after the grass).
- **Shared helpers:** `soft_trees.py` is importable now (`main()` only as a script), and `decor_objects.py` uses its
  helpers (`leaves`, `real_branches`, `trunk`, `tube`, `finish`, `export`). The realistic plants export with their
  vertex colours (`REAL_PLANTS`).
- **Flower sheets in full colour** (`leaf_cards.py --flowers`): `leafatlas_hydrangea` (four-petal florets: blue,
  lilac, mauve), `leafatlas_azalea` (five-petal flowers with freckles and stamens), `leafatlas_cosmos` (eight notched
  petals round a yellow eye; a bud) and `leafatlas_iris` (the flower; sword leaves). Their vertex colours only shade
  them (`FLOWER_SHADE`).
- **The plants:**
  - **Hedge:** a dark rounded core under some 5,000 small single leaves on short twigs, lit per 25 cm segment.
  - **Hydrangea:** short stems branching into broad leaves, with 26 round heads of florets at the twig tips (blue and
    lilac).
  - **Azalea:** a clipped dome of 2,000 small leaves and about 400 pink flowers.
  - **Flower bed:** 30 cosmos on thin stems with feathery leaves, two hydrangea heads, and four iris clumps with
    sword leaves and two flowers each, in its stone ring.
- **Cost:** 5–21k triangles each; the farm is at 3.58M triangles.
- Screenshot: `docs/screenshots/realistic/flowers_hedge.jpg`.

## D170 — Realistic crops, a test first: the cabbage (9 Dec)
The owner: "keep continuing" (the realistic restyle: crops next).
- **Every crop leaf textured:** `crop_plants.py` `leaf()` now carries UVs (across, and base to tip) and the
  `CropLeaf__vcol__plant` material. It multiplies the painted vertex colours by `leafvein_a` (`leaf_cards.py --vein`:
  a midrib, side veins, the fold's darker half, a soft rim). On the chunky low-poly crop leaves it barely shows.
- **The test crop, the cabbage, rebuilt with `rleaf()`:** a fine 8×7 grid leaf, both sides, cupped, with a waving rim
  and puckers between the veins, mapped to `cabbageleaf_a` (a thick pale midrib, branching veins, mottled puckers).
  - The outer leaves are blue-green and spread.
  - The inner leaves curl up round the head.
  - The pale head is wrapped in overlapping leaves.
  - 1.3k / 4.3k / 5.3k triangles at stages 1–3 (about 1k before).
- **Waiting for the owner:** whether to redo the other crops the same way.
- Screenshot (local only): `docs/screenshots/realistic/crops_cabbage_test.png`.

## D171 — The cabbage redone: a head of leaves, darker outside (9 Dec)
The owner on D170: "still not like the trees' realistic style. Why a round ball in the middle? The leaves don't look
real: a real cabbage is darker outside."
- **The head is all leaves now:** four layers of 5, 5, 4 and 3 round, strongly cupped leaves rise from round the stem
  and curl over the top, each layer smaller, more upright and paler, overlapping. Only a small core is left, hidden
  under them.
- **Colours like a real cabbage:** dark blue-green outer leaves, a medium-green ring half-upright round the head, and
  a head going pale yellow-green inwards. No yellow tips on the outer leaves (`rleaf(tip_mix=…)`, `finish` honours
  it).
- **Leaf shape:** round (`_round_leaf`), wavy rim and puckers, with stronger pale veins (`cabbageleaf_a`, darker
  between the veins).
- **Cost:** 2.2k / 8.9k / 10.3k triangles at stages 1–3.
- Screenshot (local only): `docs/screenshots/realistic/cabbage_v2.jpg`.

## D172 — The cabbage's colour one smooth gradient, outside to inside (9 Dec)
The owner: "better, but the layers of leaves should be a gradient, lighter green from the outside to the inside".
- No colour per layer any more: each leaf point is coloured by its distance from the plant's axis (`rleaf(grad=…)`,
  `finish`). It runs from dark blue-green (40, 82, 66) at the outer rims to pale yellow-green (204, 224, 156) at the
  heart (`rr ** 1.6`, so the light reaches out through the head and the ring).
- The leaves still carry their light (sun, inner shade) and only a faint shade of their own each.
- Screenshot (local only): `docs/screenshots/realistic/cabbage_v3.jpg`.

## D173 — Real cabbage green (9 Dec)
The owner: "the green is too dark, make it a real cabbage green".
- The gradient now runs from a fresh, slightly bluish sage green (112, 158, 112) on the outer leaves to a pale
  cream-green heart (218, 234, 174). The smooth outside-to-inside gradient (D172) is kept.
- Screenshot (local only): `docs/screenshots/realistic/cabbage_v4.jpg`.

## D174 — The other crops in the realistic style (9 Dec)
The owner: "OK, better now; move on to the others, and remember what we have discussed" (the rules are saved in
memory: built from real parts, not blobs; veined leaves; real colours; smooth gradients).
- **Every crop leaf** (`leaf()`) is now built by `rleaf`: a fine grid, gently cupped, a little wavy and puckered, both
  sides, with the vein texture, its tip only a touch lighter (`tip_mix` 0.18).
- **Stems are natural:** `CHUBBY_STEM` 1.15 (was 2.2, which gave hexagonal pillars) and 10 sides.
- **Produce made of real parts** (new helpers: `tube_body`, `spindle`, `grain`, `pinnate`, `bell_flower`, `vgrad` in
  `finish`):
  - **Daikon:** a smooth tapering root shading from white to a pale green shoulder, under a rosette of 10 long lobed
    leaves (pairs of leaflets along a midrib).
  - **Strawberry:** heart-shaped cone berries, deep red at the tip and lighter at the cap, with 26 golden seeds and a
    star cap, on a fuller plant.
  - **Wheat:** 7 straw stalks with flat ears of grains in two alternating rows (no whiskers, D151), in a warm
    golden tan.
  - **Soybeans:** curved, flattened pods hanging in clusters, bumpy with three beans each.
  - **Azuki:** long thin brown pods with bean bumps, and a heap of oval red beans.
  - **Sweet potato:** tapering, slightly uneven purple-red tubers, lighter at their tops, half in the soil.
  - **Sesame:** pale pink trumpet flowers, then four-ribbed capsules up the stems.
  - **Rice:** drooping panicles of small grains on fine branches.
- **Cost:** about 1.7k–16k triangles a ripe plant; the strawberry is the heaviest, with its seeds.
- Screenshots (local only): `docs/screenshots/realistic/crops_*.png`.

## D175 — Each crop redrawn after the real plant (9 Dec)
The owner: "the tea leaves still look weird; base each crop on the real one and redraw them all".
- **Tea:** a real clipped Japanese tea bush, rebuilt.
  - Up to 150 glossy elliptic pointed leaves cover the dome; low down they point out, and on the clipped top they lie
    flat and overlapping any way.
  - Deep green below shading smoothly to fresh green on top.
  - Woody stems at the foot.
  - Grown, the pale new flush on top: two leaves and a bud.
- **Kabocha:** big dark palmate leaves (`lobed()`: five overlapping lobes with a wavy rim and pale veins), not small
  round light ones.
- **Sesame:** three tall slender stems, pairs of narrow pointed leaves at each joint (bigger low down), trumpet
  flowers, then slim ribbed capsules standing up in the joints, not crowded into pillars.
- **Soybeans and azuki:** real bushy plants: a stem with leaves in threes on stalks (`trefoil_real`), flowers at the
  joints. Ripe, they carry clusters of curved bumpy pods along the stem (azuki: long slender straw-brown ones), and
  azuki keeps a small heap of oval red beans.
- **Rice:** a denser clump (14 blades, 6 drooping panicles).
- **Cost:** 4–14k triangles a ripe plant (tea 14k).
- Screenshots (local only): `docs/screenshots/realistic/crops_v2_close.jpg`, `crops_tea.jpg`.

## D176 — Crops with branches and bending vines; leaves no longer pass through other parts (9 Dec)
The owner: "tea leaves should be like the trees, with branches; add branches to the crops that have them, bending
ones where the plant bends, as realistic as you can". And: "layers go through other layers, that looks weird; any
solution that respects the layer rules?"
- **Keep-out rule** (`keepout()`, `_keep_out()` in `rleaf`): every solid part registers its volume as an ellipsoid:
  balls, tube bodies (spheres along the pod, tuber, capsule), the pumpkin, the daikon root. Every point of a leaf
  built afterwards is pushed out to that surface, so leaves drape over bodies instead of cutting into them, and never
  go under the soil.
  - Layered plants are built from the inside out, each finished layer registering a shell. The cabbage: core, then
    the head layers inner to outer (a shell after each), then the ring, then the outer leaves.
- **Bending branches:** `vine()` draws a smooth curve (Catmull-Rom) as a chain of short stems; thin twigs use 5
  sides.
  - **Tea:** grown like a tree. Woody stems from the ground branch into 42 twigs ending on the clipped dome, with 5
    leaves alternating along each twig (lying flatter on the top), and the flush at the top twig tips.
  - **Soybeans and azuki:** side branches curve out and up from the stem's joints. Leaves in threes sit on stalks
    along them; flowers and pod clusters hang at the joints.
  - **Kabocha:** vines wind over the soil in smooth curves, with lobed leaves on upright stalks at their joints and a
    tendril.
  - **Sweet potato:** four purplish vines trail out in gentle curves, with heart leaves on stalks at their joints,
    kept inside the plot.
  - **Strawberry:** stalks arch out from the crown.
- **Cost:** 4–18k triangles a ripe plant (tea 17k, strawberry 18k).
- Screenshots (local only): `docs/screenshots/realistic/crops_branches.jpg`, `crops_v3_field.png`.

## D177 — Crop fixes: no ball in the tea, real strawberries, varied sizes, pumpkin shading, sesame, sweet potato, rice (10 Dec)
The owner: "why does the tea still have a round ball in the middle, it should be branches like a tree; the
strawberry is too smooth; the pieces of crops with many (strawberry, potato, beans…) should each be a different
size; more shade on the pumpkin to show its shape; the sesame looks weird; the potato leaves don't look real,
shouldn't it have branches?" Then: "the rice doesn't look realistic and is too small".
- **Tea:** the core ball is gone. Leaves deeper in along the main stems, and 50 twigs, fill the bush like a shrub.
- **Strawberry:**
  - Every berry has its own size (0.68–1.22) and fatness, its skin uneven and dimpled, with 40 seeds sunk into it
    (two tones) and an 8-sepal cap.
  - The leaflets are round with toothed rims (`rleaf(teeth=…)`: the width saw-toothed along the leaf).
- **Varied sizes:** soy pods (2 or 3 beans by size), azuki pods and beans, tubers, sesame capsules and rice grains
  each get their own size, and colour varies a little too.
- **Pumpkin:** shade painted into the grooves between the ribs and round its foot and stem dimple, with light on the
  lobes' crests (`ribs` in `finish`).
- **Sesame:** 2–3 tall stems. Big broad leaves low down hang on stalks, smaller and narrower up the stem. Flowers
  hang in the joints, then upright four-ribbed capsules stand pressed round the upper stem in clusters.
- **Sweet potato:** real heart-shaped leaves (`heart_leaf`: a pointed blade and two round basal lobes) on long
  stalks, on purplish vines that trail in curves and branch; 3–4 tubers of different sizes.
- **Rice:** a real clump, about 80 % taller: 9 stems with long arching blades, each topped by a panicle (a curving
  axis with six fine branches of grains), bowed right over and golden when ripe, the blades straw-yellow.
- Screenshots (local only): `docs/screenshots/realistic/crops_v4_fixes.jpg`, `crops_rice.png`.

## D178 — A real strawberry plant; thicker rice (10 Dec)
The owner: "the rice doesn't look realistic, make it thicker. The strawberry still doesn't look like a real one, and
the varied sizes all look the same?"
- **Strawberry:** a real plant now.
  - Before, the berries were tomato-sized round balls standing up in a bunch, hiding the leaves.
  - Now it's a low leafy mound of 12 stalks with three round toothed leaflets each.
  - Nine berries hang out over its edges on thin arching stems, tips down and out. Each is cone-shaped, widest at the
    shoulder under its leafy cap, with a pointed tip, uneven and dimpled, glossy deep red with bright yellow seeds.
  - Their sizes are set apart on purpose (0.55, 0.62, 0.7 … 1.3, shuffled), and two are still pale and unripe.
- **Rice, thicker:** 14 stems, wider blades, thicker stalks, and fuller heads (7 branches, plump grains in two rows
  a branch). Grains are 4-sided to keep the cost down: 13k triangles a clump (48 clumps in the paddies).
- Screenshots (local only): `docs/screenshots/realistic/strawberry_v5.jpg`, `rice_v3.jpg`.

## D179 — Realistic buildings, the test: real surface detail and a real thatched roof (10 Dec)
The owner: "OK, all good, move on to the next" (buildings and houses after the crops).
- **Real detail textures for every building surface** (`tools/textures/world_detail.py`, 1024 px, used by the soft
  shader's projected detail and bump maps):
  - Wood: planks of different tones with flowing grain lines bent round knots, pores and dark seams.
  - Plaster: trowel sweeps, mottle, speckle, hairline cracks, rain stains running down.
  - Stone: rounded stones of mixed sizes, pitted, lit above and shaded below, in deep mortar.
  - Thatch: long coarse straws down the slope in clumps, with patchy weathering.
  - Roof tiles: real kawara, wavy columns rounded and hollow by turns, courses overlapping with a shadowed lip.
  - New `strawend`: a thatch's cut eave, packed straw ends.
  - Stronger detail and relief for tile, wood and thatch (`FAMILIES`).
- **A real thatched roof** (`straw_roof`, shared by 10 builders; only the farmhouse is rebuilt so far):
  - Weathered golden-brown (its own `THATCH` tones; baskets keep the brighter straw).
  - A thicker mass and soft courses, both made lumpy (`lumpy()`: a subdivision plus cloud-noise displacement).
  - A deep neatly cut eave of straw ends, and a fringe of loose straw hanging from the eaves (`thatch_fringe` cards).
  - The bound ridge with moss and ferns.
- The farmhouse is now 33.6k triangles (was 21k). `world_objects.py` imports `bpy` (needed by `lumpy`).
- `--soft-farm-demo=… --house` takes the farmhouse close from two sides.
- **Waiting for the owner:** whether to rebuild the other thatched buildings, then the plaster, wood and tile
  buildings.
- Screenshots (local only): `docs/screenshots/realistic/farmhouse_front.png`, `farmhouse_back.png`.

## D180 — The realistic thatch on every thatched building (10 Dec)
The owner on the D179 farmhouse: "looks good, continue".
- Rebuilt every model built with `straw_roof` (directly, or through `stall_frame` and `house_shell`): all of
  `world_objects`, `stall_levels`, `town_objects` and `farm_animals`, 157 models. That covers the workshops' houses,
  the thatched stalls and yatai, the dango shop, the coop and the barn.
- All buildings already carry the D179 detail textures (wood, plaster, stone, kawara).
- The trees are untouched (their old builders stay out of "build all", D156).
- **Cost:** the farm is at 3.72M triangles (measured 49 fps), the street at 2.03M (55 fps).
- Screenshots (local only): `docs/screenshots/realistic/buildings_*.png`.

## D181 — A real fish pond: clear water, lotus at every stage, weeds, koi swimming (10 Dec)
The owner: "redraw the fish pond to look like a real one, with water, lotus, plants under the water, fish swimming;
don't worry about triangles". Then: "too small; the water must be see-through to show the plants and fish; the lotus
doesn't look real and each should have its own size and state (like the trees and crops; remember this for all the
next art); the screenshots should show only what we need".
- **`tools/blender/real_pond.py` builds the pond** (it replaces the old builder, now out of `world_objects`'
  build-all), half as big again: 3.4 × 2.7 m half sizes.
  - **Bed:** a bowl ~0.45 m deep, sandy in the shallows to dark silt in the deep, its rim under the ground, with 130
    pebbles of mixed sizes and 48 waterweed fronds.
  - **Rim:** lumpy stones of mixed sizes, half in the water, the odd small one, a little moss sunk in.
  - **Lotus:** 26 pads of every size (some curling, some yellowing), big leaves standing on stalks, and 7 flowers each
    its own size and stage (opening, half, open, fading with fallen petals floating), plus closed buds. The petals are
    broad and pink-tipped.
  - **Edge:** reed clumps with cattails; the deck.
  - **Markers:** `PondWater` (the surface) and `PondArea` (where the koi swim).
- **Three koi** (`koi_a/b/c`: kohaku, ogon, showa): lofted bodies with fins, forked tails and eyes, in vertex
  colours.
- **In the game:**
  - `PondLife` (added by `PlaceBase` to any model with a `PondArea`) gives the water `pond_water.gdshader`. It's
    see-through and refracted by its ripples, closing into dark green with depth, catches the sky at grazing angles,
    glints in the sun, and is dimmed at night.
  - It swims 11 koi (each its own size, depth and pace) in slow wandering loops; `koi_swim.gdshader` bends their
    bodies in a travelling wave.
  - The ground shader gets holes (`holes`, `hole_yaw`) over ponds, so the bed below shows through the water.
- `ToonMaterials`: materials named `Real…` keep their true colours (no mossy grade), like `Crop…`.
- `--soft-farm-demo=… --pond`: the pond close, without the HUD or the place switch.
- Screenshots (local only): `docs/screenshots/realistic/pond_close.jpg`, `pond_mid.jpg`.

## D182 — The pond alive: lotus and weeds moving, little waves, sun and lamp reflections; a detailed lotus (10 Dec)
The owner: "add animation to the lotus and the plants under the water; the water should reflect the light from the
sun and the lights, plus a little wave". Then: "make the lotus leaves and flowers more detailed and realistic, like
the trees and crops; the leaves with growing stages and different greens". And: "the screenshots still show unneeded
parts; focus only on what we need".
- **Moving plants** (`PondLife._move_plants`): each piece moves in its own time.
  - Floating pads bob on the water and turn a touch.
  - Flowers, buds, standing leaves, young scrolls and funnels sway from where their stalk meets the water.
  - Weeds sway slowly and widely from the bed.
- **Waves and reflections** (`pond_water.gdshader`):
  - The surface is now a fine elliptical grid (24 rings × 72) carrying four travelling swells.
  - Its own `light()` gives sharp glints, plus a soft sheen, for the sun and for every lantern or lamp.
  - A cooler green-blue tint: real pond water, not the sandy bed's yellow.
- **A detailed lotus** (`real_pond.py`):
  - Pads: a finer sheet (12 × 48) with raised radial veins and a rippling rim, each in its own green (`PAD_GREENS`:
    fresh, blue-green, young yellow-green, deep) and its own notch.
  - Growing stages: young leaves rising rolled up like scrolls (`lotus_scroll`), half-unrolled funnels, mature pads,
    old yellowing ones.
  - Petals: finer (10 × 8), their tips curling outward, fine darker veins along them.
  - Seed pods with nine seeds set in their tops, and 32 stamens.
- **Focused captures:** a demo run for one subject (`--pond`, `--house`, `--trees`, `--kit`, `--plant`,
  `--factories`) skips the general farm tour. The pond run goes straight to the pond, and the place switch is hidden
  in every capture.
- Screenshot (local only): `docs/screenshots/realistic/pond_lotus_detail.jpg`.

## D183 — The lotus after the owner's reference; no stalk through a floating leaf (10 Dec)
The owner: "the lotus blossom doesn't look realistic"; "many lotus stalks grow through the leaves on the water"; and a
lotus reference, "the lotus should all look like this". The reference is saved uncommitted in
`art_source/ref/mood/d181/lotus_ref.png`, taken as a mood, never copied.
- **Leaves:** round with no notch (that is a water lily's; a lotus leaf has its stalk under its middle).
  - 16 float flat on the water.
  - 7 are raised high (0.35–0.85 m) on tall curving stalks, tilted every way, their rims ruffled, a fresh light
    green.
- **Curving stalks** (`curved_stalk`): a cubic curve bowed sideways, a little thicker at the water, under every
  raised leaf, flower, bud and seed head.
- **Flowers:**
  - A bowl of broad petals drawing to a point, in three whorls (7, 6, 5): the inner near upright, the outer opening
    wider.
  - A saturated pink, paler at the base, with fine veins.
  - The flat-topped seed head ringed by a fluffy collar of 60 stamens.
  - Each its own size and stage (opening, half, open, fading), one floating low on the water.
  - Pointed teardrop buds, and green seed heads nodding on their stalks.
- **Clearance:** every standing thing is placed only where its stalk clears every floating leaf (and the other
  standing things), so no stalk passes through a pad.
- Screenshot (local only): `docs/screenshots/realistic/lotus_v3.jpg`.

## D184 — The lotus leaves in a real lotus green (10 Dec)
The owner: "looks good, just make the green better".
- `PAD_GREENS` now holds a real lotus leaf's light, fresh, waxy greens: fresh, bluish bloom, young yellow-green and
  a little deeper (all lighter than before). The stalks are a lighter green to match.

## D185 — Tilled and untilled plots look different (10 Dec)
The owner: "why does the tilled plot look the same as the untilled one?" (the ridges were 3 cm high).
- `field_plot_small` (`lookdev_models.py`), realistic:
  - A frame of rough planks of different widths and heights, with stakes at the corners.
  - Tilled (`Ridge*`): four deep rounded furrows of dark, moist, freshly turned soil, lumpy, with clods.
  - Untilled (`Untilled*`): a flat, hard, pale, dry crust, lumpy, with small stones and a few weed tufts.
- `GamePlay._show_tilled` shows one or the other, and always sets them the first time.

## D186 — Clear water with life in the rivers and lakes (10 Dec)
The owner: "update the water in the market and the farm: clear and see-through like the fish pond, with fish, water
animals, plants, lotus".
- **Clear water:** `clear_water.gdshader` is the pond's water plus ripples drifting with the flow and a soft foam line
  at the shore.
  - `LookDev._water()` gives it to every river and lake (and the far water) when the realistic look is on.
  - It takes the river's flow from its material; the lake's water is deeper and closes in more slowly.
- **Life** (`RiverLife`, added after the terrain's water, placed from the terrain's depth below the water level):
  - 40 koi wander slow loops in the deeper water.
  - 28 lotus clumps sit in the shallows by the banks (`lotus_cluster_a/b/c`: 8–14 pads of every size, raised leaves,
    flowers at random stages, buds; each clump turned and sized its own way; pads bob, flowers sway).
  - 120 waterweed clumps grow on the bed (`weed_clump_a/b`), swaying.
  - 10 spot-billed ducks (`duck_a`, karugamo: mottled browns, a yellow-tipped bill, a blue wing patch) paddle and bob.
- `--soft-farm-demo=… --water`: the water and its life, only.
- Screenshots (local only): `docs/screenshots/realistic/water_*.png`.

## D187 — Fewer buttons on the screen (10 Dec)
The owner: "too many buttons on the screen, can we minimise them?"
- **Dock:** it keeps the main five (Tools, Orders, More, Shop, Build).
  - Storehouse, Today, Staff and Books open from **More** (a row above the dock, closed again by any choice).
  - More shows a dot when something waits inside (today's tasks).
- **Farm tool bar:** on demand. Tools opens and closes it, and it stays while something is in hand
  (`GamePlay.kit_open`). Closing it empties the hands.
- **Top right:** Turn left/right and Photo are small and caption-free (their tooltips say what they do); Menu stays.
- **Chapter goals:** folded to their title until opened.
- **Market button:** smaller.
- "Tools" and "More" are translated into the nine languages.
- `--soft-farm-demo=… --hud`: the play screen with its buttons.
- Screenshot (local only): `docs/screenshots/realistic/hud_fewer_buttons.png`.

## D188 — The store's buy window, like Hibi Town's (10 Dec)
The owner: "improve the store, make it like Hibi Town's store modal and buy, with details and action buttons (add
quantity…)".
- `BuyPopup` (`src/ui/game/buy_popup.gd`), after Hibi Town's (one way to buy from an item card), in the lantern-night
  look. It opens on its own top layer, over the store's window.
  - The item's picture, its name, how many the player has, the unit and price, and what it is (grow time and
    harvest; what an item does; when a tree bears).
  - How many: −, the count, +, Max (as many as the coins allow).
  - The total, red with "not enough coins" when short; Buy is disabled then.
  - Cancel and Buy; the shade or Esc cancels.
- The store's seeds (by the packet, up to 20), farming items (up to 30) and saplings (up to 10) open it instead of
  buying on the card. The requests carry the count; saplings take one request each, the server deciding each.
- Its texts are in the nine languages.
- `--soft-farm-demo=… --store`.

## D189 — No Hibi Town cream buttons left: the game's own look everywhere (10 Dec)
The owner: "a lot of places still use Hibi Town's button layout, which doesn't fit the game's theme; change it".
- With the game's lantern-night look on (`UiStyle.night`, set by Places), the old cream helpers draw the game's own
  look, so every window, panel and button follows at once:
  - `UiStyle.button` and `style_button`: a night tag with cream words, glowing warm on hover. Its kind shows as a
    warm gold edge and a darker amber fill (primary, buy) or a red edge (danger).
  - `UiStyle.panel`: the night "small" panel.
  - `UiStyle.close_button`: the night seal's ✕.
- The labels already turned light on night (`ink`), and the frames were already night.
- `--soft-farm-demo=… --windows`: the storehouse, today's tasks, orders, staff and books.
- Screenshot (local only): `docs/screenshots/realistic/windows_night.jpg`.

## D190 — The workshops at work: moving parts, smoke, steam and fire (10 Dec)
The owner: "the workshops need animation while they are working".
- `WorkshopLife` (`src/world/farm/workshop_life.gd`), added by `PlaceBase` to every farm workshop's model, works
  while the workshop has a job in hand (`game.crafting`, started and not finished). Idle, everything stands still and
  the smoke, steam and glow die away.
  - The sweets kitchen's mallet pounds the mochi.
  - The feed mill's water wheel turns and its millstone grinds round.
  - The tofu press's lever presses down and up.
  - The sushi bench's banner sways.
  - Steam rises from the steamers, pots, tofu tank and tea trays.
  - Smoke rises from the chimney, the kiln and the tea stove.
  - A warm flickering firelight sits on the grill's coals, the kiln and the firebox.
- More surfaces take the real detail textures (`family_of`): kiln (plaster); hearth, stove, firebox, millstones
  (stone); steamers, drying trays (straw weave); tubs, buckets, the mortar and mallet, the press, counters (wood).
- `--soft-farm-demo=… --workshops`: every workshop at work, close.
- Screenshot (local only): `docs/screenshots/realistic/workshops_working.jpg`.

## D191 — Realistic bamboo; a demo for any one piece (10 Dec)
- `nature_bamboo_a` (`soft_trees.py`, now in its "build all"):
  - 10–14 culms, each its own height (2.8–4.8 m), thickness, lean and green (young fresh, old yellow-olive),
    segmented by paler swollen nodes every ~0.38 m.
  - From the upper nodes, twig sprays of narrow pointed leaves (3,360 leaves).
  - Young shoots (takenoko) and fallen leaves at the foot.
- `--soft-farm-demo=… --piece=<model name>`: one placed piece close, from two corners (checking any redrawn piece).

## D192 — The cast regenerated: one head size for everyone, smooth and detailed (10 Dec)
The owner: "fix the characters in Blender, redraw them; don't worry about triangles, increase them to 100,000–500,000
(right now ~10,000); make the colour right; or regenerate all characters with the same head size, with the face render
already (it differs now, and that is the main cause of the different face renders)".
- **Same head size** (`cast_character.py`): every person's head is now `SAME_HEAD_M` = 0.42 m tall in the world,
  whatever their class.
  - The head bone's scale is solved from the model's own chin and crown (`same_head_correction`, 0.7–1.4×).
  - The class still sets the body's height.
  - The helpers, pets and animals keep their class proportions, as do characters marked `keep_head`.
  - So the painted face card, sized from the head, renders the same on everyone.
- **Detail:** no reduction below the raw Tripo model (~10k triangles), and the body is smoothed by two levels of
  subdivision before the armature (applied at export, the weights carried through): about 220k triangles a
  character.
- The pipeline was re-run for the whole two-legged cast (86 with raw models).
- The regenerated files are the owner's art: not committed. A full backup of the previous files is in
  `art_source/backup_20261210_characters/` (uncommitted).
- Colour is not changed yet: the pipeline's flat repaint is kept, pending the owner's word on what looks wrong.

## D193 — The last decor plants in the realistic style (10 Dec)
- **Morning-glory bed** (`flowerbed_b`): vines spiralling up the bamboo canes, heart-shaped leaves along them, and 16
  trumpet flowers, each its own colour (blue, violet, pink), size and turn, with a white throat (no more cards).
- **Pampas grass** (`grass_tall_a`, susuki): 40 long arching blades, and 6–9 stems each its own height and lean,
  topped by silvery-beige plumes of fine drooping strands.
- **Potted fern** (`pot_plant_b`): 12 fronds of narrow leaflets along arching midribs.
- **Flower pots** (`pot_cluster_a`): hydrangea heads of florets, white daisy-like chrysanthemums, pink cosmos, on
  leafy stems.
- All four export with their vertex colours (`REAL_PLANTS`).
- **Sunflowers** (D193, same bed): a sturdy stem with big heart leaves drooping from it; a head facing out and a
  little up, with 70 seeds in the golden-angle spiral (darkest at the heart), green bracts, and two rings of pointed
  petals in mixed yellows; each flower its own size and tilt.
- (D192, after the run) The head's range is widened to 0.5–2.5× so no head is held back: 15 characters were
  re-run. Every person's head is now exactly 0.42 m; only the three kept on purpose (bakeneko, komainu, kappa) keep
  their own.
- The cast test was re-rendered (local only: `docs/screenshots/cast_regen/`): the faces render alike on everyone. In
  the line-up shot, the cast test scene's willow (twice as big since D163) stands in front of the front row.

## D194 — The cast regenerated on the new Hana: class heads, Hana-style faces, a cleaner rig, a gentler walk (10 Dec)
The owner (10 Dec): "this is Hana (`art_source/characters/_reference/hana_new.glb`); regenerate all characters with
Hana as the standard size; read docs/cast.md and scale each head by height, weight and age; the face in this new Hana
style too; re-rig all of them (hands, arms, shoulders do not look right); make the female walk look better."
Supersedes D192's one head size for everyone.
- **The new Hana** is her raw model now (`art_source/characters/c01_hana/raw/c01_hana_raw.glb`; the old one backed
  up in `art_source/backup_20261210_characters/raw_c01_hana/`).
  - She measures exactly her class's 4 heads with her ribbon left out (crown 0.93), so cast.md's class table (age and
    height) stands as written, anchored on her.
  - Tripo painted her face and carved it into the mesh. The pipeline paints the marks over in skin colour
    (`erase_painted_face`, column by column from the hairline, so the fringe keeps its paint) and relaxes the carved
    face smooth (`smooth_face`). Only the layered face card shows.
- **Heads by class and build:**
  - Each person's head is brought to its class's heads tall (`class_head_correction`).
  - cast.md's "Character:" build nudges it: a round, sturdy, broad or big build ×1.04; a thin, wiry or slim one ×0.97.
  - The head is resized **in the mesh, before rigging** (`resize_head`), not by the head bone. The Tripo heads are
    2.4–2.8 heads tall against classes of 3.8–4.25, so a bone scaled to half left the hair below the chin full size.
  - The resize: above the chin scales about the chin. Hair hanging below it scales across and down but keeps its
    depth, so it stays clear of the body. The T-posed arms (level with a chibi's chin) are never touched. The neck
    blends.
  - The helpers, pets, animals and `keep_head` characters keep their own heads.
- **Faces in the Hana style** (`paint_cards.py` HANA, `hana_style`):
  - Eyes: big rounded almond eyes set wide apart, and a thick upper lash line ending in three small spiky lashes.
    Also a thin full lower line, and a tall iris, darker at the top, with a soft pupil and a small sparkle.
  - Brows, mouth and colour: thin short arched brows, a small wide smile lower down, a warm lip.
  - Every two-eyed face gets it. Each keeps its own iris and brow colours, lids, marks and a softened version of its
    own eye size.
  - The face card is placed to match (`EYE_X` 0.235, `EYE_REACH`, `MOUTH_DROP` 0.25, with the card narrowed so the
    mouth stays on the face). The shader's eye centres moved to 0.265 / 0.735.
- **Rig:**
  - The arm bones lie along each arm's measured centre line front to back (`arm_y`).
  - Hair hanging over the torso below the armpit follows the chest, not the arms (`off_arm_follows_body`, the hair's
    colour read at the crown).
  - Hair lying along a sleeve stays with the arm: bound to the chest it stuck straight out (Akane). Clothes are
    never moved: a jinbei sleeve kept up as a flap (Kenta).
- **Detail:**
  - Textures are kept at 2048 px, with more of the model's own colour (the repaint keeps 60%, 28 colours).
  - No reduction below 60k triangles.
  - The subdivision is one level for dense models like the new Hana (about 200k triangles) and two for the ~10k
    ones.
- **The female walk** (`GAIT_FEMALE`): a shorter, lighter step (stride 1.12 legs) with the feet set down almost on one
  line, the swinging foot passing a little out. A softer bounce, the hips swaying and rolling 4° over the standing
  leg. The spine takes the roll back, so the shoulders and head stay level. The arms swing small and close.
- All character files are the owner's art and stay uncommitted. Only the pipeline, the painter and the shader are
  committed.

## D195 — The older cast restored, new Hana kept, lighter game (10 Dec)

The owner, 10 Dec: "The game is too heavy because of the load characters, can we reduce the resolution… I don't like
the new character generate, help me create an app where I can fix the rigs, animation and draw face myself."
- **Characters:** every character except Hana is back to the version from before D192 (the backup in
  `art_source/backup_20261210_characters/`). The cast went from 1.4 GB to 218 MB. Hana keeps her new model, rebuilt
  lighter: 15k triangles, a 1024 px texture, no subdivision (2 MB, was 21 MB).
- **Pipeline defaults:** no subdivision (`SUBDIVIDE_LEVELS = 0`), 1024 px textures. D192's 60k triangle floor is
  gone, so each character uses its own budget again.
- **Faces:** the Hana style is opt-in (`"hana_style": True` in `CAST_FACES`; only Hana). Her atlas carries a flag in
  cell 14's top-right corner, so `face_layers.gdshader` puts her eyes at x 0.265. The other faces keep 0.31.
- **Graphics setting** (Settings > Graphics, `GraphicsQuality`): the 3D is drawn at 60%, 75% (the default) or 100%
  and upscaled with FSR. Low also halves the shadow map. The UI always stays sharp.
- The owner fixes rigs, animation and faces in the Character Studio (D196).

## D196 — The Character Studio: the owner fixes faces, animation and rigs (10 Dec)

The owner, 10 Dec: "help me create an app where I can fix the rigs, animation and draw face myself to character".
A Godot tool scene, `src/features/lookdev/studio/character_studio.tscn` (run it with F6 from the editor). It is the
cast viewer with three workshops on the right.
- **Face** (`FaceCanvas`): paint any of the 14 layers of the face atlas on a big canvas, with the neutral face shown
  faintly underneath. Brush, eraser and colour picker, size, strength and hardness. Mirror (on by default), undo
  (Ctrl+Z, 40 steps), and copy one layer or a whole face from another character. A wide-set eyes (Hana) switch.
  - The 3D face updates while painting.
  - Save writes `assets/models/characters/<id>/face_<id>.png`. The game now uses this file instead of the copy
    embedded in the model (`CharacterFixes.face`), so a painted face shows without rebuilding the model.
- **Animation** (`CharacterAnimationFix`, `data/characters/animation_fixes/<id>.tres`): for each clip, a speed. For
  each bone, a turn about its own X, Y and Z, and how much of its own motion it keeps (0–2×). Mirror to the
  .l/.r twin.
  - `CharacterFixes.apply_animation_fix` rebuilds each shared clip from its untouched copy (meta `hibi_original`),
    so applying again never adds up. A slower or faster walk changes the walking speed with it, so the feet stay
    planted.
- **Rig:** the character stands in its rest pose with a dot on every joint. Drag the dots (Mirror moves the twin).
  Owner balls: click the body to say "this skin belongs to that bone". Save writes
  `art_source/characters/<id>/rig_fix.json`.
  - Re-rig runs `tools/blender/rerig_character.py` in Blender. It works from the exported model, not the raw Tripo
    one: the mesh, texture, face card and clips are kept. Each bone keeps its own axes (import `FORTUNE`), so clips
    and animation fixes mean the same turns.
  - The joints move, and the skin weights are made again (bone heat, after welding the UV-seam splits, which
    otherwise tear open in motion) or kept. Then the owner balls apply.
  - The old model is backed up to `art_source/characters/<id>/work/` first. The new model is shown at once, loaded
    with `GLTFDocument`, and the editor imports it when it gets the focus.
- Every save backs up what it replaces. Checked: a round trip with no changes gives the same clips, materials and
  joints. Hana with her elbows 3 cm lower walks cleanly.

## D197 — The cast re-rigged with automatic weights (10 Dec)

The owner, 10 Dec: Genzo's face was pulled down to his shoulders, Sakura's hair pulled down, and "fix this problem
to all the rest of characters".
- **The cause:** the older rigs bind big-head pieces (cheeks, side hair, hat brims) to the chest and upper arms. When
  the arms come down from the T-pose, those pieces stretch.
- **What didn't work:** patching single regions to the head with owner balls made boxy jaws and spiky shoulders.
- **The fix** (`rerig_character.py`, weights "auto"): the joints right (the head joint at the top of the neck, under
  the chin), then Blender's bone heat after welding the UV seams.
- **Applied:** 67 characters. Each was compared before and after, in idle from the studio's angle and in look, wave
  and walk.
  - Toshi stays as he was (a prop piece came loose).
  - The lantern, umbrella, cloth and kodama spirits are skipped (their whole body follows the hips).
  - Kenta's and Genzo's head joints are back under the chin, and the owner's other joint moves are kept.
- Backups: `art_source/characters/<id>/work/*.before_auto_*.glb`.

## D198 — Face parts in the Character Studio (10 Dec)

The owner, 10 Dec: "I should be able to adjust the position of the face parts like eyes, eyebrows, mouth, add
missing parts, options to select instead of drawing… also adjust the size". The Face tab has a Parts section
(`FaceParts`).
- **Pick a part:** Eyes (white, iris, lid, closed, happy and sleepy eyes together), Brows, Mouth (every mouth shape),
  Nose or Blush.
- **Sliders:** Up/down, Spacing (eyes, brows and blush, mirrored), Size, Width and Height. Every move starts again
  from the part as it was, so it never blurs.
- **Styles:** a grid of every different drawing of that part in the cast. A click puts it on this face (eyes bring
  their eye-position flag), which also adds a missing part. None removes it.
- Drawing by hand stays below, for touch-ups. Undo covers everything.

## D199 — Hana's painted face erased without touching her hair (10 Dec)

The owner, 10 Dec: "Hana face is not good removing the face, and it scratches the hair too".
`erase_painted_face` and `smooth_face` are redone.
- **The face is read in a front view on a fine grid.** Tripo keeps the face in many scattered pieces of the
  texture, so grouping marks in the texture could not tell an eye from the fringe.
- **Which marks go:** a group of non-skin marks that runs out past the face's outline is hair and stays. A group
  wholly inside is erased.
  - The outline at each height is the widest within a band, because a painted eye cut its row short.
  - A group of in-between colour lying mostly along the hair is a strand's soft edge and stays. Peeling those edges
    off is what thinned and scratched the fringe.
- **Only the exact texel under each erased point changes**, to the skin round it. Its neighbours in the texture can
  belong to another piece, such as the fringe.
- **Smoothing** (her carved eyes, nose and mouth) only happens near the erased marks and on skin, never within a
  short distance of hair. Smoothing the forehead had pushed the skin out over the fringe's strands.

## D200 — The face card's size on the head (10 Dec)

The owner, 10 Dec: "Why is Tsuru's face too small for her head, even when I max everything?" The parts' sliders
only move and size things inside the face card. Tsuru's card had been laid at about an eighth of her face.
- `rerig_character.py` has a new option, `"face_card": {"scale", "up"}`. The card is resized about its middle (seen
  from the front), moved, and each point is laid on the head again at the distance it had in front of it. The
  option is used once: the file forgets it after the re-rig.
- The studio's Face tab has a "Face on the head" section: Face size (0.4–4×), Face up / down, and Apply (Blender).
- Tsuru's card is now 3× its size.
- Yuki-onna's card had been laid at 1.4 cm, off-centre (her white hair is close to her skin colour, which confused
  the face measurement). It is now 12.5× its size, 3.2 cm to the side and 8 cm up. The face card can be moved
  sideways too ("side"; the studio's Face left / right), and Face size goes up to 15×.

## D201 — Lighter rendering of the realistic art (10 Dec)

The owner, 10 Dec: "The game is so laggy now… the render of the new realistic art is too heavy, can we reduce it?"
- **Measured** (1600×900, Medium): the farm drew 4.7M triangles at 21–35 fps, the market 3.1M.
  - The grass alone was 27,000 tufts × 60 triangles (1.6M).
  - The merged plant and building meshes were 1.1M, and had no levels of detail: `MeshMerge` rebuilt them without
    the ones the glTF importer had made.
- **The fixes:**
  - `MeshMerge` builds levels of detail for each merged mesh (`ImporterMesh.generate_lods`) and shares it between
    every copy of the same model, so loading is no slower.
  - Graphics (`GraphicsQuality`) now also sets: the detail threshold (`mesh_lod_threshold`, 12 / 6 / 2 px), the
    grass grown (45% / 70% / 100%), small plants' own shadows (High only) and, on Low, a cheaper soft-shadow filter.
- **Result, Medium:** farm about 13–16 ms (62–74 fps), market about 13–18 ms (54–74 fps), and the pictures look
  nearly the same as High. Low is about 11–12 ms. The grass and shadow choices take effect the next time a place is
  built; the detail threshold takes effect at once.

## D202 — Everything left flat redrawn in the realistic style, phase 1: plants (10 Dec)

The owner, 10 Dec, with screenshots of blob bushes, flat card flowers and a cosmos patch with paddle leaves: "objects in
the game that are flat and not redrawn in the realistic style, redraw all of them like the trees, crops, fish pond;
remember this for the next task; find every object not redrawn and redraw them all".
- **Inventory** (every world model rendered, `docs/screenshots/inventory_*.jpg`, local):
  - Already realistic: the trees, the crops, the pond and lotus, bamboo, grass, and the eight `REAL_PLANTS` decor
    models.
  - Still flat: the greenery built into the older buildings (`world_objects.greenery`: crossed picture cards and
    card bushes); the cosmos patch, card planters and pots, the weed and orchard cards, rocks and stepping stones, the
    duck, the farm props (hay bales, scarecrow, drying rack, shrine, firewood, trough, well, water wheel, signpost,
    storehouse), the town props (benches, barrels, crates, carts, fences, lanterns, banners, piers, basins, statues);
    and the lawn's generated wild flowers, mushrooms, reeds and bank stones.
- **Phase 1, the plants:**
  - New realistic models in `decor_objects.py`: `fern_clump_a`, `flower_clump_a` (cosmos, chrysanthemum, iris) and
    `farm_cosmos` (forty cosmos stems with needle leaves, in place of the paddle-leaf patch).
  - `RealGreenery.swap` (when a model is placed): a building's flat greenery cards and card bushes become these
    plants and the realistic azalea and hydrangea bushes, at the same spot and size. Grass cards go; the lawn grows
    there.
- Next phases: the farm props, then the town props, then the lawn's generated flowers, mushrooms and stones.

## D203 — The farm props redrawn in the realistic style (phase 2 of D202, 10 Dec)

A new `tools/blender/real_props.py` (exact sizes: no "plump" pass, no thickened poles) writes the same files the
old chunky props used:
- **Hay bales:** three pressed rice-straw bales, each its own shade, with loose strands, twine and straw on the
  ground.
- **Trough:** single planks with slanted sides, notched ends, splayed legs, iron straps, straw and grain in it.
- **Firewood:** split logs with bark and pale end grain under a plank roof, a chopping block with an axe, chips.
- **Rice-drying rack (hazakake):** crossed bamboo legs with nodes, a bamboo bar tied with rope, full rice sheaves
  with drooping grain heads.
- **Scarecrow:** a straw head tied at the neck, a cloth face, a woven kasa, an indigo kimono with a patch, straw
  from the sleeves.
- **Well:** a ring of stones one by one with a ledge and moss, a plank gable roof, a pulley, rope and a stave
  bucket.
- **Signpost:** a weathered post with a little roof, two pegged boards with brush strokes.
- **Debris:** a stump with roots and rings, a branch with twigs, rocks, weeds.
- **Shrine (hokora):** stone blocks, a latticed wooden shrine with a tiled roof, a red torii, two stone foxes with
  bibs, offerings.

Colours vary piece by piece in lightness, never in hue: stones stay grey, wood stays brown. Materials are named for
the game's wood, straw and stone detail textures.

## D204–D205 — The rest of the farm props and the town props, realistic (phases 3–4 of D202, 10 Dec)

In `tools/blender/real_props.py` (exact sizes; colours vary in lightness only), writing the same files as before.
- **D204, farm and nature:**
  - Stones: field rocks (noise-shaped faceted stones, never smooth blobs), border stones, stepping stones with
    walked flat tops, a dry-stone terrace wall.
  - Fields and garden: a rice paddy with seedling rows, an orchard mound with a stone ring and straw mulch, a dense
    clipped tea hedge with the new flush on top.
  - Water and pots: a mallard, sedge and cattail clumps, a plank planter of flowers, a bonsai pine on a stand.
- **D205, the town:**
  - Seating: plank, stone and red-felt benches, a teahouse corner with a ribbed paper parasol.
  - Goods and carts: straw-wrapped sake barrels with labels and a stave barrel, slatted crates of mikan and daikon,
    a daihachi handcart with spoked wheels and iron tyres, a rain barrel with a lid and ladle.
  - Stone and statues: a tsukubai with a bamboo spout, Jizo with a red cap and bib under a little roof, stone
    lanterns with lit windows and upturned roof corners.
  - Lights and banners: an andon, a sagging string of chochin, three nobori with stitched loops and brushed
    characters, glass wind chimes with paper strips.
  - Fences: plank, low bamboo with knots, tall bamboo blind.
  - Smaller pieces: driftwood with shells, a daruma shelf, an A-frame signboard, a floating lantern, a mooring post.
- **Still in the old style:** the larger structures (the water wheel, storehouse, order board, gate, piers and
  boardwalk, the plaster and stone walls, the komainu pair) and the lawn's generated wild flowers, mushrooms, reeds
  and bank stones.

## D206 — The lawn's scattered plants, realistic (phase 5 of D202, 10 Dec)

The lawn's wild flowers, mushrooms, bank reeds and bank stones were shapes made in code (`lookdev.gd`). They are now
four light realistic models from `real_props.py`, scattered by MultiMesh:
- `lawn_flowers_a` (daisies, clover, a violet; 123 triangles).
- `lawn_mushrooms_a` (two brown mushrooms of different ages with gills, a spotted fly agaric; 564 triangles; so fewer
  are scattered).
- `lawn_reeds_a` (sword blades and a cattail; 111 triangles).
- `lawn_stone_a` (a faceted stone; 80 triangles).

`Lookdev.scene_mesh` turns a model into one MultiMesh mesh, one surface per material with the world's materials, and
builds its levels of detail. Each model is made once.

## D207 — The larger structures, realistic (phase 6 of D202, 10 Dec)

In `real_props.py`, writing the same files as before:
- **Storehouse (kura):** a footing of stones one by one, plaster walls, a namako base of grey tiles with raised white
  joints, a tiled gable on roof boards, a studded plank door under a little tiled roof, a straw bale and a barrel.
- **Water wheel:** a board hut on stones with a plank roof. The wheel has two tube rims, sixteen spokes a side and
  paddles; its parts are named "WheelWood" so they stay under the "WaterWheel" pivot the game turns. A wooden
  channel with water runs on posts, with moss.
- **Order board:** weathered posts, a board of planks with pegged paper orders (red seals, brushed lines), a tiled
  roof, a stone step, a red lantern.
- **Small gate:** posts on footings, tie beams, a tiled roof, two slat doors (one ajar), a stone sill.
- **Boardwalk and piers:** deck boards with gaps on joists, round piles into the water, bracing, a rope railing,
  cleats, and on the pier's end a railed platform, a lantern post and coiled rope.
- **Walls:** a plastered tsuiji wall with a timber band and a tiled coping; a fitted stone wall with moss and a fern.
- Small roofs use `small_tile_roof`: boards under touching round-backed tiles. With gaps and nothing under them, the
  tiles read as a comb.
- **The komainu pair stays as it was.** Built from rounded shapes it read as a poodle, not a carved stone guardian; it
  needs a sculpted model (Tripo, like the cast).

## D208 — The buildings: their remaining cards made real (phase 7 of D202, 10 Dec)

The buildings already had real round tiles, thatch courses with cut straw ends, and wood, tile and thatch detail
textures (D179–D180). What was left was flat cards:
- **Plant cards:** `RealGreenery.swap` now swaps any plant card in any model (ferns and grass on the ridges, flowers
  round shops and stalls, gardens), whatever its node's name. Cards standing at one spot are one plant. Loose
  `leaves` cards stay, because they can be a small tree's canopy. Card bushes become an azalea only where they had
  azalea flowers, otherwise a hydrangea or a big fern, and are capped at 1.35×. All-azalea looked repetitive.
- **Thatch fringe:** each thatched eave's painted fringe card becomes `thatch_fringe_strip` (52 real straw strands,
  built in a card's own frame), at the card's exact place, tilt and size.
- **Rebuilding:** both happen when a model is placed, so every building gets them without rebuilding. Rebuilding
  all of `world_objects.py` would also overwrite the realistic well, storehouse, water wheel and order board it
  still has builders for.
- **The chunky pass on posts and beams stays** (the owner asked for chunkier frames in D124). It is the one
  remaining toy-like trait, to be asked about separately.

## D209 — The owner's list, part 1: hover, plants by buildings, footprints, farm banners, place buttons, marker size (10 Dec)

- **Hover:**
  - What is under the mouse is found by its own model: the mouse ray against each building's and field's meshes,
    boxes first, then triangles. It used to be the nearest centre within 2.6 m of the ground point. Clicks use the
    same pick, so what is highlighted is what is clicked.
  - The look is a steady soft lift of the object's own colours plus a cream outline round its silhouette (a second
    pass pushed out along the normals, 2.5 px at any zoom), on its solid parts only. No more pulsing orange rim.
- **Plants by buildings** (the owner: "too many flower bushes, they go through and cover everything"): the swap
  (D202, D208) puts at most four plants a model, the ones furthest out, none inside the building's solid body, 20%
  smaller.
- **Footprints** (the owner: "like Hay Day, just what is needed"): the ground shade follows the building's solid
  body (1.08× plus 25 cm, was the whole model's 1.35× plus 60 cm). The grass grows up to the walls and round the
  plants. The farm's workshops lose their packed-earth yards and edge stones.
- **Farm banners:** no signboard over the farm's roofs and no banner pole. The market keeps its shop signs.
- **Place buttons:** buttons that only work in one place show only there (`GameHud.ONLY_IN`: the Tools on the farm).
- **Markers:** the floating icons over fields and buildings stay fixed-size and are a third smaller.

## D210 — The owner's list, part 2: pen upgrades, working beat, gate sign, market fish (10 Dec)

- **Pen upgrades** (the owner: "upgrade the cows and chickens in their own window, like Hibi Town"): the coop's and
  barn's window offers the next size (→ 6 / 9 hens, → 4 / 6 cows) with its price, or the level it opens at. It uses
  the same request as the shop window's card.
- **Working beat** (like Hay Day): while a workshop works, the whole building breathes in a steady soft squash and
  stretch from its base (about one beat a second), easing in and out, on top of its moving parts, steam, smoke and
  glow (D190).
- **The market's name** (the owner: "a design attached to the art, in a Japanese-style font"): a carved signboard
  hung by cords in front of the gate's lintel, under its roof. It is a dark lacquered board in a wooden frame with
  the name and status brushed in gold, in Yuji Syuku (Google Fonts, OFL, `assets/fonts/sign/`), with Nunito as the
  fallback for other scripts. Readable from both sides.
- **Fish in the market's river and lake:** 90 koi (was 40), 1.4–2.4× as big, swimming 12–28 cm under the surface
  within 9 m of a bank, where the camera sees them through the clear water. They used to sit deep and spread over
  the open sea.

## D211 — People walk on the ground and over the bridges (10 Dec)

The owner: "characters walk on the water or under the ground; they must walk on the ground and on the bridges instead
of going through them (except spirits that don't walk)". A character used to keep the height it appeared at.
- **Each step,** a walker stands on `PlaceBase.walk_height(x, z)`: the terrain, or a bridge's, pier's or boardwalk's
  deck where there is one, eased over a few frames. A spirit's hover rides on top.
- **The decks** are a 25 cm grid of the near-level upward faces of models named for bridges, piers, boardwalks,
  decks, jetties or quays. It is built when first asked and again after anything is placed.
- **The market's townsfolk** never take a link of the walk network that crosses water without a deck (checked every
  50 cm). They keep to the line where their usual side step would land in water.
- **Measured** over a minute of the market: 0 samples in water (one before), and 9 of 5,975 briefly off the surface
  while stepping onto a deck.

## D212 — The weather lies on the world (10 Dec)

The owner: "when the weather happens, buildings, tiles, rivers, lake, sea, ground need that look too, like snowing,
raining, leaves falling, like Hay Day". Three global shader values (`snow_cover`, `wetness`, `leaf_cover`, 0..1) are
eased by `Weather._cover`, and read by `src/world/toon/weather_cover.gdshaderinc` in the soft, toon, ground,
grass-blade and both water shaders.
- **Snow** settles over about 2½ minutes and melts over about 7. It whitens what faces up: roofs, ground, paths, tiles,
  decks and ledges. It starts patchy, then lies thick. Plants and crops take a light dusting only (`snow_take` 0.35),
  lawn blades whiten from the tips down, and water turns colder and greyer.
- **Rain** wets things in about 20 s and dries over about 2 min. Surfaces darken and grow glossy, a few small dark
  puddles form on flat ground, and rings spread on rivers, the lake and the sea where drops land.
- **Autumn leaves:** fallen leaves gather on the ground and in the lawn (red, orange, gold and brown, thicker in some
  places). The falling leaves and sakura petals are now real shapes (a veined pointed leaf, a notched petal) instead
  of round discs.
- **Never on characters or item icons** (`snow_take` 0 when built without the soft world): they stay dry and clean.
- Forced weather (captures) sets the cover at once.

## D213 — Real weather: under roofs stays dry, less snow and rain, drops land (10 Dec)

The owner, on D212: "keep the stall goods clean inside from snow; the snow is too much, the rain is too much; the
weather needs to look real, because later players will walk the market and the farm as a character in third person".
- **Shelter** (`WeatherShelter`): once, and again after anything is placed, the place is drawn from straight above
  for one frame. The pass turns depth into the height of the highest thing at each spot (240 m square, about 16 cm a
  pixel), published as the `shelter_map` global.
  - A surface more than about 0.7 m under something (a roof, an eave, a parasol, a tree) takes no snow and no wet
    look. Goods on shelves, floors under eaves and the ground under trees stay clean and dry.
  - Characters are drawn on layer 2 and left out of it, and so is the weather itself.
- **Goods never take snow,** even on an open shelf: food, fish, bowls, plates, cups, jars, pots and bottles
  (`ToonMaterials.is_goods`).
- **Less snow:**
  - Patches with broken, grainy edges, where the green blades poke out of the lawn. The even white powder is gone.
  - At most 34% cover (light) or 52% (heavy); it was 70% or 100%.
- **Less rain:** the wet look is half as dark and glossy as before, puddles are rarer, and rings on the water are
  smaller and fewer.
  - The streaks are thin (2 cm), faint and fade at both ends, like real rain. They were 7 cm white bars.
- **What falls lands:** rain and snow stop on the roofs, trees and ground under them, through a particle height field
  that follows the camera in 6 m steps. Each raindrop makes a small splash. Nothing fades in front of the lens until
  within 1–3 m (near enough for a walking view later).
- Measured: 60 fps (the cap) in clear weather, rain and snow at the market.

## D214 — Hover only a bit brighter; snug pens, small sites, plants against the walls (10 Dec)

- **Hover** (the owner: "I don't like the new hovering effect; keep the object's original colour and shadow, just a
  bit brighter"): the hover pass reads what is already drawn on the object (lit and shadowed) and adds 35% of it back,
  about 12% brighter on screen. It has no outline, tint or light of its own; `hover_outline.gdshader` is gone. A
  multiply pass was tried first, but it could not go above 1 and came out darker.
- **The ground of the factories, coop, barn and pond** (the owner: "too large, make it close"):
  - **Pens:** the coop's pen is 4 × 3 m (was 9 × 6) and the barn's 6 × 3 m (was 12 × 7), right in front of them,
    fenced with a new 1 m segment (`fence_wood_short_a`, `real_props.py`). The pens use exactly as many fence pieces
    as before (12 and 16), and the countryside's greenery is laid out from the old pen sizes. Only the 28 fences, the
    hay bale and two troughs (moved inside) change: every piece keeps its index, so saves are unaffected. The animals
    roam the new pens (`FarmLife.PENS`); the no-long-grass areas follow the pens.
  - **Build sites:** a farm building's site (the market's 5 × 4.4 m lot) is drawn at 60%, 3 × 2.6 m.
  - **Plants by a building:** at most 3 (was 4). They are the nearest ones (it was the furthest), each pulled in to
    stand about 0.35 m from the building's walls, and at most full size.

## D215 — Lighter art: characters' pictures at the level's size, lighter pond, lighter Low and Medium (10 Dec)

The owner: "the game is still very laggy because of the high quality HD art; reduce the resolution of the art". What
was measured (Medium, 1600 × 900, this Mac):
- 52–54 fps; game scripts cost about 1 ms of the frame, drawing the 3D world 12–14 ms.
- 1–2% of frames took 40–150 ms.
- Textures in use: 426 MB, about 350 MB of them the characters' pictures (1024 px, uncompressed, 4 MB each).
- The fish pond alone: 335,000 triangles, 150,000 of them its 49 rim stones.
Done:
- **Characters' pictures** (`TextureBudget`, in play only; the studio keeps full size): their painted colours and face
  atlases are drawn at 256 px on Low, 512 on Medium, 1024 on High. A picture inside a model is shrunk in place, so the
  full one leaves memory. Textures in use: 426 → 115 MB; video memory at the market 1.37 → 1.10 GB, farm 540 → 432 MB.
- **Fish pond:** the rim stones have 2 subdivisions (was 3) and the pebbles 1 (was 2); they look the same from the
  farm camera.
- **Water plants** in the market's river cast no shadow (118 shadow draws, under water anyway).
- **Low / Medium / High:**
  - Sun shadow map 1024 / 2048 / 4096 (was 2048 / 4096 / 4096).
  - Grass 30% / 50% / 100% (was 45 / 70 / 100).
  - Bounce light (SSIL) only on High; no corner shade (SSAO) on Low.
- **Result at Medium:** the farm went from 52 to 83 fps, the market from 54 to 84 fps.
- Running from the editor costs more: the editor draws its own 3D view at the same time. For the real feel, close
  the 3D scene tabs, or run the exported game.

## D216 — Farm fence, no orchard plots or default fruit trees; land to rent on signboards; pharmacy, school, more town life (10 Dec)

- **Orchard plots gone** (the owner: "remove this", pointing at the empty dirt circles): since D129 trees are planted
  on any free grass, so the six orchard plots are hidden unless one already has a tree (that one stays with its tree).
  The pieces stay in the layout, so saves are untouched.
- **No fruit trees among the farm's default trees** (the owner: "they can be planted by the player"): the default
  greenery's persimmons became ginkgos and its plums pines, in the same nine places. The market's seeded plum is a small
  round tree in new games.
- **The farm's fence** (the owner: "add fences around the farm to separate it from the outside"): a wooden fence round
  the meadow at the foot of the hills, garden gates where the lane leaves at each end, and gaps where the stream runs
  through. It is part of the land (`FarmBase._build_boundary`), not a piece, and merged into one model.
- **Renting land** (the owner: "how do I rent new land?"): renting used to be only in Build > Land.
  - Every plot of land the player doesn't own now has a tatefuda notice board (`tatefuda_rent_a`). It stands at the
    plot's side nearest the town, facing it, with 貸地 and the price (or the level) brushed on in Yuji Syuku, and
    "Land for rent · <name>" over it.
  - Clicking the board opens a small window: **Rent this land**, the same `buy_plot` request. The board goes once
    the land is rented (`LandSigns`, `GamePlay.open_rent`).
- **New town buildings** (the owner: "add more default decorations and buildings to the market, like a pharmacy where
  the doctor is, schools… make it look beautiful"), both Services in the build menu:
  - **Pharmacy (kusuriya)** (`town_kusuriya`, 4 × 4 cells, 450 coins, level 4): a wall of a hundred herb drawers with
    brass pulls, a counter with a stone grinding mortar, jars, paper packets and scales, a gilded gourd sign hanging
    from the eave, a green noren and a rack of drying herb baskets.
  - **Terakoya school** (`town_terakoya`, 5 × 5, 550 coins, level 5): a raised hall with a veranda, rows of low
    desks with inkstones and brushes behind open shoji, a teacher's desk under a scroll, a hip-and-gable roof, a
    school bell in a little roofed frame and a signboard.
  - **Seeding:** once in every game (`GameState.town_extras`, `MarketWorld._seed_extras`), new and old, where there
    is room and never on what the player built:
    - the school on the open ground by the dirt lane, the pharmacy beside the town hall;
    - 20 more decorations along the streets and round the plaza: lanterns, a lantern string, red tea and stone
      benches, wind chimes, a planter and flower pots, banners, a tall stone lantern, a stone basin, a jizo, a daruma
      shelf, an azalea, a hydrangea, a sakura and a maple.
- **Open:** the cast has no doctor yet; the owner is asked which character it is.

## D217 — Midori-sensei keeps the pharmacy (10 Dec)

The owner, on who the pharmacy's doctor is: "it is the sensei" (Midori-sensei, `c19_midori`).
- **Keepers:** a building piece can name a keeper (`BuildPieceData.keeper`; the pharmacy's is `c19_midori`). While
  the building stands, she is out by day at its front, beside the door and facing the street
  (`MarketWorld._add_keeper`). She leaves when it is moved or stored.
- **Only one of her:** she is counted as present, so she doesn't also stroll with the townsfolk or come shopping as a
  customer while she is at work (`MarketVisitors._shopping`). She keeps her customer story.
- `docs/cast.md` notes her as the town's doctor.

## D218 — Bridges stand on built-up banks; markers are a size in the world (10 Dec)

- **Bridge ends** (the owner: "fix the land at the bridge's two ends, make it look connected like a real bridge"):
  - At each end of a bridge whose deck stands above the land, the bank is built up in the land itself
    (`WorldTerrain.banks`, from `PlaceBase.bank_bridge`). The land rises to the deck's end height along a strip as
    wide as the bridge and 3 m long, then eases back into the ground over 3.2 m. Grass and paths run up onto the
    bridge; the land is redrawn once after.
  - The deck's real end is found by walking out from the middle while there is deck above the land as made. The
    bridge's box is not used, since it includes the end stones and piers. Each bank is keyed by its bridge, so
    rebuilding never adds up.
  - Works for the market's bridges, placed or built, and the farm's. A first try with stone-walled slabs looked like
    concrete and was dropped.
- **Markers and signs** (the owner: "the text and icons are a fixed size when zooming; make them one size: smaller
  when zoomed out"; D209 had made them fixed): the markers over fields and buildings, their red badges, the boat's
  order sign, the land-rent signs and the build overlay's plot prices are now a size in the world. That is the size
  they had on screen at the usual camera distance (`GamePlay.MARKER_AT`, 36.8 m), so they shrink as the camera zooms
  out. The tutorial's pointer stays fixed so it is never lost.

## D219 — Game flow v5, phase A: the market never closes (10 Dec)

The owner: "the market will keep open day and night, not opened by the player; the time in the game keeps running; the
customers depend on the stalls, the homes and the decorations". The plan for all five phases is in
`docs/game-flow-v5.md`, with the owner's choices: 24-minute days; while away, sales only with sellers; Hay Day
materials (drops, tools for obstacles, gathering spots kept); a toast at each day's end.
- **The market's day is the game clock's** (`MarketRules.game_day` / `day_start` / `hour_of`, pure functions of UTC
  matching GameClock). It starts by itself (no Open or End market). The sign shows "Day N · time" and fills as the day
  goes; tapping it opens the last finished day's report.
- **At midnight, by itself** (`end_day`, `GamePlay._end_days`):
  - the sellers' wages are paid (a full day's, no debt);
  - the record is kept and a fresh one started;
  - a toast gives the day's takings, sales and wages.
  - The goods stay on the shelves; orders keep their own timers.
  - Days missed while the game was closed close one by one (the last 3 keep records).
- **While the game is closed**, only stores with a seller sell (from their stock).
- **The light follows the running clock** (no session hour); the place menu's hour preview still works.
- **The crowd grows with the town** (`MarketVisitors.pull`): each place to buy counts 1.5, each resident 1, each 15
  atmosphere 1. At most 2 + pull people (3 more on fair days, 30 at most), arriving more often as the pull grows.
- **Tutorial:** the "open the market" step passes by itself; its words now say the market is open day and night.
- **Tests:** `test_market_day.gd` rewritten for v5 (always open, the days follow the clock, wages at the day's end,
  goods kept, away sales only with sellers).

## D220 — Game flow v5, phases B and C: only hired sellers serve; shops any time (10 Dec)

The owner: "only hired sellers serve" (no stall serves on its own at any level).
- **Without a seller** the player serves every line by hand: click a waiting customer, or "Serve the next" in the
  stall's Queue tab.
  - Restaurants too: they used to seat their guests by themselves. Now the player seats the next ("Seat the next");
    the guest eats and pays at the table. With a seller, a restaurant seats by itself (`MarketVisitors.seat_first`).
  - The person marker over a stall now shows only when someone waits and there is no seller to serve them.
- **Hired sellers** serve, restock to the setup and take orders by themselves, and are paid every day at midnight
  (D219). The Staff tab says so.
- Orders are still taken by hand (or by a seller).
- **Phase C** needed no new rule: with the market always open, the Setup tab (goods, quantities, prices: lower,
  suggested, higher) works at any moment, and the shelves are filled from the storehouse whenever the player likes.

## D221 — Game flow v5, phase D: weather and season decide what sells; weather tips (10 Dec)

The owner: "the customers' needs depend on the weather and the season (rain: umbrellas); the weather tips tell the
player what to prepare". `Demand` (pure functions of UTC: the weather is drawn per real hour, known in advance):
- **Wanted goods:** each weather has its list (rain: hot udon, hōtō, clam soup, tea; snow: hōtō, udon, hōjicha, imo
  yōkan, sweet potato; blossom: dango, strawberry daifuku, matcha, onigiri; falling leaves: sweet potato, kabocha,
  persimmon, senbei, mikan), and so does each season.
  - Wanted goods sell for 25% more (`sell`).
  - Customers pick them first.
  - Stalls holding them draw three times the customers (`MarketVisitors._choose_store`).
- **Town businesses** in their weather earn double tips (`tip` gets the business's id): the umbrella shop, bathhouse
  and noodle shop in the rain; oden, bathhouse, izakaya and sake in the snow; dango café, sake and flowers in the
  blossom; yakitori, tea and pottery among falling leaves; fans and kites, goldfish and masks on clear summer days.
- **Weather tips:** the HUD's clock shows the season and weather, "Wanted: …" (three goods), and "Next hour: …" when
  the weather will change. A stall's Setup tab says which of its goods sell for more today.
- There is no "home goods" family yet (umbrellas are the umbrella shop's business, not stock). Goods to stock for it
  would come with its own workshop.
- **The market sign:** "Day N" counts the player's own market days from 1, and its button reads **Day report** (it
  opens the last day's report).
- Tests: `test_demand.gd` (rain wants hot soups; a wanted good fetches more; double tips; the next hour told). The
  special and price tests multiply by the weather's factor.

## D222 — A calmer HUD: four buttons and one Menu (10 Dec)

The owner: "improve the buttons and the menu: there are too many buttons; it isn't professional at all, too
complicated".
- **Top right:** only the clock pill (time, season and weather, the weather tip) and today's tags under it. The two
  turn buttons and the photo button are gone (the view turns with Q / E or a right-drag; Photo is in the Menu), and
  so is the gear.
- **Bottom centre:** the dock keeps **Orders · Menu · Shop · Build** (and Tools on the farm). **Menu** opens one tidy
  card (a 3 × 2 grid): Storehouse, Today, Staff, Books, Photo, Settings. It closes with any other pop-up; Esc still
  opens the settings.
- **Bottom left:** the day sign is small ("Day N · time" and its ring). Tapping it opens the day's report; the
  separate button is gone.
- Screenshot: `docs/screenshots/hud_clean.jpg`.

## D223 — Game flow v5, phase E: Hay Day-style materials (10 Dec)

The owner: "collect materials the way Hay Day does"; they chose random drops, obstacles cleared with tools, and the
gathering spots kept (`Materials`).
- **New items** (kind MATERIAL; 3D icons and line icons): plank, nails, rope (building), land deed, and the axe, saw
  and pickaxe (tools).
- **Drops:** the rules roll them, seeded by the request (never made up by the game), from:
  - a harvest 8%, a workshop's goods collected 12%, a customer served 4%, gathering 10%;
  - weights: plank 30, nails 26, rope 20, axe 8, saw 6, pickaxe 6, deed 6.
  - The answer carries "drop"; the item flies to the storehouse with "Found: …!".
- **Upgrades** of buildings (market and farm) take materials as well as coins: Lv1→2 a plank and a nail; →3 3 planks,
  2 nails, a rope; →4 5, 4, 3; →5 8, 6, 5. The bubble shows them as icons with have/need; the stall window and the
  workshops list show them as words.
- **Land** takes deeds: east town 1, lakeside 2, far bank 2, east hill 3, temple hill 3, port 4. The rent window shows
  them.
- **Obstacles:** each plot not yet rented has 7 fallen logs, rocks or bamboo thickets. They are seeded once in every
  game (`TOWN_EXTRAS` 2) and are fixed pieces. Clicking one shows its tool and what it gives. On the player's own
  land, `clear_obstacle` uses up the tool and gives wood, stone or bamboo ×3 and 6 XP (and may drop more).
- **Kept:** the farm's gathering spots (wood, bamboo, stone that grow back).
- **Refusals** explain themselves: not enough materials, not enough deeds, the right tool needed, rent the land first.
- Tests: `test_materials.gd` (drops rolled by the rules, upgrades take materials, deeds for land, obstacles need their
  tool and your land); the loop and land tests give the materials they now need.

## D224 — Places sell by themselves; one line per customer; no district stars (10 Dec)

The owner: "remove the five stars on the market"; "when goods are on the stall, it sells by itself (depending on the
weather, decorations and customers), no selling by hand, but still show the day's sales history; one customer can buy
several goods"; "the only thing taken by hand is the orders over the NPCs' heads". This replaces D220's "only hired
sellers serve".
- **Every stall, store and restaurant serves its own line,** one customer every 8 s. A hired seller makes it quicker
  (6 s, faster with more and better sellers), restocks and takes orders, and is paid every day. Restaurants seat their
  guests by themselves.
  - There is no clicking a line, no Serve or Seat button and no "serve" marker. Clicking someone still takes the order
    over their head.
  - How much sells depends on how many come (stalls, homes, decorations: D219) and what they want (weather and
    season: D221).
- **One customer, several goods:** a customer takes one good, often two, sometimes three (the wanted ones first).
  - The sales log keeps a customer's goods as one line: who, when, each good with its count, the total paid.
  - The day's report counts every good.
- **Times on the logs** are the game clock's (the market's day starts at midnight); the old session hours are gone.
- **The district stars** ("★★★☆☆" over the land the player owns, in build mode) are removed.

## D225 — Townsfolk sit on benches and chat (10 Dec)

The owner: "characters can sit down where there are chairs, do some random things and interact with each other".
- **Benches:** when a townsperson pauses, 1 time in 5 they walk to the nearest free bench within 40 m and sit 8–18 s,
  then go back to the street. Benches are shared with the shoppers (`MarketVisitors._benches_taken`), so nobody sits on
  someone.
- **Chats:** about 1 time in 5, if someone else is standing within 2.6 m, the two turn to each other; one waves, the
  other waves or looks, for 3–6 s.
- Standing characters now turn to whatever they look at (`face_point`), not only while walking.
- Checked in a minute of play: people sat down and stood up again, and waves happened (29 samples).

## D226 — The orders window stays open; its badge means "ready to deliver" (10 Dec)

The owner: "keep the orders window open until the player closes it"; "only show a notice on the Orders button when an
order is ready to deliver".
- The orders window (`ActionPanel.sticky`) stays open through deliveries, gifts to neighbours, clicks on the world
  and other bubbles. It refreshes itself every half second; only its close or Esc closes it.
- The red badge on **Orders** counts only taken orders whose goods are all in the storehouse, and neighbours' wishes
  you can give now. Otherwise there is no badge.

## D227 — A lighter farm at night; lantern lights that stay on (10 Dec)

- **The farm at night** (the owner: "too dark at night"): the moonlight and the fill light grow up to 2.6× as night
  falls on the farm (`DayLighting.night_lift`; the market keeps 1). The fields, paths and buildings read at night,
  still blue and dark. Screenshot: `docs/screenshots/farm_night_lift.jpg` (left before, right after).
- **Lantern lights** (the owner: "keep the lights on even when the camera isn't there"):
  - the pool of real lantern lights is 32 (was 12), reaching 45 m from the camera's centre (more as it pulls back;
    was 28);
  - each light keeps its lantern as long as that lantern stays among the nearest (no re-sorting as the camera moves);
  - lights fade in and out over a third of a second instead of popping.
  - Every lantern farther away still lights the ground with its warm disc (D125).

## D228 — Rice paddies to buy; 売地 boards on the farm (10 Dec)

The owner: "show the buy-more-land sign for more plots, for rice and for normal plots".
- **Rice paddies:** four more paddies below the first four, added at the end of the farm's layout (every older piece
  keeps its index). They are locked and overgrown until bought, two at a time (300 coins at level 3, then 800 at level
  6: `MarketRules.PADDY_BLOCKS`, `buy_paddy`, `GameState.paddy_land`).
  - Planting checks the paddy is bought (`paddy_ordinal`). Clicking a locked paddy opens "Rice paddies for sale".
- **Boards:** a 売地 notice board (the land-rent board's model) stands on the first plot and the first paddy still to
  buy, with the price brushed on it (or the level it opens at) and "Land for sale" / "Rice paddies for sale" over it.
  It moves on as land is bought; clicking the plot or the board buys it.

## D229 — The land office: rent land from a map (10 Dec)

The owner: "a land rent building where the player can rent with the map, so they don't need to search for the sign".
- **The land office:** a kōsatsu notice board (the town notice board's model; build piece `land_office`, fixed) stands
  on the main street by the gate. It is placed once in every game (`TOWN_EXTRAS` 3).
- **Clicking it** opens the land office window (open until closed):
  - a map of every land plot from above: yours in green, for rent now in gold, not yet in grey, each with its name
    (`LandMap`);
  - clicking a plot selects it, and below the map are its price, deeds (have/need) and level, and **Rent this land**.
  - The plot boards on the land itself (D216) stay too.
- Screenshot: `docs/screenshots/land_office.png`.

## D230 — The coop, barn and fish pond windows like the factories' (10 Dec)

The owner: "make the cow, chicken and fish windows like the factories', with details and everything". `open_pen` is now
a window (it was a bubble):
- **Animals:**
  - a row with how many / room, the feed in the storehouse (red when none), **Feed all (n)** and **Collect all (n)**;
  - a place for each animal the pen holds, showing its feed when hungry, its product when ready, or the product faded
    with the time left;
  - the next free place shows the price of one more; click it to buy.
  - A line says what each eats and gives, and how often.
- **Upgrade:** the pen's room now, and the bigger pen's card with its price (or the level it opens at).
- Screenshot: `docs/screenshots/pen_window.png`.

## D231 — Music, ambient sound and Japanese voices (placeholders) (10 Dec)

The owner: "still no music or character voices? Add them: a Japanese-market music theme, and Japanese voices".
- **Music** (`tools/audio/generate_music.py`): synthesized here from math, no samples (docs/music-sound.md: generated
  placeholders until the composer's tracks exist).
  - Instruments modelled in code: koto, shamisen (with sawari buzz), shakuhachi (breath, vibrato), shinobue, taiko,
    temple bells, soft pads.
  - Composed from motifs in the yo scale by day and miyako-bushi at night, in a reverb room, looping without a seam.
  - Five tracks (74–89 s, Vorbis): market_morning, market_day (shamisen rhythm, festival flute, soft taiko),
    market_night (shakuhachi), farm_day, farm_night.
- **Ambient loops:** rain, night insects (bell crickets), wind chimes (fūrin).
- **What plays** (`GameAudio`, crossfaded by `Audio`, never restarted):
  - the market's morning track (5–11), day track (11–18) and night track;
  - the farm's day track (5–19) and night track;
  - ambient: rain in the rain, insects at night, wind chimes at the market by day.
- **Voices** (`tools/audio/generate_voices.py`): 12 voice sets × 8 lines (こんにちは！, いらっしゃいませ！, これください！,
  ありがとう！, わあ、おいしそう！, お願いします！, やったー！, またね！).
  - Spoken by the macOS Japanese voices: children pitched up, elders in Grandma/Grandpa's voices, night spirits lower
    with an echo.
  - Each character's set comes from their cast entry (`tools/audio/voice_cast.py` → `data/audio/voice_cast.tres`, 72
    characters).
  - Spoken from where the character stands (3D), at most one line every 0.9 s and one per person every 6 s:
    - at the counter: これください (1 in 3);
    - after paying: ありがとう, or わあ、おいしそう for a wanted good (45%);
    - opening their order: お願いします;
    - an order delivered: やったー.
- **Licensing:** the music and ambient are ours, made from math. **The voices are placeholders:** Apple's system
  voices are not licensed for a sold game, so they must be replaced by recorded voice actors before release. The
  composer's tracks replace the music the same way (same ids in `data/audio/sound_library.tres`).

## D232 — Orders are taken by hand only (10 Dec)

The owner: "sellers stop taking orders, only by hand".
- A hired seller no longer takes customers' orders (it used to take Common and Uncommon ones for the player). Sellers
  serve faster and restock; every order over a customer's head is taken by the player. Orders a seller took in an
  older save are still delivered by them.
- **Geta (errands)**, whose job was delivering the sellers' orders, now delivers the player's own taken orders once
  their goods are all in the storehouse.
- The stall's Staff tab says so ("Orders are yours to take").

## D233 — Cute night music (10 Dec)

The owner: "I don't like the night music, it is creepy; make it cute, still Japanese style".
- Both night tracks are remade as gentle lullabies in the bright yo scale, instead of miyako-bushi with shakuhachi
  breath and low drones:
  - **market_night**: 78 bpm, a music-box melody (a toy-celesta tine, new in the generator) with koto and a soft
    shinobue, warm chords, a few bells;
  - **farm_night**: 70 bpm, a slower music-box lullaby over soft koto.
- Same loudness as the day tracks.
- **Play-test** (a stall placed and stocked in a new game, 100 s at night): it sold by itself to 7 customers, 3 of
  them buying several goods (one sales line each); 10 goods left the shelf, with 3 more in line; 15 voice lines
  played; night sales paid kitsunebi, as spirits do.

## D234 — A happier, crowded market sound (10 Dec)

The owner: "make the sound a happier, crowded market".
- **The crowd** (`market_crowd`, 39 s loop, the market's ambient by day, about 8 dB under the music):
  - a murmur of many voices, made from our own voice lines played backwards, pitched and muffled so no words come
    through;
  - wooden geta clacking on stone;
  - a few clear いらっしゃいませ calls from the stalls, and wind chimes now and then.
- **The day music** is happier: 118 bpm (was 104), the festival flute leading, a matsuri drum beat (don-don, ka-ka)
  and the chanchiki gong on the off-beats. The morning track goes up to 100 bpm.
- **Live calls:** every 6–12 s at the market by day, a hired seller or a shopkeeper (Midori-sensei at the pharmacy)
  calls いらっしゃいませ from their stall. Townsfolk who stop to chat say こんにちは (within the voice limits, D231).

## D235 — Japanese-style sound effects (10 Dec)

The owner: "now change the sound effects too". Ten effects made by `tools/audio/generate_music.py sfx` (from math, ours
to use; `assets/audio/sfx/*.wav`) replace the code tones in `GameSounds`. The tones remain only as the fallback for a
missing file.
- **coin** (a sale): gold koban coins clinking.
- **pop** (a harvest): a wooden "pon" with a leaf rustle.
- **chime** (an upgrade): a rising koto run, then a bell.
- **knock** (placing): hyōshigi clappers.
- **fanfare** (a goal or an order): taiko "don!", a festival-flute flourish and the chanchiki.
- **click**: a soft wooden tick.
- **bell**: a small fūrin.
- Three the game already asked for, which were silent: **wind_chime** (glass chimes), **rin** (a temple bowl) and
  **legendary** (a deep gong and a shimmer, for a legendary guest).
- Volumes per sound: a click soft (−10 dB), the gong a little louder.

## D236 — The tutorial for the self-selling market (10 Dec)

Two tutorial steps still described the old flow:
- **Step 6** said "click the first one in line to serve them". It now says "Customers line up at your stall, and it
  sells by itself. Watch your first sale!" (it still waits for the first sale).
- **Step 9** said "press End market" and waited for a day's record, which could take up to 24 real minutes, pointing
  at a hidden button. It now says the day ends at midnight by itself and its report is on the day sign, and it is done
  when the player goes back to the farm. The pointer shows the day sign.
- `TutorialDemo` follows the new flow. Played through: all 10 steps reached, the tutorial finished, back at the farm.

## D237 — Fewer hitches: background loading for walkers, a warm-up for spirit effects (10 Dec)

Following the owner's "the game is laggy" (D215 raised the frame rate). About 1–2% of frames still stalled for
40–140 ms. Measured in a window:
- Rendering stayed flat (~10 ms); the stalls were scripts, in the frames where a character first appeared.
- **The townsfolk** read a new walker's model from disk on the main thread (20–75 ms) and topped up to three at once:
  the 100–140 ms stalls.
  - Now `TownFolk._top_up` runs every 0.5 s (was 1.5 s). It asks for the next walker's model on a background
    thread (`ResourceLoader.load_threaded_request`) and builds one walker per check once the model is in. Customers
    already arrive with their models loaded (through their profiles).
- **Spirits:** the first spirit of each kind of effects stalled ~25–75 ms while its effect shaders compiled.
  - Now `EffectWarmup` builds one spirit per set of effects, tiny (2%) at the camera's focus, for four frames at
    start (behind the title), then removes them. Seven sets: glow, + foxfire, translucent, frost, float,
    lantern_glow, hood_glow.
  - Spirit arrivals measured 23–75 ms before, 11–23 ms after.
- **Tried and dropped:** loading all 86 characters in the background at start. It took 1.2 s, but added ~920 MB of
  video memory (three 1024 px textures each), worse for the Mac.
  - Shrinking the character textures on disk (import size limit 512) would save load time and memory, but means
    reimporting ~260 textures in the owner's character folders. Left for the owner to decide.
- **Result** (40 s of panning, market then farm, the place switch left out): stalls over 40 ms went from 12 to 2–4,
  and the worst from 139 ms to ~61 ms. Median 11 ms, p99 ~22 ms.

## D238 — Character textures imported at 512 px (10 Dec)

The owner: "yes, shrink the textures to 512" (asked after D237).
- **The change:** all 243 character pictures in `assets/models/characters/*/` (body colour, face, the Character
  Studio faces) now import with `process/size_limit=512`. The source PNGs, the `.glb` files and `art_source/` stay
  full size; only the imported textures are smaller.
- **Measured** with the real character files, all 86 characters loaded:
  - video memory 463 MB → 118 MB;
  - a character's load 17 ms → 9 ms (median).
  - A close-up at the nearest zoom still shows clean faces, eyes, patterns and the kitsune's mask.
  - At Medium the game already shrank them to 512 after loading (D215), so Medium looks the same. High loses its
    1024 characters.
- **Kept:** `test_character_textures_import_at_512` fails for any character picture not set to 512 (a new character,
  or a re-export with fresh .import files). The rule is in `docs/asset-pipeline.md` section 8.
- **A correction to D237:** the test copy's character folders were stale (they were left out of the sync). Its
  textures were packed in the models, uncompressed, which inflated D237's memory figure (~920 MB). The sync now
  includes them for this test. With the real files, some 40–90 ms frames remain while panning. They come with no new
  objects or scripts: rendering stalls that vary a lot between runs while the Mac is busy (load average ~6.8 with
  the editor open). Not chased further.

## D239 — Play-test of a market day's end; two fixes (10 Dec)

Played in a window with the clock moved to just before midnight. A stall was stocked, sold through the evening, and
the clock ran past midnight:
- **Works:**
  - the day closes by itself: the 11 sales go into its report and the new day starts empty;
  - the goods stay on the shelves;
  - the toast shows for ~7 s;
  - the report opens after the level-up card (one pop-up at a time);
  - a 売地 board's purchase floods the next paddies (300 coins, `paddy_land` 0 → 1).
- **Fixed:**
  - **Two of the same building** (two vegetable stalls) showed as two identical "Vegetable stall" rows in the
    report. `_place_names` now numbers them in layout order ("Vegetable stall", "Vegetable stall 2"); the stall's
    window title uses the same name.
  - **The day-end toast** counted coins only. The day ends at midnight, in the spirits' hours, so a night of
    kitsunebi read "0 coins earned". It now adds the kitsunebi ("120 coins + 31 kitsunebi earned").
- **Clicking a 売地 board** (a simulated click at the board's screen point) opens the buy window: header "Rice
  paddies for sale: 2 more" and the buy button. A first try missed because the probe sent game coordinates as window
  coordinates.
- **Fixed, found on the way: the light pool logged an error every frame at night** (`rich_light.gd`, D227).
  - `get_meta(&"at", null)` still raises an error when the key is missing (Godot treats a null default as none),
    and a freed light has no "at" (`set_meta(..., null)` removes it).
  - So every idle light of the 32 printed an error with a backtrace, every frame, while the evening and night
    lights were on: console noise, and slow.
  - Now `has_meta`. The same pattern is fixed in `open_front_demo.gd`.
  - The stutter it caused couldn't be measured afterwards: the Mac's load was ~14 at that moment (the editor
    reimporting the D238 textures). To re-measure when the Mac is quiet.

## D240 — A play smoke test; DayLighting's clock off the tree (10 Dec)

- **Fixed:** `DayLighting.hour()` looked up `/root/GameClock` from its own node. A place off the scene tree (the
  market while the farm shows) is asked for its hour by the visitors and the rush check, which logged "Can't use
  get_node() with absolute paths from outside the active scene tree". It now goes through the main loop's root.
- **`tools/smoke_play.sh`** (with `tools/smoke/smoke_play.gd`): a new game played ~45 s in a window in the test copy:
  the market with the camera panning, then the farm. It fails if the game logs any error on the way, leaving out
  engine noise (Metal fence waits in the first frames, the audio device, what is held at exit). It also prints
  frame times.
  - Unit tests can't see errors that only happen while playing. D239's light pool and this clock error went
    unnoticed for hours. Run it after `tools/run_tests.sh`.
  - Now: no errors.
- **Frame times can't be trusted on the Mac while other things run.** Identical runs gave 9 and 92 frames over
  40 ms (load average 5–8 with Cursor, a virtual machine and the editor open). The median stays 11–14 ms.
  - Stutter is to be judged on a quiet Mac, or on the Windows PC.
  - D237's and D239's gains were measured, but the absolute numbers swing with the load.

## D241 — Staff play-tested; the report speaks of days, not market sessions (10 Dec)

- **Play-tested, in a window, across midnight:** a vegetable stall with a small setup (3 daikon, 3 cabbage), Okane
  hired and assigned to it, Geta hired, and Fumi's order taken by hand with its goods in the storehouse.
  - Geta delivered the order within ~15 s.
  - Okane kept the shelf topped up to the setup from the storehouse while the stall sold every few seconds.
  - At midnight the wages were paid (25 + 14 = 39 coins), shown in the report's spending (with the hiring) and in
    the toast.
  - Nothing to fix.
- **Wording (v5: the market never closes):**
  - "The next market" → "Tomorrow";
  - "Profit of the market day" → "Profit of the day";
  - "against the last market" → "against the day before";
  - "The market was open 24 min · since the last report" → "The whole day, midnight to midnight: money in and out";
  - the stall's "Same as last market" → "Same as yesterday".
  - All 9 languages filled. The v4 session code (open/close market, "Dawn: the market day is over") no longer runs,
    and its texts were left as they are.

## D242 — The fish pond raises each open water's fish (10 Dec)

Found in play: since D127 (the farm's fishing spots became decoration) nothing gave carp, shijimi clams, nori or sea
bream.
- Six recipes couldn't be made (onigiri, norimaki, clam soup, carp kabayaki, smoked carp, tai nigiri), yet orders
  and the weather tips asked for them.
- Opening the lake (900) or the sea (2,000) gave nothing but the sea's port land.

The owner chose: "the pond raises them".
- **What the pond raises** (`MarketRules.POND_FISH`), all fed soybeans:
  - ayu, always (10 min);
  - carp and shijimi clams once the lake is open (15 min);
  - nori and sea bream once the sea is open (20 min).
- **Choosing:** the pond window has a "Raise:" row, the chosen fish in a gold frame and the locked ones greyed with
  "Open the lake first". The choice is a request (`set_pond_fish`).
  - Each fish fed raises the choice of that moment (`GameState.pond_raising`, slot → fish). Collecting gives each
    its own fish. The choice and the slots are saved.
- **Orders and recipes:** `OrderRules.can_make` asks for a fish only once the pond is built and can raise it, and a
  recipe only once its fish can be raised (onigiri waits for nori).
- **Smaller fixes:**
  - The Waters tab's note now says what each water gives (it promised a port and merchant ship that D132 had
    switched off).
  - Out of soybeans, the hint says to grow them (it said "make it at the feed mill").
- **Tests:** `test_the_pond_raises_each_open_waters_fish`; `test_waters` updated (ayu orders need the pond).

## D243 — No memory leak; the game slows down in the background and caps at 60 fps (10 Dec)

The owner: "my Mac is so laggy when the game is on, the game lags too; check for a memory leak".
- **No leak.** Five minutes of play in a window, switching market ↔ farm every minute, sampled every 20 s:
  - game memory 688 → 695 MB, video memory 548 → 547 MB, objects ~57,900 → ~59,300, resources flat;
  - one step at minute 4 that didn't grow again;
  - ~11–13k "orphan" nodes: the hidden place, kept off the tree for fast switching (steady).
- **The real load:**
  - ~1.2 GB of the Mac's shared memory (game + video) and 55–75% of a CPU core at 60 fps;
  - the game never slowed down behind other apps, and nothing capped its frame rate (a 120 Hz screen drew twice
    the frames).
- **Now** (`Places`):
  - 60 fps cap while playing (`PLAY_FPS`);
  - 10 fps while another app is in front (`BACKGROUND_FPS`, on `NOTIFICATION_APPLICATION_FOCUS_OUT`). Timers are
    real time and the music plays: only drawing slows.
  - Measured: 64% → 19% of a core in the background (and falling), 6× fewer frames for the GPU; back to 60 on
    focus.
  - Test runs and scripted captures pass or imply `--keep-speed` (their windows are usually behind).
    `tools/smoke_play.sh` passes it.
- **The Mac itself:** 16 GB, with ~12.5 GB wired and ~110 MB free during the check. A virtual machine
  (`com.apple.Virtualization`) was running earlier, and a VM's memory is wired. With the editor and the game both
  open as well, macOS has little room left and compresses and swaps. Worth checking Activity Monitor → Memory for
  the VM's app.

## D244 — Kitsunebi becomes 心付け kokorozuke, tips from any customer (10 Dec)
The owner asked whether to keep the night currency or turn it into random tips from any customer with a
notification. Decision (Claude, for the owner): coins stay the main currency; kitsunebi is retired and becomes
kokorozuke, tipped at random by any customer (rarer tiers and spirits more often), shown as a notification, spent on
rare seeds and trees, rare decorations, trader-ship goods and a few premium upgrades; saved kitsunebi convert 1:1.

## D245 — The farm makes ingredients; stalls cook counter food (10 Dec)
The owner: ramen, sushi, takoyaki, gyoza and similar should be recipes of their stalls, not farm factories (except
the vegetable stall). Rule: if it keeps or is an ingredient, the farm makes it; if it is eaten hot or fresh at the
counter, the stall cooks it. Counter-food factories are removed; ingredient workshops expanded. Table in
docs/requests/2026-12-10-owner-overnight-list.md 2.2.

## D246 — The owner's overnight list (10 Dec)
28 items (floating text, name plates, notifications, achievements, NPC stories, HUD and hide-UI, farm land signs and
placeable plots, rotation, farmhouse interior, ponds, land expansion, seasonal and rare seeds, rare customers' long
orders, grass ground, NPCs off water, tree bases, lake lamps, home move-in cards, pharmacy, the bansho guard post and
lost items, NPC fishermen, the boat store, ship schedules with notifications, the land office run by Ishida). Brief,
decisions and priorities: docs/requests/2026-12-10-owner-overnight-list.md. (Owner, written by Claude in chat.)

## D247 — No floating words over the world (10–11 Dec, overnight list item 1)
The owner: "remove all floating text over objects, it looks bad". Decision (Claude): what a harvest, sale, tip or
pick gives pops up as **its picture with a small number** (`PlaceBase.float_pop`), never words; marks like ♪, ♥ and
"…" stay. The billboard tags are gone: the merchant boat's "Orders (n)" is the orders line icon with its count, the
売地/貸地 boards lose their floating tags (the carved words on the boards stay: they are the board's art), and the
market's plot prices are no longer floated over the land (the boards and the land office show them). Words moved to
a **small tooltip by the mouse** (`GameHud.world_tip`): a building's name, a board's purpose, a customer's name, the
boat's order count. "Resting" and similar states go to the toast.

## D248 — Name plates fit their text (11 Dec, item 2)
`RarityPlate.fit_text` measures with a `TextLine` (the shaping a Label3D uses, fallback fonts included), sizes the
plate to the text plus padding, shrinks 28 → 24 → 20 px for long names, then cuts with an ellipsis past 420 px. Test:
Russian and CJK long names fit.

## D249 — HUD layout and Hide UI (11 Dec, item 7)
Top left, one slim strip: level, coins / kokorozuke / atmosphere, the clock with one weather line (the wanted goods
and next hour in its tooltip), today's special. Top right: the notification bell, the Hide UI eye, Settings. Bottom
centre: one row of line icons with tooltips (Tools on the farm only, Storehouse, Orders, Shop, Build, Books, Today,
More); More holds Staff, Achievements, Photo, Town news. The place switch sits under the strip. **Hide UI**: the eye
or `H` hides everything except notifications, leaving a faint eye to bring it back; clicks on the world still work.
Build mode hides the row through `GameHud.set_dock_visible` (no more reaching into the dock's parents).
`Icons.round_button(..., line_only)` draws the line icon even when full art exists (the HUD only; D87's full art
stays everywhere else).

## D250 — Kokorozuke in the rules (11 Dec, item 3; applies D244)
Every sale pays **coins**, by day and by night (spirits too); town buildings' tips are coins. A customer may leave
**kokorozuke** at random on a sale or a delivered order: chance by tier Common 2% · Uncommon 4% · Rare 8% · Epic 14% ·
Mythic 25% · Legendary 40%, ×1.5 at night (spirits); 1 to 2 + tier/2 each (**first guesses**). Rare customers'
extras tip kokorozuke, and their gift can be kokorozuke. Upgrades now cost coins only (kokorozuke is for rare
things). The wallet stays saved under the old key `fox` (`GameState.kokorozuke` reads and writes it), so saved
kitsunebi convert 1:1 by themselves. Amounts in code read `%d心付`; `Money.t` shows 心付け in Japanese and the
language's word elsewhere (the old 狐火 marks too). New line icon `kokorozuke` (a tip envelope, pochibukuro).

## D251 — Notifications (11 Dec, item 4)
`Notifications` (data: types, merging within 20 s, settings in `game.prefs.notify`, Do-not-disturb, a list of 40)
and `NotificationStack` (view: three pooled cards top right under the bell, 5 s each, tap to jump; stays when the UI
is hidden). The bell opens the list (tap a note to go there) and a Settings tab (each type on or off,
Do-not-disturb, background alerts). Posting now: kokorozuke tips ("3 tips today" when merged), Rare+ customers
arriving (tap: the camera goes to them), an order with a minute left and one that ran out, workshop goods ready,
new residents; ships, lost items and achievements post as they land (D258–D261). **Background alerts**: Godot has no
desktop notification API, so "Alert me in the background" bounces the Dock icon / flashes the taskbar
(`DisplayServer.window_request_attention`), off by default. GameState gained `EXTRA_DEFAULTS`: newer state saved by
name with a default for older saves.

## D252 — Farm fixes: grass, water, tree bases, land boards, plots anywhere, free turns (11 Dec, items 8–10, 18–20)
- **Grass everywhere:** the workshops' earth yards, edge stones and banner poles are taken off *before* the model's
  parts are merged (D209 removed them after the merge, so the merged yard stayed); the earth yard by the farmhouse is
  gone (the ground's plaza moved off the map). Buildings cover only their own footprint.
- **No walking on water:** `PlaceBase.crosses_water(a, b)` (D211's check, shared); the farm hands' routes skip links
  over water with no bridge (`PlaceLayout.path(..., skip)`), a last leg that would cross water ends on the path, and
  no work spot stands in water.
- **Tree bases:** every tree model's mossy Mound (the green circle) gets a shared `natural_base` shader: soil by the
  trunk crumbling into moss, a few root streaks and fallen-leaf flecks, fading out into the grass (no edge). One
  material for all trees, in `ToonMaterials.apply` (FootMoss / FootSoil), so farm and market both change.
- **Land boards:** one 売地 board outside the field's fence (south-west corner) and one by the paddies; tapping it
  buys the next block inside (as before). Once every block is bought, it sells **a new plot (or paddy) to place
  anywhere free on the farm**: a ghost follows the mouse, R turns it 15° (Shift+R 1°), click to place; the rules
  check the farm's bounds, the fenced field and spacing (`FarmLandRules.place_extra_plot`); price 400 + 100 each
  (paddies 700 + 150), level 10 (**first guesses**). Placed plots are always open and keep their keys after the
  layout's own pieces.
- **Free rotation:** farm decorations turn 15° a press (Shift: 1°), buildings a quarter; market decorations turn 15°
  (Shift: 1°) within their grid quarter and on round, the extra angle saved per piece (`game.rotations`,
  `rotate_piece`). Footprints stay on the grid.

## D253 — Food stalls cook their dishes; the farm makes ingredients (11 Dec, items 12–13; applies D245)
- **Stall recipes:** `RecipeData.stall` names the town building type that cooks a dish (its workshop is empty).
  A food stall's window has a **Cook** tab: each dish with its ingredients from the storehouse for the chosen
  portions (1 / 5 / 10 / 20), the batch time, and Cook. One batch at a time; it goes **straight onto the stall's
  shelf** (plated by itself when done, or "Put on the shelf"); 15% faster a stall level. Rules: `StallKitchen`
  (`cook`, `plate`), validated against the stall's town type (`game.lots`). Plating writes the Recipe Book page.
- **Who cooks what:** sushi stall: onigiri, tamagoyaki, inari, ayu sushi, sea bream nigiri, norimaki · noodle shop
  (now a shop, family "noodle"): udon, tsukimi, kitsune, hōtō, clam miso soup · yakitori stall (shop, "grill"):
  yaki onigiri, grilled ayu, carp kabayaki, salt-grilled sea bream · dango café: dango · taiyaki stall: taiyaki ·
  takoyaki stand: takoyaki · oden stall: oden · **new stalls:** gyoza, okonomiyaki, tempura, kakigōri (placeholder
  models: an existing stall's with its own signboard kanji; the owner's eye).
- **Gone from the farm:** the charcoal grill, sushi bench and noodle stall (`StallKitchen.RETIRED_WORKSHOPS`): taken
  out of the farm layout at load; a save's jobs there are finished into the storehouse; saved dishes stay sellable.
- **New farm ingredients:** miso, soy sauce (tofu press), sweet bean paste, noodle dough (kitchen), umeboshi, dashi
  (smokehouse), octopus (a sea catch; the fishermen sell it, D258). Dango, taiyaki, imo yōkan and ichigo daifuku now
  use sweet bean paste; udon dishes use noodle dough.
- Orders ask for a stall dish only once a stall that cooks it stands in the town. The vegetable stall sells produce.
- Art: 13 new goods modelled with the item kit (`tools/blender/item_icons.py`) and rendered to full art; line icons
  for each; four new stall icons. Cook times and recipes are **first guesses**.

## D254 — Rare customers' long orders, rare seeds and trees, seasonal crops (11 Dec, items 16–17)
- **Long orders:** Rare 3–4 goods (7–10 min, ×1.6 pay), Epic 3–5 (8–12 min, ×1.9), Mythic 4–6 (10–14 min, ×2.3),
  Legendary 5–6 (12–16 min, ×3.0), and kokorozuke on top (2 / 3 / 5 / 8). A Legendary order takes one good from each
  place it can (a crop or fruit, a catch, a stall dish), then the rest. (`customers_from_doc.py`, `OrderRules`.)
- **Rare seeds and trees** (`RareSeeds`): a delivered order or a customer's visit may drop one: chance by tier 1 /
  2 / 5 / 8 / 12 / 20 %, +5 % on a Rare+ long order. 3 in 4 drops are a packet of a rare crop (golden rice, black
  soybeans, white strawberries, Kyoto purple carrot, ancient tea: never in the seed shop, sell for more); 1 in 4 is a
  rare tree for the market (crimson maple, sakura) in the build inventory. Told as a notification; remembered in
  `game.rare_seeds` (Collections, achievements). The trader ship (D259) sells some for kokorozuke.
- **Seasonal crops:** spring bamboo shoots, sakura leaves · summer edamame, cucumbers, eggplants, watermelon ·
  autumn chestnuts, matsutake · winter napa cabbage, yuzu. Planted only in their season (`out_of_season`); planted
  ones finish. The seed shop shows them greyed "In Spring" out of season. **Decision:** the crops that already
  existed (daikon, strawberries, sweet potato, kabocha) stay year-round, so a new game's first crops are never locked
  out by the calendar.
- Art: 15 crop plants in 3D (`crop_plants.py`; the rare ones are their base crop in their own colours), item models
  and full art, line icons. Prices, odds and grow times are **first guesses**; the watermelon icon's slice and the
  golden rice sack want the owner's eye.

## D255 — Lake lamps, the new resident's card, a home's residents (11 Dec, items 21–22)
- **Lake lamps** (`LakeLamps`): lantern posts (the town lantern post model) every 9 m along the dry shore round the
  water north of the town, at most 18, kept off placed pieces. Their lanterns are ordinary glowing parts, so the
  existing light budget handles them: the nearest few get one of RichLight's pooled real lights, every one a cheap
  warm disc on the ground, and they show in the water. No new real lights. (11 in a new game.)
- **Moved in:** when someone moves in, a notification and their card open: portrait, name, "Moved in!", what
  residents do, their first chapter.
- **Home info:** a home's bubble has "Who lives here": its residents (the town's residents shared out over its homes
  in order, each home its level's room) with hearts, what they would like now, and what they like; tap one for
  their card.

## D256 — Every NPC has a card and a story (11 Dec, item 6)
- Tapping any customer in the market (not only those with an order) opens their card: portrait, name, tier,
  regular / resident / night, hearts, **today's scene as a wordless picture bubble** (two of their favourite goods
  and a mood picture: nothing to translate), the newest open chapter, "See their order" when they have one, and
  what they like. A second tab lists their story's chapters, locked ones showing the hearts they need.
- Stories are data (`StoryPage`, `data/stories/<id>_<n>.tres`, written by `tools/data/story_pages.py`): a first
  chapter for all 48 customers (from cast.md), and chapters 2–3 (3 and 6 hearts) for the seven regulars (Genzo's
  tea bowl, Tetsu's lure, Kotaro's tournament, Nao's moon poem, Midori-sensei's letter, Asa's father, Yoshi's path).
  A new chapter opening (hearts from orders and wishes) posts a "story" notification. Translated into the nine
  languages (machine translations: a native-speaker review before launch, as for every text).

## D257 — The land office: Ishida, a painted map, rent by the day (11 Dec, item 28)
The land office (D229) is kept by **Ishida** (the careful bookkeeper; `keeper` on its build piece). Its map is now a
painted one (washi paper, the water in soft blue, each plot inked in its state's colour: yours green, rented amber,
for rent cream with a gold edge, not yet grey, with its price or level, names shrunk to fit). A plot can be **rented
by the day** (6% of its price a day, at least 10 coins, no deeds; the first day now, then each midnight as "Land rent"
in the day report; never taken back if coins run short) or **bought** (its price and deeds, as before); rented land
can be bought outright later to stop the rent (`LandRent`: `rent_plot`, `buy_rented`). Opening any window now also
closes the sticky list (one pop-up at a time). **Art still wanted:** the office is still the notice-board model with
Ishida beside it; a proper 土地屋 building is on the asset list.

## D258 — The guard post and lost items, the pharmacy's herbal requests, the fishermen (11 Dec, items 23–25)
`TownServices` (rules) and their views:
- **番所 guard post**, seeded once by the main street (the fire-watchtower model). Every 20 s while customers are
  about there is a 25% chance one drops a belonging (fan, comb, coin pouch, charm, letter, pipe, bell, scarf: at most
  3 lying about, one every 150 s). It lies **glowing** (a bobbing bundle icon and a soft glow, no real light) where it
  fell; a notification says who dropped what. Tap to pick it up; tap the guard post to return everything carried:
  +1 heart with each owner, 25 coins each, a 35% chance of a kokorozuke each.
- **Pharmacy** (Midori-sensei): a herbal request at a time for a good the farm makes (tea leaves, umeboshi, yuzu,
  sesame, mikan, matcha, ume, green tea, miso), 30 minutes to deliver, a new one 5 minutes after; coins, a heart
  with her, XP. Its window is a story point: her newest chapter, and a Story tab.
- **Fishermen:** two (river and lake), standing by the first and last lake lamps by day, reusing the generic
  townsman model. Each sells 6 of the day's catch at 60% of its price (lake: carp, clams, ayu; once the sea is open,
  sea fish too, including octopus for takoyaki).
Odds and prices are **first guesses**.

## D259 — The sea's ships, and a bigger boat stall (11 Dec, items 26–27)
- **Ships** (`Ships`, once the sea is open): each comes and goes on a fixed real-time schedule read from the clock
  (rule 5): the **cargo ship** in port 20 min, away 40; the **trader ship** in port 15 min, away 45 (offset so they
  overlap only sometimes). They glide in from the open sea to a berth in deep water by the port and out again.
  Notifications: when a ship is in port, and **5 minutes before it leaves** (tap: its window).
  - Cargo: 6 crates of goods from the town's goods pool; each filled pays its value ×1.35 and XP; all six, 3
    kokorozuke and a rare seed chance. A new list each visit.
  - Trader: 3 rare seed packets (4+ kokorozuke) and a rare sapling (12 kokorozuke), a few of each a visit.
- **Models:** `cargo_ship_a` (a coastal freighter stacked with crates and bales, a furled sail) and `trader_ship_a`
  (a tall sailing ship, a big pale sail with a red band, a lacquered stern castle, chests and jars), made with the
  world kit (`world_objects.py`).
- **Boat stall:** the lantern boat stall's model was a 2 m lantern boat on a 4×6 m spot; it is now `boat_stall_a`, a
  5.8 m floating shop (a roofed cabin on posts, a counter with sushi plates under an indigo noren, red lanterns along
  the eaves, a prow lantern). Its footprint turns to 3×2 so the long boat fits (a stall already placed keeps its
  cells; the owner's eye if one overlaps).
Schedules and prices are **first guesses**.

## D260 — The farmhouse inside, ponds, new farm land (11 Dec, items 11, 14, 15)
- **Farmhouse interior** (`FarmhouseInterior`, `HouseRules`): tap the farmhouse ("Farmhouse: look inside") and it
  opens like a doll's house seen from the front, with its own camera and the HUD stepped away: the kitchen (earthen
  floor), the living room (tatami), the bedroom (tatami), the wooden bathroom and the engawa veranda, each with six
  glowing rings. Tap a ring to furnish it from the pieces that suit the room (bought with coins), tap a piece to put
  it in the furniture box (placed again for free). ◀ ▶ (or A/D, arrows) walk between rooms; Esc goes outside.
  Thirteen pieces modelled with the kit (`tools/blender/furniture.py`): kotatsu, futon, tansu chest, low table, floor
  cushions, kamado stove, wooden bath, hanging scroll, ikebana, tea set, folding screen, bookshelf, the cat's bed.
  The rooms are built in the scene from boxes (plain colours) far above the farm, with one warm lamp: **the owner's
  eye** — the walls and floors want Hibi Town's textures and detail.
- **More ponds:** the field board sells a pond to place anywhere free on the farm's land (koi pond model, a fishing
  spot: river fish), 350 + 150 each from level 6, at most six.
- **Farm land:** the farm's own land is west of the stream; the east meadow (800, level 6) and the south meadow (1,500,
  level 9) are bought at the field board, and extra plots, paddies and ponds may go there once bought
  (`FarmLandRules.on_farm_land`). Prices are **first guesses**.

## D261 — The achievements book, town news, seasonal festivals, two decoration sets (11 Dec, items 5 and the free additions)
- **Achievements book:** 60 achievements (from 14) on seven pages (Farm, Market, Customers, Waters, Town, Story,
  Collections): harvests, goods made, plots past the fence, ponds, farm land, sales, spirits, orders, upgrades,
  kokorozuke, levels, customers met and of each tier up to a legendary visit, wishes, fish and every fish, crates,
  homes, residents, staff, sets, atmosphere, land, lost things returned, remedies, story chapters, furnished rooms,
  rare seeds, recipes, decorations, furniture. Each has a progress bar, gives 25 XP and 3 kokorozuke (as before),
  and many a title for the market gate. Earning one posts an "achievement" notification. Ids stay stable for Steam.
- **Town news** (More → Town news): today's weather and what it calls for, the season's festival (Hanami, Natsu
  matsuri, Tsukimi, Fuyu no ichi) and what it wants, the season's crops, the next market fair, the ships' times.
- **Seasonal festivals:** each season's own crops and stall dishes join that season's wanted goods (sell for more:
  Demand).
- **Decoration sets:** the pharmacy herb garden (the pharmacy, planters, pot plants, a rain barrel: Midori-sensei,
  Asa, Amabie come more) and the harbour (crate and barrel piles, a handcart, two lantern posts: Kaito, Tetsu,
  Grandfather Kame).

## D262 — Farming by clicking the plot; simple plots; no fence; locked plots faded (11 Dec 2026)
The owner (11 Dec, with a picture of the farm tool bar: "this needs to be removed"):
- **No tool bar** (D136/D187's hotbar and the dock's Tools button are gone). A click on a plot does what it needs:
  bare soil → the hoe in hand and the plot tilled; a tilled empty plot → its seeds (the bubble); a growing crop → its
  details; a ripe crop → the sickle in hand and the plot harvested. With the hoe or sickle in hand, moving over other
  plots keeps going; right-click puts it away. Saplings come from the store or the orchard plot.
- **Simple plots:** a plain square bed of earth with round corners and a flat top (dark when tilled, pale when not),
  1.34 m on the 1.42 m grid (less space between); no plank frame, posts, ridges, stones or weeds.
- **No bamboo fence round the field:** its pieces stay in the layout (so saved fields keep their indices) but are not
  built (`PlaceBase._left_out`).
- **Plots and paddies not bought yet** are barely visible: see-through (84%), no grey layer, no shadow, no overgrowth
  (the owner rejected a grey look the same day).
- **Hover** is brighter (twice the lift, a faint warm add).
- **Footprints** (`Footprint`): the farm and the market build modes share one look, soft see-through patches (green
  fits, red not, pale gold for the path cells in front); the farm's solid ring became a soft rounded patch.
- **Sale boards** (the farm's 売地 boards, the market's land boards) are hovered and clicked by the board's own model,
  not the ground round it.

## D263 — An unlimited storehouse; no one in the water at the market (11 Dec 2026)
- **Storehouse** (the owner: "should have unlimited storehouse slots"): always room (`MarketRules.has_room` is true;
  an animal pen gives everything ready). Its window has no count and no "Make it bigger" tab (the upgrade rule stays,
  unused). This also fixes the owner's "the sickle shows on a ripe plot but it won't harvest": the harvest was refused
  for a full storehouse.
- **No one in the water** (the owner: "the NPCs still walk under the water at the market"; `tools/smoke/water_probe.gd`
  runs the market fast and lists anyone standing where the ground is under water: about 40 before, 0 after). Shop
  lines by the shore end where the water begins; a visitor's step to a spot in the water, or straight over it, is
  skipped; townsfolk never start beside a path in the water nor sit on a bench at the water's edge.
- **Water under the bridges** (the owner: "the water needs to keep connecting under the bridge"): D218's banks at a
  bridge's ends eased into the land 3.2 m all round, so on a narrow river the two ends met under the deck and filled
  it with grass. A bank now rises only on the land side of the deck's end (`WorldTerrain.height`).

## D264 — Goals count what was done before them (11 Dec 2026)
The owner: "the task is build a home then welcome 2 citizens, but when a home was already built, citizens moving in
don't count"; "build a tea house should be clear: build the first X or one more X, the player can build it before the
task". Build goals and the residents goal now count everything ever done of their kind (`GameState.lifetime`, and the
residents living in town), not only what happens while their chapter is open. Their texts say so: "Build your first
home / sweets store / tea house / chicken coop", "Welcome your first 2 residents", "Build 3 attractions in all".

## D265 — Every pop-up has a ✕; none closes just because an action was done (11 Dec 2026)
The owner: "the level-up card says click to close but I have to click outside: all modals need a close button"; "the
orders modal still closes after an action: remove from the docs that modals close after an action, it should adapt
to the situation".
- **A ✕ on every pop-up** (`Icons.close_row`, the catalogue windows' round close): the level-up card (a click on the
  card or a key closes it too), the day's record (its "Click to close" line gave way to the ✕), the buy pop-up, the
  fishing catch (✕ gives up the cast), and the bubble beside a thing (a small ✕). Catalogue windows and the orders
  window had theirs.
- **No automatic close after an action** (D85's rule is gone): the orders window stays open after Fill and Deliver and
  refreshes; a bubble stays and refreshes, closing only when nothing more can be done there; a pop-up closes after an
  action only when the action takes the player elsewhere (a seed or tool put in hand to use on the farm, a store
  opened, the farmhouse entered).

## D266 — Lost things in full art; everything picked by its own body (11 Dec 2026)
The owner: "the lost and found items on the ground should be full icons, not outline icons; everything should be
hovered and clicked by its art object, not its footprint".
- **Eight belongings in full art** (`tools/blender/item_icons.py`: lost_fan, lost_comb, lost_pouch, lost_charm,
  lost_letter, lost_pipe, lost_bell, lost_scarf → `assets/ui/art/items/lost_*.png`): the thing itself glows where it
  fell, its tooltip says "Lost: <thing>", and it lights up under the mouse.
- **Picked by the body:** `GamePlay._body_hit` (the mouse's ray against the node's own meshes' boxes; flat ground
  shades, shadow discs and glows don't count) now finds customers with an offer or a wish, every townsperson, the
  fishermen, the ships, the merchant boat, the farm's pets and penned animals, and trees on free ground; lost things
  by their picture on screen; sale boards by their model (D262). Buildings, fields and pieces were already (D209).
  Sweeping with feed or a tool in hand still passes over the ground (that is a sweep, not a pick).

## D267 — First-time guides (11 Dec 2026)
The owner: "the game is missing guidance when first reaching a level or something new, e.g. the first click on a lost
item should show a card saying what to do, with a close button". A short guide card (`GuideCard`: picture, title,
two to four lines, ✕ and "Got it") shows the first time the player meets each thing, once ever
(`GameState.guides_seen`, saved). 24 guides as data (`data/guides`, written by `tools/data/guides_data.py`): the fields,
a lost thing, the guard post, the pharmacy, a fisherman, the ships, the land office, the land board, the farmhouse, a
workshop, a stall and its Cook tab, the farm store, the storehouse, orders, a customer's card, notifications,
achievements, town news, building the market, decorating the farm, the first new level, the first night, the animals.
None show during the tutorial; a guide waits for a level card or story scene to close first.

## D268 — Workshops: 5 places to start, and the queue can be reordered (11 Dec 2026)
The owner: "the slots to make goods at the farm are too few: 5 by default each, and the player can adjust the order".
- Every factory holds 5 jobs as built (was 3) and 12 at its last upgrade (was 10): `MarketRules.FACTORY_STEPS`.
- **Reorder** (`reorder_queue` {workshop, from, to}, a validated request): a waiting job moves earlier or later (◀ ▶
  under it in the Make tab, shown only the ways it can go); the waiting jobs' start times follow the new order; a job
  already being made stays. The queue shows as a grid of six per row.

## D269 — Stalls sell one customer at a time with a visible sale; goods can be taken off the shelf (11 Dec 2026)
The owner: "in stalls, be able to take items out of the list, and have a progress of selling, e.g. 4–5 s each customer;
upgrading upgrades the speed too; when many customers wait it shows on top, like 80% (3 customers leaving), so when the
town becomes crowded with more citizens the player needs to upgrade the stall or open more".
- **Sale time:** each customer at the counter takes `MarketVisitors.SALE_SECONDS` = 5 s at a level-1 place, 12% less
  per level (never under 40%: 2 s), and hired sellers speed it further (×1/(1 + 0.35 a seller + 0.1 a level above 1)).
  The clock runs only while someone stands at the counter. (Replaces D224's flat 8 s / 6 s.) More residents bring
  more customers (`MarketVisitors.pull`), so a fixed place's line grows and patience (30–45 s) runs out: people walk
  away; an upgrade or a second place serves them.
- **Over each place while people wait** (`SaleBar`): a bar filling with the sale under way, "80% · 3 waiting · 2 left"
  (walked away today), the words turning red when the line is long and people are leaving.
- The Queue tab says each sale's time here and what speeds it up.
- **Take off:** each good on the Setup tab has a ✕: off the shelf, back to the storehouse (it was − down to 0 before).

## D270 — An economy check test, and the prices it caught (11 Dec 2026)
The owner: "build an economy check test". `tests/unit/test_economy_check.gd` checks all the game's data at once:
every recipe's goods exist; making never loses money (a finished good sells for ≥ 1.2× its ingredients, an
ingredient for something else ≥ 1.0×, animal feed exempt); every crop's harvest is worth ≥ 2× its seed (rare seeds
are only given); every ingredient has a source (grown, made, animals, fished or the fishermen's catch, gathered,
picked from trees); upgrades, factory steps and land blocks cost more each step and ask a higher level; price settings
go low < suggested < high; a new game can sow every open plot; a rare crop sells for more than any common crop as
quick to grow.
Its first run found 13 recipes losing money or barely breaking even; their prices (first guesses, tunable) are now:
dango 45→70, yaki onigiri 42→65, carp kabayaki 72→85, clam soup 70→95, inari 95→130, udon 80→110, taiyaki 95→110,
imo yōkan 115→135, houtou 150→160, ichigo daifuku 210→220, tempura 120→130, dashi 90→105 (`tools/data/economy_data.py`).

## D271 — The farmhouse as one open house, seen all round (11 Dec 2026)
The owner: "change the layout inside the farmhouse: open, 360, like Hibi Town's farmhouse, not just simple like this"
(D260's five boxed rooms in a row, one at a time). Now, as Hibi Town shows its house: the whole floor plan at once,
under no roof, on a dark ground. The kitchen's earthen doma a step down with its wooden step; the living room's tatami
(0.9 × 1.8 mats with dark cloth edges) round an irori hearth (frame, ash, hook, iron kettle, embers); the bedroom's
tatami; the bathroom's wooden slats; the engawa veranda's planks along the front. Low plastered partitions with posts
and gaps join the rooms; the outer walls stand tall (a dark wooden wainscot, plaster, posts, a beam, shoji windows with
their lattice), and those on the camera's side drop away. The camera circles the house (drag, Q/E or the bar's ◀ ▶,
the wheel zooms); each room's name floats over it; the rings and furniture rules are D260's. The house's boards and
mats are merged (MeshMerge) into a few draw calls. Built from boxes over the game's detail textures; the owner's eye
is wanted on it, and on furniture art in the same style.

## D272 — Polish-01 begins; name plates draw as one piece (item 42) (11 Dec 2026)
`docs/requests/polish-01.md` (the owner's 44-item list) is built in its priority order from here. Its standing rule:
`tools/run_tests.sh`, `tools/smoke_play.sh` and `tools/overnight_shots.sh` close leftover "AutoFill (Godot)" processes
on exit (the Mac ran out of memory on 11 Dec).
- **Item 42, why D248's fix didn't hold:** D248 fitted each plate to its words, and one plate alone was always right.
  But a plate's words drew at a higher priority than every plate's background, so where two customers' plates
  overlapped (any crowd), the farther plate's words showed on top of the nearer plate: words "outside their
  background". Now a plate's background, words and glow share one priority and sort by distance as one piece, the
  words a hair in front of their own background (`sorting_offset`). Tests: the longest customer name in each of the 10
  languages (with the tier badge in Japanese) fits inside its plate; a plate's words and background share a priority.
  `tools/smoke/plate_sheet.gd` photographs plates and real customers side by side.

## D273 — Polish-01 items 33–35: no blinking buttons, no input through pop-ups, dropdowns stay open (11 Dec 2026)
- **33, buttons blink on hover:** the catalogue window rebuilt its contents every half second ("only when changed",
  its comment said, but it always swapped them), so the button under a still mouse was replaced by a fresh one with no
  hover look. Now it keeps its old contents when nothing shown changed (`CatalogWindow._signature`); after a real
  rebuild every pop-up asks Godot to recheck what is under the mouse at once (`UiStyle.recheck_hover`, in the
  catalogue window, the orders panel and the bubble); a button built under the mouse takes its hover size at once
  instead of tweening up (`UiMotion`).
- **34, input through pop-ups:** one gate (`ModalGate`): while a pop-up is open (windows, cards, the day's record, the
  buy pop-up, the fishing catch, the Customer Book, the farmhouse) or the mouse is over any control, the camera gets
  no mouse, wheel, gesture or pan keys and the world no clicks; a drag always ends when the button comes up. Tests:
  a window blocks the world; the wheel over a window doesn't zoom the map.
- **35, dropdowns close at once:** the staff dropdown sat in a window that rebuilt itself (freeing the dropdown and
  its open list). A pop-up now never rebuilds while one of its dropdowns is open (`UiStyle.dropdown_open`). Test: the
  list stays open through a refresh.

## D274 — Polish-01 items 1–4: dialogue clicks, smaller head icons, the pop number's font, hover everywhere (11 Dec 2026)
- **1:** a story scene's dialogue advances (or shows the whole line first) on a click anywhere inside its box; clicks
  outside it do nothing (`StoryScene`; keys as before).
- **2:** the picture over a person's head (a wish, an order) is half its size; its number badge keeps its size beside it.
- **3:** the number beside a floating icon (+3, +12…) is in the interface's number face (Baloo 2, `UiStyle.TITLE_FONT`,
  as `ui-localization.md` says), smaller (32 → from 44) with a thinner outline.
- **4:** the farm's order board, the land office, the guard post, the pharmacy and obstacles light up under the mouse
  like the farmhouse; a tree's leaves brighten along their own shapes (an additive copy of each leaf picture and its
  cut-out, `GamePlay._leaf_glow`) instead of only its trunk. Test: every piece the click handler opens by model is in
  `GamePlay.HOVER_MODELS`; a leaf card gets its own highlight.

## D275 — Polish-01 item 20: smaller rice paddies, 4 open and up to 12 in fixed places (11 Dec 2026)
- The paddy model (`farm_paddy_a`, `tools/blender/real_props.py`) is rebuilt at 76%, centred: 2.6 × 1.7 m with its bunds,
  inside the 2.9 × 1.9 m spacing, so neighbours no longer overlap (grass between them); the rice in it shrinks to
  match (`GamePlay.PADDY_SHRINK`).
- 4 open, then four blocks of two to buy (`PADDY_BLOCKS`: 300 at Lv3, 800 at Lv6, 1,500 at Lv8, 2,400 at Lv10, first
  guesses) up to 12 in fixed places: a third column west of the first two (x 2.25), appended at the layout's end so
  saved paddies keep their indices (the east side is the stream). After 12, paddies are placed anywhere (D252).

## D276 — Polish-01 item 21: nothing is placed over anything else (11 Dec 2026)
One footprint check for the farm's placing (`Overlap`): a thing's footprint is its own model's outline near the
ground (meshes below 1.2 m, flattened; floor parts such as contact shades, yards, glows and path tiles don't count),
measured once and kept until it moves. Farm build mode (moving or placing a decoration or a building), new plots,
paddies and ponds past the fence (turned with their rotation), and trees planted on free ground are refused where
their footprint overlaps a building, a piece, a plot, a paddy or a tree; touching is fine, so small things can stand
right against a wall. (Replaces the centre-to-centre distances, which let wide things overlap and kept small ones too
far apart.) The market's grid already refused taken cells. Tests: overlap refused, touching and floor allowed, the moved
thing never blocks itself, a footprint follows its move. Item 39 adds the allowed "sits on" exceptions to this check.

## D277 — Polish-01 items 9–12 and 37: fewer, clearer notifications; the farm's ready count (11 Dec 2026)
- **9:** only what matters is told: tips, rare customers, rare finds (seeds, saplings: a new "Rare finds" kind), a stall
  out of stock while the market is open (new; once until it is restocked; tap: its Setup), orders about to run out,
  ships, lost items, achievements, new residents, story chapters. Crops and goods ready are no longer notifications.
- **10, 37:** the bell opens a scrolling list, newest first: an unread dot, the picture, the words, how long ago; Read
  all and Delete all on top. Opening the bell no longer marks everything read; tapping a note marks it and goes there.
- **11:** a note deletes itself 24 real minutes (one game day) after it came; none are saved, so none outlive the game.
- **12:** what waits on the farm (ripe plots, goods made, animals' and the pond's products) is a small green count on
  the Farm button (`PlaceSwitch.set_farm_ready`); a fish ready in the pond shows its picture over the pond, like a
  workshop's goods. Background alerts are for ships and stalls out of stock.

## D278 — Polish-01 items 43, 44, 8: "Town level", the town overview, my stalls and stores (11 Dec 2026)
- **43:** "Market level" is "Town level" everywhere (it covers the farm too): the HUD, the level card, goals, guides,
  achievement names, all 10 languages (Japanese 町のレベル; 小镇等级, 마을 레벨, niveau de la ville, Stadtstufe,
  nivel del pueblo, livello della città, уровень города, cấp thị trấn), and the gdd, economy, game-flow and
  ui-localization docs. The save keeps its `level` key: old saves need no migration. A test keeps numbered
  placeholders (%1$d, which Godot can't read) out of every translation.
- **44:** a click on the level badge opens the town overview (`GamePlay.open_town`): Citizens (residents living in
  town / homes' room, customers served and spirits served at night today, customers met), Progress (level, bar,
  experience to go, what the next level opens), Market (stalls and stores, sellers at work, atmosphere, earned today,
  → My stalls and stores), Farm (plots, paddies, animals, workshops, → the farm). It reads what the game keeps already.
- **8:** "My stalls and stores" (`open_my_places`, from the overview, at the farm or the market): each place's state
  (selling, a line, out of stock), its stock and today's earnings; a tap goes to the market and opens it. (The forest
  joins the Farm section when it comes: item 26.)

## D279 — Polish-01 items 40–41: the painted 心付け icon; currencies always as pictures (11 Dec 2026)
- **40:** 心付け has a full painted icon (`tools/blender/item_icons.py` `kokorozuke`: a small cream tip envelope tied with
  a red-and-white mizuhiki cord and bow, a gold coin peeking out). `Icons.best("kokorozuke")` uses it everywhere tips
  show (the HUD counter, notifications, cards); the glowing outline stays only where a marker asks for line icons.
- **41:** the coin and the 心付け pictures are two characters of the interface's fonts (`CurrencyGlyphs`: U+E000,
  U+E001, a scalable bitmap font added as the first fallback of the body, title and sign fonts), so one shared rule
  covers every price, cost, reward and balance in any label, button, card, tooltip or sign in the world, at the text's
  own height, in every language. `Money.t` writes each amount picture-first ("◯ 120"; two amounts in a row get a
  space), with no word and no Japanese mark; the code keeps writing amounts with the marks (%d銭, %d心付). The three
  strings that wrote currency words beside numbers now use the marks. Tests: no translation has a currency word
  beside a number; amounts become pictures, picture first; the font holds both. (Words in explanations, "earn
  coins", stay.)

## D280 — Polish-01 items 6–7: a confirmation before every purchase, sale and trade; a reward card (11 Dec 2026)
- **6:** before any action that spends, sells or trades (seeds, farm items, saplings, animals, pens, upgrades of places,
  factories and the storehouse, building, land, paddies, plots, farm areas, decorations, pieces, selling goods, filling
  and delivering orders, wishes, fish, furniture, staff, rent, waters, clearing, herbal deliveries, ships' trade), a
  card shows what goes and what comes, with pictures, and the money after; Confirm or Cancel (✕, Esc). Nothing is
  priced by hand: the real rule runs first on a copy of the game (`StateDiff.dry_run`, nothing kept), so the card is
  always exactly what will happen, and only actions that give something away ask. Hibi Town-style buy windows (seeds,
  farm items, saplings), which already show quantity and price, count as the confirmation. None during the tutorial.
- **7:** after a claim (goals, the daily gift, Book rewards, fair prizes, returning lost things) a card lists everything
  it gave (`StateDiff.between` before and after).
- Smoke: no errors, median 9.1 ms.

## D281 — Polish-01 items 5, 17, 38: details for everything, fixed sell prices (11 Dec 2026)
- **17:** fixed sell prices; only specials change them (×2 weather or season, ×2 the day's special, ×3 both). The price
  setting button left the stall's Setup tab: each good shows its price and ×special there. See economy.md.
- **38:** every card in the farm store and the storehouse has a small "i": a details card (`InfoCard`, over the window,
  which stays): a good's sell price and special, seed price, grow time, harvest per plot, season, where it is made,
  from what and how long, and what it goes into; a farm item's price and use; a decoration's price, atmosphere and
  level (`GamePlay.open_info`).
- **5:** clicking a decoration on the farm opens its details (and it lights up under the mouse); a workshop's recipes
  show what each good sells for beside its time and ingredients; a plot's seed choices show grow time, harvest and
  price; a growing crop shows its harvest and price with the time left. Stalls show price and special (17). Pop-ups
  over windows (details, confirmations) have a solid sheet so nothing behind shows through their words.

## D282 — Polish-01 item 32: one button and dropdown look everywhere (11 Dec 2026)
The cause: buttons made through `UiStyle.button` took the night look (D189), but any plain control fell back to the
shared theme, which was still the day look (built at boot, before the game turns the night look on). What changed
(`UiStyle.apply_night_theme`, called when Places turns `night` on):
- Button, OptionButton (dropdowns), MenuButton, CheckBox, CheckButton: the night button (dark see-through, warm edge,
  glowing hover, cream text in the title face) instead of the wood button.
- PopupMenu (every dropdown's list): a night panel with a warm hover band, instead of the cream list.
- Tooltips: a night tag instead of the cream tag. LineEdit, TextEdit, SpinBox: night fields with a warm focus edge.
- Labels and rich text default to the night cream.
Kept on purpose: the Customer Book's cream paper cards (its own look), the title screen (before the game starts).

## D283 — Polish-01 items 15–16: bigger shelves from the start; selling a stall back for half (11 Dec 2026)
- **15:** a shop's shelf holds 5 goods of up to 15 each at level 1 (was 3 × 10), then 6 × 25, 8 × 35, 10 × 50 (was up
  to 6 × 40); a restaurant's menu 4 × 12 up to 8 × 36 (was 2 × 8 up to 5 × 30). Upgrades cost 100·n^1.9 coins (was
  60·n^1.8): level 2 for 100, 3 for 373, 4 for 806. First guesses (economy.md).
- **16:** build mode's "Sell for half" (beside Store): the piece under the mouse sold back for 50% of its price
  (`sell_piece`, `MarketRules.RESELL_SHARE`), always after a confirmation card showing the piece and the coins; a
  stall's goods go back to the storehouse first; a blueprint, never paid, gives nothing. Test: half back, goods home.

## D284 — Polish-01 items 13–14: seats for stalls; customers who buy food sit down to eat (11 Dec 2026)
- **13:** a stall buys seats one at a time (80, 160, 300, 500; at most 4: `StallKitchen.SEAT_PRICES`, `buy_seat`,
  confirmed like any purchase). Each adds 6 s to the patience of everyone in its line (`MarketVisitors.SEAT_PATIENCE`).
  They stand as small wooden benches out to the sides of its line (never in water). Its Queue tab shows the seats,
  what they do and Buy a seat.
- **14:** at a food stall (one that cooks: D253), a customer who has paid goes straight to a free seat (an instant step
  with a soft fade: they shrink away and grow back on the seat, `MarketCharacter.blink_to`) and eats for 6–8 s; with
  every seat taken they walk to a free bench (or stand aside) and eat for 10–12 s; the bowl and the happy notes as at
  restaurants. Restaurants keep their own tables (D220).
- Not seen in a picture (the shot game has no stalls); tests: seats bought up to four with their prices; smoke play
  clean, median 9.1 ms.

## D285 — Polish-01 item 18: Rush (11 Dec 2026)
A growing crop, the job a workshop is making, or an eating animal can be finished now (`rush` {kind, key, pay}, a
validated request, confirmed by the shared card): for coins (6 a minute left, at least 1) or for kokorozuke (1 per
5 minutes left, at least 1), cheaper as the time runs down (`MarketRules.rush_price`). A rushed workshop job's queue
moves up by the time saved. Where: the growing crop's bubble and the eating animal's bubble (both prices), the
workshop's working job (coins). Test: price, paid, ripe now, nothing left to rush, a job rushed with kokorozuke and
the next one starting at once. First-guess prices (economy.md).

## D286 — Polish-01 item 31: the animal pen's window, as Hibi Town's (11 Dec 2026)
Read from Hibi Town's `RanchWindow` (`_show_grow`): the pen window's tabs are Animals (each animal's state and time,
Feed all, Collect all) and Grow (was Upgrade): a row to buy one more (its picture, "You have N of M · each one costs
more", the price, Buy or Full), the room in words ("N of M places used · K free", and what to do when full), then a
row to expand ("Expand to N animals", "Room for more" or "Needs level N", the price, Expand or the level) or "Max
level · fully expanded". Buying and expanding go through the shared confirmation (D280).

## D287 — Polish-01 item 36: reorder a workshop's queue by drag and drop (11 Dec 2026)
The ◀ ▶ buttons (D268) are gone: each waiting job's place in the Make tab can be dragged (its picture follows the
mouse, its place fades) onto another waiting place; the jobs already being made don't move and take no drops
(`QueueSlot`, Godot's drag and drop; the same validated `reorder_queue`). The workshop guide says so. Test: a waiting
place takes another waiting job, the working one takes none, not onto itself, the move reported.

## D288 — Polish-01 item 19: 12 plots, then one at a time up to 25, then one price (11 Dec 2026)
- 12 plots open; the 売地 board sells the next plot one at a time, each dearer: 60, 80, 100, 130, 160, 200, 250, 300,
  360, 430, 500, 600, 700 (levels 1 to 7; `LAND_BLOCKS`, one plot each), up to the field's 25 (`FIELD_PLOTS`). Past 25,
  a plot is placed anywhere for one flat price (400; `FarmLandRules.EXTRA_FIELD`, no longer rising). First guesses.
- The layout keeps its 50 field places (saved fields keep their indices); the 25 past the field are hidden unless an old
  save still grows a crop in one (then it shows until harvested).
- Old saves: their blocks become plots once (`land_v2`): 13 + the plots their blocks opened, capped at 25.
  Tests: 12 open, one more each purchase, each dearer; old saves keep their plots.

## D289 — Polish-01 item 39: decorations that sit on other objects (11 Dec 2026)
The one allowed exception to "nothing overlaps" (D276): data only, per piece (`tools/data/build_pieces.py`):
- Every piece has `sits_on` (the owner's table: lantern post and andon: ground, path, deck, rim; tōrō and the tall
  stone lantern: ground, path, rim; the small stone lantern: + fence top; lantern strings: wall, rail; lotus: water;
  wind chimes, crates, barrels, planters: + deck; nobori: + deck, wall; pots: + deck, counter, fence top; daruma:
  + counter; maneki board: + wall; benches: + deck, rim; tsukubai: + rim; stepping stones: + water; jizō and the small
  shrine, trees, bushes, rocks, fences, ponds, wells: ground only). Hosts have `surfaces` with slots: koi pond (water 4,
  rim 6), bridges (deck 4, rail 6), pier platform (deck 6, rail 6), piers (deck 4), boardwalk (deck 2), pavilion
  (deck 4), the tea stall (deck 4, wall 4, counter 2), every other stall (wall 4, counter 2), stores, restaurants,
  homes and services (wall 4), plaster and stone walls (wall 2, fence top 1), tall bamboo fence (wall 2).
- The grid (`MarketGrid.place_check` / `attach_check`): where a piece can't stand on the ground because a host is there
  (or water is under the host's deck), it may sit on the host if it is under one host only, that host has a surface it
  may sit on (deck, rail, counter, fence top, rim, wall, water, in that order), the surface has a free slot, and nothing
  else sits on those cells; else "It can't sit on that" / "No more room on that". A floor tile never sits on anything.
- Build mode: while held over a host the piece snaps onto its surface (a deck's walking height; on the host's own model
  for a rail, counter, rim, fence top or water; against a wall at the host's front face) and the host glows green.
- Pieces on a host move and turn with it (`_carry_riders`); storing or selling a host sends them to storage first
  (the shared confirmation lists what changes).
- At night, a lantern on a deck, rail, rim or water adds 1 atmosphere (light on water). Lights: the existing pooled
  lights (no new per-frame work).
- Not done: reflections of lanterns on water; "path" as a surface (a decoration on a path tile would cut the walking
  network, so paths still refuse them); hosts on the farm (the farm has no grid: its decorations follow D276).
- Tests: every piece says what it sits on and every listed host has surfaces; a lantern post sits on a bridge's deck, a
  jizō never, two can't share a spot; at a koi pond a lantern sits on the rim, moves with the pond, and goes to storage
  when the pond is stored. Picture: `sits_on` (a lantern at a koi pond's rim at night).

## D290 — Polish-01 item 22: plots that don't look flat, still with no lines (11 Dec 2026)
The list asks for "a soft light grid / furrows inside so it doesn't look flat"; the owner said the same morning "keep
the plot square but remove the line inside" (D262). Both kept: the plot's soil tops are softly uneven crumbly earth
(a smooth subdivided top with a gentle cloud-noise relief: deeper on tilled soil, finer on the dry crust), no
furrows, lines or grid (`tools/blender/lookdev_models.py` `field_plot_small`). Picture: `farm_plots`. If the owner
wants visible furrows after all, they are one setting in that function.

## D291 — Polish-01 items 23–25: the farm's build mode as Hibi Town's (11 Dec 2026)
Read from Hibi Town's `BuildModePanel` (Place in the bottom-left corner opening the decorations in the bag and the
shop; Cancel and Done in the bottom-right; edits counted only on Save/Done; × takes a piece back):
- **25:** while building (G or Build), a bar: **Place...** (bottom left, a window of what the player owns, "You have",
  each with its count, and a Shop tab to Tama's decorations) and **Cancel** / **Done** (bottom right); the dock steps
  aside. Everything in the session is pending: a new piece set down is only used up from the storehouse on Done, a
  moved piece or building can be put back, a stored piece only returns to the storehouse on Done. Cancel (or Esc with
  nothing in hand) undoes the whole session in reverse; Done (or G) keeps it. In hand: Esc puts it back where it was.
- **24:** decorations go back to storage (Delete, pending until Done) and turn all the way round (R: 15°, Shift+R: 1°,
  D252).
- **23:** trees can be moved but not stored; with the cleaning tool (item 28's tool shop) Delete clears one, paid back
  half its shop price on Done (`remove_tree`, the tool kept). Without it: "Trees can't be stored…".
- Tests: clearing a tree needs the tool, gives half back, keeps the tool. Picture: `build_farm`.

## D292 — Polish-01 items 26–28: the Forest, no more farm gathering spots, Iwao's tool shop (11 Dec 2026)
- **26:** a third place, the **Forest** (`ForestBase`, `data/forest/forest_base.tres` from `tools/data/forest_layout.py`,
  its own terrain and camera): a clearing in deep woods above the farm, a path up to a small shrine, 20 gathering spots
  in small glades: fallen wood → wood, rocks → stone, bamboo → bamboo, ferns → **yomogi** herbs (new), mushrooms →
  matsutake, old trees → a **rhinoceros beetle** (new, only with the insect net). Spots grow back (10 min) and shrink
  while they do. Reached from the farm: its plaque (森 Forest) shows beside the farm's while on the farm or in the
  forest; F3 too. Gatherer staff (Iwao, Kago) now work the forest's spots (not the beetles). A first-visit guide.
  Keys `gather:forest:<i>`; the rules refuse forest finds anywhere else. Like Wildwood (read from Hibi Town): a separate
  map you go to for materials; not copied: no bosses, no rooms.
- **27:** the farm's six old gathering spots are left out of the build (indices kept for saves). The market had no
  gathering spots; its overgrown-land obstacles (D223) stay as land clearing, now also cleared by the cleaning tool.
- **28:** **Iwao's tool shop** (Iwao, the cast's woodcutter, `f06_iwao`), a building on the farm's north-east lawn,
  like Rosa's shop in Hibi Town (read its seller data: nets, clearing tools, axe, pickaxe, fertilizer): tabs Tools
  (cleaning tool 120, insect net 60: bought once, kept, `FarmItemData.Effect.TOOL`), Farming items, Clearing (axe, saw,
  pickaxe 40 each, `buy_tool`). Tools left Tama's store. Purchases go through the confirmation (D280).
- New art in the kit's style: yomogi, kabutomushi, cleaning tool, insect net (models, full art, line icons).
- FPS: the forest's smoke frames median 7.8 ms (market and farm 9.3 ms, same run).
- Tests: forest finds and the net, a tool bought once, axes from the shop, every forest spot gives a known find.

## D293 — Polish-01 item 30: the fishermen are cast members (11 Dec 2026)
The two fishermen used the plain townsperson model. Now **Old Tetsu** (`c08_tetsu`, "old fisherman who trades
stories for tea") fishes by the lake, and **Sota** (`c07_sota`, "schoolboy saving for a fishing rod") by the river.
The owner may change either: `GamePlay.FISHER_CAST`. Tetsu is also a regular customer; both can be seen at once.

## D294 — Polish-01 item 29: icons match the world (11 Dec 2026)
Rule in `docs/art-bible.md`: every new icon matches the current art (D115), never a separate toy-like set. The redraw
of the existing ones is listed in `docs/requests/icon-redraw.md` (98 goods and materials, 5 farm items, 3 currencies,
8 lost things, 15 HUD pictures; 118 shop and town renders to check and re-render; 294 line icons kept as the simple
level unless the owner wants them restyled), with a suggested test sheet of 8 first. Not started (the owner: don't
hold up other work). The four icons made today (yomogi, beetle, cleaning tool, net) still use the old kit's pipeline,
so they are on the list too.

## D295 — The market's obstacles removed (the owner, 11 Dec 2026: "remove the market obstacles too")
- No fallen logs, rocks or bamboo thickets on the land to rent any more: none seeded in a new game, and an old save
  loses its obstacle pieces when loaded (`GameState.from_dict`). Their clearing rule, bubble and build pieces are gone.
- The axe, saw and pickaxe no longer drop (nothing left to clear) and left Iwao's tool shop (its Clearing tab is gone);
  any already in a storehouse stay sellable. The cleaning tool clears trees only.
- Tests: old obstacles leave a save, a bench stays; no axe in the drops.

## D296 — Smaller footprints on the farm (the owner, 11 Dec 2026: "the footprint is too large… make it smaller")
- A thing's footprint is now where it touches the ground: the points of its model in the bottom 35 cm (a tree's trunk,
  a bench's legs, a building's base), not its low leaves or overhang (D276 counted everything below 1.2 m); measured in
  the model's own space, so turning it doesn't grow the box; 10% off each side so neighbours stand close; at least
  0.3 m. Kept per model (`Overlap.local_footprint`).
- The patch under what is held shows that real size (it was a fixed 1.8 m, 4.6 m for buildings).
- Room to plant a tree: 0.9 m round the trunk (was 1.4 m).
- The market's grid is unchanged (2 m cells): asked the owner.
- Tests: a tree's footprint is its trunk, a bench fits under a crown, a turned bench's footprint turns. Picture
  `foot_farm`.

## D297 — Small decorations take a quarter of a market cell (the owner, 11 Dec 2026)
The owner chose "small items share squares" for the market (its grid stays 2 m cells; a finer grid everywhere was the
other choice). A small decoration (`BuildPieceData.is_small`: a 1×1 decoration that is not a host, a floor, a path or
on water: lanterns, pots, benches, planters, statues, small trees…) takes one quarter of a cell, chosen by where the
mouse is in it (or the first free one); four fit on a cell. Stalls, stores, homes, paths and hosts (koi pond…) still
take whole cells, and need them empty of small things; nobody walks through a cell with small things on it; no path
goes under them.
- `MarketGrid.quarter_at` (cell → 4 uids), saved as `q` on the piece; `uid_at_point` picks the one under the mouse; the
  builder's patch is that quarter; moving, undo/redo, copy-paste carry it; the rules pick a free quarter when none is
  asked.
- Old saves: pieces without `q` keep their whole cell until they are moved.
- Tests: four in a cell and no fifth, picked by quarter, no path under them, a stored one frees its quarter, a stall
  can't stand on a pot, old pieces keep their cell. Picture `quarters`.

## D298 — Small follow-ups: Tetsu not twice, gathering rustles, lantern light on the water (11 Dec 2026)
- D293's gap: the market keeps `busy_ids` (cast members at work: the fishermen); they don't also come as customers or
  stroll in town, so Tetsu and Sota are only seen fishing.
- The Forest: a gathered spot rustles (a short wobble and squash) after the rule says yes; nothing with Reduce motion.
- Item 39's left-over: a lantern on a deck, a rail, a rim or the water gets the look-dev's painted light streak
  (`lantern_reflection.gdshader`) on the water below, turned toward the camera four times a second, only over real
  water (a koi pond's water is its model's: not lit this way). Honest result: on a bridge the deck hides most of it and
  the water already shows the bridge's warm light, so it reads only faintly (pictures `water_light` / `water_light_off`).
  Still not done: "path" as a surface (a decoration on a path would cut the walking network).

## D299 — Item 29's test sheet: 8 icons made the world's way, for the owner's yes (11 Dec 2026)
Rice, daikon, dango, ayu, wood, fertilizer and a mon coin rebuilt with the world's realistic kits
(`tools/blender/item_icons_real.py`: crop_plants' painted leaves and stems, real_props' bark, end grain and rope; real
proportions, no toy smoothing) into `assets/models/items_test/`, and the storehouse as the world's own kura, rendered
with the world's materials instead of the glossy goods look (`icon_capture.gd --models= --extra=`; the goods check now
matches only the goods' own folder). The game's icons are unchanged until the owner chooses. Sheet (local):
`docs/screenshots/icon_test/_sheet.png`, the current icons above, the test below.

## D300 — Item 39's last part: "path" as a surface (11 Dec 2026)
With quarter cells (D297), a small thing whose data says it may sit on a path (the owner's table: lantern posts,
andon, tōrō, stone lanterns, benches, pots, planters, banners, wind chimes, crates, barrels, carts…; never flowerbeds,
trees, statues) stands in a quarter of a path cell, at its side; at most 2 per path cell (`MarketGrid.PATH_SIDE_MAX`), so
the cell stays walkable and the walking network is unchanged. A path tile can be laid under small things only if each
may stand on a path and there are two at most. Tests: two lanterns at a path's sides, still walkable, a third refused,
a flowerbed refused. Item 39 is now complete.

## D301 — Item 29 done: every goods icon redrawn the world's way (11 Dec 2026)
The owner: "ok continue, finish the polish" (after the test sheet, D299). All 129 full-art pictures of goods, farm
items, currencies, lost things and the HUD are redrawn:
- 125 models made by `tools/blender/item_icons_real.py` (replacing the toy kit's, `item_icons.py` now marked
  superseded): the 23 crops are their own ripe plants from `crop_plants.py` (rice, daikon and cucumber as harvested
  goods); fruit on a twig with its leaves; fish with their real colouring; dishes in glazed bowls and on plates and
  trays (noodles, broth, toppings, chopsticks); tools, materials, lost things and the HUD's pictures with real parts.
  Every part is painted by crop_plants' light (one look for all), at real proportions, no toy smoothing.
- The storehouse, shop and home are the world's own models (`IconCapture.WORLD_ICONS`); the lantern is a chōchin (the
  world's andon was too thin to read at the HUD's size).
- Rendered in the world's look: the glossy goods look (D145) is off (`--glossy` brings it back for an old model).
- The capture draws each picture at once (`force_draw`): it used to hang when its window was behind others.
- Line icons (level 1) stay as they are (simple white outlines, D76), as the list said.
- Honest weak spots for the owner's eye: kitsunebi reads as a pale drop; the heart's bevel is uneven; the sickle and saw
  are plain; crop pictures are whole plants (not picked produce) except rice, daikon and cucumber.

## D302 — All goods pictures redrawn again at the crops' and trees' level of detail (11 Dec 2026)
The owner on D301: "it does not detail enough and respect the realistic style like crops and trees; remember this
for every time drawing arts" (kept as a standing rule: every art piece, icons too).
- **A detail system** (`tools/blender/item_icons_real.py`): every part is made finer, then painted with the crops'
  light times a real surface pattern of its own: glaze (pooling, pale rim, unglazed clay foot), wood grain, fish scales
  with a lateral line and gill edge, fin rays, skin speckle, paper and cloth fibres with weave, grill char, pores,
  brushed metal with rust or patina, watermelon stripes, shell growth rings, wrinkles, a flame's heart; a part without
  its own gets one by its name, and every surface is at least mottled (never one flat colour).
- **Many small real parts:** single rice grains on rice balls, sushi and maki cut faces; batter crumbs on tempura;
  shaved ice; katsuobushi flakes and aonori; oil rounds on broth; sliced green-onion rings; 60 thin noodle strands; gyoza
  pleats; salt on grilled fish; a straw nest of 60 strands; a woven net bag; 32-strip fish trap with 8 hoops; cucumber
  prickles and tendril; bamboo-shoot sheaths; matsutake scales and pine needles; octopus suckers in rows; a twisted
  two-strand rope coil; brush-stroke ink on deeds and letters; an awaji knot; painted blossoms; a real eye on every fish.
- **Real outlines** for blades and flat shapes (`blade`): axe head and bit, toothed saw, crescent sickle, heart, star.
- **The models are not in the repository any more** (they only make the pictures, and were up to 4 MB each):
  `tools/capture_icons.sh` builds them in the test copy (`assets/models/items_src`, git-ignored) and renders there. Only
  the world's fish trap stays in `assets/models/items` (its light model; the detailed one is 3.7 MB).
- The crops' own plants stay as they were (already the reference), except watermelon, bamboo shoot and matsutake,
  now harvested goods.
- Weak spots left for the owner's eye: the rope coil reads a little like a basket; yomogi is a loose bunch.

## D303 — The fish and the saw redrawn (the owner, 11 Dec 2026: "fishs, saw need to redraw")
- **Fish** (ayu, carp, tai, and the smoked, grilled and salt-grilled ones): a new builder (`fish2`): the body lofted ring
  by ring from each species' profile (a narrow tail stalk, the deepest point, a blunt rounded head; ayu slim, carp
  deep, tai tall with a steep forehead), its skin painted in the fish's own frame (back to belly gradient, crescent
  scales in offset rows, the lateral line, the gill cover's curved edge, the mouth line; ayu's yellow mark, tai's blue
  spots, carp's bold scales), the eye set into the head (gold ring, pupil, glint), every fin a membrane on fine rays
  (forked tail with curved lobes, dorsal, ayu's adipose fin, anal, pelvic and pectoral fans swept back; tai's spines),
  carp's barbels at the mouth. Before: one pointed "rocket" for all, the eye floating off the snout, slab fins.
- **Saw:** a Japanese pull saw: long thin forged blade widening to a square tip, 32 sharp teeth along its edge, a
  polished band, the maker's stamp, a tang into a long rattan-wound handle with a ferrule and an end cap.

## D304 — Polish-02 begins; #44: the reward card opens at once (11 Dec 2026)
`docs/requests/polish-02.md` (48 items) is built in its priority order; its three readings (#8 parallel jobs limited
by the factory's slots, #36 a sengoku-bune, #39 hot/cold/wind effects as suggestions) are taken as written until the
owner says otherwise. #44: a reward card no longer waits in the card queue (another open card, the action's hold, the
0.2 s pause): it opens the moment the claim is accepted, on its own layer above every other card (`REWARD_LAYER` 60).
Still only after acceptance (rule 7). Test: with another card open and a hold set, the card is there at once, on top.

## D305 — Polish-02 #40: orders follow the season (11 Dec 2026)
- `OrderRules.in_season`: a good is in season if its own season (crops, seasonal fish or fruit) is now and, for a made
  good, every ingredient of one of its recipes is, all the way down the chain. `orderable` = makeable now and in
  season. Customers' orders, the order board (now `OrderRules.make_board_order`, testable), ship crates, residents'
  wishes, today's special and the herbal requests all use it.
- Exception: a good out of season but in the storehouse may be asked for (never more than is stored), marked "Out of
  season ×1.5" and paid 1.5× (`OFF_SEASON_PAY`).
- When the season turns (`GameState.order_season`), every open ask that became impossible (board orders, taken
  orders, customers' offers, wishes) is dropped and refilled, with no penalty and a small notice.
- Tasks (#11–12) and ship/export orders (#34) will use the same rule when they are built.
- Tests: 40 board orders in each season are all makeable then; watermelon and a dish made from it are out of season
  in winter; in stock they may be asked for, marked, up to what is stored.

## D306 — Polish-02 #14: buying a plot or paddy buys exactly that one (11 Dec 2026)
The cause: purchases only counted up (`farm_land`, `paddy_land`), and the open ones were "the first N" in a fixed
order, so the plot that opened was the next in that order wherever the player clicked, and paddies opened two at a
time in places that could be far apart. Now the save keeps which ones are bought (`field_bought`, `paddy_bought`);
`buy_land {plot}` and `buy_paddy {paddy}` open the one asked for, priced by how many were bought; paddies are sold one
at a time (economy.md). Boards buy the first one not bought yet. Old saves keep exactly the plots and paddies they had
open (`land_v3`). Tests: buying plot 20 changes exactly plot 20; paddy 9 exactly paddy 9; old saves unchanged.

## D307 — Polish-02 #15: item cards no longer blink on hover (11 Dec 2026)
The real cause on the item cards: polish-01 #38 put a small "i" button inside each card. Moving onto it made Godot
send the card "mouse exited"; the card shrank back (its hover grow is pivoted at its bottom), which slid the "i" out
from under the mouse, so the card was hovered again and grew, and so on: a hover loop. Fixed once in the shared
button motion (`UiMotion.should_unhover`): a button keeps its hover look while the mouse is on one of its own
children. Test: over its own "i" it stays hovered; over anything else or nothing it lets go.

## D308 — Polish-02 #16: nobody walks on a bridge's railing (11 Dec 2026)
Two causes: walkers keep a little to the side of their line (townsfolk ±0.5 m, customers' starts ±0.6 m), which on a
two-metre bridge is the railing; and the walking height of a spot was its highest level surface, a railing's top
where one stands. Now (1) on a deck (`PlaceBase.on_deck`) walkers keep to the middle; (2) every level surface over a
spot is kept and the deck is the one that carries on across its neighbours (a deck runs wide; a rail's top, a post's
cap are narrow), so a rail is never walked on. (The market has no navmesh: its walkers follow the walking network and
these heights.) Test: under a rail, the deck's height.

## D309 — Polish-02 #5: a lantern's light and glow move with it (11 Dec 2026)
The cause: a place kept each object's glowing parts (where the light pool's lamps and the warm ground discs go) as
world points taken when it was placed, and the farm's lamps made at load stood on their own. Now glow points are kept in
the object's own space (`PlaceBase.set_glows`) and read through its current transform (RichLight; the ground discs
re-merge when any lantern moves), and each lamp made at load becomes a child of the piece it lights (`_attach_lamps`:
it moves and goes with it; the lighting skips lamps that went). Test: a moved lantern's glow point is where it is now.
FPS: same as before at the same load (13.0 / 13.0 and 12.5 / 12.8 ms, two paired runs).

## D310 — Polish-02 #6: grass grows right up to what stands on it (11 Dec 2026)
The causes: the market hid its grass by whole 2 m grid cells (a well cleared 2 × 2 m, a stall 4 × 4 m), and the farm by
each mesh's whole bounds (after the meshes are merged, a roof's eaves and a crown count). Now both hide grass only
where a thing touches the ground (its contact footprint, `Overlap.footprint`, polish-01 / D296) plus 6 cm; ground
tiles (paths, paving) still clear their cell. Pictures `grass_base` (a stall at the market), `grass_farm` (the well).

## D311 — Polish-02 #9, #13: tasks and chapter steps already done are rewarded at once (11 Dec 2026)
- "Build" goals also count what stands now (`GameState.built_now`: a farm building like the chicken coop, a town
  building type, or a family: shop, home, attraction), not only what was recorded since (a coop built before the
  goal, or before the records, counted 0: "Build your first chicken coop" with one standing).
- A goal met already when it first shows (a new one, or every open one when a game is loaded: `goals_seen`) is claimed
  straight away, with the reward card at once (#44). Not during the tutorial.
- #13: a chapter finishes by itself once all its goals are claimed (as before), so a chapter whose steps are already
  done is rewarded straight away too.
- Test: no coop → not met; a coop standing (never recorded) → met.

## D312 — Polish-02 #45: every item icon shows its name (11 Dec 2026)
Done once in the shared widget: `Icons.amount` with an item's id now draws an item tile (`Icons.item_tile`): the
picture, its amount tucked on the picture's bottom-right corner (×3, 2/5, in the colour it had), and the item's name
under it in the player's language (8 pt, centred, wrapping to two lines at most, never wider than the tile, an ellipsis
past that). Ingredients, orders, wishes, rewards in bubbles, pens, stalls, ships… all get it. Currencies and symbols
(coin, kokorozuke, clock, star) stay pictures only (polish-01 #41). Names come from the items' and farm items' data
(`Icons.item_names`, filled when the data loads). Item cards in catalogue windows already carry their names.
Test: every item's tile has a visible, wrapping name and a corner amount; a coin has no name. Picture `workshop`.

## D313 — Polish-02 #48: the number sits on its icon's corner (11 Dec 2026)
The number over a stall or a person was a fixed pixel offset from the old icon size; after polish-01 halved the icon
over people, it floated far to the side. Now (`GamePlay._tuck_badge`, in the shared world marker) it is placed from
the picture's real size, tucked on its top-right corner, a little smaller (22 pt, thinner outline; smaller again on
a half-size picture), for stalls, people and every other marker. Picture `markers`.

## D314 — Polish-02 #47: the board tells when a ship order is ready (11 Dec 2026)
`GamePlay.board_ready`: the board's orders and ship crates that can be filled now, plus a ship in port. The Orders
button's badge counts them (with taken orders and wishes ready to give, as before), and the farm's order board shows
a ready marker in the world with the count (the same style as the farm's ready count, polish-01 #12). Test: one order
fillable counts 1; the ship's crate once its goods are in, 2.

## D315 — Polish-02 #17–19: the HUD laid out like Hibi Town's (11 Dec 2026)
- **#17 top left:** the Town level card and the currency card together; under them the **burger** (Menu: Settings,
  Hide the interface, Staff, Achievements, Photo, Town news; it folds once one is picked, like Hibi Town's HUD menu)
  and **Chapters** beside it (shows or hides the chapter's goals card, now under them).
- **#18 bottom right:** the main buttons (Storehouse, Orders, Shop, Build, Books, Today) are one "+" button that
  unfolds them in a column above it and folds again once one is picked; while folded it carries a badge when an order
  is ready or a task can be claimed. The tutorial points at the "+" first (`dock_target`); rewards fly to it.
- **#19 top right, one group:** the day (its ring, "Day N"; it still opens the day's report), the time and period, the
  season and weather **with the temperature** (new, `Weather.temperature`: the season's mean, the hour, the weather;
  #39 builds on it), today's special, the **customers in town now**, the notification bell.
- The place plaques (Farm, Market, Forest) moved to the bottom left, where the day sign was.
- Pictures `hud_market`, `hud_farm`, `hud_menus` (both menus open).

## D316 — Polish-02 #20: the Town level card opens the town's analytics (11 Dec 2026)
The town overview (polish-01 #44) opens on a new **Overview** tab: the town (stalls, stores, restaurants, homes,
citizens / room, atmosphere), today (customers served, walked away, earned, spent, profit), the last days' income as
small bars (the last 7 kept days), the farm (plots, crops growing, ready, harvested today) and the bar to the next level.
The Citizens, Progress, Market and Farm tabs stay for the details. Picture `town`.

## D317 — Polish-02 #22: notifications show filled pictures and the person's face (11 Dec 2026)
Every note's picture (the list and the cards under the bell) is now a filled picture in the new art, never a line
icon: the note's own full-art picture, else its kind's (`GamePlay.NOTE_PICTURES`: kokorozuke, star, clock, orders,
shop, seed bag, lost pouch, home, goals). A note about a person carries "portrait:<id>" and shows their portrait:
rare customers, new residents, tips, orders running out or ran out, lost belongings, new story chapters.
Test: a person's note gets their face; every kind has a filled picture. Picture `notifications`.

## D318 — Polish-02 #23: the Orders window's sections are tabs on the left (11 Dec 2026)
The orders side panel (ribbons stacked) is now a window with its sections as tabs on the left: Taken orders,
Neighbours (residents' wishes), Order board (the board's orders and ship crates). It opens on the first section with
something in it (the order board when the board in the world is clicked), stays open after filling or giving (D226),
and keeps itself up to date (it rebuilds only when something shown changed). Picture `orders_tabs`.

## D319 — Polish-02 #24: a Land sale window (11 Dec 2026)
Clicking a plot or paddy not bought yet, or a 売地 board, opens **Land for sale**: Crop land, Rice land, and Ponds and
more land (ponds and new farm areas, which the board sold before) as tabs on the left; it opens on the section that
matches what was clicked. Every plot (or paddy) not bought is a card, the clicked one first ("This one · Plot 19"),
each at the next price (#14: priced by how many are bought; economy.md), bought with the confirmation card; the window
stays open to keep buying. When the field is all bought, a card places a plot anywhere on the farm. The old bubbles are
gone. Picture `land_sale`.

## D320 — Polish-02 #21: a home shows its people with their faces (11 Dec 2026)
Clicking a home opens its card straight away (no bubble first): its residents as cards with their portraits, names,
hearts, and their wish (or what they like), each opening their own card; "Residents n/room" on its tab; an Upgrade tab
(room at the next level, the materials with what the storehouse has, the price; the same validated upgrade as before).
Picture `home_people`.

## D321 — Polish-02 #46: change an order for coins or kokorozuke (11 Dec 2026)
`change_order {list, id, pay}`: one validated request (rule 6; confirmed first by the shared card). A board order or
ship crate gets a new one in its place (a crate stays a crate); a customer's order keeps its customer, time left and
tier with new goods (never paying less). Prices rise with each change in the same day (economy.md) and reset with the
day; the new goods follow the season and what can be made (#40, #12). In the Orders window every board order and taken
order has "Change" with both prices. Test: changed for its price, same place, makeable now, the next costs more,
kokorozuke works, refused without the money.

## D322 — Polish-02 #7: hired sellers restock their stall, shown and told (11 Dec 2026)
Sellers already restocked from the storehouse with the player's own rule (`stock`, up to the setup's numbers: D111).
Now what they put out is counted per stall (`today.restocked`) and shown in the stall's Staff tab ("They restock from
the storehouse by themselves: n goods put out today"); when the storehouse has none of the stall's goods left while its
setup is short, the seller stops and the player is told once (a Stalls-out-of-stock notification that opens the
stall's setup) until goods come back; the Staff tab says so too.

## D323 — Polish-02 #8: factories make in parallel, no queue order (11 Dec 2026)
Replaces polish-01 #36 (drag to reorder) and D268's queue: every Make starts its own timer at once and runs beside the
others, as many as the factory has places (`queue_size`: 5 as built, 12 at the last step, as the owner set on 11 Dec;
upgrades add places and speed). Collect takes every finished job, whichever place; the others keep going; the soonest
to end is the factory's front job (its ready marker, its Rush). Rush finishes that job only. The reorder rule, the drag
slot (`QueueSlot`) and their tests are gone; the window says "Making n/m" and each place shows its own timer.
Old saves: chained jobs keep their times and settle on the next collect. Economy note in economy.md (the owner's
reading of #8 confirmed as written: parallel jobs = places).

## D324 — Polish-02 #10–#12: Claim all, 15–30 daily tasks, each doable now (11 Dec 2026)
- #10: `claim_daily_all` claims every finished task in one request (one id, checked together: rule 6) and opens one
  reward card with the total; the Today window has "Claim all (n)" above the list.
- #11: `DailyQuests.count_for(level)` = 15 at level 1, one more per level, 30 from level 16 (the visit included). Besides
  the general tasks, one task per good the player can have now ("Rice: harvest n", "Mochi: make n", counted by the
  rules' grow_/make_ records); if still short, a bigger second round of a general kind that counts after the first.
- #12: a task is drawn only when it can be done now: its level reached, its building there (coop/barn for feeding, a
  stall for selling, a workshop for collecting), its water open, its crop unlocked and in season, its good made by a
  workshop the player has from ingredients they can get (no stall dishes). Test: levels 1–25, 15–30 tasks, never fewer
  as the level rises, every task checked against the rules. Old saves draw today's full list once (`daily.v`).

## D325 — Polish-02 #29/#30: helpers seen at their real work; a helper's card (11 Dec 2026)
- #29: the farm hands no longer wander the farm unhired. A hired helper or tsukumogami with a farm job (fields, orchard,
  animals, fishing, a workshop) stands about the yard (`FarmLife.refresh_staff`, every staff round); when the rules have
  work for them, GamePlay sends them to that field, tree, pen, fishing spot or workshop (`send`: straight when within
  12 m and dry, else by the paths), waits until they arrive (40 s at most) and work a moment (1.6 s, the work
  animation), and only then asks the rules (one request, as before), then lets them go (`release`). Each helper runs on
  their own (no helper waits for another's walk). While the farm isn't on screen they work at once (progress away from
  the farm stays). Pens and workshops are checked on a copy (`StateDiff.dry_run`) before anyone walks.
- #30: click a helper on the farm (or Info in Staff): portrait, level, job, contract time left, daily wage, and what
  they did in the last 24 minutes (one game day), summed by action and good. The rules keep the log
  (`staff[who].log`, `_log_work` in `_credit`, at most 60 entries and 24 minutes) and stamp `hired`.
  Reading to confirm: there is no fixed-length contract in the game: a hired one is paid every game day at midnight
  and stays until let go, so "time left on the contract" is the time to the next pay. If the owner wants fixed
  contracts (e.g. hire for 3 days), that is a rules change.

## D326 — Polish-02 #39: the weather changes how customers eat, from data (11 Dec 2026)
- `WeatherRuleData` (`data/weather_rules/*.tres`, from `tools/data/weather_rules.py`): rain, snow, cold, hot, wind,
  blossom breeze, falling leaves. A rule holds by weather kind (+ heavy hours for wind) and temperature range; it sets
  open seats, light seats, shelter tags, carry chance (+ a helping business), patience and eating time without
  shelter, wanted goods, helping businesses and tips. `WeatherRules` adds them up; Demand's weather goods and busy
  businesses now come from it (the season's goods stay in Demand).
- Customers: each brings their own (umbrella/fan) by the carry chance. Rain/snow: no stall stools unless carrying;
  benches only when sheltered (a piece tagged covered/shade/cool/warm within 3.5 m, or the bench itself); without a
  sheltered bench near the stall (12 m) their line patience × the rule's (rain 0.6). Heat: eat × 0.7, patience × 0.7
  unless sheltered or carrying. Wind: no stall stools. Restaurants (indoor) are unaffected.
- Shelter tags on build pieces (tools/data/attraction.py): the rest pavilion covered + shade; trees and bamboo shade;
  willow, koi pond, tsukubai, well, lotus cool. PlacePiece now carries its build piece's tags.
- Tips card when the rules in force change (not at session start, never over another window; one at a time), with a
  checkbox; the same setting in Settings ("Show these tips when the weather changes"). Test: test_weather_rules.
- Readings / not done: the umbrella shop is an attraction with no stock, so "out of stock" isn't modelled: it raises
  the share of customers carrying umbrellas instead. Hats and fans aren't goods yet (the fan and kite stall plays the
  same part as the umbrella shop). No brazier piece exists yet for "warm" (art to make). Customers don't visibly hold
  an umbrella yet (a prop on the cast: art). "Seats near the river or lake" count through the cool-tagged water pieces,
  not the shoreline itself.

## D327 — Polish-02 #1: market footprints hug the model's base, 1 m half-cells, no gaps (11 Dec 2026)
The market's 2 m cells left a stall (about 2.5 × 1.5 m) in a 4 × 4 m footprint and a restaurant in 8 × 8 m. Now:
- Each build piece has its measured visible `base` (tools/data/measure_bases.gd → tools/data/piece_bases.json →
  build_pieces.py): the parts of the model below 1.2 m, symmetric about its origin. Restaurants keep 6 m of width for
  their guests' seats beside the front.
- Standing pieces (stalls, stores, restaurants, homes, services, decorations: `BuildPieceData.half`) sit on 1 m
  half-cells (`MarketGrid.HALF`) and take ceil(base) half-cells (never more than their old cells). Ground tiles,
  paths, bridges, water edges, boats and the old town keep whole 2 m cells; land, paths and the walk network are
  unchanged.
- Saves keep their format: `q` (0–3) is now the first half-cell inside the `at` cell for any standing piece (it was
  only a small decoration's quarter, D297). Old saves and the town's seeds (q −1) stay centred exactly where they were.
- A piece with a front (needs_path) is set so its front edge meets a whole cell: a 2 m path can be there.
- The grid's layers: `half_at` (half-cell → uid) and `half_cells` (cell → uids) replace `quarter_at`; small things on
  a path's side (D300) still count two at most; a rider finds its host by the half-cells under it.
- Build mode: the held piece is centred on the mouse on the half-cell grid; its half-cells drawn green/red, its front
  cells and any path to lay as before. Copy/paste keeps each piece's q.
Examples (old → new): goldfish stall 4×4 → 3×2 m, umbrella shop 6×6 → 3×2 m, izakaya 8×8 → 6×4 m, rest pavilion
6×6 → 4×4 m, the well 4×4 → 4×4 (its base is big). Tests: footprints hug, side by side with no gap (and no overlap),
fronts meet a whole path cell; the quarter and rider tests updated. Picture `hug`. The farm already used contact
footprints (D296), so nothing changes there.

## D328 — Polish-02 #3: repaint ground tiles (11 Dec 2026)
Holding a path or ground tile (Paths category: earth, stone, brick, cobbles, gravel, plaza stones, grass) over a cell
that has another kind now paints over it, click or drag: `place_piece` replaces the old tile (`MarketGrid.
ground_to_replace`: a 1-cell tile of another kind, not the old town's, and the new one fits once it's gone); the old
tile goes back to storage (free, like Store) and the result names it; undo puts it back. The painted look is the same
path map with soft edges that paths and the ground under buildings already use (MarketWorld._paint_paths); painting
grass over a path clears it. Test `test_repainting_a_tile`. The farm has no ground tiles, so this is the market's.

## D329 — Polish-02 #4: one build mode bar for the market and the farm (11 Dec 2026)
`BuildBar` (src/ui/game/build_bar.gd) is the one bar both build modes show (Hibi Town's BuildModePanel, as the farm had
since polish-01 #25): Place... bottom left (the farm: what you have + the shop; the market: its catalogue window, now
opening on a "You have" tab of what is in storage before the categories to buy), Cancel (✕: undoes the whole session,
each step a request as Undo does) and Done bottom right. The market keeps Undo, Redo and More tools small beside
Cancel; Store and Sell for half moved into More tools (they act on the piece picked up; Delete still stores the one
under the mouse); moving is a click on a piece in both. Reading: the placing itself stays each place's own (the farm's
free placement on contact footprints; the market's half-cell grid with paths and land, D327), because their rules
differ; what the player sees and does is now the same.

## D330 — Polish-02 #2: the farmhouse furnished the way Hibi Town's house is (11 Dec 2026)
Hibi Town's farmhouse (read only: src/world/farm/farmhouse.tscn, house_interior, DecorLayer + FarmEditor) is a room
furnished with the farm's own editor: free placement, each piece's footprint, the same build bar. Ours had six glowing
rings per room. Now:
- HouseRules: pieces stand where the player puts them (25 cm grid, four turns); each takes its model's footprint
  (measured: e.g. futon 1 × 2 m, wooden bath 1.75 × 1.22 m); wholly inside one room clear of the walls and
  partitions, not on the irori hearth or another piece; the room it stands in decides whether it suits.
  `place_furniture {piece, x, z, turn}` (box or coins), `move_furniture`, `clear_furniture` (to the box),
  `undo_furniture` (Cancel: coins back if bought this session). Saves: `house_rooms._items` [{id, piece, x, z, turn,
  paid}]; a save from before (pieces on numbered spots) is turned into places once, where those spots stood.
- The house view uses the shared BuildBar (#4): Place… (You have / Shop), Cancel (undoes the session), Done; turn
  left/right beside them. A piece in hand follows the mouse with its footprint green or red (and why); R turns; a click
  sets it down or picks a placed piece up; Delete puts it in the box; Esc/right-click puts it back.
- The farmhouse outside keeps its contact footprint on the farm (D296), as Hibi Town's house takes only its base.
Test: placed/bought, wrong room, on another piece, on the hearth, across a partition, side by side, moved and turned,
boxed and placed again for free, an old save converted. Picture `farmhouse`.

## D331 — Polish-02 #41–#43, #26–#28: stores (11 Dec 2026)
- #41: every catalogue window (all stores, the storehouse, the build windows) gets the "i" details button by default
  (`open_window` sets `info_for`); the market's build catalogue cards have one too (`open_info("build:<id>")`).
- #42: a decoration's or a market piece's details card shows its model turning in a small 3D view (drag to turn 360°,
  a slow turn otherwise), with what it takes (m), what it stands on and what it holds (polish-01 #39 surfaces),
  atmosphere, whether its front needs a path, price and level. One SubViewport made with the card, freed with it.
- #43: catalogue cards are bigger (pictures 58 → 88 px, cards 150 × 160), four to a row; the build catalogue the same.
- #26: Tama's store sells only seeds, trees, farming items (the clearing tool and the net with them, kept once bought)
  and decorations. The farm's workshops, animals and waters are built from the farm's build mode (Place… tabs; also
  `open_farm_buildings`, which the fishing spot opens for a closed water); selling moved to the storehouse (Sell tab).
  Iwao's tool shop still sells the tools too.
- #27: in every catalogue window, cards still waiting for a level ("Level n") go after the ones that can be had now.
- #28: every store picture listed in docs/requests/polish-02-store-icons.md: 206 pictures, all filled art in the new
  look; the 17 market pieces that had only a line icon or shared an old picture ("home" for four houses) now have their
  own (`catalog_<piece>`, rendered from their models by tools/capture_icons.sh, which now draws every build piece).
  Still simple: the path tiles' swatches (plain tile models).

## D332 — Polish-02 #25: the land office's map of the market (11 Dec 2026)
The land office (Ishida's) opens a window: a picture of the market itself from straight above (an orthographic camera
in the market's own world, drawn once when the office opens and freed at once, kept 10 minutes), with every plot drawn
over it in its state's colour (yours green, rented amber, for rent gold, not yet grey) and a tag with its name and its
price and daily rent (or the level it opens at); a click picks a plot; beside the map its size, price, deeds, Rent by
the day and Buy (D257's rules unchanged). Replaces the side panel's painted map (kept as LandMap's fallback).

## D333 — Polish-02 #31: the forest reworked: tools, rarity, a bigger wood, real insects (11 Dec 2026)
- No collect points: everything in the forest is taken with a tool from Tama's store: the clearing tool for fallen
  branches, logs, rocks, bamboo and plants; the net for the animals on the old trees. Without it the rules refuse
  (`needs_cleaning_tool`, `needs_net`) and say where to buy it.
- Finds are data (`ForestFindData`, data/forest/finds, tools/data/forest_finds.py): 13 finds in 5 groups (wood, stone,
  bamboo, plants, animals), each with its tool, what it gives, its rarity tier (rarity.md, Common .. Legendary) and
  how long its spot takes to grow back (10 min Common .. 4 h Legendary). What stands at a spot is drawn by the rules
  from its group by rarity.md's shares, seeded by the spot and when it was last taken (UTC), so the view, the rules and
  a helper agree; the spot's group comes from the forest layout, never the client. Gathered goods go to the
  storehouse; a Rare-or-better find is announced. New goods: moss, bell cricket, stag beetle, firefly, jewel beetle,
  emperor butterfly (priced by rarity).
- The forest is twice as wide (120 × 92 m), with 62 spots (was 20); the animals and anything past Common show their
  picture over the spot. Helpers with the gathering job use the player's tools.
- The owner, 11 Dec ("redraw all the bugs realistic like the crops and trees"): every insect (the rhinoceros beetle and
  the five new ones) rebuilt from smooth lofted parts (head, shield, wing cases, segments), tapered jointed legs with
  spines, tarsi and claws, beaded or clubbed antennae, horns and toothed jaws, a pitted glossy chitin with its highlight
  and painted bands, veined wings with spots (tools/blender/item_icons_real.py: `_tube`, `_segment`, `_leg2`,
  `_antenna2`, `_wing2`, the "chitin" pattern). Tests: tools needed, the UTC respawn, rarity shares, the layout's
  groups and size. Pictures `forest`, `forest_finds`.

## D334 — Polish-02 #17/#19 fixed: "together" means one card (11 Dec 2026)
The owner: "when I said put the cards together on the screen it means put them in the same card". Top left is now one
card (Town level | coins, kokorozuke, atmosphere) and top right one card (day | time, weather, °C | today's special |
customers in town | the bell); each part is a section of its card with a faint line before it (`GameHud._as_section`),
no card of its own. Pictures `hud_market`, `hud_farm`.

## D335 — The top cards smaller, wrapping, never overlapping (11 Dec 2026)
The owner: "when the cards are together, make them smaller, they can wrap; don't make the cards overlay each other".
Both top cards sit in one wrapping row (`TopRow`, an HFlowContainer across the top): the level-and-money card left, the
day-and-time card pushed right by a spacer; when the screen is too narrow for both, the right card drops to a second
line on the right instead of covering the left one. Smaller contents: icons 26 → 22 px, counters 13 → 12, the clock
12 → 11, the level star 34 → 28, the bell 40 → 34, the day ring 30 → 24, tighter spacing. Pictures at 1600×900 and
1024×700 (docs/screenshots/hud_top_*.jpg).

## D336 — Polish-02 #37: the market's canal redrawn natural (11 Dec 2026)
The owner's screenshot (river-too-smooth.png: a straight channel, smooth plastic banks, a fence its whole length):
- The ring canal is wider (half width 4.2 → 5.2 m, its line 1 m further out so the town keeps its edge) and winds:
  resampled every 2 m and bent outward in long natural curves up to 5 m (tools/data/market_town.py `meander`), held
  straight where the bridges cross and by the river street's quay (PINS).
- The terrain carves rivers with ragged banks and a width that grows and narrows (WorldTerrain `river_bank_noise`,
  `river_width_noise`: data, 0.34 and 0.3 for the market); the shallows show where it is shallow.
- `RiverBanks` (src/world/water/river_banks.gd) finds the real shoreline along every river and dresses it: pebbles at
  the waterline, stones and the odd boulder, reed clumps in the shallows, weeds and grass on the bank; merged per 40 m
  tile (no frame cost measured: 18.0 ms before, 16.7 ms after, same load).
- The smooth far-bank modules are gone (kept for the look-dev place without terrain); the stone quay with its railing
  stays only by the steps in front of the river street (x −8..8). The water probe finds nobody in the water.
The farm's narrow stream keeps its line (the water wheel, the bridge and the pier sit on it) and gets the same bank
dressing. Pictures `river`, `river_b`.

## D337 — Polish-02 #35: the right water for the right life, and a port (11 Dec 2026)
- `WorldTerrain.in_sea` / `on_sea_beach` tell the sea from fresh water. RiverLife puts koi, lotus and ducks only in
  rivers, lakes and ponds; the sea gets its own: kelp and eelgrass on its bed, sea bream and horse mackerel swimming,
  and wakame drying racks on its beach. New world models, built the realistic way (tools/blender/item_icons_real.py,
  `_world`: sea_kelp_a, sea_eelgrass_a, wakame_rack_a, sea_tai_a, sea_aji_a; the lofted fish of D303).
- The fish pond is fresh water: it raises ayu, carp and shijimi only (a save set to a sea fish goes back to ayu). Nori
  and sea bream come from the sea once it is open (orders may ask for them then; the fishing boats sell them: #36).
- `Harbour`: the port on the sea at the port plot: a stone quay found along the real shore with bollards, the
  wholesaler's warehouse behind it, crates and barrels, two jetties out to platforms; the cargo and trader ships lie
  alongside them (`berths`). Picture `ships`.

## D338 — Polish-02 #36: the sengoku-bune and the fishing boats (11 Dec 2026)
- Both trade ships are now a realistic sengoku-bune (`ship_sengoku_b`, about 22 m, tools/blender/item_icons_real.py
  `ship_sengoku2`): a lofted wooden hull with its sheer and raised stern, plank seams, the black-lacquered wale, the
  stern house with shoji windows, the great rudder and tiller, the stem post; one tall mast with the huge square sail
  of white cloth strips sewn edge to edge (two black bands), its yards, shrouds, braces and stays; straw rice bales and
  barrels on deck. The trader's is 0.8×. They lie alongside the port's jetties (#35), bow to the sea. (The loft helper
  now carries its frame along each part, so nothing twists: the sail's strips hang clean.)
- Fishing boats: while the cargo ship is away (and the sea is open), two boats come home to moor alongside the jetty;
  a notice tells the player; clicking a boat opens their catch: sea bream (8) and nori (10) each time, at 1.3× their
  price (`Ships.buy_boat_fish {item, count}`, `boat_left`, `boat_bought` per away visit). They sail out when the ship
  returns. This is how the sea's fish reach the player now that the pond is fresh water (#35). Test in
  test_weather_rules. Pictures `ships`, `boats`.
- Not redrawn yet: the fishing boats' own model (an older one, D156 style).

## D339 — Polish-02 #34: sea trade: imports and the Imported goods store (11 Dec 2026)
Hibi Town's flow (ships on schedules) was already ours (D259): the cargo ship takes the player's goods abroad (export:
its crates) and the trader ship brings rare seeds. Now the trader also brings **goods from other lands** each visit,
for coins at 0.55× their price, a lot of 6–10 each: Chinese porcelain, silk cloth, Dutch glassware, Ryukyu brown sugar
(`Ships.IMPORTS`, `buy_trader {index, count}`; new goods kind 1 with no recipe, so orders never ask for them). They sell
at their full price in the new **Imported goods store** (the wholesaler's warehouse; opens at Town level 10; 4 × 4 cells,
base 7 × 6 m), so sea trade earns from the difference. Each good drawn at the crops' detail (blue-and-white jar with
its painted vine and flowers and a cup, a folded silk bolt with its cord and tassel, a cut-glass decanter and a goblet
with its twisted stem, brown sugar lumps on a banana leaf), line icons, the store's pictures. Test in
test_weather_rules. Economy note in economy.md.
Not done: the store uses the warehouse model at every level (no upgrade look yet).

## D340 — Polish-02 #32/#33: fishermen who really fish, and more of them (11 Dec 2026)
- #32 `FisherRig`: each fisherman sits on the bank where the land meets his water (found, not assumed:
  `_shore_seat`), facing it, in his `sit_ground` pose, his bamboo rod in his right hand (following the `hand.r`
  bone) out over the water, the line to his float, and a fisherman's loop: wait (the float rides the ripples) → a
  bite (it bobs and dips, the rod twitches) → the strike (the rod lifts, the float leaps out) → the cast (back and
  forward, the float lands with a splash ring). Round him: his creel with two tails showing, a net drying on its rack,
  his small boat moored along the bank. New world models drawn the realistic way: fishing_rod_a (cane with its nodes
  and cord grip), fishing_float_a, fish_creel_a (woven split bamboo), net_rack_a (knotted net, corks, rope coil).
- #33: each plot by the water, once the player has it, has a fishing spot (lakeside north: lake, the far bank: river,
  the port: sea, its water open): a "Fisherman wanted" mark there; hiring (300 coins, `hire_fisher {plot}`) brings
  Heita, Rokurō or Old Kanji, who fish there and sell part of their water's catch every day like Tetsu and Sota.
  Each fisherman sells only his own water's fish (the lake no longer sells sea fish: #35). Test in test_weather_rules.
  Picture `fishermen`.

## D341 — Polish-02 #38: the sunflower bed reads as sunflowers (11 Dec 2026)
Its petals were single flat faces that vanished from behind (culled), so only dark discs showed. Now (decor_objects.py
`sunflower`): each petal and bract a solid sheet seen from both sides; broad seed discs (14–17 cm) of 150 seeds in the
golden-angle spiral, near black at the heart to warm brown at the rim; two rings of 24 and 22 big, broad, bright-yellow
petals; tall thick stems (1.2–1.7 m) with six big heart-shaped leaves each, alternating up the stem; the morning
glories stay on their trellis behind. Picture: the catalogue's catalog_flowerbed_b.

## D342 — Polish-03 #1: moving a pre-placed object moves it, never copies it (11 Dec 2026)
The farm's pieces were saved by their index in the layout, and anything past the layout's own pieces by counting
back from the end. The extra plots (fields, paddies and ponds bought past the fenced 25) were put after the player's
decorations in play but before them on load. That threw the count off: a moved piece's place went into another
piece's entry, or into an index the next load skipped. A plot came back at its old spot without its crop, and a
decoration jumped onto another's spot.
- `PlaceBase.own_pieces`: the layout's own (shipped, pre-placed) pieces, still saved by index (`edits.pieces`).
- Every other piece carries its save entry (meta `entry`): a placed decoration its `edits.added` entry, an extra
  plot its `extra_plots` entry. A move writes straight into that entry, never by counting.
- Extra plots always stand right after the own pieces, in play and on load, so a plot's field key never changes. An
  older save's field keys move there once (`GameState.extras_first`).
- Plots and the tool shop can be moved, not stored.
- Test: `tools/smoke/move_probe.gd` (a new game in its own save folder). On the farm it moves the farmhouse, places
  a decoration, adds an extra plot with a crop and moves it. In the market it moves a seeded lantern post. Then it
  saves, reloads, and checks each is there exactly once at its new spot, the crop still on its plot. The old code
  fails it: the plot comes back at its old spot without its crop. The market already saved by uid and passed.

## D343 — Polish-03 #2: the day's extras card, picture left and words right (11 Dec 2026)
Today's special is a good, so its id went through `Icons.amount`, which draws a good as an item tile with the words
tucked over its corner, on top of the picture. `GameHud._today_entry` now draws every extra (today's special, the
fair, the blessing, rush hour) as its picture, then its words beside it, both centred on one line. The good's name
shows on hover. Checked in English, German, Russian, Japanese and Vietnamese (shots `rush_card_<lang>`, in
docs/screenshots/polish03).

## D345 — Polish-03 #4–11: one build mode for the farm, the market and the farmhouse (11 Dec 2026)
Replaces polish-01 #25 and polish-02 #4 where they differ. Shared pieces:
- `BuildSession` (src/features/build): the cart, what was placed from it, and undo/redo steps.
- `BuildBar` (src/ui/game): Place…, Undo, Redo, Discard and Done; the × over the held thing; the action pill;
  `ask_done` / `ask_discard` through `BuildConfirm`.
- `BuildShop`: Place (Owned + Shop button) and the shop (sections, the quantity pop-up, "Add to cart"; with no
  session, "Buy" pays at once).
- `BuildRules`: `pay_build_cart` {items: [{key, qty}]} prices every key from the data (decorations and stalls from
  the catalogue, saplings, market pieces, furniture), refuses an unknown key or a locked one, then pays once and
  fills the stock; `sell_decor` sells a farm decoration that really stands there for half.
- Market rules: `place_piece` takes `owned_only` (never pays) and `cart` (an unpaid blueprint, drawn as it will
  be); `destroy_piece`. House rules: `owned_only`, `sell_furniture`, `destroy_furniture`.
- How each place keeps "pending until Done": the farm's moves edit the layout and its placements wait for
  `use_decor`. The market's owned pieces are placed at once (undone by request); its cart pieces are blueprints
  built after the payment. The farmhouse's owned pieces are placed at once; its cart pieces are shown and placed
  after the payment. Sales and removals happen on Done everywhere.
- The HUD's `set_build_mode` hides everything but the build bar, the hint and the short notes (and the place switch).
- The market loses its build grid and overlay (#9): one soft patch like the farm's, the piece shown as it is. The old
  blueprint mode, copy/paste and "More tools" are gone from the bar (copy/paste code kept, unused).
- #10: Tama's decorations and trees, and the market's Shop button (`open_shop_direct`), buy into the inventory
  and stay open.
- #11: saplings are in Owned; the shop opens on Trees while a sapling is in hand. They are planted (`plant_tree`) on
  Done.
- A place switch ends build mode (kept, cart dropped). An unfinished market session's unpaid cart is cleared on load.
Test: `tools/smoke/build_probe.gd`. On the farm: the HUD hides, the cart pays nothing until Done, two placed in a row,
Done pays exactly the cart, a sale pays half on Done, Discard undoes a move. In the market: two from the cart as
blueprints, Done pays and builds them, Don't buy takes one away. In the farmhouse: a piece from the cart placed after
Done pays. All pass. Pictures b3_* in docs/screenshots/polish03.
Not done: moving the farm's planted (free) trees in build mode; they are not layout pieces (their key is their
position).

## D346 — Polish-03 #12–16: stores, tools, farm buildings, the forest (11 Dec 2026)
- #12: buying seeds, farming items or tools keeps the store open, its counts refreshed (seeds still come to hand for
  when it closes). Decorations and saplings were already buy-only (#10).
- #13: Tama's store has a Staff section with "Hire staff".
- #14: Tama's store sections are Seeds, Trees, Tools, Farming items, Decorations, Factories, Animal pens and Staff.
  - Farm buildings are data (`FarmBuildingData`, data/farm_buildings), and `MarketRules.FARM_BUILD` and `ANIMALS`
    are read from it.
  - A building not built yet is not on the farm (no building site). It is bought into the storehouse
    ("building:<id>", one of each, via `pay_build_cart`) and placed with build mode; on Done, `place_farm_building`
    builds it where it stands (a pen with its first animals). An older save's built ones stay where they were.
- #15: tools are used up (see economy.md: price, uses and level of each). There are new tools: saw, pickaxe, sickle,
  forager's basket, shovel and animal trap, besides the bug net and the clearing tool.
  - `FarmItemData.uses`, `GameState.tool_wear`, `MarketRules.use_tool` / `tool_uses`. The "bought once" rule is
    gone.
  - The tool's ids are `tool_*`, because saw, pickaxe and axe are already building materials.
  - New pictures, realistic: shovel, basket, animal trap, clay, iron ore, hare (and their line icons).
- #16: the forest's pick-up spots are gone, and there is no glade round each thing. What is gathered is the forest
  itself:
  - trees and bamboo (saw), rocks (pickaxe: stone, moss, iron ore), yomogi (sickle), wild mulberries and matsutake
    (basket), bamboo shoots and clay (shovel), insects on the old trees (bug net), wild hares (trap);
  - 82 things in 8 kinds (tools/data/forest_layout.py, forest_finds.py);
  - each has its own UTC cooldown: a tree or rock stays as it is, plants grow back from small, a hare runs off and
    comes back, an insect is shown on its tree while it is there.
  - New world models: `hare_a`, `forest_shoots_a`.
Tests updated: the forest's tools and stacks; 8 kinds of things. The build probe buys the feed mill in the store,
places it with build mode, and Done builds it where it was put.

## D347 — Polish-03 #31–34, #23: section dots, HUD rows, the chapter card, details, staff Details (11 Dec 2026)
- #31: a window's sections (CatalogWindow tabs) take a fourth element, a notice (Callable → bool); its section shows
  a small warm dot while it says true (checked with the window's refresh). Wired in:
  - Orders: Taken orders (one ready to deliver), Neighbours (a wish you can give), Order board (`board_ready`);
  - Today: a task to claim;
  - the chapter's goals: a goal done, not claimed;
  - a pen's Animals: one ready to collect;
  - a factory's Make: a job done.
- #32: the day, the part of the day and the time in one row in the clock ("Day 4 · Afternoon · 11:00 AM"). The
  market sign keeps its ring and "Sold out" only. Town level and the money were already one row.
- #33: the chapter card no longer folds; the Chapters button shows or hides it.
- #34: a good's details start with its story: what it is, how it is used, where it comes from, how long and how
  many, and where it sells.
  - Where it comes from: a crop's plot, a tree (first fruit, regrowth, fruit per picking), an animal (its feed and
    time), the forest (the thing and its tool, how soon it comes back), fish.
  - A tool's details show its uses and the uses you have left; a decoration's, what it is for and how many you have.
  - Long values wrap in their own width, and the card scales down to fit any screen.
  - Care actions (#18) are added with that item.
- #23: a hired staff member's card has a Details button: role, speed (`MarketRules.staff_speed`: 15% faster a
  level), hire price and daily pay, contract time left, and the last 24 minutes' work.

## D348 — Polish-03 #35–36: the chapters are the tutorial, in a sensible order (11 Dec 2026)
- The separate tutorial is gone. Removed: `Tutorial`, its demos, the new game's "Play the tutorial?" question and
  the menu's Tutorial button. An older save's tutorial counts as over.
- The tutorial's quick timers now belong to the first chapter: a new game has `quick_start`, and
  `GameState.quick()` is true in chapter 1. Crops grow in 8 s, workshop jobs take 8 s, stall cooking 6 s, and a
  harvested plot needs no hoe.
- Chapter 1: plant 2, harvest 2, make mochi (was 3 and 3).
- Chapter 2, reordered: place your vegetable stall (Build), put 5 goods in a stall, sell 5 goods, build your first
  sweets store. Selling used to come first.
- The other chapters were checked and already made sense.
- `test_chapter_order`: walks every goal in order. Each goal kind has what must come before it (plant before
  harvest, a stall before stocking, stocking before selling, a home before residents, decorations before
  atmosphere, selling before orders). The test also checks that what a goal asks to build (a town building or farm
  building) opens by the level reachable at that point.

## D349 — Polish-03 #17–22: plants, care, pens, factories, the craft table, three staff roles (11 Dec 2026)
- #17: 10 new plants, all data (`TreeData.kind` and `care`; economy_data.py). Their realistic models are new in
  soft_trees.py: tree_chestnut_a, tree_yuzu_a, tree_peach_a, bush_tea_a, plant_banana_a, bush_blueberry_a,
  flowers_kiku_a. The sakura tree, bamboo grove and hydrangea bush reuse their existing models.
- #18: after a harvest a plant needs its care one time in two (seeded by the plot and the time; `care_plant
  {plot}`). Flowers and the sakura are watered, fruit trees have their worms removed, bushes, tea and bananas are
  pruned, bamboo has its old shoots cleared.
  - Until the care is given, `fruit_progress` is 0. Given after its next harvest would have been ready, that
    cycle's harvest is lost.
  - The plant shows the care's sign; its window says what it needs and why, and has the care button. A good's
    details name it (#34).
  - The orchard keeper gives the care first.
- #19: 5 new pens (duck house, bee hives, goat shed, sheep fold, rabbit hutch) and 4 new feed-mill feeds; the bees
  eat chrysanthemums from the farm. Each pen's model holds its animals, standing still (walking animals are left for
  later).
- #20: 8 new factories (jam kitchen, honey press, candle workshop, pickle house, soap workshop, dye house, loom house,
  charcoal kiln) with 11 recipes. Their models are drawn with the farm's factory kit (tools/blender/
  farm_buildings_p3.py), each showing its craft.
- #21: the craft table, a farm building. Its recipes make building materials, tools (a farm item) and decorations
  ("decor:<model>", into the storehouse to place).
- New pictures for the 25 new goods (realistic, item_icons_real.py) and their line icons.
- #22: farm helpers have three roles: Crop keeper (fields), Animal keeper (pens and the fish pond) and Orchard
  keeper (trees, bushes, flowers, bamboo, and their care).
  - They do order goods first (`MarketRules.order_needs`): a crop keeper sows what the orders need and harvests
    those plots first; an animal keeper tends those pens first; an orchard keeper picks that fruit first.
  - Each keeper beyond the first in a role makes the role 25% faster (`role_count` / `role_speed`: an extra turn in
    some rounds).
  - An older save's helper on another job keeps it until it is changed.
- Test `test_farm_content`. Pictures f3_factories, f3_pens and f3_plants.

## D350 — Polish-03 #24: skills and stats (11 Dec 2026)
- `SkillData` (data/skills; tools/data/skills_data.py): 6 branches × 3 tiers, one effect each (crop_speed,
  fruit_speed, animal_speed, craft_speed, patience, serve_speed, gather_yield, tool_save) and how much (10/15/25%;
  Market +15% wait, +20% serving, +25% wait; Gathering +20%, a quarter longer tools, +30%).
- One point a Town level from level 2 (`skill_points()` = level − 1 − learned: nothing to migrate). `learn_skill
  {id}` refuses with no point, the tier before not learned, or one already learned.
- Effects in the rules (rule 6): growth, fruit progress, animal seconds, `craft_seconds_for`, tool wear (a carried
  fraction spares a use now and then), forest yields. MarketVisitors multiplies patience and divides the sale time by
  the same `skill_bonus`.
- Your town (the Town level card) has Skills (the tree, Learn buttons) and Stats (all current numbers) beside the
  overview (polish-01 #44, polish-02 #20).
- Test `test_skills`. Pictures g3_skills, g3_stats.
Reading to confirm: one point per Town level; the branches as listed.

## D351 — Polish-03 #30: plot buying like Hibi Town's (11 Dec 2026)
Hibi Town's Buy Land window (land_window.gd, read only):
- one "Next plot" row, bought one at a time, each purchase confirmed and each making the next dearer, the next price
  said in the window and in the note after buying;
- area rows "x of y plots yours";
- once the field is all yours, "Place plots": tap free squares for as many as wanted, and Save buys them there.
Ours now does the same, replacing polish-01 #19–20 and polish-02 #24 where they differed:
- The Land for sale window shows one card, "Next plot · joins your field" (or the next paddy). It is bought with the
  confirmation card, and a note gives the price paid and the next one's. Then a card "Your field: 12 of 25 plots
  yours". Polish-02 #24 had a card for every plot.
- With the field all bought, "Place plots" (or rice paddies, or a pond from Ponds and more land) opens the farm's
  build mode with that plot in hand. Each one set down past what the player has goes into the cart at its own price
  (paddies and ponds a little dearer each); Done pays the cart in one request (`pay_build_cart`, "plot:<kind>"),
  then `place_extra_plot {owned}` sets each down from it without paying again. The old one-click-one-payment hand is
  no longer used from here.
- Farm areas (the meadows) stay as before under Ponds and more land.
- Test `test_land_like_hibi`.
Old rules replaced: polish-01 #19 ("buy more one at a time, choose which", now the next in order) and polish-02 #24 (a
card per plot).

## D352 — Polish-03 #29: the farmhouse twice the size, rooms to unlock, furniture art, lights (11 Dec 2026)

- **The owner:** "Remove the text inside the farmhouse; every decoration needs its icon art; add many more
  decorations: normal ones, ones with glowing lights, and animated ones; a lights on/off option; make the farmhouse 2×
  bigger, with more rooms to unlock, like Hibi Town (read how Hibi Town does rooms and copy the flow); the shop is the
  build shop."
- **Hibi Town's flow, copied:** its house grows in levels ("Make it bigger · coins, from level N"; house_window.gd);
  each level opens more of the floor, rooms not built yet stay dark. Here: `HouseRules.HOUSE_STEPS` (3 steps),
  `ROOM_LEVEL` per room, `upgrade_house {}` (refuses `locked`, `not_enough_coins`, `top_level`; confirmed with the
  Buy? card), `fits` refuses `room_closed`. The interior is rebuilt round the new rooms at once.
- **The house:** 20 × 12 m + engawa (was 14 × 8): 272 m² with the engawa against 134 (2.0×). Floors from the rooms'
  data (`FLOOR_KIND`: doma, tatami, stone, slats, planks, engawa); partitions found from shared room edges, a 1 m gap
  in each. An older save's furniture is moved into the same room of the bigger house (`OLD_RECTS`, once: `_v2`).
- **No text inside:** room name labels, the title, the placing hint and the first-time guide card removed; only the
  reason a piece can't stand there shows while placing.
- **Furniture:** 27 pieces (13 redrawn at the realistic level, 14 new), each with its picture. `FURNITURE` gains a
  kind: "light" pieces carry an OmniLight; "anim" pieces have Anim* parts moved by `FarmhouseInterior._animate`.
  The shop notes "It glows…" / "Something in it moves.".
- **Lights:** `house_lights {on}` (a switch, nothing paid or given), saved in `house_rooms._lights`; off hides the room
  lamps and the pieces' lights (the house goes moonlit at night).
- **Tests:** test_farmhouse_rooms.gd (2× floor, rooms apart, steps and refusals, lights saved, models + pictures +
  moving parts, old furniture moved in); test_farm_land.gd moved to the new rooms. Shots i3_house / _dark / _new,
  i3_furniture_icons.

## D353 — Polish-03 #28: no "rare customer arrived" notification (11 Dec 2026)

- **The owner:** "Remove the 'rare customer arrived' notification in the market (updates polish-01 #9)."
- `GamePlay.rare_arrived` no longer posts anything; the `rare_customer` type is gone from `Notifications.TYPES` (and
  its setting). Rare customers still come, tip and gift as before (D91, D250); the player finds them in the crowd and in
  the Customer Book. test_notifications checks the type is gone.

## D354 — Polish-03 #26: lanterns along the way in, not a string (11 Dec 2026)

- **The owner:** "Remove the light string that runs from outside the gate across the bridge; put lanterns along that
  way instead."
- The string was `LanternStrings` hanging over every walk path, the road in included. The way in is the walk path from
  the layout's `gate_point` to the gate (`GateLamps.way_in`); strings keep 2.5 m off it. `GateLamps` sets lantern posts
  (town_lantern_post) every 4.5 m on alternate sides, none within 3.5 m of the bridge's middle (it has its own lamps),
  and a pair just outside the gate. Shots j3_gate, j3_gate_far.

## D355 — Polish-03 #27: the land office, a real building; its map redone (11 Dec 2026)

- **The owner:** "A real building in a visible spot (not a signboard). Its modal and map get a proper redesign that fits
  the game's art (painted map, Japanese-styled frame, clear owned / for rent / price markers). The current UI looks
  cheap."
- **Building:** `town_land_office` (tools/blender/town_objects.py; 6.3 × 5.2 m, 3 × 3 cells): an open front under a
  tiled roof, the clerk's counter (abacus, ledger, seal box), shelves of rolled maps, the painted land map on a board
  out front (card `land_board`), the land sign hung from the eave (card `sign_land`, a picture, no writing), an indigo
  noren, survey stakes and a red-and-white measuring rod. On the main street by the gate; an older save's board is
  taken away and the building set as near its place as there is room (`TOWN_EXTRAS` 6, `_rebuild_land_office`).
- **Map:** `LandMap` redone: the market's picture painted by a shader (as bright at any hour, warm washi tones, inked
  edges, paper grain, an old map's darker edges) in a lacquered frame with a gold line, brass corners and scroll rods;
  plots by state: yours (green wash, solid edge, a vermilion seal), rented (amber), for rent (dashed gold edge and a
  wooden price tag), not yet (greyed, dashed, the Town level); names on cream paper slips; the chosen one ringed in
  vermilion; a compass; a legend under the map. Sized to the map's shape (`LandMap.size_for`). Shots j3_land_office,
  j3_office_building. Two long names on narrow plots are cut short on the map (the side panel shows them whole).

## D356 — Polish-03 #25: the market ×3 (11 Dec 2026)

- **The owner:** "Market ×3 bigger (area). Keep performance: chunk the market, LOD and visibility ranges, MultiMesh for
  repeated props, grass culled by distance, NPC count capped by what's on screen. Check FPS before/after and report it.
  Land rent (polish-02 #25) covers the new area."
- **Land:** seven new plots (31,492 m² of plots in all, 3.04× the 10,348 before), each with a name, a price, deeds, a
  Town level and the day's rent (`LandRent.daily`), on flats added to the terrain; the hills there moved outward. The
  grid reaches past cell (0, 0): `MarketGrid.MIN` (−20, −20), `SIZE` (116, 92). Saves keep their cells: no migration.
  The camera's bounds cover it and it zooms out a little further (95 m).
- **Performance:** grass and its extras in 40 m tiles culled by the camera and by distance (150 m, MultiMeshChunks);
  small pieces not drawn past 110 m, middling ones past 170 m; at most 36 people drawn, none off screen (NpcBudget);
  river bounding boxes speed up the terrain's height (start-up over more cells). The repeated scenery was MultiMesh
  already (grass, flowers, reeds, stones, the forest); the lamp posts are merged meshes (MeshMerge).
- **FPS (1600 × 900, uncapped, tools/smoke/market_fps.gd):** cool first runs, before 10.4–11.3 ms median (88–96 fps).
  Alternating runs on a warm Mac (both drift together): after vs before close noon 14.75 vs 14.85 ms, far noon 14.65 vs
  14.35, far night 14.95 vs 14.60, close night 16.0 vs 15.75: within ±0.35 ms (~2%), three times the land at the same
  frame cost. With the game's own 60 fps cap the market holds 16.7 ms with a p99 of 16.7 ms (the cap). Smoke play: no
  errors, nothing over 40 ms.
- **Not done:** the new land is open meadow (no scenery dressing on it yet).
- **Tests:** test_market_bigger.gd (×3, apart, inside the grid, mostly land, rent and names, old cells kept);
  test_market_build's cell loops from MIN.

## D357 — Polish-03 #37: more sections in the collection book (11 Dec 2026)

- **The owner:** "More sections in the collection book for the new content: trees and plants, animals (farm and wild),
  forest finds, sea and river fish, imported goods, crafted items, decorations, rare customers."
- `Books.pages(state, book)` lists any book as pages (id, name, picture, times); `found` and the `claim_book` rule use
  it, so every section pays half and whole like the first three. Sections in `Books.ORDER`; tab pictures `TAB_ICONS`.
- Found when it happened: trees `plant_<tree>` (new; or growing now), animals `animals_bought` (pens) and `find_<id>`
  (forest groups animal and critter), forest finds `find_<id>` (the other groups), fish `catch_` (the Fish Book, named
  "Sea and river fish"), imports `import_<id>` (new, the trader's imported goods), crafted `make_<output>` (the craft
  table's recipes, named like its window), decorations `place_<piece>` (new, every market decoration placed) and
  `furnish_<piece>` (new; or standing now), rare customers `met` (Rare and rarer, their portraits).
- Older saves: what stands now (trees, pieces, furniture) counts; what happened before these counters (an import, a
  piece since removed) does not.
- Tests: test_book_sections.gd. Shots k3_book_animals / _decor / _rare.

## D358 — Polish-03 #38: a World Map like Hibi Town's (11 Dec 2026)

- **The owner:** "World map like Hibi Town with: Farm, Market, Woods (the forest), Mountain, Island (locked, later).
  Read Hibi Town's world map and match the flow. Build Farm, Market, Woods and the map itself now."
- **Hibi Town's flow, matched** (src/ui/world_map/world_map.gd there): the Map button (and M) opens the illustrated map
  over everything (the world takes no input); each area a marker, the current one marked; choosing one opens a card
  (picture, what is there, Travel); only Travel travels; ✕, Esc or the shade never do.
- **Here:** `WorldMap` (src/ui/game/world_map.gd), opened by the Map button at the start of the place bar or M
  (`Places.open_world_map`); the painting `assets/ui/art/world_map.png` (tools/paint/world_map.py: the land on washi,
  the farm's fields, the woods, the snowy peaks, the market round its lake and river, the misty island; no writing);
  markers with each place's picture on cream slips, "You are here" in vermilion, dashed roads (a white sea way to the
  island). A place not open yet is greyed with a lock and says why: the Mountain "Opens at Town level 4", the Island
  "Later". Travel uses the usual switch (noren curtain). The place bar keeps its Forest · Farm · Market buttons.
- Tests: test_world_map_mountain.gd. Shots l3_world_map, l3_map_card, l3_map_locked.

## D359 — Polish-03 #39: the Mountain (design, and its first floor) (11 Dec 2026)

- **The owner:** "Mountain: wild animals and resources to gather, with deeper areas unlocked as you go (like Stardew
  Valley's mines, floor by floor). Write docs/mountain.md first and build a first small version after it."
  Reading to confirm: **cozy, no blood; wild animals are caught, calmed or driven off, never fought.**
- **docs/mountain.md:** five floors (Foothills, Cedar slopes, Rocky ridge, Hot spring valley, The summit), each opened
  by Town level and a thing built; their finds, animals and how (calm with food, drive off with a bell, catch and let
  go), tools (the Woods' tools, a bell, food), risks (time and tool uses only; weather hides spots; nothing lost),
  rewards.
- **Built (floor 1, the Foothills):** `MountainBase` (extends ForestBase), layout from tools/data/mountain_layout.py
  (46 spots: rocks, ore veins, herbs, mulberries and chestnut trees, serows; pines, boulders, a shrine), terrain
  mountain_world.tres (a terrace among peaks), finds in data/mountain/finds (stone, iron ore, clay, yomogi, chestnuts,
  mulberries, wool). Gathering generalised: `MarketRules.GATHER_PLACES` (layout and finds per place), spots
  `gather:mountain:<i>`, `gather_place`, `all_finds`; a find whose tool is a good (goat feed) uses one up (calming);
  the mountain refuses `locked` below `MOUNTAIN_LEVEL` (4). New models serow_a and mountain_ore_vein_a
  (item_icons_real.py, world). The serow goes from view while it "grows back" (wanders off), like the hare.
- **Not built:** floors 2–5, the bell, monkeys, signposts between floors, the hermit. The serow model is still simple;
  the terrace's turf reads close to the woods' (a greyer look is set on the ground; the lawn tufts keep it green).

## D360 — Polish-03 #40: an endgame proposal (11 Dec 2026)

- **The owner:** "Write docs/endgame.md as a proposal for the owner. Options: mountain depths, the island, sea trade
  routes, festivals, collection completion, rare spirit visitors." Nothing built (proposal first).
- docs/endgame.md: the problem (automation leaves little to decide), six options with what the player does, fit, size
  and what they build on, a recommendation (collection completion, then festivals, then mountain floors and rare
  spirits; the island as an expansion; sea routes any time), the rules every option keeps, and four questions.

## D361 — Polish-04 begins; one input gate for pop-ups (#1) (12 Dec 2026)

- **The owner:** "While the mouse is over a modal, only the modal gets hover, click and scroll. Nothing under it may
  react: no world hover highlight, no camera scroll, no tooltips from the map. Fix it once in a shared input gate."
- `docs/requests/polish-04.md` (40 items) is built in its priority order (A → J); where it differs from polish-01–03,
  it wins.
- Root cause of the hover blinking: the world's hover asked only `gui_get_hovered_control()`, which misses a pop-up's
  labels, pictures and gaps (they ignore the mouse), so the world glow and its tooltip flickered as the mouse crossed
  a card. `ModalGate.pointer_over_ui()` is now the one test: a hovered control, or the mouse inside any visible
  pop-up's rectangle (`ModalGate.over_modal`). The world's hover glow, its tooltip and the farm's hand use it; the
  camera already ignores wheel, drag and keys while a pop-up is open (polish-01 #34).
- Test: `test_modal_gate.gd` (a card whose words ignore the mouse still holds it; beside it the world gets it).

## D362 — Polish-04 #2, #3, #4: no grid in the market's build mode; Make shows at once; plates wrap (12 Dec 2026)

- **#2:** the market builder's cell overlay was on by default and drawn again after every change, so the grid came
  back after the first placement. It is off and gone from the More menu; only the soft footprint under the held
  piece shows (polish-03 #9).
- **#3 (the owner: "after Make, the item must appear on the slot at once; pending, confirmed, rolled back if
  refused"):** the job goes on its place at once, dimmed with "…", and the window is drawn again that frame; the
  request goes; accepted, the place shows its timer and the pop sound plays (rule 7); refused, the pending job comes
  off and the reason is toasted. The lag was the window's half-second refresh.
- **#4 (the owner: "the card must fit any text in all 10 languages; autowrap with a max width; resized from the real
  text size after the font loads"):** name plates wrap (word-smart) at 420 px into at most two lines, measured with a
  TextParagraph using the label's font and fallbacks; only beyond two lines does the size step down, then an
  ellipsis. The plate is sized again a frame later from the same words (fonts loaded). The plate sheet
  (`tools/smoke/plate_sheet.gd`) shows every tier with each language's longest name inside its plate.

## D363 — Polish-04 #5, #6: fixed button cells; no size change on hover (12 Dec 2026)

- **#5 (the owner: "Hide the interface wraps and pushes its icon up; every grid button gets a fixed-size cell, the
  icon at a fixed position, a label area two lines high aligned to the top; long labels wrap or shrink"):**
  `Icons.captioned` (every round button with a name under it: burger, dock, build bar, photo mode, front view, the
  action bubble) is a top-aligned cell: the button first, then a label two lines high (`Icons.fit_caption`: the font
  steps down to 9 until the words fit two lines, then an ellipsis). Catalogue cards keep the picture at the top, a
  two-line name area and a one-line price; the action panel's and the level card's grids use the same caption.
- **#6 (the owner: "buttons have a fixed size and never scale; use a colour or glow change for hover"):**
  `UiMotion.attach_button` no longer scales: hover brightens the button (a warm tint), a press dims it.
  Test: `test_buttons_never_change_size_on_hover`.

## D364 — Polish-04 #33–38: the Map button, the dock, the level card, decorations, the chapter hint (12 Dec 2026)

- **#33:** the Farm / Market / Forest plaques are gone; one round Map button bottom left (a clearer icon: a folded
  map with a pin), with the farm's waiting count on it. The World Map's Travel moves between places.
- **#34:** the burger menu (4 columns) also holds Storehouse and Collection book.
- **#35:** no "+" button: Orders, Quests (today's tasks), Shop, Build stand in one column bottom right, always shown,
  each the same 50 px button in a 66 px cell; their badges are on them.
- **#36:** the level-up card has a Got it button (its ✕ and a click beside it still close it; a click on the card no
  longer does). When the level lets you hire staff, it lists them with their portrait and what they do (a seller, a
  farm helper and their best job, a tsukumogami and its one job).
- **#37:** clicking a decoration in the world opens nothing (its name still shows on hover); details stay in the store
  and the inventory. Replaces polish-01 #5 for decorations.
- **#38:** a "?" on the chapter card: the first open goal's next step as a toast and a pointer: the Map button when
  the goal is done in another place, a dock button (Build, Orders), or a gold arrow bobbing over the building or
  field (the farm store when there are no seeds, the workshop that makes it, a stall) with its hover glow, for 6 s.
  The goal guide's "Go to the farm (top left)" now says "Open the map (bottom left) and travel to the farm".

## D365 — Polish-04 #8–16: the build mode, the owner's flow (12 Dec 2026)

Replaces polish-03 #4–11 (D345) where they differ. In the farm's and the market's build mode (the shared `BuildBar`):
- **#8:** Place… opens on the owned things (the cards first); the Shop is a small button in the window's title row
  (`CatalogWindow.head_extra`).
- **#9:** picking an owned thing puts it in hand at once; right click or Esc lets go (the farm now hears the right
  click too: a click, not a camera turn).
- **#10:** every thing set down this session has a small ✕ over it; it goes back (the farm: its own undo step; the
  market: `undo_place`, back to the inventory, or out of the cart).
- **#11:** clicking a placed thing chooses it: a green footprint patch round it, as while placing, and small round
  buttons over it with no card: ✕ (let go), Move, Sell, Put back (only those it can do; Destroy is gone from the row).
  Right click or Esc lets go.
- **#12:** trees planted on the grass can be chosen and moved (`move_tree` {from, to}: the same planting rules; the
  tree keeps its kind, age and fruit). Tama's Trees tab has "Plant trees": tree build mode, where Place, the shop and
  clicks are trees only.
- **#13:** Save (a new button beside Discard): pays the cart (each chosen with its quantity), keeps every move, sale
  and placement, and stays in build mode with a new session; no confirmation. Done and Discard still ask.
- **#14:** beside Place… the thing in hand (picture, name, how many are left) and "Buy one more" (one into the cart).
- **#15:** build mode only on the farm and in the market: no Build button elsewhere, `BuildMode.start` refuses other
  places, G only works there. The farmhouse has its own interior build (#24).
- **#16:** the default coop's and barn's old paddock segments are left out (their places in the layout stay: saves
  use the indices). Every pen building carries its own fence (`PenFence`: a yard of 1 m segments with a gate, a
  child of the model, so it moves with it); the animals graze inside their pen's own yard.
- Also found: placing one's own piece in the market asked "Trade?" every time (an inventory piece counts as spent);
  placing owned or cart pieces is now sent confirmed (nothing is paid there).
Test: `tools/smoke/build_probe.gd` (Buy one more, the ✕, Save, a planted tree moved, the market's ✕ and Save: all pass).

## D366 — Polish-04 #17, #18: plots start bare; 15 open, 50 to a group (12 Dec 2026)

- **#17 (the owner: "plots start untilled, new plots and those at the start; add chapter tasks for till a plot and
  plant rice"):** a new save marks plots tilled (`GameState.tilled`, `soil_v2`): every plot is bare until hoed, and
  bare again after a harvest. Older saves keep their soil as it was (`untilled`). Chapter 1 now: Till a plot with the
  hoe, Plant 2 crops, Plant rice in a paddy (paddies need no hoe; `plant_rice` is recorded), Harvest 2 fields, Make
  mochi.
- **#18 (replaces polish-01 #19, keeping polish-03 #30's flow):** 15 plots open; the field's other 35 bought one at a
  time, each dearer (60 → 1,318), a level later every four; then plots placed anywhere, at most 50. Old saves keep what
  they bought (and gain the new open ones).
- Tests: `test_polish04_rules.gd`, `test_market_rules.gd` (old saves keep their soil).

## D367 — Polish-04 #39: slower levelling (12 Dec 2026)

- **The owner:** "planting crops alone must not reach level 2; about 20–30 minutes for level 2; later levels slower;
  show the curve in the decision."
- `xp_for(n) = 500 × n^1.6` (tens): L1→2 500, →3 1,520, →4 2,900, →5 4,590, →6 6,570, →7 8,790, →8 11,250, →9 13,930,
  →10 16,820, →11 19,910, L15→16 38,080, L20→21 60,340. A field's harvest gives its crop's XP once (was XP × pieces).
- A full 15-plot field harvested gives ~30 XP; with chapter 1–2's goals, the first goods, sales and orders, level 2
  comes after about 20–30 minutes. Test: a full field alone stays under a quarter of level 2.

## D368 — Polish-04 #19: Rush on every timer; one Rush button (12 Dec 2026)

- Every making place of a factory has its own Rush (`rush` kind "job", key "<workshop>#<place>"; the other places
  keep running); fields and pens keep theirs (in their bubble).
- One Rush button everywhere (`UiStyle.rush_button`): a fixed 96 × 32 button, a filled golden lightning (new art
  `rush.png`), the price and the coin (or kokorozuke) picture. No size change on hover (#6).

## D369 — Polish-04 #40: a skill tree like Diablo 4's (12 Dec 2026)

Updates polish-03 #24 (D350).
- **Data** (`tools/data/skills_data.py` → `data/skills`, `SkillData`): six branches of nine nodes (54, 3× the 18). Each
  node has a place in its branch (three columns, five rows: 1, 2, 3, 2, 1), ranks (1–3; a point a rank; the effect
  adds its amount a rank), the nodes it hangs from (`requires_any`: any one learned opens it) and the points already
  spent in its branch it needs (0, 2, 5, 9, 13). The first three ids of each branch are polish-03's: saves keep them.
- **Rules** (MarketRules, rule 6): `learn_skill` adds a rank when `skill_block` allows (a point left, not maxed, a
  node above learned, enough points in the branch); `skill_bonus` sums every rank. New effects applied by the rules:
  `sell_bonus` (sell_price), `order_bonus` (orders and deliveries), `rush_discount` (rush_price, at most half),
  `tip_bonus` (the kokorozuke roll), `xp_bonus` (add_xp); the old ones stay (growth, fruit, animals, crafting,
  patience, serving, gathering, tools).
- **View** (`SkillTreeView`): the branch tabs (with points spent) over the chosen branch's tree: round nodes (gold
  when learned, a warm pulsing ring when a point can go in, dim when closed), their rank and name under them, lines
  to the nodes they open (gold once lit). Hover: a tooltip with the name, the effect, the rank, what it needs and
  what it leads to. A click learns a rank.
- A red "!" on the Town level card while skill points wait.
Tests: `test_skills.gd` (54 nodes, each linked and in its own place; ranks, links, branch points, max rank; the new
effects).

## D370 — Polish-04 #23, #25–31: the market ×2, the temple's bridge, the luxury ship, land only bought, the forest store and clearing, the Lost & Found desk (12 Dec 2026)

- **#25 (replaces polish-03 #25):** the market is about twice its original land (23,100 m² of plots, was 10,350): the
  old town and five plots in the lake's valley, west (fields, wood, south-west shore) and east (terraces, meadows). The
  northern ridge plots are gone (mountains again, as before polish-03); a save that bought one has its price back, and
  pieces standing off the grid go back to the inventory (`MarketRules.retire_plots`). Grid x −104..128, z −100..44;
  camera bounds and distance trimmed. Chunked grass, draw ranges and the NPC budget stay.
- **#26:** the north bridge's middle is x 18 m (cells 40–41); the temple and its gate now stand on that line (an older
  save's move one cell east). Checked by their meshes' centres: gate, bridge and hall all at x 18.
- **#27:** a lord's pleasure ship (gozabune, `ship_gozabune_a`, tools/blender/item_icons_real.py `ship_gozabune`, ~40 m:
  twice the trade ship's length, four times its size on the water) lies at anchor off the port all the time, rocking
  gently: black-lacquered hull, vermilion wale and gold trim, 44 oars, a two-storey pavilion with vermilion posts,
  shoji, a railed gallery and tiled roofs with gold ridge ends, red lanterns along the eaves, stern banners, a big
  sail with a vermilion crest. LOD: the import's mesh LODs (biased a little sooner), merged meshes, not drawn past
  260 m; rocked every frame only while the market is shown. Separate from the trade ships.
- **#28:** clicking land not bought yet opens a small card ("This land isn't yours yet · <plot>") with Open land office.
  No renting: `rent_plot` is gone, the office and the boards only sell; a save's rented plots become the player's (the
  rent paid counts as the price: cozy, nothing taken back). The map's legend: Yours, For sale, Opens later.
- **#29:** the forest store by the woods' way in (the tool shop building): its window sells the clearing and
  gathering tools (no farming items).
- **#30:** every tree, bamboo, stone and plant of the woods (decorative ones too) can be cleared with its tool, gives
  what its kind gives (by rarity, as the spots) and grows back (`MarketRules.clearing_group`); it glows on hover.
- **#31:** the guard post opens a Lost & Found desk like Hibi Town's: what it is for and what a return earns, each
  thing you found (picture, whose, when) with its own Return, Return all, and the last things given back
  (`return_lost {id}`, `GameState.lost_returned`).
- **#23:** no willows by the guard post (new towns don't get them; an older save's go).

## D371 — Polish-04 #24: the farmhouse: the room first, then its own build mode with rooms (12 Dec 2026)

Updates polish-03 #29 (D352); Hibi Town's RoomEditor (read only) is the model.
- Entering the farmhouse shows the room and one small bar: **Build**, **Lights on / off**, Turn left, Turn right and
  Leave the house (Esc leaves). Nothing is moved outside Build.
- **Build** opens the interior build mode: the shared build bar (Place… with the build shop's furniture, Undo, Redo,
  Discard, Save, Done; the ✕ and small action buttons over a chosen piece) and a **Rooms** panel on the left, as
  Hibi Town's: ◀ room ▶ (the open rooms; the chosen one ringed in soft gold on the floor), its **Floor** designs
  (tatami, honey boards, dark cedar, plain planks, flagstones, beaten earth, bath slats, an indigo rug) and **Walls**
  designs (cream plaster, ochre clay, sakura plaster, wood panels, indigo cloth, bamboo screen) as swatches, and
  **Make it bigger** (the rooms it opens, its price or the Town level it waits for): Hibi Town's renovations.
- A design is a request (`set_room_look {room, floor?, wall?}`: an open room, a known design; free) and the house is
  built again at once round the furniture. Walls show as a lining round each room as high as the low partitions, so
  every room still reads from above.
- Done and Discard (asked first) go back to the room, not out of the house; Save keeps it all and stays in Build.
Test: `tools/smoke/build_probe.gd` (the room first with its bar, Build opens the Rooms panel, a floor design applied,
Done back in the room): all pass.

## D372 — Polish-04 #7: a font with a Japanese feel, shipped for all 10 languages (12 Dec 2026)

- **The owner:** "change the game font to one with a Japanese feel (SIL OFL, brush or soft gothic) for titles and body;
  all 10 languages; matching fallbacks; show the owner 2–3 options first; keep numbers readable."
- Three looks were made and pictured on the same screen (docs/screenshots/polish04/h4_font_options.jpg): **maru**
  (M PLUS Rounded 1c body and titles), **kiwi** (Kiwi Maru titles over the M PLUS body), **zen** (Zen Maru Gothic).
  The owner asked to decide overnight, so **maru** is switched on (the only one covering Vietnamese and Cyrillic in
  the same face: no mixed fonts in a line); kiwi and zen stay one setting away (`UiFonts.LOOKS`,
  `display/font_look`) for the owner's pick.
- Chinese (Noto Sans SC 500) and Korean (Gowun Dodum) are shipped, subset, and become the base font while the game is
  in that language; every look falls back through M PLUS, Gowun Dodum and Noto Sans SC. Nothing is borrowed from the
  computer any more (Windows and Mac show the same).
- Details in docs/ui-localization.md "Fonts". Test: `test_fonts.gd` (every translated character, every look and
  language; Chinese takes its own base).

## D373 — Polish-04 #22: realistic animals and bugs that live; more wild kinds (12 Dec 2026)

- **Models** (`tools/blender/animals_real.py`, the crops' and trees' painted style: speckled fur, chitin, real parts at
  real size): the farm's chicken, cow, duck, heron, shiba and cat redrawn; new goat, sheep (a fleece of soft tufts) and
  rabbit for the polish-03 pens (their pen models no longer carry static animals); the wild hare and serow redrawn;
  new wild kinds: squirrel, tanuki, red fox, sika deer (the woods), wild piglet, snow monkey, snowshoe hare (the
  mountain); bugs: two butterflies, a dragonfly, a beetle, a cricket, a firefly. Each animal's head, legs, tail and
  wings are separate parts, each turning round its joint (`Anim*`, kept apart by MeshMerge).
- **Motion** (`AnimalMotion`): a walk cycle while the body moves (diagonal legs together; a bird's in turn), and when it
  stands a life of its own: looking about, eating (grazing; a bird pecking), now and then lying down to sleep (body
  sinks, legs fold, slow breathing); bugs flutter their wings and hop. Farm animals follow their character's walking;
  wild ones wander a little round their spot. **Cost:** nothing moves off screen (a VisibleOnScreenNotifier3D) or past
  42 m from the camera (a far animal stands as it is).
- **Wild kinds with rarity** (data: `ForestFindData.model`; tools/data/forest_finds.py, data/mountain/finds): the woods'
  animal spots hold a squirrel (Common), the hare (Uncommon), a tanuki (Rare), a red fox (Epic), a sika deer (Mythic);
  the mountain's a wild piglet (Common), a snow monkey (Uncommon, calmed with mulberries), the serow (Rare), a
  snowshoe hare (Epic). Caught with the trap (or calmed) and let go: a tuft of fur (wool) or the nuts they carried. The
  spot shows the one that is there now, alive; the old trees show their insect on the trunk, fluttering.
- The farm's pens all have live animals now (duck house, goat shed, sheep fold, rabbit hutch, with the coop and barn).

## D374 — Polish-04 #20, #21: the tea roaster redrawn; factory pictures from their models (12 Dec 2026)

- **#20:** the tea roaster (`ws_tea_roaster_lv1..3`, tools/blender/factory_real.py) in the crops' and trees' painted
  style: a timber shed on stone footings, plank walls each board its own shade, a gable roof of grey tile runs laid
  close with its ridge and end caps, and the work open at the front: the long roasting table (hoiro) over glowing
  embers, the iron pan on its clay stove with steam, flat bamboo baskets heaped with fresh tea leaves (each leaf its
  own blade), sacks, roped tea jars, a green noren with a white leaf, tea bushes beside it. Level 2 adds the drying
  racks of baskets; level 3 an annex with jars and a lantern. Same footprint as before.
- **#21:** every farm building has its own full-art picture made from its model (`fac_<id>`: tools/capture_icons.sh via
  IconCapture), used for its store card, the level card and its window; the pens' animal rows show the animal's own
  picture (`animal_<id>`), and the book's wild animals and bugs theirs.

## D375 — Polish-04 #32: the World Map and the land office map in 3D (12 Dec 2026)

- **World Map:** the painting is replaced by a living miniature (`MapDiorama`: a SubViewport with its own small world):
  a terrain mesh shaped from the places' layout (the farm's hills with patchwork fields, the woods, the mountain's
  peaks with snow, the market's flat by its lake, the river down to the sea, the island), the sea and the lake with a
  moving, glinting water shader, ~500 trees (two MultiMeshes), the town's houses and pagoda, the farmhouse and barn,
  the mountain shrine and the island's lighthouse; boats sailing the sea and the lake, clouds drifting with their
  shadows, smoke from chimneys; the camera breathes a little. The markers, roads, cards and Travel stay as before,
  drawn where the miniature's camera sees each place. **Cost:** it exists only while the map is open and draws only
  while visible (its window frees it).
- **Land office:** the map's picture is the market itself, live (its own orthographic camera over the plots, in the
  office's window: freed with it), so its water moves, boats sail and people walk; the plots, prices, seals and legend
  are drawn over it as before.
- Pictures: docs/screenshots/polish04/l3_world_map.jpg, l3_map_card.jpg, j3_land_office.jpg.

## D376 — Build mode: Build opens nothing, Place… holds Owned and the shop, bought at once, no copy in hand, chosen by its model (12 Dec 2026)
The owner, after polish-04: "The duplicated object in build mode in market is still there. In market, when click
build, it should just show that the build mode is on like the farm. The modal place will be like the shop modal but
with the owned section on top; when click on an item in that modal, player have to pay directly, the items bought
will go to owned section. In build mode, click on object counts, not the footprint." Replaces D345's cart and Shop
button and polish-04 #8 and #14 where they differ; the same in the farm, the market and the farmhouse (one build mode).
- **The "duplicate":** since polish-03 #9 the piece in hand is drawn exactly as the real one, and after a piece was
  set down the next one stayed in hand right over it: two of the same thing on one spot. Now the hand lets go after a
  piece is set down (paths, painted by dragging, stay in hand). The bar keeps it beside Place… with how many are left:
  its picture takes another in hand (`BuildBar.current_pressed`), Buy one more pays for one at once and puts it in
  hand. The market's "thing in hand" beside Place… also shows now on picking (it only showed after Buy one more).
- **Build** in the market only turns build mode on, as on the farm (the tutorial's vegetable stall still comes in hand).
- **Place…** (`BuildShop.open_place`): one CatalogWindow, Owned as its first tab (asked again on each refresh, so a
  purchase shows at once), then the place's shop sections. A shop card asks how many (BuyPopup, "Buy") and pays at
  once in one `pay_build_cart` request; coin sound after it is accepted (rule 7); the things wait in Owned. No cart:
  Save and Done have nothing to pay. The farm's plots keep polish-03 #30's way (bought as set down, paid on Done):
  their price rises one by one. `open_shop` while building opens Place… on the shop's section; `BuildShop.open_shop`
  is only the shop outside build mode now.
- **Clicking an object:** the market chooses the piece whose model the mouse's ray meets first (each mesh's box,
  then its triangles: `GamePlay._ray_hits`; `MarketBuilder._uid_under`); a piece painted into the ground (a path, the
  plaza) is found by its cell only when no model is under the mouse. The farm uses `GamePlay._object_under` (the same
  test, already used for hover); a field or paddy is also found by the ground under it. The farmhouse's furniture the
  same way (`FarmhouseInterior._piece_under`). Trees planted on the farm's grass are still found by where they stand.
- Test: `tools/smoke/build_probe.gd` (windowed): 57 checks, 0 fails, among them: Build opens no window; Place… has
  Owned first; a shop card bought 2 at once (coins down, cart empty, owned 2); after a real click-placement the hand
  is empty and no ghost is left; a click on the lantern's model chooses it, the ground beside it does not; its picture
  takes another; Buy one more pays at once; on the farm a click on a bench's body chooses it with the ground point
  far away; in the farmhouse a click on the tea set's model chooses it, one well away does not. Shots `b5_market_place`, `b5_market_after`, `b3_place` in docs/screenshots/polish05.

## D377 — Every market piece drawn once: the real cause of the "duplicated object" (12 Dec 2026)
The owner, after D376: "The duplicated object in market bug is still there; it does not show in code but shows in
the UI." Counting what is drawn (not what is saved) showed it: every piece of the market built at load stood twice on
the same spot, one under MarketWorld and one under MarketBase (5 seeded lanterns saved, 10 drawn). MarketBase builds
its MarketWorld in `_build_place()`; the world builds the player's pieces and adds them to the place's layout (its
decorations to `layout.pieces`, its town buildings to `layout.buildings`: visitors, benches and picking use them).
`PlaceBase._build_props` then walked the layout and built them all a second time. Moving a piece in build mode moved
the world's one; the copy under MarketBase stayed where it was. Since the copies sat exactly on top of the real ones,
it only showed once a piece was moved (or a building upgraded).
- `PlaceBase._build_props` builds only the layout's own pieces and buildings, taken before `_build_place()` (the
  market's layout file has none; the farm's are unchanged). Also fewer things drawn in the market.
- D376's "hand lets go after placing" stays (a second, smaller cause of the same look).
- Test: `tools/smoke/build_probe.gd` checks no piece's model stands under MarketBase outside its world, and the
  lanterns drawn equal those saved (5 / 5); 59 checks, 0 fails. A count-only probe (place, move, Save, Undo, Done,
  rebuild) over lanterns, benches, a vegetable stall and sakura trees: drawn = saved at every step but "moving",
  where the original is hidden under the ghost by design. Tests 371 pass (+ the known placeholder budget); smoke play
  no errors (market median 10.0 ms).

## D378 — The thing in hand stays in hand; the coins shown while building (12 Dec 2026)
The owner: "When the item is selected in build mode it should keep letting the player place it, like showing the
cursor: if it is still in stock it shows a green footprint, if not red, so the player can click Buy one more. Also
the Place modal and build mode should show the currency, so the player knows how many coins they have left."
Replaces D376's "the hand lets go after placing" (the real duplicate was D377's).
- After a piece is set down, the next one stays in hand, in the farm, the market and the farmhouse. Its footprint is
  green while one is left, red when none is, with "None left: Buy one more (bottom left)" beside the mouse (market,
  farmhouse) and the count beside Place… ("×0"). Buy one more pays at once and the same piece turns green. The
  market's count beside Place… is now kept true every frame while a piece is in hand.
- `CoinsTag` (src/ui/game/coins_tag.gd): the coin picture and the amount, followed every frame. In build mode it
  stands top left (the HUD steps aside: `BuildBar.show_coins`); in Place… and the shop outside build mode it stands
  in the title row, before the ✕.
- Test: build probe 62 checks, 0 fails (the next stays in hand in each place; none left: red with the Buy one more
  reason; Buy one more pays and it is no longer red; the bar's coins and Place…'s coins equal the player's). Shots
  b5_market_after (green, ×1), b5_market_none (red, ×0, the reason), b5_market_place (coins in the title row),
  b3_farm_hold (coins top left) in docs/screenshots/polish05. Tests 371 pass (+ the known placeholder budget).
- Then (the owner: "it should show the price in Buy one more"): the button reads "Buy one more ◯ 25", one's price as
  the coin picture and the amount (`BuildBar.show_current(…, price)`, in all three places); its plain line coin icon
  went, so there are not two coins. Probe 63 checks, 0 fails (the market's button ends with the lantern's price).

## D379 — A thing moved where it can't stand goes back to its last place (12 Dec 2026)
The owner: "When moving items or placing items somewhere not possible, the item needs to be placed back to the last
place, but it disappears." In the market, a piece being moved is hidden while its ghost follows the mouse; a click
where it couldn't stand sent the move, the rules refused it, and the piece was never shown again (still in the save:
it came back only on reload). On the farm and in the farmhouse it stayed stuck in hand.
- Moving, a click where it can't stand (red) puts it back where it was, shown, with "It can't stand there: it went
  back to its place." In the market the spot is checked before asking (`MarketBuilder._drop`), and a refused move
  also puts it back; on the farm `_cancel_hand`; in the farmhouse `_click_held` → `_drop` (rebuilt from the save).
- A new thing (nothing to go back to) stays in hand, red, with the reason, as before.
- Test: build probe 66 checks, 0 fails: a market lantern moved onto the town hall is back at its cell and shown; the
  farmhouse moved where it can't stand is back at its place; a tea set moved off the floor is back. A first probe
  on the old code showed the lantern left hidden (visible false). Tests 371 pass (+ the known placeholder budget).
- Then (the owner: "don't put it back to its place; just don't allow it and keep the item selected"): a click where
  the thing can't stand does nothing: it stays in hand, red (in the market with the reason beside the mouse), its
  place unchanged; Esc or a right click lets go and shows it at its place. A move the rules refuse keeps it in hand
  too. The market's piece no longer vanishes (that was the click going through). Probe 68 checks, 0 fails. Also: the
  hover glow skips a mesh just taken out of the scene (an engine error on a place switch while hovering).

## D380 — Sell in build mode takes effect at once, after "Sell it?" (12 Dec 2026)
The owner: "When clicking Sell it should take effect right away, with the confirmation modal." Replaces polish-03 #8's
"sold on Done" for Sell (Destroy and Put back keep theirs).
- The pill's Sell opens "Sell it?" (`BuildBar.ask_sell`: the thing's name and what comes back, "It can't be undone";
  Back / Sell). Sell sends the sale at once, one request (market `sell_piece`, farm `sell_decor`, farmhouse
  `sell_furniture`); the coin sound after it is accepted (rule 7); build mode stays open. Not an Undo step (the coins
  are paid); Discard does not bring it back. The amount shown is the rules' own: half its price (a market blueprint
  never paid for: nothing).
- Test: build probe 73 checks, 0 fails: in each place Sell asks first (nothing paid), then Sell pays half at once and
  the thing is gone, and Done pays nothing more. Shot b5_market_sell. Tests 371 pass (+ the known placeholder budget).

## D381 — Moving a market building: its own level, a green spot takes it, set down again it stays (12 Dec 2026)
The owner: "A stall above level 1, moved, shows as level 1. Moved to a spot that shows green (the vegetable stall
by the river next to the town hall), a left click does nothing; put back on its first spot, it disappears."
- **Green but nothing happens:** D379's check before sending a move refused every spot that was not plainly free,
  but a spot with no path to the road yet is fine (the footprint is green: the rules lay a dirt path to it, as for a
  new piece). The check is gone: the move rule decides; refused, the piece stays in hand.
- **It disappears:** the piece is hidden while its ghost follows the mouse. Set down on its own spot nothing changes,
  so nothing is rebuilt and it stayed hidden; it is shown again after every accepted move. Worse for an upgraded
  building: a level change (and an upgrade or a construction's end) builds a new model node, and the market's world
  kept the old, freed one for the piece, so build mode hid, found and showed the wrong node. `MarketBase` now
  points the world at the new node whenever `_build_building` runs.
- **Level 1 while moving:** the ghost is the model of the building's own level (`_make_ghost(…, level_index)`).
- Test: build probe 79 checks, 0 fails: a vegetable stall at level 2 moved shows store_vegetable_lv2; a spot with
  no path yet takes the click (the stall stands there); set down again on its own spot it is shown, still level 2.
  Tests 371 pass (+ the known placeholder budget); smoke play no errors.

## D382 — No lantern strings over the market's streets (12 Dec 2026)
The owner: "Remove all the lantern light strings in the market; keep only the lantern string with stands." D106's
LanternStrings (cords hung over the streets between no posts while the market is open, up to 72 lanterns) is gone
(src/world/lantern_strings.gd deleted, GamePlay no longer builds it). Kept: the placeable lantern string between its
two wooden posts (`decor_lantern_string_a`, seeded on the plaza and in the shop), the gate's and the lake's lantern
posts, and the short strings under some stalls' own eaves (part of those buildings' models). Shot b5_market_sell
(same view as before: the cords between the buildings are gone). Tests 371 pass (+ the known placeholder budget).

## D383 — No camera zoom when a rare guest arrives (12 Dec 2026)
The owner: "Remove the camera zoom-in when a rare customer comes into the market." A Legendary arrival no longer
starts its CameraHint (the camera eased over, framed the guest closer, held, eased back): the camera stays where the
player has it. The rest of the arrival stays: the music dips, the lanterns brighten, the glow and the toast.
docs/rarity.md updated. CameraHint itself is kept (unused by the game; its own test stays). test_rarity_effects
checks the camera does not move or zoom. Tests 371 pass (+ the known placeholder budget).

## D384 — No map: the Map button lists the places (12 Dec 2026)
The owner: "Remove the map; clicking the Map button shows the list of places the player can go." Replaces polish-03
#38's painted World Map and polish-04 #32's 3D miniature (D375).
- `PlaceList` (src/ui/game/place_list.gd): one CatalogWindow, "Places": a card per place (Farm, Market, Woods,
  Mountain, Island) with its picture and name and "You are here", "Travel", "Opens at Town level n" or "Later"; its
  tooltip says what is there. A card of an open place (not the current one) closes the window and travels (the noren
  curtain, like every place switch). The Map button and M open it.
- Deleted: world_map.gd, map_diorama.gd, assets/ui/art/world_map.png and tools/paint/world_map.py. The land office's
  own live map (D375) stays.
- Test: test_world_map_mountain checks the places, which are open when, and each card's line. Shots l3_world_map
  (level 6) and l3_map_locked (level 1: the mountain at its level). Tests 371 pass (+ the known placeholder budget).

## D385 — An item's name once on its tile; no hover glow on farm decorations (12 Dec 2026)
- The owner: "Duplicated text in the stall modal's sell section" (each good showed "Green tea" on its picture and
  again under it). Some lists (the stall's sales: "Green tea ×2") gave the item's name as the tile's amount;
  `Icons.item_tile` drew it as the corner badge and again as the name under the picture. Now, when the amount starts
  with the item's own name, only the rest ("×2") goes on the badge (nothing when nothing is left); the name is
  written once, under the picture. For every list that draws items.
- The owner: "Remove the highlight when hovering on decorations on the farm, as clicking no longer shows details":
  a farm decoration is no longer a hover target (polish-04 #37 had taken away its click). The farmhouse, the order
  board, fields, trees and buildings still glow.

## D386 — No NPC in build mode; none frozen after (12 Dec 2026)
The owner: "NPCs are frozen in build mode, and when build mode is done they are still frozen. In build mode, don't
show NPCs." The market's visitors stopped the walking ones when build mode opened and started the walking ones again
when it closed; one that had left the walk meanwhile (into a stall's queue, a seat, a meal) was never started again
and stood frozen. Replaces game-flow 3.2's "everyone stands still while building".
- `PlaceBase.set_people_shown(on)`: every character of the place (visitors, town folk, stall keepers, helpers)
  hidden and stopped while building; after, each is shown as it was and runs again (always with its place). The
  market's and the farm's build modes call it on opening and closing; a keeper that comes with a stall set down
  while building is hidden too. No new visitor comes while building (as before).
- Test: build probe 81 checks, 0 fails: 12 NPCs hidden in build mode; after Done each is back as it was, running.

## D387 — The serving bar over a stall tells the truth (12 Dec 2026)
The owner: "The serving progress bar of the tea stall is not right; check the other stalls too." Logged every
stall's bar each second in a running market (a vegetable, a tea and a sweets stall, stocked):
- **Every stall:** the sale's clock kept its half-done time when the one at the counter walked off or the line
  emptied, so the next customer's bar began part-way (the tea stall's sat at 72% with no one there). A sale is now
  for the customer at the counter: when the line empties or someone else stands there, it starts again from nothing.
- **The tea stall (a restaurant: customers sit and pay when they have eaten):** its counter clock still ran; with
  every seat taken it reached 100%, seated no one and began again, a bar going round for nothing, and with a seat
  free the customer was seated at once and the bar showed 0% then vanished. A restaurant's counter has no clock now
  (it seats the first in line as soon as a seat frees); its bar, while people wait, is the meal nearest its end:
  how soon the next seat frees.
- Checked in the same log after the fix: the tea bar fills steadily with the meal and starts again only after a
  sale; no stall's bar fell back without a sale. Tests 371 pass (+ the known placeholder budget).

## D388 — No makeshift menu board in front of the stalls (12 Dec 2026)
The owner (a picture of two bare boards leaning together): "What is this, why does it look like this? It is in
front of every stall." D109's StallDressing set an A-frame menu board by every stall's path: two plain boxes with
the wood texture, leaning together, and a small picture of the first good on the shelf (often not showing, leaving
two bare slabs). It is gone: the stores' own models have a real menu board (slate face, pinned cards) and the goods
show on the shelves (StockDisplay). StallDressing keeps only the lantern posts at a stall's front corners, for a
stall with fewer than three lanterns of its own. Tests 371 pass (+ the known placeholder budget); smoke play: no errors.

## D389 — Windows: cards updated in place, no blinking, clicks always land, the scroll stays (12 Dec 2026)
The owner: "Hovering an item card or a button in a window, it blinks; sometimes a click does not respond; the list
jumps up when I click something in a window." CatalogWindow refreshes twice a second. When anything a card said had
changed (a timer, a count), it threw every card away and made new ones: the hovered card lost its look each half
second (the blink), and a click pressed on an old card and let go on its new one was lost. Many cards' actions also
call show_tab on the tab already shown, which always scrolled to the top.
- When only what the cards say changed (the same cards, the same tree), the cards on screen take the fresh texts,
  pictures, colours, enabled state, tooltips and actions (`pressed`, `toggled`; a node's own hover and press look
  stay); the fresh ones go. Cards are made anew only when the set of cards itself changed, and the list then keeps
  its place.
- show_tab scrolls to the top only when the tab changes.
- Test: tests/unit/test_catalog_refresh.gd (a card whose line changes each refresh stays the same node, says the new
  line and runs the newest action once; a refresh of the same tab keeps the scroll). Tests 373 pass (+ the known
  placeholder budget); build probe 81/81; smoke play no errors.

## D390 — A name stays inside its plate on every character (12 Dec 2026)
The owner (a picture of "Grandpa Genzo"): "The text still spills out of the NPC's background." Measured in a running
market: the words 200 px, their back 236 px, yet on screen the words were wider. The plate hangs under its
character, and the cast are scaled to their class heights (Genzo 1.55): the words (a Label3D) took that scale, the
back's billboard material dropped it (`billboard_keep_scale` off), so on any character scaled past 1 the words
outgrew their back.
- The back and the glow keep the scale (`billboard_keep_scale`), and every plate undoes its character's scale, so
  all plates are one size whatever the character's height (as the cast test's name tags).
- Also: a plate fits itself again when the game's font changes (UiFonts.apply) or the language does, with a check
  each second; the world tooltip is measured again when a longer name replaces a shorter one.
- Test: tests/unit/test_world_tip_fits.gd (plates of every tier and length fit; a plate on a 1.55 character keeps
  its back's scale and its own size; after a font change it fits; the tooltip grows). Shot b5_plate_genzo (before:
  "Gr…nzo" past both ends of the blue; after: inside). Tests 377 pass (+ the known placeholder budget).

## D391 — Animals redrawn as one skinned body with real actions: the cow first (12 Dec 2026)
The owner showed a reference of six chunky, friendly farm animals ("redraw all animals in this style, realistic like
the crops and trees, don't worry about triangles"). A first pass (tools/blender/animals_cute.py: rounded parts, big
eyes) was rejected: "too round, not detailed enough, not the realistic style of the crops and trees; make the joins
of the body smoother; the actions need to look real; it looks ugly and AI generated". The cause was the method:
parts pushed into each other (seams, blobs) and turned like sticks by code (no knees, no body moving). So:
- **One body** (tools/blender/animals_rig.py): metaballs melted into a single smooth surface (chest, barrel,
  hindquarters, a level back, the dewlap, a big friendly head with a broad muzzle, legs as smooth tapered segments
  with a soft knee and hock, the udder blended in, the tail with its switch); eyes, horns and ears are their own
  small shapes set on the head's real surface (a ray cast from inside it).
- **Painted like the crops and trees**: markings by where they are on the body (patches, the muzzle's pink front
  with nostrils, the udder, dark hooves, the black switch), fine fur strands along the body, the crops' light baked
  in (warm sun side, cool shade, soft occlusion low down).
- **A skeleton** (hips, chest, neck, head, ears, two tail bones, three bones a leg) with automatic weights, so it
  bends where a cow bends.
- **Real actions keyed in Blender**: walk (a lateral walk: each leg in turn, folding at the knee or the hock, the
  body rising and swaying, the head nodding, the tail swinging), idle (breathing, the head looking about, ear flicks,
  tail swishes), eat (the head down to the grass, biting), sleep (lying down, forelegs folded under, hind legs
  tucked, the head low).
- **The game**: AnimalMotion plays a skinned animal's own actions (walk at its body's pace, idle, eat, sleep, blended
  0.45 s), pausing them off screen or far away; MarketCharacter leaves such a model's AnimationPlayer to it (no human
  AnimationTree). Its material is `Animal__vcol__fur` (a name ending in "vcol" is a Godot import hint and gets
  stripped: the cow came out white).
- Only the cow so far (the pilot, for the owner to judge); every other animal stays as it was until the direction
  is approved. tools/blender/preview_actions.py renders an animal's action frames; preview_animals.py a line-up.
- Tests 377 pass (+ the known placeholder budget); test_cast checks a skinned animal's four actions and skeleton;
  smoke play no errors; shot i4_cows (two cows by the trough, coloured, playing idle).

## D392 — Every animal redrawn chibi, from the owner's references (12 Dec 2026)
The owner rejected the D391 pilot cow ("ugly and weird, not realistic and cute; redraw them all") and gave references:
a chibi Holstein calf (front, three-quarter, side) and a chibi chick, smooth like soft vinyl figures. Then, on the
first chibi cow: "the legs, paws, head, hairs look weird". The method of D391 stays (one smooth melted body, a
skeleton, keyed actions, AnimalMotion plays them); the look follows the references:
- **Proportions**: a big round head (near half the height), a compact barrel, short thick legs a little narrower at
  the foot, flowing into the shoulder and the haunch.
- **Finish**: clean colour blocks with crisp organic edges, no fur noise; soft occlusion only (the game lights it).
- **Details**: hooves the leg's own width (measured on the body), a cleft front and back; the cow's big pink muzzle
  filling the lower face with nostrils and a painted smile, full cheeks, glossy black eyes wide at the sides, a crest
  of thick petal locks, little cream horns, cupped ears with a thick white rim and pink inside, a red collar with a
  gold bell, a pink chest and udder, a thin tail with a dark tuft. The hen: one egg body with a big head, a scalloped
  feather collar, layered wing feathers, a fan of tail feathers, a red comb and wattles, big brown eyes with whites,
  blush, short scaly orange legs with toes.
- **Every animal** from one chibi builder (tools/blender/animals_rig.py: `chibi_quad`, `chibi_bird`), each with its
  own size, shape and markings: cow, sheep (a fleece of melted puffs, a woolly cap), goat (blaze, horns, beard),
  shiba (cream mask, curled tail), calico cat, rabbit, hare and white hare (sitting, long ears), serow, tanuki (dark
  mask), fox (white muzzle, black socks, white tail tip), deer (fawn spots, antlers), squirrel (big tail), macaque
  (red face), boar piglet (stripes, snout disc); hen, mallard, heron. Bugs keep animals_cute.py's parts (tiny).
- Fixed on the way: a smoothstep that ran backwards for falling ranges (inverted every "below" mask), a vertex left
  with no bone weight goes to its nearest bone, tails set on the rump's real surface.
- Icons from the new models (docs/screenshots/polish05/animals_icons.png). Tests 377 pass (+ the known placeholder
  budget); smoke play no errors; shots i4_cows (four cows by the trough, idle and eating), i4_pens.
- Then (the owner: "remove the hairs, make it look cuter"): the cow has no crest; a bigger head (×1.14) on shorter
  legs (×0.85), bigger eyes with a second small sparkle, soft pink blush on the cheeks, and the smile a smooth
  modelled line set into the muzzle (`line_on`; painted, it was jagged at the mesh's resolution). Shot cow_cute.png.
- Then (the owner: "make the nose and mouth look more realistically smiling"; "the pink on the face is too large, like
  the reference"): the pink is only the muzzle's own front oval (white face round it, a crisp edge), the blush gone;
  two modelled teardrop nostrils set into the muzzle's front near its top, tilted out; the smile a soft U whose
  corners curl up into small dimples. Features are projected straight onto the muzzle's front (`front_of`: placed
  from the centre at an angle they slid down onto the chest). Shot cow_cute.png.
- Then (the owner: "where is the tail?", then "why is the tail not joined to the body?"): the cow's tail is part of
  the body, melted into the rump like a leg (no seam), thinning along an arc out and down, its dark tuft melted onto
  its end and painted with a soft edge; its two bones follow it, so it still swishes. The teats are fused into the
  udder. Shot cow_tail.png.

## D393 — The cow is the owner's own model, rigged and animated (12 Dec 2026)
The owner put a reference cow in art_source/ref/cute cow 3d model.glb ("redraw it like this"): their own Tripo model
(198k triangles, 2K colour, normal and roughness maps, no skeleton). The faithful way is to use it, as the cast does:
tools/blender/animals_tripo.py welds its texture seams, drops its loose crumbs (the specks by its mouth), lightens it
to 60k triangles, sizes it like the other animals (1.05 m), reads its landmarks from the mesh (the four feet, the
head, the ears, the tail), gives it animals_rig.py's skeleton by automatic weights and the same keyed walk, idle,
eat and sleep, and exports it with its textures (material `Cow__character`: ToonMaterials keeps a model's own
painted colours). Its textures sit beside the model as the cast's do (Godot extracts them on import:
a02_cow_cute_cow_3d_model_*), committed so the test copy's sync keeps them. The procedural cow (D392) stays in
animals_rig.py for reference but is no longer built. The source model in art_source/ref is the owner's file, not
committed. Tests 377 pass (+ the known placeholder budget); shot i4_cows (the textured cow by the trough, idle).
- Then (the owner: "the back is too white, add a few black patches"): five black patches painted into the cow's own
  colour texture (`paint_spots`: each an ellipsoid with a gently wavy edge, aimed at a point on the back, the rump,
  the hips and the back of a thigh, found on the real surface; every triangle it touches filled in UV space, a
  little past its edges so the texture's seams show no cracks). The painted texture is the model's colour map now
  (assets/models/animals/a02_cow_a02_cow_basecolor.png, extracted by Godot); its working copy in art_source/build is
  ignored. Shot cow_back.png.

## D394 — The hen is the owner's own model too (12 Dec 2026)
After round 1 of the procedural hen the owner put their own model in art_source/ref/cute chicken 3d model.glb ("use
this"). Same path as the cow (D393): animals_tripo.py `from_tripo_bird` cleans and lightens it (30k vertices), sizes it
0.45 m, reads the feet, the hips (where the legs enter the body), the head, the wings and the tail from the mesh,
gives it the bird skeleton and bird_actions (waddling walk, idle, pecking, sleeping), material `Hen__character`, its
textures extracted beside the model (a01_chicken_cute_chicken_3d_model_*). Its chest, neck and head bones point mostly
forward: a near-upright bone gets its roll turned by the armature and its nod flips (the first build pecked
upward). The procedural hen stays in animals_rig.py for reference, no longer built. New shot i4_hens (the hens by
the coop's trough). Tests 377 pass (+ the known placeholder budget).

## D395 — The shiba redrawn in the cow's and hen's new style (12 Dec 2026)
The owner: "redraw it like the cow and chicken new style" (no model of their own this time). animals_rig.py's shiba
now has those models' proportions: a big round head (hs 1.22), a short round body on stubby thick legs (leg 0.38,
lr 1.25), a short muzzle joined to the face (new muz_y/muz_z), small bead eyes with two sparkles, a blush, rounded
triangle ears, clean soft-edged orange and cream fields (shiba_toy_colour: muzzle, cheeks, eyebrow dots, a front-only
bib, belly, socks), a thick round tail curl grown from the rump like the cow's tail (cream inside), a red collar with
a round gold suzu bell (new bell="suzu").
- The armature's roll rule: bones pointing steeply up now take the same sideways x axis as flat ones (before, their
  turn round x was reversed: a tall neck nodded up when eating, the hen's first build did the same). Animals rebuilt
  from now on get it; the ones not yet rebuilt are unchanged until their turn.
- quad_actions: eat_head and sleep_nod spec values; the shiba's big head on a short neck nods less (eat 0.42, sleep
  0.3) so its face stops above the ground. Shot shiba_round1.png (idle, walk, sniff, sleep, two angles).
- Then the owner put their own model in art_source/ref/shiba inu 3d model.glb: the shiba is now that model, the
  cow's path (animals_tripo.py from_tripo, 0.5 m tall, material `Shiba__character`, textures extracted beside it as
  a03_shiba_shiba_inu_3d_model_*), with the procedural shiba's gentler nod (eat 0.42, sleep 0.3). The procedural
  shiba stays in animals_rig.py for reference, no longer built; the roll rule and eat_head/sleep_nod above stay.
  Shot shiba_ref_actions.png.

## D396 — Every animal and bug from the owner's own models (12 Dec 2026)
The owner generated the rest in Tripo (art_source/ref and ref/v2; the prompts in docs/animal-prompts.md) and said
"just use what we have for now". Picks (contact sheets refs_all_*.png, refs_v2_*.png): calico cat (farm cat), ginger
cat (pet_ginger_cat: ready for pets that come with customers, not used yet), sika deer v1, fox v1, boar piglet v2,
goat and heron v1 (not chibi; no v2), fluffy sheep, white duck v2, rabbit v2, white hare v1, brown hare v1,
squirrel v1, tanuki v2, macaque v1, serow v1 (it reads as a bear cub; to redo later), beetle v1, cricket v2,
butterfly v2, swallowtail v1, dragonfly v2, firefly v2 (still a little ladybug-like).
- All 22 came out of Tripo facing +X (the cow, hen and shiba faced -Y): `turn=-90` on load. Facing wrong, the rig
  took a side for the head and front legs (the boar's stretched eye was that).
- Four-legged ones: the cow's path (from_tripo). The boar piglet, a block with its head low between its front legs:
  each leg bone keeps to its own leg (`limit_legs`), its front moves as one piece (`rigid_head`), it lies down
  without folding its legs (`sleep_fold` 0).
- Upright ones (Tripo stands small chibi animals up like plush toys even when asked not to): the hen's two-legged
  skeleton with no arm bones (`from_tripo_upright`); the neck found at the narrowest slice between body and head, the
  whole head moving as one piece from there (no tearing across a big face); leg bones keep below the hip and off the
  tail; they waddle, or hop (rabbit, both hares, squirrel: feet together, a bounce); nibble with a small bow; doze
  standing (folding stubby legs tore their round bodies).
- Bugs, as the game moves them (AnimalMotion: no skeleton): their wings cut off as AnimWingL/AnimWingR, each turning
  from its shoulder; the beetle and the cricket, wing cases closed, stay whole (they sit still now: no wings to
  flutter or hop with).
- Shared: bones pointing steeply up roll like flat ones (D395); Act skips bones a skeleton lacks; quad_actions
  sleep_fold. Textures extracted beside each model (committed, LFS). Icons recaptured (icons_batch.png). Tests 377
  pass (+ the known placeholder budget). Not checked: the animals moving in the farm and the woods in a running game
  (the shots framed the hens and the forest's intro card).

## D397 — The Animal Studio, a dev tool opened from Settings (12 Dec 2026)
The owner: "make me a screen for dev only that can customize like the character one, in settings, so I can check
the animals too". src/features/lookdev/animal_studio.tscn: every animal and bug model in a list (Farm, Pets, Bugs,
Wild; search); the chosen one on a lit stage beside a 1 m post, turned with a drag, zoomed with the wheel, Front /
Side / Back / Top / 3/4; its actions (Idle, Walk, Eat, Sleep), Pause, Step, "Live (as in the game)" (AnimalMotion:
it wanders, eats, sleeps; bugs flutter and hop); Morning / Golden / Night. Tweaks: size, action speed, and a turn
(X nod, Y twist, Z tilt) added to any bone for the action playing or for every action, seen at once (paused too);
Save writes data/animals/fixes/<id>.tres (AnimalFix) and the game uses it wherever that animal appears:
AnimalMotion sizes it, plays its actions at that speed, and puts an AnimalBoneTurns (a SkeletonModifier3D) on its
skeleton. Revert goes back to the saved tweaks; a dot in the list marks animals with saved tweaks.
- Settings has a Developer section in dev builds only (OS.is_debug_build: never in a release): Animal Studio,
  Character Studio, Characters (viewer). From a game it saves first, then opens the tool; each tool has "◀ Back to
  the game". Its words stay out of the translations (dev only).
- Saving writes into the project (res://): it works when the game runs from the project folder (the editor, F5),
  not from an exported build.
- Checked: tools/smoke/animal_studio_probe.gd (windowed: lists 25 models, plays the actions, a 40 degree head turn
  changes the picture while paused, size, save and read back, the game's AnimalMotion applies both, a bug's wings);
  tests/unit/test_dev_tools.gd; tests 379 pass (+ the known placeholder budget).

## D398 — The bugs drawn and rigged here, not from Tripo (12 Dec 2026)
The owner: "the bugs you should generate yourself and rig them, it is better". tools/blender/bugs_rig.py draws all six
in the chibi animals' style: a big round head with big glossy eyes, two sparkles, a blush and a small smile; a low
chunky body; six short legs bent out at the knee; antennae with round tips. A skeleton (Body, Head, two antennae, the
wings or wing cases, six legs of two bones) with every part rigid on its own bone, so nothing tears. Keyed actions
as the animals' (AnimalMotion plays them; a bug on a tree rests, nibbles or sleeps): idle (wings slowly opening and
closing, antennae twitching), walk (butterflies, swallowtail, dragonfly and firefly fly: wings beating; the beetle and
cricket crawl on a tripod gait), eat (the head dips), sleep (wings folded up together, legs tucked, antennae down).
- Butterfly: yellow-orange wings with an orange edge and dark dots. Swallowtail: pale yellow wings with black
  stripes, blue and orange spots, the tail points. Dragonfly: red, four clear wings with amber tips. Firefly: an
  orange head, black wing cases, a glowing lantern. Rhinoceros beetle: a cream face, a forked horn, shiny chestnut
  wing cases. Bell cricket: brown, flat veined wing cases, long antennae, big back legs.
- The Tripo bug models and their textures are gone; animals_tripo.py no longer lists bugs. Icons recaptured
  (bug_icons.png); shot bugs_rigged_actions.png. Tests 379 pass (+ the known placeholder budget); the Animal Studio
  probe passes (the butterfly plays its own actions).

## D399 — "The game is very low fps": the 3D's pixel budget, lighter animals (12 Dec 2026)
Measured on a copy of the owner's own save (user://perf_saves/, never the real one), uncapped:
- At a 960 x 540 window the game runs 70-100 fps; at 2560 x 1440 it fell to 40 fps (24-25 ms). The cost is the GPU's
  per pixel: Settings' Medium drew 75% of the window's real pixels, so a big or Retina screen in full screen drew 2-3
  times what the game was tuned at (D195's 1600 x 900).
- The Mac warms up within a minute and slows down: the same scene 17-18 ms cold, 25-29 ms warm. Less GPU work means
  less heat, so every saving counts twice.
- A/B in one run (each suspect off and on every 3 s, so the warming weighs on both sides; tools/smoke/ab_fps.gd):
  shadows 2-3 ms, SSAO 1.5-3.7 ms, the farm's grass 2.7 ms, glow ~1 ms; ponds' plant motion, the lotus, the animals
  and the people under 0.5 ms together; a lower soft-shadow filter on Medium saved nothing (not changed).
Done:
- **Pixel budget** (GraphicsQuality.BUDGETS): each level draws the 3D at no more than about 1280 x 720 / 1600 x 900 /
  2560 x 1440 pixels, upscaled with FSR; the UI stays at full size; applied again when the window is resized. At
  2560 x 1440 on Medium: 2.8 ms (market) and 4.1 ms (farm) less a frame, 40 -> 53-59 fps; more on a Retina screen.
  A small window keeps the level's own share (test_graphics_budget.gd).
- **Lighter animals:** the owner's Tripo animals rebuilt at 15k triangles (were 60k), the same look close up
  (animals_tripo.py TRIANGLES); less to skin and to draw in the pens.
Not done (they change the look; the owner's call): SSAO only on High (1.5-3.7 ms), less farm grass on Medium.
New probes: save_fps.gd (frame times on the save's copy), ab_fps.gd, triangle_census.gd (what draws the triangles),
script_cost.gd; market_fps.gd also prints triangles and draw calls.

## D400 — Medium lighter: the soft corner shade on High only, less farm grass (12 Dec 2026)
The owner said yes to D399's two look-changing savings. GraphicsQuality: SSAO only on High (RichLight now sets it from
the level both ways, so High brings it back), Medium's grass 35% (was 50%; the next time a place is built). A/B on the
save's copy (ab_fps.gd, one run, interleaved): SSAO back on costs 4.5 ms a frame in the market; the pixel budget saves
5.8 ms there. Absolute times this round were about twice the earlier ones (the Mac short of memory: 1.6 GB free,
4.4 GB compressed), so only the differences are reliable. Tests 382 pass (+ the known placeholder budget).

## D401 — Levelling: the first curve made half as fast (12 Dec 2026)
The owner: "what about the level up? The old one is too fast, just reduce it ×2 of the original". GameState.xp_for:
200 × level^1.5 (the first playable's 100 × n^1.5 with twice the XP), rounded to tens, replacing polish-04's slower
500 × level^1.6 (D367). Level 2 at 200 XP (was 500), level 10→11 6,320 (was 19,910); to level 10: 22,220 in all (was
86,780). A full field's harvest (~30 XP) is still well short of level 2 (the test's quarter rule holds). A save keeps
its XP within its level: if it is now past the new need, the next XP gained levels it up. docs/economy.md updated.
Tests 382 pass (+ the known placeholder budget).

## D402 — Faster people, ×3 farm helpers, the crop keeper buys its seeds (12 Dec 2026)
The owner: "increase the speed of the NPCs; for helpers ×3" (asked: people ×1.5, helpers both walking and working),
and "the crop keeper buys the seeds himself when they run out, as long as the player has enough coins".
- MarketCharacter.WALK_PACE 1.5: every person walks 1.5 times their own pace (`pace`), the walk clip played on a
  stretched timeline as fast (at most MAX_STRIDE_RATE 2.2, so a helper's ×3 walk is not frantic). Farm animals keep
  their own pace (FarmLife: pace 1).
- Farm helpers (FarmLife): pace GamePlay.HELPER_PACE 3; their own round every STAFF_ROUND / 3 s (`_helpers_round`, the
  other staff keep the 4 s round), a third of the time shown at the work (HELPER_WORK_SHOW).
- The crop keeper: a field to replant whose crop (an order's first, else the field's last) has no seeds left, and
  the player can pay for one: `buy_seeds` through the rules like the shop (a pack of 5, or as many as the coins
  cover), "-N" floated over the field, then it plants on its next turn.
Tests: test_npc_pace_helpers.gd; test_characters' walk pace × pace. 385 pass (+ the known placeholder budget); smoke
play no errors.

## D403 — Hover and click pick what is nearest under the mouse, by its shape (12 Dec 2026)
The owner: "fix the hovering: in the farm, when trees and flowers are next to each other, it detects the wrong one".
Two causes: the farm's pets, animals, helpers and free trees were checked first (whichever was hit won over a flower
or a field in front of it), and they were hit by their boxes (a crown's box covers the flowers round its foot).
Now `_farm_nearest` finds the nearest of them by its own shape (`GamePlay.shape_hit`: the meshes' triangles; an
animated body its box) and hover and click both compare it with `_object_under`'s distance: the nearer wins. Hover
and click ask the same thing, so a click opens what is highlighted.
Tests: test_hover_shape.gd; 386 pass (+ the known placeholder budget); build probe 0 fails; smoke play no errors.

## D404 — Helpers ×5; staff work gives the player no XP (12 Dec 2026)
- The owner: "instead of ×3 make it ×5 for helpers": GamePlay.HELPER_PACE 5 (D402's walking, round and time shown at
  the work all follow it; the stride's playback stays capped at 2.2).
- The owner: "when a helper or seller does the work, it still counts XP for the player": while the rules run a request
  made by staff (payload "by"), GameState.xp_off is on and add_xp gives nothing; the staff still earn their own
  experience (_credit). One switch for every rule that gives XP.
Tests: test_npc_pace_helpers.gd (×5, a helper's harvest gives no XP, the player's own does). 387 pass (+ the known
placeholder budget).

## D405 — The market sells while the player is elsewhere; the coins move live (12 Dec 2026)
The owner: "when I am on the farm I don't see the coins change until I go back to the market, so I don't know if the
market is running; the coins should update wherever the player is". The market's customers are only drawn (and only
bought) while the market is on screen. Now, while the player is in any other place, GamePlay counts a customer every
4-8 s (AWAY_SALE_EVERY): a stocked counter store, one to three goods the prices suit, each through the same "sell"
request a seen customer makes; the rules pay and the HUD's coins move at once. Food stalls' meals are not counted
away (they need a seat). Probe tools/smoke/away_sales_probe.gd on a copy of the owner's save: 60 s on the farm, 15
goods sold, coins 528 -> 1,004 (with the helpers' work). Tests 387 pass (+ the known placeholder budget).

## D406 — The same helper or staff can be hired more than once (12 Dec 2026)
The owner: "the player can hire multiple helpers: the same helper or staff again". A hired one's key is its type's id,
or "<id>#2", "<id>#3"... for the next ones (GameState.next_staff_key); its type, character and portrait by the id
(GameState.staff_base / staff_type); its name with its number from the second on (staff_name: "Hōki 2"). hire_staff
takes the type's id and answers with the new key; each is paid for and has its own job, level and wage. The Staff
window always offers every unlocked type to hire, and lists each one hired. Saves keep their keys (the first of a
type is its plain id, as before). Test test_staff_duplicates.gd; 388 pass (+ the known placeholder budget).

## D407 — Delivery helper, factory keeper, helpers' priorities by a weighted scheduler (12 Dec 2026)
The owner: "add one more helper for delivering orders; the crop keeper puts the factories' ingredients first, then the
orders (find a way it doesn't get stuck in a loop, e.g. 70% factory, 30% orders); the factory helpers 40% orders, 60%
market; the same for the other helpers, you decide".
- Two more farm helper jobs (MarketRules.HELPER_JOBS): **Delivery** ("errands": delivers the orders whose goods are
  ready, the one ending soonest first, at the helpers' pace) and **Factory keeper** ("factories": every built farm
  factory in turn, from where it left off: collect, then queue). Any farm helper can take them; with D406 the player
  hires as many as wanted. Translated in the nine languages.
- A weighted credit scheduler (smooth weighted round robin, `_weighted_order` / `_weighted_done`, per helper and set
  of shares): each kind of work earns its weight every turn, the richest kind with something to do is done and pays
  back the total; a kind with nothing to do is skipped; a turn with nothing done takes its credit back. 100 turns give
  exactly 70 / 30 (test).
- Crop keeper: ripe plots harvested first; when a plot is sown (or seeds bought), the factories' ingredients (crops
  the built factories' unlocked recipes need, two batches' worth short of the store) 70, the orders' crops 30; else
  the plot's last crop.
- Factory helpers (the factory keeper and the tsukumogami at one factory): what to make among what can be made under
  20: the orders' goods 40, the market's goods (the stalls' setup cards and shelves) 60; else any, as before.
- The others (decided): the animal keeper collects before feeding and puts the pens the orders need first; the
  orchard keeper cares for the plants first, then picks what the orders need first; sellers restock and deliver their
  own orders as before; delivery takes the order ending soonest.
Tests: test_helper_priorities.gd; test_farm_content's roles. 390 pass (+ the known placeholder budget); smoke play
no errors. Not watched in a running game with a factory keeper hired.

## D408 — The skill tree: one round tree like Path of Exile; hovering tells what a skill does (12 Dec 2026)
The owner: "when hovering a skill point it should tell what it does; redesign the skill tree: all together in
circles, like Path of Exile". SkillTreeView now draws every branch at once: a hub in the middle (the points to spend),
the six branches as sectors, each its own soft colour and name; a skill's tier is its ring (tier 1 nearest the hub),
its column its place across the sector; lines from the hub to each branch's first skills and between skills (gold when
learned). Drag the empty space to look round, the wheel zooms (about the mouse); the view fits the window (the UI's
base size) and keeps its place after a point goes in. Hovering a skill shows a card by it (name, effect, rank, needs,
leads to), drawn by the view itself: Godot's own tooltip did not show for the owner. The window used to rebuild the
tree whenever the card's words appeared (its text compare saw a change), losing the card, the pan and the zoom; parts
marked "no_signature" (the card) are now left out of that compare (UiStyle.signature). The branch tabs are gone.
Shot skills_round.jpg; test_skill_tree_round.gd; 392 pass (+ the known placeholder budget).

## D409 — The skill tree on its own full screen, like Path of Exile's (12 Dec 2026)
The owner: "the window overflows the screen; the skill tree can be zoomed and dragged like Path of Exile". The tree
inside the Town window made the window wider than the screen (the UI is laid out at 960 x 540). Now the Skills tab
shows the points to spend and each branch's points, and "Open the skill tree" opens SkillTreeScreen: the round tree
(D408) filling the screen over the game (the Town window hidden meanwhile, back on close), drag to look round, the
wheel to zoom about the mouse, a skill's card on hover, ✕ or Esc to close; after a point goes in it is built again
where it was looked at and as zoomed (kept for the next opening too). Translated in the nine languages.
Shot skills_fullscreen.jpg; test_skill_tree_round.gd (fills the screen, keeps its zoom, closes). 393 pass (+ the known
placeholder budget).

## D410 — Care no longer costs a tree its cycle (12 Dec 2026)
The owner: "when the trees need care I can't carry on, I have to wait; change it". Care given late used to restart the
fruit's timer from the care (that cycle's harvest lost). Now care never resets it: the fruit grows on from the last
harvest and is ripe at once if its time has passed. test_farm_content's care test updated.

## D411 — Sellers sell faster and fill the shelf's free places (12 Dec 2026)
The owner: "sellers sell faster; fill the stock the owner set, and if there is empty space add more, specials or season
goods first". Each seller speeds a sale by 0.8 (MarketVisitors.SELLER_SPEED, was 0.35: one seller 5 / 1.8 s). After the
setup card's goods (up to its quantities, as before), the shelf's free places get other goods of the stall's kind from
the storehouse (what the player's orders need stays kept): on special first, then in season, then the dearest.

## D412 — The animal and factory keepers grow their ingredients (12 Dec 2026)
The owner: "the animal keeper also plants and harvests the crops and trees the feed needs when they run out, makes and
collects at the feed mill, collects the animals' goods; the factory keeper the same for its ingredients, makes and
collects goods". `_grow_for`: what is short (`_ingredient_needs`: two batches of each unlocked recipe, crops and fruit)
is harvested from ripe plots, cared for and picked from the trees bearing it, else sown on a bare plot (seeds bought
if out and the coins allow). The animal keeper: collect, feed, the feed mill, then its crops. The factory keeper: each
factory in turn, then its ingredients. Tests test_staff_jobs.gd; 395 pass (+ the known placeholder budget).

## D413 — People at work show it; the fishermen fish with their bodies; the pleasure ship's lanterns (12 Dec 2026)
The owner: "in a stall the staff fill the stock and sell to the customers; the land office's and pharmacy's people the
same, with their own action in front of the building; the fisherman fishes; a light glow on the mother ship at sea".
- KeeperLife (a child of a working character): every few seconds one of the actions its model has (calling out, its
  special, a wave, looking about); `perform` plays one now. Hired sellers: "serve" at each sale of their stall, "buy"
  (reaching to the shelf) when they put stock out, else call out, stand at the counter, look, wave. Building keepers
  (the pharmacy's sensei, the town stores' keepers): calling out, their special, a wave, a look.
- FisherRig: the fisherman's body with his rod: leaning in at a bite, pulling back at the strike, settling as he casts.
- The pleasure ship (polish-04 #27): seven warm lantern globes along its length at the deck's height (bright, the
  glow's bloom takes them) and a soft light round each, lit from 17:30 to 6:00. Shots i4_ship_night / i4_ship_day
  (ship_lanterns.jpg). Tests 395 pass (+ the known placeholder budget); smoke play no errors.

## D414 — The factory keeper keeps the farm's first factories too (12 Dec 2026)
The owner: "why don't I see the factory keeper do the sweets kitchen, the tofu press, the jam kitchen... all kinds of
factory?". `_farm_factories` counted only factories in farm_built, so the farm's own first ones (sweets kitchen, tea
roaster, tofu press) were never kept. Now a factory counts as the craft rule does: any with recipes, unless it must be
built and is not. Probe tools/smoke/factory_keeper_probe.gd on a copy of the owner's save: ten factories kept; in 60 s
the sweets kitchen, tea roaster, tofu press and craft table moved on (the empty ones wait for their ingredients, which
the keeper grows: D412). Test test_staff_jobs.gd; 396 pass (+ the known placeholder budget).

## D415 — The vegetable stall sells only produce; a goods stall; the flower stall sells flowers (12 Dec 2026)
The owner: "the vegetable stall only sells vegetables, rice and fruit; a stall for goods; a stall for flowers".
- Moved off the vegetable family to the new "goods": eggs, duck eggs, milk, goat milk, tsukemono; and the farm's
  goods that no store sold: candles, soap, cloth, dyed cloth, wool, angora, honeycomb, beeswax, charcoal, dye. Feeds,
  tools, materials and the forest's finds stay unsold.
- data/town/goods_store.tres: "Goods stall" (品), a shop of the goods family, level 2, 90 coins; the pottery stall's
  models and pictures for now (a model of its own can follow).
- data/town/flowers.tres: the flower stall (花) is a shop of the "flowers" family now (was a decoration); hydrangeas
  and chrysanthemums sell there. Flower stalls already placed become shops.
- Shelves already holding moved goods sell them out; restocking follows the new families. Translated in nine
  languages. Tests 396 pass (+ the known placeholder budget).

## D416 — Food stalls don't cook: their shelf holds the ingredients, a dish is made as it is bought (12 Dec 2026)
The owner: "the restaurants, cafés and drink places that need recipes: no cooking, remove it; just load the
ingredients needed; the store's staff or the player do it; the player puts as much as wanted, the staff only what is
needed for the customers" (asked: all food and drink places; the farm kitchens removed). The farm's noodle stall,
grill and sushi bench were already gone (D253: cooking moved to the stalls); now the stalls' cooking goes too. The
smokehouse stays: it makes the fishmonger's preserved goods, not dishes.
- StallKitchen: a food stall (one with recipes: noodle, yakitori, sushi, tempura, takoyaki, okonomiyaki, oden, gyoza,
  kakigori, taiyaki, dango café) takes its unlocked recipes' ingredients on its shelf (`stock`): the player without
  limit; a seller ("by") up to SELLER_PORTIONS (3) portions of the dish taking the most of it.
- `sell` at a food stall makes the dish asked for if its ingredients are there, else the dearest that can be made:
  its ingredients leave the shelf, its price is paid, its Recipe Book page counts it. With no dish to make it is sold
  out (ingredients are never sold raw). Customers and the away sales choose among the dishes the shelf makes.
- The stall window: an Ingredients tab (each dish and how many its shelf makes now; each ingredient on the shelf and
  stored, Load 5 / Load all, Load everything) replaces Cook and Setup. Sellers top up the ingredients themselves.
- A save's batch still cooking goes onto its shelf as dishes (finish_cooking); dishes plated before sell as they are.
Tests test_food_stalls.gd; 398 pass (+ the known placeholder budget); smoke play no errors. Shot
food_stall_ingredients.jpg (the owner's noodle house on a copy of the save).

## D417 — Rare seeds and trees at Tama's store, for kokorozuke (12 Dec 2026)
The owner: "the rare seeds and trees can be bought at Tama's store, paid with the night customers' tips, medium
expensive". Tama's Seeds and Trees tabs end with a rare corner: each rare crop as a packet of 3 seeds for 4-12
kokorozuke by its worth (RareSeeds.seed_price), each rare tree (crimson maple, sakura) for 15, through `buy_rare`
(validated: kokorozuke only, rare things only). They still drop at random too (D254). Test test_rare_shop.gd.

## D418 — The farm's helpers work from the start wherever the player is; nothing works while the game is closed (12 Dec 2026)
The owner: "make sure the farm helpers keep working when the player is not there; everything stops when the game is
quit or closed".
- A place is built the first time it is shown; the farm's helpers work from its fields, trees and buildings, so a game
  started in the market had them idle until the farm was visited (probe: 0 farm jobs in 90 s). Places._prewarm builds
  the farm once at the start (in for a frame, out again; the place on screen keeps its camera). Probe
  tools/smoke/helpers_away_probe.gd on a copy of the owner's save: 171-279 farm jobs in 90 s in the market.
- No sales while the game was closed: the "while you were away" sales on continuing are gone (the rule stays, unused).
  The market sells, and the staff work, only while the game runs (D405). Crops, trees, animals and factory batches
  still finish by their real-time timers while it is closed (architecture rule 5); to be confirmed with the owner.
Tests 399 pass (+ the known placeholder budget); smoke play no errors.

## D419 — An order keeper prepares and delivers the orders; the other helpers no longer put orders first (12 Dec 2026)
The owner: "remove the priority for orders and the helper that delivers orders; add a helper who prepares the orders
and delivers them: plants, makes goods, buys seeds, does everything to make the orders and deliver them".
- The orders' shares are gone: the crop keeper sows the factories' ingredients (else the plot's last crop), the factory
  keepers make the market's goods, the animal and orchard keepers no longer sort by the orders.
- The delivery job is gone; the farm helpers' "Order keeper" ("orders"; a helper on the old job works as one) does one
  thing a turn: an order whose goods are all stored is delivered (ending soonest first); else what the orders lack is
  made: a good at its farm factory (its batch collected first; its ingredients made or grown in turn, three steps down
  at most), an animal's good collected (the pen fed), a crop or fruit grown (`_grow_for`: seeds bought if out and the
  coins allow). Geta (the tsukumogami errand runner) keeps his job.
- Probe tools/smoke/order_keeper_probe.gd on a copy of the owner's save: an order for 4 more mochi and 6 more daikon
  (2 rice stored) made and delivered in 163 s. Tests 399 pass (+ the known placeholder budget).

## D420 — A taken order can be cancelled for a little, keeping the heart (12 Dec 2026)
The owner: "an order taken from a customer can be cancelled, but the player pays a small amount: coins for a day
customer, night tips for a night customer, if they don't want to lose the heart". `cancel_order {id}`
(MarketRules.cancel_price): a day customer's order a tenth of its coins (5 at least); a night customer's (their
profile is `night`) 2 kokorozuke and one more for each two tiers of rarity. The order goes; no heart is lost and the
customer is not sent away (an order left to run out still costs a heart, as before). A Cancel button with its price
beside each taken order's Change buttons. Test test_cancel_order.gd; 400 pass (+ the known placeholder budget).

## D421 — Order takers in the market, by the player's settings (12 Dec 2026)
The owner: "in the market a helper can be hired to take the customers' orders; the player sets how many goods an
order may have, which goods come first and which should not be taken; several can be hired (each goes to the
customers to ask); humans for the day's customers, the tsukumogami for the night's".
- A seller can be given the job "Order taker" (take_orders); a new tsukumogami, Chōchin (h09_chochin, fixed on it),
  takes the night spirits' orders. Hire as many as wanted (D406).
- Each taker's settings (Staff → Settings; `set_taking`): goods in an order at most (10 by default), and each good any
  / first / never (a tap cycles). MarketRules.taker_accepts: the customer's time (a human by day, Chōchin by night),
  no excluded good, within the most. Each staff round a taker takes the accepted offer with the most first goods, then
  the dearest (`take_order` with "taker"), into the player's own order slots (the order keeper prepares it); the taker,
  drawn in the market (by day or by night), walks to that customer and waves.
- Chōchin uses the lantern spirit's model and portrait for now. Tripo prompt for its own: "a cute chibi paper lantern
  tsukumogami (chōchin-obake): a round red-and-cream paper lantern body with black rims top and bottom, one big friendly
  eye and a long playful tongue, two tiny arms, floating, warm glow inside, soft vinyl-toy style, plain background".
- Probe tools/smoke/order_taker_probe.gd on a copy of the owner's save: 4 orders taken in 120 s (the free slots).
  Test test_order_takers.gd; 401 pass (+ the known placeholder budget); smoke play no errors.

## D422 — Full hearts start again with a gift: a decoration or the customer's own keepsake ema (12 Dec 2026)
The owner: "when a customer's hearts are full, they reset to 0 and start again; the player gets a gift from that
customer: a decoration or a unique decoration linked to that character (generate the unique decorations and show them
in the character's card)".
- Every customer (48) has a keepsake: an ema (a wooden votive plaque) hanging under a little gabled roof on two posts,
  a red cord, their own portrait (on a cream ground) in a round frame (tools/blender/keepsakes.py →
  assets/models/decor/keepsake_<id>.glb; data/build/keepsake_<id>.tres, "Keepsake ema", tagged "gift": never sold in
  the build shop, placed from Owned). One shared icon (keepsake).
- At the tenth heart (deliver_order) the hearts go back to 0 and the customer gives a gift (MarketRules._heart_gift):
  their keepsake two times in five, else a decoration the town has unlocked; into the build store; a notification says
  what (also when a helper delivered). Their story chapters open by every heart ever given (GameState.hearts_total:
  hearts + 10 for each fill), so nothing read closes.
- Their card: the keepsake's picture and "received ×N" (or "a gift when their hearts are full"), and how many times
  their hearts were filled. Translated in nine languages. Test test_heart_gifts.gd; 402 pass (+ the known placeholder
  budget); smoke play no errors. Picture keepsakes.png (Hana's and the tanuki's).

## D423 — Name your helpers; their names over their heads (12 Dec 2026)
The owner: "a proper window for the helpers where the player can set their name so they don't get mixed up; the name
visible on top of the character". `rename_staff {who, name}` (1-16 characters, one line; empty gives back the type's
name), kept in the save; GameState.staff_name shows it everywhere a helper is named (the staff list, its window, the
stalls' Staff tabs, notifications, level-ups). The helper's window (Staff → Details, or a click on them on the farm):
a name field with Rename (Enter works too), their job to pick, Settings for an order taker, Let go, then the details
and the work log as before. Every working helper (farm helpers, sellers, order takers) carries a name plate over
their head (the customers' plate, Common look: GameState.staff_plate), made again after a rename. Also fixed: a
second hire's portrait (by its type's id), a seller's key ("s01_okane#2") in the out-of-goods notification, and the
work log's words for buying seeds, care and taking orders. Test test_staff_names.gd; 403 pass (+ the known
placeholder budget). Shots helper_name_plate.jpg, helper_window.jpg (a copy of the owner's save).

## D424 — A window's text field keeps its focus (12 Dec 2026)
The owner: "the name input doesn't work: when I click on it, it doesn't focus". Every half second a window refreshes
its cards and rows; to compare them it takes the old ones out and puts them back, and a text field taken out of the
tree loses the keyboard: a click focused the helper's name field, the next refresh dropped it. CatalogWindow now does
not refresh while one of its own text fields has the keyboard (as it already waited under an open dropdown). Keys
typed there never reach the game's shortcuts (H, M, B…: all read after the interface). Test test_catalog_refresh.gd
(a field keeps its focus through a refresh); 404 pass (+ the known placeholder budget).

## D425 — A window's refresh never touches what is on screen (12 Dec 2026)
The owner: "I said the windows would not be affected". D424 only covered a field being typed in; the cause was general:
each half-second refresh took the shown cards and rows out to compare them. Now the tab is built again in a hidden
stage; nothing changed → dropped; only words changed → patched in place; the make-up changed → swapped. Hover, a click
under way, focus, open lists and the scroll are never disturbed by a refresh. 404 pass (+ the known placeholder
budget); smoke play no errors.

## D426 — A window opened from another has Back; closing it shows the first again (12 Dec 2026)
The owner: "after the first window, the second one opened from it should have a Back button, or closing it opens the
previous one". A window opened within 4 s of a click inside the open window's sheet (CatalogWindow.clicked_at) keeps
that one hidden underneath (not processing) instead of closing it; the new window has "‹ Back" in its title row, and
closing it any way (Back, ✕, Esc, a click outside) shows the first again, refreshed. Opening the same window again
still replaces it; a place switch or another pop-up closes them all (each keeps its closer). Probe
tools/smoke/window_back_probe.gd (Staff → Details → Back): the Staff window hidden, then shown again.

## D427 — Levelling: the first curve back, levels 1-3 ×1.5 (12 Dec 2026)
The owner: "the level up is still so slow: put it back to the original, but levels 1-2-3 ×1.5". XP from level n to
n+1: 100 × n^1.5, ×1.5 for n ≤ 3: 150, 420, 780, then 800, 1120, … 3160 at level 10. economy.md updated.

## D428 — The duck house's fence goes round its house and pond (12 Dec 2026)
The owner's picture: the ducks were fenced in a bare yard in front, their house and pond outside, the pond a grey slab.
The duck house's yard (PenFence.YARDS) now encloses the whole model, gate at the front; a pen's pond (material
PondWater) gets a shiny water colour, lifted 3 cm over the ground that hid it. The ducks paddle in it. The ducks are
still the old models.

## D429 — Helpers never share a spot, never work a locked plot (12 Dec 2026)
The owner: "two helpers in the same section go to do the same work at the same place" and "the helper interacts with
plots not unlocked". Before walking to work, a helper claims the place (what they face: a plot, tree, pen, factory;
one claim each, dropped at the end of their turn); another helper skips it and takes the next. The crop keeper
leaves a locked plot alone (only tilling checked it before; planting and buying seeds didn't).

## D430 — The taken orders' rows fit the window (12 Dec 2026)
The owner's picture: with Cancel (D420) a taken order's row ran off the window. Its goods wrap three to a line, the
reward (coins over kokorozuke) and Change / Cancel are stacked. Shot orders_window.jpg (a copy of the owner's save).

## D431 — The order keeper works every kind of order, the order takers' first (12 Dec 2026)
The owner: "the order keeper puts the order takers' orders first", "takes care of all kinds of orders: neighbours,
the order board", "why isn't the order keeper preparing the orders?". MarketRules.keeper_queue: the taken orders an
order taker took, the other taken (ending soonest first), the neighbours' requests, the order board's (ship crates
too). keeper_ready hands over the first ready one, an earlier order still short keeping the goods it needs
(deliver_order / give_request / fill_order, as the helper); keeper_needs lists what they lack, the first order's first,
and the keeper makes it as before (factories, animals, crops, fruit). Crops already growing count, so no more plots are
sown than the orders lack (before: ten strawberry plots for one strawberry). On a copy of the owner's save, two minutes:
two requests given, two board orders filled, two orders delivered, anko and soy sauce made, napa cabbage grown.
Test test_keeper_queue.gd. (On the save watched earlier there were no taken orders: nothing to prepare.)

## D432 — No banner for a rare guest, no welcome window on its own (13 Dec 2026)
The owner: "stop showing the banner when a rare customer comes to the market; stop showing the window of who moved in".
The legendary arrival's toast is gone (the light, the sound and the people turning to look stay); a resident moving in
gives only its notification (tapping it opens their card). The red banners seen are chapter titles, not arrivals.

## D433 — Order takers walk up to each customer, never two to the same (13 Dec 2026)
The owner: "the order takers walk to the customer to get the order, not stand in one place, and go to different
customers". Each taker has its own turn (not the staff round's, which waits for each): a customer another taker is
going to is skipped; the taker walks up (following them as they shop, 20 s at most) and takes the order there (at once
when the market isn't on screen); with nothing to take, they stroll among the customers now and then. They stood still
because a walk began only after the 9999 s pause where they stood: MarketCharacter.walk(points, go_now) sets off at
once. Probe order_taker_walk_probe.gd (a copy of the owner's save): three takers, each to a different customer across
the market, 6 orders in 90 s.

## D434 — Out-of-season seeds: never offered on a plot, never chosen by the crop keeper; the store's order (13 Dec 2026)
The owner: "the crop keeper keeps going to a tilled plot and plants nothing, maybe the season's seeds: don't put
out-of-season seeds in the plot's seed list; in the store, the seeds that can be planted first, then the level-locked,
then the out-of-season". The rules refuse an out-of-season crop, but the keeper chose the plot's last crop whatever the
season. GamePlay._sowable (a crop, unlocked, in season, the plot's ground) now decides the plot's seed list, the
keeper's crop (else the in-season crop most seeds are held of) and the seeds it buys (else the cheapest in-season
crop, only when nothing in hand can be sown). Tama's Seeds tab: plantable, then by level, then out of season. Test
test_season_sowing.gd; 406 pass (+ the known placeholder budget).

## D435 — Every building turns all the way round (13 Dec 2026)
The owner: "the stalls, houses, restaurants, buildings, bridges and everything can turn 360°, not just four ways".
D252's free turn (15° a press, 1° with Shift, saved per piece in game.rotations, already drawn for any piece) now
applies to every piece but the ground (paths and roads keep quarters: their tiles must meet). A piece's cells follow
its quarter; the model shows the full angle. Test test_free_turning.gd; 407 pass (+ the known placeholder budget).

## D436 — Each stall its own limit of each good by level; sellers leave the orders' goods (13 Dec 2026)
The owner: "all the stalls have a limit by level so they don't take everything from the farm and the order keeper can
prepare; each stall different: vegetables high, goods that take longer to make low". TownBuildingData.stock_each
(levels 1-4, data): vegetables 20/30/45/60, flowers 12/18/26/35, fish 8/12/18/24, tofu 8/12/16/22, sweets
5/8/12/16, crafts 4/6/9/12, imports 3/5/7/10; restaurants' dishes tea and dango 6/10/14/20, sushi 6/9/13/18; others
the common table. MarketRules.room uses it. A seller never stocks what the taken orders and the neighbours' requests
still need (held_for_orders; refused "held_for_orders"); the order board's offers aren't held (they come and go).
tools/data/town_buildings.py has the table, but is behind the data (it lacks the goods stall, D415): the line was added
to each .tres by hand. Test test_stall_limits.gd; 408 pass (+ the known placeholder budget).

## D437 — A taken order can't be changed, only cancelled (13 Dec 2026)
The owner: "a taken order has no Change". The taken orders' rows show only Cancel (D420); change_order accepts only
the order board's list.

## D438 — Helpers walk on dry ground like the customers (13 Dec 2026)
The owner: "why are helpers walking under the water? they should be like the NPCs". PlaceBase.dry_route (FarmLife's
D252 way for any place: along the paths, never across water without a bridge or deck): the order takers walk it to
customers and when strolling; no dry way, they don't go. On the farm, a helper with no dry way to a job used to walk
straight there through the water: now they don't walk (the work is done from where they are).

## D439 — The factory keeper leaves two places in each factory for the order keeper (13 Dec 2026)
The owner: "the factory keeper leaves 2 slots in the factory so the order keeper can make the orders' goods". While an
order keeper is hired, the factory keeper fills each factory's line to its size less 2 (at least 1).

## D440 — The order keeper never waits on a batch; what he makes stays off the stalls (13 Dec 2026)
The owner: "the order keeper is stuck because the goods aren't done: while they cook he prepares other orders; what he
makes isn't stocked in the stalls, to avoid the loop". MarketRules.coming (the factories' batches cooking, done or
queued, the crops growing) counts as had in keeper_needs: nothing made twice (eight imo yokan were queued for an
order before), he goes on to the next order. With an order keeper, sellers also leave the order board's goods
(held_for_orders). A copy of the owner's save, two minutes: castella, matcha latte, sesame tea started, three
requests given, two board orders filled. Test test_keeper_queue.gd (cooking counts).

## D441 — The factory keeper puts one of each good in a factory's line (13 Dec 2026)
The owner: "the factory keeper makes one item each in the factory, to avoid making one item over and over". A recipe
already cooking or queued in that factory waits its turn: the keeper picks another. 409 pass (+ the known placeholder
budget); smoke play no errors.

## D442 — Lower limits everywhere: vegetables 20 at most (13 Dec 2026)
The owner: "the limit is too high: vegetables 20 at most, the other stalls and stores less", "not just the stalls:
the restaurants and stores too". Of each good by level 1-4: vegetables 8/12/16/20, flowers 6/9/12/15, fish and tofu
5/7/10/12, sweets 3/5/7/9, crafts 2/4/5/7, imports 2/3/4/5; restaurants' dishes: tea and dango 4/6/8/10, sushi
3/5/7/9; any other place 6/9/12/15 (shelf) or 4/6/8/10 (menu). A food stall's ingredients: 4/6/8/10 portions' worth
for the player (was any), 3 for a seller. Tests updated; 409 pass (+ the known placeholder budget).

## D443 — A good tells where it is made; a stall's hover says its name and kind (13 Dec 2026)
The owner: "clicking a good tells where it is made" and "hovering a stall or store tells its type and name; a default
name, just that". The goods in the orders window (taken, neighbours, order board) open their details on a click (a
hand cursor, a tooltip): where it is made or grown, from what, how long. Hovering a market building: its name there
(numbered when there are several) and its kind ("Vegetable stall 2 · Vegetable stall"), once when they are the same.

## D444 — Helpers can be hired as fishers (13 Dec 2026)
The owner: "the fisherman can be hired too". "fishing" is a farm helper job again (Fisher): they fish the farm's
fishing spots into the storehouse (the old job's work, kept for older saves, now pickable).

## D445 — The duck pond like the fish pond (13 Dec 2026)
The owner: "redraw the duck lake like the fish pond". pen_duck_house's pond is built from the fish pond's own pieces
(real_pond.py: pebble bed, water with its PondArea, stone rim, waterweed, lotus, reeds), smaller, in front of the
house; exported with its vertex colours. The game gives it the clear pond water and a hole in the ground, and a few koi
(PondLife: as many as its size allows, 3 at least). D428's flat shiny water is gone. Shot duck_pen.jpg.

## D446 — Farm helpers ×2.5, hiring ×2.5 (13 Dec 2026)
The owner: "reduce the farm helpers' speed to ×2.5 instead of ×5; increase the price ×2.5". HELPER_PACE 2.5 (walk
and next job); every staff hire_cost ×2.5 (rounded to tens; tools/data/staff_data.py scales its table the same way).

## D447 — Upgrades take materials from far away and cost ×3; helper levels bought; land ×5 (13 Dec 2026)
The owner: "every staff level is upgraded by the player: coins, night coins, goods, materials"; "every upgrade needs
materials so the player has to go far, not let the game play itself; upgrade prices ×3"; "the land office ×5".
- Materials.UPGRADE_ITEMS: the farm's drops (planks, nails, rope) and what is gathered in the forest and on the
  mountain (wood, bamboo, stone, clay, iron ore), more at each step. Buildings (as before), factories
  (next_factory_step.items) and pens (next_pen_step) take them; the storehouse takes its wood, bamboo and stone.
- Coins ×3: buildings (300·n^1.9), factories, pens, the storehouse (240·n).
- Helpers no longer level by working: upgrade_staff (their window: "Upgrade to level N"): coins (3 × 200·n^1.5),
  kokorozuke 2n, a good of their trade (rice / mochi / green tea, 4n) and the step's materials.
- The land office's plots ×5 (east town 1,500 … east meadows 14,000; renting follows).
- Each upgrade shows its materials, have / need, red while short, clickable for where they come from.
409 pass (+ the known placeholder budget).

## D448 — More than 10 at once in Tama's and Iwao's stores (13 Dec 2026)
The owner: "can't buy more than 10 items in Tama's store; check Iwao's store too". The rules refused over 50 seeds
(10 packets of 5) and 50 tools; now BUY_MOST 999. The buy windows go to 99 (seed packets, tools, feed, saplings; were
10-30).

## D449 — Four order takers, four orders held by them (13 Dec 2026)
The owner: "hire 4 order takers at most, and 4 taken orders at a time". Hiring Chōchin or giving a seller the job past
four is refused ("Four order takers at most."); a taker takes no order while four taken by takers are open.

## D450 — The crop keeper leaves plots for the order keeper (13 Dec 2026)
The owner: "the crop keeper leaves 2 × the taken orders for the order keeper". With an order keeper hired, the crop
keeper sows no more once the bare plots are down to 2 per taken order: those are for the orders' crops.
Test test_limits_d448.gd; 410 pass (+ the known placeholder budget).

## D451 — Every store card has its details (13 Dec 2026)
The owner: "in the store, every item card needs a details button". CatalogWindow.card takes an optional details
action for the "i": the factory cards open the factory's details (what it makes, its step, its price), the pens' (what
the animals give, after which feed, how often, how many), the staff cards a helper's (what they do, hire, wage,
level); the others keep their thing's details (seeds, trees' fruit, tools, farming items, decorations).

## D452 — No confirmation for small, everyday actions (13 Dec 2026)
The owner: "no confirmation for: buying more animals, more plots, Done / Discard in build mode with nothing done,
delivering orders…". buy_animal, buy_land, buy_paddy, buy_farm_area, place_extra_plot, deliver_order, fill_order and
give_request go straight through (their results shown as before); build mode's Done and Discard close at once when
nothing was placed, moved, sold or put in the cart.

## D453 — Sellers keep the player's list, restock only what sold out (13 Dec 2026)
The owner: "the seller doesn't refill the stall every time it sells: only when a good is finished; the seller doesn't
change the order or add goods on their own: keep the player's list (a good taken out was put back at once)". A set-up
stall's seller stocks only the goods on its list, and a good only once it has sold out (up to the list's quantity);
D411's extras (goods off the list put in free places) are gone, which put a removed good straight back. A restock puts
the good back in the list's order (MarketRules._in_setup_order). Stalls never set up keep the old filling. 411 pass.

## D454 — Details everywhere in the market's stores (13 Dec 2026)
The owner: "same in the market store: everything needs a details button". A stall's window: the goods in Sales,
Setup (its picture) and Ingredients open their details on a click; the storehouse's goods to put out open theirs on a
right-click (a click still puts them out); each seller in Staff has Details (their window). Build mode's Place…:
every card (Owned and the shop's sections) has its "i": a piece's details, a town building's (what it sells, its
limit of each good by level, residents, atmosphere, level), a plot's (size, deeds, price).

## D455 — The land office's map can hide its plots (13 Dec 2026)
The owner: "the land office's map needs a button to hide the squares and show just the nature map". Under the map,
"Hide the plots" / "Show the plots": LandMap.show_plots off draws only the market's picture (no squares, names or
legend); remembered while playing. Shots land_map_plots.jpg, land_map_nature.jpg (a copy of the owner's save).

## D456 — Lag with many decorations, stalls and helpers: found and fixed (13 Dec 2026)
The owner: "really laggy and low fps with a lot of decorations, stalls, helpers in the farm and the market; reproduce
and optimise, try everything". Measured on a copy of the owner's save (tools/smoke/perf_spikes.gd, perf_breakdown.gd,
save_fps.gd, render_time.gd, mesh_census.gd), 1600×900, Medium:
- The lag was a hitch: in the market, a 90-140 ms frame every 1.6 s, growing (22 frames over 50 ms in 40 s). Its cause
  the farm helpers' round while the farm isn't shown (no walking: every helper's whole turn in one frame), and in it
  the animal keeper's checks: two dry runs of a request per pen (a copy of the whole game state each, ~5 ms).
  Fixed: a look at the pen instead (GamePlay._pen_has), and each helper's turn a frame after the last. Market worst
  frame 142 → 27 ms, frames over 50 ms 22 → 0, median 13.5 → 9.5 ms; the farm 14.6 → ~12 ms.
- 178 river plants and ponds (PondLife) moved every leaf every frame (~3 ms): now only on screen, every other frame;
  the koi's meshes found once, not each frame.
- Draw calls: tiny meshes are not drawn once under ~3 px (DetailCull: a radius r stops at 500·r m); water plants
  (7,000 of the market's 12,700 meshes) past 60 m. Market 5,450 → ~2,400 draw calls, 2.7M → 1.3M triangles; nothing
  visible lost (zoom_out.jpg, zoom_mid.jpg).
- MeshMerge also joins the real plants inside models and each surface of multi-material meshes.
Left as they are: the farm is bound by pixels on the GPU (3.2M triangles, fill; Low quality halves it); the market's
buildings keep ~70 materials each (merging can't join different materials). 411 pass; smoke play no errors.

## D457 — The farm's frame: what is left, and two savings (13 Dec 2026)
Continuing D456 on the farm (bound by its pixels on the GPU). tools/smoke/shader_cost.gd hides each shader's meshes
in turn at full 3D scale: the toon-shaded farm decorations (flowering shrubs, flower beds, the pine, blossom, maple,
ginkgo and bamboo trees: overlapping leaf cards) cost ~2 ms, the crops ~1 ms, the grass ~1.3 ms; their shadows,
the lanterns' lights and the painted noise almost nothing. Done:
- a plot's twelve crop plants are merged into a few meshes when they show a new stage (MeshMerge.merge(deep), never
  cached: their places are random);
- the toon shader's painted variation is worked out per vertex on leaf cards and crowns (the same look; 24 hashes a
  pixel before) and skipped when its amount is 0.
What remains is the trees' and flowers' own drawing (overlapping leaves): lowering it would change their look, or the
quality setting's 3D scale does it (Low). 411 pass. Shot farm_crops.jpg.

## D458 — D457 taken back; the staff round and arrivals smoothed (13 Dec 2026)
Measured against the D456 code on the same (newer) copy of the owner's save, D457 made things worse: the market's
median frame 10.4 → 15-18 ms, the farm's with 50-210 ms hitches. Both its changes are undone:
- the leaf variation worked out per vertex: dense foliage has more vertices than pixels, and the vertex stage runs for
  the shadow map too; the shader is back as it was (shader_cost.gd hides meshes, so it couldn't see a cost added to
  the shader itself: compare against the previous code instead, tools/smoke/perf_spikes.gd on both);
- the crops merged per plot: a merge (and its levels of detail) each time a plot shows a new stage made the hitches.
Kept from this round: each staff member's turn in the staff round in a frame of its own (the round was a 12-29 ms
frame every 4 s), and the arrival effects' quads and materials made once and shared (RarityArrival.particle_quad).
Now: market median 10.6 ms, farm 13.5 ms (1600×900, Medium, this Mac). 411 pass; smoke play no errors.

## D459 — No arrival effect for rare guests (13 Dec 2026)
The owner: "remove the rare guest's arrival effect". CustomerRarity.PLAY_ARRIVALS false: a rare guest comes in with no
particles, sound, music dip, brighter lanterns or people turning to look (it was 2-24 ms at each arrival); their name
plate and the Mythic / Legendary aura stay. RarityArrival is kept (its tests call it directly). Measured on the same
(newer) copy of the owner's save: this code 14.2 ms median in the market, D456's 13.4: the same within noise; the
save itself is heavier than this morning's. The few slow frames left are one-offs (a ship's model, the fishermen and
lost things built when they first show). 411 pass.

## D460 — The old placeholder triangle-budget test removed (13 Dec 2026)
The owner: "remove the old character test, we don't use this anymore". test_characters.gd's
test_placeholders_within_budget held the first placeholder models (char_customer_female / male, spirit_kitsune) to the
asset pipeline's early 6,000-8,000 triangle budget; the cast is the owner's Tripo models now (D393 onward, 15k), so it
failed every run and told nothing. The models stay: the look-dev viewers use them, and the market's fishermen still
wear char_customer_male.glb. 411 pass, 0 fail.

## D461 — A loading screen; Continue no longer pauses; joined meshes kept on disk (13 Dec 2026)
The owner: "the game pauses a bit when I click Continue… the game does not have a proper loading screen, make it look
good and professional". Why it paused (measured on a copy of the owner's save, tools/smoke/continue_probe.gd):
Continue built the farm (D418's `_prewarm`) in one frame: 12-17 s. The market itself was built the same way at start,
behind Godot's splash (~11-15 s). Reading files was a small part; 10.5 of the 23 s of building was MeshMerge reading
14,600 different part meshes back from the graphics card (`surface_get_arrays`, ~0.6 ms each).
- **Loading screen** (src/ui/loading/loading_screen.gd, a view): the night sky in the lantern-night colours (moon,
  stars, fireflies, seigaiha waves), the game's name, nine paper lanterns on a string lighting one by one with the
  progress, a thin glowing bar, what is being done (Gathering the goods… / Opening the market… / Waking the farm… /
  Lighting the lanterns…) and a tip changing every 6.5 s (7 tips). It moves by real time, so it carries on after a long
  build step; reduced motion: still. It fades onto the title. The boot splash is the same night colour, no Godot logo.
- **Build in steps** (places.gd): files read on background threads first (BootLoader: the files the last start used,
  user://load_list.txt, or data/boot/load_list.txt on a first start; held only until the world is built so D215's
  smaller pictures still free the full ones), then the first place, then the farm, each step drawn before it starts.
  **The farm is built behind the loading screen, not on Continue: Continue now takes under 1 ms (was 12-17 s).**
  Captures and demos (scripted runs) build at once, as before. `Places.loaded` tells tools the world is ready; every
  probe in tools/smoke waits for it.
- **MeshMerge's disk cache**: each joined mesh (its shape and levels of detail, not its material) is written once to
  user://mesh_cache/v<CACHE_VERSION>_<game version>/ (on worker threads; ~46 MB, 1,904 files on the owner's save) and
  read back on later starts. Named by its parts' model file, mesh, surface, place and the model file's date, so a
  re-imported model joins again; old versions' folders are removed.
- The start on the owner's save: ~27 s in all before (splash + Continue), 17.4 s now with the cache, all of it on the
  loading screen. Left (next): the farm's `_apply_game` (~3 s), its first frame drawn (~4 s), and the market's 22 town
  buildings and pieces (~4.7 s).

## D462 — The loading screen keeps moving: the build spread over frames (13 Dec 2026)
The owner: "in the loading screen even the loading bar is stuck; the background should still be working" (and: no
video of the game, the screen's own background). The market and the farm were each built in one frame (~7 s), so
nothing could be drawn. Now (BuildBudget, src/world/build_budget.gd) while the loading screen is up, the builders give
the screen a frame every 25 ms: LookDev/PlaceBase/MarketBase/FarmBase/ForestBase `_ready`, MarketWorld's pieces,
the farm's pieces and buildings, the terrain mesh, forests, grass, shore, river banks, the decks under a new bridge,
the grass index and the farm's grass clearing all `await BuildBudget.pause()`, which waits only when the slice is used
up and never outside the loading (a place first shown later, build mode and tools build at once as before). What the
builders deferred (call_deferred) waits for the end of the build (BuildBudget.defer/finish), so it finds the place
complete; Places waits for `PlaceBase.is_built`, MarketWorld.building and land_busy. While building, Places' own nodes
are paused and the 3D is not drawn; both come back a few frames before the fade.
Also: the farm's buildings reloaded the shipped layout file for each building (3 s): kept from `_ready` now; deck faces
read from the graphics card once per mesh; the bridges' land redrawn once after the build, not once a bridge; the
screen's wave band drawn once and slid (14 ms → 2.7 ms a frame); the file reading asks at most 6 ms a frame; the bar
creeps forward during a long step. Measured on the owner's save copy (tools/smoke/loading_hitches.gd): 304 frames
drawn during the start (was ~26), the worst 0.39 s (was 7 s), the start 15.0 s (was 17.4), Continue 1 ms. 415 pass.

## D463 — The top HUD cards redesigned (13 Dec 2026)
The owner's screenshot: "these cards are still not looking good and minimized; redesign them, better and
professional". On a narrow screen D335's wrapping row dropped the day card onto Menu and Chapters (their round buttons
covered "Day 2 · Night"), the captions hung below the card, the "!" covered the level, the bell's badge left the card.
Now (src/ui/game/game_hud.gd):
- Two parts that never cover each other: a left column (the status card; Menu and Chapters; the menu or the chapter's
  goals, each in turn under the other) and the day card at the top right. When the day card does not fit beside the
  status card, today's chips first show only their amounts ("×2", "0/30", the words on hover), then the card moves
  below the status card's line (`_fit_top`).
- Status card: the star with the level (the skill "!" on its corner, clear of the number), "Town level" and its bar;
  coins, kokorozuke and atmosphere with thousands grouped the player's way (68,603 · 68.603 · 68 603: `grouped`).
- Menu and Chapters: one-line buttons with their icon and name side by side, no captions hanging below.
- Day card: the time large with the part of the day beside it in warm gold; under them the day and the weather; today's
  extras each a small lit chip; the customers; the bell, its badge inside the card.
Pictures: docs/screenshots/hud_1600x900.png, hud_1024x768.png, hud_1600x900_menu.png (local). 415 pass, smoke clean.

## D464 — The day card wraps its parts inside (13 Dec 2026)
The owner (with four of today's extras the day card dropped onto the chapter card): "make the card on the right wrap
its items inside". The day card now always stays top right beside the status card, as wide as the room there; its
parts (the day ring, the clock, each of today's chips, the customers, the bell) flow onto more lines inside it,
right-aligned (an HFlowContainer; the faint divider only between neighbours on one line). D463's shortened chips and
the card moving down are gone. The notifications, the short messages and the hint start below the card, however tall
it is. (A slip on the way deleted `_dot`/`_as_section` and the game stopped on the loading screen: restored.)

## D465 — Catalogue windows always inside the screen (13 Dec 2026)
The owner's screenshot: the Staff window ran off the right of the screen (Details cut, Let go and the ✕ out of reach):
a CatalogWindow grew to its widest row with no limit. Now (catalog_window.gd `_fit`, every frame) its list is as wide
as its widest row (at least the four-card grid) and as tall as the cards want, but never more than the screen leaves
beside the tabs and under the title; what is still wider scrolls inside the window; the sheet stays centred. The staff
rows are a little more compact (name 170 → 150, job picker 190 → 160) so they fit a 960-wide screen without scrolling.

## D466 — A bigger duck pond; the ducks swim (13 Dec 2026)
The owner: "make the duck pond bigger" and "the ducks swim in the pond, not walk". pen_duck_house's pond is 1.9 × 1.6 m
across its half-widths (was 1.25 × 1.05: about 2.3 times the water), a little further from the house; its pen yard
widened to match (PenFence: -3.2..3.8 × -2..3.8). The ducks' spots are on the pond's water (inside its PondArea) and
they keep to its surface (MarketCharacter.swim_height: a little low in the water, a slow bob, no ground shadow).
Shot duck_pen.jpg.

## D467 — Orders ask only for what the farm makes (13 Dec 2026)
The owner (a taken order asked for Kitsune udon): "it should not ask for things that can't be made on the farm; the
same for all other orders". `OrderRules.orderable` (used by customers' orders, the board, ships, wishes, daily tasks,
the order takers' list and the pharmacy) now needs `farm_makes`: crops, fruit and fish as before, and products only of
a farm workshop that is built; never a stall's dish (cooked at the market as it is bought: it can't be kept or
delivered). Today's special may still be a dish (a sale bonus, not an order). Open orders, taken orders, offers and
wishes that can't be done are dropped once when the game starts (and as before at each new season). 418 pass.

## D468 — The stall window reordered, an Upgrade tab, stalls renamed; fewer goods on a shelf by type (13 Dec 2026)
The owner: "reorder: setup, staff, upgrade, queue, sales, front view; remove upgrade in setup; in upgrade, the
details of what's needed; in setup, an option to change the name of the stall/store", "with less of each good on the
stalls, the number of goods listed must be lower too, by the stall's type", and "the staff's job list must show the
stall's name, or a number when it has the default one".
- Tabs: Setup (Ingredients for a food stall), Staff, Upgrade, Queue, Sales, Front view; opens on Setup. Callers name
  the tab (`GamePlay.stall_tab("queue")`), not its number.
- Upgrade tab: the level now and what it gives; the next level's goods on the shelf, most of each, sales speed (12% a
  level), a restaurant's seats; what it takes (coins and kokorozuke with what the player has, each material with the
  storehouse's count); why it can't be done yet; the ladder of levels. Setup no longer has the upgrade button.
- Setup: a Name field (rename_place {id, name}, 1-20 characters, "" gives back the town name; GameState.place_names,
  saved). `_place_names` uses the player's names first; the staff job list uses `_place_names` (own name, or the town
  name numbered: "Dango café 2").
- TownBuildingData.stock_slots (levels 1-4): vegetables 4/5/6/7; flowers, fish, tofu, sweets, tea house, dango café,
  sushi 3/4/5/6; taiyaki and the goods stall 2/3/4/5; imported goods 2/3/3/4; other places the common table. Once a
  game, a shelf with more goods than now fit gives its last ones back to the storehouse (fit_shelves).

## D469 — The day card: one line of essentials, today's extras under it when needed (13 Dec 2026)
The owner (D464's wrapped card left the customers and bell alone on a second line): "this does not look good at all".
The first line always holds the day ring, the time, the customers and the bell; today's extras sit between the time
and the customers while the whole line fits beside the status card, else on a second line of chips under it,
right-aligned (wrapping again only if wider than the room). Dividers only between parts that show. Pictures
hud_1024x768_chips.png, hud_1600x900_chips.png.

## D470 — The Staff window: Hired first; Tsukumo (13 Dec 2026)
The owner: "the staff window's sections: Hired staff (all who are hired), Sellers, Farm helpers, Tsukumo… (a shorter
name)". A Hired tab first: everyone hired, grouped by kind with its count (job, wage, Details, Let go); the three
kinds' tabs are for hiring (their cards; "N hired: see Hired"). "Tsukumogami" → "Tsukumo" (Japanese keeps 付喪神).

## D471 — Only finds pop up; everything else waits in the bell (13 Dec 2026)
The owner (a "2 stalls out of stock" card): "remove this, the player can check the notifications; this is for the
farming materials found, a nail, or in the woods and mountain". The cards on screen (NotificationStack) show only
Notifications.POP_UP kinds: "find" (new: a material found on the farm, D223's drops; what is gathered in the forest and
on the mountain), merged as "%d things found" when close together. Every other kind (stalls out of stock, tips,
ships, orders running out…) goes only into the bell's list, as before. Finds can be turned off in the settings.

## D472 — Order takers walk at ×1.75 (13 Dec 2026)
The owner: "the order taker walks faster, ×1.75 instead of 1.5 like the customers, so he can catch them".
GamePlay.TAKER_PACE 1.75 (MarketCharacter's pace; customers keep WALK_PACE 1.5).

## D473 — No out-of-stock notifications for stalls with a seller (13 Dec 2026)
The owner: "if a stall, store, restaurant… already has staff, no notification is needed". The seller's "nothing left
to put out" note is gone (they restock as soon as the storehouse has the goods again), and "%s is out of stock" is
only told for places without a seller.

## D474 — The chapter card's title never runs under its "?" (13 Dec 2026)
The owner's screenshot ("Chapter 8 · The Great Lantern Festival" under the hint button): the title and the "?" sit in
a row; the title wraps onto a second line when long.

## D475 — The helpers' level over their heads (13 Dec 2026)
The owner: "should have the level on top of the helper". Every working helper's plate reads "Name · Lv5"
(GameState.staff_plate), redrawn when they level up.

## D476 — Farm helpers rest (13 Dec 2026)
The owner: "after 2 hours of work (game time) a helper takes a 30-minute rest (30 s); while resting, a status and a
countdown over them". A game hour is a real minute: after MarketRules.WORK_SECONDS (120) of work a farm helper rests
REST_SECONDS (30), then starts a new stretch (timestamps "work_from" / "rest_until" in their staff entry, the
staff_rest request each helpers' round). Resting helpers take no work; over them "Resting · 0:24" counts down (a
Label3D above their plate). Sellers, order takers and keepers at the market don't rest. Test test_staff_rest.gd.

## D477 — Ducks swim on the pond and walk on the grass (13 Dec 2026)
The owner: "the ducks either swim, or walk when they are not in the pond". Each duck's spots: four on the water, three
on the yard's grass (off the rim); over the pond (inside 1.15 × its PondArea) it swims (swim_height), out of it it
walks on the ground. Shot duck_pen.jpg.

## D478 — The chapter title in the lantern-night look (13 Dec 2026)
The owner, of the story's red ribbon ("The Great Lantern Festival"): "I don't like this, it does not fit the game at
all". StoryScene's title has no box now: cream words (22) with a warm lantern glow, on a faint round night shade
(the loading screen's glow, dark), a thin gold line with a diamond above and below (the noren's emblem); it fades in.

## D479 — The red bridges higher; the old bridge on its road (13 Dec 2026)
The owner: "this bridge needs to be at the centre of the tiles and the gate" and "make the bridge higher so the boats
can go through, naturally". hero_arched_bridge's arch crown is 2.6 m over the street (was 1.9): about 3 m clear over
the water at its middle, the steep round rise of a taiko bridge (legs, railings, lamps follow the curve). The old
bridge's footprint is 1 × 5 cells (was 2 × 5): on the one-cell old road, in line with the ruin gate (a two-cell
footprint can't centre on a one-cell road; its deck still overhangs the water). Shots bridge_f1.png, bridge_s80.png.

## D480 — Sellers refill a good when one is left (13 Dec 2026)
The owner: "a good on the store's list goes out of stock and the staff don't know which one to refill; refill when its
quantity is 1". A good that reached 0 left the shelf (and so the list the seller follows). Now a seller refills a
good on the list when GamePlay.RESTOCK_AT (1) is left, up to the list's quantity, so it never runs out while the
storehouse has more.

## D481 — Storehouse sections by kind (13 Dec 2026)
The owner: "the storehouse should have more sections that fit the products, goods, items". Tabs: All, Crops, Fruit,
Fish, Animal goods (what the pens give: eggs, milk, wool, honey), Made goods (the workshops'), Materials, Seeds,
Decorations, Sell. Shot hud_1600x900_storehouse.png.

## D482 — Build mode's Owned tab has filters (13 Dec 2026)
The owner: "in build mode, the Owned section should have filters". BuildShop.open_place's Owned tab starts with a row
of chips: All, and each of the shop's sections the player owns something from (paths, bridges, stalls, decorations…);
the choice is kept while the window is open. The market's and the farm's build modes both.

## D483 — Every window's items have their details (13 Dec 2026)
The owner: "in the farm, clicking an item in a window should show its details, like in the market". GamePlay.open_window
gives every CatalogWindow `info_for = open_info` unless it set its own: every good, seed, farm item and decoration
card has its "i" (the same details card as the market's).

## D484 — The skill tree: zoom buttons, right-click takes a point back (13 Dec 2026)
The owner: "the skill tree can be zoomed in and out; right-click to take the point back". The full-screen tree has −
and + beside the wheel (and the + / − keys), a wider zoom (0.3 to 2.0), and a line saying how to use it. A right-click
on a skill asks unlearn_skill {id}: one rank given back, its point free again; refused (needed_by_others, said in a
toast) while a skill learned after it still needs it (the one before it, or its branch's points). Test
test_skill_unlearn.gd.

## D485 — The resting tag sized like the name plates (13 Dec 2026)
The owner: "the resting text doesn't respect the game's rules: too big, and the same size when zoomed out". D476's tag
is now a small word of the world (not fixed on screen): it shrinks with the distance like the plates, a little above
them, in the body font, quieter. Shot hud_1600x900_rest.png.

## D486 — No fence round the fish pond (13 Dec 2026)
The owner: "why does the fish pond have these fences? remove it". The fish pond raises fish, so the rules count it a
pen and it got polish-04 #16's pen fence; PenFence.NO_FENCE leaves it out (it has no yard).

## D488 — Bees round the bee hives, no fence (13 Dec 2026)
The owner: "same for the bees: they should have bees flying around, not fences". The hives have no pen fence
(PenFence.NO_FENCE) and a swarm of small striped bees darts round them at flower height (BeeSwarm: 22 particles, one
draw call, no shadow). Shot building_bee_hives.png; tools/smoke/building_shot.gd frames any farm building.

## D487 — Customers sit only on real seats, at their height; wait when all are taken (13 Dec 2026)
The owner: "characters sometimes sit on the air; with chair decorations, rest places and the stores' seats, they
should go to an empty one to sit; if none is left, wait for others to finish eating or drinking". Restaurants seated
their guests at spots with nothing there; a food stall's seat benches were shrunk to 0.7 (a 0.29 m seat under a pose
made for 0.42 m); and every sitter was put at height 0 whatever the ground. Now:
- Seats (src/world/seats.gd) reads a placed piece's real seats from its meshes (Stool, StoolSeat, Bench, BenchSeat,
  BenchBoard, ChairSeat; two on a long bench) before MeshMerge joins them; a piece with seats (a chair, a rest
  pavilion) is a place to sit, one sitter a seat (benches are taken seat by seat).
- Restaurants have real benches at their seats (as the food stalls); the seat benches keep their full height (0.7 wide,
  1.0 tall); only seats that stand (on land) are used.
- A sitter's root goes to the seat's top minus the pose's height (Seats.POSE_HEIGHT 0.42), on any ground.
- Restaurant guests wait at the counter for a free seat (as before); a food buyer waits up to 8 s for a stall seat
  (SEAT_WAIT), then a free bench, else eats standing aside. Shot building_dango_cafe.png.

## D489 — No more ponds to fish in for sale (13 Dec 2026)
The owner: "remove this feature from the game" ("A pond to fish in", 500 coins). The land board's third tab is "More
land" (the farm's areas); build mode's Land sells plots and paddies only. Ponds already dug stay.

## D490 — A window's filters stay on top (13 Dec 2026)
The owner: "this should be on top and sticky when scrolling" (build mode's Owned filters, under the cards).
CatalogWindow.header(control): a tab's controls kept over its scrolling list (rebuilt only when they change, so a
click on them is never lost); the Owned filters are there.

## D491 — A full heart's gift note shows the gift (13 Dec 2026)
The owner: "this kind of notification should show the item's icon". The note's picture is the gift's own art (the
keepsake ema, or the decoration's catalogue picture), the giver's face only when there is none.

## D492 — A customer's wish shown large (13 Dec 2026)
The owner (a wish bubble: "too small info"). ActionBubble.wish: "Would like", the good's picture at 60 px beside its
name and how many (have / need at 16, green once there are enough), then the rewards (coins, a heart) at 26 px with
13-point words; the name-and-hearts line a size larger. (Not yet seen in a picture: the save copy's festival scene
keeps bubbles closed in the probe.)

## D493 — The HUD's bottom bar (13 Dec 2026)
The owner chose (13 Dec, the redesign): "one lantern-night bar centred at the bottom". GameHud's Dock is a bar at the
bottom middle: Map (the farm's waiting count on it), Orders, Shop, Build (60 px, the middle), Storehouse, Staff (line
icons, names under them). Quests are the Orders window's fourth tab, "Today's tasks" (its claimable count joins the
Orders badge; dock_target("goals") points at Orders). The Menu keeps Settings, Hide the interface, Collection book,
Achievements, Photo, Town news (three to a row). The old Map button bottom left (PlaceSwitch) is hidden; the order
rings sit above the bar. Shots hud_1600x900.png, hud_1024x768.png.

## D494 — Every window's frame redesigned (13 Dec 2026)
The owner (13 Dec): "improve all the windows and their sections: clearer, good looking, professional, friendly". All
32 windows are CatalogWindows, so the frame carries it:
- The sheet nearly solid (0.95) over a darker shade (0.5): the HUD and the world no longer show through.
- The title larger (18) with a thin gold line under it.
- The tabs on a darker strip of their own; the chosen tab lit, a gold edge on its left; hover a soft glow. Their icons
  are the interface's line icons, cream, gold when chosen (the icon rule: line for the interface, pictures for
  things), a picture only where no line icon exists.
- A list row with a picture (a person, a good) sits on a soft card of its own (orders, staff, helpers…).
- The Shop is a window like the others (it was an action panel with a red ribbon): Stalls and Decorations tabs, each a
  card with its picture, name, price or level, and its details; the coins in its title row.
tools/smoke/windows_shot.gd pictures the main windows (win_*.png).

## D495 — The icon rule enforced: line for the interface, pictures for things (13 Dec 2026)
The owner: "icons are mixed, filled and outline, ugly"; chose "line icons for the interface, full art for things;
never both in one place". Icons.UI_IDS (places to go, actions, measures: book, build, clock, goals, heart, home,
orders, person, settings, shop, star, storehouse, land, map, camera, news, medal, bell, rush, category_decor…) always
draw their line icon (Icons.best, is_line, amount), even where a picture exists; goods, buildings, animals, people,
currencies and gifts keep their pictures. Window tabs use line icons (D494); Your town's stats list is all line
icons. Notifications keep their filled pictures (polish-02 #22: a note shows its subject).

## D496 — The illustrated ezu map (13 Dec 2026)
The owner: "the map button opens a window that doesn't look good at all; maybe a map picture in Japanese style with
the locations on it"; chose an illustrated ezu map. assets/ui/art/map/ezu_world.svg (original vector art, no words):
washi paper with a burnt-edge vignette and fibres, gold kasumi cloud bands, ink-wash mountains with snow, the river
from the mountains through the lake by the market to the sea (seigaiha waves), the woods, the farm's patchwork fields
and thatched farmhouse, the market's tiled roofs, red bridge and torii, the island, a compass, a vermilion-and-ink
border. WorldMap (src/ui/game/world_map.gd) fits it to the screen with a pin beside each place (its picture in a
round lantern, a plate: name and You are here / Travel / Opens at Town level / Later; where you are lit, places not
open yet quieter); a pin of an open place travels; ✕, Esc, M or a click outside closes. PlaceList keeps the places
and their rules. Shot win_map.png.

## D497 — Each character's story is a book (13 Dec 2026)
The owner: "the character story like a book, with pages that open to the next page, like other games". StoryBook
(src/ui/game/story_book.gd): an indigo cloth cover with a gold edge, two cream washi pages and a shaded spine. The first
spread: their portrait, name and hearts; the contents (each chapter: Read, or the hearts it opens at; a tap goes
there). Then a spread a chapter: 第N章 with a gold ornament and the things they love on the left, the story on the
right with its folio (a chapter not open yet: the hearts it needs and how hearts come). The page folds at the spine as
it turns (corner arrows, ← →, A/D, or the ribbon bookmarks on the right edge); ✕, Esc or a click outside closes.
Opened from the character card's Story tab ("Read their story") and from a new chapter's notification, at that
chapter. Shots win_book.png, win_book2.png.

## D498 — Build shop cards say what a place is and what it sells (13 Dec 2026)
The owner: "in the store, the stalls, restaurants, services, stores… it isn't clear for the player what they are and
what they sell; make it clear on the card". Each building card in build mode's shop carries a coloured tag in its top
left corner (Stall, Store, Restaurant, Service, Home) and a small line under its name: "Sells: daikon, cabbage…",
"Cooks: oden", "Home for 2 residents", "Draws visitors to the market" (BuildShop.kind_info); the tooltip says both.
Shot win_build_shop.png.

## D499 — Trees can be rushed; the order keeper may rush (13 Dec 2026)
The owner: "the order keeper has an option, allow rush: he may use money to rush the goods; everything on the farm can
be rushed, even trees". A tree's next fruit (orchard and free trees) is a rush kind ("tree"): its bubble shows the
Rush buttons while it grows. The order keeper's Details have "Allow rushing with coins" (off at first) and a day's
limit (− / +, 100 a step, 500 to start; today's spending shown): each of his turns he may rush one thing an order
waits on (a crop growing, a workshop's batch, an animal's good, a tree's fruit), coins only; the rules refuse unless
allowed (not_allowed) and keep him within the limit (rush_cap). The limit's starting value is a guess: the owner's to
tune. Test test_keeper_rush.gd.

## D500 — A dearer helper starts at a higher level, and says so (13 Dec 2026)
The owner (asked what a dearer helper buys: nothing yet): "then it should tell on the card and in the details". A
seller or farm helper type now starts at a level by its price's rank in its role (StaffData.start_level; each level
15% faster): sellers 750 Lv1, 900 Lv2, 1,050 Lv3, 1,200 Lv4; farm helpers 1,000 Lv1, 1,120 Lv2; tsukumogami Lv1 (each
its own job). Hire cards show a gold "LvN" tag and "Starts at LvN · X% faster"; the details card a "Starts at" line.
Those already hired keep their level. tools/data/staff_data.py writes start_level by the same rule. Test
test_staff_start_level.gd. Shot win_staff_hire.png.

## D501 — Each seller and farm helper has a special skill (13 Dec 2026)
The owner: "they should also have different special skills"; chose the list. StaffData.special, StaffSkills
(src/features/staff/staff_skills.gd). A seller's works at the place they run; a farm helper's while working their job
or on what they do themselves:
- Okane-san Generous (1 in 5 buyers takes one more); Momo Sweet tooth (sweets 10% dearer); Shizu Calm (the line waits
  30% longer); Jiro Early riser (refills with 2 left, not 1); Ryo Crowd puller (20% more customers choose the place);
  Masa Booming voice (20% more customers, one more in line); Benji Quick hands (serves 20% faster); Ishida Counts twice
  (10% more coins a sale).
- Hiro Sings while hoeing (two plots a trip); Ume Perfect rows (one more rice from each paddy she harvests); Kazu Talks
  to trees (trees bear 20% sooner while he keeps the orchard); Nana Names every animal (animals ready 20% sooner while
  she keeps them); Iwao Gentle giant (one more from each of his gatherings).
- Tsukumogami: their own job is their skill.
Shown on the hire cards (★ name), in the details (★ name: what it does) and on the Hired list. tools/data/staff_data.py
writes `special`. Test test_staff_skills.gd (428 pass).

## D502 — Shorter names (13 Dec 2026)
The owner: "the names of items and objects should not be too long, hard to remember"; agreed to the list. The 14
names over 18 characters: Salt-grilled sea bream → Grilled bream; Imported goods store → Import shop; Pharmacy herb
garden → Herb garden; Friend of the forest → Forest friend; Orchard keeper's eye → Orchard eye; The Lantern Ferryman →
Lantern Ferryman; Kind to wild things → Kind heart ("Gentle hands" was taken); Small stone lantern → Small lantern; The
old market gate → Old gate; Arched taiko bridge → Taiko bridge; Mountain mulberries → Hill mulberries ("Mulberries"
and "Wild mulberries" were taken); Kyoto purple carrot → Purple carrot; Old Mother Nekomata → Mother Nekomata; Village
head Kuroda → Chief Kuroda. Changed in the data, the code's words, the data tools, docs/cast.md, and every
translation (each name a short translation of its own; sentences naming them keep theirs). No name is over 18 now.

## D503 — Waiting on the store's seats; eating at the nearest free seat (13 Dec 2026)
The owner: "for waiting, sit on the store's seat; for eating, find a place to sit". 
- Waiting: further back in a place's line, a customer takes one of its free seats (the benches its bought seats put
  out) and sits there while they wait; at their turn they get up and go to the counter; out of patience, or when the
  place sells out, they leave the seat. Re-lining leaves the seated where they are. (Fine weather only: open seats.)
- Eating: after buying at a food stall, the customer looks for the nearest free seat within 14 m (the stall's own
  seats, any bench, chair or rest pavilion seat; in rain or snow only sheltered ones unless they carry an umbrella),
  walks there along the paths and eats sitting; none free, they wait up to 8 s for one (SEAT_WAIT), then eat standing
  aside. Seats taken by someone are freed when they leave. Not yet seen in a picture: a line seated at a store.

## D504 — A good's details name where it is made, from what, and who sells it (13 Dec 2026)
The owner (Iburigakko: "Made in a workshop or cooked at a stall"): "it should tell which workshop makes it,
specifically". A made good's details now say "Made at the Smokehouse · 4 min" (×N when a batch makes several) and
"From: Daikon ×4"; a stall dish "Cooked at the Oden stall, as it is bought"; an import "Brought by the merchant ship".
The older "Made at … from / Takes" lines further down are gone (told once, at the top). "Sold at" names the places
that sell it ("Fishmonger, Sushi stall") instead of the family's id. Shot win_info_iburigakko.png.

## D505 — Window fixes and store pictures (13 Dec 2026)
The owner's screenshots and notes, one batch:
- Windows never scroll sideways (CatalogWindow: SCROLL_MODE_DISABLED); each row is tidied (_tidy_row): buttons and
  selectors keep their height, centred, never stretched by a tall row; selectors clip long words (no fit to the longest
  item); wrapping words shrink to 120 px; pictures and their rings keep their shape and sit at the row's top-left.
- The skill tree: opened from the Town window, that window waits (no Esc, no outside click) and comes back when the
  tree closes; zoomed in, its wedges, rings and lines stay (drawn by the view, not the small moving canvas, culled).
- Storehouse: a Creatures section (bugs and animals caught in the woods and on the mountain; not wool or chestnuts).
- Tama's store: no Staff tab (the Staff button does it); factories and pens show the building (fac_<id>, now also the
  farm's own workshops), the animals to buy their animal; trees their own picture (tree_<id>, from each model) and a
  tree's details show the tree, what it bears and how often; the rare maple and cherry (no fruit) are sold among the
  Decorations; kokorozuke items (rare seeds, rare trees) have the coin items' quantity window (buy_rare qty).
- Never an id on screen: the work log says words for every job (give_request, fill_order, rush; else "Did some
  work"); a Sales tab's "Best seller" is a picture and words (was squeezed into a tile's corner badge); Icons.amount
  makes a tile only for a short count.

## D506 — The bottom bar becomes a toolkit at the bottom right; portraits one size (13 Dec 2026)
The owner: "why is Build bigger; in the middle it covers the screen: put them all in a toolkit button, small at the
bottom right, that opens when clicked". The bar sits at the bottom right, closed to one round Toolkit button (the
furoshiki bundle line icon; a dot on it when Orders or Map has a badge); a click, or Tab, opens Map, Orders, Shop,
Build, Storehouse and Staff to its left, all one size (Build no longer bigger), and closes them. The tutorial points
and rewards fly to the Toolkit while it is closed. The order rings sit low in the middle now.
Portraits (the owner's screenshot: Shun's small bald head filled his picture beside Kenta's): portrait_capture cuts
at least MIN_SIDE (320 render px) round a head, the room gained split above and below; the 13 small heads re-taken.

## D506b — The toolkit opens upwards, no card round it (13 Dec 2026)
The owner (screenshots: opened to the side, the bar ran over the order rings; a card round the closed button):
"remove the card on the toolkit button; don't expand to the side, expand to the top". The Toolkit is the round button
and its name alone; a click or Tab opens a small panel just above it with the six buttons, two a row, and choosing one
closes it. Not yet seen in a picture (the owner's game was open).

## D507 — Bridges over any water (13 Dec 2026)
The owner: "can't place the bridge to cross the river, or on the lake to decorate: its footprint is on water". A
bridge stands where any of its middle rows are over water, its ends on a bank or in the water (a wide river crossed,
a lake's middle, a pond's corner), never across dry land only; its cells on water need no owned land. Tests: a bridge
on a painted lake, every stone-bridge spot over some water; a small stone lantern on a cobble tile (D289's rule, as
the owner asked to check: it works in the market; the farm has no grid yet). Not yet seen in a picture.

## D508 — The test copy keeps its own data folder (13 Dec 2026)
After "game stuck loading" while a test game ran beside the owner's (both used ~/Library/Application Support/HIBI
Market: the joined-mesh cache, settings, the load list): the synced copy (~/.cache/hibi-market-test-copy) has an
`override.cfg` naming its own folder, "HIBI Market Test"; every tool's rsync --delete keeps it (--exclude
override.cfg). The probes' save copies go in "HIBI Market Test/perf_saves/main.json" (copy the owner's saves/main.json
there for a fresh one). The game itself is unchanged.

## D509 — Decorations that float on the water (13 Dec 2026)
The owner: "add some decorations that float on the water, like floating lanterns". Three, on shallow or deep water
only (sits_on water), needing no owned land there (like bridges, D507): Floating lanterns (toro nagashi: three paper
lanterns on little rafts, glowing at night; 45, level 3), Flower raft (hanaikada: a bamboo raft heaped with blossoms
and camellias, petals adrift; 35, level 2), Water torii (a vermilion torii standing in the water, 2 x 1; 120,
level 6). Models in tools/blender/decor_objects.py, catalogue (tools/data/catalog_data.py), pieces
(tools/data/build_pieces.py: FLOATING), full art and line icons, the 10 languages. Also: build_pieces.py no longer
deletes the keepsake pieces, and its land office and old bridge match the hand-tuned data. Picture probe
tools/smoke/water_decor_shot.gd (night and day on the lake).

## D510 — Several of the same factory or pen, each next one dearer (13 Dec 2026)
The owner: "the player can have multiple of the same factories and animal pens, just the next one is more expensive".
Up to 4 of each: the first at its price, the second ×1.5, the third ×2, the fourth ×3 (rounded to 10). A copy's id is
"<base>@<n>" (smokehouse@2): MarketRules.base_of / copy_number / copies_built / next_copy_id / copy_price; each copy
registers under its own id in the farm tables (FARM_BUILD, ANIMALS, FARM_NAMES, FARM_ICONS, ANIMAL_NAMES, BIGGER) on
load and when placed, so it has its own queue, level, animals, helpers and place, and makes its base's recipes. Its
name: "Smokehouse 2". Tama's store and build mode always offer the next one (with "N built · N to place" on the card)
until 4; placing takes one from the storehouse (a count now, not one flag). Tests: test_farm_copies.gd (prices rise,
never a fifth, the second smokehouse cooks, a second coop has its own hens). Not changed: helpers that look for "the
workshop that makes X" still pick the first one; a copy is worked by the helpers sent to it.

## D511 — Gathering in the woods and on the mountain: the tool shown, at work, the thing gone until it grows back (13 Dec 2026)
The owner: "hovering shows the tool for that object; a click shows the tool working on it, then the object goes small so
the player knows it is done; the drop depends on the skill tree: sometimes a bonus, sometimes nothing; after farming it
disappears and comes back after a cooldown". In the woods and on the mountain:
- Hover: the find's tool (its full-art picture) bobs over it, and the tip says "Mossy rock · Pickaxe" (or the food an
  animal takes).
- Click (after the rules say yes, rule 7): the tool's picture comes down on it three times (a knock and a shake each),
  then it shrinks away and stays gone until it grows back on its UTC time, when it grows in from small. Trees, rocks,
  bamboo, herbs, mushrooms and bushes alike (animals and insects keep their own coming and going).
- The rules (`_gather_forest`): a 20% chance of nothing (down to 5% with the Gathering skills: GATHER_NOTHING − half the
  skill bonus) and a 10% chance of a double haul (up to 40%: GATHER_BONUS + the skill bonus); the tool use and the
  cooldown either way; "Nothing this time." / "Lucky: twice as much!". Test: about 1 in 5 nothing, 1 in 10 double.
Probe tools/smoke/forest_gather_shot.gd (gather_hover / gather_work / gather_after).
Next, as proposed to the owner: catching animals (3× bigger, run and hide, keep or sell), pets on the farm, traps at
the woods' lake and the mountain's cave, the woods and the mountain made different, kokoro wishes at the temple.

## D510b — Factories and pens like Hibi Town: as many as wanted, the same name, a new one once the rest are fully upgraded (13 Dec 2026)
The owner corrected D510: "like Hibi Town, the player can build as many factories and animal pens as they want; no
names needed, they can be the same; a new one can be bought only when the first one is fully upgraded". No limit
(next_copy_id counts on: base@2, base@3…); the price still rises (×1.5, ×2, ×3, then ×4, ×5…); copies keep their
base's name (no "2"); another is for sale only when every one standing is fully upgraded (`fully_upgraded`: a pen all
its "bigger" steps, a factory all its upgrade steps, a workshop with no upgrades always) and none waits in the
storehouse (`copy_block`: &"upgrade" / &"waiting"; the store card says "Upgrade it fully first" / "Place the one you
have first"; build mode leaves it out). A copy's factory upgrades use its base's prices. Tests: test_farm_copies.gd
(six smokehouses, each dearer, each only after the last is fully upgraded; a second coop with its own hens).

## D510c — Tama's store and build mode sell farm buildings one card a kind (13 Dec 2026)
The owner: "fix Tama's store's animal pens and factories sections, and build mode, to fit what changed". Both list one
card per kind of factory or pen (the Hibi Town way): its picture and name, what it makes ("Makes Iburigakko, Smoked
ayu …") or gives ("Gives Eggs"), "N built" on its corner, and its price, or, greyed, why another can't be bought yet
("Upgrade it fully first", "Place the one you have first"), or its level. For sale first, then waiting on an upgrade,
then later levels. The store no longer lists each built building's upgrade, nor animals and bigger pens: those are in
each building's own window ("click the factory / the pen on the farm"). Build mode's trees show the tree.

## D512 — Catching animals in the woods and on the mountain: a chase, then keep as a pet or sell (13 Dec 2026)
The owner: "the animals are too small: 3x bigger; with skill points more animals and rare ones; catching is not just a
click: touched, it runs and hides; keep after it till you get it; sometimes it gets away with nothing, sometimes it
drops a material; caught, keep it on the farm as a pet or sell it". CatchRules (src/features/forest/catch_rules.gd):
- `chase` {spot} on the woods' "animal" spots (hare, squirrel, tanuki, fox, deer; the serow and the like are still
  calmed with food): the trap in hand (one use when caught). Each try: caught (25%, +15% a try, +half the Gathering
  skill bonus, at most 85%), got away (12% a try after the first; half the time it leaves wood, bamboo or stone), or
  it runs and hides (`chases` counts the tries). Caught: what it gives as before, plus the animal in `catches`.
- `keep_catch` (a pet: `pets` "wild_<n>" {kind, hearts…}, at most 12) or `sell_catch` (40–1000 by its tier).
- With the Gathering skills: animals come back sooner (up to 40%) and rare finds weigh up to 3x.
- Client: the animals (and the serow kind) are 3x bigger; a try that misses makes it dash 3–5 m off and crouch ("It ran
  off and hid! Try again."); caught, a CatchCard: its picture, "You caught a Squirrel!", its rarity, Keep as a pet /
  Sell · 40; ✕ is "later" (it waits among the catches).
Test test_catch.gd (200 tries: caught, ran, got away; keep; sell). Probe tools/smoke/chase_shot.gd.
Next: the pets on the farm (they roam, a card to feed and pet them, petting by circling the mouse, gifts).

## D513 — Pets on the farm: they roam, a card to feed and pet them, petting by circling the mouse, gifts (13 Dec 2026)
The owner: "kept, they are like pets running around the farm; a pet card: the player has to feed them, pet them; they
bring materials randomly; hovering a pet and moving the mouse in a circle pets it, and it shows a happy emote". An
animal kept from the woods or the mountain (D512) roams the farm's yard (FarmLife.refresh_pets: its own model, 1.8x,
AnimalMotion). Hover: "Squirrel · circle the mouse to pet". Click: its card (its picture, hearts, fed or hungry, Feed
· the crop the player has most of, Pet or "Resting · m:ss"). Circling the mouse one and a half turns over any pet (the
cat and dog too) pets it: a heart floats up and it hops (after the rules said yes). Rules: `feed_pet` (one crop from
the storehouse: fed now, a heart), `pet` for "wild_<n>" pets (a heart; every 30 min); fed within 6 h, the day's first
pat brings 1–3 of wood, bamboo, stone, rope, yomogi or clay. Test: test_catch.gd (fed, petted, a gift, hungry: none).
Probe tools/smoke/pet_shot.gd.

## D514 — A lake in the woods and a cave on the mountain, for animal traps (13 Dec 2026)
The owner: "in the woods and the mountain, a lake and a cave so players can put animal traps; success or not, also by
the skill points". The woods' clearing has a lake (the fish pond's model, 1.7x, at -44, -4) and the mountain a cave
(tools/blender/decor_objects.py cave_a: a rocky mound with a dark mouth, at -14, 6), each with three trap spots
(a trodden ring). WildTrapRules (src/features/forest/wild_trap_rules.gd): `set_wild_trap` (one use of a trap) and,
after 30 min (up to 40% sooner with the Gathering skills), `check_wild_trap`: 55% caught (+half the skill bonus, at
most 90%), else empty. The lake catches a Wild duck or a Grey heron (new finds, group "lake": kept as a pet or sold,
D512), ayu, carp or shijimi; the cave a macaque, a boar piglet or a white hare, iron ore, clay or stone. A set trap
shows the wicker trap; a ready one the trap's picture over it; the tip: "Set a trap here" / "Trap set · m:ss" / "Ready
to check!". Test test_catch.gd (120 traps: empty, animals, goods). Probe tools/smoke/wild_trap_shot.gd.

## D515 — Wild fruit trees, berry bushes, flowers and bees' nests in the woods (13 Dec 2026)
The owner: "in the woods, the trees, flowers, bushes, bees with fruit as well; the player can harvest them". 22 new
spots in the woods (tools/data/forest_layout.py, added after the 82 there were, so each keeps its number and its saved
cooldown; the lake's ground kept clear): 8 wild fruit trees (persimmon, ume, yuzu, peach), 6 berry bushes (blueberry,
yusura), 6 wild flowers (hydrangea, chrysanthemum) and 2 bees' nests (bees buzz round them while they are full). Each
model is its own group (MarketRules.WILD_GROUPS: a persimmon tree always gives persimmons), with its finds
(tools/data/forest_finds.py: the basket for fruit, berries and honey, the sickle for flowers; Common to Rare; an old
nest gives honeycomb). They are gathered like the rest (D511: the tool shown and at work, gone until they grow back,
nothing or double by skill). Test: every kind of spot has its finds.

## D516 — The woods and the mountain feel different (13 Dec 2026)
The owner: "make the woods and the mountains different; show me your idea" (the proposal: the woods close and green,
mist in the morning, wood, bamboo, fruit and berries, a lake; the mountain open and rocky, wind, stone, ore, clay and
chestnuts, a cave). Their finds and sites already differ (D514, D515). Their air and sound now too:
- The woods: lusher colours (DayLighting.place_saturation 1.08), a green-grey haze (fog_tint), thicker in the morning
  (fog_scale 1.3, up to 3.5 at 7, back by 10); by day the sound of leaves in the wind (assets/audio/ambient/
  forest_leaves.ogg), the insects at night.
- The mountain: clear, cool air (fog_scale 0.55, a blue-grey tint), a little less colour, a touch brighter; the wind,
  day and night (mountain_wind.ogg).
DayLighting's place_saturation / place_brightness sit on top of the weather's mood (the weather sets its own). The two
loops are made from shaped noise with ffmpeg (40 s, seamless; a recorded or composed take can replace them). Tried
and dropped: low mist banks over the forest floor (height fog does not apply with the depth fog; billboard mist did not
show): the morning haze stands for it. Probe tools/smoke/air_shot.gd.

## D517 — Kokoro wishes at the temple (13 Dec 2026)
The owner: "the player can use kokoro to wish for items, goods… in the temple". The old temple in the market is tapped
(its piece's service "temple") to open "The old temple · Wishes": tabs Goods, Crops, Fruit, Fish, Materials, each
thing open at the player's level priced in kokorozuke (WishRules.price: its coin price / 8, at least 1). The player
chooses the thing and how many (the kokoro quantity window, up to 10, "Wish"), and gets exactly that, at once, into the
storehouse, with the temple bell: never a draw (CLAUDE.md rule 8: no gambling). Three wishes a day (UTC). WishRules
(src/features/market/wish_rules.gd) `make_wish`; `wishes` saved. Test: exactly what was wished for, paid, three a day,
ten at most, nothing before its level. The price divisor (8) and the three a day are guesses for the owner to tune.

## D518 — A wild bees' nest; a small pet card; pets' own names (13 Dec 2026)
The open items left after D517:
- The woods' bees' nests were the farm's hive boxes: now a wild nest (tools/blender/decor_objects.py wild_bee_nest_a:
  an old stump with a bare branch, a striped paper nest hanging from it, a dark hole, moss, bees). No tree's crown
  over a nest (4.5 m), and the D515 kinds keep 8 m from the woods' tool shop and the path's things (one nest was hidden
  behind the shop); the first 82 spots are where they were.
- The pet card was a full window: now a small card over the farm (PetCard: picture, name, kind, hearts, fed or hungry,
  Feed · the crop, Pet, the circling tip; ✕, Esc or a click outside closes it; made again after each action).
- Pets' own names: click the name on the card to change it (`rename_pet`: 16 letters at most; empty gives back the
  kind's name); the name is used in tips and gift messages. Test test_catch.gd.

## D519 — Wishes cost more; the order keeper's rush limit is typed in (13 Dec 2026)
The owner: "wish prices: make it expensive; the order keeper's rush: the player can input the amount".
- A wish costs a kokorozuke for each coin of the thing's price (was one per 8 coins), at least 5 each (WishRules:
  PRICE_DIVISOR 1, MIN_PRICE 5): eggs 12, milk 20, iburigakko 47.
- The order keeper's card: the − / + buttons are now a number field (0–10 000 coins a day, steps of 10; Enter or
  leaving the field sends it: `set_keeper_rush` {cap}), "Up to [3000] a day · today N".

## D520 — "Build 3 attractions" counts shrines and the like, and attractions are tagged (13 Dec 2026)
The owner (Chapter 7's task "Build 3 attractions in all"): "not clear which object to put; I put a shrine and it doesn't
count"; "the items should have tags so the player knows which one to pick". Only town buildings of the attraction kind
counted, and the guide named an "attractions tab" that does not exist. Now MarketRules.ATTRACTION_PIECES (the Inari
shrine, the bathhouse, the inn, the rest pavilion, a small shrine, a jizō, a well, a koi pond) count too, placed now
(`build_attraction` recorded) or standing already (GameState.built_now), along with the attraction stalls (charm,
fortune, fans, goldfish, masks, lantern, pottery, sake, the izakaya). Every attraction's build card has a purple
"Attraction" tag; the guide lists them by tab. Test test_sits_on.gd (a small shrine counts).

## D521 — A chapter task done before it came stays in the list to be claimed (13 Dec 2026)
The owner: "a chapter task the player already did before it came should stay in the list for the player to collect the
reward". Polish-02 #9/#13 claimed such a task by itself when it first showed; now it shows done, with its Claim button,
like any other (the chapter ends once every task is claimed).

## D522 — A new home's resident moves in at once: waving at the door, the camera close, then in (13 Dec 2026)
The owner: "when the player builds a home and clicks Done, a citizen moves in instantly: they stand in front of the
home waving, the camera zooms in on them, then they walk into the home". Build mode notes the homes there were when it
opened; on Done each new home (while there is room) gets a newcomer at once (`move_in`; a home built sets the next
move-in to now), one after another: they appear in front of its door (its front cells), face the player, wave, the
camera close on them ("Haru moved into town!" and the bell), then walk to the door and fade in; the camera's zoom comes
back after. The usual move-in tick waits while building or welcoming. Probe tools/smoke/welcome_shot.gd.

## D523 — A sold-out good stays on a staffed place's list at 0 (13 Dec 2026)
The owner: "the staff refill a good at 1 left, but when the storehouse has none it goes out of the list; keep it in the
list even at 0 when the place has staff". When the last one of a good sells at a place with a seller, the rules keep it
on the place's setup list (MarketRules._keep_on_list: in its order, at the room a good has there if it wasn't listed),
so the Setup tab still shows it at 0 ("Sold out: refilled as soon as the storehouse has some") and the seller refills
it as soon as the storehouse has some (D480's restock follows the list). Without staff it leaves the list as before.
Test test_demand.gd.

## D524 — The job chosen when hiring; a stall's Staff tab lists the staff right there (13 Dec 2026)
The owner: "when hiring a helper, an option to set the job right there; the staff section in a store should not open the
Staff window: just show the list of the staff right there to select". Hired (from the Staff window), a small card asks
their job at once: every job they can do as a button (the places with no seller yet first, their favourite starred),
or Later. The first job went to the first of a name before (Okane-san 2's to Okane-san): now to the one just hired.
A stall's Staff tab: "Working here n/room" (Details, Take off), "Your other sellers" with where each works now
(Details, Work here; greyed when the place is full), and "Hire a seller for this place" (face, name, start level,
skill, price and wage, Details, Hire for here: hired and put to work here at once).

## D525 — The build bar's buttons without their card (13 Dec 2026)
The owner (a screenshot of the build bar): "remove the card background": Place… and Undo / Redo / Discard / Save / Done
stand on the world without their cards.

## D526 — A home's newcomers all move in at once, line up and wave; a home put back, they move out (13 Dec 2026)
The owner: "if the home has 3 places, 3 citizens move in instantly, line up and say hi; when the home is put back, the
citizens move out; several homes: the camera zooms one by one, the citizens moving in house by house". Rules:
`welcome_home` {home, profiles}: as many as the new home holds (and the town has room for) move in together, once per
home (`welcomed`); when the town's homes hold fewer than live there (a home stored, sold or removed: _sync_lots), the
last to come move out (`moved_out`: "Haru moved out: their home is gone."). Client: on Done, each new home in turn: its
newcomers in a row before its front (the model's own facing), facing the player, waving together, the camera close
("Haru, Midori-sensei, Nao moved into town!"), then in through the door one after another. Test test_sits_on.gd.

## D527 — Day staff by day, night spirits by night (13 Dec 2026)
The owner: "the human staff work only by day; at night the spirit helpers, for the farm and the market both; draw the
spirit roles and their special skills"; chose: paid in coins like the day staff, the eight proposed.
- StaffData.shift: "day" (5:00–19:00 on the game's clock), "night" (19:00–5:00) or "all" (the tsukumogami).
  GameState.on_shift; sellers_at(store) counts those on their shift (`all` for every one put there); off-shift staff do
  no rounds; skills work only on shift; their characters show by day, by night, or always.
- The night spirits (tools/data/staff_data.py, the cast's yokai, their own models and portraits): sellers Kitsune-san
  (Fox-fire: night customers give 20% more), Tanuki (Shrewd trader: sales 10% more), Bakeneko (Cat's eyes: serves 20%
  faster), Zashiki-warashi (House luck: rare customers 15% more often); farm helpers Kappa (Loves water: crops 20%
  sooner), Kodama (Trees listen: fruit 20% sooner), Ao-oni (Gentle at night: animals 20% sooner), Aka-oni (Strong arms:
  one more from each gathering). Paid like the day staff; start levels by their price among the day staff's.
- A place holds its sellers per shift (so many by day, so many spirits by night). The Staff window has a "Night
  spirits" tab (and Hired lists them); the day tabs say the spirits take over at night; a stall's Staff tab counts
  "by day n/room · by night n/room" and offers the spirits to hire for the night. Chōchin (the night order taker) is
  in the staff generator now (it had been dropped by it). Test test_staff_skills.gd.
Fixes after looking (13 Dec): the build bar's cards came back (UiPanel styles itself in its _ready, after the bar was
built): they are cleared once each panel is ready; in the job card after hiring the favourite's star was drawn huge:
18 px. Seen in pictures: the job card (win_job_pick.png), the bar without cards (win_build_bar.png), and a stall's
day seller by day and its night spirit by night (tools/smoke/night_staff_shot.gd: shift_day.png, shift_night.png).

## D528 — A built place's upgrade bubble shows its name; tests don't hang on the game's hour (13 Dec 2026)
The owner (a screenshot: "P 229 2"): a place built in the market has its uid for an id, and the upgrade bubble printed
it, capitalised, and its level: now its own name or its kind ("Dango café · Lv2"). Tests: GameState.shifts_on (set off
by the test runner) keeps every staff member at work whatever the hour, so no test depends on the game's clock (three
failed at night after D527); the shift test switches them on and checks a day seller and a night spirit.

## D529 — The attraction stalls sell goods made on the farm (13 Dec 2026)
The owner ("this stall does not sell anything: why do customers come, buy and pay?"; chose "give them goods to sell"):
the nine attraction stalls are shops now (data/town: kind SHOP, their family): Umbrella shop (paper umbrella, bull's-
eye umbrella), Charm shop (omamori, ema), Fortune booth (omikuji, daruma), Mask stall (fox mask, hyottoko mask),
Goldfish scooping (goldfish bowl, wind chime), Lantern shop (paper lantern, andon lamp), Pottery stall (tea cup, rice
bowl), Sake shop (sake, umeshu), Fans and kites (uchiwa, kite). 18 goods (tools/data/economy_data.py) made at the craft
table, the charcoal kiln (pottery, the iron wind chime) and the pickle house (sake, umeshu), from the farm's own
materials, each worth more than what goes in (the economy test); full art (tools/blender/item_icons_real.py) and line
icons. The attraction task (D520) counts the shrines, the bathhouse, the inn, the pavilion, ponds… now. Note: the item
and town generators had drifted from hand edits; only the new goods and the nine stalls were written (the rest kept).

## D530 — Customers buy only where things are sold; the umbrella shop and rain; the tsukumo are the night staff; one seller by day and one by night (13 Dec 2026)
The owner: "all stalls, stores, restaurants need goods; the umbrella shop draws more customers when it rains or snows,
and they use it right away; customers go to homes, the ryokan… and pay: they buy only at stalls, stores, restaurants;
the night helpers are the tsukumo, not the night customers: Sellers and Farm helpers each with a day and a night
section, no Tsukumo or Night spirits tabs; a stall's Staff section shows only its staff (one by day, one by night) and
under it the helpers; another of a shift replaces the one there, an empty shift is added to".
- Visits: a customer chooses only a place that sells (a menu: stalls, stores, restaurants); never a home, the inn, the
  bathhouse or a service (MarketVisitors._choose_store / _visit_store). The izakaya sells the farm's sake and umeshu.
- Umbrellas: in rain or snow the umbrella shop draws three times the people; a buyer opens a paper umbrella over their
  head at once (and, sheltered, may sit out in the rain).
- Night staff (tools/data/staff_data.py): the nine tsukumo, shift "night", as sellers (Tōrō Lantern glow, Chōchin
  Calls them in, Kyūsu Quick pour, Ohitsu Full measure) or farm helpers (Jōro Loves water, Hōki Trees listen, Tawara
  Gentle at night, Kago Strong arms, Geta Night owl: two jobs a trip); no fixed jobs (the storehouse and atmosphere
  jobs are gone); the D527 yokai staff removed (any hired leave the save). The night shift takes the night customers'
  orders. "gather" is a helper job again (Iwao, Kago). Chōchin uses the paper-lantern spirit's model and portrait (it
  borrowed Tōrō's).
- Staff window: Hired, Sellers, Farm helpers; each kind with a By day / By night switch over its list; Hired in four
  sections.
- A place holds one seller by day and one by night: assigning another of a shift replaces the one there (who is left
  without a job), an empty shift is filled; never refused. The stall's Staff tab: its day and night places (or "nobody:
  the place serves by itself"), then every seller (Work here / Replace), then sellers to hire for here.
Tests updated to these rules (takers, the per-shift place, the tsukumo jobs).

## D531 — The goods stores make their goods like restaurants; a craft table on every farm; goods used at once; staff faces; the night tsukumo float, 2.5x (13 Dec 2026)
The owner: "stores like the umbrella shop are like restaurants: given ingredients, not made at the farm (too much work
for the craft table, which crafts only materials); check the other stores; the craft table on the farm by default;
after buying, customers use it right away, in many colours; the staff details show their avatar; the night helpers
float and move; 2.5x bigger".
- The 18 goods (D529) are made at their own stall as they are bought (recipes with `stall`: umbrella, charm_shop,
  fortune, masks, goldfish, lantern_shop, pottery, sake, fans_kites); their shelves hold the farm's materials (bamboo,
  dyed cloth, rope, wood, dye, clay, candles, rice, ume…). The izakaya makes sake and umeshu too. The craft table, the
  kiln and the pickle house no longer make them. (The other stores sell the farm's own goods.)
- Every farm has a craft table: a save without one gets it at (-31, 24), by the row of workshops.
- A buyer at one of these stalls uses it at once: an umbrella opened over their head (ten colours, some a bull's-eye
  ring), a mask on the side of the head, a fan waved by the face, the rest carried in the hand (a lantern lit by night):
  one of the stall's own goods.
- The staff Details card shows their portrait (InfoCard.picture).
- The night's tsukumo float 35 cm up and bob, and are 2.5x their size, on the farm and at the counters.
Probe tools/smoke/night_helper_shot.gd (night_helper.png). Not yet seen in a picture: a customer using what they bought.

## D532 — Goods always as tiles; a stall's Staff tab lists only free sellers (13 Dec 2026)
The owner (a screenshot of mixed rows: "Bamboo" under its picture, "Woollen cloth" beside its own): D505's guard made
names over 8 letters into a picture-and-label; now a good's name or a count is always a tile, only a sentence ("Best
seller: Daikon (13)") sits beside the picture. "In a stall's Staff section, don't show staff already working at another
place": the list is "Your sellers free to work" (no job now). A goods stall's note says "Load the materials: each one is
made when a customer buys it" (not "dish").

## D533 — The held umbrella: a detailed wagasa in twelve colour pairs (13 Dec 2026)
The owner: "the NPC holds the umbrella; it looks too simple: detailed, like an old Japanese umbrella, many colours".
tools/blender/decor_objects.py held_wagasa_a: 30 split-bamboo ribs over paper panels sagging a little between them, a
band ring, the lacquered top cap with its paper wrap and cord ring, the spokes from the runner, a bamboo shaft with
nodes, a rattan-bound grip. In the game (MarketVisitors._held_umbrella) it is held in the right hand, tilted back over
the head, its paper and band recoloured (before the toon materials) in one of twelve pairs. Shot umbrellas.png.

## D534 — Nothing is bought where nothing can be made or sold; what is bought is used after the sale (13 Dec 2026)
The owner: "the umbrella shop hasn't enough ingredients for an umbrella, yet a customer buys one and uses it, and the
progress bar shows; check the other places". A place is sellable (MarketVisitors.sellable) when a stall that makes its
goods (a restaurant, the umbrella shop…) has enough for at least one, any other its shelf not empty: customers choose
only those, a line at one that can no longer sell walks away, and the sale bar (shown while people wait) never runs for
nothing. What is bought is used (the umbrella, the mask…) only once the rules accepted the sale (rule 7).

## D535 — The umbrella redrawn; in rain or snow 40% come with their own, some go and buy one (13 Dec 2026)
The owner (a screenshot of sticks poking through the canopy): "redraw it carefully". The ribs were rods turned by a
wrong angle, so they stuck out above the paper: each rib and spoke is now a rod laid exactly between its two points
(the cap to the rim, the runner to the rib), nothing past the rim (preview wagasa_preview.png). "In rain or snow, 40%
of the customers have an umbrella, some stay without, others go and buy one and use it": in rain or snow a customer
comes with their own open umbrella 40% of the time (MarketVisitors.RAIN_OWN_UMBRELLA); of the rest, half
(RAIN_BUY_UMBRELLA) go first to the umbrella shop, if it can make one, and open the one they buy; the others stay without.

## D536 — Only food places are eaten at; the exact dish or good in hand (13 Dec 2026)
The owner: "after buying an umbrella, customers start eating and drinking: only for places selling food and drink; and
they hold the exact food or drink they bought". Since D531 the goods stalls make their goods, so they counted as food
stalls. TownBuildingData.take_away (true for the nine goods stalls, tools/data/town_buildings.py TAKE_AWAY): their buyers
never sit to eat; they use the very good sold. A food stall's buyer holds the picture of the very dish the sale went
through for; a restaurant's diner gets a dish the kitchen can make as they sit, holds it, and pays for that one first.

## D537 — Developer settings: the weather, the hour and the speed of time (13 Dec 2026)
The owner: "a dev-only setting where I can set the weather and the time to test in the game". In Settings, under
Developer (debug builds only, not translated, never saved): Weather (Real, Clear, Cloudy, Rain, Heavy rain, Snow,
Heavy snow, Petals, Leaves: Weather.dev_kind, which Weather.draw returns, so rain on the places, umbrellas, demand, sound
and temperature all follow at once), Hour (00:00 … 21:00, Real: GameClock.dev_offset_minutes; time runs on from there;
the UTC timers of crops and workshops untouched) and Time speed (×1, ×10, ×60, ×300, the hour kept). Probe
tools/smoke/dev_weather_shot.gd.

## D538 — The night tsukumo really 2.5x, and moving like spirits (13 Dec 2026)
The owner: "I said x2.5: they are too small; more animation when helping, moving left and right, since they don't have
hands like humans; free to decide the rig". D531's 2.5x was set on the node, which MarketCharacter._ready resets to the
world scale: now the model itself (model_scale), the shadow and the name tag raised to match. MarketCharacter.spirit_motion
(the night staff on the farm and at the counters): at work they rock side to side with a hop on each swing; moving, a
waddle leaning forward with little hops; standing, a slow sway; eased between, over the float and bob.

## D539 — Helpers leave unbought paddies alone; every helper starts at level 1 (13 Dec 2026)
The owner: "helpers plant and harvest in the rice paddies not bought yet": the crop keeper's and the order keeper's
plot checks covered only fields; GamePlay._plot_locked covers paddies too (MarketRules.paddy_open), and a helper's plant
request carries the paddy's number (_plant_payload), so the rules refuse an unbought paddy as they do the player's.
"Make all helpers start at lvl 1: the special skill is enough for the price difference": every StaffData.start_level
is 1 (tools/data/staff_data.py; D500's price ranks dropped); the hire card no longer shows a starting level.

## D540 — Every shop its signature on top at every level; the walled shops half open (13 Dec 2026)
The owner: "all stalls, stores and restaurants have their special iconic icon on top on every level"; "redraw the stores
and stalls that are too closed: half open like the vegetable and sweets stalls, so the player can see inside and it
doesn't look just like a home". tools/blender/shop_dress.py, a pass every market shop's builder (open_shops,
stall_levels, town_objects, world_objects) runs before export:
- open_up: the side walls cut down to a low wall with a rail over their front 85% (a corner panel stays), a post where
  they meet; the front's closers (shoji doors, kōshi lattice, skirt boards, the lit panels behind them) taken away; a
  lit back wall of shelves with jars and boxes where there was none. The back wall stays, like the vegetable shop's.
- roof_icon: each type's own signature standing on the ridge (measured by rays cast down), leant toward the street,
  bigger each level (0.85, 1.0, 1.15, 1.25): fox mask, vase, sake barrel, nigiri, yakitori, oden, taiyaki, goldfish,
  flower, omikuji box, omamori, paper lantern, red izakaya lantern, tofu, daikon, dango, tea bowl, octopus, kite,
  lacquered chest (the imported goods' warehouse). Levels already carrying one (the radish, dango, tea bowl, octopus,
  big kite, taiyaki sign, the giant fox gate; the fish, umbrellas and noodle bowl on every level) keep their own.
- In the game a model with a RoofIcon gets no signboard over it as well (PlaceBase._place_scene).
64 models rebuilt (the generators reproduced the old ones exactly before the pass). Probe tools/smoke/shops_shot.gd.

## D541 — The owner's ambience: a bed per area and time, one-shots, weather, spirit giggles (13 Dec 2026)
The owner's sound list (prompts for a sound-effect tool and a voice tool, which the owner runs) and their choice "you
generate, I wire in". GameAudio._ambience plays, by name (assets/audio/ambience/README.md lists every file):
<area>/<area>_day_bed.ogg and _night_bed.ogg (farm, market, woods for the forest, mountain; day 5–19), any
<area>/day_*.ogg or night_*.ogg as one-shots every 7–18 s (-5 to -12 dB, pitch a little varied: adding one needs no
code), weather/rain.ogg in rain and weather/wind.ogg in heavy snow over the bed, weather/thunder.ogg now and then in
heavy rain, and voice/spirit/giggle.ogg and hum.ogg from a night spirit customer at the market now and then. An area
without its bed keeps the old loops (D231, D516). Audio.play_ambient_path crossfades a bed by file. Market lines from
the voice tool replace voice/<set>/<line>.ogg. Probe tools/smoke/ambience_probe.gd (stand-ins in the test copy).

## D542 — The music restyled after the owner's shamisen-ambient reference (13 Dec 2026)
The owner chose "restyle the music like it" (a shamisen-with-ambient-melodies track, kept local in art_source/ref/music/,
ignored by git: someone else's music, never in the repo or the game). Measured (tools: numpy on the decoded audio):
about 72 bpm, D minor pentatonic (min'yō), warm (spectral centroid ~660 Hz), ~2 notes a second, a full low end.
tools/audio/generate_music.py: a shamisen lead with slides (suri) and a soft dotted-eighth echo, sparse phrases, warm
breathing pads and a sub-bass, soft koto plucks, a bigger room, the highs rolled off; the day tracks in the min'yō
scale at 72 bpm (the market by day 90 bpm with soft taiko, D234), the nights still in the bright yo (D233: cute).
After: centroid 585–736 Hz, low end 0.19–0.29 (reference 0.21), 1.2–1.7 notes a second. Our own melodies, nothing
taken from the reference.

## D543 — The market by day remade close to the owner's reference, measured feature by feature (13 Dec 2026)
The owner: "I don't like the music, not close to the one I sent at all; let's work together one by one, first the
market". A deeper analysis of the reference showed D542 was wrong in kind: not sparse pads but a busy plucked shamisen
(~0.14 s notes, whole steps and thirds, F4–D6 around D5) over warm keys and bass, chords moving in D minor (Dm, C, F,
G, Bb, A major), no kick but an eighth-note pulse in the highs, 72 bpm. generate_music.py compose_market (MARKET_REF):
shamisen2 (a bachi attack, grace-note ornaments), electric-piano chords and a warm pad, a plucked bass on root and
fifth, a soft shaker on the eighths, 2-bar calls and answers over 8-bar progressions, the top rolled off at 5.2 kHz.
Measured against the reference: energy by band 3/22/25/32/17% (ref 4/19/25/38/11%), melody 67–84 around D5 (ref
65–86, D5), steps 2:33% 3:19% 5:15% (ref 40/19/13%), the same pitch set, the same loudness. Only market_day for now; the
morning and night follow once the owner likes this one.

## D544–D553 — The sound of the game, worked through with the owner one step at a time (13–14 Dec 2026)
- Voices (D544–D551): the owner's twelve market lines in Japanese (いらっしゃいませー！, こんにちはー！, おはようございまーす！,
  ありがとうございまーす！, ありがとー！, おいしーい！, これくださーい！, また来てねー！, いってらっしゃーい！, さようならー！, どうぞー！,
  かわいいー！), the long endings in the text. Tried and dropped on the owner's word: pitch-shifted and stretched voices
  ("weird"), sing-song pitch commands. Kept (D551): the young girl and young boy as the voices are (macOS Flo and
  Reed, rate 195), evened out (-17 LUFS). PLACEHOLDERS (macOS voices are not licensed for a sold game): the owner's
  voice tool replaces voice/young_girl/<line>.ogg.
- Music (D545–D547 tried, D548 and D552 decided): the owner's own Suno tracks (local art_source/ref/music/, ignored);
  "Rural Morning" (assets/audio/music/rural_morning.ogg, ends trimmed, faded in and out) plays for the whole game, day
  and night, never restarted. Before release: confirm the Suno plan grants commercial use. The synthesized market
  tracks (compose_market, compose_market2) stay in the tool, unused.
- The market (D546, D552): no crowd murmur; only the young girl's voice, a random line every 4–9 s by day, from no
  one in particular (GameAudio._background_line, -7 to -3 dB), never over another; no character speaks there (say()).
- The night (D552): no insect loop; a cricket or a frog now and then (3–10 s apart, -12 to -5 dB) from
  assets/audio/sfx/night/ (generate_music.py night: three crickets, three frogs), on every place.
- The effects (D553): Rural Morning is C major (C D E G A): the coin on E and G, the harvest pon on C, the upgrade's koto
  run C–D–E–G–A and its bell on C, the fanfare's flute G–A–C, the bell, click and rin on G, the legendary gong on C.

## D554 — Chōchin at 1x (14 Dec 2026)
The owner: "reduce Chōchin to x1: it is big already". StaffData.size (0: the shift's size, the night's tsukumo 2.5x;
FarmLife.size_of): Chōchin's is 1.0 (data/staff/h09_chochin.tres, tools/data/staff_data.py); its shadow and name tag
follow. The other night helpers stay 2.5x.

## D555 — Resident cards: one heart with the count, no gap (14 Dec 2026)
The owner (a screenshot of a home's resident cards: "fix this UI"): the hearts were ten tiny ♡ characters far under the
name. GamePlay._hearts_on_card: a heart picture with "4/10" right under the name (its empty second line removed), the
wish or likes under it, up to two lines. Probe windows_shot --only=home.

## D556 — The settings fit the screen; the young girl's voice higher, held, clear and slower (14 Dec 2026)
The owner's screenshot: the settings ran off the screen (D537's developer rows). TitleOverlay: the panel centred
(offset_bottom), the settings in a scroll list never taller than the screen less SETTINGS_SPARE. "A young girl about
18, a high tone, talking like hellooooo, thank youuuuu"; "clarity"; "slower": the young girl's voice its own pitch a
little raised ([[pbas 57]]), every line's last vowel held by the voice itself (ーーー), at rate 160, no other effects.

## D557 — A dev account on the title (debug builds only) (14 Dec 2026)
The owner: "an option on entering the game, a dev account, only in dev, above Continue, with full farm factories, animal
pens, every stall/store/restaurant, everything, full staff and helpers, +99999 coins and night coins". TitleOverlay
(OS.is_debug_build()): "Dev account" and "Fresh" above Continue. It plays from its own folder (user://dev_saves/, the
player's game never touched; back to the title returns to it). The first time (or Fresh), DevAccount.run builds it through
the game's own requests: level 12 (the highest anything opens at), every water open, all farm buildings and pens
(build_farm: their first animals), all farm land and paddies, all market land plots, one of every stall, store and
restaurant placed round the market's paths (28), one of every staff type hired (22) and given a job (sellers one by day
and one by night per shop, helpers round the farm's jobs), 60 of every item, 99999 coins and night coins, the story's
scenes marked seen; saved, then the game reloads on it. Probe tools/smoke/dev_account_probe.gd (test copy).

## D558 — The owner's voice clips are the market's background (14 Dec 2026)
The owner: "I put voices in voice/ref: use them randomly". The 25 clips (ttsMP3.com) made assets/audio/voice/market/
line_01..25.ogg (silence trimmed, -17 LUFS); one at random every 4–9 s in the market by day, never over another voice
(GameAudio._background_clip); the generated young girl only while there are none. voice/ref/ keeps the originals (a
.gdignore: not imported). Before release: check ttsMP3.com's terms for a sold game.

## D559 — The game's own picker of cards instead of system dropdowns (14 Dec 2026)
The owner (a screenshot of the job dropdown: "make a selector for the game and use it instead, like a list of item
cards"). CardPicker (src/ui/game/card_picker.gd): CardPicker.button() is the field (the chosen one's picture and name,
▾); pressed, a sheet of cards four to a row (picture and name, the chosen one lit gold), scrolling inside the screen,
with a ✕ and a click outside to close; a card chosen closes it. Used for the jobs (Staff list and a helper's details:
each shop's own picture, the farm jobs' tools: GamePlay._job_cards) and in Settings (language, graphics). Also fixed:
D557 had reset the save folder for probes too; it now returns to the player's folder only when leaving the dev account.
Probe windows_shot --only=job_picker.

## D560 — The dev account spread out; two reload bugs fixed (14 Dec 2026)
The owner: "the dev account errors on entering: all the stalls together in one place, the same on the farm". DevAccount:
the farm buildings set out 10 m apart over the east and south meadows (bought first), then the base land's edges,
never on water (FarmLandRules.AREAS; their positions in the farm's edits); the market's shops each at least 5 cells from
any other, a path laid to the road when there is none yet (place_piece's route). All 28 placed.
Found on the way, for every player: (1) DetailCull.watch held the place in a lambda on the tree's node_added: after a
reload (New game, the dev account) every new node raised "Lambda capture was freed"; it holds a WeakRef now and lets go
of itself. (2) story_seen came back from JSON as 1.0, so story_seen.has(1) missed it and a chapter's opening scene
played again after every load; loaded as whole numbers now.

## D561 — No more "Lambda capture was freed" or freed-object errors (14 Dec 2026)
The owner's log: "Lambda capture at index 0 was freed" and "_build_decks_in: Trying to cast a freed object". Causes:
SceneTree timers (63 of them) and the window's size_changed held lambdas over nodes that could be freed before they
fired (a customer who left; the whole game after a reload); the deck build, waiting between frames while loading, met
parts freed meanwhile. Later.after(owner, seconds) (src/core/utils/later.gd): a Timer that is the owner's child, freed
with it, so it never fires into nothing; every create_timer lambda uses it (GamePlay itself, or the character or bowl
it touches). Places listens to size_changed with a method (dropped when it is freed). _build_decks_in stops when its
place has left the tree and skips a freed part. Checked: a test play and the dev account's build and reload, clean.

## D562 — The staff's rounds stop when the game is reloaded (14 Dec 2026)
The owner's log: "_staff_work: Parameter data.tree is null … process_frame on a null instance". The staff's and
helpers' rounds wait a frame between turns; after a reload (to the title, New game, the dev account) the old GamePlay
resumed outside the tree. _staff_work and _helper_turn check is_inside_tree() before and after each wait (and the farm
still being there) and stop. Checked: tests, a test play and the dev account's reload, clean.

## D563 — The job picker no longer touches a field that was rebuilt (14 Dec 2026)
The owner's log ("Lambda capture at index 3 was freed … card_picker.gd:29 get_meta on null", the helper's job picker):
choosing a job refreshes the window, which rebuilds the row and frees the field the picker held. CardPicker.button holds
its field by a WeakRef: the choice is made first, the field updated only if it is still there; a press on a field no
longer in the tree does nothing. Probe tools/smoke/picker_probe.gd (a job chosen twice, the window refreshed): clean.

## D564 — Market buildings fit their footprint at every level; the dev account's shops at their top level (14 Dec 2026)
The owner: "after an upgrade the stalls, stores, shops and restaurants become much bigger than the footprint". Measured:
on a 4 m stall footprint the lv3 models are 4.4–5 m and the vegetable, sweets and tea shops 6–7 m at lv3–4; on 6 m
stores lv3 6.2–7.4 m. PlaceBase._fit_to_footprint (every market building, every level, upgrades too): its widest side
at most 75% / 90% / 100% of the footprint's narrower side at lv1 / lv2 / lv3+, so an upgrade still grows and never
spills over. The dev account raises every shop to its top level (DevAccount._upgrade_shops).
Still to do (the owner: "half open"): the two-storey townhouse designs (izakaya, noodle, dango lv2–3; vegetable, sweets,
tea lv3–4) still read as homes; they need a redesign as open one-storey shops.

## D565 — The townhouse shops made one-storey open shops (14 Dec 2026)
The owner: "half open" (D564's to-do): the izakaya (lv2, lv3), the dango shop (lv3) and the noodle shop (lv3) were
machiya with a closed upper floor and read as homes. shop_dress.one_storey (before open_up and the rooftop signature):
the upper floor, its balcony and the pent roof taken away, everything above lowered by its height, so the main roof sits
on the open ground floor; sign parts in that band (the noodle shop's giant bowl) kept and lowered with it. The open
shops' lv4 (vegetable, sweets, tea) keep their design (their ground floor is the open front already; the pass broke
their roofs). Previews before/after checked.

## D566 — The fit to the footprint survives the upgrade's spring-up (14 Dec 2026)
The owner: "after an upgrade the size is still too big". D564's fit was set, then UpgradeEffect (the building springing
up) ended at scale 1, undoing it; the dev account's shops looked right only because they were upgraded before the
market was built. UpgradeEffect keeps the building's own scale and springs relative to it. Probe
tools/smoke/upgrade_size_probe.gd: a vegetable stall raised live from lv1 to lv4: 4.00 m on its 4 m footprint.

## D568, D569 — Every farm building upgrades with a new look; farm items open their details; Iwao's shop in the hills (14 Dec 2026)
The owner: "a lot of the farm's buildings have no new look when upgraded, many can't even be upgraded; clicking an item
in the farm's windows doesn't show details like the market; the store in the woods and the mountain opens Iwao's tools".
MarketRules.FACTORY_PRICE is built from the farm buildings' data (every workshop at 1.0 unless priced): candles,
charcoal, dye, honey, jam, loom, pickles, soap, the craft table upgrade now (they were refused "bad request").
tools/blender/farm_levels.py: a lv2 and lv3 from each of the 17 single-model buildings (lv2: lantern posts, a flower
planter, crates and sacks, a banner; lv3: and a lantern string, a signboard on the ridge, barrels, stepping stones),
the data's models three each (tools/data/farm_buildings.py too); a pen enlarged takes the next look (expand_pen sets
its level, the game rebuilds it). The factory's recipe rows (the product and each ingredient) and the pen's feed open
their details (_good_link). The shop button in the forest and on the mountain opens Iwao's tool shop. Also: the hover
no longer touches a building freed by an upgrade under the mouse.

## D570 — Free placement on the farm and in the market; five sizes; on or under water (14 Dec 2026)
The owner: "the footprint isn't important any more: the player puts things anywhere they want, even on water, under or
upon it; each object has 3-5 size options; the farm and the market both". MarketGrid.free_placement: anything but the
town's fixed pieces (and paths and tiles, which paint as before) stands anywhere on the map: over others, off owned
land, on any ground or water; a shop still gets a path laid to the road when there is a way. The farm's build mode: anywhere
on the farm (its plots keep their own rules). set_piece_look {uid | key, size, water}: sizes XS–XL (60, 80, 100, 125,
150%), water "top" (afloat) or "under" (on the bed); a market piece keeps them on its entry, a farm thing in the farm's
"looks" (building:<id>, piece:<index>, a tree's key), applied when built (PlaceBase.apply_look; trees on their holder).
The pill over a chosen thing: Size (the card picker of sizes) and, over water, Water. D564/D567's fit to the footprint
retired. The strict grid rules stay (free_placement off) and their tests run with them on. Test test_free_placement;
probe tools/smoke/look_probe.gd (a stall and the cow barn at XL).

## D571 — The soft patch under the whole object, not its footprint (14 Dec 2026)
The owner: "the footprint is gone: show the object's true size, green, red when it can't go there"; then "I like the old
look; not the footprint, the outline of the object's bottom". Footprint keeps the old soft patch; Footprint.object_rect
sizes it to the whole object's base (all its meshes but its sign and ground shade) in both build modes, for the piece
in hand and the chosen one; Footprint.tint colours it (green, red).

## D572 — Build mode keys and hints; drag to move (14 Dec 2026)
The owner: "tell the player R to turn, Shift+R to turn back, which key resizes; selecting then dragging is move mode,
with only Sell and Put back over it, with keys too; the hints while placing too; the farm the same as the market".
Both build modes: R turns (a chosen thing is picked up to turn), Shift+R turns back; + and − step through the sizes (a
new piece in the market is placed at the size chosen in hand); X puts back, Delete or Backspace sells; pressing on the
chosen thing and dragging picks it up (the camera holds still) and letting go sets it down; while a placed piece is
moved, only Sell and Put back show over it. The hint line says the keys when a thing is chosen and while placing.

## D573 — The ground everywhere: things no longer clear the grass (14 Dec 2026)
The owner (a moved farmhouse left a bare patch; a stall's edge "isolated"): "the ground appears in every empty space,
the object is just on top". PlaceBase.objects_clear_grass off: standing things leave the grass, on the farm and in the
market (only paths and ground tiles replace it); a thing set down on the farm gathers the snow's shelter and the decks
again (decks_changed). Probe tools/smoke/build_keys_probe.gd.

## D574 — Hana's sticky feet: the legs follow only the leg bones (14 Dec 2026)
The owner: "fix the rig of Hana's legs: the feet are sticky". Measured: the chest bone held 29% of her feet, 41% of her
shins and 60% of her thighs, the root a few per cent more: the hair-locks step (hair hanging over the chest follows the
chest, found by colour) took her dark legs and shoes for hair, and the root (on the ground, never moving) kept old
weights; mid-stride her shoes smeared toward each other. tools/blender/rerig_character.py: hair locks only above the
top of the legs; the root deforms nothing; every bone's old weights cleared before the bone heat. Re-rigged
(backup in art_source/characters/c01_hana/work/): the feet, shins and thighs now follow only their own leg bones;
mid-stride her shoes step whole (docs/screenshots/hana_walk_before_after.png, local).
A scan found 27 more of the cast with some leg weight on the chest, root, spine or head (6–57%): not re-rigged yet.

## D575 — Build mode without the lag; nobody in the way (14 Dec 2026)
The owner: "every action with an object in build mode is so laggy; why are the NPCs still there in build mode?".
Measured (tools/smoke/build_action_probe.gd, -- --keep-speed): frames cost the same in build mode as in play (~25 ms);
the lag was each action: the first one after loading built the rules' market grid from the land (0.74 s, once: now
during the loading screen), and every change rebuilt the walkable decks at once (145,000 triangles, 0.3–0.5 s): each
deck mesh's cells are cached while it stays put, and after a change the old map serves while a new one is built over
the next frames (PlaceBase._rebuild_decks_later). Set down 0.81 s → ~50 ms. MarketCharacter.hidden_for_build: every
character hidden while either build mode is on (they go on with their day unseen).

## D576 — Free movement, under the water by default, a thin line round the base (14 Dec 2026)
The owner: "moving still counts the footprint: free" (chosen: follow the mouse exactly); "remove the floating on water:
under the water by default"; for the patch under an object: "a thin line round its base". Market pieces keep their
cell and how far from its middle they were set down (ox, oz, at most 3 m: MarketRules._keep_offset), drawn there; the
ghost follows the mouse exactly. The farm's placing steps 1 cm. Over water a thing rests on the bed unless the Water
button sets it afloat (market and farm). Footprint: a thin line (a shader, the same width however big) tracing the whole
object's base, green or red, no fill.

## D577 — The old soft patch, under what touches the ground; 27 more of the cast re-rigged (14 Dec 2026)
The owner: "I don't like the new green square; use the old one; why is it larger than what touches the ground?" (a
tree's patch spread under its whole crown). Footprint: the old soft patch again, sized by object_rect to the object's
points within 0.5 m of its base (from the meshes' own vertices, as models are merged: a tree's trunk, a house's walls,
not a crown or eaves), worked out once in the object's own space, then turned and moved with it.
"Re-rig the other 27": the re-rig tool of D574 run on the 27 the scan found (each backed up in its work folder): their
legs' share on the chest, root, spine or head fell from 6–57% to 0–4%; four keep some (kitsune lady 31%, ferryman 27%,
nekomata 11%, Iwao 8%): their feet follow only the leg bones, the rest is long robes, hems and hanging sleeves on the
spine, as it should. Before/after walking renders: docs/screenshots/rerig_walk_0..2.png (local).

## D578 — Walking as the hero, third person (14 Dec 2026)
The owner: "the player can become a character in third person and walk on the map". Changes the GDD's "no walking
avatar" (CLAUDE.md updated); still no customization. Chosen: a new fixed hero (the grandchild who took on grandmother's
farm: docs/cast.md p00_hero, its Tripo prompt), a Walk button (Toolkit, and V) switching from the usual overhead camera,
walking and exploring first (interactions later), WASD and the mouse. WalkMode (src/features/walk/walk_mode.gd): the hero
appears where the camera looks; a camera follows behind; WASD walks relative to the view, Shift runs, the right mouse
button turns the view, the wheel zooms; V or Esc back to the usual view (the view comes back over the hero); the hero
walks on the ground, bridges and piers (walk_height), never into deep water or through a building or a stall (their
ground outlines, Footprint.object_rect), sliding along walls; switching places or opening build mode ends it.
data/player/hero.tres: Ren's model as a stand-in until the hero's own is made. Probe tools/smoke/walk_probe.gd.
Not yet: the camera kept clear of things between it and the hero; interactions while walking.

## D579 — The hero is Hana; E uses what is in front; the camera keeps clear (14 Dec 2026)
The owner: "use a character we have, don't make a new one". The walking hero is Hana (c01_hana, the cast standard);
her own character (a customer or a resident) is hidden while you walk as her (never two of her); docs/cast.md's p00
prompt replaced by that note; data/player/hero.tres removed. E uses what is 1.6 m in front of her as a click there
would (a stall opened its window in the probe). The camera comes in front of the nearest building or piece between it
and her (the game's mesh ray test on what stands near, ten times a second). Probe tools/smoke/walk_probe.gd.

## D580 — Walking never starts in the water, and she can always walk out (14 Dec 2026)
The owner (Hana waist-deep in the lake): "I'm under water and can't walk out". Walking started where the camera
looked (the lake), and a step was allowed only onto ground she may stand on, so from too deep every step was refused.
WalkMode: she appears on the nearest dry ground to where the camera looks (rings outward); in water too deep, any step
that takes her shallower is allowed (never into a building); wading at most 12 cm (was 25: knee-deep at the game's
scale). Probe tools/smoke/walk_water_probe.gd: the camera over 1 m of water, she started on the shore; from deep water a
step toward the shore is allowed, one further out refused.

## D581 — Build mode: a left drag pans the view again (14 Dec 2026)
The owner: "in build mode I can't use left click to move the screen". The market builder took every left press (a press
chose), so the camera never saw a drag; on the farm, a chosen tree counted any press on bare ground as a press on it.
Now, with nothing in hand, the market builder leaves the press to the camera and chooses only on a click (press and
release within 6 px); a tree is pressed only within 1.5 m of its trunk. Probe tools/smoke/build_pan_probe.gd: a drag
panned 5.7 m in the market's build mode (was 0), 5.2 m on the farm, 5.2 m with a tree chosen (was 0.3).

## D582 — Free placement only on land you have bought (14 Dec 2026)
The owner: "the player can put objects anywhere they want, on condition they have bought that land". D570's free
placement now asks that a piece's middle stands on land the player owns: in the market an owned plot (MarketGrid.check,
outside_land, "Not your land yet"); on the farm the base land or a bought meadow (FarmLandRules.on_farm_land: build
mode's preview, and the rules for a farm building, planting and moving a tree). Over the open water a bridge, a boat and
a floating decoration still need no land (the water is no one's; D509). Tests in test_free_placement.gd.

## D583 — Chapter tasks, the level-up card, the bamboo grove (14 Dec 2026)
The owner: (1) "remove this type of task" (Raise the town's atmosphere): c5_atmosphere and c8_atmosphere removed;
(2) "Upgrade 5 times" becomes "Upgrade the vegetable stall to its top level" (c7_upgrade, kind stall_level, counted from
the game's state: GameState.top_level_of); (3) "when a level unlocks hiring a seller or a farm helper, tell them to hire
one; the special unlock first, the items after": the level-up card shows the staff first with "Hire one now" (opens the
staff window, the sellers' tab for a seller), then the items; (4) "the bamboo grove can also give bamboo": TreeData
also/also_count; the grove gives 4 shoots and 2 bamboo each picking (rules, pops, info). Probe tools/smoke/d583_probe.gd.

## D584 — Hired staff: Farm / Market tabs, All / By day / By night (14 Dec 2026)
The owner: "in the staff window's Hired section, tabs on top for farm and market, each with day, night and all". Hired
shows the farm's helpers or the market's sellers (the Farm / Market buttons), filtered All, By day or By night.

## D585 — The night's sellers at their own size; the small ones 2x (14 Dec 2026)
The owner: "reduce every night seller to its original size; only the ones too small get x2". The night's 2.5x is no
longer theirs: Chōchin 1x (0.7 m); Kyūsu (0.45 m), the rice tub (0.5 m) and the lantern (0.55 m) would stand smaller
than it, so 2x (StaffData.size, tools/data/staff_data.py). The night's farm helpers keep 2.5x.

## D586 — The story's ending plays once; the level-up card fits the screen (14 Dec 2026)
The owner: "why does it keep showing on Continue?" (Kuroda's last lines). After the last chapter's ending the game marks
the story over (-1 in story_seen), but the check that plays a chapter's ending never looked at it, so every load played
it again. Now it does, and with the story over the empty chapter card is hidden. "The level card overflows the screen":
its staff and items scroll in a box that leaves the title and Got it on screen (checked at 1024x576).

## D587 — No buttons on a dragged piece; the Hired filters under Farm / Market (14 Dec 2026)
The owner: "when dragging an object in build mode, don't show Sell, Put back or ✕: those only when it is selected". A
piece being dragged (market and farm) shows no pill and no ✕; picked up with Move (not dragged) it keeps Sell and Put
back. "These three (All / By day / By night) under Farm and Market, not beside them": a second row, the chosen button lit
in both rows.

## D588 — No stray coins on windows; a stall's sellers to hire split by day and night (14 Dec 2026)
The owner's pictures ("still a UI problem"): big gold coins sat beside prices and over the order bubble. A price given
to Icons.amount with the coin id became an item tile (a big coin) beside text that already holds the coin mark: money is
never a tile now, and when the mark is in the text no second picture is added. The coins flying to the counter after a
sale passed over an open bubble: they fly under it now. "This list should split in two, day and night": a stall's Staff
tab lists "Hire for the day (5 am to 7 pm)", then "Hire for the night (7 pm to 5 am)", cheapest first in each.

## D589 — Sales in coins with tips apart; no tip notifications; bigger order goods; the day-over card (14 Dec 2026)
The owner: "spirit customers pay coins, but it shows the wrong currency; show coins, and coins and tips when there is a
tip; remove the 'customer left a tip' notification". The sales log kept night sales as tips (from before D250): each sale
now logs its coins ("paid") and its tip ("tip"); the Sales tab and the day's report count coins and tips apart, a row
"+n銭  +n心付". Tips and kokorozuke gifts show only as a pop over the customer. "The icon is too small": an order
bubble's goods at 44 (ActionBubble.amounts size). "No space between the content and the scroll bar": a 16 px gap in
every catalogue window. "Make it a modal" (Day N is over…): DayOverCard: earned, sold, wages, See the report, Got it.

## D590 — Every window one size, everything inside it (14 Dec 2026)
The owner: "make sure every kind of window has the same size, everything fitting inside, no sideways scroll,
professional". CatalogWindow (stalls, staff, storehouse, shops, orders, town, books, temple, craft table, build shops…)
is now always 900 x 488 of the interface's 960 x 540 (less on a smaller screen), whatever it holds: the list fills
what the title, the tabs and the header leave and scrolls up and down only; a long tab strip scrolls inside itself; card
grids take as many columns as the width holds, centred. A stall's ingredient rows: the counts beside the good. Checked
on 23 windows (tools/smoke/windows_shot.gd prints each sheet's size): all 900 x 488. Small cards (an item's info, the
level-up and day-over cards, the story book) keep their own sizes.

## D591 — Customers hold what they bought in one hand (14 Dec 2026)
The owner: "a one-hand holding pose for customers who have hands: they hold an umbrella, food or a drink while sitting,
standing and walking". HandHold (src/world/characters/hand_hold.gd), a SkeletonModifier3D on the character's skeleton:
over whatever action plays, the right arm turns to hold before the chest (the forearm up for an umbrella), blended in
and out; the thing rides on the right hand (BoneAttachment3D), kept upright and at its size in the world.
MarketCharacter.hold_item(container, thing, …) moves it there when the character has an arm and a hand (else it stays
by the body as before); the hand lets go when the container goes. Used for a bought or brought umbrella, a carried
good, and the dish or drink while eating. Probe tools/smoke/hold_probe.gd (all three held: Hana, Genzo, Akane).

## D592 — The crowd comes from the town's buildings, at most 48; citizens at most 24 (14 Dec 2026)
The owner: "the customers in town depend on the stalls, stores, restaurants and attractions, each bringing some by its
kind (a home's 2 citizens, 2 customers; a level 1 vegetable stall 3, a level more +1); at most 48 at once; done buying
or eating they go, and others come; citizens at most 24, and building more homes tells the player the citizens are
full". MarketVisitors.max_visitors: each citizen 1, a stall 3, a store 4, a restaurant 4 (+1 a level above the first),
each attraction 2 (CUSTOMERS_BY), at most MAX_IN_TOWN 48; a town under half of it fills twice as fast.
GameState.housing() is at most MAX_CITIZENS 24 (housing_built() the homes' own room); a home placed past it: "Your town
is full: 24 citizens at most. This home brings no one new." Probe tools/smoke/crowd_probe.gd: the owner's town draws
113, held at 48; 19 citizens of 19.

## D593 — The Chapters card after the story's end (14 Dec 2026)
The owner: "why can't I open Chapters any more?" (every chapter done). D586 hid the empty card once the story was over,
and the Chapters button only shows or hides that card, so it showed nothing. Now the card says "Every chapter is
complete: the Great Lantern burns again. Keep growing your town!" (a line of words, no bar, no Claim).

## D594 — The chapters' book (14 Dec 2026)
The owner: "when every chapter is finished, the Chapters button shows the book of chapters, like the people's story
books". StoryBook gained a title over its contents and an optional chapter title (no hearts for this book); GamePlay
.open_chapters_book: the title page with Chief Kuroda and "The story", the contents (Chapter n · its title), then a
spread for each chapter: its number in kanji, its title, and its scenes' words with who said them. With the story over
(story_seen -1) the HUD's Chapters button opens it (GameHud.story_done, chapters_book_pressed); before, it still shows
the chapter's goals.

## D595 — The strolling crowd is the town's own (14 Dec 2026)
The owner: "why are there so many people in town when there are no stalls, stores or homes yet?". TownFolk always kept
20 walkers by day and 14 spirits by night (D, 7 Dec: "a crowded ancient town"), whatever stood; customers had a floor
of 2. Now the strollers follow the citizens: one a citizen by day (at most 20), half as many spirits by night (at most
14); when there are more out than that, one goes home each half second. Customers: none when nothing draws them
(D592's count, from 0). An empty town is quiet until homes and stalls bring people.

## D596 — The Hired filters light the one chosen (14 Dec 2026)
The owner (a picture: Market clicked, Farm still lit; the same for All / By day / By night). CatalogWindow keeps a
header whose "state" meta is unchanged (D490) and D584's bar had none, so the first one stayed while the list below
changed. The bar's state is now the choice ("side/shift").

## D597 — Every task guide and item card brought up to date (14 Dec 2026)
The owner: "a lot of the task instructions are wrong since we changed many things; even the item window that tells how
and where to get it should have full details; check and update them all". GoalGuide.steps rewritten for the game as it
is: the Map in the Toolkit (bottom right) or M (not "bottom left"); seeds at Tama's farm store (Shop), a seed chosen on
a tilled plot then swept over the others; till and harvest from a plot's bubble; the chicken coop bought in the farm
store's Animal pens and placed with Build anywhere on farm land (no "empty coop plot"); stalls stocked from Setup;
customers' orders taken and delivered from Orders; spirits pay coins and leave tips; upgrades take coins and planks,
nails, rope from the craft table; decorations, lanterns and homes from Build on land you own (24 citizens at most); a
stall, store or restaurant ("build_vegetable_store" had no guide: now every build_ kind) from Build's Stalls, Stores or
Restaurants. The item card (_item_story) now tells: a crop's seeds at the farm store, plot or paddy, rare seeds in the
rare corner; a fruit's sapling and its price; every workshop or stall that makes a thing (crops excepted), from what,
how long, the recipe's level and where the workshop is bought; an animal product's pen; a forest find's tool and
Iwao's shop; a fish's water and the fish trap; the merchant ship's imports; its level when still locked; where it
sells. 54 new lines translated into the 9 languages.

## D598 — Finds pop up one by one and leave the list; a rare gift shows who and what (14 Dec 2026)
The owner: "not '10 things found': a pushed notice each time something is found, at most 3 on the screen", "remove
these from the notification list" (rows of "N things found"), and "this notification (Tsuru left a rare sapling) should
show the customer's face and the item's picture". Notifications.post: a POP_UP kind (finds) is never merged and never
listed: it only pops up in NotificationStack (three at most, newest on top, each fading after 5 s). A note may carry a
second picture (icon2): a rare seed or sapling left by a customer shows their face, then the seed's or tree's picture.

## D599 — Rocks may give iron or clay; the Woods is the Forest (14 Dec 2026)
The owner: "picking the stones in the woods and on the mountain can also give iron or clay" and "change the name Woods
to Forest so it fits". ForestFindData.extras (item -> chance, at most one a time): forest rocks iron ore 12%, clay 18%;
mountain rocks iron ore 20%, clay 12% (tools/data/forest_finds.py, data/mountain/finds/mountain_rocks.tres); the rules
add it and say so ("extra"), shown as a find notice and a +1 pop. The place is called "Forest" on the map and in its
list (it was "Woods"), and the item cards say "Iwao's shop in the forest".

## D600 — Out of stock: one notice a stall, opening it (14 Dec 2026)
The owner (a picture of "2 stalls out of stock"): "show which stall, so the player can click it and it opens to fill
the stock". The notices no longer merge: each stall that runs out (with no seller) has its own, "<its name> is out of
stock: click to fill it", with its own picture; a click opens its Setup.

## D601 — Fill shelf fills every place, the most it can, specials first (14 Dec 2026)
The owner: "Fill shelf fills everything: every place on the shelf, the most of each, the specials first". It now
takes every good the place sells that there is some of (shelf or storehouse): the ones on special first (×3 before
×2), then those already on the shelf in their order, then the rest by how many there are; as many as the shelf has
places, each at the most a place holds; goods with none left make room. The button stays on while a special waits.

## D602 — A freed hover target; the lost-item notice goes to the market (14 Dec 2026)
The owner's log: "_tool_hint: argument 2 (previously freed)" after picking up a lost item while walking: the node under
the mouse was freed between the hover's checks; it is checked again before it is used. "Clicking the lost and found
notification moves to the market if the player isn't there": the notice leaves walking, travels to the market when
elsewhere, then turns the camera to where the thing lies.

## D603 — A staff card's job field and the order keeper's amount work again (14 Dec 2026)
The owner: "clicking this (the job field on Hiro's card) does nothing" and "can't type the amount on the order keeper".
A window whose rows change each second (the contract countdown) patches them in place (CatalogWindow._patch): it moved
the job field's press onto the button on screen while that press still named the new copy, freed at once, so nothing
opened (CardPicker now binds the press to its own button, which _patch leaves alone). _patch never carried a SpinBox's
or a LineEdit's editable, nor a switch's state: a rush amount opened locked stayed locked after rushing was allowed;
now both follow.

## D604 — The item card: wishes, chance finds and what a material is for (14 Dec 2026)
The owner: "for materials, add that they can be wished for at the temple; put every way in, how and where". Every item
that can be wished for (crops, fruit, goods, fish, materials; not rare ones) says "Wish for it at the old temple (the
market), 3 a day" with its price in kokorozuke; planks, nails, rope and deeds say they are found now and then when
harvesting, collecting, serving or gathering; a material says which building upgrades need it (levels), a deed that it
rents land at the market.

## D605 — A building's own path goes with it (14 Dec 2026)
The owner: "when a stall, store, home or restaurant is moved, its path should go as well". The dirt path the rules lay
to the road for a building (pieces with "laid_for") is taken up when that building moves (a new one is laid from its
new place when it needs one; a refused move keeps the old path), is put back or is sold, as an undo already did
(MarketRules._drop_laid_path). Paths the player laid themselves are never touched.

## D606 — Four more chapters between the temple and the festival; the chapters' book any time (14 Dec 2026)
The owner: "from chapter 7 to 8 is too short (level 5 to 8): add chapters: more animal pens, more plots, farm helpers by
day and by night, trees, harvests, a restaurant, more land, a bridge, a fisherman; and Chapters should open the book of
chapters even before they are done, with details, characters and decorations". Chapter 7 gains "Plant 3 trees"; new:
8 The farm grows (Tama: 2 animal pens, 2 more field plots, 2 day helpers, 30 harvests), 9 Lanterns all night (Kuroda:
3 day and 3 night helpers, 40 night sales, level 6), 10 Down to the river (the ferryman, Funaki: open the river, a
fisherman, 10 fish, a bridge), 11 A bigger town (Kinzo: a restaurant, 2 more market plots, 5 upgrades, level 7); the
festival is chapter 12 (its goal ids kept). New goal kinds counted from the game's state (GameState.goal_have: pens,
farm_plots, helpers_day/night, fishers, waters, market_land, bridges, restaurants) with their guides and icons.
StoryChapter has people and pictures; the goal card has a book button: the book's page for each chapter shows its
people's faces and its pictures, its words (a chapter under way: its beginning only) and its tasks ticked when done;
chapters not reached are closed ("Opens after chapter n"). A save that already finished the story stays finished.

## D607 — Job cards say what the job does; "joins!" uses the same cards (14 Dec 2026)
The owner (the job picker, then the "Hiro 2 joins! Their job:" list): "this card should tell what each job does, in
detail; improve the second like the first; the same for the stalls and stores". CardPicker cards may carry a line of
what each one is (bigger cards then) and the picker a face by its title. Every job has its line (GamePlay.JOB_DETAILS:
fields, animals, orchard, factories, orders, fishing, gathering…); a stall, store or restaurant says what it sells,
that the seller restocks and serves, and whether it has no seller yet; the favourite job has a star. The "joins!" card is
now that picker (face, the jobs as cards, the empty places first, ✕ for later).

## D608 — The skill point on the level card, and K for the skill tree (14 Dec 2026)
The owner: "on the first level up, tell the player to fill the skill tree; add a shortcut key for the skill tree". The
level card's skill point is no longer a small item among the unlocks: at the top, "A skill point to spend!", what
skills do, and "Open the skill tree (K)". K opens the skill tree anywhere in play (Places' keys); the first-level
guide says so too.

## D609 — No outline icons in the story books (14 Dec 2026)
The owner (a picture of white outline icons on a book page: a house, a person, a pin): "I don't want these icons in
anyone's story book". StoryBook shows only full pictures (Icons.get_icon, never a line icon); the chapters' pictures are
goods, buildings and decorations that have full art (checked against assets/ui/art/items).

## D610 — Every chapter task counts however it was done (14 Dec 2026)
The owner (Buy 2 more field plots: 0/2 after buying plots by clicking the locked ones): "however I buy it, it should
count; check this carefully for every task". Field plots now count every way: a locked plot or paddy clicked and bought
(field_bought, paddy_bought) and plots or paddies bought in Build and set down (extra_plots; ponds not). Checked the
others: fishermen count helpers on Fishing and tool spirits whose own job is fishing; bridges and restaurants count only
what the player built (not the town's own fixed ones); a lantern set down on the farm counts for "Place lanterns" as on
the market. Market land counts rented and bought plots alike (land_plots); pens, helpers, waters, residents, levels and
the vegetable stall's level are read from what the game has now. Things done (harvests, sales, fish, trees planted,
upgrades, orders) count from the moment their chapter's task appears, by the player or by staff alike.

## D611 — The farm's Land tab always has something to buy (14 Dec 2026)
The owner (Build's Land tab empty): "this is so wrong, fix it". The tab only offered plots to place anywhere, and only
once every plot of the field and every paddy was bought, so for most of the game it was empty (while the chapter's guide
sent the player there). Now it shows the field's next plot and the next paddy (price, level, how many bought) and a
meadow while any is left, each opening the Land for sale window at its tab (BuildShop: an entry with "open"); then the
plots and paddies to place anywhere, as before.

## D612 — The book's ribbons fit however many chapters there are (14 Dec 2026)
The owner (twelve ribbons running past the book's bottom): "find a solution when there are many chapters". The
ribbons share the book's height: up to 9 they keep their size; past that they grow shorter and closer (18–34 px tall,
3 px apart, a smaller number), so a book of any length keeps them all on its edge.

## D613 — The Map button beside the Toolkit, no count on it (14 Dec 2026)
The owner (the Map button's green "28"): "remove this notice, we don't need it any more; put the Map button outside the
Toolkit, on the left of the Toolkit button". The Map is its own button in the bottom-right row, left of the Toolkit (M
still opens it); the count of things ready on the farm is gone (set_map_badge does nothing now). The guides say "the Map
button, bottom right".

## D614 — Sales while away have a customer (14 Dec 2026)
The owner (a stall's Sales tab: every line "A visitor" with an empty face): "why?". While the player is elsewhere (the
farm, the forest) the market keeps selling (_sell_while_away) with no one walking in town, and those sales had no buyer.
Now one of the customers who could come at that hour (MarketVisitors.pick_profile: residents by day, spirits by night,
by their tiers) is the buyer: the log shows their face, name and tier, and their tier's spending applies as it does for
customers in town. Sales logged before stay "A visitor".
(D613b) The owner, the Map stacked above the Toolkit: "no, on the left of the Toolkit, apart": the Map and the Toolkit
sit side by side in one row at the bottom right, the Map on the left; the Toolkit's panel opens above them.

## D616 — "Build a bridge / a restaurant" count only what the player built (14 Dec 2026)
The owner (Build a bridge 1/1 at once): "they must build it themselves; don't count the default". The town's starting
bridges are set down by the town (market_world's seeding), not marked fixed, so D610's filter missed them. The two
tasks now count the player's own placements of bridge and restaurant pieces (lifetime "place_<id>", recorded only when
the rules accept a placement). Also: the Map and the Toolkit buttons sit closer (the owner: "put them closer").

## D615 — Controls: every shortcut can be set in Settings, and buttons show their key (14 Dec 2026)
The owner: "add control options in Settings so the player can set the shortcuts; add every key shortcut to its
button". Controls (src/core/controls/controls.gd) names every shortcut as an InputMap action with its default keys
(the view: WASD/arrows, Q/E; the game: Map M, Toolkit Tab, Build G, Walk V, Skill tree K, Photo P, Hide H, F1–F3 to the
farm, market, forest; building: R turn, + / − size, X put back, Delete sell, Ctrl Z / Y undo, redo; walking: WASD and
E to use); the player's key is kept in the device settings ("controls") and put first in the InputMap at the start
and on each change. Places, the HUD, both build modes, walk mode, the photo key and the world map now ask the action,
never a key. Settings has a Controls section by group: each action's key on a button (click, press the new key; Esc
keeps the old one) and "Reset to the default keys". Buttons and hints say the key now set: Map (M), Build (G), Walk (V),
Toolkit (Tab), Photo (P), Hide / Show the interface (H), the walking hint and the build modes' key hints. Esc stays Esc.

## D617 — The waters in Tama's farm store (14 Dec 2026)
The owner ("Open the river: not working"): the waters were opened only from the Waters tab a closed water's fishing
spot brought up. Tama's farm store has a Waters tab now (the river, then the lake and the sea, each at its level and
price); the chapter's guide points there.

## D618 — The book's contents and long chapters scroll (14 Dec 2026)
The owner (the chapters' contents cut off at chapter 8): "it should scroll". A page's list of chapters and a chapter's
words scroll inside the page; its title, ornament and folio stay.

## D619 — The waters are bought like the land, with sale boards in them (14 Dec 2026)
The owner: "the waters (the river, the lake, the sea) are not bought yet: like the land, water must be bought, and only
then may things go on it; in the land office and Tama's farm store; plant the water's sale sign in the water". The
three waters (MarketRules.WATERS, one purchase for the farm and the market) are what lets things stand on water now:
in the market a piece whose middle is on water needs that water bought (MarketGrid.waters, which water from
WorldTerrain.water_body: the sea, the lakes or the rivers of the terrain), else "This water isn't yours yet"; on the farm
the same (the farm's waters as its fishing knows them: GamePlay.farm_water_at). The land office has a Waters tab, Tama's
farm store too (D617); each unbought water has a tatefuda board standing in it (WaterSigns: 水 and its price or level),
nearest the town or the farmhouse, which opens the waters to buy; it goes once bought.

## D620 — Land ×3, the clearing tool ×3, plots ×2 (14 Dec 2026)
The owner: "increase the price of land ×3, the clearing tool ×3, plots ×2". The market's land plots and the farm's
meadows cost three times as much; the clearing tool 360 (was 120); the farm's field plots and paddies (the field's
blocks and those placed anywhere) twice.

## D621 — Softer harvest and making sounds (14 Dec 2026)
The owner: "I don't like the sound when harvesting and making: make it lighter, softer". Two new effects
(tools/audio/generate_music.py): harvest, a leafy brush and a soft high G; make, a small soft bell on E over a breath of
C (the music's C major pentatonic), each with a gentle start, 7 dB under the others. A field harvested and fruit picked
play harvest; a workshop's goods collected play make; the old pop stays for the rest. Preview:
docs/screenshots/sounds_harvest_make.m4a (old pop, harvest ×2, make ×2).

## D622 — The level card fits again with a skill point and staff (14 Dec 2026)
The owner: "level up 8 overflows the screen". D608's skill-point part stood above D586's scrolling box, outside the
height it is given: with staff and many unlocks the card ran past the screen. The skill point is now the first thing
inside the scrolling box, and the box leaves room for the star, the title and Got it (the screen less 300 px).

## D623 — No GDScript warnings (14 Dec 2026)
The owner: "there are 208 warnings in Godot, fix them". Read from Godot's own language server (every script under
src/, 235 warnings). Fixed in the code: unused variables, parameters (now _named), class variables and a dead flag;
the ternaries whose value was thrown away (if / else now); mixed String / StringName ternaries (String()); the names
declared twice in nested blocks (renamed); the editor-only redundant awaits and the signals other classes emit, marked as
meant. Switched off in project.godot as the project's own style, not mistakes: integer division (whole-number maths is
meant: minutes, columns, days), the three shadowing warnings (locals named like a built-in or an inherited property:
name, size, ready, seed) and a static function called through an autoload (GameClock has no class name to call it by).
After: 0 warnings, 0 errors over 241 scripts.

## D624 — Chapter 4 grows the tea before making it (14 Dec 2026)
The owner (chapter 4: build the tea house, make green tea): "add planting tea leaves too, so the player harvests them
and makes tea". Chapter 4: Build your first tea house; Plant tea leaves on 2 plots (plant_tea_leaves); Harvest 6 tea
leaves (grow_tea_leaves: the leaves harvested, by the player or a crop keeper); Make green tea (2); Sell 25 goods. The
rules record which crop is sown ("plant_<crop>", plots only); a goal of a crop by name (plant_ / grow_) has its guide
(buy its seeds, plant them; wait, harvest) and its crop's picture. Tea leaves open at level 2 and have no season.

## D625 — Chapter 4 teaches rushing (14 Dec 2026)
The owner: "maybe add using rush too, for the tea plant and making tea". Chapter 4: plant the tea, "Rush the growing
tea" (rush_field), harvest it, make green tea, "Rush the green tea being made" (rush_make), sell. The rush rule records
which kind was rushed (a field, or a workshop's batch or job); each task has its guide (the growing field's or the
working workshop's Rush, for a few coins or kokorozuke).

## D626 — "Sell to spirits at night" says what to do by day (14 Dec 2026)
The owner (chapter 5's night task in daytime): "if it isn't night yet, tell the player to go to the farm, grow and make
things, and prepare to sell when night comes". The task's guide (and its "?" hint) by day: "It is still day: night
comes at 7 pm, in about N minutes" (a game hour is a real minute), then go to the farm to grow and make, and stock the
stalls before dusk; at night, as before. The "?" hint's travel line says "the Map button, bottom right" (it still said
"bottom left").

## D627 — Move the time forward or back for coins, from the time card (14 Dec 2026)
The owner: "or add an option: the player can move the time forward or back by clicking the time card, but they pay
coins". Clicking the time card opens "Change the time": Forward (the next dawn 5, morning 8, noon, afternoon 16, dusk
19, night 22: past midnight is a new day) or Back (only to an earlier stop of today: a day is never opened again), each
with its hours and price ((15 + 5 × level) coins an hour moved). The rules (shift_time) take the coins and add the
minutes to GameState.time_shift (saved), which moves GameClock (player_offset_minutes) and the market's days
(MarketRules.time_shift in game_day / day_start) together, so a market day still ends at the clock's midnight. Growing,
making and every timer run on real time (rule 5): only the light, the customers (spirits by night) and the market day
move. No dry-run confirmation (it would move the clock); the price is on the card.

## D628 — A tip in every task's guide; the night task offers the time card (14 Dec 2026)
The owner (the night-sales guide and the chapter card): "update it with the change-time option; add tips for players,
in every task". GoalGuide.tip gives each kind of task a short true tip (a crop keeper tills for you; Fill shelf puts the
specials first; today's specials sell for more; 24 citizens at most; out-of-season orders pay half again; the craft table
makes the upgrade materials; a helper's favourite job; a bridge needs its water bought; a rush costs less near the
end…), shown under the steps as "Tip". The night-sales task by day says "In a hurry? Click the time card at the top to
move the time to dusk, for coins" and has a "Change the time" button beside Go to the market.

## D629 — "Ready to collect" notices for workshops and pens, opening them from anywhere (14 Dec 2026)
The owner (the out-of-stock notices): "add this kind of notification for the factories and the animal pens too, like
'ready to collect', and the player can open its window from anywhere". A new kind, "Ready to collect" (on in Settings
like the others): a workshop with a batch done, or a pen with an animal ready, is told once ("<workshop> is ready to
collect · click to open it", "<pen>: the animals are ready to collect"), again only after it was collected and is ready
anew; clicking it opens that building's window (GamePlay.open_farm_building) wherever the player is. A stall's
kitchen is not counted (it cooks as customers order).

## D630 — Trees go anywhere on the farm's land, like objects (14 Dec 2026)
The owner: "why can't trees be planted anywhere like the objects? change it". A sapling planted (from the hand or in
build mode) or a tree moved now goes anywhere on the farm's own land (the base land and bought meadows), like any
object: no tree meadow, no room kept round each tree, no checks against fields or paths; on water only a bought water
(D619); never two on the same spot. Rules (plant_tree, move_tree) and both clients follow; test_orchard updated.

## D631 — A tree's care always works, for a few coins (14 Dec 2026)
The owner ("Not possible right now" on "Clear the old shoots"): "the actions after a harvest for trees, bushes and
flowers should always work, with no time limit; and the action costs a few coins". care_plant asked when the care was
already given (an orchard keeper got there first, the bubble still open) is no longer refused: nothing happens and the
bubble closes. The player's own care costs 5 coins (MarketRules.CARE_COINS, on the button); a keeper's is free.

## D632 — No "moved into town" notices (14 Dec 2026)
The owner: "remove this notification" (a list of "<name> moved into town!"). GamePlay.moved_in posts nothing now; the
residents are in the town's Residents list as before.

## D633 — The skill-tree part of the level card only at the first level-ups (14 Dec 2026)
The owner: "the skill tree is only for levels 1 to 3; after that don't show it in the level-up card". The card's "A
skill point to spend!" part shows on reaching levels 2 and 3 only; later the skill points still come, and the tree is
still opened with K or from Your town.

## D634 — Windows leave the top bar (the coins) in view (14 Dec 2026)
The owner (Land for sale over the whole screen): "make the window smaller so the currency card shows and the player
sees the coins change". Every CatalogWindow is 900 × 448 now (was 500) and sits under the top bar (TOP_BAR 54 kept clear
above it); its dimming starts below the bar, so the coins, the time and the level stay bright and visible while a window
is open.

## D635 — A workshop's recipes say where their goods sell (14 Dec 2026)
The owner: "in the factories, add to each item to make: if it can be listed in a stall or store, say it sells at X". A
recipe's row in a workshop's Make tab has "Sold at: <places>" under its time and price when a stall, store or restaurant
sells it (GamePlay.sold_at_names, shared with the item cards).

## D636 — Collecting from a notice while away from the farm (14 Dec 2026)
The owner's log: "_collect_animal: get_camera_3d on a null value" collecting eggs from the ready notice (D629) while at
the market. The farm is not in the scene then; every place's camera is asked only while that place is shown (the
animals, a pet's gift, a home's welcome and three more), the rest of the collecting goes through as before.

## D637 — A ready notice shows what is ready (14 Dec 2026)
The owner (Tofu press, Tea roaster ready, each with a star): "the icons are not right". The buildings' own icons are
not full pictures, so the notices fell back to the star. A workshop's notice now shows the picture of what it made (its
done job's recipe output), a pen's what its animals give (eggs, milk, wool); the building's icon only if neither has one.

## D638 — The staff tabs' By day / By night light the one chosen (14 Dec 2026)
The owner (Sellers / Farm helpers: By day and By night alike): "it should show which one is chosen". They use the same
row as Hired's filters (D587/D596): the chosen one lit as a primary button, the window's header state its choice.

## D639 — Buying the waters like the land: on the map, and by clicking them (14 Dec 2026)
The owner: "clicking the river, the lake or the sea not bought yet should open the land office's waters section; the
waters section should be like the land's, the parts of the river and the lake to buy, not the fish". The land office's
Waters tab is a WaterMap (LandMap's market picture with each water painted from the terrain's shapes: yours blue, for
sale gold, later grey, the chosen one brighter; a click picks one) and, beside it, the chosen water's name, price, level,
what must be bought before it, and "Buy this water". A click on an unbought water in the market (nothing else under the
mouse) opens the land office on that water; on the farm, the waters window.

## D640 — The market's water in parts, bought like the land; the office's waters fit the window (14 Dec 2026)
The owner (the Waters tab running off the screen): "it overflows; the river will be divided into several parts, not
bought once: it is like the land, and should show like the land". The market's water is cut into parts
(MarketRules.water_plots): each water (WorldTerrain.water_body) inside a 40 m square from WATER_ORIGIN is one part
("<water>_<i>_<j>"; slivers under 6 cells left out). A part costs its water's price and opens at its level
(buy_water_plot); a water's first part also opens its fishing. In the market a piece on water needs its part bought
(MarketGrid.waters = GameState.water_plots). The office's Waters tab: the map (300 tall now) paints and outlines each part
like a plot (yours blue, for sale gold, later grey, the chosen brighter), and beside it "how many parts are yours", the
part's name ("The river · part 2"), price, level and "Buy this part", every line wrapping. Each unbought part has its own
sale board; a board or a click on an unbought part opens the office on that part. A save that bought a whole water
before has all its parts. The farm still buys a whole water (Tama's store, its boards).

## D641 — The farm's water in parts too (14 Dec 2026)
The owner: "OK, continue for the farm". The farm's water is cut into parts the same way (MarketRules.farm_water_plots:
its waters as its fishing knows them, the stream the river, the lake west, the sea cove east; 40 m squares;
"farm_<water>_<i>_<j>"), bought with buy_water_plot at the water's price and level (a water's first part opens its
fishing). On the farm a thing on water needs its part bought (build mode, a planted tree). Tama's Waters tab lists the
parts as cards ("The lake · part 3", its price, level or "Yours"; the one clicked in the world first). Each unbought part
has its board; a board or a click on an unbought part opens that list. A save that bought whole waters before gets all
their parts, at the market and on the farm, once (GameState.water_parts_given).

## D642 — The chapters' Japanese voice script, and their recordings played (14 Dec 2026)
The owner: "give me all the chapters' dialogue in Japanese; I will make voices, so they are heard in Japanese and the text
shows in the chosen language". tools/data/story_voice_script.py writes docs/story_voice_script.md: every chapter's lines
in order (42), the speaker's Japanese name, the Japanese line (locale/ja.po), the English, and its file name
(ch<NN>_<intro|outro>_<NN>). StoryScene plays assets/audio/voice/story/<that>.ogg (.wav, .mp3) when its line shows (the
one before stops); the words stay in the player's language; a line without a recording just shows.

## D643 — No line under the top bar when a window is open (14 Dec 2026)
The owner (a hard line across the screen under the top bar): "what is this line? I don't like it". It was the edge of a
window's dimming, which D634 began below the top bar. The dimming is a vertical gradient now: clear over the top bar,
fading into the usual dark just below it, so the coins stay bright and there is no edge.

## D644 — Chapter 7's stall task: level 2 (14 Dec 2026)
The owner (Upgrade the vegetable stall to its top level, 3/4): "upgrading to level 2 is enough". c7_upgrade is now
"Upgrade the vegetable stall to level 2" (stall_level, target 2).

## D645 — The farm's waters on a map, like the land office (14 Dec 2026)
The owner (Tama's Waters tab as cards): "show the parts like the land office, which part". The tab is now the farm's
water from above (live, when the farm is loaded; plain paper otherwise) with each part painted and outlined (WaterMap
with the farm's parts, part_at and map_area): yours blue, for sale gold, later grey, the chosen brighter. Beside it:
how many parts are yours, the chosen part's name, price, level and "Buy this part". A clicked board or water picks it.

## D646 — A chapter's text fills its page before it scrolls (14 Dec 2026)
The owner (a chapter's words scrolling in the top half of the page, the bottom half empty): "make it the full page
before it scrolls". The page number shared the page's free height with the scrolling text; on a read chapter it now takes
only its own line, so the text runs down the whole page and scrolls only past it.

## D647 — "Open the skill tree" at the top of the Skills tab (14 Dec 2026)
The owner: "put this button on top". In Your town → Skills the button comes first, above the points and the branches.

## D648 — A rush task goes once its thing is ready without rushing (14 Dec 2026)
The owner: "for the rush tasks with tea leaves and the tea factory, if the player waits until it's ready to collect,
the task goes away after that". When the player harvests what the chapter asks to grow (grow_ goal, the tea leaves) or
collects what it asks to make (make_ goal, the green tea) while its rush task is open and not reached, the rush task is
done, without its reward (nothing was rushed); the list redraws and the chapter can end. A rush done first stays to
claim as before.

## D649 — The land and water maps zoom and pan; a part clicked in the world opens close up (14 Dec 2026)
The owner: "the farm's water map and the land office's land and water maps zoom in and out; when the player clicks a
part, that part is shown closer when the window opens". LandMap (and WaterMap with it): the mouse wheel zooms round the
pointer (1× to 5×), a drag (any button) pans, a click without dragging picks; the map's contents draw in a clipped
opening inside the frame, the compass over them. A part or plot clicked in the world (its water, its board, an unowned
plot's "Open land office") opens with the map close on it; picking on the map keeps the zoom while the window is open; a
new window starts from the whole map. The tooltip says how.

## D650 — No leftover earth ramps in the water by bridges (14 Dec 2026)
The owner (a pale square of land standing in the river beside a bridge's end): "what is this on the water, over the
bridge's footprint? remove it". A bridge raises a short bank where each end meets the shore (D218); moving or removing a
bridge left its old banks standing in the water. Now a bridge's banks go with it (PlaceBase.unbank_bridge, from
MarketWorld's despawn), and no bank is built where the ground beyond the end is still water.

## D651 — Helpers fish the farm's waters; the player fishes with a rod (14 Dec 2026)
The owner: "a farm helper hired for fishing just stands there, I don't see any fishing; and the player can fish too,
with a rod bought at Tama's store or Iwao's". The farm's layout had no fishing spots (only built ponds), so the Fishing
job found nothing. Now each part of the farm's water the player owns is a spot ("fishing:<part>", resting like any
spot): a fishing helper walks to the dry shore nearest its middle, casts a rod (a rod, a line and a bobbing float on the
water, 3.5 s), then catches. The player clicks their own water to fish it: with a Fishing rod (tool_rod, Iwao's Tools,
35銭, 15 uses, one use a catch) the timing catch, the line cast from Hana when walking or from the shore; without one, a
notice says where to buy one.

## D652 — The water maps update after a purchase; the chosen part stands out (14 Dec 2026)
The owner: "after buying a water part the map doesn't update, and the chosen part isn't really highlighted: make it
stand out". A window's refresh keeps the map on screen and patches it (CatalogWindow._patch), and the map never redrew:
now the patch hands it the fresh choice and redraws it (LandMap.patch_from), so a bought part turns blue at once. The
chosen part: brighter fill, the other parts paler, a thick vermilion outline on a dark band with a soft outer line, and a
vermilion pin at its middle, drawn over its neighbours.

## D653 — Ready and out-of-stock notices only when nobody covers it at this hour, saying why (14 Dec 2026)
The owner: "with a factory keeper on the farm, the player doesn't get the factory's ready notice, and the same for the
animals, stalls, stores and restaurants; but at a time of day (or night) with no staff or helper on, the player still
gets it, with the notice saying there is no staff at night". A workshop's "ready to collect" is not told while a factory
keeper (or that workshop's own helper) is on their shift; a pen's while an Animals helper is; a stall's, store's or
restaurant's "out of stock" while its seller is (before, any seller hired stopped it, whatever the hour). Otherwise it
is told as before, with why: "no staff on the night (day) shift" when its staff work the other shift, "no staff for it at
night (by day)" when it has none.

## D654 — A click anywhere in a water part's square picks it (14 Dec 2026)
The owner: "on the map I have to click the water itself: why doesn't a click in the part's area count?". A click on
the water maps picks the part under it, or, off the water, the part whose outlined square holds the click (the nearest
middle where two squares meet).

## D655 — The fishing rod in Tama's store's Waters tab too (14 Dec 2026)
The owner: "add buying the rod in Tama's store too". Tama's Tools tab already listed it (every tool); now her Waters tab
also has the rod under the map: its uses left (or how to fish) and Buy, with the usual quantity pop-up. The notice
without a rod names both shops.

## D657 — A helper's work log names and pictures everything it did (14 Dec 2026)
The owner (a factory keeper's log: "Collected ×2", "Started making ×2", no picture, no name): "bug". The log could only
name goods; a decoration ("decor:…") or a farm item made at a factory showed nothing. Now each line pictures and names
any thing (a good, a farm item, a decoration, a recipe's output), and when a job has no thing, the job's own picture.

## D658 — The chapters' list in the book wraps (14 Dec 2026)
The owner (Chapter 11 · Opens after chapter 1…): "text truncated, it should wrap". A chapter's line in the book's
contents wraps onto two lines instead of being cut.

## D656 — Old Tetsu at every market water part; the old waterside fishermen gone (14 Dec 2026)
The owner: "remove the market's fishermen (we hire a fisherman as a farm helper); the player can fish the market's water
parts too; Old Tetsu at every water part: once the water is bought he stands near it with a chat on top (I'm a
fisherman, I can fish for you…); the player hires him, one a part; the player collects his fish; he levels up twice: he
brings his fish in himself, or walks it to the stores, stalls and restaurants and goes back to fishing; by day only, at
night only with a skill bought with kokorozuke and a lot of materials".
- Gone: the two fishermen from the start (Tetsu at the lake, Sota on the river: customers again), the three waterside
  hires and buying their catch. Hires already paid are paid back once (refund_fishers).
- Old Tetsu stands at the shore of each market water part the player owns, facing the town, a chat line over him
  (four lines in turn). Click: hire him (300銭, TownServices.hire_tetsu). Hired, he sits with his rod (FisherRig) and
  catches 1–2 of his water's fish each time (tetsu_catch). Level 1: into his basket (8 at most; its count over him;
  Collect in his card). Level 2 (800銭): straight into the storehouse. Level 3 (2000銭): also walks the catch to the
  nearest store, stall or restaurant that sells or cooks it, shelves it (stock), walks back. By day only; night fishing
  (tetsu_night): 30心付, 20 wood, 10 planks, 10 rope, 10 iron ore, 2 paper lanterns. Away at night without it.
- The player fishes the market's own water parts with a rod, as on the farm. Hiring Tetsu counts for "hire a fisherman".

## D659 — A catch every 18 s, down to 8 s with level (14 Dec 2026)
The owner: "for the farm helper and the fisherman, a time for each fish, about 18 s; levelling up shortens it, to 8 s".
Old Tetsu: 18 / 13 / 8 s at levels 1–3. A farm helper fishing the water parts: their own catch time, 18 s at level 1 to
8 s at level 5 (MarketRules.helper_fish_seconds), instead of the spot's rest.

## D660 — The order keeper's rush limit can be typed any time (14 Dec 2026)
The owner (the "Up to … a day" box): "can't type in this input, it isn't focused". The box was locked while "Allow
rushing with coins" was off; it is always editable now (the limit is kept either way).

## D661 — Lost & Found's returned list shows the thing and its owner's face (14 Dec 2026)
The owner (Returned: "Coin pouch → Hayate · returned, thanked" in plain words): "it should show the items and the
avatar". Each returned line: the belonging's picture and name, an arrow, its owner's portrait (gold ring) and name.

## D662 — Sixty catches with rarity, kind and shadow; a rarity-weighted catch (14 Dec 2026)
The owner: "fishing like Hibi Town: fish shadows, fish collections, the river's, lake's and sea's fish, creatures, junk
too, in the realistic style of our fish" (about 60, the pictures rendered later, when the owner isn't playing). Step 1:
61 catches (tools/data/economy_data.py CATCH, 55 new), about 20 a water, each with a rarity (common … legendary), a kind
(fish, creature, junk) and a shadow size (tiny … huge: bigger is rarer more often, never certain); edible ones sell at
the fishmonger and the cooks, the others are kept or sold off. CatchRoll picks by rarity weight among those open at the
player's level: the player's line (a perfect strike better), helpers and Old Tetsu mostly commons and never a legendary.
cast_line chooses what will bite when the line goes in (its shadow's size returned); the strike (fish with "cast") must
come in time or it gets away. A rare catch or better, or junk, is one; commons 1–2. Names in all ten languages.
(The generator is behind some hand-made store changes: only the catches' files were rewritten.)

## D663 — The land map's price tag fits its number; land is bought, not rented, in the words (14 Dec 2026)
The owner (a plot's price tag cut, "1050" showing "105"): "the number is cut". The wooden tag is as wide as its price
now, whatever the plot's width. And (chapter 11, "Rent 2 more plots of market land"): "no renting any more: change the
text and the guide". The task is "Buy 2 more plots of market land"; its guide says For sale signs and that buying land
takes land deeds.

## D664 — The hint's pointer zooms in on what it points at; the land office for land tasks (14 Dec 2026)
The owner: "clicking the question mark should zoom in, with the pointer, to the land office". The hint's arrow over a
thing in the world now also brings the camera close (zoom 0.3 at most), and a market land task points at the land
office.

## D665 — Fishing like Hibi Town: a shadow, nibbles, a bite, a strike; a catch card that celebrates (14 Dec 2026)
The owner: "fishing like Hibi Town, with fish shadows and a collection; for the player it is the fun part, with an
animation celebrating a rare catch or better". Step 2 (after D662's catches). The player's line (a water part with a rod,
or a pond spot) asks cast_line, which chooses the catch and returns its shadow's size; FishingCast plays it in the world:
the rod and a sagging line, the float landing with a ripple and bobbing; after 1.6–4 s a dark oval shadow (tiny … huge)
fades in nearby and glides to the float; it nibbles 1–3 times (dip and ripple), sometimes tugs and lets go; then bites:
the float goes under, a "!" pops, a hint says "Now! Click!". A click (or Space / E) within 1 s lands it ("perfect"
within 0.35 s: a better count); too early it swims off, too late it gets away (a quiet "miss" ends the cast);
right-click or Esc reels in. The whole screen is the strike button while the line is in. A catch shows FishCatchCard
(one at a time, closes on a click or ✕): its picture, name ×count, stars and rarity in its colour, fish / creature /
junk, price, "New!" the first time; rare, epic and legendary pop in bigger, with turning rays, sparkles, a coloured glow
and the fanfare. The Fish Book groups the catches by river, lake and sea, rarest last, stars in the rarity's colour.
(The new catches' pictures are rendered later, when the owner isn't playing: until then the card shows the trap's.)

## D666 — Night fishing's needs: have / need for each, and what is still missing (14 Dec 2026)
The owner (Old Tetsu's card, the needs in one line): "this should show how many there are and how many are missing".
Each need with its picture and have/need (green when enough, red while short), then "Still missing: …".

## D667 — An order that can't be delivered says why, back to what the player can do (14 Dec 2026)
The owner: "when a taken order can't be delivered, the notification should say why: missing items -> can't make a
matcha latte because there's no milk -> because there's no cow barn yet -> build a cow barn: so the player knows what
more they can do". GamePlay.why_short follows a missing good back, at most three steps: an animal's good to its pen
(not built: build one at Tama's · Animal pens; built: collect it, feed them …), a good to its recipe (its level, its
workshop not built: Tama's · Factories, else its first short ingredient, followed in turn), a crop to its seeds, a fruit
to its tree, a catch to its water (not bought: buy a part) or a rod. A taken order that can't be delivered is told once
with "Missing X ×n → …" (again only if the reason changes; not while an order keeper is at work), and its one-minute
warning says it too.

## D668 — A setup switch: the seller may change the list to restock (on by default) (14 Dec 2026)
The owner: "goods stay on the list at 0 and the stall can't sell when all are out; in setup, a switch: allow the seller
to change the list to restock, with a short explanation that off, the seller keeps the player's list; on by default".
Under a stall's setup: "Let the seller change the list to restock" and what it does. On: a good on the list sold out,
with none in the storehouse, gives its place and quantity to another of the stall's goods the storehouse has (the
dearest first), one at a time as the seller restocks (seller_swap). Off (GameState.seller_fixed): the list is kept as
set (D453).

## D669 — Things carry their own snow, never the ground's pattern (14 Dec 2026)
The owner (a parasol's snow repeating the ground's snow under it): "the snow on the umbrella mirrors the ground snow; it
should have its own art in snowing". Snow was laid by one pattern read from x and z only, so anything above a spot showed
the ground's drift there. The ground (and the grass) keep their drifts (snow_on); things (toon and soft shaders:
roofs, parasols, lanterns, carts, trees) get their own (snow_on_part): a finer pattern that moves with the height,
settling evenly on flat tops first and thinning on slopes, with small soft clumps at its edge, a touch blue where it
curves away from the sky. Under shelter still nothing lands.

## D670 — The skill tree in a Japanese style (14 Dec 2026)
The owner: "redraw the skill tree; keep the nodes and the look, just make it Japanese style". The nodes, their places,
zoom and pan are as they were. Around them: a faint seigaiha (wave) pattern behind; an ensō (a brushed ink circle) round
the tree; the branches in traditional colours (young bamboo, sakura, yamabuki, vermilion, indigo, chestnut), each sector an
ink wash with thin gold edges; the tier rings as rows of small gold beads; the links as tapering brush strokes (ink
under, gold once learned); the hub a lacquered crest with a vermilion ring, a gold double rim and eight cherry petals;
each branch's name on a vermilion seal tag with a gold edge.

## D672 — No snow on umbrellas and parasols (14 Dec 2026)
The owner: "the snow on the umbrella doesn't look good: remove it, keep it as it was". Umbrellas and parasols (models
named parasol, umbrella, wagasa, karakasa, bangasa, nodate: the umbrella shop's stall, the beach parasol…) get their own
copies of their materials with no snow (ToonMaterials.CLEAN_OF_SNOW); everything else keeps D669's snow.

## D671 — The orders of the day: the end game's 24-minute challenges and their reward packs (14 Dec 2026)
The owner: "after all the chapters, the orders of the day for 24 minutes: sell 5 ramen at the restaurant, sell 1000
vegetables today, export things…, challenges with what the player's level can do (the ships, exports and imports,
farming, the woods and the mountain); the end game, so make it good; finishing the list in the 24 minutes gives a pack
of rewards with kokorozuke, decorations, materials; sometimes better, at random".
- Once the story is over, each game day (24 min) has six challenges (DailyOrders), drawn from what the player already
  does and sized to their level: sell a good they have sold (sold_item_), sell at a kind of place (sold_in_), sell any,
  earn from sales (sales_coins), make or harvest a good they have made or grown, catch in the waters, land a rare catch
  (level 8+), gather in the woods and mountain, load crates on / buy from the trade ship (when the ships come), deliver
  customers' orders, sell to spirits at night, fill neighbours' requests, feed the animals, care for plants. Each counts
  from the list's start (lifetime counters; sales while away don't count).
- The chapter card shows them ("Orders of the day · 14:32 left"), each green once done (no claim of its own); all done
  within the day: "open your reward pack" (claimable after the day turns too: a pack earned is never lost; the next list
  waits for it). The pack: normal 70%, fine 25%, grand 5%: coins (500 + 40/level, ×2, ×3), kokorozuke (15/40/90),
  2–4 materials, one to three decorations (finer ones for the better packs), and land deeds in a grand one. PackCard
  shows it: its colour, turning rays (sparkles for the better ones), each thing coming out of it in turn.

## D673 — The orders of the day also ask for what the town still lacks; night fishing's needs larger (14 Dec 2026)
The owner: "the end-game challenges also add what the player hasn't done: missing stalls, pens, factories; build what
is missing, upgrade all to the top level, hire staff; a full farm, full plots, every factory, pen, stall, restaurant and
store, all upgraded; every wild animal; decorate the farm, the farmhouse and the market, cozy; the whole fishing
collection". Besides the everyday trade, each day's list has up to two growth challenges, measured from the town as it
stands (DailyOrders.measure): build a farm building of a kind not built yet; build a kind of shop, restaurant or
attraction not built yet; upgrade a place one level (below its top); hire a seller for a place with none; buy 2 more farm
plots; catch something never caught (the Fish Book) or a wild animal never caught; raise the market's atmosphere;
and, often, place decorations (market and farm) or furnish the farmhouse. Day after day they lead to a full, upgraded,
staffed, cozy town and a complete collection.
And (Old Tetsu's night fishing needs): "the icons are too small to see": the needs' pictures are 34 px now.

## D674 — The 55 new catches modelled (not rendered yet) (14 Dec 2026)
The owner asked for the new catches "drawn in the realistic style of our fish"; renders wait until the owner isn't
playing (Blender lags the Mac). tools/blender/item_icons_real.py now builds all of them: 28 fish as D303's real fish
(SPECIES entries for fish2: each its own body profile, back/side/belly colours, scales, spots or marks, barbels,
adipose fin, spines: the eel and the loach long and low, the catfish broad-headed, the flounder and halibut deep and
flat, the puffer round, the koi orange and white, the snow-white koi with its red crown, the golden ayu gold), and the
creatures and junk part by part (the crab, prawns, frog, turtles, salamander, snails, mussel, abalone, moss ball, squid,
urchin; the sandal, driftwood, broken umbrella, koban, clog, hairpin, sunken lantern, pearl in its shell, kelp, glass float,
anchor, treasure chest). NEW_CATCHES lists them for one render run.

## D676 — The tests brought up to today's game; the trap's catch; fonts and line icons for the catches (14 Dec 2026)
The full run after the evening's work (the owner stopped playing): 434 passed, 11 failed; now all 445 pass.
- Real fixes: a fish trap gave a water's cheapest catch (junk now) or its dearest (a legendary, three at once): it rolls
  like the helpers now (CatchRoll.HELPER), three of a common catch or one of anything rarer. The Chinese font rebuilt
  for the new fish names' characters (subset_cjk_fonts.py). Line icons for the 55 catches (line_icons.py; the
  generator would have deleted the hand-made icons it doesn't know: only the new ones were kept). A temple-wish line
  showed "kokorozuke" by its number: its sign now. Vietnamese "%d meadows left" no longer reads as money.
- Tests that described behaviour changed on purpose: the fishermen (D656: Old Tetsu's own test now: hire, basket,
  collect, level 2 to the storehouse, night fishing's price), catches by rarity (D662), ready notices (D629), trees
  anywhere on the player's land (D630).

## D675 — A name banner over every building, glowing at night (14 Dec 2026)
The owner: "all stalls, stores, restaurants, attractions and factories need a banner with their short name and the icon
on top, glowing at night, so the player knows what the building is; even the pharmacy, the land office…; translated".
NameBanner: a lacquer plate with a thin gold edge floating over the building (above its roof and emblem), facing the
camera: the picture (a shop's goods, a farm building's own icon) and its short name, translated by the Label3D (rebuilt
to the new width when the language changes). At night a warm halo behind it and the name in lantern gold. On every market
place but homes (stalls, stores, restaurants, attractions), every built farm building (factories, pens; not a
construction site), and the services (pharmacy, guard post, land office, the temple, the Inari shrine). Seen in captures
(docs/screenshots/banners); all 445 tests pass.

## D677 — The weakest catches redrawn more realistically (14 Dec 2026)
The owner: "the catches' art isn't realistic like the crops, trees and our fish: redraw them, make them look real". The
new fish already matched the old ones (fish2); two marks read as blocks and are gone (dace, horse mackerel). Redone
part by part: the crab (a broad domed shell with its grooves and notched front, two-fingered pincers with dark tips,
jointed tapering legs, stalked eyes, red above to cream below); the three turtles (a carapace of scutes laid on the dome
in rings with darker seams, a scaly head, jointed legs with claws or flippers, the soft-shell's smooth leathery dome and
snorkel snout); the koban (a hammered gold oval with a raised rim, fine grooves and two stamped seals). The prawns,
squid, frog, eel and glass float were redone in D674.

## D678 — Every creature and junk catch rebuilt from real shapes (14 Dec 2026)
The owner (the prawns, frog, turtles, salamander, snails, shells): "not enough detail; all of them, not just these:
compare with the real ones and redraw them all, as real as possible, don't worry about the cost". New tools in
item_icons_real.py: `tube` (a smooth body lofted along its own path with a width and height profile and a surface
shape: segments, folds, ridges, scutes), `spiral_shell` (a gastropod's shell growing as it winds, whorls resting on each
other), `valve` (a bivalve half with its umbo and growth rings), `_limb` (jointed, tapering, darker knuckles). Rebuilt:
the prawns (carapace, saw-edged rostrum, stalked eyes, six abdominal plates, fan tail, jointed legs, swimmerets, whips),
the tree frog (sloping body, gold eyes, stripe, eardrum, folded legs, toe pads), the giant salamander (flat head, skin
folds, paddle tail), the pond snail and turban shell (true spirals, the turban's shoulder spines), the pearl mussel and the
pearl, the abalone (ear-shaped, respiratory holes, nacre rim), the urchin (260 spines), the moss ball (tufted surface),
the squid (mantle, fins, eyes, arms with suckers, clubbed tentacles), the turtles (domed carapace with sunk seams,
plastron, scaly neck and legs or flippers, claws), and the junk: a braided straw sandal, silver driftwood, the torn wagasa,
the worn geta, the caved-in chochin, the kombu tangle, the netted glass float, the grapnel anchor with rust and barnacles,
the treasure chest. (A face-winding mistake in the first try showed their insides; fixed before these renders.)

## D679 — The catches lit and finished as a photo would show them (14 Dec 2026)
The owner: "it still looks AI-generated: more detail, shapes like the real ones". The paint step now finishes every catch
(the 55 new and the six old: ayu, carp, sea bream, octopus, clams, nori) with: ambient occlusion traced from every vertex
(14 rays: dark between legs, under shells, in seams), cavity (creases darker, ridges and edges lighter), a wet gloss
toward the icon camera on skin, shell, nacre, pearl and glass (GLOSSY per catch; every fish body), and fine skin
roughness on the bodies (warts on the salamander, scaly legs on the turtles, grain on the frog and prawns, the
driftwood's worn grain). item_icons_real.py: _real_light, ICON_VIEW, GLOSSY, tube(rough, gloss).

## D680 — The tree frog rebuilt (14 Dec 2026)
The owner (the frog): "this looks weird". Its stuck-on mouth rod, stripe sticks, throat ball and pipe legs are gone: one
compact smooth body (narrow rump, broad flat head, a rounded snout, cream underneath), its dark eye stripe and the pale
line under it painted on the skin (a new "frog" pattern), big green-lidded eyes high on the head showing the gold iris
and black horizontal pupil on their outer side, hind legs folded tight (thigh, shin, foot, five toes with pads), short
bent front legs.

## D681 — Hiro is ヒロ in Japanese; day-order sales sized to the town (14 Dec 2026)
The owner left both to me. Hiro's Japanese name is ヒロ everywhere (his line already says ヒロです; a young helper's name in
katakana; the voice script regenerated). The orders of the day: selling at one kind of place asks (20 + 4 a level) for
each place of that kind the town has (a street of five vegetable stalls: five times one stall's); selling anything asks
(40 + 6 a level) for each two places the town has. So the targets grow with the town, as the owner's "sell 1000
vegetables" example implied, without asking a small town for the impossible. All 445 tests pass.

## D682 — The chapter / day-orders card folds (14 Dec 2026)
The owner (the orders of the day's card): "this should be foldable". A "-" / "+" button beside the "?" and the book
folds the list away, the title (the chapter, or the day's time left) staying. (Plain signs: the ▾ arrow wasn't in every
font.)

## D683 — Each of the day's challenges has its own reward (14 Dec 2026)
The owner: "a reward for each too, not just coins: it can be anything". Each challenge is given a reward when the list
is made, shown after its words ("· +6 Wood"): kokorozuke, materials, seeds, a farm item (fertilizer, a fish trap), now
and then a land deed, or a decoration. Done, its row shows Claim (daily_task_claim); claimed, a tick. The whole list
done still opens the pack.

## D684 — The hearts-full gift notice shows who gave it (14 Dec 2026)
The owner: "this notification should show the avatar too". Their face first, then the gift's picture (as D598's).

## D685 — The name banner is a real signboard on the roof, readable from both sides (14 Dec 2026)
The owner ("not the game's text UI: the banner is art, and both of its sides readable"): NameBanner is now a kanban built
in the world: two wooden boards in dark lacquer frames leaning together like a tent (so each face tips up toward the
high camera from its side), a tiled ridge cap, feet on the roof; each face carries the building's picture and its short
name in ink (translated by its Label3D). Squared to the map whatever the building's turn, so from each of the camera's
four corners one face is read at an angle; never wider than the building. At night two paper lanterns at its ends glow
and the boards are lit warm. Seen on the land office (docs/screenshots/banners/j3_office_building.jpg).

## D686 — Never an id with "_" shown; building names for every kind (15 Dec 2026)
The owner ("no tea_roaster yet": "an error name with '_': check everywhere, I don't want to see it anywhere"):
GamePlay.building_name gives any building's translated name (store-bought farm buildings, the farm's own buildings from
its layout, market kinds), used by the order reasons, item cards and day orders; the farm's own buildings are "bought at
their place on the farm", not in Tama's store. Every name lookup that fell back to the bare id now falls back to
GamePlay.plain_words (Tea roaster, never tea_roaster). A probe (tools/smoke/crash_probe.gd) on a copy of the owner's save
ran the day orders' "?" and the farmhouse's Place: neither crashed.

## D687 — Each building's sign on its roof, in its own old-Japanese style (15 Dec 2026)
The owner: "the banner sits on the rooftop with the iconic picture included, not floating, and they don't look the same:
each fits its building, like real banners of old Japan". NameBanner stands on the ridge (feet on it, no gap), runs along
it, sized to the roof, carries the building's picture and name on both faces, and replaces the old emblem board. By kind:
a shop's wooden kanban under a tiled cap; a restaurant's indigo noren on a bamboo pole; a farm workshop's charred board
with a straw rope; a service's black lacquer, gold frame and letters, small gable; an attraction's vermilion frame with a
torii-like beam. Lanterns glow at night.

## D688 — Challenges get their own button, book and guides; Chapters shows its check (15 Dec 2026)
The owner: "fix this UI" (the card's three buttons each a different look); "show what finishing them all gives"; "when
the chapters are done, show the done check on the Chapters button; the challenges have their own button like Menu and
Chapters"; "clicking a challenge opens its guide like a chapter's; the challenges' book button shows the challenges'
book". The card's "?", book and fold are one look (round, line icons: help, book, minus/plus). Story over: Chapters
wears a check and opens the chapters' book; a Challenges button shows or hides the day's list; the list ends with what
finishing it all gives; a challenge row (and "?", for the first not done) opens its guide (what it asks, progress,
reward, how to do it, Claim); the book button opens the challenges' book (Today, Past days from GameState.day_log, and
what each pack can hold, with its odds).

## D689 — The waters fish on and on (15 Dec 2026)
The owner: "the waters can be fished continually, no cooldown". A water part never rests (only a pond's spot does); the
helper's rod isn't drawn on the farm while the player is elsewhere (it spammed errors).

## D690 — Old Tetsu catches what the player orders, from their Fish Book (15 Dec 2026)
The owner: "the player can only order what is in their collection book; the fisherman's level decides how many kinds at
once, so the player has to fish to fill the book". His card shows what he's catching and "What to catch": his water's
catches as cards: those caught by the player can be chosen, up to 1/2/3 kinds at levels 1/2/3; the rest show "？ ·
Catch it yourself first". He catches one of the ordered kinds each time (no order: his usual mostly-common catch).

## D691 — Land deeds: their card from the land office, and where they come from (15 Dec 2026)
The owner: "where do I get land deeds? Clicking one in the land office should open its details like other items". The
deeds count in the office is clickable (its item card, like every item's); the card says they buy more market land
(not rent: D663) and where they come from: found now and then (harvests, workshops, customers, gathering: Materials
DROPS), the day's challenges' rewards and the grand reward packs.

## D692 — The settings in sections (15 Dec 2026)
The owner: "make a better settings window, with sections". Settings opens wider, the game dimmed behind it: a column of
section tabs at the left (General: language; Sound: master, music and sounds as sliders that start where the player
left them, with their percent; Graphics: quality, reduce motion; Gameplay: relaxed orders, weather tips, the day's
record closing by itself; Controls: every key, reassignable; Developer in debug builds), the chosen section at the right,
Back below. (The sliders used to start at the defaults whatever the player had set.)

## D693 — The catch card in our own Japanese style (15 Dec 2026)
The owner: "the rare-catch celebration UI needs to be our own art, Japanese style: redraw it". FishCatchCard is a sheet
of washi (deckled edges, fibres, a soft shadow), an ink-brushed border (a gold band inside it from rare up), the catch
on an ink-wash ensō, its name in ink, a red hanko seal with its rarity's kanji (並 良 稀 極 伝) beside the rarity and kind,
its price, "New!" stamped in red, a little crooked. From rare up the sheet pops in from a tilt, sakura petals drift down
the screen, and from epic up gold leaf falls with them (the light rays are gone; PackCard keeps its own).

## D694 — Fishing in first person: the rod, the float, the catch pulled up (15 Dec 2026)
The owner: "a better screen for fishing: first person, with the rod, and the fish when it's pulled up". Casting puts the
player's own eyes on the shore (a camera of the cast's own, the HUD away), looking down the rod from the bottom right
of the view to the float; the shadow, nibbles and bite play out there. A strike in time brings the catch up out of the
water on the line toward the player, swaying, a splash under it (its picture), then its card; the player's own view and
the HUD come back when the line is in. (Captures: docs/screenshots/fpp_wait.png, fpp_catch.png.)

## D695 — The forest and the mountain change every day: forage, digs, a hidden chest, a kodama (15 Dec 2026)
The owner: "make the forest and the mountain better, more interesting to play; check Stardew Valley, how it draws players
back". What brings Stardew players back to its woods each day is that they are never the same: fresh forage lying about by
the season, artifact spots wriggling in the dirt, hidden things, a shy spirit to meet. WildsRules (src/features/wilds)
makes each game day (once, a request): 8 wild things lying about the forest and 8 on the mountain (by the season: bamboo
shoots, mugwort and ume in spring; berries in summer; matsutake, persimmons, chestnuts and kiku in autumn; yuzu in winter;
moss and honey any time; 1 in 12 a rare one: a whole honeycomb in the forest, ancient tea on the mountain), picked by hand
with one click; 3 twitching mounds in each, dug with a shovel (clay, iron, stone, moss, a lost kanzashi; rarely a gold
koban or a land deed); one hidden chest (coins, kokorozuke, materials) in one of the two; and 2 days in 3 a kodama in
the forest who bows and leaves kokorozuke and a seasonal gift. WildsView shows them on glowing rings (gold for rare);
everything is on dry, gentle ground. Saved in GameState.wilds; tests/unit/test_wilds.gd.

## D696 — The challenges card: rewards as pictures, the pack on top, a scrolling list; the guide fixed (15 Dec 2026)
The owner's screenshots: "remove this button: the Challenges button folds it"; "it should scroll when it overflows, never
run off the screen; each task's reward a clear icon at the right, clicked to claim like the coins in the chapters; the
pack reward on top with its claim button"; the guide: "why does the text wrap for no reason? the reward info here too";
"clicking the pack reward opens its details". The fold button is gone. The card's rows scroll inside it, taking at most the
room above the order rings. Each task's reward is a 40 px round button at the right of its row (its picture, "+n"):
dim until done, then lit and pulsing, a click claims it; a tick once claimed. The day's pack is the first row (done of
all, its button lit to open the pack once earned); a click on it opens the challenges book on Reward packs, which now
shows today's progress (and its Open button) and, per pack, how often it comes and what it holds at the player's level
(coins, kokorozuke, materials, decorations, land deeds). The task guide: the steps fill the page's width; a Reward section
(its picture, what it is, claimed or not, Claim); a line about the day's pack with "What's in it". The guide that showed
one task's tab over another's page: the day had turned over while it was open; it now opens again on the new day's list.

## D697 — Every building its own sign (15 Dec 2026)
The owner: "you only redrew the land office's; redraw them all: each building its own style, its short word translated
and its iconic picture; square, rectangle… by what the building is". NameBanner has ten shapes (kanban, square, tall,
round, noren, chochin, fan, nobori, sugidama, umbrella) and DESIGNS gives each building its shape and colours: the
izakaya and yakitori a big red paper lantern, the lantern shop a cream one; noodles, sushi, gyoza, oden, okonomiyaki,
takoyaki, tempura and the bathhouse noren in their own colours; fans and kites a half-open fan; dango, taiyaki and
kakigōri flags with their kanji; the sake shop a cedar ball; the umbrella shop an open umbrella; tea, sweets, imports,
the pharmacy, the inn and the school a tall standing board; fortune, goldfish, charms, masks, flowers and the rest
pavilion a round board; pottery, tofu, the fishmonger and the guard post a square one. The ryokan has a sign now. Farm
workshops get one of four shapes by their id (pens keep the straw-roped board). Names are Label3D (translated).

## D698 — The catch card: the catch in the middle of its ensō (15 Dec 2026)
The owner: "the item caught in the centre of the circle; the 'a … catch' heading not over the circle". The ensō is drawn
round the picture itself (its own control under the heading), so it is always centred and never under the words.

## D699 — Fishing mode: asked first, stays until Quit; fish-shaped shadows of every size; the float on the water (15 Dec 2026)
The owner: "the shadows of different sizes, even giant; a Quit button in fishing mode, only quitting when it is clicked,
otherwise staying even after a catch; clicking the water shows a modal to start fishing; the shadow needs a tail; the
float looks like it floats in the air". Clicking a water part (or a spot) opens Go fishing? (the water, how many of its
catches are in the Fish Book, the rod's uses; Start fishing or ✕). Fishing then goes on cast after cast in first person
until Quit fishing (top right) or Esc, or the rod wears out; right-click reels in and casts again. The shadow is a fish
seen from above (head, side fins, a narrowing body, a forked tail; its tail sways), each a little bigger or smaller
than its size class, and a legendary huge one shows giant. The float bobbed round the cast node's own height (above the
lower water); it now sits in a holder on the water's surface. The catch comes up hanging from the line, head up.

## D700 — The river's ducks are the owner's mallard (15 Dec 2026)
The owner: "the duck in fishing mode looks weird: use the multicolour duck model I sent". The mallard (art_source/ref/
"duck 3d model.glb", green head, white collar, chestnut breast) cleaned and sized by animals_tripo's loader, set low in
the water, exported as assets/models/animals/mallard_a.glb; RiverLife's ducks use it (the old duck_a blob retired).

## D701 — Old Tetsu: a bag of 12 a trip, sent out any time; delivery at level 3; his catch on his line (15 Dec 2026)
The owner: "the selected catch isn't clear: highlight it, and show the selected catches here too; notify when Tetsu is
ready to collect (12 catches); hire Tetsu as often as wanted, any time, no cooldown; he stops with 12 fish in his bag;
at a low level or with no stall, store or restaurant needing fish yet the player collects them, otherwise he walks to
each one to deliver while his bag has fish; the player can collect while he walks (a fish icon on his head); when
fishing show the fish caught on the rod and line". One hire is a trip: he fishes into his bag (every level) until it
holds 12, then rests. "Send him fishing again" (60 coins; the first hire 300) any time he is resting and his bag is
emptied. A full bag: at level 3, if a place takes one of his fish, he walks round them (tetsu_hand moves the fish to
the storehouse, stock shelves it); what is left, or at level 1–2 all of it, waits for the player, with a notice that
takes them there. A fish and n/12 float over him while his bag has fish; a click collects them, even on his round.
His rig strikes only on a real catch, the fish hanging from his line, swaying (bites without one are nibbles); his rod
rests while his bag is full. His card lists the chosen catches as pictures; in What to catch the chosen cards glow green
with a tick. Levels: 2 quicker and two kinds to order, 3 quicker still and the delivery round.

## D702 — The wilds' finds named on hover; a real chest; the kodama alive (15 Dec 2026)
The owner: "also do what you didn't fix". The forest's and mountain's finds name themselves by the mouse (their tooltip).
The chest is an old travelling chest (planked body, rounded lid, iron bands and corners, brass lock, a red cord). The
kodama rattles its head now and then, says a few words over it, and when met bows, hops and fades away.
(D697, after the captures: the ridge is found from the building's own wide, low parts (its roof slopes and ridge beam),
not its whole box: the roof mascots (the big daikon, the dango skewer, the matcha bowl) and overlays (the sale bar)
had lifted the signs far above the roofs. With a mascot the sign stands beside it along the ridge, a little smaller.)

## D703 — An order's notice shows what to get and goes there (15 Dec 2026)
The owner: "this notice needs a clear icon; a click goes to the right place and opens the store at the exact section,
the card the player has to buy blinking". An order that can't be delivered tells its first missing good's fix
(short_fix, the steps why_short follows): its picture beside the customer's face; a click opens Tama's store on the tab
(seeds, trees, factories, animal pens, waters) with that card blinking gold and scrolled into view
(CatalogWindow.highlight), or goes to the farm's own building site (the camera on it, glowing), or opens the workshop.

## D704 — Old Tetsu hired for 30 game days (15 Dec 2026)
The owner: "no paying Tetsu to fish again, we hired him; but ×3 his price, hired for 30 days (game time); hire as much
as wanted while he's there; with 12/12 he walks to every stall, store and restaurant until all is delivered; all full:
he waits; the player can collect too". A hire is 900 for 30 game days (hired again any time, the days added on); while
hired he fishes whenever his bag has room. A full bag at level 3 goes round every place that takes its fish (up to 12
stops); if nothing could be shelved he waits and tries again a minute later. Saves from before have their 30 days start
at his next catch. His card: Collect (whenever his bag has fish), days left, Hire 30 more days.

## D705 — Staff fill the empty places of a list when changes are allowed (15 Dec 2026)
The owner: "with staff, an empty place on the list and the allow-changes switch on, they should fill the empty places
too". seller_swap with no "out" fills a free place (the place's room per good), the dearest good the storehouse has for
it, one a turn.

## D706 — Hide on the front view (15 Dec 2026)
A Hide button (and H) on a place's front-view card; an eye at the corner brings it back. Photos are taken without it.

## D707 — A claimed reward's tick no longer looks clickable (15 Dec 2026)

## D708 — The port can be bought (15 Dec 2026)
The owner: "a bug buying this land: old code; we buy the water in parts now". The D92 rule that the port needs the sea
opened (buy and rent) is gone.

## D709 — One pop-up at a time, the one under it back after (15 Dec 2026)
The owner: "the language list opened behind the settings; check one modal at a time for the whole game: while one is
open no other shows over it, and closing a child brings the mother back". ModalGate.join keeps a stack: a new pop-up
makes the one showing step aside (hidden); when it goes, the one under it shows again; one hidden by its own code (a map
toggled off) is never brought back by the stack. Every pop-up that joins the modal group (windows, cards, pickers,
books, the map…) follows it. The card picker joins it and always sits a layer above what opened it.

## D710 — Settings as tall as what it holds (15 Dec 2026)
The panel no longer keeps a fixed 540 px: it fits its sections (centred, both ways) and shrinks back.

## D711 — The fish shadow: the old soft oval with a blurred, forked tail (15 Dec 2026)

## D712 — Land deeds from the town hall (15 Dec 2026)
The owner: "the town hall is where the player requests land deeds: materials, coins, kokorozuke and a wait; so the
drops of deeds less". Click the town hall: one deed a request (coins 1200 + 400 a deed issued, kokorozuke 15 + 5 a
deed, 8 planks, 10 stone, 4 iron ore, 4 rope; 15 minutes); a notice when it's ready; Collect. Drops made rarer: the
farm's material drops (weight 6 → 2), a challenge reward (6% → 2%), the grand pack (2 → 1), digging in the wilds (3 → 1).

## D713 — The sign under the building's roof figure, one piece (15 Dec 2026)
The owner: "the daikon on the roof belongs to the building's art, and so does the banner: it should include that
figure, centred and attached; only the words change with the language". A building with a roof figure (the small
things standing above its ridge) has its sign centred under it, the figure lifted to stand on the sign's top; the sign
then shows the name only (the figure is its picture).

## D714 — Staff name tags bigger and outlined; night helpers' tags over them (15 Dec 2026)
Staff plates are 1.375× with their words outlined in warm light, so staff read apart from customers. A night helper's
tag counted the float twice (its height and its model's): now over their head.

## D715 — Both hands: holding, eating, arms at rest (15 Dec 2026)
The owner: "both hands empty, the right holds what was bought; the right holding an umbrella, the left holds it; food and
drink in the hand, not a box; a sitting hold and an eating pose; the idle and sitting arms closer to the body". HandHold
has a hold for each hand; hold_item picks the right, or the left when the right is busy (a customer who came with an
umbrella now shows what they bought in the left). Food and drink bought are held, with no paper bag at the hip. Seated
customers bring their bowl or cup to the mouth and down. An empty arm of a character standing or sitting still rests
half way closer in by the body.

## D716 — "The town has one already" was the lost-and-found's (15 Dec 2026)
The notice the owner saw came from a customer dropping something when enough lost things lay about already (refused
"limit"), asked through the player's own request path, so its refusal was shown. The world's own requests (a customer's
drop, Old Tetsu's catches) are asked quietly now.

## D717 — Old Tetsu's round goes to every place; hired again only when his days are up (15 Dec 2026)
The owner: "some level-3 Tetsu don't deliver (old code?); a full bag walks to all the stalls, stores and restaurants,
not just one; don't show 'hire 30 more days': only when his contract has run out, when he says 'hire me again', with a
notification". His round visits every place that takes any of his fish, the nearest next, while his bag has some. His
walk always goes: the dry way, else the town's paths (from his seat at the water's edge the dry way was often empty and
he never left). A place takes his fish when it sells that kind or cooks with it; with none in the market (the owner's
save has no fishmonger, sushi or fish dish yet) the player collects, as told. His card shows Hire only when his 30 days
are over; then he says "My 30 days are up. Hire me again?" and a notice says so once.

## D718 — Settings → Back keeps the menu whole; the in-game menu is a pop-up of the stack (15 Dec 2026)

## D719 — Notices about a thing open the storehouse on it (15 Dec 2026)
A rare seed left by a customer opens the storehouse's Seeds with it blinking; a found thing opens All with it blinking;
a hearts-full gift opens Decorations with it blinking (CatalogWindow.highlight, scrolled into view).

## D720 — The job picker tells who works each job, by day and by night (15 Dec 2026)
Each job card in the picker has a line "Staff now: n by day · n by night" (a night helper counts at night, a day one by
day, a tsukumogami both), so the player knows before choosing.

## D721 — Order reasons right about the farm's own workshops; the order keeper rushes what is queued too (15 Dec 2026)
The owner: "wrong: the player has the tea roaster, the goods just come late; the order keeper allowed to rush has to use
it". The farm's own workshops (the tea roaster, the sweets kitchen…) are always there; only a bought one (FARM_BUILD) can
be missing. A good being made, or waiting in a workshop's queue, is told as "being made at the …: ready in m:ss" (or
"ready: collect it"). The order keeper's rush now covers what the orders need and what those are made from (two steps),
and a workshop's batch whose queue holds one of them.

## D722 — Order takers and keepers: the room for orders, the farm's first, reserved goods, rushing for room (15 Dec 2026)
The owner: "order takers take first what is available on the farm, else any; the order keeper allowed to rush prepares:
goods in stock go to the order at once, reserved, so other staff can't use them; no free plot or factory slot: rush the
plots and slots to make room for the order's goods, then rush those; trees too; what the keeper makes, other staff
can't touch until the order is delivered or runs out; the number of orders taken depends on the takers and keepers
(2 takers and 1 keeper: 4; 2 and 2: 5…), at most 4 takers and 4 keepers, at least 3". MarketRules.order_room: 3, or one
more than the takers and keepers together (4 of each at most counted), a bigger room bought before kept; at most 4
keepers (too_many_keepers). Takers score an order whose goods are all in the storehouse (beyond what orders hold) first,
then by how many are. A helper other than the order keeper can't use goods the orders hold in a recipe (sellers already
couldn't shelve them). The keeper, allowed to rush, rushes what the orders wait on and what it is made from; with no
free plot for a needed crop he rushes and harvests a plot growing something else; with a needed good's workshop full,
its batch is rushed and collected; then plants or starts the good and rushes it on his next turns.

## D723 — Old Tetsu's own window (15 Dec 2026)
The owner: "make a proper modal for Tetsu". A window with his portrait: Old Tetsu (level, days left, day or night,
his bag fish by fish, Collect, Hire when his days are up, training), What to catch, Night fishing (have / need, Teach).

## D724 — Staff appear at once; a moved building's staff and water move with it (15 Dec 2026)
The owner: "a hired staff should appear right away; moving a building with staff or water in build mode, they move right
away too". A hire, a job change or a dismissal shows the staff at once (staff_refresh_now); a building set down in
build mode re-places its sellers at its counter; the lantern's streak on the water follows its piece.

## D725 — Shops: stalls, stores and restaurants in one section, with a filter (15 Dec 2026)
The owner: "put stalls, restaurants and stores into the same section called Shops, with a filter on top; from now on I
call them shops". The market's Build catalogue has one Shops section; chips on top (All, Stalls, Stores, Restaurants)
filter it (BuildShop._section_cards: any section whose cards carry a group).

## D726 — Eating and drinking customers sit, anywhere free, one to a spot (15 Dec 2026)
The owner: "shops for eating and drinking have seats: after buying, the customer sits there and eats or drinks what
they bought; all full, they go somewhere else with a seat; never two in one spot". A shop with seats, or whose shelf
holds made goods (food, drink), sends its buyers to sit (eat_in). The seat: their shop's own first, else the nearest
free seat of any shop or any bench in the market (was within 14 m). A seat standing in the same spot as a taken one
(within 0.6 m) is never given.

## D727 — An order's "can't be delivered" notice told once (15 Dec 2026)
The owner: "why does it keep sending this notification?". The reason's countdown changed every second and each change
was told again. A reason is told once (its numbers aside), and not at all when what the order lacks is being made or
queued: it comes by itself.

## D728 — Signs on the highest roof (15 Dec 2026)
The owner's town hall: its sign stood half inside its tall upper roof. The roof is now the wide parts that start high on
the building, whatever their height, so the sign stands on the highest ridge.

## D729 — Taken orders read clearly (15 Dec 2026)
The owner: "make this look better, more logical". Each good shows have/need with the have never past the need ("1/1 ✓",
green; short in red); under the goods one line: "Ready to deliver" or "Still missing: …"; the time left with its clock;
the reward under a "Reward" heading; Deliver lit only when it is ready.

## D730 — Waiting seats and eating seats apart; waiting, serving and eating times (15 Dec 2026)
The owner: "the seats for waiting and for eating separate, in the art and the code; eating and drinking ×1.25; an upgrade
of the shop: longer waiting, shorter eating, shorter serving; the waiting time is the time in line until their turn,
then it no longer matters; then serving, then eating; waiting run out: they leave". A shop with seats has a waiting bench
beside its line (as many places as its seats, at least two; a 待 plaque), used only by those queueing (keys "wait:…");
its eating seats (each with a little red lacquer tray table) only by those eating or drinking. Patience runs only while
someone is ahead of them, and is 10% longer a level of the shop; eating and drinking take 1.25× as long, 8% less a level
(to 60%); serving was already quicker by level (12% a level).

## D731 — The order keeper rushes just enough (15 Dec 2026)
The owner: "he keeps rushing duplicated things; what he makes is the orders', so just enough for the orders in time".
What is on its way now counts the animals eating or ready to collect; the keeper rushes from what the orders lack right
now (all they want, less what is stored and what is ready to collect), and an ingredient only when it is short too; one
thing a turn, so a rushed hen's egg is counted before anything else is rushed.

## D732 — Old Tetsu a minute a catch (level 1; 50 s at level 2, 40 s at level 3).

## D733 — People sit on the seat, not on the air beside it (15 Dec 2026)
The owner's screenshot: a customer sitting on the air beside a bench. A bench's, chair's or stool's seats were saved as
points in the world when it was placed; moved in build mode, the piece left them behind. They are kept in the piece's
own space and read from where its model stands now (probe: a bench moved 3 m, its seat moved 3 m).

## D734 — A shop's own stools are seats (15 Dec 2026)
The owner: "this stall sells food: why don't they sit and eat?". The stools that come with a building's art are read
from its model (Seats.collect, before the merge) and kept in its space: a food or drink shop's buyers sit on them to
eat, its own first (seen on the owner's save: buyers took the stalls' own stools).

## D735 — Eating seats only at food and drink shops (15 Dec 2026)
The owner: "the vegetable shop should only have waiting seats: it doesn't sell food or drink; only food and drink shops
have eating seats". A shop is for eating or drinking by its kind (sweets, tea, sake, gyoza, noodles, oden, okonomiyaki,
takoyaki, tempura, grills, kakigōri) or when it cooks; restaurants seat their diners as before. Any other shop's bought
seats and own stools are waiting places for its line only; the tray tables and eating seats appear only at food and
drink shops.

## D736 — Seated customers face out (15 Dec 2026)
The owner: "they sit facing outside". At a shop's eating seats, its own stools and its waiting seats, customers sit
facing away from the shop, toward the street (as restaurant diners already did); the tray table stands before them.

## D737 — Seats drawn to fit (15 Dec 2026)
The owner: "the seat art needs fixing" (a bench model with cushions crossing the sitter). Every shop's and restaurant's
seat is drawn where its sitter sits: a round wooden stool (its top at sitting height) and a little red lacquer tray
table before them, both facing out; the waiting bench is a plain wooden bench running across the sitter, with its 待
plaque. (Seen on the owner's save: the tea house's stools and tables.)

## D738 — Night sellers at a counter not too big (15 Dec 2026)
The owner: "the seller is too big: it covers the seats". A night spirit selling at a shop is at most 1.3x (2.5x on the
farm stays); its name plate follows its float, not counted twice.

## D739 — What no shop takes is marked in Tetsu's What to catch (15 Dec 2026)
The owner: "this Tetsu doesn't go to deliver his fish: why?". His bag held 12 pond turtles, which no shop sells (a
creature): with nowhere to take them he waits for the player to collect (told by the bag-full notice). In What to
catch, a catch no shop in the market takes reads "you collect" (its tooltip says why), so the choice is clear.

## D740 — Round buttons stay round (15 Dec 2026)
The owner: "fix this UI" (a window's ✕ stretched into an oval in a tall title row). Every round button keeps its circle,
centred in whatever row holds it (Icons.round_button).

## D741 — A moved shop's seats move with it (15 Dec 2026)
The owner: "moving the shop, its seats stay". A shop's seats are drawn again when it stands somewhere else (its place
and turn are part of what is drawn).

## D742 — A moved pond's water, and all a moved thing's art, move with it (15 Dec 2026)
The owner: "moving the fish pond, its water stays; check everything: when moved, all the art attached moves too". The
pond's hole in the ground over its bed follows its model (PondLife.moved); the grass a building cleared grows back and is
cleared where it stands (PlaceBase.moved, called from build mode's set-down and its undo). Already following: its sign,
fence, bees, workshop life, glow points (kept in its own space), its lantern's light on the water (D724), its seats
(D741), its sellers (D724), a bench's seats (D733).

## D743 — A "Sell …" challenge says where to sell it, and how to get it (15 Dec 2026)
The owner: "this isn't clear: which shop do I sell it in?". The guide of a Sell challenge has "Where to sell it": the
player's own shops that sell it (picture, name, how many on its shelf, Open: its Setup), else the kinds of shop that
would (built in the market's Shops); then how many the storehouse has, with how to get more. That hint now knows a
crop's season ("plant it in autumn…" when out of season) and the wild things (matsutake, bamboo shoots, berries…:
"or gather it in the forest or on the mountain").

## D744 — Challenges never ask for a crop out of its season (15 Dec 2026)
The owner: "it's a seasonal good that doesn't fit the season". A "Sell …" or "Grow …" challenge never names a crop
whose season it isn't, unless the storehouse already holds enough for it (from the next day's list on).

## D745 — The drawn eating seats first; the art's stools only when there are none (15 Dec 2026)
The owner: "why do they sit on the art instead of the eating seat?". A shop's own stools (part of its model) are used to
eat only when it has no eating seats of its own; with seats bought, its buyers sit at those (stool and tray table).

## D746 — Every challenge's guide has a button to where it is done (15 Dec 2026)
The owner: "all of these need clearer instructions, with an Open to the place; to buy: the right store, the right
section, the item's card blinking". Each challenge's guide has its "→" buttons: Upgrade (each of that kind the player
has: its Upgrade tab), Build in the market (the market shop's Shops, its card blinking), Build on the farm (Tama's
Factories or Animal pens, its card blinking), Make / Grow / Sell (Get it: where it comes from, short_fix), the waters,
the forest, Staff, the market shop's Decorations, the orders' lists, the farm, the market.

## D747 — A shop's card says how many the player has (15 Dec 2026)
The owner: "in Shops, each card should say how many the player has". Every market-shop card reads "you have N" (placed
and in storage), the "N built" tag not drawn over the kind's tag.

## D748 — Build challenges only for what can be built; the card found and scrolled to (15 Dec 2026)
The owner: "there is nothing called a goods stall; clicking, it doesn't blink the item or scroll to it". The town had a
"Goods stall" kind no shop piece builds: a Build challenge now only names a kind some market-shop piece builds, and its
button highlights that piece's own card. The blinking card is scrolled into view once the window has laid its cards
out (it was asked too early, before the layout). (Seen: the Noodle house far down Shops, scrolled to and blinking.)

## D749 — An old day's impossible Build challenge is swapped (15 Dec 2026)
The owner: "even with the shop built, I can't finish this task" (a goods stall: nothing builds it). Once a day, a Build
challenge for a kind no shop piece builds is swapped for one that can be built and isn't yet (its reward kept; if
every kind is built, it counts as done).

## D750 — Building materials are kept for building (15 Dec 2026)
The owner: "materials used for upgrades and the craft table can't be listed or sold" (asked: keep them for building;
craft shops' recipes changed to use no materials). Wood, bamboo, stone, clay, iron ore, moss, planks, nails and rope:
never on a shelf (refused; any already on one go back to the storehouse when a save loads), not in the storehouse's
Sell tab, refused by the sale rule. The 16 craft-shop recipes that took them use dye, cloth, dyed cloth, candles,
beeswax, charcoal and wool instead (tools/data/economy_data.py too). Caught bugs still sell.

## D751 — The animal keeper makes the feed and grows what the animals eat (15 Dec 2026)
The owner: "why doesn't the animal keeper plant, make the feed, collect what the animals need?". The keeper looked only
for a feed mill in the built list, where the farm's own buildings never are. Now: every pen's feed, wherever it is made,
made (only the feed) and collected; a crop the animals eat (rice, soybeans) planted when under 30.

## D752 — No Sell challenges for imported goods (15 Dec 2026)
The owner: "don't ask to sell imported goods: rare and hard". Sell challenges skip imported goods (and the import shop);
today's is swapped for another good sold before.

## D753 — A Build challenge opens the section its card is in (15 Dec 2026)
The owner: "it opens the right store and section, but the card doesn't blink" (a bathhouse). The button always opened
Shops; a bathhouse is in Services. It now opens the section that sells that piece (Shops, Boats, Homes, Services),
its card blinking and scrolled to. (Seen: the Bathhouse in Services, blinking.)

## D754 — The shelf's "Add from the storehouse" buttons say what each good is (15 Dec 2026)
The owner: "this should have a name". Each button reads "Name ×N" beside its picture, not only "×N".

## D755 — Tetsu's order is mixed into his usual catch (15 Dec 2026)
The owner: "with only 1 or 2 fish chosen, he still catches 12 of them" (asked: the chosen kinds mixed in). About half
his catches (ORDER_SHARE 50 in 100) are one of the chosen kinds; the rest is his usual catch. His order tab says so.

## D756 — "Hire a seller for X" opens X's own Staff tab (15 Dec 2026)
The owner: "this should open the shop, its Staff section". The button ("Staff · Goldfish scooping") goes to the
market, the camera on that place, its window open on Staff; the staff list only when the place can't be found.

## D757 — Goods on sale, and priority making on the farm (15 Dec 2026)
The owner: "in a shop the player picks goods to put first, so all customers buy them first, at least 10% off; the more
off, the faster it sells. A Toolkit button opens a window of all goods: put them on sale for the market, or have them
made with priority on the farm for coins: a quantity and how much faster, the faster the dearer; Instant for coins and
kokorozuke." Asked: a slider 10–90%; up to 3 goods on sale per kind of shop; a priority order jumps the queue, made
25/50/75% faster; "nights" = kokorozuke.
- **On sale** (`set_sale`, PriorityRules): 10–90% off in steps of 5, saved in `on_sale`. A good on sale is never passed by
  as too dear, comes first in a customer's picks (the most off first), and the more off, the more often a customer takes
  one more of it; a shop with a good on sale draws ×(1 + 2 × % off) people (90% off: ×2.8); the sale pays the discount.
  Each Setup row has a Sale button ("−30%" in gold when on sale) opening a slider sheet (SalePicker).
- **Priority making** (`priority_make`): any good a farm workshop on the farm makes; a quantity (in batches) and 25/50/75%
  faster or Instant. Costs coins for the time saved at 1.25× the Rush rate (at least 10); Instant also takes kokorozuke
  (one per 5 minutes of the whole time) and puts the goods in the storehouse at once. A priority order has its own
  extra place in its workshop (gold frame; not counted in the workshop's places, for the player or the helpers), one
  per workshop at a time (MakePicker).
- **Toolkit → Priority**: Market sale (every good the player has, on sale first, each with its shop and Sale button) and
  Farm making (every good the farm's workshops make, with Priority order…).

## D758 — Sales challenges sized to what the town can sell (15 Dec 2026)
The owner: "why does the number keep going up? It should depend on the level, the shops, the staff and the citizens"
(Sell 2029 goods asked; 364 sold the day before). It was (40 + level × 6) × half of every lot (homes and services too).
Now DailyOrders.sell_target: each selling shop (4 + level / 2), each seller there 3, each citizen 1 (first tried 8 + level, 6, 2: 918 for the owner's town, still too many) (a kind of shop: only
its shops and sellers). An old day's larger target is brought down to it, once.

## D759 — The Goods stall can be built; workshops named on the info card (15 Dec 2026)
The owner: "it should tell the name of the workshop; check everything else". The card says "The Dye house: bought at
Tama's farm store (Factories), placed with Build" (and the pen's own name). Checking the rest: 15 goods (eggs, honeycomb,
tsukemono, candles, cloth, wool, dye, charcoal, soap, beeswax…) were for a Goods stall nothing built (asked: add it).
The market shop's Shops sells a Goods stall (品, 90 coins, level 2), on the pottery stall's model until it has its own.
"Sold at" names only shops that can be built. The Priority window uses the workshops' own names too.

Priority making's least price grows with the speed (5, 10, 15 coins; Instant 20): a short job's 25/50/75% all cost 10
before (seen in the picker).

## D760 — Sale and Priority order open from the window, not the button (15 Dec 2026)
The owner's log on clicking Sale: "Lambda capture at index 0 was freed … Cannot call method 'get_tree' on a null value"
(sale_picker.gd:24). The window patches its rows in place, freeing the button the click came from; the sale sheet and the
priority-order sheet now open from the open window (else the HUD). My pictures opened the sheets directly and missed it.

## D761 — Challenges name the real shops; clearer steps (15 Dec 2026)
The owner: "what are grill places? The instructions aren't clear; check all the others". "Sell 19 goods at your grill
places" now names the kind of shop ("at your Yakitori stall"; two kinds: "Sweets store or Dango café"), and its guide
has an "Open <shop>" button for each of the player's shops of that kind (its Setup tab). Rewritten steps: sell by
kind (Setup fills the shelf, Staff gives it a seller), Build in the market (buy it in the market shop, then Build),
Hire a seller (that shop's Staff tab), Sell at night (after 7 pm; Staff: Hire for the night).

## D762 — The Priority window in sections, with filters; crops, orchard and animals too (15 Dec 2026)
The owner: "this window needs to be smarter: sections, filters; the farm too: priority for crops, the orchard, the
animals' goods". Six tabs: On sale (what is on sale, by kind of shop, n/3 each), Market (every good the player has, a
filter chip per kind of shop, a section per kind with "on sale n/3"), Workshops (a chip and a section per workshop),
Crops, Orchard, Animals. The last three list what is under way (how many plots, trees or animals, when the next is
ready) with Priority…: a sheet (GrowPicker) to choose how many (the soonest first, or All) and 25/50/75% faster or
Instant, priced like priority making (`priority_grow`: their time left shortened; Instant also takes kokorozuke).

## D763 — Restaurants and food stalls have Sale too (15 Dec 2026)
The owner: "what about restaurants and stores, should they have sale there too?" Stores already had it (their Setup
rows). A restaurant's or food stall's Ingredients tab now lists each dish on its own row with its Sale button, and the
Priority window's Market tab lists the dishes the player's kitchens cook ("cooked as it is bought"). The sale rules
already worked for dishes (sold first, the discount paid, the kitchen drawing more people).

## D764 — A restaurant's dishes show their price (15 Dec 2026)
The owner: "stores like this don't show the price". Each dish row in a restaurant's or food stall's Ingredients tab
shows its price like a Setup row (gold with ×N on a special); on sale, both show the sale price and the full one.

## D765 — Never a tiny picture of a good (15 Dec 2026)
The owner (a reward pack: Wild hare, Emperor butterfly and Pickaxe as 26 px pictures under their ×5 badge, the Hedge
laid out differently): "icon too small; I don't want to see this kind of UI error again". At the source, for every
caller: a good's tile (Icons.item_tile) is never under 44 px; a good's full picture beside a sentence (Icons.amount) never
under 32 px (line icons keep their size); the pack preview's pictures 40 px. The reward pack draws goods and decorations
alike as 52 px tiles, the name under each.

## D766 — The fishing boats import, export and take requests; Import shop customers ask (15 Dec 2026)
The owner: "the fishing boats should have import, export, import requests: the player imports goods and exports
their own, and asks for up to 3 goods for next time; at the import-export store customers come and ask, the player
accepts or refuses". Asked: the sea's catch and the imports; a list each visit; anything importable; 1.5× and sometimes
kokorozuke. The boats' window has three tabs: **Import** (the sea's common and uncommon catch, 6 each, sea bream 8 and
nori 10 as before, ×1.3 the price; the trader's imports 3 each at ×0.9; what was asked for comes three times as many),
**Export** (4–6 goods the player has made or grown, 3–15 of each wanted, paid ×1.3, a new list each visit; counts for the
day's export challenge), **Requests** (up to 3 goods, chosen as cards, for the next time the boats come in).
**Import shop** (ShopAsks): every 4 minutes at most, a customer walks to the player's Import shop asking for 2–5 of a
good the town has sold; the good shows over their head and the player is told. Give: handed over from the storehouse,
paid 1.5× its price, 3 in 10 times 1–2 kokorozuke too (counts for the day's requests challenge). Not today, or 10
minutes unanswered: they go.

## D767 — A restaurant's dishes in the player's order (15 Dec 2026)
The owner: "restaurants like this should have the numbered list too: what is first, and on sale, sells first". The
Ingredients tab lists the dishes in the player's order, a number each (tap: first), as Setup does; customers take what
is on sale first, then mostly from the front.

## D768 — A search box on the lists; the game's keys wait while typing (15 Dec 2026)
The owner: "all of these should have a search box; make sure typing in it works". Every Priority tab and every boats
tab has a search field on top: typing hides, in place, the rows, cards and section titles that don't match (the field
keeps the keyboard; the window never rebuilds under it while it has it; Esc leaves the field, not the window). The
game's keys (Controls.pressed) and the camera's panning wait while any text field has the keyboard.

## D769 — One Port window for all sea trade (15 Dec 2026)
The owner, on the trader ship's window: "why don't I see import, export, requests?" (they were in the fishing boats'
window, open only while the cargo ship is away). Chose one window: every boat and ship (and their notices) opens the
Port: Import, Export, Requests, The trader ship, The cargo ship, on the tab of what was clicked; a tab whose boat is
away says when it is back.

## D770 — The reward pack fits the screen; a celebration of our own (15 Dec 2026)
The owner: "the window overflows the screen; the celebration effect is copied from Hibi Town: make our own, Japanese
style". The pack card: the money on one line, the goods and decorations three to a row (scrolling if a pack is very
big), the game's round ✕. The turning rays and pink squares are gone (the rays class removed); OmedetoEffect is drawn
by the game: a gold glow breathing behind the card, sakura petals drifting and turning down the whole screen, a ring
spreading like a temple bell's sound (fine and grand packs), small hanabi bursts of gold and pink beside the card
(grand).

## D771 — A restaurant is only listed for its own dishes (15 Dec 2026)
The owner: "the Dango café doesn't sell imo yōkan: why is it here?" A Sell challenge's "Where to sell it" and an info
card's "Sold at" listed every shop of the good's family; a restaurant or food stall (its shelf holds ingredients)
now only for the dishes it cooks.

## D772 — The mountain is cleared area by area (15 Dec 2026)
The owner: "the mountain a place to clean up by level: square areas, cleared with the clearing tools, nothing
respawning, a chest hidden in each, many objects covering the ground (trees, rocks, bushes, caves, bees, ponds), e.g.
300 saw swings for a tree, like Hibi Town's Wildwood clearing; each area its own rare animal; the chest a lot of
materials; the goal the whole mountain; the next area needs a permit deed from the town hall". Asked: hold to clear
(~5 swings a second, one tool use an object); 3×3 areas, deed + Town level; cleared areas get the old gathering spots
back; Gathering helpers help slowly. See docs/progress/mountain-clearing.md.

## D773 — Checked in pictures; a picker for many kinds; readable mountain signs (15 Dec 2026)
Seen on a copy of the owner's save: the search keeps the keyboard and filters ("tofu": 1 row of 148, kept through the
window's refresh); a restaurant's numbered dishes with prices and Sale; the Setup rows with Sale; the Import shop's
asker card (Give / Not today); the mountain's chest, rare animal and closed-area signs once an area is cleared. Fixed
from them: a tab with more than 10 kinds shows one picker field ("All ▾") instead of rows of chips; a craft is "made as
it is bought"; the permit signs' words larger, gold with an outline.

## D774 — The Port seen with the boats in; the Import shop's customers come at night too (15 Dec 2026)
Seen on a copy (the clock moved on to the boats' time): Import lists the sea's catch with price and how many are left,
Export the boats' wants with wanted/sold/stored and Sell, Requests the goods to choose. Fixed: the card tabs' words sit
above the cards (they were below the whole list). The Import shop's asker was picked only among customers not in town
at all, and at night every spirit is strolling about: now anyone not already shopping (a stroller leaves the stroll);
seen: Kappa walking to the Import shop asking for 4 ikechogai (450 coins). When every customer is out shopping, the
next round tries again.

## D775 — A drawn clearing ring; a store's window never wider than the screen; a list never longer than its shelf (15 Dec 2026)
- The mountain's hold ring is drawn (a dark track, a gold arc turning green as it fills, the percent in the middle;
  redrawn only when the percent changes), not text dots.
- Seen: the Fishmonger's window 1003 px wide on a 960 px screen (its title and ✕ cut off): a sold-out row's line
  ("Sold out: refilled as soon as…") didn't wrap and, with the new Sale button, the row passed the screen. It wraps now
  (the window 900 px).
- Seen: "Shelf 5/4". A sold-out good was put back on the list (D523) after the seller had filled its place (D705):
  that only happens while the list has room, and a list longer than its shelf loses its sold-out goods past it when the
  save loads (the owner's Fishmonger: umeboshi).

## D777 — The default decorations are gone from the farm and the market (15 Dec 2026)
The owner: "remove all decorations in the farm and market" — "the default ones". Farm: the layout's own decorations,
benches, lanterns and trees are left out (as the old pen fences were: their places in the list stay, saves use the
indices); kept: the farmhouse, the storehouse, the well, the order board, the warehouse, the signpost, the bridge and the
pier; the player's own placed things stay. Market: the town seeds no decorations in a new game, and every save loses
the ones it seeded (uid "s…", id "decor_…") once (TOWN_EXTRAS 8); the player's own ("p…") stay. The owner's save: 44
default market decorations go, their 44 own stay.

## D778 — A second shop of a kind only once the first is fully upgraded (15 Dec 2026)
The owner: "as on the farm, the player can't open a 2nd same shop if the first isn't fully upgraded". A market shop piece
(a stall, store or restaurant) can't be bought again while one waits in storage or one standing is below its top
level, nor two at once (`pay_build_cart` refuses: shop_waiting, shop_upgrade); its card in the market shop says why
("Place the one you have first" / "Upgrade it fully first"), as Tama's farm store does. Shops already built stay.

## D779 — Chapter goals have the "Go there" buttons too (15 Dec 2026)
The owner: "the chapter window should also have the button that opens the right window and section". Each chapter
goal is read as the day's challenge leading to the same place (`_goal_as_task`) and shows its buttons: build a shop (the
market shop's section, its card blinking), build on the farm (Tama's store), make or grow a good (where it comes from),
fish, decorate, sell, orders, staff; new ones: a market shop section (homes, services, bridges, shops) and the land
office.

## D780 — Achievements as drawn Japanese crests (15 Dec 2026)
The owner: "make the achievements look better, drawn, Japanese style, all of them". Each of the 60 is a mon crest drawn
by the game (AchievementBadge): a scalloped flower-edged disc with a double rim in its tier's metal (bronze, silver, gold:
by its place in its chain; one that gives a title is gold), the picture of its subject in the middle (each chosen:
daikon for harvests, a maneki-neko for customers met, a kanzashi for lost things returned…), its page's kanji (農 市 客
水 町 話 集) on a plaque at the top in the signs' brush lettering, a progress arc while under way (the crest dimmed), a red
hanko seal 済 once done (a shine sweeping across a gold one), and a red cord with a tassel on the titled ones.

## D781 — The world map painted (15 Dec 2026)
The owner: "redraw the map: make it look like a real art painting by a professional artist". An old Japanese painted
map (ezu) made by tools/paint/paint_ezu_map.py, 2400 × 1500, in layers like watercolour and sumi on washi: paper fibres
and stains; meadow washes in passes lit from the upper left; the sea graded with little ink waves, the island in it
(its torii); ink-wash mountain ranges, paler far away, misting downward, snow on the peaks; the lake, the stream and the
river down to the sea (the paper lifted where water goes, blue laid on it, inked banks); the farm's patchwork of fields;
the forest's crowd of trees; the town's roofs by the river; dotted red roads between the places; long stepped bars of
gold-leaf kasumi; a title cartouche 日々市場絵図 and a red seal in brush lettering; an aged edge. The game's own pictures
(trees, the farm's buildings, the shops and homes, the shrine, boats) are set in, warmed toward the paper with an ink
line round each. WorldMap shows it (the pins where they were).

## D782 — No snow on plots and paddies; Enter is Done in build mode; Hire opens the right side (15 Dec 2026)
The owner: "don't cover the plots in snow, nor the rice plots; in build mode Enter is Done; at level 3 night sellers can
be hired, but Hire now opens the day side; check the others". Field plots and paddies are kept clean of snow like the
umbrellas (ToonMaterials.CLEAN_OF_SNOW). Enter (or the keypad's) is Done in the farm's and the market's build mode
(not while typing, holding something or under a pop-up). `open_staff(tab, night)`: the level-up card's Hire opens the
sellers' or the farm helpers' tab on the unlocked staff's own side (by night for night staff); the chapter goals "farm
helpers by day / by night" open the farm helpers on that side.

## D783 — A welcome card when someone is hired (15 Dec 2026)
The owner: "after hiring staff and choosing their position, show a congratulations card: where they work, at what time,
their character and their role's special". WelcomeStaffCard over a soft celebration: their portrait in a gold ring,
"Welcome, <name>!", their role, Works at (the place's picture and name, or the job), Hours (by day 5 am–7 pm, by night
7 pm–5 am), Special (★ the skill and what it does; a tsukumogami's own job), Got it. Shown after the job is chosen, after
a hire from a shop's Staff tab, and for a tsukumogami with its own job.

## D784 — Upgrade goals open the shop to upgrade (15 Dec 2026)
The owner (on "Upgrade the vegetable stall to level 2" opening the market shop): "it should open the vegetable stall you
have; if there is none, the shop to buy one". stall_level: the player's vegetable stall's Upgrade tab (each one), else
the market shop with its card blinking; "Upgrade 5 times": an Upgrade button for each shop below its top level (up to
four), else the market shop; "Build a restaurant": the market shop's restaurants.

## D785 — Every chapter goal's button goes to the right place (15 Dec 2026)
The owner (on "Plant 3 trees" going to the farm): "open the store's Trees section; check every other chapter, make it
right". All 46 goals checked; new destinations: a tab of Tama's farm store (a card blinking), a farm building's window,
the farm's land board, a decoration card in the market shop. Plant trees → Tama's store, Trees; plant crops → Seeds;
animal pens → Animal pens; open the river → Waters; rush the green tea → the tea roaster; buy field plots → the land
board; hire a fisherman → the farm helpers; lanterns → the market shop's Street lantern card. The rest were already
right (harvest, till, rush the tea → the farm; make → its workshop; build → the shop's card; sell, orders, night
sales, residents, homes, attractions, bridges, fish, market land, staff, upgrades as in D779–D784); Reach a level has
none.

## D786 — An item card's lines lead there (15 Dec 2026)
The owner: "in every card like this, each line of where and how to get it clickable: it goes to that area and opens the
right window and section". A line with somewhere to go has an arrow and glows under the mouse; a click closes the card
and goes: seeds and saplings → Tama's store (Seeds / Trees, the card blinking); made at a workshop or given by a pen →
its window (Tama's Factories / Animal pens when there is none); the workshop's or pen's "bought at" → that store tab;
cooked at a stall → the player's one, else the market shop's card; the woods' finds → the forest or the mountain; Iwao's
tools → his shop; fish → the market's waters (Tama's Waters when not open); fish traps → Farming items; the merchant ship
→ the Port; wishes → the temple; land deeds → the land office and the town hall; Sold at → the player's shop that sells
it, else the kind to build; a farm item's "Sold at" → Tama's Tools / Farming items.

## D787 — The map's pins float and glow; the painting moves (15 Dec 2026)
The owner: "the icons on the map should float up and down and glow when highlighted; add some animation to the painting,
the same kind of drawing". Each pin bobs at its own pace; under the mouse it rises, grows a little and glows gold.
MapLife, laid over the painting in its own brush and ink: mist wisps drifting across the mountains, little ink waves
forming and fading on the sea, glints running down the river, a flock of ink birds gliding across now and then. With
reduced motion, all of it stays still.

## D788 — A missing tool gets a card with a way to buy it (15 Dec 2026)
The owner (on "This needs a Saw" as a passing message): "a card saying there is no saw, with its picture: buy it, opening
the right store at the right section". Every refusal for a missing tool or net (needs_<tool>), and the mountain's
clearing, shows NeedCard: the tool's picture, "No Saw left", "This takes a Saw. One lasts 10 uses.", Not now, and Buy:
Iwao's store in the woods and on the mountain, Tama's elsewhere, on Tools, the tool's card blinking.

## D789 — Tooltips as Japanese paper notes, wrapped short (15 Dec 2026)
The owner: "change every tooltip in the game: like a Japanese note; make sure the words wrap; never too long". Every
tooltip (both themes) is a slip of washi: cream paper, a vermilion ribbon down its left edge, a soft shadow, the words
in dark ink in the body font. Before the tooltip of the control under the mouse shows, its words are broken into lines
of about 40 letters (20 for Japanese and Chinese, where words have no spaces); its own line breaks are kept.

## D791 — Farm helpers from level 5; a locked goal says so (15 Dec 2026)
The owner: "this task should tell the player to reach level 5 to unlock farm helpers; reduce the farm helpers' unlock to
level 5". Hiro and Ume (the first day farm helpers) unlock at Town level 5 (were 6; the others stay at 7). A chapter goal
for farm helpers by day, by night or a fisherman shows, while they are still locked, "<Farm helpers by day> unlock at
town level N (yours is M): level up first." above How to do it.

## D792 — Notices that opened nothing now go somewhere (15 Dec 2026)
The owner: "clicking this notification, nothing opens" (a rare sapling left by a customer). A rare sapling: the market,
Build's Place window, the sapling blinking. Checking the others that opened nothing: a good found (Plank ×2…) → the
storehouse on its kind's tab, it blinking; the mountain's hidden chest → the mountain; an area cleared → the town hall's
Mountain permits; residents moving out → the market shop's Homes.

## D793 — Achievements give a reward to claim; their words back inside the card (15 Dec 2026)
The owner: "the text is too low; achievements can also have a reward to claim". The crest is shorter (its words sit in
the card again). An earned achievement's card reads "Claim: +150銭 +1心付" (bronze; silver 400 and 3; gold 1000 and 6, with
5 planks and 5 nails) until clicked (`claim_achievement`, once; `achievements_claimed`); a page's tab shows a dot while
a reward waits there.

## D794 — Every market card's picture from its own model (15 Dec 2026)
The owner: "the icon doesn't match the object (the Inari shrine); check all the others". Checked all 170 market pieces:
the cards take a piece's own picture (catalog_<id>) first; shops without one fall back to their kind's picture, made
from the same model (they match). Wrong: the Inari shrine (the small shrine's picture: its own was never captured) and
the 48 keepsakes (one generic picture for all). Their own pictures are to be captured with the icon tool (the command in
docs/progress/mountain-clearing.md); no code change is needed (the card prefers them once they exist).

## D795 — A smaller town hall, land office and pharmacy (15 Dec 2026)
The owner: "reduce the size of the town hall, it is too big; the land office and the pharmacy too". BuildPieceData has
`model_scale` (the model drawn that much smaller; its half-cell footprint hugs it as drawn). The town hall: 5 × 4 cells
(was 7 × 6), drawn at 66% (about 9 × 8 m, was 14 × 12); the pharmacy 3 × 3 (was 4 × 4) at 75%; the land office at 75%
on its 3 × 3. Those already standing shrink where they are (their corner cell kept).

## D796 — One job order everywhere (15 Dec 2026)
The owner: "put the same order in the other job picker: crops, factories, animals, orchard…". MarketRules.HELPER_JOBS
(which every job picker, the hire card's and the staff card's, and the town overview read) is now: crops, factories,
animals, orchard, orders, fishing, gathering.

## D797 — Bamboo fences round the mountain's open areas (15 Dec 2026)
The owner: "on the mountain I don't know which area is open and which is not: add fences or something". A bamboo fence
(a piece every 2.1 m, on the slope) runs along every edge between an open area and a closed one; it goes when the area
beyond opens. The closed side keeps its "Mountain permit" sign.

## D798 — Customers go to the shops with a sale first (15 Dec 2026)
The owner: "when goods are on sale, customers go to that shop to buy them first: push the sale". When shops have goods
on sale, a customer's first shop is one of them 45% of the time at 10% off, up to 85% at 90% off (the one with the most
off likelier); the others choose as before (where a sale still draws ×1 to ×2.8). Sales while away: 65% from a shop with
a sale.

## D799 — A used-up seed or farm item leaves the hand (15 Dec 2026)
The owner: "no more seeds, but still held in the hand". While nothing is being planted, a seed in hand with none left
(or fertilizer, any farm item, used up) leaves the hand, with "No Daikon seeds left".

## D800 — The farm: no sea beyond, the camera past the lake (15 Dec 2026)
The owner: "remove the sea in the far part, keep only the lake; why can't the camera go farther than the lake?". The
farm's far mountains close the south too (no sea gap). The camera's bounds were Rect2(-46, -36, 92, 70): it stopped at
z 34, before the lake (z 48–80); now Rect2(-70, -50, 140, 150): past the lake to z 100 and wider each side (the terrain
runs far beyond: 420 × 380 m round (0, 20)).

## D801 — Chapter 10: buy a water part before the bridge; Tetsu's own catch slow and plain (15 Dec 2026)
The owner: "add a task to buy the water part at the market before building the bridge; its instructions: build it
where you bought the water part" and "for Catch 10 fish, Tetsu can be hired: with nothing chosen to catch he catches at
random but slower, about 1.5 min a fish, and the chance of a rare fish is really low".
- New goal ch10_market_water "Buy a water part at the market" (kind market_water: water parts bought at the market),
  between "Catch 10 fish" and "Build a bridge" (later goals' order +1; goals are kept by id, so saves are unchanged). Its
  Go button opens the land office on Waters. The bridge's steps say "Build it where you bought the water part".
- Old Tetsu with nothing chosen to catch: one fish a time, every 90 s at level 1 (×1.5 his usual time), with odds 86 /
  12.5 / 1.3 / 0.2 / 0 (common → legendary; was the helpers' 72 / 21 / 6 / 1). With fish chosen, as before. His
  catches now count for "Catch 10 fish"; the goal's steps name him.

## D802 — Menu's dot, book claims at the top (×5), washi book pages, crest card words inside (15 Dec 2026)
The owner: "the bottom text must be inside the card; achievements to collect, town news, a collection book to claim:
a notice dot on the Menu button; the book's claim at the top, ×5 coins; redraw the collection books, Japanese art".
- Achievement cards 22 px taller and the crest 80 px: the Done / progress / Claim line sits inside the card.
- Menu shows a dot while an achievement's reward, a book reward or today's town news waits; inside the Menu,
  Achievements, Collection book and Town news carry their own count dots. Town news counts as read once opened that
  market day (GameState.news_seen).
- A book reward ready is a washi banner with a red 賞 seal and a large Claim, first in its book; the book's tab has a
  dot and the Books window opens on the first book with one. Rewards ×5: half 750 coins (was 150), whole 2500 (was 500)
  plus 10 kokorozuke. Claiming flies coins.
- The book's cards are washi pages (WashiPage): fibred paper, a double ink frame with corner mounts, words in ink, a
  red 済 seal once found; one not found yet is a sumi-ink shape.

## D803 — Every "How to do it" step goes somewhere; the market shop opens on Restaurants (15 Dec 2026)
The owner: "all the how and where in the instructions clickable: to the right area, the right window and section" and
"this (Open the market shop, for Build a restaurant) opens the shop's section with the Restaurants filter chosen".
- A step with somewhere to go has an arrow and a pointing hand; a click goes there (GamePlay._guide_step_go, from the
  step's picture and its English words, so it works in every language: GoalGuide.raw / GoalGuide._t, which the
  translation extractor reads too). Travel steps travel; Tama's store opens on its tab (Seeds, Trees, Factories,
  Animal pens, Waters); Build steps open build mode or the market shop's section (Bridges, Restaurants, Homes);
  staff steps open Staff's helpers (by night for night helpers); land and water steps the land office (Waters for
  water parts and Old Tetsu), the farm's land board for plots; storehouse, orders, decorations, upgrades, the craft
  table, the time card. Pure advice stays plain.
- The task buttons' destinations (_task_go_list) are shared with the steps.
- Opening the market shop for a stall, store or restaurant goal chooses that kind in the Shops filter
  (BuildShop.open_shop's group; MarketBuilder.group_of).

## D804 — Every missing tool opens its buying card (15 Dec 2026)
The owner (on "Something is buried here: dig it with a shovel" as a passing line): "the same for everything that needs
a tool: show the buying card". The NeedCard (D788: the tool's picture, why, and Buy at Tama's or Iwao's store) now
opens for: a buried spot without a shovel; fishing without a rod, and a rod worn out mid-fishing; a mountain object
whose tool runs out mid-swing; clearing a tree without the cleaning tool; and every refused request naming its tool
by its short name too ("needs_net" → the net; "needs_rod" → tool_rod). A tool with one use says "This takes a …".

## D805 — Chapter 11: one more plot; deeds and permits drawn up in 5 minutes (15 Dec 2026)
The owner: "just buying one more is enough; the time to apply for land deeds and permits: a third". ch11_land is "Buy
1 more plot of market land" (2 plots owned; was 3). The town hall draws up a land deed (TownServices.DEED_WAIT) and a
Mountain permit (MountainClear.PERMIT_WAIT) in 300 s (was 900).

## D806 — Every good's picture, in every window, opens its details card (15 Dec 2026)
The owner (on the Mountain permit card's plank, rope and stone): "once more: every item in every window clickable, to
show its details". Instead of window by window, the shared pictures do it: Icons.item_tile (every good's tile: orders,
ingredients, recipes, rewards, costs, storehouse, ships…) and Icons.amount's picture open GamePlay.open_info for any id
that has a details card (goods, farm items and tools, decorations, build pieces), with a pointing hand and "Details".
A picture inside a button (an order card, a recipe card) leaves the click to the button; money and XP have no card.

## D807 — Book rewards above the pages; the washi pages drawn at their size (15 Dec 2026)
The owner: "put this (the claim banner) on top" and "the names need to show, in the player's language". The claim
banner, "Found n of m" and the reward lines go in the window's header, above the pages (they were rows after them).
WashiPage drew once before its card had a size, so no paper showed and the ink-coloured names were dark on dark: it
fills the card (anchors and offsets) and draws again on resize; its 済 seal uses the game's font (kanji), not the
fallback. The names were already translated (tr of each page's name).

## D808 — The Gathering job: clearing the forest with tools and an allowance, shifts, a one-day contract, level 8 (15 Dec 2026)
The owner: "for the gathering job, he goes to the forest and starts clearing it, with an allowance he can spend on more
clearing tools; he goes round the forest using all the tools in the storehouse; when they're used up he buys one of each
and goes on; out of tools and money: a card and a notification. Each clearing of trees, rocks… depends on the skill tree
and the helper's level: by default 15 s a tree, 12 s a rock…; works 2 h (game time), rests 30 min; the contract doesn't
renew itself; opens at level 8" — and "it is the forest, not the mountain".
- GatherHelper (src/features/forest/gather_helper_rules.gd): the job opens at Town level 8; assigning it (or Renew)
  starts a one-game-day contract that ends on its own (he goes jobless, with a card "…'s gathering contract has ended"
  with Renew, and a notification). On the job: 2 game hours of work, 30 minutes of rest, from the contract's start.
- He clears the forest's spots (not net or trap ones) one at a time: trees 15 s, rocks and bamboo 12 s, digging 10 s,
  plants and fruit 8 s, ÷ (1 + 10% a level above 1) ÷ (1 + the Gathering skills' bonus), at least 3 s.
- Tools: the spots whose tool the storehouse has first; then one tool bought from his allowance (coins the player sets
  aside on his card: typed, +100, +500; given back when he is let go). Neither: a card "… is out of tools and
  allowance" (the tools the forest needs, Give an allowance → his card) and a notification, once until he works again.
- His card: allowance, contract time left or Renew, working or resting (back in …), his times for a tree and a rock.
- Gatherers no longer spend half their turns on the mountain (D772's part for them).
Test: tests/unit/test_gather_helper.gd.

## D809 — A wild find's ring fainter; an achievement's notification opens it (15 Dec 2026)
The owner's screenshots: a big pale ring on the grass ("UI bug") and "Achievement: Ten residents" that "should open the
right window and section, the item to collect blinking". A wild find's light on the ground is 0.9 m (was 1.6) at 28%
(was 55%). An achievement's notification opens Achievements on its page with its card blinking (scrolled to);
Achievements opened from the Menu starts on the first page with a reward to claim.

## D810 — More tasks in every chapter from 4 (15 Dec 2026)
The owner: "from chapter 4, each chapter needs more tasks: plant different kinds of trees, buy more animal pens,
harvest… to level up faster and not get bored". 28 tasks added (3–4 a chapter, each open by that chapter's level):
a different tree each chapter (sakura, persimmon, yuzu, mikan, chestnut, peach, bamboo ×2, banana; then 5 more trees),
a new building (craft table, duck house, cow barn, rabbit hutch, goat shed, sheep fold; then 4 and 6 pens), harvests
(10, 20, 40, 60), feeding (5, 10, 15), boat orders (3, 8, 10) and forest gathering (10); coins, kokorozuke and XP
growing with the chapter. A chapter's "Reach town level" stays last; goals are kept by id, so saves are unchanged.
Their guides (GoalGuide: a tree by name, a farm building by name, feed, gather; the forest as a place) and buttons
(the tree's card blinking in Tama's Trees; the building's card; the farm; the forest).

## D811 — Every line of a good's details card lands on the thing (15 Dec 2026)
The owner (the Stone card): "this should go to the right place, open the right window and section with the item's card
blinking; check everything else, I don't want to mention it again". A good's details lines now go:
- "In the forest: Rocks, with the Pickaxe": travels there, the camera on a spot of that find (a ready one first) and an
  arrow over it (GamePlay._go_find; the mountain's finds likewise);
- "Tools at Iwao's shop": the tool shop with that tool's card blinking;
- "Wish for it at the old temple": the temple on the good's tab, its card blinking (open_temple(item));
- "Brought by the merchant ship": the Port's Import, its card blinking (open_port(tab, highlight));
- "Needed to upgrade a building": a shop of yours, its Upgrade tab (or the market shop);
- "Sown on a tilled plot / in a rice paddy": the farm, an arrow over a field (paddy);
- "Grows on the …": a tree of that kind on the farm, an arrow over it; none yet: Tama's Trees, its sapling blinking.
Notifications checked one by one: a mountain chest's notice points an arrow at the chest; "the whole mountain is
cleared" goes to the mountain; the others already open their window and section with the thing blinking.

## D812 — Farm land in Tama's store (a map), the fence follows it; only the stream's water for sale; decoration tasks (15 Dec 2026)
The owner: "add tasks like placing decorations"; "when a permit opens more, the fences expand too"; "remove this part
(the big water) to buy, we don't need it; zoom in on just what can be bought"; "the farm has fences: like the market,
clicking land not bought yet opens a window with the land in parts like the land office; after buying, the fences
update"; "remove this section (Land for sale → More land), add it to Tama's store as a Land section".
- Tama's store has a Land section (STORE_LAND = 8): the farm live from above (FarmLandMap) with your farm (green),
  each meadow for sale (gold, its price) or not open yet (grey, its level); pick one, Buy this land. Clicking a meadow
  not bought yet at the farm opens it there. "More land" left the Land-for-sale window.
- The farm's fence runs round the land owned (the base land and each meadow bought), rebuilt when a meadow is bought
  (FarmBase.refresh_boundary); a side shared by two owned parts has none; the lane's gates on the west and wherever
  the east side ends.
- The farm's water for sale is the stream only (down to z 40); the big lake and the sea cove beyond are scenery (a
  click on them does nothing); the Waters map zooms to what can be bought.
- The mountain's fences already follow a newly opened area (the open redraws them): checked in a picture.
- Five "Place N decorations" tasks (chapters 5, 7, 9, 11, 12: 8, 10, 12, 15, 20).
Pictures: tools/smoke/d812_shots.gd.

## D813 — The farmhouse's shop no longer breaks on its cards (15 Dec 2026)
The owner: "the farmhouse still crashes the game on any button: check all of them". A probe (tools/smoke/
farmhouse_buttons.gd) enters the farmhouse and presses every button shown (the view bar, Build, the build bar, the
rooms panel, the shop's tabs and cards, Save, Done), about 870 presses: the one error was BuildShop._shop_card typing a
farmhouse card's "piece" (its furniture id, a String) as a BuildPieceData, on every card each time the shop opened
(Place…, Shop): now typed only when it is one.

## D814 — "Fill N orders" counts every kind of order, fewer of them (15 Dec 2026)
The owner (on "Fill 10 merchant boat orders"): "this should count every kind of order; 10 is too much". Chapter goals
of kind order count the order board, customers' orders delivered, neighbours' wishes, the Import shop's asks and ship
crates. Targets: 2, 3, 5 (was 8), 6 (was 10); their names "Fill N orders"; the guide says what counts.

## D815 — The sickle picks trees too (15 Dec 2026)
The owner: "with the sickle in hand it can harvest the trees too, and clicking a tree puts the sickle in hand". Trees
planted anywhere on the farm: with the sickle in hand, passing over a ripe one picks it (orchard plots already did);
clicking a ripe one puts the sickle in hand and picks it. A tree waiting for care isn't picked (its card shows the care).

## D816 — Orders filled item by item, then Fill all (15 Dec 2026)
The owner: "in orders, all need Fill all, and a Fill button on each item; once filled it leaves the storehouse, so the
staff can't take it when there is no order keeper". Each good of a board order and of a taken order shows what is in
the order / what it needs and a Fill under it: fill_order_item {list, id, item} puts in as many as the storehouse has,
up to what is still needed (out of the storehouse: sellers, workshops and the staff don't use them). "Fill all" (the
board) and "Fill all and deliver" (taken orders) take only what is still needed. What is in an order goes back to the
storehouse when it is changed, cancelled or runs out. OrderRules.filled / still_needed / give_back. Test: test_order_fill.

## D817 — Rushing on by default; "Helpers first" for any good (15 Dec 2026)
The owner (the order keeper's card): "this should be on by default" and "priority can be anything, not just what is
on its way, so the helpers know and do it first". An order keeper may rush with coins unless the player turned it off
(up to their daily cap). Priority's Crops, Orchard, Animals and Workshops list every good open at the player's level,
growing or not, each with "Helpers first" (GameState.helpers_first, at most 12; set_helpers_first {item, on}): the
crop keeper sows those first, the animal keeper feeds their pens first, the orchard keeper picks their trees first,
the factory keeper goes to their workshop first and starts their recipe first. Speeding up what grows is unchanged.

## D818 — The order keeper fills as goods come, then delivers (15 Dec 2026)
The owner: "since orders have Fill, the order keeper fills a good as soon as it is in stock, goes to prepare the
others, fills again until it is done, then delivers it". Each turn the order keeper first puts into an order (a taken
order or the board's) any good it still needs that the storehouse has (fill_order_item, one a turn); then delivers a
complete one; then prepares what is still missing. Its queue counts only what each order still needs
(MarketRules._still), so what is in an order is never made twice.

## D819 — Milestones: a card of congratulations and an achievement (15 Dec 2026)
The owner: "any time the player unlocks all the land or waters of the market or the farm, the whole mountain, every
kind of shop, every animal pen or every factory: a card of congratulations and an achievement". Eight gold
achievements with a title each, counted against the game's own totals (Extras.MILESTONES / milestone()): every plot of
the market (Lord of the land), all the market's waters (Keeper of the waters), the whole farm (Master of the farm), the
farm's whole stream (Stream keeper), the whole mountain open (Mountain guardian), every kind of shop (Merchant of
every trade), every animal pen (Friend of every animal), every factory (Master maker). Earned: the MilestoneCard
(celebration, the gold crest, "Congratulations!", the title, the reward) with Claim or Later. ("Forest" read as the
mountain's areas: the forest itself has nothing to unlock.) Test: test_milestones.

## D820 — The endgame frame: cap 30, reward levels, gifts past the cap, the unlocks spread to 20 (15 Dec 2026)
The owner approved docs/island.md ("yes, as written"; sea glass for the island; the endgame frame first). LevelTrack:
- Town level stops at 30; XP past it becomes 5 kokorozuke every 2,000 XP (a toast); the HUD's bar shows the way to the
  next gift.
- Levels 21–30 give a reward each (3,000–10,000 coins, 10–30 kokorozuke, a decoration on even levels into build
  mode's storage), claimed once by the level-up card (claim_level_reward {level}); level 30's card says XP turns into
  gifts. Titles: "Pillar of the town" (level 25) and "Master of the market" (level 30).
- The late unlocks spread past 12: the market's east terraces 13 (was 11) and east meadows 14 (was 12); the market's
  sea 14 (was 12); the smokehouse 14 (was 9); the Imported goods store 15 (was 10); the bathhouse 17 (was 8). The
  mountain's areas stay 6–20. The island (level 15) and chapters 13–18 come next (docs/island.md §6, steps 2–6).
Test: test_level_track.

## D821 — The order keeper: taken orders first; the order taker's choices in colour (15 Dec 2026)
The owner: "order keepers always put the taken orders first" and (the order taker's goods) "a different colour
highlight, the text bigger, clearer". MarketRules.keeper_needs: while a customer's taken order still lacks a good, the
keeper works only on the taken orders' needs; the neighbours' wishes and the board's come once those are covered (its
fills and deliveries already went taken first). The order taker's cards: First (★) green, Never (✕) red, each card
tinted and framed in its colour, Any plain; the choice in 15-point type; the "Tap a good" line larger, in gold.

## D822 — A shorter game: everything open by 12, the island at 10, the cap at 20 (16 Dec 2026)
The owner: "no, everything should unlock sooner: don't make the game too long". D820's spread is undone (the east
terraces 11, east meadows 12, the market's sea 12, the smokehouse 9, Imported goods 10, the bathhouse 8). The
mountain's areas open at 5, 6, 7, 8, 9, 10, 11, 12 (were 6–20). LevelTrack: the cap is 20 (was 30); the reward levels
are 13–20 (3,000–10,000 coins, 10–30 kokorozuke, decorations on even levels); titles "Pillar of the town" at 15 and
"Master of the market" at 20. docs/island.md: the island opens at 10, its places 10–16, the lighthouse lit at 20 (the
finale). About 68,000 XP for the whole game (was ~180,000).

## D823 — The Lighthouse Island's restoration rules (16 Dec 2026)
docs/island.md §2.1, the rules only (the place comes with its art). IslandRules: the island opens at Town level 10;
its ten places (data/island/places, IslandPlaceData: order, Town level, coins, kokorozuke, materials, wait, who comes
back, its ruin and restored models) are restored one after another: island_restore {place} pays and starts its wait
(UTC), island_finish {place} after it: the place is restored, its person comes back, XP; the last (the lighthouse's
great lamp, level 20) is the finale. Saved in GameState.island. Levels: landing 10, salt house 11, drying racks 12,
islet shrine 13, pearl beds 14, kitchen 15, keeper's house 16, the lighthouse's stair 17, lamp room 18, great lamp 20.
Costs use the game's own materials (island goods join later with their items). Test: test_island_rules.

## D824 — Tooltips show in windows again; every tooltip the same paper note (16 Dec 2026)
The owner: "hovering something in a window, the tooltip doesn't work", "all tooltips the same, the Japanese style:
check everything", "the same for the skill tree". The cause: a window's refresh put each card's plain tooltip words
back every second (CatalogWindow._patch) and D789's wrapping rewrote them the next frame; a tooltip whose text keeps
changing under the mouse starts over and never shows. Now only words that really changed are put back.
One style for every tooltip (UiStyle.note_box / note_label: cream paper, a vermilion ribbon down the left, ink text):
the engine's tooltips (the theme, from the same box), the world's hover label (it was a dark pill), the skill tree's
hover card (its name in vermilion, its rank in green, the rest in ink), and "Right-click to put it away" beside the hand.

## D825 — A card over a window gives the window back when it closes (16 Dec 2026)
The owner (the welcome card over a window): "when this pop-up opens while another window is open, closing it should
open that window again; check every pop-up: weather, level, day end…". GamePlay._show_overlay closed every pop-up
before a card, the open window too; now the window is kept: the card steps it aside (ModalGate) and it shows again,
as it was, when the card closes. It covers every card shown this way: level-up, day's end, welcome, milestone, the
need-a-tool card, packs, the story scenes, fish catches. The weather tips already wait until no window is open.

## D826 — The night's checks: tests, the missing card pictures (16 Dec 2026)
The owner closed the game ("check and fix everything"). Tests: 468 pass after two were brought up to tonight's rules
(test_keeper_queue: the taken orders first, D821; test_keeper_rush: rushing on by default, D817). D794's pictures are
taken: the Inari shrine's own (the red shrine with its torii) and the 48 keepsakes' (each its character's plaque),
with their import files.

## D827 — No pale slab under the Inari shrine (16 Dec 2026)
D790's "flat pale patch, the same in town" found: the shrine's model has a 5 × 4 m flat "Gravel" ground in a pale
sand colour, drawn untextured. ToonMaterials: a model's gravel ground takes the land's own look under the Inari
shrine (it blends into the grass; its stepping stones stay), and the market's gravel colour anywhere else (the town
hall's court). Checked in a picture (tools/smoke/d790_ground.gd); the farm's fish pond had no patch.

## D828 — The whole-UI sweep run: two spills fixed (16 Dec 2026)
tools/smoke/ui_sweep.gd (D776) opened 26 windows and every tab on a copy of the owner's save: the taken orders' window
ran 41 px past the screen (D816's Fill under each good: goods three a row now, was four), and a shop's Sales tab drew
its best seller at 26 px (the 32 px minimum now). Run again: no window or tab spills.

## D829 — A window waits to swap its cards while the mouse rests on one (16 Dec 2026)
Following D824: tested on a copy of the save, a window whose make-up changes (a good coming into or running out of
the storehouse, often in a busy market) replaced every card, the one under the mouse too, before its tooltip's delay
was over. CatalogWindow: while the mouse rests on something of the window with a tooltip, that swap waits (at most
4 s); words that only changed are still updated in place.

## D830 — Prayers at the temples, donation boxes (16 Dec 2026)
The owner: "the NPCs go to the temples to pray: they buy goods from a store nearby and put them in the temple; the
night customers go too and put night coins in the donation box, the same as the humans; the player can collect the
donations; sometimes there are materials". TempleRules (src/features/temple): every temple or shrine standing in the
market (the old temple, the Inari shrine, a small shrine, a jizō) has a donation box. After their shopping, a customer
now and then (22% by day, 32% by night) buys an offering at the shop nearest a temple, walks to its front, prays (the
pray action) and leaves: coins by day (more from rarer guests), kokorozuke by night (55%), a material now and then
(8%). A coin over a temple whose box holds something; clicking a temple, or the old temple's window (its new first
tab, Donations), shows every box and collects them all. Achievements: ten prayers; two hundred ("Shrine keeper").
Checked on the owner's save: 11 prayers in a short run, coins and a nail in the boxes, collected. Test: test_temple_rules.

## D831 — The town's own buildings have their own card pictures (16 Dec 2026)
Following D794: the picture tool now renders the town's fixed pieces too; the old temple, its gate, the town gate, the
guard post, the land office and the old bridge have their own pictures (the old temple and the gates showed the small
shrine's and a small gate's before).

## D832 — The Lighthouse Island, first playable (16 Dec 2026, overnight)
The owner (going to sleep): "for the island, first unlock the mother ship: add a ticket office; then the island has new
chapters, new characters (12), new animals, trees, fish, goods; draw the models in the style we have; make your own
decisions; make sure everything works". First step, playable:
- The market's Ship ticket office (a Service piece, level 10, 800 coins; model ship_ticket_office): its window charters
  the island's ship (3,000 coins, 20 planks, 12 rope, 10 nails: island_charter); then "Sail to the island".
- The Places list: "Lighthouse Island" opens at level 10 with the ship (before: "Charter the ship at the market's
  ticket office").
- IslandBase (src/features/island): a terrain with the sea all round (WorldTerrain.island), a village round a bay, a
  rocky hill with the lighthouse; pines, grass, lanterns; 29 gather spots: driftwood (wood, sea glass, a glass float),
  tide pools (turban shells, urchins, abalone), seaweed rocks (kombu, nori), shore rocks, ashitaba.
- IslandView: the ten places of D823 where they stand, their ruin model until restored, then restored (the
  lighthouse: ruin, repaired, lit); clicking one opens its card (what it takes, Restore, its wait, Finish).
- Models (tools/blender/island_models.py, the real_props style): the lighthouse in three stages, each place ruined and
  restored, the ticket office, a tide pool, seaweed rocks. New goods with their pictures and line icons: sea glass,
  kombu, ashitaba, sea salt (tools/blender/item_icons_real.py).

## D833 — The island's fish, from its fishing rocks (16 Dec 2026, overnight)
Six fishing rocks on the island's shore (fishing_rock_a: a flat stone, a rod in a crack, a bucket, a float), gathered
with the rod like the other spots: four new sea fish of the island's own water ("The island's sea" in the Fish Book):
isaki (common), kanpachi (uncommon), akamutsu (rare), kue (legendary), each with its picture drawn like the others
(item_icons_real.py SPECIES) and a line icon. The layout is now made by tools/data/island_layout.py.

## D834 — Twelve island people (16 Dec 2026, overnight)
The owner: "new characters (12 maybe), drawn according to the models we have". Each islander is a cast body (its model
and painted face) in its own clothes: the base's colour texture repainted, skin and hair kept, the clothes moved to the
island's palette (tools/art/island_cast.py; CastCharacterData.colour_texture, MarketCharacter.colour_texture). Isamu
the ferryman, Shio the salt-maker, Ami the net-mender, Umi the pearl diver, Grandma Nagi the cook, Hikari the keeper's
grandchild, Kai a young fisherman, Granny Tsuru the shell gatherer, Minato the harbour master, Kaede the herbalist,
Rokuro the boat builder, Little Nami. Their portraits are captured (portrait_capture.gd --portrait-cast). On the island
each restored place's person lives by it and the other islanders come back one more for each place restored, strolling
round their homes (IslandView.residents).

## D835 — The island's story: chapters 13–18 (16 Dec 2026, overnight)
Six chapters after the mountain's, told by the island's people: 13 "A light out at sea" (Tetsu sees a light; Kuroda:
build the ticket office, charter the ship), 14 "The ferryman" (Isamu; the landing), 15 "Salt and seaweed" (Shio and
Ami; the salt house and racks), 16 "Lanterns on the water" (Amabie; the islet shrine, night sales, prayers), 17
"Pearls" (Umi; the pearl beds), 18 "The keeper's grandchild" (Hikari and Grandma Nagi; the village, the great lamp,
level 20). New goal kinds: island_ship, island_restore (places restored, all told), prayer; each with its guide steps
and a button (the ticket office's section, "Sail to the island", the decorations). The islanders' data carry their
base's painted face; their colour textures import at 512 like every character's (D238).

## D836 — Restored island places make goods; places away never ask for positions (16 Dec 2026, overnight)
Each restored place fills a basket over time (UTC), collected from its card (island_collect): the landing isaki 4 / 3 h,
the salt house sea salt 6 / 4 h, the drying racks kombu 6 / 4 h, the islet shrine sea glass 5 / 6 h, the pearl beds a
pearl / 8 h, the kitchen awabi 2 / 6 h, the keeper's house ashitaba 5 / 4 h. A toast says once when a basket is full.
The islet shrine's resident is Amabie (Shiranui isn't in the cast). Fixes found by the island probe: the temples' fronts,
the map markers and the order keeper's walk asked a market node for its position while the player was on another place
(engine errors every frame); the island's models get their toon look once in the tree.

## D837 — Two island trees for the orchard: loquat and camellia (16 Dec 2026, overnight)
The owner asked for new trees in the same realistic style. The loquat (biwa, level 11, 160 coins, five loquats sold
at the greengrocer) and the camellia bush (tsubaki, level 13, 150 coins, four camellias sold at the florist), built
like the other orchard trees (soft_trees.py: real branches, leaf cards, fruit or flowers hung on the twigs), with
their fruit pictures (item_icons_real.py), catalog pictures and line icons. A few of each grow wild on the island.

## D838 — The chartered ship moored at the market (16 Dec 2026, overnight)
The owner: "the mother ship, the place for people to go from the market to the island". Once chartered, the island's
ship (the sengoku-bune model at half size) lies moored on the nearest open water to the ticket office (the sea or the
lake, 6.5 m of water all round it, never the river's narrow bed), rocking gently; it goes when the office is removed.
Checked in a picture (tools/smoke/d838_ship.gd).

## D839 — Sea glass, the island's currency: an exchange, and the sea's spirits pay with it (16 Dec 2026, overnight)
Once the islet shrine is restored, a night prayer at any temple leaves a piece of sea glass in its donation box a
quarter of the time (the sea's spirits; collected with the rest). The ticket office gets a second tab, the Sea glass
exchange (once chartered): sea glass for the island's rare things: a pearl (8), a kue (20), two akamutsu (12), three
abalone (6), five sea salt (3), four loquats or camellias (4). Request island_trade; tested in test_island_rules.

## D840 — The island's wild animals: the Amami rabbit and the black-tailed gull (16 Dec 2026, overnight)
Four animal spots inland on the island, chased with the trap like the woods' animals (CatchRules): the black-tailed
gull (umineko, common: it leaves a piece of sea glass, gulls pick up shiny things) and the Amami rabbit (rare, dark
chocolate fur: angora). Built by animals_real.py in the same style as the other animals, with their pictures; in the
Animal book with the rest. Getting away on the island leaves driftwood or sea glass. Fix: D837's two trees had their
textures extracted only in the test copy (the island failed to load); the six texture files are now in the project.

## D841 — Islanders come over on the ship to shop (16 Dec 2026, overnight)
The owner: "the mother ship, the place for npc to go from market to island". Once an island place is restored, its
person rides the ship over and shops in the market by day like any customer (Isamu, Shio, Ami, Umi, Grandma Nagi,
Hikari; data/customers_island, condition needs "island:<place>"). They are kept out of the Customer Book, whose pages
are the town's 24 and the spirits' 24 with their stories. About one visit in eight once all are home (probe
tools/smoke/d841_islanders.gd).

## D842 — No Diver helper for now (16 Dec 2026, overnight)
The island plan listed a Diver helper job. Left out tonight: Umi's restored pearl beds already bring pearls through
their basket (D836), and a new helper walking the island's spots is a big change to make without the owner awake.
Can be added later on GatherHelper's pattern (island spots: tide pools, seaweed rocks).

## D843 — Switching sections in a window shows the new section at once (16 Dec 2026)
The owner: "switching sections in a window, the old section's content stays (buying land and water, achievements);
maybe a loading screen". Cause: a section's tab button has a tooltip, and the mouse rests on it just after the click,
so D829's hover hold (meant for a card's tooltip) kept the old cards on screen up to four seconds; a text field of the
old section still focused stopped the rebuild too. Now `CatalogWindow.show_tab` to a new section takes the old
section's header, cards and rows out at once, releases a field's focus, builds the new section regardless of hover or
typing, and fades the list in over 0.16 s (the short "loading" moment instead of a loading screen: the swap is
immediate, so a screen would only add waiting). The hover hold now counts only the list's own cards, never the tabs or
the title row. The settings window's sections (title_overlay) also take the old section out at once and start at the
top.

## D844 — The farm's Waters map as big as the Land map (16 Dec 2026)
The owner's screenshot (Tama's store, Waters: a tall, thin map) — "make this bigger, the same size as the other land
map". The Waters map showed only the river's strip (`_farm_water_area`: the parts' rect, grown 12 m), so it came out
narrow. It now shows the whole farm, the Land section's area (`_farm_map_area`), at the Land map's size (330 tall,
at most 560 wide), and matches the farm's live photo, which was already taken of that area. The parts stay clickable
and the map still zooms onto the part picked.

## D845 — Take off works in a store's Staff section (16 Dec 2026)
The owner: "Take off in a store's Staff doesn't work". `assign_staff` with job "" (no job) went into the sellers'
branch, which accepts only "store:<id>", so it was refused as a bad request and nothing happened. The sellers' check
now applies only to a real job; "" (take off) is always allowed, for every staff member. test_staff checks it.

## D846 — A window shows what was just chosen; clickable cards say what a click does (16 Dec 2026)
The owner's screenshot (the Port's Requests: "Chosen: 1/3" over three cards marked chosen): "choosing on this window
doesn't show what is chosen right". The card just clicked is under the mouse, and D829's hover hold (kept so a card's
tooltip can show) held the old cards up to four seconds while the count above them changed. No hold within the hold's
time after a click in the window now. And, the owner: "hovering something clickable shows a tooltip: click to see
details; in Tama's store, click to buy": `CatalogWindow.click_hint`, set by each section (reset before its fill), goes
under an enabled card's name in its tooltip: Click to buy (Tama's store, the shop, the build shop, the boats' imports,
the trees, seeds, tools, rare seeds), Click to hire, Click to sell one, Click to trade, Click to wish for it, Click to
place it, Click to take it in hand and use it, Click to choose or unchoose, Click to load it, Click to see how, Click to
go there, Click to see details (people); an achievement ready says Click to claim. A card with no action of its own
(`Callable()`: the storehouse's goods, the news's goods in season) opens its details when clicked, its tooltip saying
so; the "i" says Click to see details.

## D847 — The next mountain area opens beside any open one (16 Dec 2026)
The owner's screenshot (a Mountain permit 1/1, Level 5 met, "Clear an area beside it first", Open greyed): "got the
permit but still can't clear the mountain". The next area needed an area beside it cleared to the last object
(hundreds of swings each), which nothing had made clear; the owner's save had the middle area open and nothing cleared.
The permit and the Town level are the gate now: any area beside an open one can be opened (`MountainClear.openable`);
the card says "Open an area beside it first." for the far ones. test_mountain_clear updated.

## D848 — A cargo crate shows its reward (16 Dec 2026)
The owner's screenshot (the cargo ship, every crate "Loaded"): "loading a cargo crate should give a reward". Loading
already paid coins (its goods' price × 1.35) and XP, and every crate a bonus of kokorozuke and a rare seed, but only a
passing toast said so. Each crate's card now shows what it pays (+n銭, before and after loading), a line above says the
bonus for loading every crate (or that it is yours), and the coins fly to the purse with a coin sound when it loads.
`Ships.crate_coins` is the one sum for the card and the rule.

## D849 — Chapter 5: plant 5 bamboo groves and build a chicken coop (16 Dec 2026)
The owner's screenshot (chapter 5: "Plant a persimmon tree", "Build a duck house"): "change this to plant 5 bamboo
trees and build a chicken coop instead". c5_persimmon is now "Plant 5 bamboo groves" (plant_bamboo_grove, 5) and
c5_ducks "Build a chicken coop" (build_chicken_coop); their ids are kept, so a save that finished them keeps them
finished. Chapter 6 asked for the first chicken coop: it asks for the duck house now (c6_coop: build_duck_house), so no
task repeats and the ducks stay in the story; Kinzo's chapter 6 line and pictures speak of ducks and duck eggs. Both
the bamboo grove and the coop open at level 2.

## D850 — Rush in a pen's window, Rush all, and Claim all in Achievements (16 Dec 2026)
The owner's screenshot (the Duck house window: three ducks eating, 4:52 each): "a rush button for the animals too, and
a rush all; the same in achievements: a claim all button". A pen's Animals tab shows the Rush button (the lightning,
the price, the coin: UiStyle.rush_button) under each animal still eating (the existing `rush {kind: animal}`), and
"Rush all · n銭" beside Feed all and Collect all: a new request `rush_pen {pen, pay}` makes every animal still eating
ready for the sum of their rush prices (`MarketRules.pen_rush_price`), in coins or kokorozuke; test_market_rules
checks it. Achievements: "Claim all (n)" on top of every section claims every reward earned and not claimed, in any
section, each through `claim_achievement`, one toast with the total.

## D851 — Feed all counts every animal fed; goal pictures for trees, farm buildings and feeding (16 Dec 2026)
The owner's screenshot (chapter 6, "Feed your animals 10 times" at 2/10): "Feed all counts as 1 time instead of the
number of animals fed". `feed_animal` recorded one "feed" a request; it records the number fed now (the goals and the
achievements add that amount). test_market_rules checks it. The same screenshot: "Plant a yuzu tree" had no picture
(it looked for an icon named yuzu_tree) and the feeding goal showed the generic page: a tree goal shows the tree's
picture (tree_<id>, else its fruit), a farm building goal the building's (fac_<id>), feeding the feed mill, gathering
the basket.

## D852 — Chapter 6: build a feed mill before the duck house (16 Dec 2026)
The owner: "add to chapter 6: build a feed mill before building the duck house". A new goal c6_feed_mill, "Build a
feed mill" (build_feed_mill; as the duck house: 100 coins, 3 kokorozuke, 20 XP), order 29, right
before c6_coop (the duck house); every later goal's order moved up by one (saves keep goals by id, not order). No other
chapter asks for the feed mill. It opens at level 4, which chapter 6 reaches (test_chapter_order's rule).

## D853 — A new hire is shown at once, where they work (16 Dec 2026)
The owner: "after hiring a farm helper or market staff, show them right away; now it doesn't". The staff were brought
in by a deferred refresh after the request, standing at the farm yard or at their counter, often off screen, a night
spirit hired by day hidden until dusk, and a farm helper only once a job was picked. Now, when the welcome card (after
the job is chosen) closes: the staff are refreshed at once, the window closes, the view goes to their place (the farm
for farm jobs, the market for a stall or taking orders), centres on them and points the arrow at them; off their
shift, a line says when they start (7 pm or 5 am). Not tested in the game yet (the owner was playing).

## D854 — Chapter 4: craft something at the craft table (16 Dec 2026)
The owner's screenshot ("Build the craft table" 1/1, done at once: the craft table stands on every farm from the start,
D531): "change this to craft a thing at the craft table". c4_craft is now "Craft something at the craft table" (kind
made_at_craft_table): collecting a workshop's work records `made_at_<workshop>` for each batch, so any workshop can be
asked for the same way. Its guide (click the craft table, choose something, collect it), its place (the farm) and its
picture (the craft table) come with it.

## D855 — Chapter 5: feed your animals 3 times (16 Dec 2026)
The owner's screenshot (chapter 5, "Feed your animals 5 times"): "3 times is enough". c5_feed's target is 3 (with D851
a coop's three chickens fed at once count 3).

## D856 — Water five times dearer, on the farm and in the market (16 Dec 2026)
The owner: "increase the price of water ×5, both farm and market". `MarketRules.WATERS` (one table for every water
part, the farm's and the market's, and for opening a water): the river 1500銭 (was 300), the lake 4500 (900), the sea
10000 (2000); the levels stay 4, 8 and 12. Parts already bought stay bought. The tests that open waters were given the
coins.

## D857 — No red lines turning on the maps; no dark shade over the water in build mode (16 Dec 2026)
The owner's screenshot (the market's land map: long red lines across it that turn): "what is the red line turning on
the map? remove it". The lanterns' warm streaks on the water (MarketWorld._add_reflection) are cards turned toward the
player's camera; the maps' cameras (the land office, the waters, the farm's land and waters: from straight above, with
the live world) drew them as long red strokes turning with the player's view. They are on `MarketWorld.VIEW_ONLY_LAYER`
now, which those four cameras leave out. The owner's second screenshot (build mode, a bridge in hand: a dark slab over
the river hiding the green footprint): "what is that? remove it from all the water". It was the overlay's shade for
cells not owned (water parts not bought among them), drawn above the footprint: water is no longer shaded (land not
owned still is), and the overlay draws first (render_priority -10), so the footprint and a piece in hand always show
over it. Not seen in the game yet (the owner was playing).

## D858 — Fishing: a free view, livelier fish, a leap on the pull, and the player casts again (16 Dec 2026)
The owner: "in fishing mode the player can move the camera as they like, zoom in and out; improve the bait's animation
when the fish bites: the shadow swims in and out, an animation when it really bites, and for the bait and the fish
when the player pulls; it doesn't cast again by itself: the player clicks the water or the button to cast again".
FishingCast: the first-person view turns round the eyes (drag with the mouse, or the arrow keys; up to 80° each way,
35° up and down) and zooms (the wheel, + and −; field of view 28°–80°); a click (press and let go without moving)
strikes, a bite is struck at the press so its timing is kept; a small line says how. The float flies out from the rod
in an arc and lands with a splash; the shadow swims in on a curve round the bait, head first; each nibble darts in
(the float dips) and backs off to one side; the real bite: it lunges, the float is yanked under and dragged about, the
shadow thrashing, splashes and drops; the pull: a big splash, the fish bursts out, leaps high wriggling and swings in
on the line. Between rounds (after a catch's card, a miss or reeling in) the line waits: Cast (bottom middle), a click
on the water, Space or E casts again; Quit or Esc leave (`ask_cast`; game_play's loop waits on it). Not tried in the
game yet (the owner was playing).

## D859 — "Upgrade n times" also offers the farm's workshops (16 Dec 2026)
The owner's screenshot (chapter 11, "Upgrade 5 times": Upgrade Vegetable stall, Sweets stall, Tea stall, Dango café):
"add the farm's factories to this list as well". Under the market's shops still below their top level, each workshop
built on the farm still below its top step gets "Upgrade <name>" (up to four): it goes to the farm, centres on it and
opens its Upgrade tab. A factory's upgrade already counted toward the goal (`upgrade_factory` records "upgrade").

## D860 — Farm buildings turn all the way round when moved; pens and workshops can be sold for half (16 Dec 2026)
The owner: "after placing an animal pen or a factory on the farm, clicking it again it turns only a few ways, not 360;
add a resell option to pens and factories, with a confirmation that the player gets 50% of the total spent back".
Build mode turned a placed building 90° a press (a new one 15°): every held thing turns 15° now. A chosen pen or
workshop (not the craft table every farm has) gets Sell: a card says what it cost in all (its copy's price, every
upgrade step or pen expansion, the animals bought; materials not counted: `MarketRules.farm_building_spent`) and that
half comes back (`farm_building_resale`, to 10); `sell_farm_building {id}` refuses while it is making something,
removes it with its animals, upgrades and jobs (its worker has no job then). test_market_rules checks it.

## D861 — Fewer decorations asked by the chapters, at most 10 (16 Dec 2026)
The owner's screenshot (chapter 12, "Place 20 decorations"): "20 decorations is too much: reduce it from chapter 1,
like 1-3-5-9-10 at most". The decoration goals now climb 1 (chapter 3, "Place a decoration"), 3 (chapter 5), 5
(chapter 7), 7 (chapter 9), 9 (chapter 11), 10 (chapter 12); chapter 15's 6 stays. Ids kept (saves unchanged).

## D862 — Deep water blue, not green (16 Dec 2026)
The owner's screenshot (the market's river at golden hour: its deeper channel a green slab with straight sides beside
a bluish shallow strip): "remove this green thing under water". Nothing is placed there (the save's pieces checked);
it is the clear water's colour for deep water (`deep_colour`, the more water is seen through, the more of it), a dark
green: now a dark blue-teal like the shallow water's (river 0.08/0.17/0.22, lake 0.08/0.16/0.23, the shader's
default too). Not seen in the game yet (the owner was playing): if a straight-edged band still shows, it is the
river's bed, to look at in the copy.

## D863 — Rush all in a factory (16 Dec 2026)
The owner: "a rush all button in the factory too". A factory's Make tab has "Rush all · n銭" beside Collect all: a new
request `rush_factory {workshop, pay}` finishes every job still being made for the sum of their rush prices
(`MarketRules.factory_rush_price`); it counts as a rush and as rushing what is made (the chapters' goal).
test_market_rules checks it.

## D864 — A new hire shown for 4 s, then the window comes back (16 Dec 2026)
The owner's screenshot (D853's arrow over a new seller, staying): "reduce the time to 4 s, then open again the window
that was open". The window the hire was made from is set aside (hidden), not closed; the view goes to the new hire with
the arrow (or the line saying when their shift starts); after 4 s the arrow goes, the view returns to the place the
player was in, and the same window shows again, refreshed.

## D865 — The lost & found's returned list: aligned, with what each return gave (16 Dec 2026)
The owner's screenshot (Returned: Letter → Shio, Folding fan → Karakasa, Little bell → Konta, the faces at different
places): "make the avatars aligned and add the reward the player got". Each row has fixed columns (the thing, its name
120 px, the arrow, the face's box 38 px, the owner's name 110 px), then the reward in gold: +25銭, +1心付 when a tip came,
♥ +1, +5 XP. `return_lost` now keeps each return's reward in `lost_returned` (coins, kokorozuke, hearts, xp); older
entries show the usual coins, heart and XP.

## D866 — Chapter 12: build a tofu shop (16 Dec 2026)
The owner: "chapter 12: add build tofu stall". A new goal c12_tofu, "Build a tofu shop" (build_tofu_shop: the market's
Tofu shop, open from level 2; 400 coins, 12 kokorozuke, 50 XP), chapter 12's first (order 74; every later goal's order
moved up one; saves keep goals by id). A tofu shop already standing counts (goal_have: what stands now).

## D867 — The story never ends early; a save that ended early goes back to its chapter (16 Dec 2026)
The owner: "I'm only at chapter 12: why did the chapter end and the challenges start, and the chapters' book shows
every chapter from 13 to the end?". The owner's save: chapter 12, every goal it had claimed, the story marked over
(-1). When a chapter's last goal was claimed, the game asked `next_chapter`; the rule reads the goals from disk, where
D866 had just added "Build a tofu shop" to chapter 12, so it answered "not ready"; the game took any refusal for the
story's end (the challenges came, the book showed every chapter done). Now only "story_done" (no next chapter) ends
it; another refusal leaves the chapter as it is and isn't asked again until a goal is claimed (no loop of endings).
And a save marked over while its chapter still has goals or a next chapter exists goes back to its chapter
(`_story_still_going`, at start and whenever the goals card shows): the owner's save continues chapter 12 with the
tofu shop, then 13.

## D868 — "Furnish the farmhouse" has its Go there buttons (16 Dec 2026)
The owner's screenshot (the orders of the day: "Furnish the farmhouse: place 2 pieces", no button): "it needs to go to
the farm, pointing at the farmhouse: add that button". The challenge has "Go to the farmhouse" (to the farm, the view
on the farmhouse, the arrow over it) and "Open the farmhouse" (its window at once). `_farmhouse_node` finds it among
the farm's pieces.

## D870 — Chapter 13 waits for level 10; the challenges stay beside the chapters; chevrons on both buttons (16 Dec 2026)
The owner's screenshot (chapter 13 started, the island's ship to charter): "13 only opens when the player reaches
level 10; then keep showing the challenges and the chapters, the player can switch any time; add a chevron to the
Chapters and Challenges buttons so the player knows they fold and expand". `MarketRules.CHAPTER_LEVELS` {13: 10}:
`next_chapter` refuses "locked" below it (the island opens at 10 too); meanwhile the chapter card says "Chapter 13
opens at Town level 10." and points to the challenges. The day's challenges open at the twelfth chapter's end
(`challenges_open`: story_seen -2, kept; or the story over; or past chapter 12) and stay, beside the chapters: the HUD's
`view` ("chapter" / "challenges"): Chapters and Challenges each show theirs, or fold the card when it already shows
it; their chevron ▼ open, ▶ folded (the game's fonts have no ▾ ▸: the card picker's ▾ is ▼ now too). The "?" hint and
the book button follow the view.

## D871 — A save already in chapter 13 below level 10 goes back to chapter 12 (16 Dec 2026)
The owner's screenshot (Town level 8, "Chapter 13 · A light out at sea"): "I said chapter 13 starts from level 10: why
does it still show here?". The save had gone on to 13 before D870's gate. `_story_still_going` (at start and each time
the goals card shows) now moves a save whose chapter needs a higher Town level back to the chapter before (its opening
mark dropped, so it plays when the chapter really starts; its goals' progress kept), with the challenges open.

## D872 — No tour after a hire: the welcome card is enough (16 Dec 2026)
The owner: "remove going to the area and showing them working after hiring a helper or staff: just the pop-up is
enough". After the welcome card the staff are refreshed (they are there at once) and nothing more: the view stays and
the window stays open. `_show_new_staff` (D853, D864) is no longer called.

## D873 — Night fishing lights, a rod that casts and pulls, and zoom on a laptop's trackpad (16 Dec 2026)
The owner: "at night it's too hard to see when fishing: add a light glowing on the rod; a real animation to pull up
and cast the rod, as in real fishing; and why can't I zoom in and out on a laptop?". FishingCast: the rod turns at
the hand now (a grip, a tapering length; `_rod_pitch` tweened): the cast swings it back over the shoulder, whips it
forward (the float leaves on the whip and flies out in an arc), and it settles with a spring; each nibble nods its
tip, the bite pulls it down jerking; a strike yanks it up and holds it high while the fish fights, a miss lifts it
and lets it down. A lamp at its tip (a warm light, 4.5 m) and the float's glowing top (with a small green light on
the water) brighten as night falls (the place's lantern_glow). The trackpad: MarketCamera's two-finger swipe zooms up
and down like a wheel (sideways it still moves the view), the pinch is stronger; fishing takes the pinch and the
two-finger swipe too. Not tried in the game yet (the owner was playing).

## D874 — Fishing: cast where the player clicks on the water; the camera keys turn the view (16 Dec 2026)
The owner: "wherever the player clicks on the water, the rod and the float go there in fishing mode; the keys that
move the camera should work too". Between rounds a click casts to the water under the mouse (2.5 to 16 m from where
the player stands; land, too near or too far: a line says so): the float lands there, the rod turns toward it (its
height and length kept). Held, A / D / Q / E and the arrows turn the view, W / S tilt it (as the world's camera keys);
Space strikes or casts (E no longer strikes: it turns, with Q). Not tried in the game yet.

## D875 — In the mountain each click is a swing (16 Dec 2026)
The owner: "click count in the mountain" (chosen: each click = 1 swing). A press on an object to clear counts one
swing at once (it waited for the hold to build one up: a quick click did nothing); clicks on the same object add up
before they are sent, none lost; holding still swings about 5 a second. The rule's pace check (5 a second, a few
over) lets fast clicking through.

## D876 — The card opens on the challenges when the chapter has nothing to do (16 Dec 2026)
The owner: "entering the game, open the challenges if the chapter is not available". When the chapter's goals are all
done and the next chapter waits for its Town level (D870), the goals card shows the day's challenges by itself
(`hud.show_view`), on entering the game and whenever it comes to that; once the player presses Chapters or
Challenges, their choice is kept for the session (`view_chosen`).

## D877 — The laptop's pad: two fingers move, the pinch zooms (16 Dec 2026)
The owner: "fix the pad on the laptop: two fingers move like WASD, and zoom in and out is two fingers apart and
together". D873's two-finger up/down zoom is undone: a two-finger move pans the camera every way (in fishing it turns
the view); the pinch zooms (D873's stronger pinch kept).

## D878 — A "sell" challenge also says where to make more, with a button (16 Dec 2026)
The owner's screenshot (Orders of the day, "Sell 8 Matcha": where to sell it, the storehouse's count): "these tasks
should show a button to go to the factory to make it too". Under the storehouse's count, "Where to make more": each
farm workshop that makes the good and is built ("Make at <name> →": to the farm, the view on it, its Make tab); a
crop: "Plant it on the farm"; a fruit: "Pick it from your trees"; a workshop not built yet: where to buy it.

## D879 — A good's details lead to Priority (16 Dec 2026)
The owner's screenshot (the Azuki beans' details: where it comes from, sold at, its numbers): "this kind of window
also has an instruction, clickable, to the priority window". The last of a good's "where" rows: "Make it a priority:
on sale, or first in line" opens Priority on the good's own tab (a crop: Crops; a fruit: Orchard; a workshop's good:
Workshops; an animal's: Animals; else the market's sale), its card blinking (`open_priority(tab, blink)`).

## D880 — "Get it" always on a good's task; the farm's own workshops counted (16 Dec 2026)
The owner's screenshots ("Sell 8 Matcha": no Get it, "Made at: Tea Roaster. Buy one…"; "Sell 5 Imo yōkan": Get it,
yet "Made at: Sweets Kitchen. Buy one…" while it is being made there): "still no Get it button like this one". Get it
showed only while the storehouse had none: it shows on every make, grow and sell task now. D878's "Where to make
more" took only the workshops bought (farm_built): the farm's own (the sweets kitchen, the tea roaster…) count now
(a farm building not bought is not in the layout at all), so their "Make at …" buttons show.

## D881 — Priority's first tab lists every priority, with filters (16 Dec 2026)
The owner's screenshot (Priority, "On sale": the goods on sale by kind of shop): "this should not just show what is on
sale: also the priority (making) and the helpers-do-it-first goods, with filters". The first tab is "Priorities": the
goods on sale (by kind of shop, with their sale button), the goods the helpers do first (with "Not first"), the
workshops' priority jobs (the workshop, the time left, Open); chips (All, On sale, Helpers do it first, Being made
first) show one kind. Nothing yet: a line says where each kind is set.

## D882 — A highlighted row blinks and is scrolled to, like a card (16 Dec 2026)
The owner's screenshot (a good's details: "Make it a priority: on sale, or first in line" → Go there): "clicking this
should open the right window and section, scrolled to the item, blinking". D879 opened Priority on the right tab with
the good as `highlight`, but only grid cards blinked (D703); Priority's tabs are rows. CatalogWindow.row() now blinks
a row whose words hold the highlighted name (`_maybe_blink`; not section titles) and scrolls to it once, as a card;
`_blink` and `_scroll_to` take any control, and the scroll looks through the rows too. Every window that sets
`highlight` gains it.

## D883 — Achievements' Claim all shows the reward card (16 Dec 2026)
The owner: "the Claim all button shows the reward pop-up". Achievements' Claim all (D850) said its total in a toast:
it claims every earned reward, then shows the reward card ("You received", `_reward_card` from the state before and
after), with the fanfare and the coins flying. The daily tasks' Claim all and the lost & found's Return all already
show it (REWARD_ACTIONS).

## D884 — "Get it" never sends to the orders' list: rare crops to the rare corner, the rest by their details (16 Dec 2026)
The owner's screenshot ("Sell 21 Golden rice": Get it opened Orders): "Get it for a rare seed's good still needs to
open Tama's store: why does it open Orders? fix it and check everything else". `short_fix`'s fallback was the orders'
list (rare crops, goods with no recipe or tree known, materials, dishes cooked at stalls, goods not opened yet). Now: a
rare crop goes to the fields when its seeds are in hand, else to Tama's store's seeds (the rare corner, its card
blinking); a good not opened yet opens its details; anything else takes the first way to get it from its details
(`_item_story`: the forest for a material, the stall that cooks a dish, a water for a fish, its tree…), else its
details. Order-related buttons (an order task, an order's "what's missing") still open Orders, where they belong.

## D885 — Shop tasks show their shops and their goods, like a good's task (16 Dec 2026)
The owner's screenshots ("Sell 18 goods at your Tofu shop": only "Open Tofu stall"; "Sell 9 Aburaage": the shop with
its shelf, the storehouse, how to make it): "why doesn't this have it? add it to every task of this kind". A "sell at
your <kind of shop>" task now lists the player's shops of that kind (picture, name, on its shelf, Open: its Setup) and
what they sell (each good: stored, on shelves, Get it), none: where to build one; "Sell n goods today" lists every shop,
the emptiest shelves first (`_shops_panel`).

## D886 — A full shelf still takes a new good: it replaces the first (16 Dec 2026)
The owner's screenshot (a stall's Setup: "The shelf is full: lower a good to 0 to make room", every good below dim):
"let these be clickable even when the places are full: it replaces the first one". The storehouse's goods stay
clickable on a full shelf: a tap takes the first good off (as lowering it to 0 does: the same plan, without it) and
puts this one on; the line says "a tap takes the place of the first, <name>", each button's tooltip which good it
replaces.

## D887 — A shelf's goods: "Put first" instead of their number (16 Dec 2026)
The owner's screenshot (a stall's Setup: each good with its number 1–5): "change the number to Put first". The number
button (a tap moved the good to the front) says "Put first" now; the first good's, dim, says "First".

## D888 — Take off, beside a good's sale in Priority (16 Dec 2026)
The owner's screenshot (Priority's list: Golden rice, −20%): "add a Take off button". In Priority's lists (Priorities and
Market) a good on sale has "Take off" beside its sale: off sale at once (`set_sale` 0). The sale's own picker still
has "Take off sale".

## D889 — The chibi animal pictures replaced by the realistic ones (16 Dec 2026; the rest to render)
The owner's screenshot (a reward pack: Stag beetle, Wild hare…) and choice: "the cute big-eyed animal pictures are the
old ones: replace them everywhere". The creatures that are goods too (the wild hare, the beetles, the firefly, the
bell cricket, the butterflies) show their realistic good's picture wherever their animal picture was asked for
(`Icons.SAME_PICTURE`), and a wild find's picture is its own good's when the good is the creature itself
(`Icons.find_picture`: the Collection book, the catch cards). Still chibi: the farm animals (chicken, cow, shiba, cat,
duck, heron, goat, sheep, rabbit) and the wild deer, fox, tanuki, squirrel, macaque, boar piglet, serow, white hare,
dragonfly: their realistic pictures are to be rendered from tools/blender/animals_real.py's models (Blender, then the
icon capture: Godot), when the owner's game is closed. The animals walking in the world are still the owner's Tripo
models (chosen 12 Dec).

## D890 — A new list of challenges, paid for (16 Dec 2026)
The owner's screenshot (Orders of the day: "Today's orders are done. A new list comes with the next day."): "add an
option to start a new challenge list by paying coins and materials, and just a few night coins". Once today's list is
done and its pack claimed, the card has "Start a new list now": a card with its price (coins: 120 a Town level, at
least 500; planks 4, nails 4, rope 2; 2 kokorozuke; each more list that day ×2, ×3…), then a fresh list for the rest of
the game day with its own pack (`daily_again`; `DailyOrders.again_price`; the list made by `_make_list`, shared with
`daily_new`). test_daily_again checks it.

## D891 — A bought plot's land goes to its edges (16 Dec 2026)
The owner's screenshots (the land map's squares "Yours"; by the shore, beside a tree on bought land: "Not your land
yet"): "the land in the green square is the player's once bought, but it should reach the land's edge, not just inside
the square". MarketGrid.owned_cell: a cell in no plot (the strips between plots, the shore, the margins) goes with the
nearest plot within 8 m (EDGE_REACH) and is owned when that plot is; plot_at gives that plot too, so a click there
offers the right land to buy. The water still has its own parts to buy.

## D892 — The farm: its land to the fence, the lakeside to buy, the lake's water to buy, no fence on the shore (16 Dec 2026)
The owner's screenshots (a bamboo grove by the farm's fence, its edge unusable; the meadow beyond the south fence down
to the lake; the land map): "same for the farm: why can't the edge be used? add the lake for the farm: water the player
can buy, also this part outside the fences: buyable, and the fence gone where it reaches the lake". The farm's land
reaches its fence (FarmLandRules.on_farm_land: each owned rect grown 1.5 m, FENCE_OUT); a new area "The lakeside"
(x −41..40, z 29..50: 6000銭, level 10) from the farm's south edge down to the lake; the lake's parts are sold again
(farm_water_plots: the stream's and the lake's; D812 had dropped them), and `farm_water_at` names the lake by its shape
(data/terrain/farm_world: (0, 64), 44 × 16 m; it named every water east of x 0 below the stream "sea"); the boundary
fence leaves out every piece within 5 m of water, so a shore has none. Not seen in the game yet (the owner was playing).

## D893 — Costs as big pictures, have / need; the land's edge goes with any owned plot near it (16 Dec 2026)
The owner's screenshot (Start a new list now: its price as words): "show an icon, how many the player has and how many
are needed; make sure the icons are not too small". BuildConfirm takes `need_list` [[icon, have, need]]: each a 56 px
picture with "have / need" under it (green, red when short; 10.0k past ten thousand), the main choice off while one is
short; the new list's card uses it (coins, kokorozuke, planks, nails, rope). And the owner's next screenshot (the shore
by the owned town still "Not your land yet": "still bug"): D891 gave a cell in no plot to the nearest plot, here the far
bank (not bought), nearer than the town; now a cell in no plot is the player's when any plot they own is within 8 m.

## D894 — A farm building the same size in hand and placed; the cow barn smaller (16 Dec 2026)
The owner: "the cow barn shows bigger in hand than when placed: fix it; reduce the cow barn, it is too big; check the
others". Placed, a farm building loses its yard, edge stones and banner pole (PlaceBase._place_scene, D252); in hand
(build mode's `_model_of`) it kept them: they come off in hand too. FarmBuildingData.model_scale (1 as made): the cow
barn 0.75 (its model 8.7 × 6.5 m, 4.8 m high, against 4–7 m and 1.6–3.6 m high for every other pen and workshop,
measured from their .glb files), used in hand and placed (a player's size multiplies it). The others are kept. The
owner's town hall over the path tiles: its footprint (5 × 4 cells) holds its model (9.3 × 8.0 m at 0.66) on paper:
to be looked at in the game.

## D895 — A milestone's pop-up claim asks first and never fails silently (16 Dec 2026)
The owner's screenshot (Achievements: "The whole farm" still "Claim" after claiming it on its pop-up; the save: earned,
not claimed): the pop-up's Claim now asks before the card closes, a refusal says why, and the window under it is
refreshed (its card shows claimed at once).

## D896 — Night fishing: a wider lit pool round the float; a miss pulls the rod up (16 Dec 2026)
The owner's screenshots (night fishing: the float's glow small, the fish shadows hard to see; a fish gone): "make the
light clearer on the water so the player can see the fish's shadow"; "when the fish gets away, pull the rod up". The
float's light at night is stronger (2.6), wider (5 m) and higher over the water (0.9 m), white-green; the shadow darker
at night (alpha 0.85, 0.5 by day) against it. A miss, a late strike or reeling in lifts the rod high and pulls the line
out of the water, the float swinging up to hang under the tip until the next cast (which starts from there).

## D897 — "Place decorations" also leads to the farm's decorations (16 Dec 2026)
The owner's screenshot ("Place 4 decorations: make the market and the farm cozy": only "Decorations (market shop)"):
"there should be a button for the farm too". The task also has "Decorations (Tama's farm store)": to the farm, the
store's Decorations tab.

## D898 — "Your places": every shop, pen and factory, opened where the player is (16 Dec 2026)
The owner's screenshot (the Toolkit): "add one more button: a window with sections, shops, animal pens, factories,
where the player picks one of theirs and its own window opens (no need to move to the area)". The Toolkit's "Your
places" (the town lot's line icon): Shops (each its shelf), Animal pens (animals, ready, hungry), Factories (making
n/m, ready), a card each, coloured by how it is doing; a click opens that place's own window (open_store,
open_pen, open_workshop) without travelling.

## D899 — The story books: faces, a brush circle, watercolour, a seal (16 Dec 2026)
The owner's screenshot (a character's story book: 第一章 and the story's words on plain paper): "add the people's small
avatars, more like painting, make the books interesting to read, not boring; the same for the chapters' book".
StoryBook: every page has a soft watercolour wash at its edges (sakura, indigo, leaf, amber: the same each time); a
character's chapter shows their portrait in an ensō (the brush's circle) on the left page, and on the right their
small face and name over the story, its first letter big in vermilion ink; the chapters' book tells each chapter as
said: every line with its speaker's small round face and name (in vermilion), then its tasks under an ornament; each
opened chapter's folio has a red seal with its number in kanji. Not seen in the game yet (the owner was playing).

## D900 — "Your places" comes back when the place's window closes (16 Dec 2026)
The owner's screenshot (Your places): "the window after it should reopen the previous one when closed". A card no longer
closes the list before opening the place's window: it opens over it (D426), with Back, and closing it (Back, ✕, Esc)
shows Your places again on the same tab.

## D901 — Decorations bought several at once in Tama's store (16 Dec 2026)
The owner's screenshot (Tama's store, Decorations): "why can't decorations be bought several at once?". A decoration's
card opens the buy card (how many, up to 99, what is owned, the total), as seeds, tools and saplings do; `buy_decor`
takes a count (its price × the count; counted as that many bought for the tasks).

## D902 — The Priority button's green dot (16 Dec 2026)
The owner's screenshot (the Toolkit's Priority): "when there are goods on priority, show a green dot". The button has a
green dot with how many priorities there are (goods on sale, the helpers' first goods, the workshops' priority jobs),
none: no dot; kept up to date with the HUD's other badges.

## D903 — Tasks to put a helper on a job: in the chapters and the challenges (16 Dec 2026)
The owner: "in the challenges or the chapters, add tasks like hiring a helper for a specific role". A goal kind
`job_<job>` (state: how many staff are on that job now, GameState.staff_on_job; a tool spirit's own job counts): three
new chapter goals at their chapter's end: chapter 8 "Have a crop keeper (a helper on the fields)", chapter 9 "Have an
animal keeper", chapter 10 "Have a factory keeper" (every later goal's order moved up; ids for saves). The day's
challenges add "Have a <role> on the farm" (hire_job, measured: DailyOrders.measure "job") from level 5 for a farm job
with work to do and nobody on it (the fields, the orchard when trees grow, the animals when a pen stands, the
workshops, the orders when there are some). Each: the person picture, its guide (open Staff, hire or pick, give the
job), Go there to Staff's farm helpers, locked until farm helpers open (`_goal_lock`).

## D904 — Your places: each card's level and its staff (16 Dec 2026)
The owner's screenshot (Your places, Shops: "On its shelf: n"): "show the level and the staff too". A shop's card: its
name with "Lv n", under it "Shelf n · 1 seller / n sellers / no seller"; a pen's: "Lv n" (its size), its animals and
"a keeper / no keeper" (an animal keeper); a workshop's: "Lv n" (its step), what it makes and whether a factory keeper
or its own worker is on it.

## D905 — Goods on sale go on the shelf first (16 Dec 2026)
The owner's screenshot (a stall's Setup, Soybeans −20%): "when Fill shelf is clicked, the goods on sale always first".
Fill shelf orders the goods on sale first (the bigger sale first), then the special, then as before; a seller filling an
empty place or swapping a sold-out good picks a good on sale first too, then the dearest (`_better_pick`).

## D906 — The lantern boat stall upgrades like the other shops (16 Dec 2026)
The owner's screenshot ("Upgrade your sushi stall one level" → "Upgrade Lantern boat stall"): "the sushi stand has only
one level? add more". The lantern boat stall (a sushi stall on the water) had one model, so one level: its piece's
models are its levels. It has three now (the sushi kind's levels: a bigger shelf, faster sales), all the boat stall's
model for now: the other boats don't fit its 6 × 4 m on the water (the lantern boat 2.4 m, the yakatabune 9.3 m long).
A grown look for levels 2 and 3 is to be modelled (Blender), at the owner's word.

## D907 — The lantern boat stall grows with its levels; the missing pictures rendered in Blender (16 Dec 2026)
The owner: "ok, continue" (the grown look for D906's levels), then "it still shows the outline icon: fix it" (the
Ship ticket office's card). tools/blender/world_objects.py: the boat stall's parts shared (`_boat_stall_parts`;
level 1 exports byte for byte as before), boat_stall_lv2 (a vermilion bench under the eaves, a red nobori banner at
the stern, a string of lanterns from the prow pole to the roof, flower boxes on the rails) and boat_stall_lv3 (that,
and a little upper room on the roof: railing, shoji wall, its own tiled roof, lanterns; a gold-edged sign, an indigo
banner), 6.1 × 3.3 m like level 1 (5.5 m high at 3); a preview showed level 2's wagasa through the roof's corner: no
umbrella. The lantern boat stall's levels are the three. tools/blender/render_icon.py renders a model's full-art
picture as the icon capture frames them (FOV 24°, 24° turn, 30° down, 256 px, transparent) when Godot can't run (the
owner's game open): catalog_ship_ticket_office, catalog_old_road and fishing_rod (the rod thickened for its picture).
Their .import files come from the owner's editor on its next look at the folder.

## D908 — The rest of the chibi animal pictures replaced by realistic ones (16 Dec 2026)
D889's left-over: the farm animals (chicken, cow, shiba, cat, duck, heron, goat, sheep, rabbit) and the wild deer, fox,
tanuki, squirrel, macaque, boar piglet, serow, white hare and dragonfly. Their realistic models (tools/blender/
animals_real.py, built into a scratch folder: the owner's Tripo animals in the world are untouched) rendered by
tools/blender/render_icon.py over the animal_*.png pictures (the same files: their imports stand). The animals walking
in the world are still the Tripo models (12 Dec); the pictures now follow the realistic style the owner chose.

## D909 — A shop's seller stands in front of it (16 Dec 2026)
The owner's screenshot (the tofu shop: its seller's name plate inside the building): "the tofu stall's helper is
inside the building: staff need to stand in front". The seller's spot came from the level's buy distance (1.5–2.3 m),
less than a big shop's depth: when the model's own front edge (PlaceBase._local_box, by its scale) is further out,
the seller stands 0.55 m past it, beside the middle; and an upgraded (bigger) shop places its sellers again.

## D910 — The day's challenges: the ones to do first (16 Dec 2026)
The owner's screenshot (Orders of the day: four done ones on top, Sell 29 Tea leaves under them): "show the challenges
not done first". The card's rows: the ones to do first, then the done ones with a reward still to claim, then the
claimed ones (a stable order within each; each row keeps its own guide).

## D911 — Sales stay at 3 for each kind of shop (16 Dec 2026)
The owner: "at most 3 goods on sale in the list", then "I mean in the same shop": D911's "3 in all" was undone (git
revert); the rule stays as D757 made it: at most 3 goods on sale for each kind of shop (a vegetable store's goods, a
sweets store's…), Priority's lists saying "Up to 3 per kind of shop" and counting each kind's n/3.

## D912 — Messages show over windows (16 Dec 2026)
The owner's screenshot (a refusal's message half under the Priority window): "this kind of notice needs to be on top
of the window, not under it, so the player knows what is going on". The HUD's toast is on a CanvasLayer of its own at
80, over every window (35) and card (45–60); its place (under the top bar) is kept.

## D913 — "Hire Old Tetsu" goes to Tetsu (16 Dec 2026)
The owner's screenshot (a guide's step: "Or hire Old Tetsu at the market's water…" → Go there): "this should zoom the
camera to Tetsu". The step's Go there travels to the market, centres the view close on Tetsu (the one hired, else the
first at a water part bought) and points the arrow at him; none yet: a line says he waits once a part of the water is
the player's.

## D914 — An island place's card fits the screen: its costs in one row (16 Dec 2026)
The owner's screenshot (the salt house's card running off the screen: coins, planks, stone, clay each a big "Would
like"): "make a proper window for this". ActionBubble.needs([[id, have, need]]): "Needs", then each cost a 48 px
picture with have / need under it (green / red), side by side and wrapping; an island place's restoration uses it
(coins, kokorozuke when it asks some, materials).

## D915 — The island's chapters ask for the island (16 Dec 2026)
The owner's screenshot (chapter 15: "Sell 60 goods", "Place 6 decorations"): "the island's chapters should be on the
island". The market's and farm's tasks in chapters 13–17 become the island's: sail to the island (13), collect the
landing's catch and gather 12 times on the island (14), collect from its places 3 times and trade at the island 2
times (15), gather 15 times on the island (16), trade 4 times and collect 6 times (17); the restorations, the prayers
and the last chapter's level stay. New counts: `gather_<place>` (every gathering and catching, by its place: the
island's fishing rocks too), `island_collect`, `island_trade` (IslandRules), `island_visit` (arriving there); each
with its guide (sail, then what to do), its picture and Go there (to the island). Ids kept.

## D916 — A restaurant's dishes: "Put first" too (16 Dec 2026)
The owner's screenshot (a noodle place's dishes numbered 1–5): "this kind of shop too: change the number to Put
first". As D887 for a shelf's goods: the dishes' number buttons say "Put first", the first one, dim, "First".

## D917 — A full shelf: the new good goes on top, the last not on sale comes off (16 Dec 2026)
The owner: "with a full shelf, the good put in should go on top of the others, not take one out of the list (a good on
sale or not)". D886 replaced the first good: now the good tapped goes first, the others move down, and the last good
not on sale comes off (the last of all when every one is on sale); the line and the tooltips say so.

## D918 — The creatures in storage: a bug seller, cages to display, release at a temple, a firefly evening, asks (16 Dec 2026)
The owner: "what should we do with the animals and bugs in the storage?" (chosen: all four ideas). The six bugs
(stag, rhinoceros and jewel beetles, firefly, bell cricket, emperor butterfly) are goods of a new shop family "bugs":
the Bug seller (mushi-uri, an Edo cricket seller's stand; data/town/bugs, data/build/bug_stall, level 6, 260銭),
modelled in tools/blender/stall_levels.py (stall_bugs_lv1–3: cages on a table and hung from a bar under a leaf-green
canopy; an awning with rails of cages; and a firefly tower in front, its cages lit at night; `mushikago()` the cage).
Three decorations (Tama's store, level 6, and the craft table from the creatures): the firefly cage (3 fireflies, 2
bamboo; it glows at night: a lantern), the cricket cage (2 crickets, 2 bamboo), the wild hare pen (a hare, 4 bamboo,
2 wood). The temple's new Release tab (hōjōe, the rite of setting creatures free): `temple_release {item, count}`: a
kokorozuke each, the Mythic's favour (Blessed) 90 s more a creature (at most 30 min ahead), fireflies a firefly
evening (5 min each, at most an hour: night visitors come 1.6× as often; its chip on the HUD). Orders may ask for a
bug once one was caught and a bug seller stands (OrderRules.can_make). Pictures rendered (render_icon.py). Not tried in
the game yet (the owner was playing).

## D919 — Windows one fixed size; every item picture clickable with its name; wishes by the game's day (16 Dec 2026)
Three of the owner's notes. "The window overflows the screen: a window of one type should have one fixed size,
everything fitting inside" (the temple's donations row past the screen's edge): CatalogWindow's sheet is always its
one size (D590's SHEET, less on a small screen), never grown by a wide row: the list may hold a row wider than itself
(no sideways bar shown), cut at the window's edge, never past the screen; the donations row wraps. "Items in every
window should be clickable, a tooltip on hover" (the island card's costs): Icons._clickable's tooltip is the item's
name and "Click to see details"; the bubble's costs (needs) and wishes, and the confirm card's costs, use it. "The
wishes counted by the game day": WishRules counts a game day (24 real minutes), not a real day.

## D920 — Night customers bring orders too (16 Dec 2026)
The owner: "why do the night customers have no orders? check and fix". A customer walked in with an order only when a
resident (regular) or of tier 2 (rare) or more; spirits are never residents, and most night spirits are common or
uncommon, so the night had almost none. Every night spirit may now bring an order (the same 45% chance and the same
limits: three offers at once, room in the order slots); the rest was ready for them (a night order taker takes them,
their cancel costs kokorozuke).

## D921 — After the time is moved, the challenges' card is drawn again (16 Dec 2026; to check in the game)
The owner: "changing the time doesn't change the challenges' time" (the timer doesn't move). The day's end follows
the moved clock already (MarketRules.game_day and day_start take time_shift; seconds_left from them); after shift_time
the shift is applied again and the card drawn again at once (not only on its next tick). The owner's report is not
explained by the code read: to be tried in the copy when the game is closed.

## D922 — A market building in hand as big as placed; the bathhouse smaller (16 Dec 2026)
The owner's screenshot (the bathhouse in hand, much bigger than when placed): "reduce it, and its size too". The piece
in hand (market build mode's ghost) took no account of the piece's own scale (BuildPieceData.model_scale, D795); a
town building placed as a slot took none either (only the player's size): both now (MarketBuilder._ghost_scale,
PlaceBase._build_building), so the land office, the pharmacy and the town hall stand at their scale and show so in
hand. The bathhouse's model_scale is 0.75. (The bathhouse itself had no scale: why it looked bigger in hand is to be
seen in the game.)

## D923 — Priority's buttons in columns (16 Dec 2026)
The owner's screenshots (Priority's grow tabs: "Helpers first" and "Priority…" at different places row by row): "the
buttons are not aligned". "Helpers first" (★ or not) and "Priority order…" are 150 wide, "Priority…" 130; a row with
no Priority… keeps its empty place, so every row's buttons stand in the same two columns.

## D924 — Rush without a confirmation card (16 Dec 2026)
The owner: "rush doesn't need a confirmation window". `rush` is out of CONFIRM_ACTIONS: a Rush button pays and
finishes at once (rush_pen and rush_factory never asked).

## D925 — "Restore the island's…": which place, where (16 Dec 2026)
The owner's screenshot (chapter 15, "Restore the salt house and the drying racks", 2/3, its steps general): "this task
isn't clear: I don't know which to restore". A restoration goal's guide lists the island's places in their order:
restored (✓), being restored (its time left), ready to finish, the next to restore (gold, with Go there), the next
waiting for a level, later; Go there (and the task's Sail to the island) sails to the island, centres on that place
and points the arrow at it (no ship yet: the ticket office).

## D926 — Every island chapter task says what to do (16 Dec 2026)
The owner: "all the tasks in the island's chapters need to be clear: check everything". The restorations counted every
place restored (the salt house goal said 2/3 with the landing in it): each is now its own places by name
(`island_places:<id>,<id>`, state: how many of those are restored): "Restore the landing (the island's first place)",
"the salt house and the drying racks" (2), "the islet shrine", "the pearl beds", "the island kitchen and the keeper's
house" (2), "the lighthouse: its stair, its lamp room and its great lamp" (3); their guide names the places in order
("Restore, in this order: …"), how (pay, Restore, its Town level, Finish), and lists every place with the goal's own
marked (▶) and Go there to the next. The island chapters wait for their first place's Town level (14: 10, 15: 11,
16: 13, 17: 14, 18: 15) as 13 does. A restored place's first basket is full at once (its person's welcome), so
"Collect the landing's catch" can be done right after it: then a wait each time. The others (charter the ship, sail
there, gather, trade, collect, prayers, level 20) were made clear by D915 and checked. test_chapter_order and
test_island_rules follow.

## D927 — The order keeper rushes last (16 Dec 2026)
The owner: "the order keeper wastes rush money: if there are empty plots or slots, use them, no need to rush; if the
goods needed are in the storehouse, fill the order; then, when needed, use rush". His turn: the storehouse's goods into
the orders (D818), a finished order handed over, then his usual work (collect a done batch, collect or feed a pen,
start a batch in a free workshop slot, harvest or sow a free plot); only when none of that could be done this turn does
he rush (D499's rush, D722's room-making), once, for what an order still lacks. (It came before his usual work: a free
plot or slot was passed over for a paid rush.)

## D928 — A challenge list runs its own 24 minutes (16 Dec 2026)
The owner: "the day's end won't affect the challenges' time, since we added starting a new list: it counts 24 minutes
from its start to its end". A list keeps its start and its end (start + 24 min, DailyOrders.LIST_SECONDS); its time
left, whether it still runs (`running`), when its pack is earned and when the next comes follow that, not the game
day nor the clock (moving the time doesn't touch it: D921's question gone). When a list's time is up a new one comes
by itself (a pack earned and not claimed still waits); "Start a new list now" (D890) after one is done and claimed,
whenever; the done list's line says so. A list from before (no end) keeps its game day.

## D929 — Every window's rows fit its width (16 Dec 2026)
The owner's screenshot (a shop's shelf: each good's row wider than the window, its price and ✕ cut at the edge, Fill
shelf half out): "no sideways scroll in a window: fit the content inside, for every window". A window's list row
(every row with a picture, on its card, and every other row of buttons) and header row now sits in a FitRow: it asks
for no width of its own, so a wide row no longer widens the list (that was what pushed Fill shelf off), and a row
wider than the window is scaled down to the window's width (words and buttons a little smaller, at most to 40%),
never cut. The shelf's row is tighter too (8 between, no extra gap, the count narrower), so it mostly fits at full
size.

## D930 — Setting creatures free: Max works, kokorozuke and materials back (16 Dec 2026)
The owner's screenshot (the firefly's Set free card, Max doing nothing, "Total: 0 coins"): "Max isn't working; setting
an animal free gives night coins or materials". BuyPopup's Max counted what the coins buy at a price of 0 (one):
nothing to pay now means all of them. A creature set free gives 2 kokorozuke (a wild hare 6) and every 4 set free a
building material (TempleRules.MATERIALS, at random); the card shows what comes back for the count chosen ("You get:
+n心付 +m building materials") in place of a price total, and the kokorozuke fly to their counter.

## D931 — Priority's buttons in line, whatever they say (16 Dec 2026)
The owner's screenshot (Helpers first, one row's further left): "the buttons aren't aligned". The second column's
buttons were 130 and 150 wide (Priority…, Priority order…) and widened with longer words, and a long info line could
make a row wider than the window (shrunk to fit since D929). Every Priority button is now one fixed width (156, words
clipped past it, Helpers first, Priority…, Priority order… and the empty place alike), and the row's info line wraps.

## D932 — Your places comes back, always (16 Dec 2026)
The owner: "closing a shop's, a factory's or an animal pen's window opened from Your places should reopen Your
places". D900 relied on D426's guess (a click inside the open window in the last 4 s: `_from_inside`), which could miss.
A Your places card now names its window as the one it opens from (`_open_from`, set just before open_store, open_pen,
open_workshop); open_window takes it as the parent whatever the click, so Back, ✕ or Esc on the place's
window show Your places again, on the tab it was on, refreshed.

## D933 — The temple's wish links on the right tab (16 Dec 2026)
The owner's screenshot (an item's "Wish for it at the old temple (the market), 3 a day →"): "this should open the right
window and section; check all the others". The Release tab (D918) came in at 1, after Donations, and the wishes' tabs
moved one on, but the link still counted from 1: a good's wish opened the tab before its own (a fish's opened Fruit,
Goods' opened Release). WISH_TAB_FIRST (2) now: the link opens the good's kind's tab, its card blinking; the temple
opened plainly shows Donations when there is something, else the first wishes tab. The other "go there" lines of an
item's details were checked against their windows' tabs (Tama's store, the port, the town hall, the land office,
Priority): right.

## D934 — The town news dot, once read, stays off on entering (16 Dec 2026)
The owner's screenshot (Menu, Town news with its 1): "once opened, the town news should not show the notice again on
entering the game". The dot lit for every market day not yet read, and days pass while away, so each start lit it
again. Once the news has been read, the days that passed while away no longer light it (on start the read day catches
up); a day that begins while playing still does. Opening the news saves at once.

## D935 — Old Tetsu fishes from his rowboat (16 Dec 2026)
The owner's screenshot (Tetsu at the sea, standing at the water's edge, feet in the waves): "he just stands there, under
the water; at the sea he stands on the water: give him a boat, he fishes standing in it; when his bag is full the boat
goes to the port, then he walks to the shop to deliver". Hired, he sits in his rowboat (×1.25, his creel in it), out
from the bank on water deep enough (FisherRig.on_boat; the boat rocks); his rod, line and float as before, cast further
out. A full bag at level 3: he rows to the bank by his place (3.5 s), steps ashore and walks his round of the shops
(D717), walks back, gets in and rows out again. Not hired, he waits a step up the bank on dry ground (never at the
water's edge). To be seen in the game: the boat's height on the water and him sitting in it.

## D936 — Staff who can't be paid leave, with a notification (16 Dec 2026)
The owner: "when the staff's contract ends and the player hasn't the money to pay, they leave, with a notification".
At a game day's end each is paid in turn (the order hired); one whose day's wage the purse can't hold leaves (their
taken order back to the player, a gatherer's allowance back), named in end_day's result: a notification for each
("… left: their day's wage couldn't be paid · hire again in Staff", their face; it pops up on screen too, a click opens
Staff). No debt, as before. test_market_day covers it.

## D937 — No task or order asks for a good out of season (16 Dec 2026)
The owner's screenshot (Orders of the day in autumn: "Sell 29 Sakura leaves", a spring crop, 55 in the storehouse):
"tasks should not ask for goods out of season: fix it in every task and order". The challenges' season check compared
"Autumn" with the items' "autumn" (never equal), so a crop passed only when enough was stored, in season or not (D744's
exception). Now every task and order (the day's challenges, the order board, customers' orders, ships, the daily
quests) asks only for what can be grown or made this season (OrderRules.in_season: its own season and its
ingredients'), stored or not. An order already standing for a good out of season keeps its stock-based check
(still_doable). test_orders_season follows.
D937, the list already made: daily_fix (run once more on every list: `fixed_day5`) swaps a Sell, Make or Grow
challenge for a good out of season, not yet done, for another of that kind the player has sold, made or grown before,
in season (none: dropped); Make challenges are now picked in season too (a dish of a crop out of season).

## D938 — An item's details scroll inside the card (16 Dec 2026)
The owner's screenshot (Chrysanthemums' details, taller than the screen, cut at the bottom): "over the screen again:
put a scrollbar". The details card's lines sit in a scroll of their own, as tall as they are and at most what the
screen leaves under the title (its ✕ always on screen); past that, a scrollbar. The card no longer needs shrinking to
fit for its height.

## D939 — The island sooner (16 Dec 2026)
The owner's screenshot (chapter 15: the drying racks waiting for Town level 12): "reaching level 12 is too long: make
it 10; lower the levels the island's chapters need". The island's places now open: the landing, the salt house and
the drying racks at 10; the islet shrine 11; the pearl beds 12; the kitchen and the keeper's house 13; the
lighthouse's stair 14, lamp room 15, great lamp 16 (were 10–20). The island chapters wait for 14: 10, 15: 10, 16: 11,
17: 12, 18: 13 (D926's gates follow the places); chapter 18's last goal is Town level 16 (was 20), the great lamp's.

## D940 — The order keeper's 24 minutes in orders, coins and kokorozuke (16 Dec 2026)
The owner: "in the order keeper's details, also show the orders, the coins and the night coins made in the 24
minutes". A helper's work log keeps what an order paid (its coins and tip, its kokorozuke) for every order they hand
over (deliver_order, give_request, fill_order); the order keeper's window shows, under "In the last 24 minutes": n
orders delivered, +coins, +kokorozuke.

## D941 — The order keeper's rush limit: any 24 minutes (16 Dec 2026)
The owner's screenshot (the limit 5000 "a day", "today 2000"): "today means 24 minutes, right? If not, make it 24
minutes". It was the clock's game day (reset at its midnight, however soon). Now it is the last 24 minutes, rolling:
each rush is kept with its time and coins (`rush_log`), the limit counts those of the last 24 minutes
(MarketRules.keeper_rush_spent); the window says "per 24 minutes" and "used n in the last 24 min". test_keeper_rush
covers it.

## D942 — Tetsu's boat at the sea only (16 Dec 2026)
The owner's screenshot (two Tetsus' boats on top of each other at the lake): "why two Tetsus on the boat? The one on the
pond is fine, he can sit to fish too: I meant the sea one". D935's boat is now only for a part of the sea; at a river or
a lake part Old Tetsu sits on the bank to fish as before (D656), with his creel, net rack and moored boat. Waiting to be
hired he still stands a step up the bank, on dry ground.

## D943 — "… left" stays in the notification list (16 Dec 2026)
The owner: "the helper-left notification should be in the notification list as well". D936's notice popped up on
screen only (pop-ups are kept out of the bell's list, D598); `staff_left` now pops up and is listed (unread, a click
opens Staff), Notifications.LISTED_TOO.

## D944 — "Buy field plots" says how it is done (16 Dec 2026)
The owner's screenshot (chapter 8, "Buy 2 more field plots": "Tap Build (G) and open Land: buy a field plot. Place it
on your farm land"): "change the instructions: first tell the player to click the locked plots nearby, then the
others; check how it really works". As the game does it: click a greyed-out plot by the field (Land for sale opens,
the next plot bought, each dearer), it joins the field at once (till, plant); once the whole field is the player's,
Land for sale's Place plots sets more anywhere on the farm land. The goal's Buy plots (and its step's →) now travels to
the farm, centres on the next locked plot and points the arrow at it (the field all bought: Land for sale).

## D945 — The animals' pictures from the owner's Tripo models (16 Dec 2026)
The owner's screenshot (the wild hare caught: its realistic Blender picture): "the animals' icons and images are
wrong: use the Tripo ones, except the bugs". The pictures follow the animals the player sees in the world: rendered
(tools/blender/render_icon.py) from the Tripo models in assets/models/animals (chicken, cow, shiba, cat, duck, heron,
goat, sheep, rabbit, boar piglet, deer, fox, macaque, squirrel, tanuki, white hare) and the wild hare's
(assets/models/world/hare_a.glb, its good's picture "hare": the catch card, the storehouse) over the same files (D908's
realistic renders replaced; their imports stand). The bugs keep theirs; the Amami hare, the gull and the serow have no
Tripo model and keep theirs. render_icon.py now frames a rigged model by its posed mesh and leaves out a rig's helper
shape (the Tripo files carry a hidden icosphere).

## D946 — Fewer decoration tasks (16 Dec 2026)
The owner: "from chapter 9, remove the decoration tasks of 10, 11 and 12; and fewer in the challenges". Chapter 9's
"Place 7 decorations" stays; chapter 11's "Place 9 decorations" and chapter 12's "Place 10 decorations" are gone
(chapter 10 had none). The challenges: placing decorations comes in a list about a third of the time (1–3, was always
there, 3–6, often put first), furniture likewise (1–2), and one decorating challenge a list at most (decorations,
furniture or the atmosphere).

## D947 — A farm building's banner on its building, not across its yard (16 Dec 2026)
The owner's screenshot (the sheep fold's name banner, huge, lying across the whole fold): "why is the banner like that?
It should be on the building, like the cow barn". The banner sits on the building's highest wide roof (a part at least
a third as wide as the whole); a fold's wide yard with a small shed has none, and the banner took the whole yard's box.
Now, with no such roof, the highest raised part (the shed's roof) and those near its top carry it (NameBanner.fit_over),
so it sits on the shed, sized to it. To be seen in the game: every pen and workshop of that shape.

## D948 — The Lantern Festival's sales goal halved (16 Dec 2026)
The owner's screenshot (chapter 12, "Sell 300 goods", 243/300): "reduce this, too long". Chapter 12's goal is
"Sell 150 goods" (was 300); a game already past 150 finds it done.

## D949 — The challenges open the moment chapter 12 is done (16 Dec 2026)
The owner: "I finished chapter 12: why doesn't the Challenges button appear right away?". They opened when the next
chapter began (next_chapter, after the twelfth chapter's goals were all claimed and its closing scene played, D870).
Now every goal of the twelfth chapter done (claimed, or ready to claim) opens them at once (story_seen -2, for good):
the Challenges button shows beside Chapters as the card is drawn.

## D950 — Challenges to grow a pen or buy animals, when possible (16 Dec 2026)
The owner: "the challenges can include expanding animal pens or buying more animals, only if possible". Two more of
the town's growth challenges (D673): "Make your <pen> bigger" when a pen the player has can grow at their level (one
step), and "Buy n more animals for your <pen>" when a pen has room (1–3, never more than its room); counted from where
the pen stands when the list is made. Their button opens the pen on the farm, on its Grow tab.

## D951 — Fishing challenges point to the market's water and Old Tetsu too (16 Dec 2026)
The owner's screenshot ("Catch something you have never caught": only "Waters (Tama's store)"): "this can suggest
Tetsu and fishing in the market as well". A catching challenge (catch, a rare catch, a new fish) now offers, when the
player has market water: Fish at the market (to the market, the view on a part of theirs, the arrow over it: a rod in
hand, click it) and Old Tetsu (the view on him, D913); without market water: Buy market water (the land office, its
Waters tab); and the farm's Waters in Tama's store as before.

## D952 — The test run after the owner's session: fixed and green (16 Dec 2026)
The owner stopped playing; the whole suite ran in the synced copy. Fixed: D951's market-water check called keys() on
the player's water parts (an Array): a parse error that kept GamePlay from compiling (and with it 20 tests); the cargo
crates' "a bonus of %d kokorozuke" now shows its sign (%d心付, every language: no currency word by a number); the
Chinese cricket cage "鸣虫笼" (the fonts have no 蟋蟀); line icons for the bug stall, the firefly and cricket cages
(their bugs' icons) and the hare pen (the hare's). 473 passed, 0 failed.

## D953 — Smoother: the world's markers 15 times a second, the koi's meshes found once (16 Dec 2026)
The owner: "check the FPS, optimise, make the game smooth". Measured on a copy of the owner's save (tools/smoke/
save_fps.gd, d953_cost.gd, d953_growth.gd): the market 1.7–3.1 M triangles, 3,300–5,900 draw calls, frames 12–25 ms
and GPU-bound (the times fall on the display's steps), nothing growing over three minutes (nodes flat). First fixes,
CPU side: GamePlay redrew every plot's crop, every building's and animal's marker, every shop's bar, the clock and the
weather line every frame: now VIEW_HZ (15) times a second, the markers' bounce alone every frame (_bounce_markers),
and the markers of freed nodes dropped (the list grew all session); the river's koi looked up their meshes every
frame (now once); a freed asker in the markers' list no longer errs every frame (the typed loop). The GPU side next:
what each part costs (d953_cost.gd measures the GPU time with each part off and on in turn).

## D954 — Sellers stand closer to their shop (16 Dec 2026)
The owner: "the staff stand too far from the shops: closer, but not inside". A seller's spot was 0.55 m in front of
the building's box, and that box took in what hangs on it (the name banner, the sale bar, the seats and the dressing),
so they stood well out; and 1.35 m to the side. Now the box is the building's own model (_body_box), the seller 0.3 m
in front of it, 0.95 m beside the counter (0.7 m when in front of a big shop), the next one 0.65 m further along.
Sellers take their new spot when they are placed again (a restart, a move, a hire).
D953, the hitches (tools/smoke/d953_ticks.gd times each of GamePlay's periodic jobs; perf_spikes.gd the frames): every
second _notify_tick took ~18 ms, nearly all of it the Menu's dots (Books.claimable made every book's pages twice):
now counted after something happened (at most every 2 s) or every 15 s, and the pages made once (~6 ms then); every
4 s _extras_tick took ~10 ms looking at every achievement (the milestones reading the farm buildings from disk): now
after something happened (GameState.happened) or every 20 s, the farm buildings read once. On the owner's save: the
farm 14.5 → 9.7 ms a frame, its once-a-second hitch gone (frames over 25 ms 37 → 0, worst 34 → 20 ms); the market
17.3 → 13.6 ms, frames over 50 ms 42 → 0, over 25 ms 173 → 32. Left: the market is GPU-bound (~3,300 draw calls, the
river's plants a leaf a mesh, every building its parts); a new customer costs ~7 ms to build. 473 tests pass, the
smoke play has no errors.

## D955 — Mesh merging: river plants, the harbour, umbrellas, the farm fence (16 Dec 2026)
The owner: "do the mesh merging too". tools/smoke/d955_census.gd counted what each place draws (mesh surfaces, before
culling) on a copy of the owner's save: the market 12,330, the farm 10,055; the river's plants alone ~7,300 of them
(a lotus cluster 170–352 leaves, each its own mesh, moved one by one for its sway, with only 19 materials in all), the
harbour 870 (never merged), each snow umbrella 166 (panels, ribs, spokes), the farm's fence 317 (its pieces nested:
MeshMerge only joined direct children). Now: a river plant's leaves sway in the toon shader's wind (sway_amount, by
height: pads barely, flowers and weeds more; shared swaying copies of its materials) and the plant is joined, one mesh
per material, its per-leaf PondLife gone; the harbour's models merged as placed; an umbrella merged when made;
MeshMerge.merge(root, deep) joins plain nested models (the whole fence one mesh a material). Market 12,330 → ~5,700
surfaces, the farm 10,055 → ~3,600; nodes 16,250 → 7,860; save_fps: market p99 41.8 → 16.7 ms, worst 116 → 26 ms
(draw calls 5,923 → 3,259). The frame now sits on the 60 fps cap almost everywhere; past it only where many buildings
(~2.8 ms) and placed pieces (~1.4 ms) are on screen: their hundreds of different materials (colours) can't be joined.
Looks checked (docs/screenshots/d955_*.png): lotus, umbrellas, harbour as before. 473 tests pass, smoke play clean.

## D956 — A building's plain parts joined across their colours (16 Dec 2026)
The owner: "continue" (the merging). A building's parts were joined one mesh a material, and its plain parts have
hundreds of colours (a market's buildings ~950 pieces, 400 materials). The soft shader takes a part's colour from its
vertices (use_vertex_colour; linear colour, albedo white); MeshMerge joins a model's plain soft parts of one family
(the same in every setting but their colour: wood, plaster, tile, straw…) into one mesh with each part's colour in
its vertices, drawn with the family's one shared material (_coloured, _join_coloured; the disk cache keeps them under
their colours' names). Looks kept: what joining by material alone would leave whole (a part alone in its material,
often the figure on a roof or a fern on a ridge) stays whole and out of the colour join, figure parts ("Mascot",
"RoofIcon") are never joined, and each merged model keeps its old groups' boxes (part_boxes) so the name banner finds
its roof and figure as before. Compared on and off (tools/smoke/d956_compare.gd, the same view at noon): the same
picture, the market street 2,097 → 1,411 draw calls, the farm 663 → 572, the triangles the same; the market's pieces
in all 5,750 → 3,750. MeshMerge.colour_join turns it off. 473 tests pass, smoke play clean.

## D957 — Koi joined into one mesh each (16 Dec 2026)
The owner: "continue". The river's 90 koi (and the farm ponds') were 7 meshes each (body, fins, eyes: ~630 pieces in
the market); each is now joined as it is made (MeshMerge; no part offsets, one swim material, the swim in the shader by
the vertex's place along the body: the same), its phase on the joined mesh. Market pieces 3,750 → 3,371. A customer's
arrival measured (tools/smoke/d957_spawn.gd): ~4 ms in all, the character itself 0.5 ms: not the hitch. Market on the
owner's save now (perf_spikes, two runs): median 10.6–12.7 ms (was 16–17 before D955–D957), frames over 25 ms 12–38
in 2,400 (was 105–200).

## D958 — The wild places merged: trap sites, the mountain, the gather spots (16 Dec 2026)
The owner: "continue". The forest (4,454 pieces drawn) and the mountain (3,765) were measured the same way: the trap
site's model (a lake shore, a cave mouth) was never merged (~1,400 pieces): now one mesh a material; the mountain's
trees, rocks, signs and fence lines (MountainView) were never merged: now each joined (deep); the gather spots and the
wild places' trees and decorations joined deep too, across colours (MeshMerge.merge(root, deep, keep_lone false): no
banner stands on them; the colour join now also takes plain toon parts: no picture, card, pattern or colours of their
own). Forest 4,454 → 2,893, mountain 3,765 → 2,155, island 1,164 → 1,056; the look the same (d956_compare.gd's forest,
on and off). The forest's and mountain's frames sit on the 60 fps cap (16–16.4 ms median in perf_spikes: the cap, not
the load); what is left there is a tree's few families (soil, stone, leaves, wood) times ~570 spots, each hidden and
grown on its own. 473 tests pass, smoke play clean.

## D959 — The market's last hitches looked into (16 Dec 2026)
The owner: "continue". The remaining hitches (a few per minute, 25–100 ms) were followed frame by frame
(tools/smoke/d959_spikes.gd: each frame's time, render CPU, draw calls, the nodes that came; d959_first.gd: a customer's
first frames drawn, hidden or without animation). Ruled out: a customer's arrival (its next frames stay on the 60 fps
cap, drawn or not), the snow shelter's top-down render (once, at the start), the periodic jobs (D953). Seen, not
explained: now and then a frame or two with the draw calls doubled and two nodes made and freed, and runs of slow frames
with the render CPU up to 10 ms; they don't repeat from run to run and the Godot editor was open beside the test game
(its GPU work lands in ours). To be looked at again with the editor closed. Nothing changed in the game here.

## D960 — The market's hitches found: every sale, and the first minute (16 Dec 2026)
The owner closed the editor ("run it again"): the hitches were real, and worse on a fresh run (frames over 25 ms
161–344 in 2,400, the worst 229–443 ms). Followed by timing each script's frame (the test copy only): (1) a sale
recorded several things (the sale, its good, its kind of shop, its coins) and each redrew the goals card (~5 ms):
~30 ms with every customer served; the card is now drawn once at the end of the frame (_show_goals_soon): a sale under
1 ms. (2) The first seconds after Continue: each person's first build (their face, their animation fixes, their
textures fitted, their materials, all kept after) came as they first appeared, 50–500 ms at a time, and the first
achievement check read the waters from the land (~0.3 s): now every cast member is built once, hidden, behind the
loading screen ("Waking the townsfolk…", a few a frame, then freed) and the milestones counted there (Places.
_warm_characters; the load ~0.2–0.8 s longer of ~15 s, tools/smoke/d960_load_time.gd). Now (perf_spikes, two runs):
frames over 25 ms 2–19, the worst 30–62 ms, median 9.4–11.4 ms. 473 tests pass, smoke play clean.

## D961 — Travelling: the curtain stays across until the place is ready (16 Dec 2026)
The owner: "continue". Every place's own frames were measured (farm 9.8, forest 11.3, mountain 12.3, island 9.0 ms
median; frames over 25 ms 0–19 in 2,400), then travelling (tools/smoke/d961_travel.gd): the noren curtain sweeps
across, holds two frames and sweeps on, while a place seen the first time is still being built: 120–147 ms frames
with the new place on screen, a revisit 50–76 ms. The curtain now holds (NorenCurtain.hold, at most 8 s) until the
place is built and shown, and one frame more; the mountain's clearing (its trees, rocks and fences) is built then too,
not on the next second's tick. After the curtain, every trip's frames now stay at 17–21 ms (the 60 fps cap); the
building still takes its time, behind the cloth, like a loading. 473 tests pass, smoke play clean.

## D962 — The opening: the morning, the camera's lesson, and a coach that points at every first step (16 Dec 2026)
The owner: "on first entering it should be the start of the day; the vegetable stall and the home not in the
inventory: the player buys them; on first entering the game teaches moving the camera, then chapter 1; in chapter 2 a
suggestion of exactly where to click: Build, where to place, buy the vegetable stall, place it, Done, click the stall,
Fill shelf, then the home, the sweets stall; every first action with a suggestion and a pointer".
- A new game's clock reads 7 in the morning (time_shift), its market day starting then (no "Day 1 is over" at once).
- The starting inventory is 30 dirt paths only (MarketWorld.STARTER_INVENTORY): the stall and the home are bought.
- Chapter 2, in the owner's order: buy a vegetable stall and place it; fill its shelf; build your first home (from
  chapter 3); buy a sweets stall and place it; sell 5 goods.
- The Coach (src/features/coach/coach.gd, on its own top layer, over every window and pop-up): on a new game first the
  camera's lesson (drag or W A S D to move, the wheel or a pinch to zoom, Q / E or the right button to turn: each ticked
  as it is done), then chapter 1's scene; then, for every goal of a kind not done before (every goal of chapters 1 and
  2), a line saying the one next thing and a pointer on it: the Map when it is done elsewhere; for a shop or a home:
  Build → Place… → its shop section (Shops, Homes) → its card → Buy → Owned → its card → "click an open spot" →
  Done; filling: the stall (an arrow over it) → Fill shelf; a done goal: Claim; other goals: the guide's step and its
  building, field or dock button (hint_target). "Hide tips" stops it. HintPointer draws an outline round a wide or tall
  target (a tab) instead of a circle over its neighbours.
Seen on a new game (tools/smoke/d962_coach.gd, docs/screenshots/d962_*.png): each step's line and pointer right.
Games under way skip the lesson. 473 tests pass, smoke play clean.

## D963 — The chapter card hidden for the camera's lesson; the tips clear of it (16 Dec 2026)
The owner's screenshots (the tip bubble over the chapter card): "while the tip is on, hide the chapter card", then: "I
mean for the camera movement only; when done, the chapter on; fix this UI: the tips overlay the chapter card". The
HUD's goals card is hidden during the camera's lesson only (GameHud.coaching); after it, the chapter card stays and the
Coach's line sits at the top right under the top bar, clear of it (over an open window or while building: at the very
top in the middle, as before).
D963, the second screenshot (a plot's card open, the tip over it saying to buy seeds at Tama's): with a card open the
tip says what to choose on it (Till, a seed, rice, Harvest) and points at its first choice; planting with seeds in
hand skips the shop's step.

## D964 — After the camera's lesson, the pointer alone, in the game's look (16 Dec 2026)
The owner: "remove the tips after the camera movement: just keep the pointer and the button suggestion; make the
pointer and the suggestion look better, fitting the game". The Coach's line shows only during the camera's lesson;
after it, only the pointer on the button, tab, card or place to use. HintPointer redrawn in the lantern-night look: a
soft warm amber halo breathing round the target, shaped to it (a circle round a round button, a pill round a tab, soft
corners round a card), a crisp cream edge; the arrow rounded, outlined in sumi brown, cream to amber with a soft
shadow, bobbing gently. The world's arrow (over a plot or a building) in the same colours.

## D965 — The coach: the Map then the market's pin; "stop placing"; done after the shelf (16 Dec 2026)
The owner's screenshots and words: (1) chapter 2 at the farm, no pointer: "this should point to the Map and select the
market": the coach pointed at a Map button that no longer exists (the place switch's; the Map is in the dock since
D626): now the dock's Map, and once the map is open the pin of the place to go to (the chapter hint's pointer too).
(2) "after placing, tell the player to right-click or Esc, then show Done": placed with the piece still in hand, the
line "Placed! Right-click or press Esc to stop placing." shows; then the pointer on Done. (3) "the first sweets stall
without suggestions: the player does it themself" and "the suggestions stop after the goods are put in the vegetable
stall; then tell the player to click the task to see its details": once the shelf's goal is claimed, one last line
("Now it's up to you: click a task on the chapter card to see how to do it.") with the pointer on the chapter card's
next task; opening a window ends the coaching for good (guides_seen "coach_done"): the home, the sweets stall and what
follows are the player's own. A line shows after the camera's lesson only in these two places.

## D966 — "Craft something at the craft table": to the table, and its button (16 Dec 2026)
The owner's screenshot (the goal's guide: only its travel step had an arrow, and it only travelled): "going to the farm
should point at the craft table, and a button should open its window". A made_at_<workshop> goal's travel step goes to
the farm, the camera on the workshop, the arrow over it (_go_point_building); its other steps open the workshop's
window; and the goal's guide has Open <workshop> (_goal_as_task: farm_building).

## D967 — No pointer on Claim (16 Dec 2026)
The owner's screenshot (the coach's arrow and glow on a done goal's Claim coin): "remove this pointer". The Coach
passes over a goal that is done (its reward waiting) and points at the next open one; the shelf's goal ends the
coaching (D965) as soon as it is done, claimed or not.

## D968 — "Stop placing", then Done, whatever the goal (16 Dec 2026)
The owner's screenshot (the vegetable stall placed, still in hand, "None left", no line): "missing: after placing, tell
the player to right-click or Esc, then the Done pointer". Placing counts the stall's goal at once, so the coach had
moved on to the shelf's goal. Now, first of all while coaching: building at the market with something placed this
session, still in hand: the line "Placed! Right-click or press Esc to stop placing."; nothing in hand: the pointer on
Done. Seen in tools/smoke/d962_coach.gd.

## D969 — The ? guides; nothing points by itself; build-mode shop from tasks (16 Dec 2026)
The owner's screenshots and words: the coach's pointer on the travelling curtain, the market's loading stalling a
little; "I don't like it when it moves the camera and shows the pointer by itself: remove that in the first chapter;
show one more tip, to click ? on the chapter card; then ? shows the right pointer for every chapter and challenge";
"a ? on each task of the chapters and the challenges"; "a task's button like this (Buy it in the market shop) should
open the shop in build mode".
- The Coach: the camera's lesson, then one tip (its line and the pointer on the chapter card's ?) until ? is first
  pressed; then nothing by itself. A ? (the card's, or a task's own on its row: "Show me where") guides that task: its
  steps pointed out one by one (the Map, the place's pin, Build, Place…, the section, the card, Buy, Owned, "stop
  placing", Done; the stall then Fill shelf; a field, a building, a dock button), until it is done or two minutes pass;
  a challenge's ? opens its guide window and points at its first way there. Hidden while the curtain is across or the
  map is open with nothing guided. The pop-up search looks only under the HUD (it scanned the whole tree every quarter
  second while guiding: a cost of its own on a big market).
- The card's ? (show_chapter_hint) guides the first goal still to do (a done one waits for its Claim).
- Tasks' shop buttons (build a shop or a home, decorate, a section, a decoration's card, the item details' "Sold at")
  open Place… in build mode on that section, the card blinking, its filter chosen (MarketBuilder.open_build_shop,
  GamePlay._open_build_shop: at the market first). The Toolkit's Shop is as before.

## D970 — No reward card for the chapters' and challenges' claims (16 Dec 2026)
The owner's screenshot ("You received: Coins +60 · Got it"): "remove this card from the chapters' and the challenges'
reward claims only". claim_goal, claim_daily and claim_daily_all no longer open it (the goal's fanfare and its line
say it); books, the fair's prize and the lost and found keep it.

## D971 — No ? on the rows; ? opens the details when there is nothing to point at; then "click a task" (16 Dec 2026)
The owner's screenshot ("Rush the growing tea" and its row's ?, which showed nothing): "remove every ? from the
chapters' and challenges' tasks; after the ? hint, a hint to click a task to see its details". The rows' ? are gone
(D969's); the card's ? guides the first open task, and when that task has nothing to point at (no travelling, no
building, field or button), its details window opens instead with its ways there pointed. After ? is first pressed,
the line "Click a task on the chapter card to see its details and where to go." shows (the pointer on the first task)
until a window is first opened.

## D972 — The farm's tasks open its store in build mode (16 Dec 2026)
The owner's screenshot (Plant a sakura tree: Open Tama's store): "tasks like planting a tree or flowers, building a
factory or an animal pen should open the store in build mode, and decorations, farm and market both". _go_store sends
what is placed (Tama's Trees, Decorations, Factories, Animal pens) to the farm's Place… in build mode on that section,
the card blinking (GamePlay._open_farm_build_shop, FARM_BUILD_TAB); seeds, tools, farming items, waters and land stay
Tama's store. Such a task's button reads "Buy it in Build (Place…)". The market's decorations already open its Place…
(D969). Seen: tools/smoke/d972_farm_shop.gd (build mode on, Place, the Trees tab).

## D973 — What is bought in build mode flies into Owned (16 Dec 2026)
The owner: "after buying items in build mode, an animation of the item going into the Owned section of the window".
Bought in Place… (the market's and the farm's), its picture lifts off its card, arcs over to the Owned tab shrinking,
and the tab gives a little bounce and glow (BuildShop.fly_to_owned; the shop outside build mode has no Owned tab and
stays as it was). Seen: tools/smoke/d973_fly.gd.

## D974 — The coach never over the menu (16 Dec 2026)
The owner's screenshot ("bug UI": the "click a task" line over the game menu): the Coach hides (no line, no pointer)
while the title or the game menu is open, besides a scene, a card, the travelling curtain and the map; _hide() shows
nothing at all (a quiet _say("") could still show the "click a task" line).

## D975 — Buying the stall by the guide: two errors (16 Dec 2026)
The owner's errors (chapter 2, buying the vegetable stall by the pointer): "Left operand of 'is' is a previously
freed instance" (build_shop.gd: paying redraws Place…, so the card clicked was gone when D973's flight looked for it):
its place is now taken before paying, and the flight starts there. "slot >= slot_max" in Icons._clickable (its link to
the details cards still pointed at a game left for the title): GamePlay clears Icons' links when it leaves, and Icons
checks the link's game is alive. Seen: tools/smoke/d975_ch2_guide.gd (a new game, chapter 2, ?, then whatever the
pointer points at clicked, Buy pressed: the stall bought, no error). The second error was not reproduced (d975_reload).

## D976 — From chapter 3, ? opens the task's window only; Sell 15 goods (16 Dec 2026)
The owner: "after chapter 2, ? only opens the task's window, no pointer nor suggested button; challenges the same";
"sell 15 is enough". From chapter 3 the card's ? opens the first open task's details, a challenge's its guide window,
with no pointer; the coach's tips ("Stuck? Click ?", "click a task") show in chapters 1–2 only. c4_sell: 15 goods
(and tools/data/story_data.py).

## D977 — The asked-for card blinks and is scrolled to (16 Dec 2026)
The owner: "this button (Buy it in Build) should open the right window and section, scrolled to the item, blinking".
Place… (the farm's and the market's) set its highlight after the window was built, and the redraw that followed lost
it (no blinking frame, no scroll): BuildShop.open_place takes the highlight before building. _scroll_to tries up to
half a second for the card to be laid out; _patch carries a blinking frame over. Seen: d972_farm_shop (Trees, the
sakura scrolled into view and blinking).

## D978 — First-time cards over the window (16 Dec 2026)
The owner's screenshot (The pharmacy · Got it): "this kind of card may pop up over the current window with a darker
background, without closing it". GuideCard is modal_free (D709's stack leaves the window showing) with a 62 % shade.
Seen: tools/smoke/d978_guide_over.gd.

## D979 — Chapter 6 without "Feed your animals 10 times" (16 Dec 2026)
The owner: "chapter 6, remove the feed animals 10 times task". data/goals/c6_feed.tres removed (tools/data/
story_data.py never had it); chapter 6: Fill 2 orders, Build a feed mill, Build a duck house, Plant a yuzu tree,
Harvest 20 times, Reach town level 4. A save that had it done keeps the id, unused.

## D980 — Place and Done green (16 Dec 2026)
The owner: "Done and Place should be green and look attractive to the player" (and the decorations' two buttons: "let
it be"). BuildBar.go_style: a filled green circle, a cream ring, a green glow, the icon white, a slow gentle pulse;
brighter on hover. The bar every place shares (market, farm, farmhouse). Seen: tools/smoke/d980_green_bar.gd.

## D981 — Ancient tea and napa cabbage redrawn (16 Dec 2026)
The owner: "ancient tea and tea leaves look identical, redraw the ancient tea; the same for cabbage and napa cabbage,
redraw the napa; different but in the style". Both were their base crop recoloured (crop_plants.py); now plants of
their own, in the field and in the pictures:
- **Ancient tea:** an old wild tea tree, not a clipped bush: a tall, leaning, gnarled trunk with knots, lichen
  patches, moss and roots at its foot; crooked limbs with side twigs; an umbrella crown of large, dark, leathery,
  toothed leaves in clusters; buds, then white tea flowers with golden hearts and round seed pods.
- **Napa cabbage:** a tall upright hakusai head (about twice as tall as wide) of long leaves wrapped tight, each white
  at its thick base fading up into a crinkled pale-green frilled top, the inner ones paler; big loose darker outer
  leaves round its foot.
Pictures: tools/capture_icons.sh ancient_tea,napa_cabbage.

## D982 — The duck house's banner like the chicken coop's; chapter 8 feeds 10 times (16 Dec 2026)
The owner's screenshots: the duck house's name board huge along its roof, a bar floating over it ("UI bug, the banner
should be like the chicken coop"); "chapter 8: 10 times is fine". NameBanner.fit_over took the roof's ridge log
(RoofRidge, RoofRidgeMoss) for a roof figure and lifted it onto the board: a figure must now be compact (never a long
thin piece). Every animal pen's board is at most the coop's size (0.6), never stretched to a long roof. ch8_feed:
"Feed your animals 10 times". Seen: tools/smoke/d982_duck_banner.gd (duck house 0.6, coop 0.59, nothing lifted).

## D983 — No plots or slots held for the order keeper; his rush limit used up is told (16 Dec 2026)
The owner: "the crop keeper and the factory keeper needn't leave plots and factory places for the order keeper any
more: he can rush; when he has spent all the rushes allowed in 24 minutes, a notification in the list and a pop-up;
from there the player opens his card to change the limit".
- D450's bare plots (2 × the taken orders) and D439's two factory places are gone: the crop and factory keepers use
  them all; the order keeper rushes a busy plot or a full factory's front batch when he needs room (_keeper_make_room).
- His rush refused for its limit (rush_cap): a "keeper_rush" note in the bell's list ("Order keeper's rush limit" in
  the notification settings) and a NeedCard ("… has used all their rushes", the limit, "Change the rush limit" opening
  their card); once per 24 minutes at most. Seen: tools/smoke/d983_rush_cap.gd (one note, the card, Hiro's card opened).

## D984 — Sellers right in front of their shops (16 Dec 2026)
The owner: "the staff sellers stand too far from the front of the shop: right in front, please". A seller stands at
the building's own front edge (+0.22 m), just off its middle (0.5 m: the counter's buyers keep the middle), more
sellers on alternate sides (D954 had them 0.7 m and more to one side). Seen: tools/smoke/d984_seller.gd.

## D985 — The town hall off the main street's tiles (16 Dec 2026)
The owner's screenshot (the town hall's courtyard over the stone path): "the town hall still stands on the tiles, put
it aside". Measured on the owner's save: the hall's footprint (17,23)–(21,26) held the main street's first tile (21,26)
under its corner (the grid lets a building stand over a floor tile), and its walls reach 0.4 m past its footprint.
MarketWorld._town_hall_off_paths (town fix 9, every save once, new towns too): the hall (its uid kept) moves to the
nearest place where no path tile is under it and the grid takes it (a path at its front); on the owner's save one cell
back, to (17,22): the street now ends at its front corner. Seen: tools/smoke/d985_town_hall.gd.

## D986 — Hiring an order keeper, in the orders goal's guide and the tips (16 Dec 2026)
The owner's screenshot (Fill 6 orders: How to do it): "add a section: hiring an order helper helps; add it to the tips
too". The orders goal's guide (GoalGuide "order") has a fifth step (hire a farm helper in Staff and give them the Order
keeper job: they make, gather and deliver what orders ask for, rushing when allowed) and a "Hire an order keeper" button
beside Orders (Staff, the Farm helpers tab); the loading screen has the tip "Too many orders? Hire a farm helper and
make them your Order keeper". Seen: tools/smoke/d986_order_guide.gd.

## D987 — Sell challenges: a tip to put goods on sale (16 Dec 2026)
The owner's screenshot (Sell 10 Purin's details): "a tip on this kind of task: put the item on sale, it sells faster".
A sell challenge's details (one good, a family of shops, any goods) have a Tip line: on sale, customers take a good
first, the more off the sooner; for one good its Sale button (the sale slider) sits on that line. Seen:
tools/smoke/d987_sale_tip.gd.

## D988 — A first catch: a green 新 seal beside its name (16 Dec 2026)
The owner: "on the catch card, one never caught before: a Japanese-style 'new' mark in green next to the catch". The
catch card's first-time "New!" (red, under the price) is now a green hanko (tokiwa green) with 新 beside the catch's
name; a long name wraps beside it. Seen: tools/smoke/d988_new_catch.gd (Ayu; Sunken treasure chest).

## D989 — The fishing challenges say how to fish (17 Dec 2026)
The owner's screenshot (Land a rare catch or better: two short lines): "this should tell how to fish". The fishing
challenges' steps (FISH_STEPS) now walk it through: a rod (Iwao's or Tama's, worn a little each cast); click water you
own (the market's parts at the land office, the farm's at Tama's); wait while the shadow nibbles (clicking then is too
early); when the float goes under and "!" shows, click or Space; click the water to cast again, Quit when done, the
night light shows the shadows. The rare one adds: bigger shadows, a perfect strike; right-click reels in to try again.
Seen: tools/smoke/d989_fish_steps.gd.

## D990 — Fishing on the farm's stream: a natural first-person view (17 Dec 2026)
The owner: "fishing on the farm, the rod and the float sit oddly, maybe because the stream is narrow: the view back a
bit, natural; make it look better in first person". _fish_part: the float lands in the middle of the water on the
line out (sampled across it; at most 3 m past the bank, never on a narrow stream's far bank) and the player stands a
metre back on dry land (not when walking). FishingCast: the eyes at 1.9 m, 0.6 m behind the feet (2.3 m right over
the edge before); the rod held low at the right, its tip 60 % of the way to a point a metre over the float (it stood
high at the top of the view). Seen: tools/smoke/d990_farm_fishing.gd (the farm's river part: the float mid-stream).

## D991 — The day's pack: pick one of three cards (17 Dec 2026)
The owner: "collecting the challenges' pack: 3 cards on screen, Japanese style, the 3 packs with their materials and
rewards inside, clear icons; they shuffle fast; the player picks one, it is highlighted, scales and opens; the 2 others
turn open too, plain; no other pop-up over it: they come once it is closed". PackPick (a view only; layer 60, through
_show_overlay, so every other card waits): the three packs face up on washi cards (their colour's border and name
band, their bundle, what each holds with its picture, an omikuji seal 吉 / 中吉 / 大吉), turned face down (night indigo,
a gold 福 in a ring), nine fast swaps, "Choose one"; the card picked glows, grows and turns to show what was given (two
compact columns when many), the pack's own celebration and sound; the others turn after it, plain; ✕ and "Got it" only
then. The pack itself is still the rules' (daily_claim draws it at its odds and gives it first): the card picked shows
it, the other two the other packs. The Reward pack's 15 kokorozuke (always given) now shows on its card and in the
Reward packs tab (it was left out). Seen: tools/smoke/d991_pack_pick.gd (PACK_SEED=5: a grand pack).

## D992 — Closed game: no wages, no rent, nobody leaves; a gatherer's contract keeps its time (17 Dec 2026)
The owner: "when the game is closed everything stops: why does the staff's time still run, and they leave?". The game
day is 24 real minutes on the UTC clock; on loading, every day missed while closed was closed one by one (_end_days),
each charging a full day's wages (and land rent), though nothing sold and nobody worked while closed (D219's away sales
are gone): a night away was dozens of wages, the purse emptied and the staff left (D936). Now GameState.loaded_at (when
the save was loaded; not saved) marks it: a day that ended before it ends with no wages, no rent and nobody leaving
(end_day's "away"); a day ending while the game runs pays as before. A gatherer's contract still running when the game
was closed is lengthened by the time away (its time left kept). Crops, trees, animals and factories still grow and work
on the real clock while closed, as before (Hay Day). Tests: test_days_missed_while_closed_cost_nothing,
test_a_contract_keeps_its_time_while_closed.

## D993 — The grass a fresher, lighter green (17 Dec 2026)
The owner tried a lighting test from their "HIBI Market lighting and vibe guide" (A Day Out's palette, toon shading,
Day / Dusk / Night presets) and dropped it ("I don't like it"; never committed). Kept from it, the owner: "the grass
ground's colour is too dark: find a better colour that fits". The lawn under the blades was darkened three times
(patches 0.7–1.0, then ×0.74, and greyed 18 %): ground.gdshader's lawn_gain (1.3) and lawn_tint (1.0, 1.12, 0.84: a
little greener, less brown), greyed 8 %; the modelled blades' tints lighter and fresher (LookDev.GRASS_TINT_A 0.98,
1.1, 0.7; GRASS_TINT_B 0.8, 0.96, 0.58; were 0.66, 0.74, 0.52 and 0.5, 0.62, 0.42). On the owner's save at 1 pm the
farm's open grass went from #48682b toward a sunlit leaf green. Seen: tools/smoke/d993_grass.gd (before and after).

## D994 — Sell a good: a clickable priority tip (17 Dec 2026)
The owner's screenshot ("In your storehouse: 0 → plant your seeds and harvest"): "a tip here: put it in priority,
first, clickable, for the selling tasks". Under the storehouse line of a "sell a good" challenge, a Tip with a button
"Make it a priority: your helpers grow or make it first →" opening Priorities on the good's tab (crops, orchard,
workshops, animals or the market), its card blinking (GamePlay._prio_tab_of, shared with D879's line), above the sale tip (the owner: "put this above"). Seen:
tools/smoke/d987_sale_tip.gd (Sell 11 Hōjicha).

## D995 — Priority order: a Max button and a card after ordering (17 Dec 2026)
The owner's screenshot (Priority order: Ichigo daifuku): "a max button next to the plus; a reward card after this".
MakePicker: Max beside + (as many as the storehouse has what it takes for, in the recipe's steps, up to the most). After
Order: the "You received" card (StateDiff: what it gave and paid, Instant), or "Priority order placed: ready in …" with
what it took (a timed order). _reward_card takes an optional title. Not run here: the owner tests it in the editor.

## D996 — A staff card: the hiring fee once, the next wage's clock (17 Dec 2026)
The owner's screenshot ("Contract: 21:37 left · Hired for 750 · 25 a day"): "hiring already prepays a period: why does it
still count 24 minutes?". The hire price was never a prepaid period: a one-time fee, then a wage each game day (24
real minutes, paid at midnight; none while the game is closed, D992). The owner chose to keep that and make it clear:
the card says "Next wage (25) in 21:37" and "Hiring fee 750 (once)", and its note says how it works. Not run here: the
owner tests it in the editor.

## D997 — Chapter packs; the pack's cards wait for Start and claim only on a pick (17 Dec 2026)
The owner: "finishing a chapter gives a pack reward too, working the same as the challenges'"; "the 3 cards appear and
wait for the player to click Start, then shuffle; if the player quits without picking, fine: the pack's status
changes only when a card is actually picked".
- Rules: the pack's draw and gift (DailyOrders._grant_pack, the same odds and contents) shared by daily_claim and a new
  chapter_pack {chapter}. next_chapter, with every goal of the chapter done, sets that chapter's pack waiting
  (GameState.chapter_packs, saved: chapter -> "waiting" / "claimed"); chapters finished before this give none.
- The chapter card: each waiting chapter pack on top ("Chapter N done: open your reward pack!", Claim; the row opens it
  too); the card stays on the chapters (not the challenges) while one waits.
- PackPick: face up with Start and ✕; Start shuffles; the pick asks the claim (the rules draw and give the pack then);
  ✕ before a pick closes with nothing claimed (the pack still waits); its subtitle says what it is for.
Not run here: the owner tests it in the editor.

## D998 — Parasols whole when zoomed out (17 Dec 2026)
The owner's screenshot (a stall's big parasol, zoomed out: a pink disc in white wedges): "bug UI when zoomed out, the
umbrella looks like this". D955's mesh merge joined a stall's parasol with its other parts and made the merged mesh's
far versions (generate_lods), which collapsed the thin cone. MeshMerge.KEEP now keeps Parasol, PaperParasol, Umbrella
and Wagasa parts as their own meshes, as before the merge (Canopy… was already kept by "Can"); the merge cache's version
goes to 2, so cached stalls are built again. A few more draw calls a stall. Not run here: the owner checks it.

## D999 — Goods on sale first in their shop's list, the newest sale on top (17 Dec 2026)
The owner: "a good on sale goes first in the shop's list by itself; if goods are already on sale, the new one goes
first, on top of the other sales". GamePlay._plan_of (a shop's shelf as its Setup shows it, and what is saved from it)
puts the goods on sale first, the newest sale on top (PriorityRules.sale_rank: on_sale keeps the order sales were set
in; changing a sale's discount keeps its place), the rest after them in their own order; a sale taken off goes back
among them. Customers already take goods on sale first (sale_first). Not run here: the owner checks it.

## D1000 — Night fishing: a soft warm glow, not a white glare (17 Dec 2026)
The owner's screenshot (night fishing: a bright white glare round the float): "I don't like this white light, it hurts
my eyes". The float's night light (D896: white-green, energy 2.6, range 5 m) is now a soft amber lantern glow (1.0, 0.8,
0.55; energy 0.9, range 4.2 m: still a pool for the shadows) with no shine on the water (specular 0); the rod tip's
light 2.2 → 0.7 (no specular) and its glow ×3 → ×1.3 at night. The fish shadows stay darker at night (D896). Not run
here: the owner checks it.

## D1001 — The fish shadow swims like a fish (17 Dec 2026)
The owner: "make the fish shadow's tail and body move like a real fish swimming". The shadow (D711's blurred fish, a
flat quad that only wobbled as a whole) is now a strip of 18 rows bent by fish_shadow.gdshader: a wave running from
the nose to the tail (the head nearly still, the body curving, the tail sweeping widest, a little shorter as it
sweeps). FishingCast._swim drives it from how fast the shadow moves: quick, wide strokes on its way and in a lunge,
slow fin beats hovering at the bait. Its fade in and out is the shader's alpha. Not run here: the owner checks it
(if the wave is at the head instead of the tail, the strip's UVs run the other way: flip `t` in the shader).

## D1002 — Priorities: the helpers grow their crops and buy the seeds (17 Dec 2026)
The owner: "goods in priority, e.g. crops: the helper buys the seeds himself when there are none; a good in priority
that needs crops: no crops, plant them; no seeds, buy them". Before, a marked crop's seeds were bought only when the
crop keeper had nothing at all to sow, and a marked good's crops were never asked for (only crops were planted; the
factory keeper grew ingredients only when no workshop could make anything).
- GamePlay._priority_crop_needs: the marked goods as crops (a marked crop itself; a marked good's recipe crops short of
  two batches, and one step further for a made ingredient it lacks).
- The crop keeper: those crops first in what it sows; on a bare plot, a priority crop with no seeds has them bought
  first (_priority_seed_to_buy: sowable now, the coins for one), before sowing anything else.
- The factory keeper: the marked good's workshop first; when it can't make it, its crops grown first (_grow_for:
  harvested, sown, seeds bought when out), before the other workshops.
Not run here: the owner checks it.

## D1003 — Several priorities share; a limit for each (17 Dec 2026)
The owner (on how several "helpers first" goods are handled: the first marked took every free plot and the factory
keeper kept the first one's workshop): "sharing is better, and a limit for a priority good would be nice".
- Sharing: GamePlay._first_in_turn: the marked goods still first, starting from the next one each helper turn (round
  robin): the crop keeper sows and buys seeds for each in turn; the factory keeper keeps this turn's first one's
  workshop (and grows its crops when it can't make it).
- A limit: set_helpers_first {item, on, limit} (0: none, at most 999; GameState.helpers_first_limit, saved). Past it
  (the storehouse holds that many) the good stays marked but is left out (PriorityRules.active_first) until it holds
  less again. The Priorities window's "Helpers first" rows: "Until" (a number box), "stored N / limit", "Limit
  reached: the helpers go on with the rest".
Not run here: the owner checks it.

## D1005 — The stall window crash: the Staff tab tag undone to test (17 Dec 2026)
The owner: "the game keeps crashing when I open the shop" (a stall's window). Their logs: an engine crash (signal 11,
no script error), in both runs after D1004 (10:48); a run before it (10:41) had repeated "Lambda capture … was freed"
errors. tools/smoke/d1005_stall_crash.gd (a copy of their save: all 16 stall windows, Setup then Staff, a few seconds
each) does not crash. The owner chose to undo D1004 (the tag nodes inside the tab buttons) to test; if that ends it,
the tag comes back drawn as part of the tab, with no nodes in the button. The freed-lambda errors are still to trace.

## D1006 — Every building gets its path to the street (17 Dec 2026)
The owner: "every kind of building (shops, services, homes, attractions…) needs its auto path too". Shops, services
(the attractions among them), homes and restaurants already had needs_path; a building placed with no path met within
24 cells was placed with none. Now: the ruin buildings (temple, temple gate, gate) need a path too (the old road, old
bridge and ruin pier are ways themselves); the free dirt path is looked for up to 64 cells (MarketRules.ROUTE_REACH:
placing, moving, the town's own fix); the search keeps each cell's distance (it walked back along the way for each one)
and the builder's ghost keeps its route while it stays on its cell. Not run here: the owner checks it.

## D1007 — A priority good at its limit leaves the Helpers first list (17 Dec 2026)
The owner's screenshot ("stored 101 / 100 · Limit reached"): "when it reaches its limit, it leaves the helpers' first
list". clear_reached_first (PriorityRules): every marked good at its limit is unmarked and its limit forgotten;
GamePlay._clear_reached_first asks it on each helper turn and when the Priorities window is drawn, with a line ("… reached
its limit (100): off the helpers' first list."). Not run here: the owner checks it.

## D1008 — A "sell a good" challenge: tips, where to sell, where to make (17 Dec 2026)
The owner's screenshot (Sell 22 Yuzu): "reorder it: tips, where to sell, where to make; remove Get it". Its details:
how to do it, the tips (priority, sale), where to sell (the shops, the storehouse), where to make; no Get it button (the
ways to get it are under "Where to make"). Not run here: the owner checks it.

## D1009 — The priority tip on making and growing challenges too (17 Dec 2026)
The owner's screenshot (Make 8 Rope): "this kind of task needs the priority tip as well". The "Make it a priority: your
helpers grow or make it first" tip (D994) shows on make and grow challenges too, under their Get it. Not run here.

## D1010 — Making and growing challenges: what to build or plant first (17 Dec 2026)
The owner: "these two kinds of task (make, grow): if the trees or the factories to produce it don't exist, tell the
player to build or plant them first". Their details have a "First" section under how to do it (GamePlay._needs_first):
a good none of whose workshops is on the farm: "First build the …" for each (Factories in build mode, its card
blinking: D972); a fruit with no tree of it planted: "First plant a … tree" (Trees); an animal's good with no pen:
"First build the …" (Animal pens). Nothing when the farm can already produce it (_farm_has: the farm's first workshops
count). Not run here: the owner checks it.

## D1011 — Pop-ups: never in build mode, one by one, closed only by ✕ or Esc (17 Dec 2026)
The owner: "the pop-up doesn't show in build mode: after the player closes build mode, one after another as each is
closed; a pop-up closes with its close button or Esc, not a click outside". GamePlay._show_overlay (every queued card:
level up, day's report, needs, packs, catches, staff welcome…) and the first-time guide cards wait while building
(_building_now: the market's or the farm's build mode) and still come one at a time. The cards' shades no longer close
them on a click (guide, level up, day over, day record, info, need, pet, story book, buy popup, card picker, the
windows; the catch, pack and staff welcome cards no longer close on a click on them either); Esc only (not any key) for
the guide, level up, day over, day record and info cards; Esc added to the card picker. The world map still closes on
a click outside (it is the way to travel, not a card). Not run here: the owner checks it.

## D1012 — Achievements: the full field (50 plots) and every paddy (12) (17 Dec 2026)
The owner: "a reward and an achievement for buying 50 crop plots and 12 rice plots". Two Farm achievements:
"The full field: fifty crop plots" (title "Master of the fields": MarketRules.open_plots reaching 50, the field's 15 first
plots and its 35 bought) and "Every rice paddy: twelve" (title "Rice master": the 4 first paddies and the 8 bought).
Earned and claimed as every achievement (its claim reward by its tier, +25 XP, +3 kokorozuke). Not run here.

## D1013 — People and animals keep their room (17 Dec 2026)
The owner: "the NPCs and animals mustn't walk through each other, not overlapped". Crowd (src/world/characters/
crowd.gd), one in every place: the MarketCharacters shown (customers, spirits, staff, the farm's animals and pets)
gathered twice a second; each frame one walking into another's room (each one's from its shadow's size) is pushed
gently aside; only the walker is moved (one sitting, queueing or serving keeps its spot; two walkers share the push); a
grid of 1.6 m cells keeps it cheap; only in the place shown. Not run here: the owner checks it (a new class: the editor
registers it on its first scan).

## D1014 — Trees, bushes, flowers, factories and pens twinkle when ready (17 Dec 2026)
The owner: "light glowing on all the factories", "on all the animal pens", "like the crops ready to harvest, on all the
trees, bushes and flowers". GamePlay._ready_sparkle: the ripe crops' twinkling stars (RipeSparkle, D141), sized to the
thing and over its top, while what it gives is ready: a tree, bush or flower bed whose fruit can be picked (no care
wanted first), a farm workshop with goods to collect, a pen with an animal's product ready. Taken as the "ready" glow,
like the crops (not lights at night). Not run here: the owner checks it.

## D1015 — Walk mode in first person (17 Dec 2026)
The owner: "change the third person in walking mode to first person". WalkMode: the camera is Hana's eyes (1.55 m over
the ground she stands on), turned by yaw and pitch: right-drag looks round and up and down (±1.25 rad, dragging up
looks up); the wheel zooms the field of view (40–80°, from 66); her meshes go on a layer the walk camera doesn't draw;
she faces where you look, so E uses what is in front of the view. WASD, Shift, the walls, bridges and water as before
(D578–D580). Not run here: the owner checks it.

## D1016 — A land deed from the town hall at once (17 Dec 2026)
The owner's screenshot (the town hall's land deed: "Drawn up in 5:00"): "this request is instant: remove the waiting".
deed_request pays and gives the deed at once (into the storehouse, recorded as issued); the window has no "drawn up in"
line, and the request plays the fanfare and flies the deed to the storehouse. A deed already being drawn up on an older
save is still collected as before (deed_collect). Not run here: the owner checks it.

## D1017 — People avoid each other and keep going (17 Dec 2026)
The owner's screenshot (a crowd jammed head-on on a bridge): "don't let the NPCs get stuck on each other: they avoid
and keep going". Crowd (D1013) pushed straight apart, so two walking at each other pushed each other back and stood. Now
a walker's push never goes back against its way (that part is dropped); it steps aside: meeting another head-on, each
keeps to its own right and they pass; coming up on one standing or walking, it goes round the side the other isn't on.
Each one's way is how it walked since the last frame (not the push). Parsed; not run here: the owner checks it.

## D1018 — The dark block in the market's river removed (17 Dec 2026)
The owner's screenshots (a darker straight block in the middle of the market's winding canal): "remove it". MarketBase.
_river_rect laid the old straight river street's rectangle of flowing water (x −30…30, z 6…12.5) over the canal that
winds now, in the river's own darker material: it returns an empty rectangle, so the market's water is all the world's
one water (LookDev._build_terrain skips empty pieces); the fish, lotus, ducks and banks are as before. Parsed; not run.

## D1019 — The pack's Start button under the cards, never over them (17 Dec 2026)
The owner's screenshot (Start over the middle card's foot): "the button must not overlap the card". PackPick centres the
cards and the room for a button under them together (BUTTON_ROOM), and places Start and Got it just under the cards
(room for the picked card's ×1.1), again when the window changes size. Parsed; not run.

## D1020 — No lantern post in the middle of the town gate (17 Dec 2026)
The owner's screenshot (a lantern post standing in the ruin gate's passage): "remove this lantern in the centre of the
gate". GateLamps sets a post every 4.5 m on alternate sides of the way in up to the gate; one fell under the gate. None
now within 2.6 m of the gate's middle (GATE_CLEAR); the pair just outside it stays. Parsed; not run.

## D1021 — The level card comes back after the window it opened (17 Dec 2026)
The owner: "a window opened from the level pop-up: when it closes, the level pop-up opens again, so the player doesn't
get lost". The level card's Skill tree and Hire now open their window as before, wait for it to close (_until_closed),
then show the same card again (_show_level_card: its lines kept, its reward claimed only the first time), through the
pop-up queue (one at a time, after build mode: D1011); again each time. Parsed; not run.

## D1022 — Chapter 4 starts with 8 wood (17 Dec 2026)
The owner's screenshot (Chapter 4: "Craft something at the craft table"): "put 8 wood in the player's storehouse so they
can do it with no need to go to the forest". MarketRules.CHAPTER_GIFTS {4: 8 wood}: given once, when the chapter
starts (next_chapter's answer, told with a line and the wood flying to the storehouse), or, for a save already in it,
by chapter_gift when its card is first drawn (GameState.chapter_gifts, saved). Parsed; not run.

## D1023 — The pack's cards fit any window (17 Dec 2026)
The owner's screenshot (Start below the bottom of the screen): "make sure everything is on the screen, not
overflowing". PackPick scales its stage of cards to fit the window (never above their own size; at least 0.35): the
title room over them, the three cards with the picked one's ×1.1, and Start / Got it under them, all inside; worked out
again when the window changes size. Parsed; not run.

## D1024 — Paths go round a building, never under it (17 Dec 2026)
The owner: "the auto tiles should not go under the building: round it". Free placement (D576) lets a building be set
down over path tiles (its own earlier auto path, another's, the player's): placing or moving it now lifts the path tiles
under its cells (MarketRules._lift_paths_under: off the grid; a free one laid for a building just goes, a placed one
back to the build inventory); its own free path is then laid round it to the road (route_to_road never crosses a
building's cells). Bridges, ground tiles and walkable pieces lift nothing. Parsed; not run.

## D1025 — No "Got it" buttons: the ✕ closes the pop-ups (17 Dec 2026)
The owner: "remove the Got it button in the level-up pop-up since we have the ✕; check the other pop-ups too". Gone from
the level-up card, the day-over card, the first-time guide cards, the reward card ("You received"), the staff welcome
card and the pack cards; each closes with its ✕ (or Esc: D1011); the pack cards' ✕ shows once they are open. Parsed;
not run.

## D1026 — Penned animals stay inside their fence (17 Dec 2026)
The owner: "the animal pens with fences: the animals need to be inside the fences". Their spots were anywhere in the
pen's yard (PenFence.world_yard), up to the fence, and Crowd (D1013, D1017) could push a walking one aside past it.
FarmLife: the spots are kept a body's width in from the fence (the yard shrunk by its shadow's size), and each penned
animal carries that area (meta keep_in); Crowd clamps a pushed one into it. Parsed; not run.

## D1027 — Nobody stuck on another (17 Dec 2026)
The owner's screenshot (one stuck on Tama at her stand, on the farm): "the NPC is stuck at Tama". Crowd (D1013, D1017)
pushed a walker whose way ended right by another (Tama at her stand) off it, frame after frame: it never arrived.
Now: a walker whose last waypoint is by the other is not pushed off it (it may come right up to them); and one pushed
a whole second that got less than 0.4 m is let through (not pushed) for 2 s: no deadlock. Parsed; not run.

## D1028 — A shop's Staff tab shows its sellers again, drawn safely (17 Dec 2026)
The owner: "why doesn't the stall show the staff's status and number any more?" (D1004 was undone to test the stall
window crash, D1005). It is back, drawn by the tab button itself (CatalogWindow._draw_tag on its draw signal: the
number in its colour and the line icons at its right; redrawn when what it says changes): no nodes are added inside the
button, the likely cause of the crash. The same look: no seller, a red 0; else the count in green with the day icon,
the moon, or both. Parsed; not run.

## D1029 — The karakasa carries no umbrella (17 Dec 2026)
The owner's screenshot (Karakasa, the umbrella spirit, holding an umbrella in the rain): "he needs no umbrella: he is
already an umbrella". MarketVisitors: for the karakasa the rain counts as dry (no umbrella of his own, no trip to the
umbrella shop), and one bought is never opened over him (each customer carries its profile id). Parsed; not run.

## D1030 — The sellers' count on every shop's Staff tab, with room (17 Dec 2026)
The owner: "make sure the staff status is in every shop, not just the stalls". Every shop that sells (stalls, stores,
restaurants and food stalls: slot.in_menu) opens GamePlay.open_store, whose Staff tab carries the count (D1028);
services, homes and lots have no sellers. Its tabs are wider (176, from 138) so the count and the day / night icons fit
beside "Staff" (and longer words); CatalogWindow._draw_tag skips it rather than draw over a tab's name. Parsed; not run.

## D1031 — The Staff window says how many are hired (17 Dec 2026)
The owner's screenshot (Staff, the farm helpers' tsukumo): "in this window, farm helpers and sellers, show how many you
hired". The Sellers and Farm helpers tabs open with "Hired here: N (n by day, n by night) · see Hired", and each card
says "Hired ×N" when some of that one are hired (the old note at the foot is gone). Parsed; not run.

## D1032 — The farm's fisherman fishes like Tetsu (17 Dec 2026)
The owner: "the farm's fisherman should show fishing like Tetsu". A farm helper on the Fisher job, at a water part he
fishes, sits on its shore facing the water with Tetsu's FisherRig (the rod in hand, the float riding the ripples, a
bite, the strike, the cast; his creel, net rack and moored boat round him) for 8 s (it was a bare rod held 3.5 s), then
the rig goes and he gets up (_fisher_sit, _fisher_rise). Parsed; not run.

## D1033 — Bamboo's details: grow a bamboo grove on the farm (17 Dec 2026)
The owner's screenshot (Bamboo: only the forest): "bamboo is missing a way: plant bamboo on the farm and pick it". The
farm's Bamboo grove already gives 2 bamboo each picking (its "also", with its shoots), but a good's details listed trees
only for fruit. Now for any good a tree gives (its fruit or its "also"): "Grows on the Bamboo grove: plant one on your
farm, then pick it" (to the tree), its sapling at Tama's (Trees, build mode: D972) and how many a picking gives.
Parsed; not run.

## D1034 — The homes smaller (17 Dec 2026)
The owner: "reduce all the houses' size, they are too big". The four homes (townhouse, shop house, garden house, corner
house: the machiya) are drawn at 0.8 (BuildPieceData.model_scale, D795), their half-cell footprint fitted to it; homes
already placed shrink on the next load. The ryokan (a service) is unchanged. Not run.

## D1035 — Sellers stay at their shop's front (17 Dec 2026)
The owner: "some of the night staff stand too far from the shop: closer, in front of it, not inside". Their spot is the
shop's front edge (D984), but Crowd (D1013) could push one whose idle round read as walking, and each push stayed: the
bigger night spirits drifted off. A seller (meta "store") is never pushed now; the others go round it. One already
drifted is back at its spot on the next load. Parsed; not run.

## D1036 — Chapter packs: after chapter 12 too, collected one by one (17 Dec 2026)
The owner: "after chapter 12 the player collects its reward pack as well; two chapters done and not collected: +1 pack to
collect, each collected one by one". The last chapter's pack waits like the others (next_chapter sets it before saying
the story is done). The waiting chapter packs show as one row (one: "Chapter N done: open your reward pack!"; more:
"Chapter reward packs to open: N (chapter n first)", ×N on its picture); its Claim opens the oldest, then the next.
After the story the row sits over the day's challenges too. Parsed; not run.

## D1037 — The crowd's error flood fixed (the rename crash) (17 Dec 2026)
The owner: "clicking Rename crashes the game". tools/smoke/d1037_rename.gd (a copy of their save: a stall's window, its
name typed, Rename pressed) does not crash. Their logs had no crash report but were flooded: Crowd (D1026) read
get_meta("keep_in", null), which logs an error for every character without it, every frame (one log 13 MB); in the
editor that flood can stall the game. It reads has_meta first now. Also: a challenge's "Open the land office" waits to
be at the market before opening it (its map read the market out of view).

## D1038 — No lantern under the town gate; the street runs on through it (17 Dec 2026)
The owner's screenshot (a lantern post under the ruin gate): "remove this lantern stand in the middle of the gate; and
the tiles should go on under the gate". GateLamps' pair "just outside the gate" stood 2.2 m before its middle, under its
eaves: now 4 m before it and 3.6 m to each side (outside its posts). MarketWorld._paint_paths gives a gate's own cells
(the ruin gate, the temple gate) the path that leads to them (the kind most painted cells round it have), so the street
is drawn on through. Parsed; not run.

## D1039 — A priority order's Instant rushes the missing goods too (17 Dec 2026)
The owner's screenshot (Purin: Milk 0/1, Eggs 1/2, Order greyed on Instant): "this can be instant, counting the rush for
the ingredients as well". PriorityRules.short_of / source_seconds / short_seconds: what the storehouse is short of, and
the time each takes from nothing (a crop's growing per harvest, a tree's regrowing per picking, an animal's meal, a
workshop's making with its own goods, up to three steps). Instant's price adds that time at the rush rate (coins and
kokorozuke, as the order itself); priority_make accepts Instant when short (only what the storehouse has is taken). A
good with no farm source (a fish, a forest find) still blocks it. The Instant card says "with what's missing".
Parsed; not run.

## D1040 — "Made", not "Cooked", at the craft shops (17 Dec 2026)
The owner's screenshot (Paper lantern: "Cooked at the Lantern shop"): "why cook, not make?". A good made at a shop as it
is bought says "Made at the %s" at the take-away craft shops (lanterns, masks, pottery, charms…), "Cooked" at the food
places.

## D1041 — Each sitter's own hips on the seat (17 Dec 2026)
The owner's screenshot (Mother Nekomata through a bench): "NPC sitting weird". Every sitter's root went Seats.POSE_HEIGHT
(0.42) under a seat's top, right for the people's rig (Hana: hips 0.46 over the root sitting) but Nekomata's rig is
smaller (scale 0.34 to 0.48): her hips sat 18 cm under the bench. MarketCharacter.sit_drop(): its own hips' height in
its "sit" pose (bones, rig scale, form size, world scale) less 0.04, read once; POSE_HEIGHT when it can't be read.
Benches, stall seats and restaurant seats use it (Hana stays at 0.42). Parsed; not run.

## D1042 — Helpers first "Until": counted from when it was switched on (17 Dec 2026)
The owner (the Until 10 box): "until 10 means make 10 from when help-first was switched on, not counting what's in the
inventory". GameState.helpers_first_made (saved): set to 0 when a good is marked first, raised by every one that comes in
(GameState.add_item, n > 0) while it is marked, cleared when unmarked or when its limit takes it off the list.
PriorityRules.active_first / first_done read it instead of the storehouse; changing the number keeps the count. The
row says "made N / limit". Goods marked before this start at 0. Anything coming in counts (a harvest, a making, and also
a reward or a purchase of it). Parsed; not run.

## D1043 — The catch card closes on a click outside (17 Dec 2026)
The owner's screenshot (the "Caught!" card): "this pop-up can close by a click outside". An exception to D1011 for the
catch card only: a left click on the shade around it closes it (after 0.4 s, so the reeling click can't), as do ✕ and
Esc/Space/Enter/E; a click on the card itself does nothing. Parsed; not run.

## D1044 — The fish shadow swims like a fish (17 Dec 2026)
The owner: "the fish shadow's movement looks weird". What read wrong: after each peck it slid backwards and aside (0.5 s)
still facing the bait, its tail beating hard (the beat followed any speed); every turn snapped in one frame; the tail
swept nearly a whole body width with a full S along the body (rubbery). Now: FishingCast._face sets a heading that
_swim turns to smoothly (lerp_angle, 7/s; the first placement at once; the bite's thrash turns it itself); after a
peck it turns away, swims off head first (0.7 s) and turns back to the bait; only head-first speed quickens the beat;
fish_shadow.gdshader bends the back half and tail only (t³), 0.65 of a wave along the body, the sweep about half as
wide. Parsed; not run.

## D1045 — Every shop sells at least three goods: 21 new goods and recipes (17 Dec 2026)
The owner: "a lot of shops sell just 1-2 products: at least 3 each, add recipes and products". The 15 shops under three
get new goods, made at the shop as they are bought (RecipeData.stall), from goods the farm makes or grows:
- Gyoza: Shrimp gyoza (dough, kuruma prawn, napa cabbage) 250; Spring rolls (dough, purple carrot, cabbage) 130.
- Kakigōri: Strawberry kakigōri (strawberries ×2) 155; Uji kintoki (tea leaves, azuki, milk) 75.
- Oden: Furofuki daikon (daikon ×2, miso) 70; Mochi kinchaku (aburaage, rice ×2) 145.
- Okonomiyaki: Hiroshima okonomiyaki (wheat, cabbage ×2, dough, egg) 125; Monjayaki (wheat, cabbage, squid) 80.
- Takoyaki: Grilled squid (squid, soy sauce) 105; Akashiyaki (egg ×2, octopus, dashi) 215.
- Tempura: Shrimp tempura (prawn, wheat, egg) 220; Kakiage (wheat, egg, eggplant, purple carrot) 135.
- Charms: Hamaya arrow (bamboo ×2, dye) 130. Fans and kites: Folding fan (bamboo ×2, dyed cloth) 330.
- Fortune: Maneki-neko (clay ×2, dye) 230. Goldfish: Water yo-yo (dye, rope) 120.
- Lanterns: Floating lantern (cloth, candle, wood ×2) 540. Masks: Oni mask (dye ×2, wool) 220.
- Pottery: Sake flask (clay ×2, charcoal) 75. Sake (and the izakaya): Yuzu liqueur (yuzu ×3, rice ×2) 240.
- Umbrellas: Sun parasol (dyed cloth, bamboo ×2) 330.
Food priced at 1.35× its goods (as the stalls' own, 1.2–1.7×); crafts beside their siblings. Unlocked at or after the
shop's own level. Also in tools/data/economy_data.py's tables (a run keeps them). Their own full-art pictures are NOT
made yet: Icons.SAME_PICTURE shows a sibling's for now (marked TEMPORARY), to replace when rendered
(tools/blender/item_icons_real.py + tools/capture_icons.sh). Parsed; not run.

## D1046 — One ask at a time from each person: a neighbour's wish or an order (17 Dec 2026)
The owner: "the NPC who has a neighbour order won't have an order on the order board". A customer with a wish
(game.requests) never offers an order (MarketVisitors' offer roll), and a resident with an order offered or taken
never gets a wish (_refill_requests). An offer already there from someone wishing (an older save) is withdrawn when
wishes refill; a taken order is kept. Parsed; not run.

## D1047 — The 21 new goods' own pictures (17 Dec 2026)
The owner (after D1045, having stopped playing): "keep continuing". Each new good is modelled the realistic way in
tools/blender/item_icons_real.py (D1045 section: ebi_gyoza_i … higasa_i, real parts, patterned surfaces) and rendered
with tools/capture_icons.sh into assets/ui/art/items (with their .import files). Each is told apart from its sibling:
shrimp gyoza steamed pink on a steamer (not the pan-fried row), spring rolls with a cut end, strawberry and matcha-azuki
kakigōri, a simmered daikon round under miso, tied tofu pouches, the layered Hiroshima cake with its noodles and a
spatula, monjayaki's cabbage ring on an iron griddle, a whole skewered grilled squid, egg-yellow akashiyaki on a board
with dashi, two big prawns in a zaru, a lacy kakiage, a standing hamaya arrow with its tag, bell and streamer, an
indigo folding fan with gold waves, a beckoning maneki-neko, two striped water yo-yos, a floating lantern on dark water,
a horned red oni mask, an iron-glazed tokkuri with its cup, a tall yuzu bottle with the fruit, a pink parasol with a
white edge. Reviewed on a contact sheet beside their siblings (docs/screenshots/d1045_new_goods.png, local); six
redrawn after the first look (gyoza wrappers, rolls, matcha, prawns, arrow, parasol). The TEMPORARY sibling pictures
(Icons.SAME_PICTURE, D1045) are gone.

## D1048 — The daruma's blank eye outlined (17 Dec 2026)
The owner (the daruma's picture): "where is the other eye?". A daruma is sold with one eye blank (painted in when the
wish comes true), so it keeps one pupil; but the blank eye was white on the white face and vanished. Both eyes now
have an ink rim (tools/blender/item_icons_real.py daruma3), re-rendered.

## D1049 — Tests green again: a font glyph, 21 line icons, lanterns by a path (17 Dec 2026)
The owner: "continue, try to run again" (the tests after D1047: 471 passed, 4 failed). Now 475 passed, 0 failed:
- Fonts: zh_CN "味噌炖萝卜" (Furofuki daikon, D1045) used 炖, which the fonts lack: now "味噌煮萝卜".
- Icons: every good needs its line icon too: the 21 new goods' are drawn in tools/ui/line_icons.py (with .import files
  at svg/scale 2.0 and mipmaps, as the others). The script used to empty the folder first and wiped the 145 hand-made
  icons not in its tables (restored at once): it only writes its own now.
- Market: D1024 lifted a path tile from under anything placed on it, so a lantern or toro at a path's edge (D300)
  removed the path: small decorations and pieces in a cell's quarter leave the path.

## D1050 — Nothing asks for a good made at a shop (17 Dec 2026)
The owner: "for the upgrades' needs, don't use anything made at a shop: Tetsu's night fishing asks for paper lanterns,
which can't be put in the storehouse". A good made only at a shop as it is bought (62 of them: a stall recipe, no
workshop one) is never stored, so three costs could never be paid: Tetsu's night fishing (2 paper lanterns), the
island's lighthouse lamp (4) and islet shrine (2). Each now asks for as many candles (the farm's candle workshop, from
beeswax). tests/unit/test_economy_check.gd test_nothing_asks_for_a_shop_made_good: no recipe, Tetsu's night fishing or
island place asks for one (the island test's stock gives candles now). Tests pass.

## D1051 — The farm's cat and shiba get the pet card; a feeding cooldown; no more flying pets; they ask (17 Dec 2026)
The owner: "the shiba and the cat in the farm need a pet card too; feeding them again and again, the pet flies in the
air: a cooldown for feeding; they say they're hungry, or want a pat, when the cooldown is ready".
- Clicking the cat or the shiba opens the pet card (D518) like a kept wild animal: its name (renameable), hearts, Feed
  (the crop the storehouse has most of) and Pet. feed_pet and rename_pet take the farm's own pets too.
- Feeding: once every 30 minutes (MarketRules.PET_FEED_EVERY, from the last meal: "ate"); while full, Feed shows
  "Full · 12:00" and the rules refuse (too_soon). The card says "Full · hungry again in …" or "Hungry".
- The flying: each happy hop rose from where the last had got to (fed again mid-hop, it climbed). Hops now start from
  the pet's resting height (kept once) and a hop under way is replaced. The cat and dog walk the farm, so they wave
  and show a heart instead of hopping.
- Over each pet a small marker: the food it would eat when it may be fed, else a heart when it may be petted, nothing
  while it rests.
tests/unit/test_catch.gd: full refuses a second meal, the farm's cat eats. Tests pass.

## D1052 — Nothing pops up behind the title menu (17 Dec 2026)
The owner's screenshot ("Day 5 is over" behind the title menu): "no pop-up or modal behind this when entering the game:
it should show after". The queued cards (_show_overlay: the day's end, level, story, packs…) and the guides wait while
the title menu is up (GamePlay._held_back: building, D1011, or the title), then come one by one after Continue.
Parsed; not run.

## D1053 — The game stands still while it is closed (17 Dec 2026)
The owner (orders "ran out: they left sad" after the game was closed): "the game must stop completely every time the
player closes or quits: every cooldown; check everything". Rather than each timer on its own: the game keeps
closed_total (seconds spent closed, summed; saved) and saved_real (the real UTC of the last save). On load the time
since the last save is added, and UtcClock.now() (every timer: crops, making, animals, trees, orders and offers,
cooldowns, staff contracts and wages, rushes, packs, the market's days) and GameClock (the time of day) leave it out:
everything goes on from where it was. A save from before this measures from its saved_at; a new game starts at 0
(places.gd resets the clock). The market's sales while away (counted from saved_at) are therefore nothing now: the
market is closed while the game is. Tests: tests/unit/test_closed_clock.gd; all 476 pass.

## D1054 — Helpers first: past its limit, off the list at once, back to 0 (17 Dec 2026)
The owner's screenshot (Azuki "made 51", still first): "after making more than required, it should leave the priority
list and reset to 0". A good only left the list when the window was built or a helper took a turn, so a limit typed
under what it had already made (51 made, Until 20) left it there, and a later edit of its box could put it back with
no limit. Now set_helpers_first with a limit at or under the count takes it off at once (its limit and count gone,
"reached its limit" said), and the Until box of a good already off the list does nothing. tests/unit/
test_helpers_first.gd: counted from marking, off at its limit, off at once when set under. Tests pass.

## D1055 — The woods' and mountain's animals wander, keep apart, run, and are caught one by one; bugs fly tree to tree
The owner: "in the forest and mountains the animals move around, not just stand; never through each other; caught one
by one; they run, not teleport; running into the cave means it got away; make catching real: a bug jumps to another
tree; you are free to make it better" (17 Dec 2026).
- Wandering: AnimalMotion froze every animal over 42 m from the camera (most of the woods at its zoom): wild animals
  now move at any distance on screen (near 400), wander up to 5 m (was 2.5) and more often.
- Apart: the wild animals keep 1.6 m from each other (AnimalMotion._keep_apart: they step apart) and never pick a
  wandering spot by another.
- One at a time: while one animal is being chased (until caught, gone, or 25 s left alone) another says "One at a time:
  you're after the …"; a try waits for the run to finish.
- Running: "ran off and hid" is a real run (AnimalMotion.run_to: its walk sped up, 4.5 m/s, along the ground) 4.5–7 m
  away from the player with a "!" and dust, then it waits there (its new home) for the next try. Got away: on the
  mountain it runs into the cave's mouth, in the woods off into the undergrowth, then it is gone ("It ran into the
  cave", "…into the undergrowth"). Back home when its spot grows back.
- Bugs are chased too (CatchRules.is_chased: "critter", with the net): a try that misses sends it flying in an arc to
  another tree 4–15 m away ("It flew to another tree! After it."); got away: off over the trees. A caught bug gives its
  good (no keep-or-sell card); the tree stays.
Tests pass; not run in the game.

## D1056 — The gatherers are seen working in the forest (17 Dec 2026)
The owner: "why don't I see the gathering helper in the forest?". A gatherer (D808) cleared the forest by the rules
alone: only "+N" floated over the spot; no character was ever drawn there. Now each gatherer on contract is a
character in the forest (as the farm's helpers: their model, name plate, day or night shift, a night spirit floating):
on each clearing he walks over the ground to the spot's camera side and works it (his "special") as the "+N" shows;
resting, he goes back by the forest's entrance; when the contract ends he leaves. Parsed; not run.

## D1057 — The town hall says when a deed or permit is ready (17 Dec 2026)
The owner's screenshot (Town hall, "Collect your permit"): "a notice dot on the section when it's ready to collect, a
notification in the list, and a floating icon over the building". The Land deeds and Mountain permits tabs show their
dot while their paper waits (_deed_ready, _permit_ready); the notification list says so once for each one ready (the
deed's, D712, now again for the next deed; the permit's new), opening the town hall on its tab; and over the town hall
floats the waiting paper's picture (deed first, then permit), like the other ready markers. Parsed; not run.

## D1058 — A window-layout crash fixed; the gatherers only in the forest (17 Dec 2026)
The owner: "still don't see the staff in the forest gathering". The run at 13:42 had crashed (signal 11) in
FitRow._notification (D929) at fit_child_in_rect: the row asked to be measured again from inside its own sort, and a
scale that flips between two values recursed until the stack ran out. It now re-measures after the sort and only for a
real change (over 1%). And the gatherers (D1056) were drawn by the forest's refresh, which the mountain and the island
share (their places are built on the forest's): seen first on the mountain they stayed there; now only the forest
draws them, and one made elsewhere is made again in the forest. Parsed; not run.
Verified with tools/smoke/d1058_forest_crew.gd on a copy of the owner's save: both gatherers are drawn in the forest
(by its entrance signpost), the geta walks to the tree it clears and works it; Iwao (day shift) shows by day only and
the geta (night shift) by night only, as the farm's helpers do.

## D1059 — The gatherers work with their tools (17 Dec 2026)
The owner: "what about the animations: chopping the trees, digging the rock, holding the net…?". The characters have
one general "work" action and no tool actions, and the tools' icon models are 0.6–6 MB each (made for close-ups), so
GatherWork (src/world/characters/gather_work.gd) makes each tool from a few simple parts (a handle, a head, its colours),
1.8× life size as the chibi hands are, puts it in the right hand (HandHold) over the "work" action and moves it the way
it is used: the saw level, drawn back and forth across the trunk; the pickaxe raised behind and brought down; the shovel
blade to the ground, pushed in and lifted; the sickle swept low; the basket carried while picking. Each stroke throws a
few bits from the spot (wood chips, grit, earth, clippings, leaves) and a tree or rock gives a small shake; the tool is
put away when he walks on. He now stands beside the spot, across the camera's view, so he is seen side-on (he stood
between the camera and the spot, his back to the player). A helper without hands works without the tool. The net and
the trap are the player's (gatherers never catch). Checked: tools/smoke/d1059_gather_tools.gd (each tool in turn, on a
copy of the owner's save; docs/screenshots/d1059_tools_sheet.png, local).

## D1060 — The gatherer's round: walk, work, gathered, the next nearest spot, rest (17 Dec 2026)
The owner: "why don't I see the gathering helper working? first he walks to the object, then does the animation, then
goes on to the object nearby to gather; don't forget the resting". Three faults: the spot was gathered first (a rock or
plant vanished, then he walked to empty ground); his spots came in the layout's order (across the forest each time);
and a walk's points loop (MarketCharacter goes round them), so with several points he walked there and back again and
his work stopped at once. Now, while the forest is in view: gather_turn (his pace and tool) first; the free spot
nearest him; he walks there (stopped at the last point), works it with its tool (GatherWork) for the clearing's
seconds; only then is it gathered ("+N") and he takes the next nearest. Resting (his 30 minutes after 2 hours, game
time), he walks back to the entrance, stops and sits on the ground; standing up when it is over. Out of view it all
happens at once as before. He stands 1.7 m out from the spot (from under a canopy). Checked:
tools/smoke/d1060_gather_cycle.gd on a copy of the owner's save (walk, basket, walk, basket, walk, shovel, … rest, sit).

## D1061 — The woods' chase checked: a bug's tree no longer vanishes; livelier animals (17 Dec 2026)
"Continue": D1055 run on a copy of the owner's save (tools/smoke/d1055_wild_chase.gd). Found and fixed: a chased bug was
taken for an animal (a rigged bug has no wing parts, so AnimalMotion.bug was false), and catching it hid its whole tree
(the spot's node); a bug is now told by what it is (its find's group "critter"; its motion marked a bug), so it flies
and only it goes. Checked: an animal on screen wanders (off screen they wait, to cost nothing); a missed try makes it
run 4–6 m (no jump) and the next ends the chase; a missed bug flies to a tree 4.5 m off ("It flew to another tree!")
and its own tree stays. Livelier: a wild animal walks more often (75%), pauses 1.2–3.5 s, rarely naps (3.9 m in 20 s,
was 2.1).
D1041 checked (tools/smoke/d1041_bench_sit.gd, a copy of the owner's save): on an open market bench (seat top 0.42),
Mother Nekomata's drop is 0.197 (Hana's 0.421, as POSE_HEIGHT was): she sits on the seat, no longer through it.
D1051 checked (tools/smoke/d1051_pet_card.gd, a copy of the owner's save): the farm's cat shows its food (rice) over it
when it may eat; clicked, its card ("The cat", hearts, Feed, Pet); fed, "Full · hungry again in 30 min", Feed greyed
"Full · 30:00", a heart over it (a pat is ready); five more feeds refused, and it rose 0.0 (no more flying).
The "Lambda capture at index 1 was freed" lines in the logs (since before D1005) are left: a timer's lambda finding a
node it remembered already freed; Godot passes null and the code checks for it (nothing fails after them).

## D1062 — The gatherer: hovered and clicked in the forest; paid by the day like every helper (17 Dec 2026)
The owner: "the gathering helper can also be hovered and clicked; his contract like the other helpers: a fee and pay
by the day, renewed by itself". _farm_nearest finds the forest's gatherers by their own shape (hover glow; a click
opens his card, as a farm helper's). His one-day contract (D808) no longer ends: GatherHelper.status never says
"contract_over"; like every helper he paid his hiring fee once and his wage each day (the card's Next wage / Hiring fee
rows), and leaves only when the purse can't pay it (D936). His card keeps whether he works or rests; the contract line
and Renew are gone; his job's words say "paid by the day like every helper". tests/unit/test_gather_helper.gd: a day
later he still works. Checked: tools/smoke/d1062_crew_hover.gd (the mouse on Iwao: "helper f06_iwao#2"). Tests pass.

## D1063 — The mountain works again after a reload; its fences move out (17 Dec 2026)
The owner: "I was granted the permit but still can't do anything on the mountain; and when I open an area, the fences
don't move out". A save's numbers come back from JSON as 4.0, and Godot's Array.has() is strict ([4.0].has(4) is
false): after any reload no mountain area counted as open, so every swing was refused (bad_request), no area could be
worked, and the fence between two open areas stayed. MountainClear.is_open compares by value, and GameState.from_dict
turns the open areas back to whole numbers, with the chapters' gifts (D1022) and level rewards (D820), which had the
same trap (a gift or reward could have been given again). Checked on a copy of the owner's save
(tools/smoke/d1063_mountain.gd): the middle area open, a swing accepted (1/40).

## D1064 — The new helper's welcome card at once (17 Dec 2026)
The owner: "this card should appear right after hiring: it comes 1 s late". _show_overlay waited 0.2 s and any hold for
the action's effects; the welcome card is shown at_once.

## D1065 — The hover hint over a woods animal at its own size (17 Dec 2026)
The owner: "hovering an animal on the mountain, the goat feed over it is too big". The tool/food picture floats on the
animal's node, drawn 3x (D512), and grew with it (4.6 m); now scaled back to its own size, a little smaller over animals.

## D1066 — The Instant card no longer overflows (17 Dec 2026)
The owner (the night coin at the card's edge): the D1039 "with what's missing" line pushed the kokorozuke row out; the
speed cards are 112 px tall when it shows.

## D1067 — No "gathering contract has ended" card (17 Dec 2026)
The owner's screenshot (Geta's contract ended, Renew): "remove this: the gathering contract renews itself like the
other farm helpers'". The card and its line are gone; a gatherer the old rule had taken off the job (no job, a contract
on record: the owner's Geta) is put back on it once on load; a contract that still says over is renewed silently.

## D1068 — A test: no path tile under a stall (17 Dec 2026)
The owner: "path tiles can be put anywhere, even where there are objects already". The rule refuses a path on a stall's
cell (tests/unit/test_market_quarters.gd test_no_path_under_things passes); the case the owner meets is not found yet
(asked for a screenshot). Tests: 480 pass.

## D1069 — The mountain's area map in the town hall (17 Dec 2026)
The owner (the Mountain permits tab): "this should have the mountain's area map to open, like the land office's map".
Over the permit: the 3 x 3 areas (north at the top): open ones green with how much is cleared, those that can open next
in gold ("Open it with a permit", or the Town level still needed; a click opens it with a permit), the rest dim ("An
open area beside it first"), and the permits in hand. Checked on a copy of the owner's save
(tools/smoke/d1069_mountain_map.gd; docs/screenshots/d1069_mountain_map.png, local).

## D1070 — Mountain: an area opens only beside one cleared to the end; the tool strikes; the ring stays (17 Dec 2026)
The owner: "mountain clearing needs its tools: clicking a tree or a rock shows the clearing animation; the percentage
circle keeps appearing and disappearing: it should go only 2 s after no clicking or holding, and show on hover"; "only
give the next area when the one before is fully cleared: rocks, trees, animals, brush, herbs, clay…".
- MountainClear.area_complete: every object cleared and its animal caught; openable() only beside such an area (D847
  had let any area beside an open one open). The map says "Clear the area beside it first", the area card lists what.
  Areas already open stay open.
- Each swing (the press, the click, the held swings sent) brings the object's tool picture down on it once, the object
  shaking (at most 4 a second). Tools were already used up, one an object cleared.
- The ring: over the object under the mouse (its progress so far); while working it stays, and hides 2 s after the last
  swing (was: at once on letting go, so it flickered between clicks).
tests/unit/test_mountain_clear.gd updated; all pass.

## D1071 — The land office's Ishida no longer vanishes at night (17 Dec 2026)
The owner's screenshot (a tiny figure by the land office): "Ishida's bug: he disappears". A building's keeper (Ishida at
the land office, Midori) was shown by day only and shrank away at nightfall, though the place stays open at night with
no night keeper: keepers are shown always now. Parsed; not run.

## D1072 — Ishida the size of the other adults (17 Dec 2026)
The owner: "fix Ishida: he became tiny?". Measured on a copy of the owner's save (tools/smoke/d1072_keeper_size.gd): his
model stood 0.92 m where the other adults of his class stand 1.04–1.10. CharacterFixes.SIZE_FIX draws a model made
shorter than its class bigger wherever it appears (MarketCharacter's form): Ishida ×1.15, now 1.06 m. (His vanishing at
night was D1071.)

## D1073 — Mountain: the forest's tool stroke, no shaking on hover, more materials (17 Dec 2026)
The owner: "on the mountain, no tool animation like the forest's: add it; hovering an object, it should stay still,
only clicking or holding animates it; it drops materials while clearing, but far less than the forest".
- The stroke (D1070) is now the forest's (_tool_work): the tool's picture at its size brought down on the object and
  back up, the object shaking and a knock, on each click and while held (every 0.3 s).
- Hovered, the ring shows (MountainView.show_progress shake = false) and the object stays still.
- Materials: an object paid only when cleared, after 40–400 swings; now bits of its main good (1–2) fall at a quarter,
  half and three quarters ("+N" flying to the storehouse), and the haul at the end is half as much again (HAUL 1.5).
Mountain tests pass; not run in the game.
D1070/D1073 checked (tools/smoke/d1073_mountain_work.gd, a copy of the owner's save): hovering a bush shows its ring and
it stays still; quick clicks bring the tool down on it; cleared, +6 yomogi (bits on the way and the haul); after the
last click the ring moved to the object under the mouse (hover), as meant.

## D1074 — A path tile only under lanterns and banners (17 Dec 2026)
The owner: "path tiles can be put anywhere, even where there are objects already". A path tile is checked strictly
(free placement, D570, is for objects), but 23 small decorations could share a cell with a path (D300, meant for
lanterns at its edge): benches, barrels, crates, the handcart, planters, pots, the daruma stand, the menu board, the wind
chimes. Asked, the owner chose: only lanterns and banners. "path" is gone from the other 15 pieces' sits_on
(data/build and tools/data/build_pieces.py's SITS_ON), so a path tile is refused under them; lanterns, stone lanterns,
toro and banners keep it. Pieces already placed stay. tests/unit/test_market_quarters.gd: a bench and a path refuse
each other, a lantern still stands at a path's edge.
D1053 checked with a real quit and reload (tools/smoke/d1053_quit_reload.gd, PHASE=save then PHASE=load, a copy of the
owner's save): 43 real seconds between the runs; the ~10 s from the save to the next load's reading of it were added to
closed_total (3090 → 3100) and left out of the game's clock; the rest was the second run loading and starting (the
game running, counted). Growing crops lost ~40 s, the running time, not the closed time.

## D1075 — The mountain's areas on a map of the mountain, as the land office's (17 Dec 2026)
The owner (the D1069 boxes): "make it like the land office's map". MountainMap (src/ui/game/mountain_map.gd): the
mountain from straight above (an orthographic photo taken 1.5 s after arriving there each visit, kept in
user://mountain_map.png between plays; plain greens before the first visit) with the 3 x 3 areas over it: open ones
washed green with how much is cleared (and a bar), those that can open edged in gold ("Open it with a permit", a click
opens it), the rest dimmed ("Clear the area beside it first"). Checked: tools/smoke/d1069_mountain_map.gd (a visit,
then the town hall), docs/screenshots/d1069_mountain_map.png (local).

## D1076 — No lantern post near the town gate (17 Dec 2026)
The owner: "the market's gate still has a lantern stand in its middle by default". The gate's model has only its four
hanging lanterns; the standing posts are GateLamps (the lit way in). A post could stand under the gate's long span
(GATE_CLEAR 2.6 m from its middle; the gate is 6 m long) and the pair "just outside" could fall under it when the way
meets the gate at an angle: no post (the pair's either) within 4.5 m of the gate now. In the owner's save a placed
lantern post (p101, from the tutorial's two) stands by the gate's south side: theirs to move in build mode.

## D1077 — "Make it a priority" for a good made at a stall (17 Dec 2026)
The owner's screenshot (Sell 7 Strawberry kakigōri, Make it a priority: not in the list): a good cooked or made at a
stall as it is bought can't be made ahead by the helpers, and the tip opened the Animals tab (the fallthrough for a
product with no workshop). Now the task's tip names and opens its first ingredient the helpers can grow or make
("Made at the stall as it's bought: make its Strawberries a priority…", the Crops tab, its card blinking), and a stall
good's own details open the Market tab (its sale). Parsed; not run.

## D1078 — People walk anywhere but water: placed tiles and bridges included (17 Dec 2026)
The owner: "tiles and bridges, once placed, people walk on them too; people can walk anywhere except water". The market's
walk network was only the walkable cells (paths, bridges, piers, the gate) joined from the road. Now MarketGrid.walk_free:
a walkable piece there, or dry ground nothing solid stands on (a building, a stall, a fence; small things at a cell's
side don't count), never water; walk_network spreads over those from the road, with diagonal steps where both sides are
free, and weights (a street 1, grass 1.8, a slope 2.5) so people keep to the streets when it isn't far round. With
thousands of points PlaceLayout.path uses A* (AStar2D, built once per network) instead of its Dijkstra (kept for the
farm's water-checked ways). The building rules' walkable() (a shop's front on a path) are unchanged. On a copy of the
owner's save (tools/smoke/d1078_walk_anywhere.gd): 6,429 points (212 of them street), a rebuild 22 ms (after each
placement), a way 0.4 ms (4.6 ms the first, building A*); a long way from the gate crosses grass for 9 of 14 steps.
Tests: 481 pass.

## D1079 — People walk on the player's land only, tiles first; up to 100 in town (17 Dec 2026)
The owner: "people walk anywhere, but on the bought land; the tiles first; since we added that, the people in town up to
100". MarketGrid.walk_free: open ground only on the player's own land (owned_cell); paths, bridges, piers and the old
road wherever they are. Weights: a street 1, grass 3, a slope 4 (was 1.8 / 2.5): tiles far the easier way.
MarketVisitors.MAX_IN_TOWN: 100 less the townsfolk strolling (TownFolk.DAY_COUNT 20): customers up to 80 (was 48).
Measured on a copy of the owner's save (tools/smoke/save_fps.gd): at 80 the market's scripts took a median 195 ms a
measure (48: 32 ms): PlaceLayout.nearest_point looped over every walk point (3,048) twice for each plan; it now asks
the A* graph (get_closest_point): 31 ms, the market 84 fps median, p99 28 ms. The network on the owner's land: 3,048
cells, rebuilt in 13 ms; a long way keeps to the tiles more (grass 8 of 21 steps). Tests: 481 pass.

## D1080 — Helpers first: Until 5 by default, Until 0 takes it off (17 Dec 2026)
The owner's screenshot (Tofu, Until 0): "when Until is 0, remove it from the helpers-first list; clicking Helpers first,
5 by default". set_helpers_first: a new mark with no number given waits for 5 made (FIRST_LIMIT_DEFAULT); a limit of 0
takes the good off the list (its count gone; "%s is off the helpers' first list."). Goods already marked with no
limit get 5 once on load (first_limit_v2). tests/unit/test_helpers_first.gd; 482 pass.

## D1081 — Ishida's broken rig fixed (17 Dec 2026)
The owner: "Ishida's model is still tiny: a wrong rig". It was the rig, not his size (D1072 was wrong): skinned in his
idle pose (the model's own weights and joints, worked out offline), his body was 0.39 m tall, floating 0.82–1.21 m up
(Okane: 1.34 m from the ground); the re-rig of D577 (auto weights) had collapsed his skin onto a few bones. Re-running
it does the same (bone heat fails on this mesh), so his model is the one from before that re-rig (art_source/
characters/s12_ishida/work/…before_rerig_20261214_122517.glb: 1.30 m, on the ground) and his rig_fix.json keeps its
weights now. CharacterFixes.SIZE_FIX empty again. Every other character model checked the same way: all stand on the
ground at their size (the small ones are animals, tsukumo and children). In the game (tools/smoke/d1081_ishida_look.gd):
his head at 1.38 m beside Hana 1.40, Okane 1.47.

## D1082 — The camera zooms in on what was upgraded (17 Dec 2026)
The owner: "when something gets upgraded, the camera needs to zoom in". PlaceBase.focus_upgrade(node): the camera glides
to it and in close (target_zoom at most 0.12), wherever its light moment plays (set_building_level's level up, a farm
building added, a building site or lot built) and on a workshop's upgrade that keeps its look. It stays there. Parsed;
not run.

## D1083 — Your places: a search and filters (17 Dec 2026)
The owner's screenshot (Your places, Shops): "this window should have a filter and a search". Each tab gets the search
box (D768: typing hides the cards that don't match) and filter chips (D762's, kept while the window is open): Shops:
Empty shelf, No seller, Food, Crafts; Animal pens: Ready to collect, Hungry; Factories: Ready to collect, Idle. Parsed;
not run.

## D1084 — The upgrade's zoom frames the whole place (17 Dec 2026)
The owner: "the zoom on an upgrade is too close: zoom out more so the whole place is seen". focus_upgrade sets the zoom
to frame the building whole (0.3, up to 0.45 for a big one: was 0.12), out or in from where the camera was. Parsed; not run.

## D1085 — The reward pack's cards are real: the card picked is the pack given (17 Dec 2026)
The owner: "the pack cards must be real: when they shuffle, the one the player chose opens as the right one". The three
cards were shown face up (normal, fine, grand) and shuffled, but the rules drew the pack at their odds on the pick and
the picked card was repainted to show it (and the shuffle didn't even carry each card's pack along). Now PackPick
follows each card's own pack through the shuffle (_kind_of moves with the cards), the pick claims that kind
(payload "pick"), DailyOrders._grant_pack gives it (the odds only when no pick is sent), and every card opens as the
pack it was; the picked one shows exactly what was given. So a player who follows the grand card gets it.
tests/unit/test_daily_again.gd; tests pass.

## D1086 — Shops of the same kind sell different goods where they can (17 Dec 2026)
The owner: "with more than one of the same shop, the staff try not to sell the same things; when that's not possible,
selling the same goods is fine". Without a list (no setup), a seller stocked every good of the kind: now the kind's
goods are dealt out in turn between its shops with sellers (GamePlay._my_share), each stocking its share, and all of
them as before when its share has none in the storehouse. With a list and the seller's switch on (D668, D705), the good
they bring in (for a sold-out one or an empty place) is one the kind's other shops don't list or shelve when there is
one (_siblings_goods), else any. The player's own lists are untouched. Tests pass; not run in the game.

## D1087 — The gatherers' finds and the mountain's told wherever the player is (17 Dec 2026)
The owner: "I don't see the night gathering helper working like the day one: it only works when I go to the forest,
and only there do I get the found notices; the same when clearing drops something". Checked on the owner's save
(tools/smoke/d1087_night_gatherer.gd, the player in the market at 11 pm): the geta did 4 clearings in a minute (Iwao,
the day shift, none): the work went on, only unseen: their finds floated over the forest's spots and were told
nowhere. Now each gatherer clearing gives a "find" notice (the good ×N · who found it) wherever the player is, and its
drop as the player's do (_show_drop); the mountain's haul (a cleared object) and its bits as it gives way (D1073) are
"find" notices too (was a passing line, or nothing).

## D1088 — The gatherers stop while the game is closed (checked); Fill shelf avoids the sibling shops' goods (17 Dec 2026)
The owner: "make sure the gathering stops when the game stops or is closed". Helpers only work in the running game's
rounds and their shifts follow the paused clock (D1053); nothing makes up for time away. Checked on the owner's save
(tools/smoke/d1088_gather_stops.gd: play, save, quit, load): 464 clearings at the quit, 465 at the load (one under way
finished before the first run exited); ~6 s closed, none gathered in it.
And: "Fill shelf too tries not to stock what the other shops of the same kind sell": _restock_all puts the goods the
kind's other shops list or shelve (D1086's _siblings_goods) after the rest, into places left over only. Parsed.

## D1089 — The player's tool animation for the gatherers and the mountain; the mountain map like the land office's
The owner (17 Dec 2026): "the helper gathering trees, rocks in the forest doesn't show the animation the player's does;
the same when the player clears the mountain; and the town hall's mountain map should be real, like the land office's".
- A gatherer at work in view: over his own tool (GatherWork) the player's animation (_tool_work: the tool's picture
  brought down on the spot three times, the spot shaking) again and again while he works; the find pops and flies to
  the storehouse as the player's does.
- The mountain: a click plays the forest's whole _tool_work on the object (one at a time on it); held swings keep their
  single strokes between.
- MountainMap: zooms (the wheel, round the mouse) and pans (a drag) like the land office's; the areas as its plots are:
  dashed outlines and light washes over the photo (the trees, rocks and path showing), a paper label each, the compass.
  Checked on the owner's save (tools/smoke/d1069_mountain_map.gd).

## D1090 — The order keeper rushes only for taken orders (17 Dec 2026)
The owner: "for the order helper, only the taken orders may be rushed". His work still covers the neighbours' wishes and
the order board (plots, workshops, pens, the storehouse's goods), but his rush (D499, the last resort) is spent only on
what a customer's taken order waits on: MarketRules.keeper_needs(state, taken_only). Tests pass.
D1089 checked on the owner's save: the gatherer's round goes on (Iwao: basket, basket, shovel… each spot in turn)
with tool pictures over the spots while he works (tools/smoke/d1060_gather_cycle.gd); a mountain click plays the
forest's _tool_work on the object at once (tools/smoke/d1073_mountain_work.gd: a bush cleared, +7 yomogi).

## D1091 — The fish shadow's motion checked frame by frame and fixed (17 Dec 2026)
The owner asked to check the fish shadow (D1044's fix had not been seen moving). tools/smoke/d1091_fish_shadow.gd casts on
the farm (owner's save) and logs the shadow's way, turn and tail beat each frame, plus a strip of stills. It found:
- the end of the swim-in slid backwards ~0.5 s: its head was aimed at a point on another curve. Now it faces along its
  own curve a moment on, and turns to the bait over the last 15%;
- turns snapped up to ~20° a frame, often sliding sideways meanwhile, tail still. A turn now eases and never passes
  TURN_MOST (420°/s), and turning beats the tail (a fish turns with a flick);
- after a peck it slid out before it had turned: it now turns round first (0.45 s), then swims off head first;
- the next peck began before the last had ended (a pre-existing bug): two tweens fought over the shadow, 0.8 m jumps in a
  frame. _peck returns how long it takes and _nibble waits for it;
- the dart in to the bait: 0.13 s → 0.2 s, eased.
Tests pass.
- (D1091, then) a fish that got away (too early, too late) swam off backwards, still facing the float: it now turns
  round (0.25 s) and swims off head first as it fades.

## D1092 — The gatherer's "out of tools" card: its picture, no empty space on top (17 Dec 2026)
The owner's screenshot: "so much space on top of this modal, looks weird". The card asked for the tool's picture by the
tool's id (tool_saw), which has none (the picture is saw.png, the tool's `icon`), so a blank 110 px box sat on top. It
and its notice now use the tool's icon; and a NeedCard with no picture leaves no space for one.

## D1093 — A resting gatherer shows "Resting · m:ss" like the other helpers (17 Dec 2026)
The owner: "when the gathering helper is resting, show the status resting like the other helpers". _show_rest_tags
(D476, the farm helpers' tag over the head) now covers the forest's gatherers too (GatherHelper.rest_left while his
status is resting); the tag's making moved to _rest_tag. Checked on the owner's save (tools/smoke/d1093_gather_rest_tag.gd:
"Resting · 0:22", shown).

## D1094 — The place's developer menu never opens in play (18 Dec 2026)
The owner's screenshot (Farm: Morning / Golden hour / Night / Live time, Characters, Cast test): "this should not show to
the player; the day always starts at 7 AM". PlaceMenu was hidden in play, but H toggled it, and H is also the game's
"Hide the interface" key, so hiding the UI opened it. In play (a game) it now never opens; H toggles it only in the
look-dev scenes.

## D1095 — The game is offline, and a test keeps it so (18 Dec 2026)
The owner: "make sure the game is offline". Checked: no networking anywhere in src/ (no HTTP, sockets, ENet, WebRTC,
WebSocket, links opened), no addons or GDExtensions (no Steam yet), the Backend autoload's service is LocalBackend
(is_online false), the clocks read the device's clock (no time server), and no export presets. The only outside process
is the look-dev studio's local Blender run (a developer tool). tests/unit/test_offline.gd fails if networking code
appears in src/ or the authority stops being local.

## D1096 — The town hall moved off the main street's tiles again (18 Dec 2026)
The owner's screenshot: "move the town hall to the left so it is not placed on the tiles". On the owner's new game
its front-right cell (21, 26) was the main street's first stone tile (D985's one-off move had run before). TOWN_EXTRAS
9 → 10 runs _town_hall_off_paths once more in every save; it tries straight left first (1–4 cells), then the nearest
spot round it. On the owner's save left was refused (a building needs a path at its front, and left of the hall there
is none), so it went one cell north: no tile under it, the street ending at its front
(tools/smoke/d1096_town_hall_cells.gd: the cell map and a shot). Tests pass.

## D1097 — Job names translated (18 Dec 2026)
The owner's screenshot (Vietnamese): "Animal keeper", "Orchard keeper" in English on the job cards. JOB_NAMES' names
were never collected for the translation files (its lines had no `# i18n` marker; its keys are ids, so the marker can't
go there). A `_WORDS_JOBS` list carries its names; "Crop keeper", "Orchard keeper", "Animal keeper" (the three missing)
translated in all 9 languages.

## D1098 — The game in the player's language everywhere (18 Dec 2026)
The owner (Vietnamese): "a lot of things in the game are not translated: check everywhere". Found:
- the root cause: the game starts in places.tscn, never boot.gd, so the saved language was never applied at start;
  everything was made in the computer's language, and picking one on the title only changed the texts that translate
  themselves (captions, cards and lists put in once stayed English: the Toolkit's). Places applies it first now.
- a language chosen later (the title, Settings): the scene reloads (the game saved on the way), straight back into play
  when it was under way, everything made again in it (not in scripted captures, which switch languages themselves).
- texts never collected for translation: three of Tetsu's four lines, the build bar's Move / Sell (50%) / Destroy /
  Clear (tool), the catch's Creature / Junk (only the last line of each list had `# i18n`): translated in 9 languages.
- "Lv" written raw in 8 places (the helpers' plates, the Staff list, locks): tr("Lv%d") ("Cấp %d").
Checked on the owner's save in Vietnamese: tools/smoke/d1098_untranslated.gd opens 29 screens and lists every shown
English text: none left but names, the brand, the dev buttons and Vietnamese words without accents;
tools/smoke/d1098_language_switch.gd: vi → ja → vi while playing. A code scan of UI calls and data fields found no
other uncollected text. Tests and the smoke play pass.

## D1099 — A chapter's pack to open as soon as it is done, not when the next chapter opens (18 Dec 2026)
The owner (chapter 12 done, chapter 13 waiting for Town level 10): "a button to collect the reward pack here: no need
to wait for chapter 13". The pack was marked waiting only in next_chapter, which _show_goals never asks while the next
chapter waits for its level. A new request chapter_done (MarketRules) marks it waiting once every goal is claimed; the
card asks it then and shows D1036's "Chapter 12 done: open your reward pack!" row with its Claim, above the wait note.
next_chapter still marks it (older paths), never twice. Test: test_chapter_pack_before_the_next_chapter; on the
owner's save: tools/smoke/d1099_chapter_pack.gd. Tests pass.

## D1100 — The banana plant redrawn real (18 Dec 2026)
The owner: "redraw the banana tree, it does not look like a banana tree: make it look real". The old one was a thin
stick with fern-like combs of tube strips. soft_trees.plant_banana_a now builds a bashō as it grows: a thick
pseudostem of wrapped sheaths (green, brown streaks and blotches, dry sheaths peeling at its foot); nine leaves in a
spiral, each a real blade (_banana_leaf: a steep petiole, a long oblong blade about three times as long as wide on a
pale midrib, rising then arching over and drooping, its halves folded up a little, torn across into ribbons by the
wind, both faces built, vertex-coloured from shade to sun with faint side veins), the newest steep and whole, the
oldest hanging dried; the young leaf still rolled; the fruit stalk arching out and hanging with six hands of
five-sided bananas spiralling round it, turned up, the bare stalk and the purple heart with its bracts; a sucker at
its foot. tools/blender/plant_preview.py renders a soft_trees plant with its vertex colours (EEVEE, two views).
Seen in the owner's farm (tools/smoke/d1100_banana.gd).

## D1101 — A fishing challenge's guide in order: Tetsu, the water, then fishing at the market and the farm (18 Dec 2026)
The owner, on a "catch one you've never caught" challenge: "first suggest Tetsu (there but not hired), then buying the
water when it isn't bought, then fishing in the market and the farm (buttons too)". The catch / catch_rare / new_fish
guide's steps (_fish_plan) and buttons follow that order: Hire Old Tetsu (while a market water part has him unhired;
the camera goes to an unhired one) → Buy market water (land office), when none is bought → Fish at the market (when
some is) → Fish on the farm (new: _go_farm_water points at the farm's water) → Old Tetsu (all hired: to see him). The
old "fish other waters" step left (said by the plan); 5 texts in 9 languages. Seen on the owner's save
(tools/smoke/d1101_fish_plan.gd; it turned the day's first challenge into a fishing one to show it).

## D1102 — The gathering challenge tips a gathering helper (18 Dec 2026)
The owner: "this task should have a tip to hire a gathering helper as well". A gatherer's finds go through the same
gather rule (it records "gather"), so they count. The gather challenge's guide adds the step "A gathering helper gathers
for you, and each find counts: Staff, a farm helper on the Gathering job (from Town level 8)." and a "Hire a gathering
helper" button (Staff, its Farm helpers tab), beside Go to the forest; 2 texts in 9 languages. Seen on the owner's save
(tools/smoke/d1102_gather_tip.gd).

## D1103 — A rare crop in Helpers first: the crop keeper buys its seeds in the rare corner (18 Dec 2026)
The owner: "I put golden rice in priority, the only one, but I don't see a helper buy and plant it". Golden rice is
rare: its seeds are not sold for coins (seed_cost 0), only in Tama's rare corner for kokorozuke (RareSeeds.buy) or as
drops, and _priority_seed_to_buy took only coin seeds, so nothing happened. A rare priority crop with no seeds now
makes the crop keeper buy one packet (3 seeds) there with the player's kokorozuke (buy_rare, when enough), with a
notice (the amount shown with the kokorozuke icon), then sow the paddies, until the priority's limit counts what grows.
buy_seeds now refuses a rare crop or one with no coin price (it would have given them for nothing).
Checked on the owner's save (tools/smoke/d1103_golden_rice.gd: kokorozuke 1575 → 1571, seeds 1 → 3, up to 4 paddies
growing). Also (tools/smoke/d1103_new_goods.gd) the owner asked where D1045's new goods are: in each shop's goods,
made as they sell; this game has 2 of the 15 shop kinds (oden: furofuki daikon, mochi kinchaku; fans & kites: folding
fan), both shown in their panels. Tests pass.

## D1104 — The crop keeper re-buys rare seeds with the night coins, not only for a priority (18 Dec 2026)
The owner: "the crops helper can buy rare seeds too, as long as the player has enough night coins (kokorozuke)". A
rare crop wanted, or the one a plot grew last, its seeds run out: _crop_to_plant no longer sows another crop in its
place when the player has the kokorozuke for a packet, and _seeds_to_buy offers it; the packet is bought in the rare
corner (_buy_rare_seeds, shared with D1103's priority path), with a notice of what it cost. He never picks a rare crop
at random for an empty plot (that is still the cheapest coin crop). Checked on the owner's save
(tools/smoke/d1104_rare_rebuy.gd: no priority, no seeds: two packets bought, every paddy kept in golden rice). Tests pass.

## D1105 — The dango café and the taiyaki stall get three dishes each (18 Dec 2026)
The owner: "the dango café sells only 1 item? check all the shops with fewer than 3 items and add more". D1045 counted
a cooking shop's family goods, but a shop that cooks (StallKitchen.recipes_for not empty) sells only its own dishes.
Counted that way, every shop type now: two were under three, the dango café (dango) and the taiyaki stall (taiyaki).
New dishes, made at the stall as they sell from farm goods (never another shop's: D1050), about 1.35× their goods:
- Dango café: Mitarashi dango (rice ×2, soy sauce) 75, level 4; Goma dango (rice ×2, sesame ×2) 105, level 6 (not a
  hanami dango: the plain dango's picture already is one).
- Taiyaki stall: Custard taiyaki (wheat ×2, eggs ×2, milk) 115, level 5; Matcha taiyaki (wheat ×2, sweet bean paste,
  matcha) 230, level 7.
Data in data/items, data/recipes and tools/data/economy_data.py; full-art pictures in item_icons_real.py (D1105
section; rendered with tools/capture_icons.sh, reviewed beside their siblings: docs/screenshots/d1105_new_dishes.png,
local) and line icons in tools/ui/line_icons.py; names in 9 languages. Seen in the owner's dango café
(tools/smoke/d1105_dango_cafe.gd). Tests pass.

## D1106 — Taiyaki drawn as taiyaki, not as a fish (18 Dec 2026)
The owner: "why does the dish with the fish look weird? It doesn't look like a fish at all". The taiyaki pictures (the
plain one and D1105's custard and matcha) used `fish()`, a real fish's thin body with spiky fins turned on its side:
from above it read as a bird or a lizard. item_icons_real.taiyaki_cake builds the cake as it comes out of its mould,
lying flat: a fish's outline (a round body, a narrow waist, a notched fan tail, soft fin lobes, a rounded head) puffed
highest in the middle, its edges thin and toasted; a new "taiyaki" pattern paints the scale arcs, fin ridges and the gill
arc; an eye boss. Custard: a whole one and its broken-off head half with the custard welling out; matcha: deep tea-green
batter. Re-rendered (docs/screenshots/d1106_taiyaki.png, local). Tests pass.

## D1107 — No notice when the crop keeper buys rare seeds (18 Dec 2026)
The owner (the list full of "Hiro bought golden rice seeds in Tama's rare corner: −4"): "no longer need this
notification". _buy_rare_seeds (D1103, D1104) buys quietly: only the "+3" float over the plot; its text left the
translations. The ones already listed are not saved: gone at the next start.

## D1109 — The market events' cast: models, rigs and faces (18 Dec 2026)
The owner (docs/requests/market-event-01.md and twelve Tripo models in art_source/ref/new-market-events/): "help me
implement it; for the face and rigs, each of them have different kind of rigs and face; for spirits no need render
face; for human model, the e02_guard_b just need eyes only". Design written to docs/events.md first, as the request
asks; the models are its first step (no gameplay yet).
- The models matched to the request's ids by look: samurai → e01_guard_a, ninja boy → e02_guard_b, wandering boy →
  e03_pickpocket, cat ninja → e04_cat_burglar, masked character → e05_master_thief, raccoon → e06_tanuki, earth
  spirit → e07_daidarabotchi, monk → e08_mikoshi_nyudo, sea spirit → e09_umibozu, frog → e10_ogama, snowman →
  e11_yuki_nyudo, whale → e12_bakekujira. Added to docs/cast.md section 10 (group letter "e", kind "event").
- People (e01–e05): the cast pipeline (shared skeleton, bone-heat weights, painted face card). Kaze (e02) has eyes
  only: no brows, nose, mouth or blush (`no_nose`, new in paint_cards; it also keeps cute()'s blush floor off).
  Nezumi has no painted mouth (his cloth mask); Gonzaemon keeps his own brows, beard and mouth.
- Spirits keep their model's own painted face (no card). The two-legged ones (tanuki, Daidarabotchi, Mikoshi-nyūdō,
  Ōgama, Yuki-nyūdō) use the shared skeleton with their own proportions (keep_head); where the arms pulled at the
  wrong parts, owner spheres in rig_fix.json hand them back: the tanuki's hood and Daidarabotchi's head moss to the
  head, Yuki-nyūdō's straw hat brim to the head and his cape to the chest (checked in renders of each clip).
- Umibōzu and Bakekujira are not two-legged: their own rigs (tools/blender/event_creatures.py): Umibōzu a wave base,
  spine, head and arms, with rise / sink / reach / catch_eat / pushed_back / wading; the whale a body, head, three
  tail bones and two fins, swimming (a wave down the tail), look_down, catch_eat, happy_spin.
- Event clips on the shared skeleton: guards alert, net_throw, grab, escort, salute; thieves sneak, steal, dodge,
  jump, give_up; giants look_around, catch_eat, pushed_back, eat. Run / patrol / flee are the walk sped up (the
  game's), growing and fading are the game's scale and opacity.
- The giants are built a person's size (1.45 m; the whale 2 m long) and scaled by their event data in the game.
Checked in Blender renders only (docs/screenshots/events/, local). Not seen in Godot yet (no Godot runs: the owner's
standing instruction): the face cards on the people and the glow effects are drawn by the game's shaders.

## D1110 — The market events' characters in the developer Characters viewer (18 Dec 2026)
The owner: "why I can not see new models in developer mode? add it". The Characters viewer (developer place menu)
groups the cast by the id's first letter and had no group for "e": the twelve fell to the end under "Other", with no
filter chip, and the models the editor had not imported yet were skipped. GROUPS gains ["e", "Market events",
"Events"] (heading and chip); the Cast test's --cast-group takes "e" too.

## D1111 — Bake-danuki, Daidarabotchi and Yuki-nyūdō re-rigged by hand-read joints (18 Dec 2026)
The owner: "Bake-danuki's rig is a bit special, check it carefully and rerig it better", then "Daidara, Yuki need to
rerig specially, it's all wrong". Checked each with a front and side view on a 10 cm grid (the skeleton drawn over
it) and each vertex coloured by the bone that owns it:
- Bake-danuki: his big tail to his left pulled the bounding box 0.12 m off his body, so the spine and legs stood beside
  him, and the slicing measure took the tail for his left arm (the tail moved with the hand). New cast options:
  `centre_feet` (centred on the middle of the feet) and `joints` (hand-read joints that win over the measured ones and
  over the face's chin); his arms laid along their own downward slope (shoulder 0.66 m, paw 0.40 m), neck 0.78 m under
  his huge head; rig_fix owners: the tail wholly to the hips (spheres big enough for its hollow shell), the hood to
  the head.
- Daidarabotchi: his rig_fix (edited in the Character Studio at 11:16) had put the arm joints at 0.6-0.9 m while his
  T-pose arms are level at 1.03 m: every arm move bent his body. Joints now on his arms (shoulders where they meet
  the body, ±0.32 m), the face and head moss owned by the head. (The Studio's joints are in the T-pose's space, not
  the posed view's.)
- Yuki-nyūdō: his arm bones ran from the chest's middle through the cape; now they start where his icy arms come out
  from under the cape (±0.45 m, 0.72 m), the whole cape is the chest's, the hat the head's, the head joint above the
  collar (0.90 m).
Each checked in renders of every clip (idle, walk, wave, catch_eat, pushed_back, eat, sit; the tanuki's thief clips).
Not seen in Godot yet.

## D1112 — The market-event models' facing is given, not guessed (18 Dec 2026)
The owner: "Yuki, you detected him opposite, his back became his front; for all the new models just detect the head
and body, nothing else". The cast build guessed which way a model faces from its feet (ahead of the legs) and then
from skin seen at face height; Yuki-nyūdō's round snow feet and snow-white body fooled both (built backwards: his
straw cape's long back was taken for his front). Every market-event model faces +X as Tripo made it (seen in the raw
renders), so CAST gives "facing": "+X" for every e-id and face_front uses it (no feet or skin guess). Only Yuki was
rebuilt (the others had come out the right way; Daidarabotchi only after the skin check turned him round), and
re-rigged with his rig_fix (symmetric, so his D1111 joints still hold). Checked in renders: face, capelet and arms
at the front, every clip clean.

## D1113 — Bake-danuki and Yuki-nyūdō: arms on their real arms, the fat body kept (18 Dec 2026)
The owner (after re-rigging both in the Character Studio, 11:23-11:31): "re-rig Bake and Yuki again, keep their fat
body and the arms need to be correct". Both built fresh with every joint given (cast TUNE `joints`), then re-rigged
with owner spheres only (rig_fix.json, no joints; the owner's last files kept outside the repo):
- Bake-danuki: the arms from where they leave his body (±0.27 m, 0.64 m) sloping down to the paws (±0.5 m, 0.38 m),
  a little in front of the body's middle, as modelled (the arm bones had run through his belly); his belly owned by
  the spine, his chest by the chest, the tail by the hips, the hood by the head.
- Yuki-nyūdō: level arms from his round body's edge (±0.30 m) to the tips (±0.76 m) at 0.72 m (they sloped down to
  0.55 m); the head above the collar (0.88 m); the belly owned by the spine, the upper body by the chest, the hat by
  the head.
So only the arms move with the arms and the round bodies stay round. Checked on the gridded views (skeleton drawn
over front and side), the weight colours and renders of idle, walk, wave, catch / give_up and pushed_back / sneak.

## D1114 — Daidarabotchi's arms; every market-event character keeps its own body (18 Dec 2026)
The owner: "Daidara's arms also need to be correct, keep his fat body; check every character keeps its body
original". Checked all ten two-legged event characters on the gridded views with the skeleton drawn over them:
- The joints edited in the Character Studio (lowerarm, wrist, hand) of Gonzaemon, Kaze, Nezumi, Koneko,
  Kitsune-kamen, Mikoshi-nyūdō and Ōgama sat on a line sloping down under their level T-pose arms (the Studio's
  joints are in the T-pose's space): the arms bent in the wrong places. Those seven built fresh (their joints measured
  on the arms; the owner's painted faces kept), the owner's rig_fix files kept outside the repo.
- New re-rig option `keep_body` (rerig_character.py): a point keeps arm or leg weight only when it is clearly nearer
  that limb's bones than the body's middle line, and nothing above the hip joint keeps leg weight; what comes off goes
  to the hips, spine or chest at its height. The body is then owned in clean bands and only the limbs move with the
  limbs: round bellies (Daidarabotchi, Ōgama, the tanuki, Yuki-nyūdō) stay round. On for all ten; Kitsune-kamen
  uses "legs" (his wide sleeves hang under his arms and must follow them).
- Daidarabotchi keeps his D1111 arm joints (on his level arms) with keep_body.
Checked in renders of idle, walk, wave and each group's clips for all ten. Not seen in Godot yet.

## D1115 — A developer panel to release the event characters in the game (18 Dec 2026)
The owner: "set up a dev mode I can release the new models to test". The developer place menu shows only without a
game (D1094), so a panel inside the running game: EventTest (src/features/lookdev/event_test.gd), made by GamePlay in
debug builds only (OS.is_debug_build(); never in a release export), F8 opens and closes it. It lists the twelve
market-event characters (data/characters/e*.tres); Release puts the chosen one in the place on screen where the
camera looks, at 1×, 2×, 3× or 5× (the giants' real size comes with their events), walking about there or standing,
with its name and id over it and its spirit effects (the whale swims in the air); a button per clip of the last
released (it stands and plays it; walk walks; run is the walk faster; stop), and Remove all. Shown only: nothing is
saved, and they go when the place is left. Not translated (a developer tool).

## D1116 — Giants ×2, everyone else ×1 (18 Dec 2026)
The owner: "giants will be ×2, others ×1". The market events' giants (role "Giant": Daidarabotchi, Mikoshi-nyūdō,
Umibōzu, Ōgama, Yuki-nyūdō, Bakekujira) are shown at twice their built size, the thieves and guards as built. The
F8 panel releases each at that size (EventTest.size_of; its size buttons removed); the events will use the same.
docs/events.md updated.

## D1117 — Market events Phase 1: thieves (18 Dec 2026)
The owner: "let's implement in the game" (docs/requests/market-event-01.md, Phase 1 first). Built as the request
asks: data-driven (EventsConfig, ThiefData .tres), every change a request (ThiefRules), one thief at a time, a seeded
plan of 3–6 a game day in the day hours (07–17) from Town level 5, only while the game runs and the player is at the
market (a planned thief missed by 3 minutes does not come; leaving the market lets a thief go; a game closed
mid-chase gives the goods back: thief_tidy). The thief walks the streets to a stocked stall, steals up to its
steal_max from that stall only (a shaking "!" over it, a pop-up "Thieves" alert that also focuses the camera), runs
with a dust trail, the catch meter (●○ and its time) over its head, an arrow at the screen's edge after 15 s; each
click fills the meter and makes it dodge; full, it gives up, drops its bag and the reward card shows the goods back
and its loot (+1 material for a manual catch); time up, it gets away with what it took. The tanuki strolls like a
customer after the theft: the first click finds him in a puff of smoke. Clicks closer than 60 ms count once.
Not built yet: guards (they come with the guard post, Phase 3), the master thief's exclusive decoration, the cat
burglar's jumps over stalls, sounds of their own. Tests: tests/unit/test_thieves.gd (not run: the owner tests first).
New texts in all languages (Ōgama in Chinese 巨蛙: 蟆 is not in the font's subset).

## D1118 — Guards (18 Dec 2026)
The owner: "now add the guards". The request hires them at a guard post (a Phase 3 building with no model yet), so
for now they are staff: a new StaffData role GUARD with the fixed job "guard" (Captain Gonzaemon e01_guard_a, 600
coins, 30 a day, Town level 6; Kaze e02_guard_b, 400, 22 a day, level 5; tools/data/staff_data.py lists them), a
Guards tab in the Staff window, shown with the market's hired staff, at most 4 (EventsConfig.guards_most;
"too_many_guards"). In the market by day each walks a beat of their own spread round the market's streets
(GuardPatrol, driven by ThiefEvent); a running thief the player can see (the tanuki once found) within 8 m of a
guard is chased (2.6× their walk); when enough of them reach it (1.3 m; two for the master thief) they throw the net,
grab it and salute, and the catch is asked in their names (thief_caught {by}: each a hired guard, none twice, enough of
them, the thief found): the goods back and the bag, no manual bonus. Clicking still works alongside them. Their
staff portraits fall back to the person icon until a capture run. Tests added (not run).

## D1119 — Fix: the game stopped on GuardPatrol.sync (18 Dec 2026)
The owner's run: "Trying to assign an array of type "Array" to a variable of type "Array[String]"" at
guard_patrol.gd:30. A typed array chosen with `x if c else y` comes out untyped in GDScript; sync() and chase()'s
return now pick it with a plain if. The other one-line choices in the events code give plain values (checked).

## D1120 — Fix: releasing a character from the F8 panel stopped the game (18 Dec 2026)
The owner's run: "Invalid assignment of property 'pixelsize' on Label3D" (event_test.gd:234). D1116's whole-file
rename of `_size` to `size` also turned the name tag's pixel_size, font_size and outline_size into pixelsize,
fontsize and outlinesize; restored (every other "size" word compared with D1115's file: only these three). The
headless parse check did not catch it: a script whose dependencies need the autoloads is not fully type-checked there.

## D1121 — Thieves and guards working end to end in the game (18 Dec 2026)
The owner (Godot runs allowed): "I release the thief but don't see the guard coming or anything happen; implement
the full feature". Run on the owner's save with a probe (tools/smoke/d1121_thief_probe.gd: to the market, two guards,
a thief sent as F8 does, its phase and the guards every second, screenshots following it):
- A thief left on record from an earlier session (the save loads after the controller's first tick, so the one-off
  start tidy missed it) blocked every new thief as "busy". Now any record with no thief in the world is tidied (the
  goods back), at any tick and before an F8 send.
- The owner's clock was at night: guards were on duty 05–19 only. Now on duty whenever the player is at the market.
- Guards never met a thief: beats spread over the whole market, 8 m reach measured from where the guard walked. Now
  each beat is in front of the stalls (spread among them), and a guard covers the circle round their post (12 m),
  wherever on the beat they are; reach measured on the ground.
- The meter and the "!" were unreadable at the usual zoom: now fixed on screen (pixel 0.00045), with a bouncing ▼
  over the running thief; the thief starts 6–12 m from the stall and goes there briskly.
- F8 panel: "Market events: send a thief now" first, "Add a test guard (free)" (thief_debug_guard, debug builds),
  and "Release (look only)" said plainly (the owner had released a thief character, which starts no event).
Seen in runs: a pickpocket caught by a guard within seconds of the theft (no clicks), the bag card and "Kaze 2 caught
the Pickpocket!"; a master thief not chased by one guard alone, escaping in time; master thieves caught by clicks (12)
with dodges; planned daytime thieves coming by themselves. Not seen in a run: the tanuki's disguise (rules tested).
Tests: 493 passed (Bakekujira built 1.8 m long, Bake-danuki's walk 0.26 m/s, the event characters' textures at
512 px, guards exempt from staff skills).

## D1122 — Guard posts, thieves at night, the cat burglar's roofs, the order-style icon, a real run (18 Dec 2026)
The owner: "the player can build guard posts too; each secures its area and has at most 4 guards; the guards go round
the market day and night; thieves can come at night too; show the cat thief jumping onto the shops' roofs or walking;
the icon over the thief is too large: like the order icon; the running doesn't look like running".
- Guard posts: a buildable "Guard post" (data/build/guard_post.tres: Services, 800 coins, Town level 5, the
  watchtower model the bansho uses). The town's bansho is a post too. A guard's job is "guard" (the bansho) or
  "guard:<piece uid>"; at most EventsConfig.guards_per_post (4) at each; a new guard starts at the first post with
  room (the bansho first; "too_many_guards" when all are full), and is moved in the job picker or the post's window
  ("post_full"). A post sold or stored sends its guards back to the bansho. The guards' StaffData have no fixed job
  any more. Windows: a built post opens its Guards tab (its guards, Take off; your other guards, Work here; hire
  straight here); the bansho gains a Guards tab beside Lost & Found. Post names: "Town guard post", "Guard post 1"….
- Patrols (GuardPatrol rewritten): each guard goes round its own post (street points within its area, round the
  post, each guard starting a share of the way round), day and night; a thief inside a post's area (post_radius 16 m)
  or within guard_radius of a guard is chased; build mode shows each post's area as a golden ring on the ground.
- Thieves day and night (thief_hours 0–24).
- Cat burglar: ThiefData.roof_jumps; while running, about half the time it leaps onto a building 3–11 m away (up to
  10 m tall with its sign), runs across the roof and jumps down the far side (guards cannot grab it up there; clicks
  can; caught or out of time up there, it drops down first).
- The thief's icon is the game's marker, as the order bubble: a small bundle, half size, bouncing, the clicks left on
  its badge (none over the tanuki until found); the robbed stall shows the bell line icon at marker size. The big
  ●○ meter and ▼ are gone.
- A run clip (tools/blender/add_run_clip.py) added to the ten two-legged event characters from each one's own walk
  (legs ×2.3–2.6, arms ×1.8, elbows bent 70° pumping, lean 10°, bob ×1.7, a 30% quicker beat), written into the
  models in place (the Studio's fixes kept); MarketCharacter plays "run" at RUN_PACE (2.4) or faster.
Seen in runs on the owner's save: a post built and a guard moved there, its window, the bansho's Guards tab, the
rings in build mode, the cat burglar on three roofs in one chase, "run" while fleeing. Tests: 494 passed (guard post
tests added). The probes built one guard post on the owner's save (grid 10,18) and added coins for it.

## D1123 — Thieves while the player is away; the event characters' name plates (18 Dec 2026)
The owner: "the thief can come even when the player is not at the market; the player gets a notice and a
notification, and clicking it takes them to the market"; then "the new characters should have name tags too, and
highlighted".
- A planned thief comes wherever the player is. Away from the market it robs a stocked stall at once (thief_steal
  {away}) and waits for the player ThiefRules.AWAY_WAIT (120 s) on top of its own time; the "Thieves" notice pops up
  and stays in the bell: "A thief is stealing from <stall>! Go to the market and catch them!". Clicking it switches to
  the market; there the thief is shown running near the stall it robbed, its own time starting then (thief_arrive),
  and the camera finds it. Not reached in time, it gets away with what it took (told the same way).
- Away, the guards of the posts whose area takes in the robbed stall (ThiefRules.covering_guards, by grid cells)
  catch it by themselves after a few seconds (thief_caught {by, away}, checked against that cover): the reward card
  and "<guard> caught the <thief>!".
- Leaving the market mid-chase no longer lets the thief go: it stays on record and is shown again on return; a
  record from another session (the game closed) is still tidied with the goods back (_session_since).
- Name plates: the staff's bigger outlined plate in the events' own colours with a gold edge (ThiefRules.event_plate):
  thieves red with 盗 (hidden on the tanuki until found), guards indigo with 番 and their level, the F8 panel's
  released characters too (giants a soft purple). The thief's marker sits above its plate.
- Thief state keys written as plain strings (thief["away"]...), as every saved key is.
Seen on the owner's save (tools/smoke/d1123_away_probe.gd): an away theft at the farm with its notice, the notice
taking the player to the market, the thief there running with its time restarted and its plate. Tests: 496 passed.

## D1124 — Thieves' bags: opened by the player, claimed at guard posts (18 Dec 2026)
The owner: "when a guard catches the thief, the bag reward is claimed at the guard post; if the player catches them,
a pop-up bag: click Open, then ✕ or Esc closes it; a click outside does not close it"; then "the modals never off the
screen, the bag like the Japanese reward pack, a section in the guard post to claim the bags, and in the guards'
list the ones to hire on top, the other guards at the bottom".
- Rules: a catch makes a bag (GameState.thief_bags: id, post, kind, stolen, manual, by, at) and gives nothing yet;
  thief_bag_open {id} gives the stolen goods back, the loot and +1 item for a manual catch, exactly once. A guard's
  catch puts the bag at that guard's post; the player's at the town's post (the bansho) until opened. A post that is
  gone: its bags at the town's post (bags_at).
- The player's catch: the bag pops up (ThiefBagCard, one at a time): the reward pack's look (PackCard: coloured edge
  and glow, the glowing bundle, the Japanese celebration on Open, the money on one line, the goods as tiles with names
  three or four to a row, scrolling when many: never off the screen). Open, then ✕ or Esc; the shade takes clicks
  without closing. Closed unopened, it says where the bag waits.
- Guards' catch: "<guard> caught the <thief>! Its bag is at <post>." (the notice opens that post on its bags tab).
- Guard posts (built ones and the bansho) gain a "Thieves' bags" tab with a count: each bag, who caught it and when,
  Claim (the same card). The Guards tab: this post's guards, then the guards to hire (when there is room), then the
  other guards at the bottom.
Seen on the owner's save (tools/smoke/d1124_bag_probe.gd): the card before and after Open, a click outside ignored,
Esc closing it, a guard's bag at the bansho's tab, claimed through the card. Tests: 496 passed. The owner's save: two
bags left waiting at the bansho from the probe, and its six guards put back four at the bansho, two at Guard post 1.

## D1125 — Portraits for the event cast; guards clickable (18 Dec 2026)
The owner: "add the avatars; the guard characters clickable like the customers and helpers".
- Portraits (assets/textures/portraits/<id>.png, the Customer Book's capture tool with --portrait-cast) for e01–e08:
  the guards' staff cards and the hire rows show them. e09–e12 (Umibōzu, Ōgama, Yuki-nyūdō, Bakekujira) did not come
  out of the capture run: to look at with the giants.
- Guards: hovered like the farm's helpers (GamePlay._farm_nearest also gives the market's guards), and a click near a
  guard on the screen (ThiefEvent._click_guard, 70 px, when no thief is being chased) opens their card
  (open_helper_info, its tab "Guard"). A probe showed the general pick lost the click behind the watchtower; the
  screen-distance click was then written and parse-checked, not run: the owner was playing a new game (the probes
  load and autosave the same save), so runs stopped.

## D1126 — Phase 2 begins: the giant spirits, Daidarabotchi first (18 Dec 2026)
The owner: "continue implementing the giant spirit" (docs/requests/market-event-01.md Phase 2; Daidarabotchi first).
Data-driven (GiantData, data/events/giants/daidarabotchi.tres: clear or cloudy nights, the fallback; likes rice ★,
sweet potatoes, pumpkins, chestnuts; rewards kokorozuke, rare seeds, moss, stone, coins), the night's numbers in
EventsConfig (from Town level 8; its window starts 20:00–22:30 and lasts 1.5 game hours; calm 50 / normal 35 /
strong 15, hunger and reward ×0.7 / ×1 / ×1.4; the dusk notice at 18:00, the warning 30 game minutes before;
60 s of patience in the middle).
- Rules (GiantRules): giant_plan (seeded per night: the giants whose season, weather and sea conditions fit, by
  weight, else the fallback), giant_come (in its window, once, one at a time), giant_end {items, how} — the request's
  one batch per visit: only liked goods in season, only what the storehouse has, taken then; "full" needs the meter
  full and gives the reward (one more roll on a strong night and when favourites filled half the meter, amounts by
  strength); "rampage" (not before 30 s in) takes 5–10% of the goods of the three fullest stalls, at least one each,
  from their biggest piles, never rare goods, never the storehouse; "left" ends it with nothing more; giant_tidy ends a
  visit left from a closed game.
- In the market (GiantEvent, GiantBar): the notices (dusk: who, when, how strong, its liked goods and how many the
  player has; near: the same with a bell, it opens the storehouse); in its window with the player at the market it
  walks in from a far street toward the stalls' middle at 2× size with a purple name plate; sales pause (no customer
  picks a stall); the banner (portrait, strength, satisfaction meter) and the tray of liked goods (★ favourites): pick
  one, click the giant: the good flies to it, it catches and eats, pushed back a step (its patience starts again);
  Feed gives enough at once (favourites first); full: it eats, waves and goes, the reward in the reward pack's card
  (a grand pack on a strong night); unfed in the middle for 60 s: the loss notice; the player leaving: it goes.
- F8 panel: "Send tonight's giant now" (debug builds).
Not built yet: the temple bell and the weaknesses/defences (Phase 3), customers visibly fleeing, the camera shake,
the other five giants (data and their behaviours), the forecast (Phase 4), the collection pages. Written and
parse-checked only: the owner was playing a new game, so no game runs or tests (tests/unit/test_giants.gd waits).

## D1127 — The level-up card's Hire now opens the right staff tab (18 Dec 2026)
The owner's screenshot (Town level 5: Kaze, Hiro, Ume, Geta): "clicking Hire now should open the right section, but
it opens the guards". It opened the tab of the first one listed (Kaze, a guard). Now it opens the tab most of them
belong to (the farm helpers there; on a tie, not the guards), and the card lists the guards last. The guard's line
on the card says "day and night" (D1121), in every language.

## D1128 — The other five giants, customers fleeing, heavy steps (18 Dec 2026)
The owner: "continue the feature". Each giant is data (data/events/giants/) plus its way of moving in GiantEvent:
- Mikoshi-nyūdō (autumn, cloudy; tea leaves ★, persimmons, honey, jam): grows to 1.8× while it stands in the middle;
  clicking its feet shrinks it back and restarts its patience. Rewards omamori, ema, beeswax, kokorozuke.
- Umibōzu (rain, the sea open; sea bream ★, mackerel, sardines, turban shells, prawns): rises out of the ground as
  from the water and heads for the fullest fish stall; its loss takes from fish stalls first. Pearls, sea glass,
  glass floats, coins.
- Ōgama (spring and summer rain; honey ★, strawberries, watermelon, peaches): hops in 4 m jumps (a thump each) to the
  fullest stall and sits on its roof; fed there it stays put; its loss is from that stall only. Marimo, rare seeds,
  kokorozuke, coins.
- Yuki-nyūdō (winter snow; candles ★, daikon, cabbage, napa cabbage, charcoal): every stall it passes within 6 m is
  frozen for 180 s (giant_freeze; a 氷 sign over it): half its sales are refused until it thaws. Rare seeds, beeswax,
  yuzu, kokorozuke.
- Bakekujira (full moon only, once a season, weight 3; golden ayu ★, golden rice, jam, honey, pickles): floats 6 m
  over the town; never takes anything: unfed, it drifts away hungry. Three rolls: kokorozuke 6–12, pearls, a treasure
  box, rare seeds.
- All giants: customers in town run home when one arrives (and none buy until it goes); its steps jolt the camera a
  little (not the floating whale).
- Tests: tests/unit/test_giants.gd (each giant's loss, the freeze and thaw). Parse-checked only; not run (the owner
  playing). Portraits for Umibōzu, Ōgama, Yuki-nyūdō and Bakekujira still to capture.

## D1129 — Giant portraits; the tests run (18 Dec 2026)
Portraits for Umibōzu, Ōgama, Yuki-nyūdō and Bakekujira captured in the test copy (portrait_capture --portrait-cast;
the Customer Book pass skips them, as they are not customers) and imported by the editor: the giant banner shows them.
All 503 tests pass in the synced copy (tools/run_tests.sh), the seven giant tests among them. The copy's own extracted
textures of the event cast were at their first import's size (0) and failed test_character_textures_import_at_512;
remade in the copy and set to 512 px there (the project's files were already right). The giants are not yet seen in
the game: the owner was playing.

## D1130 — F8: send any giant, at any Town level (18 Dec 2026)
For the owner's tests: the F8 panel has a button for each of the six giants (it comes now, whatever the season,
weather or moon), and in debug builds the panel brings one below Town level 8 too (a test plan when the rules plan
none). Release builds are unchanged.

## D1131 — Phase 3: the defences against the giant spirits (18 Dec 2026)
The owner: "continue" (docs/requests/market-event-01.md Phase 3). Data-driven: DefenceData (data/events/defences/)
names the build pieces that are each defence; each giant lists the kinds it is weak to (GiantData.weaknesses:
Daidarabotchi temple and shrines, Mikoshi-nyūdō temple and lanterns, Umibōzu the rope gate, Ōgama lanterns,
Yuki-nyūdō braziers and the temple; Bakekujira none).
- Small shrine (the mini shrine, the Inari shrine): no giant enters its 6 m circle; the stalls inside are safe from a
  rampage. Temple (the old temple): an 11 m circle, and its bell. Shimenawa rope gate (new, 360 coins, Town level 8):
  a 3.5 m circle across a path. A giant reaching a circle stops at its edge and stands there (its patience runs).
- Stone lanterns (small, tall, tōrō, lantern post): slow a giant ×0.6 within 4 m; one weak to them stops 6 s (once
  each). Brazier (new, 240 coins, Town level 8): ×0.7 within 6 m, a weak giant stops 5 s; stalls in its warmth never
  freeze and frozen ones thaw.
- Watchtower (the bansho and guard posts): each warns 15 game minutes earlier (at most 60) and the giant comes in 8 m
  farther out (at most 24).
- Temple bell: a button on the giant bar while a temple stands: giant_bell, a 6 m push and a 4 s stop, its patience
  anew, 120 s cooldown; it never fills the meter; Bakekujira is never pushed.
- Defended town: on a calm night, with 3 or more defences the giant is weak to, it walks a little way in, bows and
  goes (giant_end "defended"): one reward roll at half.
- Build mode: gold rings for the circles no giant enters, blue for the guard posts' areas (were gold).
- Models: defence_brazier_a (a kagaribi: three tied legs, an iron basket, split logs, glowing flames lit at night, a
  stone ring) and defence_shimenawa_gate_a (cedar posts, a three-strand straw rope, shide papers, tassels), in
  tools/blender/real_props.py; shop pictures rendered in Blender. The Chinese font subset gained 瞭 and 篝.
Not built: the temple's bigger circle when upgraded (the old temple has one level), a bell button on the
temple itself (it is on the giant bar for now). Tests: 505 pass; the giant scenes are parse-checked, not yet seen in game.

## D1132 — Two skill points a level; a grand reward pack gives one more (18 Dec 2026)
The owner: "each level gives 2 skill points; the grand (pink) reward pack one more, said on the reward card".
GameState.skill_points() = (level − 1) × 2 + bonus_skill_points − skills learned; bonus_skill_points (saved) grows by
one with each grand pack (DailyOrders._grant_pack, the day's and the chapters' packs). The pack's reveal lists
"+1 skill point" with a star, and the pack's contents (before picking) say so too. The level card says "2 skill points
to spend!"; Your town and the refusal say two a level.

## D1133 — Challenge tips: what's missing first, Old Tetsu for fish; smaller sell targets (18 Dec 2026)
The owner: "a lot of tasks don't show the right tips: selling crabs should point to Tetsu and say to get crabs first,
and the priority too; reduce the amount to sell in the challenges, it is too much".
- A Sell challenge's guide now opens with "First: get N more <good>: <how>" when the storehouse and the shelves hold
  too few; for a fish, its buttons (Hire Old Tetsu or Old Tetsu, then fishing at the market and on the farm); for
  other goods, what must be built or planted first (Make buttons stay under Where to make more, D1008). Then the
  priority tip, moved above How to do it; for a fish it is Old Tetsu's What to catch (or hiring him).
- Targets: Sell a good about a third (220 ÷ price, 3–10, +0–2; was 600 ÷ price, 3–25, +0–4); Sell a kind and Sell
  anything half of a day's sales (sell_target × 0.5); Sell at night 10 + 2 × level (+0–8). Today's list is brought
  down once (daily_fix runs again).

## D1134 — Phase 4: the forecast; the weather changes 2–4 times a game day (18 Dec 2026)
The owner: "continue implementing these features, make it perfect".
- Weather: each game day has one seeded plan (Weather.day_plan) of 3 to 5 spells (2 to 4 changes), the first from
  midnight, each at least 2.5 game hours, the season's odds, never the same kind twice running when another can come.
  Weather.draw reads it (it used to draw a new weather each real hour, about every 2.5 game days); the temperature
  follows the game day's hour. Weather.next_change gives the next spell. Everything that reads the weather (the sky,
  customers, demand, the giants, the forecast) reads the same plan, so the forecast is always right.
- Changes crossfade over 20 s: the light's mood eases, the old rain or snow thins out (amount_ratio) while the new
  comes in. A scene's first weather is at once.
- Forecast: the clock and weather card opens a Forecast window (its Time forward and Time back tabs after it, D627):
  seven day cards, today's lit, each with morning, afternoon, evening and night (a line icon and the name: new sun,
  snow and maple icons), the temperatures, the special (×2, for three days) and the fair; today's says the weather now
  and its next change ("Clear from 03:00"); from Town level 8 the night's giant (GiantRules.plan_for, the same plan
  the night keeps): its portrait, window, strength, its liked goods with how many you have (orange when none). Days 4
  to 7 say "likely".
- The weather tips card shows once a game day for each kind of weather.
- Seen in the game (docs/screenshots/events/d1134_*.png): the forecast, Ōgama hopping in, Daidarabotchi walking in.
  Fixed from those: the giant bar's bell was drawn huge and the tray overlapped the bottom bar (now above it, the
  goods as even tiles); "normal" showed untranslated (the nights are now "Calm night", "Normal night", "Strong night");
  Feed now asks first, listing the goods and how many (the request, polish-01 #6).

## D1135 — Nothing writes the save while saving is off (18 Dec 2026)
GameState.save_game() wrote even when `saving` was off (only the timed save checked it): a place switch, a quit or a
rule's explicit save wrote a probe's (or a dry run's copy's) state over the player's save. Now save_game() does
nothing while saving is off. Found when the Phase 4 probe's test changes reached the owner's save (12 each of eight
goods per run, the day's challenge list, a giant visit): the save was backed up and the repair left for the owner.

## D1136 — Phase 5: Wanted posters and the giant spirits' pages (18 Dec 2026)
The request's Phase 5: two new tabs in Books. Wanted posters (from Town level 5): the thieves caught in all, by the
guards, got away; a poster per kind (its portrait, how many caught and its way: roof hops, hiding among customers, two
guards), a dark silhouette and "？？？" with the level it comes from until caught. Giant spirits (from Town level 8): a
page per giant (times met, fed full, pushed by the bell, turned away by the defences, rampages; its strongest night;
the three goods given most; its weaknesses). New counts recorded at a visit's end: giant_strongest_<id>,
giant_given_<id>_<good>, giant_pushed_<id>. Fixed: a rampage wasn't counted and a defended night counted as one.

## D1137 — The giants' animations and the events' sounds (18 Dec 2026)
The owner: "continue with the giant sounds and animations" (the request's Phase 5).
- New clips (tools/blender/giant_clips.py, written into the models in place, every other clip kept): Ōgama hop
  (crouch, spring, land, matched to the game's 1.2 s hop) and croak (the throat puffing); Yuki-nyūdō freeze_breath,
  flinch, bow; Mikoshi-nyūdō and Daidarabotchi bow. A tea-drinking clip for Mikoshi-nyūdō folded its sleeve badly in
  the render and is left out (it sits and eats with its own clips).
- Each giant's moves are data (GiantData: happy_actions, happy_seconds, bow_action, centre_action, stun_action,
  leave_style). In the market: it stops to catch each good thrown (then walks on); Umibōzu rises with its rise clip and
  reaches for the fish stall; Bakekujira looks down; Yuki-nyūdō stops to breathe frost on a stall and flinches from a
  brazier; the bell pushes with pushed_back; fed full, its clips in turn (Daidarabotchi and Mikoshi-nyūdō sit and eat,
  then wave or bow; Ōgama croaks and waves; Yuki-nyūdō eats and bows; Umibōzu catches and waves; Bakekujira spins and
  looks down), the goods bar gone meanwhile; it leaves its own way (walks off and fades; Umibōzu sinks; Yuki-nyūdō
  melts into a heap of snow with a puff of flakes; Bakekujira rises into the sky), and the reward pack opens after.
  A defended town: it bows. A pack without money shows no "0" coins.
- Sounds (tools/audio/generate_music.py events → assets/audio/sfx/events/, instruments and noises only, no voices):
  thief_alert (hyoshigi and a bell trill), thief_giveup (a falling shamisen slide), throw, munch, temple_bell (a bonshō);
  each giant's warn, move, happy, leave (footsteps and rumble; robe swish and rin; waves; croaks and splats; icy wind
  and snow crunch; whale song). GameSounds loads the folder by name; footsteps play soft (−11 dB). Preview:
  docs/screenshots/events/d1137_sounds_preview.m4a (local). The sound files wait for the owner's listen before commit.
- Seen in the game (the test copy, nothing saved): every giant's whole visit (tools/smoke/d1137_giant_visit.gd).

## D1138 — A satisfaction bar over the giant's head; a giant at a random time every night (18 Dec 2026)
The owner: "I don't like the feeding bar: it should have a health bar to know when it is done; the giant comes every
night at a random time".
- GiantMeter (src/features/events/giant_meter.gd): over the giant's name plate, facing the camera, a rounded bar that
  fills as it eats (red, orange, green), "Satisfied N%" over it, "Full!" at the end; it moves, grows and floats with
  the giant. The banner at the top is gone; the tray at the bottom keeps its portrait, name and strength, the liked
  goods, Feed and the bell.
- Its window now starts anywhere in the night, at random: 19:00–22:30 or, after midnight, 00:00–03:30 of the game day
  (EventsConfig.giant_early_hours), each night seeded (the forecast shows it). The dusk notice tells of a giant coming
  after midnight too. Tests: test_every_night_at_a_random_time.

## D1139 — Feeding takes longer; a time limit with three packs; giants smash buildings to repair; a better meter (18 Dec 2026)
The owner: "feeding fills too fast: make it longer; a time-out for the giant to disappear: in time the grand pink
reward, almost the blue, not the yellow; the giant comes to the market and destroys shops and buildings, which the
player repairs to work again; make the feeding bar look more professional".
- Slower: every giant 3.75× as hungry (Daidarabotchi 24 → 90), favourites ×2 (was ×3), and each good caught is eaten
  in its time (0.7 s each, giant_eat_seconds): the meter fills as it chews, Feed included.
- Its time: 150 s (calm ×1.2, strong ×0.85; game.giant.until); it walks in from the edge in about 35 s whatever the
  distance (giant_walk_in). Full in time: the grand (pink) pack. Time up at 60% or more (giant_almost): it waves and
  goes, the fine (blue) pack. Less: the normal (yellow) pack, the old capped loss of shelf goods, and a last smash.
  Packs: coins (300 + 30 × level) × 1/2/3 and kokorozuke 0/10/25/60, by strength; the giant's own gifts, rolls by the
  pack (giant_end "timeout" replaces "rampage", which stays as its old name). No skill point or land deed in a giant's
  pack (those stay the day's grand pack's).
- Smashing: a giant under half full smashes a building it walks into (4.5 m), up to 1 / 2 / 3 a night (calm, normal,
  strong); at its time-up, the nearest within 9 m (giant_smash). Never one in a shrine's or temple's circle, never
  Bakekujira. A smashed building (game.damaged) sells nothing (the sell rule refuses, customers don't choose it, its
  line gives up and goes) and a smashed home houses no one. It leans and sinks, planks strewn round it, dust rising, a
  red sign with a saw over it; clicking it opens its repair (150 coins, 3 planks, 2 nails a level; giant_repair):
  it stands again.
- The meter (GiantMeter, a SubViewport panel on a sprite): the giant's name, a coloured strength chip, a countdown
  (red under 20 s), a rounded glossy bar red → amber → green with its percent, a blue mark at 60% (the fine pack) and a
  pink one at the end (the grand pack); it replaces the giant's name plate and goes when the visit ends.
- Seen in the owner's town with saving off (tools/smoke/d1139_timeout_smash.gd): a strong-night giant half fed smashed
  three buildings, the yellow pack, the wrecks and the repair card.

## D1140 — No push back when a good is thrown (18 Dec 2026)
The owner: "no push back when throwing stuff at the giant". It catches and eats where it stands; only the temple bell
pushes it.

## D1141 — The request's last items: debug tools, the "none yet" warning, the checks (18 Dec 2026)
- F8 (debug builds): the night's strength to send a giant at (tonight's, calm, normal, strong), "Skip to tonight's
  window" (tonight's plan comes now, as the game makes it), "+ its liked goods" (giant_debug_items: 20 of each, debug
  only), "Its time is up now" (giant_debug_time_up). Each thief type and giant was already there.
- The dusk and 30-minute warnings, when the player has none of its liked goods, say so and how to get its favourite
  ("You have none yet: Rice, plant it at the farm…").
- Checks: 512 tests; tools/smoke_play.sh on the synced copy: no errors (market median 6.1 ms, p99 16.5 ms; forest
  8.7 / 15.3 ms). FPS in the owner's town (tools/smoke/d1141_fps.gd, saving off): 20 s without events, median
  16.7 ms (60 fps, the frame cap), p99 16.7 ms; with a giant visiting and a thief running, the same (median 16.7 ms,
  p99 16.7 ms). Docs: economy.md, game-flow-v5.md, world.md, seasons.md updated.

## D1142 — The bell on the temple itself (18 Dec 2026)
The request: "the temple bell: a button on the temple". While a giant visits, clicking a temple that has a bell (the
old temple) rings it, as the tray's bell does (same request, cooldown and push); otherwise the temple opens as before.
Seen in the owner's town with saving off (tools/smoke/d1142_temple_bell.gd): the click rang the bell, no window opened.

## D1143 — Release a giant from Settings › Developer (18 Dec 2026)
The owner: "add an option in dev mode to release the giant to test". In the game menu, Settings › Developer (debug
builds) now starts with "Giant spirits: release one now at the market": a strength choice (tonight's, calm, normal,
strong), a button for tonight's giant and for each of the six, "+ its liked goods" and "Its time is up now". A giant
button closes the menu, goes to the market and the giant comes at once (any Town level, any season or weather). The
F8 panel and this section share EventTest.release_giant. Seen in the owner's town with saving off
(tools/smoke/d1143_dev_giant.gd): Ōgama released from Settings came to the market.

## D1144 — The feeding tray: one slim, orderly strip (18 Dec 2026)
The owner's screenshot: "this bar needs fixing: minimal and more orderly". GiantBar is now one slim strip at the
bottom: a round portrait (a thin gold ring), the giant's name over the night's strength, a hairline divider, the liked
goods as even 60 px square tiles (the picture in the middle, the count in a corner badge, red at 0, a gold star on
favourites, the picked one outlined in gold, empty ones faded), a divider, Feed and an icon-only bell (its wait when
resting), all the tiles' height. The "Pick, then click the giant" line sits small over the strip.

## D1145 — Feed without a confirmation (18 Dec 2026)
The owner: "no need for the confirmation modal". Feed gives what fills the meter at once (favourites first); the
tiles' counts show what was given. (The request's polish-01 #6 confirmation is dropped for this button.)
