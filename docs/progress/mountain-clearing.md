# Mountain clearing (D772), 15 Dec 2026

The owner: the mountain becomes a place to clear, area by area, with the clearing tools; nothing grows back; each area
hides a chest and has its own rare animal; a Mountain permit from the town hall opens the next area; the goal is the
whole mountain cleared. Chose: hold to clear; 3×3 areas (deed + Town level); cleared areas get the old gathering spots
back; Gathering helpers chip in slowly.

## Built and checked (461 tests pass; pictures on a copy of the owner's save)
- `src/features/mountain/mountain_clear_rules.gd` (MountainClear): areas, objects drawn from the area's number (away from
  the mountain's own scenery), swings (the player's pace ~5/s checked), clearing (one tool use, finds), the chest (under
  one object), the rare animal (half cleared, once a game day, the net), opening an area (beside a cleared one, a
  permit, Town level 6/8/…/20), the permit at the town hall (1500 coins, 6 kokorozuke, 10 planks, 6 rope, 12 stone,
  15 minutes). Saved in `GameState.mountain`.
- `src/features/mountain/mountain_view.gd` (MountainView): objects of open areas and their neighbours only (for the Mac),
  the chest, the animal, a sign on a closed area beside a cleared one, gathering spots hidden until their area is
  cleared (the rule refuses them too: `area_uncleared`), the progress ring while holding, the object sinking when cleared.
- GamePlay: hold starts at the press (clicks are on release), swings sent every 0.4 s; chest opens as a reward pack
  ("A chest hidden on the mountain"); the area card (Open / Town hall); the town hall's Mountain permits tab; Gathering
  helpers spend half their turns on the mountain (25 swings a turn, with the player's tools).
- `data/items/mountain_permit.tres` (kept: never shelved or sold); its picture is the land deed's for now.
- `tests/unit/test_mountain_clear.gd`.

## Checked
- 235 objects shown (the open area and its four neighbours), 50–55 fps on the copy; the ground covered (one object every
  3.3 m, 10% bare), the path and the man-made pieces kept clear; the natural scenery hidden where objects stand, back once
  an area is cleared. The hold ring (40%) over an object. docs/screenshots/d772_*.png (local only).
- Not yet seen: the chest, the rare animal and the closed-area sign in a picture (they need an area half or fully
  cleared); the owner's own feel of holding (5 swings a second; a big tree a minute).

## Later / nits
- The permit's own picture (now the land deed's).
- The progress ring is text dots on a Label3D; a drawn ring would look better.
- Helpers clear without walking to the mountain.
