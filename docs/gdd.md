# HIBI Market — Game Design Document

## Pitch
A cozy farm-and-market game where you run a small Japanese market that serves humans by day and spirits by night.
Grow crops, make goods, open new stores, wake up object-spirits to run them, and trade with other players.
Sister game to Hibi Town: same world feeling, same Ghibli-like warmth.

- Platform: PC (Steam). Engine: Godot 4.
- Model: premium, buy once. No real-money currency, no gacha, no pay-to-win.
- References: Hay Day (farm → products → orders, trading), Oboro no Ichi (spirit market mood).
- No character customization and no walking avatar. The player acts on a fixed-camera view, like Hay Day.

## Two places
The game has two places the player switches between at any time: **the farm (畑)** in the hills, where goods are
grown and made, and **the market (市)** on the water (river street, lakeside, pier, beach), where they are sold.
Both keep running when not on screen. Full description: `world.md`.

## Core loop
> Current flow (v4, D102; v3 D77; v2 D74): prepare at the farm, then run a market session of up to 24 minutes with
> customers queueing at the stalls; previously: farm and waters → storehouse → customers' **timed orders** at the market → coins, EXP,
> kitsunebi → farm upgrades, stalls, boat stalls, ships, homes, **decorations that draw rarer customers**; every
> 24-minute game day ends with the **day-end report**. Full description: `game-flow-v5.md` (it overrides the older
> loop below where they differ).

1. **Farm (畑)** — plant → wait → harvest.
2. **Workshops (工房)** — turn crops into products (rice → mochi, soybeans → tofu, tea leaves → matcha).
3. **Stalls and stores (屋台・店)** — stock products; customers walk in and buy.
4. **Earn** — coins (by day) and 狐火 kitsunebi (by night).
5. **Grow** — unlock new store types, upgrade stores, expand the farm, decorate.

## Starting state
The player inherits a quiet market with one or two stalls and a small farm. The market is almost empty;
the goal of the early game is to bring it back to life.

## Stores
Each store type sells one product family and is unlocked by town level, like buildings in Hibi Town.

| Store | Sells | Unlock |
| --- | --- | --- |
| Vegetable stall (八百屋) | raw crops | start |
| Sweets stall (甘味処) | mochi, dango, warabimochi | start |
| Tofu shop (豆腐屋) | tofu, aburaage | early |
| Tea house (茶屋) | green tea, matcha, hojicha | early |
| Umbrella shop (傘屋) | umbrellas (rain demand) | mid |
| Charm shop (お守り屋) | omamori, ema (spirit demand) | mid |
| Noodle stall (麺屋) | soba, udon | mid |
| Lantern shop (提灯屋) | lanterns, decorations | late |

### Store upgrade path
1. **Manual** — the player restocks and collects.
2. **Helper** — a tsukumogami (object-spirit) restocks from the storehouse.
3. **Automatic** — the store makes its own products from storehouse ingredients and sells on its own.

Player controls per store: price (cheap / normal / premium), display (which products are shown), opening hours (day, night, both).

## Atmosphere, seating and picture bubbles
- **Atmosphere (雰囲気):** decorations, lanterns, greenery, water views and seating raise it per area; it changes who comes (rarer spirits, regulars), not only how many.
- **Seating and dining:** benches, tatami platforms, stools and picnic mats near food stalls; customers buy, sit, eat and chat, staying longer and spending more.
- **Picture bubbles:** no dialogue; painted pictograms show what customers feel or want.
- **Regulars' book (常連さん帳):** wordless illustrated story cards unlocked by serving regulars over time.
- Inspiration and non-copy rules: `inspiration-oboro.md`.

## Customer rarity
Every customer has a tier (Common, Uncommon, Rare, Epic, Mythic, Legendary) that sets how often they come, under which
conditions, what they spend and give, and their arrival effect; the Customer Book (お客さま図鑑) collects them all.
Never purchasable. Full design: `rarity.md`.

## Customers
- **Day: humans.** Villagers, travelers, children, monks. Prefer food, tea, daily goods.
- **Night: spirits (妖怪).** Kitsune, tanuki, kappa, zashiki-warashi, lantern spirits. Prefer charms, sweets, rare items. Pay in kitsunebi.
- **Ōmagatoki (逢魔時)** — a short daily event at dusk when the crowd changes from humans to spirits.
- **Regulars (常連さん)** — repeat customers with special orders; reward recipes, seeds or decorations.
- Demand depends on time, weather, season and festival.

## Currencies
| Currency | Earned from | Spent on |
| --- | --- | --- |
| Coins (銭) | day sales, orders, trading | seeds, buildings, upgrades |
| Kitsunebi (狐火) | night sales to spirits | night-only stores, spirit helpers, night decorations |
| Market XP | all sales and orders | town level → unlocks |

## World systems
- **Time of day:** morning, afternoon, ōmagatoki, night. See `lighting.md`.
- **Weather:** clear, cloudy, rain, storm, snow, fog; full moon nights. Changes demand.
- **Seasons and festivals:** hanami (spring), Tanabata and summer matsuri, Obon (spirits return), tsukimi (autumn), New Year.

## Social and trading
- **Market board (市場の掲示板):** list goods for other players to buy (like Hay Day's roadside shop).
- **Storehouse (蔵):** only goods moved here are tradeable; the server owns them.
- **Market tour (市めぐり):** view other players' markets (read-only), leave a lantern (like) or a small gift (お裾分け).
- **Neighborhood association (町内会):** small groups with weekly shared goals.

## Seasons
See `seasons.md`. Summary: one shared farm, a permanent main market and a seasonal market that resets each season.

## Camera
- Zoom from the whole market down to one stall; pan by dragging.
- Rotate to any of the 4 corners in normal play; free rotation in decoration and photo modes.
- Save favourite views (e.g. "the tea house at night") and jump back to them.
- **Photo mode (写真モード):** hide the UI, free camera, time-of-day and weather preview, simple filters; screenshots for sharing. Great for players and for marketing.

## Decoration
- **Decoration mode (飾り付けモード):** the game slows its bustle, the camera unlocks, and a grid appears.
- Place, move, rotate (90° steps, finer steps with a key), and store decorations, paths, fences, lanterns, plants and seasonal items.
- Stores and workshops can be moved too, so players design their own market layout.
- Undo/redo while decorating; a "preview at night" button to check lanterns.
- Decoration raises **atmosphere (雰囲気)**, which draws more customers and better spirits.
- Markets can be shared through the market tour; layouts are saved as data (item, position, rotation).

## Places and long goals (polish-03, D352–D360)
- Four places on a World Map (Map button, M): the Farm with its farmhouse (rooms open as it grows), the Market (three
  times its first land, rented or bought plot by plot), the Woods and the Mountain (floor by floor, cozy: animals
  calmed, driven off or caught and let go, never fought); the Island later.
- The collection book has a section for every kind of thing to collect; the endgame is proposed in docs/endgame.md.

## Out of scope
- Combat, avatar movement, character creation, real-money purchases, gacha.
