# Walk mode (D578) — progress

Branch: `feature/walk-mode`.

## Done
- WalkMode: Walk button in the Toolkit and the V key; the hero appears where the camera looks; third-person camera
  behind; WASD (relative to the view), Shift to run, right mouse to turn the view, wheel to zoom; V or Esc to stop.
- Walks on ground, bridges and piers; not into deep water or through buildings and stalls (slides along them).
- Ends on switching places or opening build mode.
- Hero data `data/player/hero.tres` with a stand-in model (Ren); the hero's Tripo prompt in `docs/cast.md` (p00_hero).
- Translations for the new texts; tests 444 passed; smoke play clean; probe `tools/smoke/walk_probe.gd` (walked 3.9 m).

## How to test
Load a game, open the Toolkit, press Walk (or press V). Walk with WASD, run with Shift, hold the right mouse button to
turn the view, scroll to zoom. Press V or Esc to go back.

## Not done yet
- The hero's own model (generate p00_hero in Tripo from docs/cast.md, set it up like the cast, point hero.tres at it).
- The camera does not yet move in front of things between it and the hero (a parasol can hide them).
- No interactions while walking (planned next: using fields, stalls and people from the walking view).
- Not seen with a real keyboard and mouse yet, only through the probe.
