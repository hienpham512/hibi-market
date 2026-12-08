# Game flow v4, phase 3: the building live view and the front view (8 Dec): D104

Branch `feature/v4-live-view` (from `feature/v3-market-sessions`). Nothing merged or pushed.

## Done
- **The live view:** clicking a stall, store or restaurant opens its window with five tabs:
  - **Sales:** a live list with the time, the customer's portrait in their tier's colour, the good and the price;
    this market day's totals and the best seller.
  - **Stock:** the shelf, prices per good, restocking.
  - **Queue:** how many wait, the average wait, walk-aways, each person's patience, Serve.
  - **Staff:** the sellers here, their level, mood and pace.
  - **Front view.**
- **The front view camera:** eye level in front of the place, with turn, Serve, Photo and Back, and a live sales line.
- **Photo mode** can jump to each place's front.
- The rules keep a sales log (`today.sales`) and queue stats for the tabs and the report.
- A crash when opening one front view right after another is fixed (D104).

## How to see it
`--live-view-demo=<dir> --new-game` (`LiveViewDemo`) takes 14 pictures, `p3_01` to `p3_13`, in
`docs/screenshots/live_view/`:
- the market running, with Okane serving the vegetable stall's line;
- every tab, with and without a seller;
- the front views by day, turned, and at night;
- back to the market view;
- photo mode's front view.

## Tests
227 pass. The one failure is the old `test_placeholders_within_budget` on the owner's models.
New: `test_market_day.gd :: test_sales_are_logged_for_the_live_view`.

## Notes
- Seller mood is simple for now: cheerful, or busy with a long line. A real mood (tiredness, likes) can come with
  staff friendship.
- Restaurants still sell like stalls (no seats yet).
- **Name tags** (the Label3D over customers) look big at eye level. If they bother you, they can shrink in the front
  view.

## Next
Phase 4: the market report as v4 section 6 describes it.
