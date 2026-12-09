# D123: the farm mirrors Hibi Town's core (factories first)

Branch `feature/d123-factories`.

## Done
- **Factory rules** (`MarketRules.FACTORY_STEPS`, `upgrade_factory`, `GameState.factory_steps`):
  - A factory starts with a 3-place queue. Seven upgrades take it to 10 places and 50% faster.
  - Prices rise with each step, and each step needs a player level.
  - A new look comes at steps 3 and 6. Old saves are migrated.
- **Factory window** (`GamePlay.open_workshop`), in the lantern-night theme:
  - Make: the queue as places, Collect all, and a recipe row each with have / need and a Make button that says why
    it's disabled.
  - Upgrade: the next step, its price, and the whole ladder.
- **Factory designs:** each factory has its own roof and a signature piece that grows with its level (24 models).
- Tests: 234 pass. The one failure (`test_placeholders_within_budget`) is the old character-budget test.

## How to test
Open the farm and tap any factory: Make, Collect all, then the Upgrade tab. Upgrade twice to see the new look at
step 3.

## Then (the owner napping: "keep working, take your own decisions")
- **D124:** softer, chunkier, greener factories (`softened()`, `plump()`, `greenery()`).
- **D125:** lanterns light their ground at every zoom (ground glow discs, wider real-light reach).
- **D126:** trees' leaves held by limbs and twigs from the trunk.
- **D127:** the fish pond (soybeans → ayu); the farm's fishing spots became decoration.
- **D128:** an old-Japan coop and barn.
- **D129:** trees planted anywhere on open grass, plant mode's ring, three growth stages.
- **D130:** contact shading under buildings and props.
- **D131:** the farm's order board.
- **D132:** the market trimmed to selling (`MARKET_EXTRAS = false`).
- **D133:** chunky frames for the farm's buildings.

## How to check
- **Demos:**
  - `--soft-farm-demo=<dir>` takes the farm pictures.
  - Add `--factories` for each factory, the pond, the coop and the barn close; `--trees` for the trees and the
    order board; `--plant` for trees planted on open grass.
  - `--soft-street-demo=<dir>` gives the market by day and night, including the zoomed-out night view.
- **In game:** buy a sapling at Tama's farm store (Trees), then move over the grass: the ring is green where it can
  grow. Tap the order board for the orders.

## Still open
- The market's open-front shops could get the same chunky frames (`open_shops.py`), keeping D120's triangle budget.
- The swimming koi and fish in the pond are part of the model (no animation yet).
- A clean fps check with the editor closed.
