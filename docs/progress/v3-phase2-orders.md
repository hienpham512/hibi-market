# Game flow v3 phase 2: orders (D83)

Branch `feature/v3-phase2-orders` (from `feature/v3-phase1-more`).

## Done
- `src/features/orders/order_rules.gd`: what customers may ask for (made at the level, stalls built), pricing,
  time left, visit weight after a run-out, relaxed mode.
- Requests in MarketRules: take_order, decline_order, deliver_order, expire_orders.
- RarityTier `order_goods`, `order_seconds`, `order_pay` in data/rarity/*.tres.
- MarketVisitors: customers walk in with offers; fewer visits while away; offers forgotten when they leave.
- GamePlay: the order bubble over a customer, Take / Not today, the taken orders in the orders window with Deliver,
  run-out check every second. HUD: `src/ui/game/order_rings.gd` (patience rings).
- Settings: Relaxed orders. The tutorial uses real orders.
- Tests: tests/unit/test_orders.gd (6). Demo: `--orders-demo=<dir> --new-game`; screenshots docs/screenshots/orders/.

## Not yet
- Order slot upgrades (3 → 8), crate orders at the port and ship stall orders (phase 7), festival orders.
- The order line icon is the merchant-boat picture from D78; a basket or slip icon would read better.
- A taken order's customer doesn't wait in town; they come back as usual (delivery is from the orders window).
