# D461 — Loading screen, Continue without the pause (13 Dec 2026)

Branch: `feature/loading-screen` (not merged, not pushed).

## What changed
- `src/ui/loading/loading_screen.gd` — new: the loading screen (view only).
- `src/features/places/boot_loader.gd` — new: reads the start's files on threads; writes the list for the next start.
- `src/features/places/places.gd` — `_ready` builds in steps behind the loading screen; the farm is built there, not on
  Continue; `loaded` flag; input waits for it; waits for the list and mesh-cache writes on exit.
- `src/world/mesh_merge.gd` — joined meshes kept on disk (user://mesh_cache/).
- `project.godot` — boot splash night-indigo, no logo.
- `data/boot/load_list.txt` — the first start's list (copied from the owner's user://load_list.txt).
- `locale/*.po` — 11 new texts in 9 languages (machine translations, need review like the rest).
- `tools/smoke/*.gd` — every probe waits for `loaded`; new `continue_probe.gd` (start and Continue timings) and
  `loading_shot.gd` (pictures of the loading screen into docs/screenshots/).
- `tests/unit/test_boot_loader.gd` — new (4 tests).

## How to test
1. Open the game: the loading screen shows at once (lanterns light up, tips change), then fades onto the title.
2. Continue: play starts at once (no pause).
3. Second start is faster than the first (the mesh cache).
4. `tools/run_tests.sh` (415 pass), `tools/smoke_play.sh` (no errors).
5. Timings: copy the save to perf_saves/, in the copy:
   `Godot --path . --resolution 1600x900 -s tools/smoke/continue_probe.gd`.

## Measured (owner's save copy, Mac)
| | before | now |
| --- | --- | --- |
| Continue | 12-17 s frozen | 0.8 ms |
| Start, first run | ~14 s splash + Continue | 24 s on the loading screen |
| Start, later runs | same | 17.4 s on the loading screen |

## Not done
- The build steps are still single long frames (the lanterns pause during each, then catch up).
- Farm `_apply_game` ~3 s, the farm's first frame ~4 s, market buildings ~4.7 s: the next things to make faster.

## D462 — the screen keeps moving (same branch)
- `src/world/build_budget.gd` — new: time slices for building while loading.
- Builders made pausable: lookdev.gd, place_base.gd, market_base.gd, farm_base.gd, forest_base.gd, mountain_base.gd,
  market_world.gd, world_terrain.gd, world_forest.gd, river_banks.gd, farm_life.gd.
- `loading_screen.gd` — wave band drawn once; the bar creeps during long steps.
- `tools/smoke/loading_hitches.gd` — new: every frame over 50 ms during the start.
- Result (owner's save copy): 304 frames drawn while loading, worst 0.39 s, start 15.0 s, Continue 1 ms.
