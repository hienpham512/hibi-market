# Game flow v4, phase 4: the market report (8 Dec): D105

Branch `feature/v4-market-report` (from `feature/v4-live-view`). Nothing merged or pushed.

## Done
- **The report** shows when a market session ends. It includes:
  - income and spending since the last report, and the profit against the last market;
  - **the highlight**, a front-view picture of the busiest place at its busiest moment;
  - **by place:** sales, coins, sold-out time, walk-aways, the best place;
  - customers served by tier, special requests, hearts, the best seller, Book pages, atmosphere stars;
  - **the next market:** weather, moon, fair, special, merchant ship, a new face;
  - every seventh market day, the last seven markets' chart.
- **The moon** follows the market days, and the full-moon customer waits for it.
- The report scales down to fit small screens.

## How to see it
`--report-demo=<dir> --new-game` (`ReportDemo`) takes two pictures in `docs/screenshots/market_report/`:
- `p4_01`: the first market day's report;
- `p4_02`: the seventh market day's report, with the chart.

## Tests
229 pass. The one failure is the old `test_placeholders_within_budget` on the owner's models.
New in `test_market_day.gd`: `test_the_report_by_place_and_sold_out` and `test_the_moon_follows_the_market_days`.

## Notes
- Highlight pictures are kept in memory, not saved: a report that follows a reload has none.
- No tides in the game yet, so the forecast has no tide.
- `day_record_demo` (phase 3 of v3) still runs, but it shows the old wording in places.

## What's left of v4 (section 18)
- **Phase 0:** the tutorial's full v4 steps (stock it, look closer, End market).
- **Restaurants:** seats ("wait for a free seat").
- **Before opening:** the preview of today's likely customers.
- **Build mode:** pausing customers near the edited spot.
