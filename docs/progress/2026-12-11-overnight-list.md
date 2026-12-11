# Progress: the owner's overnight list (10–11 Dec 2026)

Brief: `docs/requests/2026-12-10-owner-overnight-list.md`. Branch `feature/d247-overnight` (from main). Nothing
pushed or merged. Decisions D247–D261 in `docs/decisions.md`.

## Done, by the list's priority order

| # | Item(s) | Decision | Picture (`docs/screenshots/overnight/`, local) |
| --- | --- | --- | --- |
| 1 | Floating words removed (icon pops, a mouse tooltip) | D247 | `hud_market.jpg` |
| 1 | NPC name plates fit their text in every language | D248 | (test: `test_plates_fit_long_names`) |
| 1 | HUD: one top-left strip, bell / Hide UI / Settings top right, one row of line icons; Hide UI (H) | D249 | `hud_market.jpg`, `hud_hidden.jpg`, `hud_farm.jpg` |
| 2 | Kitsunebi → 心付け kokorozuke tips; coins for every sale | D250 | `notifications.jpg` |
| 2 | Notifications (stack, bell list, settings, Do-not-disturb, background alert) | D251 | `notifications.jpg` |
| 3 | Grass to the walls, walkers off water, natural tree bases, land boards outside fences, plots/paddies anywhere, free 15° turns | D252 | `farm_ground.jpg`, `farm_land.jpg` |
| 4 | Food stalls cook dishes (Cook tab); grill / sushi bench / noodle stall gone; new ingredients; 4 new stalls | D253 | `stall_recipes.jpg` |
| 5 | Rare customers' long orders; rare seeds and trees; 10 seasonal crops + 5 rare crops in 3D | D254 | `seasonal.jpg` |
| 6 | Lake lamps; new resident card; home info | D255 | `market_night.jpg`, `home_card.jpg` |
| 6 | A card and story for every NPC (62 chapters) | D256 | `npc_card.jpg` |
| 7 | Land office (Ishida, painted map, rent by the day) | D257 | `land_office.jpg` |
| 7 | Guard post + glowing lost items; pharmacy herbal requests; fishermen | D258 | `lost_item.jpg` (pharmacy window) |
| 8 | Cargo and trader ships on a schedule with notifications; bigger boat stall | D259 | `ships.jpg` |
| 9 | Farmhouse interior with five rooms and 13 furniture pieces; ponds; farm land areas | D260 | `farmhouse.jpg` |
| 10 | Achievements book (60, 7 pages); town news; seasonal festivals; 2 decoration sets | D261 | `achievements.jpg`, `news.jpg` |

## How to test
- `tools/run_tests.sh`: 268 pass; the one failure is the known `test_placeholders_within_budget`.
- `tools/smoke_play.sh`: no errors; median frame 10 ms. Slow frames (>40 ms) swing 5–28 between identical runs on
  this Mac (background load); a run with features switched off was the worst, so no regression is visible.
- `tools/overnight_shots.sh [names]`: the pictures above (a new test game, each scene set up).
- In the game: tap the farmhouse; tap the 売地 board by the field; tap any customer; tap the guard post or the
  pharmacy; open a food stall's Cook tab; More → Achievements / Town news; the bell; press H.

## Tools added
- `tools/overnight_shots.sh` + `tools/smoke/overnight_shots.gd` (pictures per item).
- `tools/blender/furniture.py`; new functions in `item_icons.py`, `crop_plants.py`, `world_objects.py`
  (`boat_stall_big`, `cargo_ship`, `trader_ship`); `tools/data/story_pages.py`; generator edits in
  `economy_data.py`, `town_buildings.py`, `build_pieces.py`, `customers_from_doc.py`, `attraction.py`.

## Not done / first passes (honest)
- **Art first passes for the owner's eye:** the farmhouse rooms are plain boxes (no Hibi Town textures yet); the four
  new stalls reuse existing stall models with their own signboard; the land office is still the notice board with
  Ishida beside it; the guard post is the fire-watchtower model alone; fishermen reuse the generic townsman.
- Crop growth and fruit art for the 15 new crops is procedural (their base crop recoloured for the rare ones).
- OS notifications: Godot has no desktop notification API; "background alerts" bounce the Dock icon instead.
- The tea house's brewed tea / matcha-with-wagashi as stall recipes, and the oden / kakigōri stalls being season-only,
  were left out (oden and kakigōri sell all year; their season makes them wanted).
- Balance numbers are first guesses everywhere (listed in HANDOFF).
- The graphify graph was not rebuilt (it would cost ~570k tokens); run `/graphify` when wanted.
