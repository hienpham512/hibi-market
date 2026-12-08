# The timing catch and photo mode (8 Dec): D100

Branch `feature/v3-catch-hearts` (from `feature/v3-traps-sushi`). Nothing merged or pushed.

## Done
- **The timing catch:** `FishingCatch` UI and the `timing` field of the `fish` request (perfect, good, miss).
- **Photo mode:** `PhotoMode`, a Photo button and the P key, day/dusk/night light, PNGs saved to `user://photos`
  (`~/Library/Application Support/HIBI Market/photos` on the Mac).
- A camera line icon; all new words in 9 languages.

## How to see it
`--farm-v2-demo=<dir> --new-game` also takes v14 (the catch bar) and v15 (photo mode at dusk). It saves its own photo
into the demo folder, never the player's.

## Tests
219 pass. The one failure is the old `test_placeholders_within_budget`.
New: `test_farm_v2.gd :: test_the_timing_catch`.

## Waiting for the owner
- **Staff friendship hearts and stories:** these need writing that the owner should approve first.

## Still not built
The noodle bench, the smokehouse, the fishing boat and seaweed lines.
