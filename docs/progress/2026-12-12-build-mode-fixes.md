# Build mode fixes after polish-04 (12 Dec 2026) — D376

The owner's four points, all in the shared build mode (farm, market, farmhouse):

| Point | What changed | How to test |
| --- | --- | --- |
| The duplicated object in the market | after a piece is set down the hand lets go (the piece in hand looked exactly like the one just placed); the bar keeps it: click its picture for another, or Buy one more | market → Build → Place… → a lantern → click the grass: one lantern, nothing left at the mouse |
| Build only turns build mode on | `MarketBuilder.toggle` opens no window | market → Build: only the build bar |
| Place… like the shop, Owned on top, pay directly | `BuildShop.open_place`: Owned tab first, then the shop's sections; a card asks how many and pays at once; the things go to Owned; no cart (farm plots keep their bought-as-set-down way) | Place… → Decorations → a card → Buy 2: coins down at once, Owned shows ×2 |
| Click on the object, not the footprint | market: `_uid_under` (the model under the mouse's ray); farm: `GamePlay._object_under` | in build mode click a lantern's top: it is chosen; click the grass beside its foot: nothing |

Files: src/ui/game/build_shop.gd, src/ui/game/build_bar.gd, src/features/market_build/market_builder.gd,
src/features/economy/build_mode.gd, src/features/farm/farmhouse_interior.gd, src/features/economy/game_play.gd (shots),
tools/smoke/build_probe.gd, tools/smoke/overnight_shots.gd, locale/*.po (6 new texts, 9 languages),
docs/decisions.md, docs/game-flow-v5.md.

Results: tests 371 passed, 1 failed (the known placeholder budget); build probe (windowed) 55 checks, 0 fails;
shots b5_market_place, b5_market_after, b3_place looked at.

Not done: the farmhouse's furniture is chosen by its own footprint test still (it already picked by the piece's
cell inside a room); the farm's free-standing trees are still found by where they stand.
