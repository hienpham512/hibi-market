# Game flow v3 phase 4a: Tama's farm store, seed packets, fertilizer, workshop queues (D86)

Branch `feature/v3-phase4-farm-store` (from `feature/ui-fixes-popups-farm-build`).

## Done
- `farm_store` building in `tools/data/farm_base_layout.py` (→ data/farm/farm_base.tres), its sign; GamePlay opens
  the store window (tabs: seeds, farming items, animals, workshops, decorations, sell).
- FarmItemData (`src/features/farm_store/farm_item_data.gd`), data/farm_items/fertilizer.tres, its line icon.
- GameState: seeds, farm_items, queues (saved; starter seeds). MarketRules: buy_seeds, buy_farm_item, use_farm_item,
  sell_goods; plant uses a packet; craft queues; collect takes all finished jobs.
- The field bubble (packets owned, Buy seeds, fertilizer), hover farming with packets and fertilizer, the workshop's
  queue in its bubble.
- Tests: tests/unit/test_farm_store.gd (4); test_farm, test_market_rules, test_day_record, test_new_game updated.
- Demo: `--farm-store-demo=<dir> --new-game`; screenshots docs/screenshots/farm_store/ (s01–s09). Phase 0 and the
  playtest rerun clean (the playtest buys its seeds first).

## Phase 4b (next)
- The orchard (trees and bushes; first fruit, then regrow), the store's Trees tab; gathering spots on the farm's
  edge; animals fed and collected (Hibi Town's ranch); storehouse capacity.
