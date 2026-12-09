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

## Still to do (D123 plan)
1. A fish pond on the farm; remove fishing in the river.
2. Trees planted anywhere, with growth stages and picking.
3. Market trim: keep the stalls and customers; drop town lots, homes, residents and market orders.
