# Game flow v3 (D77): phase 0 (new game, naming, tutorial) and phase 1 (market build mode)

Branch `feature/market-build`. Stop after each phase with screenshots.

## Phase 1 so far (D75, D80)
- The market's grid (MarketGrid: 2 m cells over the fixed terrain, land/shore/shallow/deep/slope), 109 pieces as
  data (`tools/data/build_pieces.py` → data/build), the ruins and the old road placed into new saves (MarketWorld),
  placement rules with reasons, paths and connection to the road, free moving and storing, blueprints, undo/redo,
  land plots, overlays (land, water, connected/unconnected paths; unconnected buildings glow red), day/night preview;
  customers walk only on connected paths. Paths painted into the ground (D80). Higher camera, turn buttons.
- Screenshots: docs/screenshots/build/ (b01–b09, paths_before_after.jpg). Demo: `--build-demo=<dir> --new-game`.
- A new market starts with a small old town, all movable (D82): ~100 pieces.
- Copy and paste (C: drag a rectangle; V: paste with a green/red ghost; paths go first; pieces that can't stand
  there are skipped and counted). Screenshots b10_paste_ghost, b11_pasted.
- Still to do in phase 1: the customer-flow, atmosphere and happiness overlays (they come with
  phases 2 and 6, which give them their data); neighbour bonuses and districts (section 10.4).

## Phase 0 (D81)
- NameScreen, the tutorial (Tutorial), signs, menu replay. Screenshots: docs/screenshots/phase0/ (p01–p14). Demo:
  `--phase0-demo=<dir> --new-game`.
- Tests: tests/unit/test_new_game.gd, tests/unit/test_market_build.gd.

## Honest notes
- The tutorial's order is a resident's wish until phase 2 (patience ring, take / not today); seeds are paid when
  planting until the farm store (phase 4); the day's end is Kuroda's words until the day record (phase 3).
- In the demos the gate's name sign sits behind the tutorial bubble in some frames; in play the bubble is at the top.
