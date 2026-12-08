# The noodle stall and the smokehouse (8 Dec): D101

Branch `feature/v3-noodles-smokehouse` (from `feature/v3-catch-hearts`). Nothing merged or pushed.

## Done
- **The noodle stall:** level 7, 600 coins, sign 麺. Udon, tsukimi udon, kitsune udon, kabocha hōtō.
- **The smokehouse:** level 9, 800 coins, sign 燻. Iburigakko, smoked eggs, smoked ayu, smoked carp.
- **Models:** `ws_noodle_stall_lv1-3` (a steaming pot, a board with dough and cut noodles, bowls, a drying rack from
  level 2) and `ws_smokehouse_lv1-3` (a dark smoke hut with smoke, a fire pit, fish and daikon on a rack).
- Full-art and line icons for the 8 dishes; staff jobs; all new words in 9 languages.
- `tools/capture_icons.sh <names>` renders only the named pictures.

## How to see it
`--farm-v2-demo=<dir> --new-game` takes v07i–v07l: both buildings from the south and the north, and each one's recipes.

## Tests
220 pass. The one failure is the old `test_placeholders_within_budget` on the owner's models.
New: `test_farm_v2.gd :: test_noodle_stall_and_smokehouse`. `test_farm.gd` lists the two buildings, counts 11
workshop spots, and checks each building's own front.

## Notes
- The full icon render stalled halfway while the game ran from the editor (probably macOS slowing a window in the
  background). Rendering only the new icons worked.
- From the default (south) corner you see the two buildings' backs. Turn the camera once to see their fronts.

## Still not built
The fishing boat and seaweed lines. Staff friendship stories still wait for the owner's go-ahead on the writing.
