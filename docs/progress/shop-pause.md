# Shop pause (D1108), 18 Dec 2026 — branch `feature/shop-pause`

Asked: a shop can be paused from its Setup tab, stopping its selling and its restocking.

Done:
- `GameState.shop_paused` (saved with the game), request `set_shop_paused` in MarketRules.
- `sell` refuses at a paused shop; a seller's `stock` refuses; `away_sales` skips it; sellers' restock loop skips it;
  customers don't choose it (MarketVisitors.sellable).
- Switch "Pause this shop" on top of Setup / Ingredients, with a red "Paused: not selling or restocking" beside it.
- Three new texts translated in all 9 languages; CJK font subsets already cover them.
- Unit test `test_a_paused_shop_sells_and_restocks_nothing` (tests/unit/test_market_day.gd).

Checked: the four changed scripts parse-checked with --check-only (same output as main: only the usual autoload
notices). Tests and the game NOT run (the owner's standing instruction, 18 Dec), so the new test has not run yet.

Then: a "Paused" word over a paused shop's roof (its empty-shelf marker hidden). The sold-out line left as it was
on purpose (goods on a paused shelf are not sold out).

Not done / ideas: nothing in the HUD; a modelled "休" board on the shop instead of the floating word.
