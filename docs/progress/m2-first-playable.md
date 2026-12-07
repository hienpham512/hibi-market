# The first playable (Milestone 2's core loop, started early: the owner, 7 Dec) — D67

## How to play
Play (F5) opens the market. 畑 / 市 at the top (or Tab, F1, F2) switch between the farm and the market.
- **Farm:** click a field → choose a crop (seeds cost coins) → wait (the label counts down; leaves grow in) →
  "Ready!" → click → Harvest. Paddies grow rice. Workshops (click one): pick a recipe when you have the
  ingredients (mochi from 3 rice, green tea from 2 tea leaves, tofu from 3 soybeans…), wait, Collect.
- **Market:** click one of the three stores on the river street → stock its shelves from the storehouse (vegetables
  at the vegetable store, mochi and dango at the sweets store, tea at the tea store). Customers buy: coins (銭) by
  day, kitsunebi (狐火) from spirits at night. Empty shelves: they leave with nothing. Any other business: its
  visitors leave a little money.
- **Upgrade** anything from its panel (coins; kitsunebi from level 2): a light moment, a grander building, more
  shelf space / faster making / bigger tips.
- **Storehouse** (bottom left): what you have, and decorations to place. **Shop**: decorations (they raise the
  market's atmosphere: more and rarer visitors) and new stalls. **Build (G)**: click anything to pick it up, move it,
  R turns it, click to set it down (green ring), Delete stores a decoration, Esc puts it back.
- Camera: left-drag / two fingers move, wheel / pinch zoom, right-drag or hold Q/E turn all the way round.
- Market level rises with XP from harvests, making and selling; it unlocks crops, recipes, decorations, stalls.
- Saved automatically (every 20 s and on quit) to `user://saves/main.json`.

## Added in D68
- Goals (left of the screen: Claim when done), merchant boat orders (Orders button), cheap / normal / dear prices
  per store, helpers that restock at store level 3, the player's own Customer Book (market menu), sounds, the title
  screen (Continue / New game / Settings / Quit).

## Added in D69
- Progression to market level 10 (11 crops, 12 recipes, stalls and decorations across levels 1–9, 31 goals), the game
  menu on Esc, the shop in every language.

## What is in
GameState, MarketRules, GamePlay, BuildMode, DecorCatalog (`src/features/economy/`), GameHud and ActionPanel
(`src/ui/game/`), item and recipe data (`tools/data/economy_data.py`), the catalogue (`tools/data/catalog_data.py`),
PlaceBase picking, layout changes, atmosphere, floating texts. Tests: `tests/unit/test_market_rules.gd` (the whole
loop with a fixed clock, a request applied once, saving). A scripted playtest through the real game:
`tools/playtest.sh` → `docs/screenshots/playtest/` and `playtest_sheet.jpg`.

## Honest gaps
- Balancing is a first guess (times shortened from economy.md so a session shows the loop).
- The merchant boat is a menu, not yet a boat that docks; tips from other businesses are a flat formula.
- Build mode: no grid overlay, no undo, buildings can't be stored, overlap is a simple distance check; the original
  layout's townhouses can be moved but not removed.
- The farm hands, crowd and visitors don't react to the player's actions yet; the sounds are made in code
  (placeholders), there is no music yet.
- Night: spirits pay kitsunebi; the switch between day and night follows the game clock (24 real minutes a day).
