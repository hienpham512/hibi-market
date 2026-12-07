# Phase C — world objects built by Claude Code (owner's request 7 Dec, D55, D63)

Branch `feature/phase-c-objects`.

## Batch 1 (checkpoint C1): the MVP market
- **Objects** (`tools/blender/world_objects.py`, all to `assets/models/world/`):
  `store_vegetable_lv1-4`, `store_sweets_lv1-4`, `store_tea_lv1-4` (lv1 cart, lv2 stall, lv3 one-storey shop,
  lv4 two-storey machiya), `hero_market_gate`, `river_railing_a`, `bench_wood_a`, `bench_felt_a`, `prop_andon_a`.
  Shared parts: posts with a lean, paper lanterns (lit at night), wheels, baskets and crates of produce, red-felt
  benches, parasols, a brazier with kettle or grill, tiled / board / straw roofs, a tiled pent roof, plaster upper
  floors, lattice and paper doors, balconies. New cards: `noren_green`, `noren_pink`, `sign_vegetable`, `sign_tea`
  (pictures, no writing).
  Triangles: lv1 2.4–2.8k, lv2 3.5–6.3k, lv3 6.8–10.5k, lv4 10.5–14.5k (vegetable lv4 is over the 12k budget:
  its many produce heaps), gate 6.3k, small props 0.2–0.5k.
- **Market base** (`src/features/market/market_base.tscn`, the main scene now; Play opens it): the river street
  from `data/market/market_base.tres`, demo visitors, the menu (store levels preview, time of day, Customer Book,
  the character viewer and the cast test; H hides it). Keys: wheel zoom, Q/E or right-drag turn, WASD pan, 1 2 3
  morning / golden hour / night, [ ] hour, P fast time, B the Book. The cast test's M comes back to the market.
- **Shots**: `docs/screenshots/market/` (street, each store close, all four levels, gate, corners, golden hour,
  night, the menu), `docs/screenshots/market_sheet.jpg`. Re-take with `tools/capture_market.sh`.
- **Tests**: `tests/unit/test_market.gd` (objects built, layout, four levels, buy spots, visitors by day / night).

## Honest gaps
- No reference images yet in `art_source/env/<id>/ref/` (request item 5): the objects follow object-prompts.md and
  the look-dev stall's Edo references; real references (public-domain prints of machiya, chaya, daihachi carts)
  still need collecting. Not downloaded without the owner's say.
- Not compared object by object beside 2–3 characters in a lineup yet (they are seen with the visitors in the
  street shots).
