# Game flow v3 phase 7: the waters (D92)

Branch `feature/v3-phase7-waters` (from `feature/v3-phase6-decor-rarity`).

- Data: CATCH in tools/data/economy_data.py (ItemData.water, kind FISH); fishmonger and sushi sell "fish"
  (tools/data/town_buildings.py); needs_water on piers and the boat stall (tools/data/build_pieces.py); FISHING
  pieces (tools/data/farm_base_layout.py). New full art and line icons for the catch.
- Rules: open_water, fish; place_piece and buy_plot check the waters. OrderRules: fish when its water is open.
- GamePlay: fishing spots (markers, clicks, the Waters tab), the Fishing job, ship crates.
- Tests: tests/unit/test_waters.gd (3). Demo: `--waters-demo=<dir> --new-game`; docs/screenshots/waters/.
