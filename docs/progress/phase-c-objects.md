# Phase C — world objects built by Claude Code (owner's request 7 Dec, D55, D63)

Branch `feature/phase-c-objects`.

## Batch 1 (checkpoint C1): the MVP market
- **Objects** (`tools/blender/world_objects.py`, all to `assets/models/world/`):
  `store_vegetable_lv1-4`, `store_sweets_lv1-4`, `store_tea_lv1-4` (lv1 cart, lv2 stall, lv3 one-storey shop,
  lv4 two-storey machiya), `hero_market_gate`, `river_railing_a`, `bench_wood_a`, `bench_felt_a`, `prop_andon_a`.
  Shared parts: posts with a lean, paper lanterns (lit at night), wheels, baskets and crates of produce, red-felt
  benches, parasols, a brazier with kettle or grill, tiled / board / straw roofs, a tiled pent roof, plaster upper
  floors, lattice and paper doors, balconies. New cards: `noren_green`, `noren_pink`, `sign_vegetable`, `sign_tea`
  (pictures, no writing).
  Triangles: lv1 2.4–2.8k, lv2 3.5–6.3k, lv3 6.8–10.5k, lv4 10.5–14.5k (vegetable lv4 is over the 12k budget:
  its many produce heaps), gate 6.3k, small props 0.2–0.5k.
- **Market base** (`src/features/market/market_base.tscn`, the main scene now; Play opens it): the river street
  from `data/market/market_base.tres`, demo visitors, the menu (store levels preview, time of day, Customer Book,
  the character viewer and the cast test; H hides it). Keys: wheel zoom, Q/E or right-drag turn, WASD pan, 1 2 3
  morning / golden hour / night, [ ] hour, P fast time, B the Book. The cast test's M comes back to the market.
- **Shots**: `docs/screenshots/market/` (street, each store close, all four levels, gate, corners, golden hour,
  night, the menu), `docs/screenshots/market_sheet.jpg`. Re-take with `tools/capture_market.sh`.
- **Tests**: `tests/unit/test_market.gd` (objects built, layout, four levels, buy spots, visitors by day / night).

## Honest gaps
- No reference images yet in `art_source/env/<id>/ref/` (request item 5): the objects follow object-prompts.md and
  the look-dev stall's Edo references; real references (public-domain prints of machiya, chaya, daihachi carts)
  still need collecting. Not downloaded without the owner's say.
- Not compared object by object beside 2–3 characters in a lineup yet (they are seen with the visitors in the
  street shots).
- Only 8 lantern lights (DayLighting's cap); the other lanterns glow without casting light.
- Visitors walk straight lines between street points (no navigation mesh); sitting uses the shared sit pose on the
  bench without a height check.
- Next: C2 (the MVP farm set), then nature and water.