- Only 8 lantern lights (DayLighting's cap); the other lanterns glow without casting light.
- Visitors walk straight lines between street points (no navigation mesh); sitting uses the shared sit pose on the
  bench without a height check.
- Next: C2 (the MVP farm set), then nature and water.

## Batch 2 (checkpoint C2): the MVP farm and the place switch (D64)
- **Objects**: `farm_farmhouse` (5.5k tris), `farm_kura_storehouse` (4.5k), `farm_water_wheel` (3.4k; the wheel
  under a "WaterWheel" node the game turns), `farm_well`, `farm_signpost`, `farm_paddy_a`, `farm_terrace_wall_a`,
  `farm_debris_a`, `ws_sweets_kitchen_lv1-3`, `ws_tea_roaster_lv1-3`, `ws_tofu_press_lv1-3` (2.0–5.6k).
- **Farm base** (`src/features/farm/farm_base.tscn`, `data/farm/farm_base.tres` from
  `tools/data/farm_base_layout.py`): top terrace (farmhouse, well, kura, a bench and stone lantern by the yard),
  six fields, two paddies, the stream with bank stones and the turning water wheel, the three workshops on the
  lower terrace, the signpost by the lower path; FarmLife (the six farm hands on their rounds, the watering-can
  helper, the farm cat and dog). Its menu previews the workshops' levels.
- **The game base** (`src/features/places/places.tscn`, the main scene): both places, the 畑 / 市 plaques,
  Tab / F1 / F2, the noren curtain. Shared code: PlaceBase, PlaceLayout, BuildingSlot, PlacePiece, PlaceMenu.
- **Shots**: `docs/screenshots/places/` and `places_sheet.jpg` (`tools/capture_places.sh`); the market's again in
  `docs/screenshots/market/`.
- **Tests**: `tests/unit/test_farm.gd` (objects, the MVP farm layout, the farm hands' rounds, the switch).

## Honest gaps (batch 2)
- The farm is flat: the terraces are low walls, not steps up a hill (world.md 4.1); the stream is a flat blue
  ribbon (no banks cut into the ground, no flow); the water wheel turns but no water falls from the channel.
- The farm hands' "work" uses each one's shared work pose; Kazu "looks" at the trees (no orchard yet).
- No badges, welcome-back card or saved views on the switch yet (Milestone 2 with the game systems).
- The farm cat and dog walk the yard's few points; they don't sleep at night.


## Batch 3 (checkpoint C3): nature and water
- **Objects**: `tree_sakura_a`, `tree_pine_a`, `nature_bamboo_a`, `nature_tea_row_a`, `nature_rocks_a`,
  `boat_rowboat_a`, `boat_lantern_a`, `water_floating_lantern_a`, `water_mooring_post_a` (0.2–1.9k tris). New
  cards: `sakura_a/b`, `pine_a`, `bamboo_a`, `tea_a` (the leaf painter with a palette).
- **Placed**: at the market a sakura by the gate, a pine at the east end, bamboo behind the stores, rocks, a
  rowboat moored at the river steps with its post; RiverLife: twelve floating lanterns drifting downstream from
  golden hour through the night and a spirit lantern boat gliding along at night. At the farm a bamboo grove along
  the top, a sakura by the farmhouse, a pine, three tea rows on the terrace east of the stream, rocks.
- **Shots**: `docs/screenshots/nature_water_sheet.jpg`, and the market / places folders again.

## Honest gaps (batch 3)
- Not built yet from the C3 list: maple, persimmon and yuzu trees, hydrangea, mossy stones, the ferry, merchant
  boat and yakatabune, lotus, the net rack, the pier end (they are not in the MVP; next batches).
- Floating lanterns and the boat glow but cast no light (the 8-light cap); the boat has no wake.

## Batch 4: the big world and the market town (D65, D66)
- **World** (`src/world/terrain/`): WorldTerrain (land and water beds from data), WorldForest, WorldBackdrop (far
  ranges, a volcano), depth fog, water to the horizon; the farm's cliff and waterfall (`src/world/water/waterfall.*`).
- **Objects**: 22 water, port and landmark objects (`world_objects.py` C4: bridges, pier, boardwalk, tea house on
  stilts, islet shrine, water torii, quay, warehouse, lighthouse, ferry, merchant boat, yakatabune, fishing boat,
  sengoku ship, beach stall and props, pagoda, torii path, bell tower); 49 town objects (`town_objects.py`:
  townhouses, restaurants and shops lv1-lv3, inn, bathhouse, rest pavilion, well, notice board, fire tower, stone
  bridge, lantern post, temple hall and gate, shrine hall, lanterns, komainu, town hall, small temple, Inari
  shrine); 36 stalls (`stall_levels.py`: yakitori, takoyaki, sushi, oden, taiyaki, sake, goldfish, masks, flowers,
  pottery, fans and kites, fortune, lv1-lv3). Contact sheets: `docs/screenshots/world_objects_c4.jpg`,
  `town_objects.jpg`, `stall_levels.jpg`.
- **The town**: `docs/screenshots/town/` and `town_sheet.jpg` (`tools/capture_market.sh`).
- **Life**: TownFolk crowd, WaterLife boats (canal ring, lake, sea), visitors routed along the streets, the
  upgrade light moment. Camera: left-drag, trackpad pan and pinch, a panorama when zoomed out, kept above the land.

## Honest gaps (batch 4)
- Over budget: town hall 20.9k, inn 19.9k, temple hall 15.6k triangles; several lv3 shops 10-14k (lantern rows).
- Deep roofs hide some fronts from the high camera; lv3 shops of five stall types share one body shape.
- The crowd walks straight lines between network points (no avoidance: people pass through each other).
- Only 8 lanterns cast real light; the rest glow. Steam/smoke are painted cards or blobs, not VFX.
- No reference images collected for the objects (not downloaded without the owner's say).
