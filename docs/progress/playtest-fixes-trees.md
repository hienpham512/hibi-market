# The owner's playtest notes and the trees (8 Dec): D95, D96

Branch `feature/playtest-fixes-trees` (from `feature/v3-dishes-from-the-catch`). Nothing merged or pushed.

## Done
- **Goal guide:** click a goal on the HUD to open the goals window (tabs per goal, the steps, Go there, Claim).
  `src/features/economy/goal_guide.gd`, `GamePlay.open_goal_guide`.
- **Buildings without the tiles:** placed anywhere; a free dirt path is laid to the road (D96).
  `MarketGrid.route_to_road`, `MarketRules._lay_path`; the path shows while placing.
- **More to start:** 1000 coins, more seeds; the storehouse holds 1000.
- **Ready markers at any zoom** (the farm's crops, goods made, fruit).
- **Trees:** all 11 redrawn after the owner's painted reference (D95).
- Translations: all new strings in 9 languages.

## How to see it
- `--playtest-fixes-demo=<dir> --new-game` takes p01–p07 (start, goal guide, ready markers zoomed out, placing away
  from the paths, the storehouse).
- `--tree-lineup=<dir> --new-game` takes the trees in the market's light.

## Tests
213 pass. The one failure is the old `test_placeholders_within_budget` (the owner's customer and kitsune models).
New: `test_placed_freely_a_path_is_laid`.

## Not done / notes
- **Laid paths are hard to see in build mode:** the dirt tile is pale, and the grid tint covers it.
- **The far forests keep their simple trees** (thousands of them, drawn in bulk).
- **Tree pictures in the build catalogue aren't recaptured yet:** catalog_sakura, catalog_pine, catalog_keyaki.
