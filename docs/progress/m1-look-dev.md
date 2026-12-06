# Milestone 1 — Look-dev (first pass)

Branch: `feature/m1-look-dev` (from `feature/m0-project-init`, not yet on `main`). Started 2026-12-06.
Roadmap: docs/mvp-roadmap.md, "Milestone 1". Decisions D12–D19 in docs/decisions.md.

## Done
- **Models** (Blender script, `tools/blender/lookdev_models.py` → `assets/models/`):
  `stall_sweets_lv1` (plank counter, posts, round-tile gable roof, indigo noren, red paper lantern,
  mochi and dango trays, jars, crates, sack, stool, potted plant), `field_plot_a` (raised bed, plank
  edges, four ridges of daikon, watering can, hoe), `tree_keyaki_a` (trunk, branches, ~110 leaf
  cards), `prop_toro_a` (stone lantern with glowing paper windows).
- **Painted cards** (`tools/paint/paint_cards.py`): three leaf clusters, daikon, noren, grass tuft.
- **Toon look**: toon shader (Hibi Town's ramp, coloured shadows, painted noise, grain, rim), outline
  shells with screen-space width, ground shader (grass patches, sandy plaza), shader grass (6,500
  tufts), painted sky (gradient, drifting clouds, sun glow, stars), billboard character shader.
- **Lighting**: `LightingPreset` + 7 presets, `DayLighting` (sun/moon, ambient, fog, grading, sky,
  lantern lights, night glow, character tint), sun follows the camera corner (D17).
- **Camera**: `MarketCamera` (zoom, 4-corner turns, pan, bounds, easing; wheel, Q/E, right-drag,
  middle-drag, WASD/arrows).
- **Scene**: `src/features/lookdev/lookdev.tscn` with preview keys ([ ] hour, P fast day, 0 live).
- **Captures**: `tools/capture_lookdev.sh` → `docs/screenshots/lookdev/` (15 shots, contact sheet)
  and `compare_hibi_town.jpg` (side by side with Hibi Town's way-A art).

## How to test
1. `tools/run_tests.sh` → `93 passed, 0 failed`.
2. Open `src/features/lookdev/lookdev.tscn` in Godot and press F6. Scroll to zoom, Q/E to turn,
   WASD to pan, P for a fast day, [ and ] to scrub the hour.
3. `tools/capture_lookdev.sh` re-renders the shots (opens a window for a moment).

## Verified
- 93 unit tests pass (camera, presets, materials on the real models, lanterns on/off, sun follow).
- Screenshots checked by eye at every period, all 4 corners, closest and farthest zoom.

## Honest gaps (for the owner's look-dev review)
- **Not yet as light and clean as Hibi Town** (see `compare_hibi_town.jpg`): our wood is darker and
  noisier, shadows heavier, shapes less round and chunky, outlines thinner. Tuning, not rework.
- Corner 1: the tree hides the stall (needs see-through or fade for things between camera and target).
- The field from corner 3: crossed daikon cards and their shadows read as dark streaks.
- Night: the sandy plaza turns flat grey under the moon; dawn reads a bit grey.
- Characters are placeholders borrowed from Hibi Town (D19); no animation yet (Milestone 3).
- The ōmagatoki *moment* (scripted 20–30 s transition) is Milestone 3; here it is a lighting preset
  plus the villager/spirit swap.
- Not run on the Windows PC yet (performance target: 60 fps on a GTX 1060).

## Tuning round 1 (2026-12-06)
Done (D20): lighter palette, tree no longer hides the stall, no crop-card streaks, bluer night,
pastel dawn, tree shot reframed. 95 tests pass; shots re-rendered.
Still open: a few tree leaf cards read as streaks when seen edge-on; characters look flat
(unshaded placeholder sprites, no animation); not yet run on Windows.
