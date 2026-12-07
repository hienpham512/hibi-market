# Game flow v3 phase 3: the day's record (D84)

Branch `feature/v3-phase3-day-record` (from `feature/v3-phase2-orders`).

## Done
- `src/features/day_record/day_record.gd`: the ledger (day key at 06:00, income/spending kinds, counts, profit,
  best seller, the week).
- GameState: `today`, `records` (saved), `earn`/`spend`/`tally`/`tally_in`, `close_day`.
- MarketRules writes the ledger in every money request; harvests, sales, orders, hearts counted. MarketVisitors
  counts customers by tier and new Book pages.
- `src/ui/game/day_record_scroll.gd`: the scroll; the week's chart. Settings: close by itself.
- Tests: tests/unit/test_day_record.gd (3). Demo: `--day-record-demo=<dir> --new-game`; screenshots in
  docs/screenshots/day_record/.

## Not yet
- Wages (phase 5), crates and ship stalls (phase 7) as their own lines; weather, tide, moon, festivals and the
  ship's arrival in "tomorrow".
- A history view of past records (they are kept; only the latest is shown).
- If the game was closed for several days, one record closes (the last day played), not one per missed day.
