# The cozy world pass and the v4 tutorial (8–9 Dec): D106

Branch `feature/v4-cozy-world` (from `feature/v4-market-report`). Nothing merged or pushed.

## Done
- **Crops in three stages,** each crop its own art (and rice in the paddies).
- **Open roofs** when the camera is close (shops, stalls, workshops, homes; landmarks keep theirs).
- **Stalls show their stock** level with the goods modelled on them.
- **A cute purchase:** a hop, a smile, a note, a paper bag. A worried face when someone walks away.
- **Pop-ups** stay open after an action and close only when nothing is left to do there.
- **Farm countryside props:** a scarecrow, a rice-drying rack, a roadside shrine, firewood, cosmos.
- **Lantern strings** over the market's streets while it is open, glowing at night.
- **The v4 tutorial,** from the farm through the market and back.

## How to see it
- `--cozy-demo=<dir> --new-game` (`CozyDemo`) takes the pictures in `docs/screenshots/cozy_world/`:
  - every crop at each stage;
  - the paddies;
  - the workshops;
  - the props;
  - the market close up (roofs open), far (roofs on), and at night with the lantern strings.
- `--tutorial-demo=<dir> --new-game` (`TutorialDemo`) takes a picture of each step in
  `docs/screenshots/tutorial_v4/`.

## Tests
229 pass. The one failure is the old `test_placeholders_within_budget` on the owner's models.

## Not done / next
- Interiors for the town's civic buildings (they keep their roofs).
- Restaurant seats.
- The customer preview before opening.
- Build mode pausing nearby customers.
- A full hand-painted repaint of the models (textures, more detail per building). That is the next big art step, and
  worth agreeing a direction with the owner first, with a reference sheet.
