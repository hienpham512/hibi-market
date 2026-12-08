# Fish traps and the sushi bench (8 Dec): D99

Branch `feature/v3-traps-sushi` (from `feature/v3-books-workshops`). Nothing merged or pushed.

## Done
- **Fish traps:** an item, setting and emptying rules, a marker over the spot, the trap model on the pier, and a store
  note.
- **The sushi bench:** models, building site, four dishes with art and line icons, a staff job, its sign.
- All new words in 9 languages.

## How to see it
`--farm-v2-demo=<dir> --new-game` also takes v07f–v07h (a trap set, the trap full, the sushi bench).

## Tests
218 pass. The one failure is the old `test_placeholders_within_budget`.
New: `test_farm_v2.gd :: test_fish_traps_and_sushi`.

## Still not built
The noodle bench and the smokehouse; the fishing boat and seaweed lines; staff hearts and stories; photo mode; a
timing catch for fishing.
