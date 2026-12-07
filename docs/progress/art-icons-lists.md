# Full-art icons, lists as windows, softer trees, signboards (D87, D88)

Branch `feature/art-icons-lists` (from `feature/v3-phase4-farm-store`).

- Icons: Icons.best / is_line; every caller prefers the full art.
- CatalogWindow (`src/ui/game/catalog_window.gd`): the farm store and the storehouse; the bubble wraps at 4.
- Shop: the farm store at the farm, build mode's decorations at the market.
- Trees: `tools/blender/soft_trees.py` (9 trees). Lineup: `--tree-lineup=<dir>`.
- Signboards: `src/world/emblem/building_emblem.gd`, `emblem` in TownBuildingData (tools/data/town_buildings.py).
  Lineup: `--emblem-lineup=<dir>`.
- Screenshots: docs/screenshots/art/.
