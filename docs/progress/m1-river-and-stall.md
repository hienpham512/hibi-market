# Milestone 1 — the river embankment and the stall rebuilt (asset-pipeline Part B)

Branch `feature/m1-look-dev`. Requested by the owner on 2026-12-06 after the D23/D24 docs. Decisions D25–D29.

## Done
- **Stall rebuilt from references** (`art_source/env/stall_sweets/ref/`, credited): two cabinet towers (slatted
  lower panels; a checkered paper window on the left; open shelves with jars, a basket and lacquer boxes on the
  right), a counter of mochi and dango with stacked jubako, the noren, a gabled board roof with deep eaves, battens
  and a ridge board, a paper sign lantern (glows at night) and the red paper lantern, a red-felt bench under a red
  parasol, crates and a sack. Hibi Town's detail-kit helpers ported into `market_kit.py`. 4,928 triangles without
  outline shells (was 43k).
- **River stretch** in the look-dev: stone embankment modules (battered ishigaki wall, coping stones, the river
  street's paving, a wooden railing, stone steps down to the water in front of the stall with a mooring post), a
  grassy far bank with rocks and reeds, a riverbed trough, two stone lanterns along the railing.
- **Water shader** with painted depth bands, shore foam from the depth buffer (walls, steps, rocks all get it),
  flow streaks, light-coloured glints, the sky's horizon colour, its own fill light (deep indigo at night with warm
  lantern pools on the street).
- **Fixes found on the way:** outline shells no longer cast shadows (D27); the stone lantern trimmed from 2.2k to
  404 triangles; the look-dev's no-grass rectangle followed the tree's old place; the riverbed's triangles faced
  down (a test caught it); roof boards were all stacked in the middle of the roof (the "pale stripe"; my bug in
  `board_roof`, found by listing object positions).
- **Tests:** 99 pass (river built, riverbed deepest in the middle, water data, model budgets, 6 lantern lights).
- **Shots:** `docs/screenshots/lookdev/` — 01–15 as before (now with the river in view), 16–21 the river
  (afternoon, golden hour, ōmagatoki, night, the steps close up, corner 2).

- **Outlines in each object's own darker tone** (D30, the owner's request): before/after in the shots; 30 % value
  chosen over 42 % (lost on light wood).

- **Round 2:** the hour tints the water (D31: golden at golden hour, rose at ōmagatoki), lantern light streaks on
  the water at night (D32), two willows leaning over the river (D33), captures fixed after nine stale shots (D34;
  the shots shown before this fix may have included repeated frames). New shots 22 (willow, golden hour) and 23
  (river at night, close).

## Honest gaps
- Golden-hour water now reads warm and golden but still a little flat; ōmagatoki is a rose wash.
- Lantern reflections show only for lanterns near the bank and only from the default side of the river.
- Embankment modules repeat every 8 m with the same stones (seeded); fine at this length, visible on a long river.
- The stall's checkered window faces the front-left and is half hidden from the default camera by the lantern.
- The far bank's grass slope is a flat toon green, a touch off the ground shader's painted grass.
- Not checked on the Windows PC.

## Housekeeping
- The unfinished 3D-character work (CC0 placeholders: Quaternius base character, animation library and fox, face
  atlases, face shader) is parked on the local branch `wip/m1-cc0-characters` (commit e09705a), not pushed.
- A docs commit (2506ea9) had swept in staged deletions of the sprite placeholders; restored in 9f5f868 ("Restore the sprite placeholders"). 

