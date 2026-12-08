# Game flow v4, phase 2: the market session (8 Dec): D102, D103

Branch `feature/v3-market-sessions` (from `feature/v3-noodles-smokehouse`). Nothing merged or pushed.

## Done
- **Open market and End market:** a sign with a time-left ring, one confirm, a sold-out suggestion. The people in
  line finish buying, then the report, then back to the farm.
- **The 24-minute clock drives the day:** morning, ōmagatoki at about minute 14, night and spirits, dawn. While
  closed, both places sit at a quiet morning.
- **Customers queue** at the stalls and are served by sellers, or by the player clicking a waiting customer or
  pressing Serve. They walk away when out of patience.
- **Prices per good** (lower, suggested, higher). The stall window's **Stock** tab has shelves, prices, Restock all,
  Serve and Upgrade.
- **Customers come only while the market is open,** and away sales count only open time.
- **Special requests** come only from regulars and rarer customers.
- The market day is saved; older saves are migrated.

## How to see it
`--market-day-demo=<dir> --new-game` (`MarketDayDemo`) takes 14 pictures, `p2_01` to `p2_14`, in
`docs/screenshots/market_session/`:
- the farm first with the market closed;
- the empty market;
- the Stock tab;
- opening, lines forming, serving;
- ōmagatoki, then night;
- sold out;
- the report, back at the farm;
- the one confirm;
- the time-up report.

## Tests
226 pass. The one failure is the old `test_placeholders_within_budget` on the owner's models.
New: `tests/unit/test_market_day.gd` (6 tests). Updated: the per-good price and away-sales tests.

## Not yet (next phases)
- **Phase 3:** the live view's Sales, Queue and Staff tabs, and the front view camera.
- **Phase 4:** the market report as v4 describes it ("since the last report", by place, walk-aways, best place,
  sold-out times, the next market, a highlight). The scroll still says "Day N record" and "Tomorrow".
- **Not built yet:**
  - restaurant seating ("wait for a free seat");
  - the today's-customers preview before opening;
  - build mode pausing nearby customers.
- **The tutorial:** v4 steps 4, 6 and 8 (stock it, look closer, End market) wait for phase 0.
- **Known:** the HUD's weather line ignores a forced weather (demos only).
