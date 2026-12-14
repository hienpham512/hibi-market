# Walk mode (D578) — progress

Branch: `feature/walk-mode`.

## Done
- WalkMode: Walk button in the Toolkit and the V key; the hero appears where the camera looks; third-person camera
  behind; WASD (relative to the view), Shift to run, right mouse to turn the view, wheel to zoom; V or Esc to stop.
- Walks on ground, bridges and piers; not into deep water or through buildings and stalls (slides along them).
- Ends on switching places or opening build mode.
- The hero is Hana (D579); her own character hides while you walk as her.
- E uses what is in front of her (as a click there); the camera comes in front of whatever is between it and her.
- Translations for the new texts; tests 444 passed; smoke play clean; probe `tools/smoke/walk_probe.gd` (walked 3.9 m).

## How to test
Load a game, open the Toolkit, press Walk (or press V). Walk with WASD, run with Shift, hold the right mouse button to
turn the view, scroll to zoom. Press V or Esc to go back.

## Not done yet
- E reaches what is straight in front of her: no highlight yet of what E would use.
- Not seen with a real keyboard and mouse yet, only through the probe.
