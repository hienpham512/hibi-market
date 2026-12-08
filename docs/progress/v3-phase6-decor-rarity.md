# Game flow v3 phase 6: decorations draw customers, rarity's extras (D91)

Branch `feature/v3-phase6-decor-rarity` (from `feature/v3-phase5-staff`).

- tools/data/attraction.py (tags, likes, sets) used by build_pieces.py and customers_from_doc.py; data/sets.
- Attraction (src/features/customers/attraction.gd): tag counts, sets, draw, districts' stars, who a piece draws.
- MarketVisitors: visit weight with the draw, visit limits, last visits. Rules: customer_extras (tips, gifts).
- Build mode: the chip's tags and faces, the overlay's stars, More tools → Decoration sets. Customer Book: likes.
- Tests: tests/unit/test_attraction.gd (4). Demo: `--attraction-demo=<dir> --new-game`; docs/screenshots/attraction/.
- Not yet: districts beyond the land plots (river street, lakeside… named), weather/season/festival conditions.
