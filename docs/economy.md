# HIBI Market — Economy (starting values, to be tuned)

All values live in Resources under `data/` so they can be balanced without code.

## Crops
| Crop | Grow time | Seed cost | Sell price (raw) | Unlock level |
| --- | --- | --- | --- | --- |
| Rice | 2 min | 1 | 3 | 1 |
| Daikon | 5 min | 2 | 6 | 1 |
| Soybeans | 10 min | 3 | 9 | 2 |
| Tea leaves | 20 min | 5 | 15 | 3 |
| Azuki beans | 30 min | 6 | 18 | 4 |
| Buckwheat | 45 min | 8 | 24 | 6 |

## Recipes
| Product | Workshop | Ingredients | Time | Sell price |
| --- | --- | --- | --- | --- |
| Mochi | sweets kitchen | 3 rice | 5 min | 15 |
| Dango | sweets kitchen | 2 rice + 1 azuki | 10 min | 30 |
| Tofu | tofu press | 3 soybeans | 15 min | 35 |
| Green tea | tea roaster | 2 tea leaves | 10 min | 38 |
| Matcha | tea roaster | 4 tea leaves | 30 min | 80 |
| Soba | noodle bench | 3 buckwheat | 30 min | 90 |

Rule of thumb: product price ≈ ingredient value × 1.3–1.6, plus a time bonus.

## Town level (polish-04 #39, D367; D401; D427)
- XP needed from level n to n+1: `100 × n^1.5`, ×1.5 for levels 1–3 (150, 420, 780, then 800, 1120…), rounded to
  tens (`GameState.xp_for`): the first curve back (D427, the owner 12 Dec: D401's 200 × n^1.5 was too slow). Planting gives no XP; a
  field's harvest gives its crop's XP once (daikon 2), not per piece.
- The curve: L1→2 200 · L2→3 570 · L3→4 1,040 · L4→5 1,600 · L5→6 2,240 · L6→7 2,940 · L7→8 3,700 · L8→9 4,530 ·
  L9→10 5,400 · L10→11 6,320 · L15→16 11,620 · L20→21 17,890.
- A full field of 15 plots harvested is ~30 XP (still well short of level 2), chapter 1's five goals 28 XP, mochi
  and the first goods 2–6 XP each, the first sales 1 XP each, the first orders 5–20.
- Each level unlocks a store, recipe, decoration or farm plot.

## Store upgrades
| Level | Cost | Effect |
| --- | --- | --- |
| Manual | — | player restocks |
| Helper | coins + kitsunebi | auto-restock from storehouse |
| Automatic | more coins + kitsunebi | makes and sells on its own |

## Demand modifiers
| Condition | Effect |
| --- | --- |
| Rain | umbrellas ×2, hot food ×1.5 |
| Snow | warm drinks ×1.5 |
| Full moon | spirit customers ×1.5, rare spirits possible |
| Festival | festival products ×2 |
| High price setting | +30% price, −25% buy chance |
| Low price setting | −20% price, +30% buy chance |

## Trading (rules proven in Hibi Town's market board, `docs/marketplace.md`)
- Prices 50–500 % of the item's market value.
- Listing slots: 4 at start, rising with town level to 10; up to 99 items per listing.
- Listings last 72 hours; unsold or expired items can be taken back.
- Seller receives the total minus a 5 % fee (a coin sink against inflation).
- Items move into escrow when listed; a buy is one server transaction (both wallets locked in a fixed order).
- Every coin movement goes into an append-only ledger; every write has a request id; rate limit 30/min.
- Seasonal and main markets have separate boards.
- No betting of coins or items, ever.

## Currencies (D244, 10 Dec)
- **Coins (銭):** the main currency.
- **心付け Kokorozuke (tips):** replaces kitsunebi. Any customer may tip at random (rarer tiers and spirits more often);
  buys rare seeds and trees, rare decorations, trader-ship goods and a few premium upgrades. Never for real money.
  Saved kitsunebi convert 1:1.

## Farm makes vs stalls cook (D245, 10 Dec)
If it keeps or is an ingredient, the farm makes it; if it's eaten hot or fresh at the counter, the stall cooks it from
farm ingredients (stall recipe lists). The vegetable stall sells raw produce only. Full table:
`docs/requests/2026-12-10-owner-overnight-list.md` section 2.2.

## Rare seeds, seasonal crops, rare orders (D246, 10 Dec)
Seasonal crops plantable only in season; rare seeds and trees drop from orders and customers (better odds from rarer
customers; some sold by the trader ship for kokorozuke); Rare+ customers always bring long orders (3–6 items, longer
time, bigger rewards).

## Overnight additions (D250–D261, 11 Dec; first-guess numbers in HANDOFF)
- Every sale pays coins; kokorozuke come only as tips (odds by tier), from rare orders, the cargo ship's full load,
  lost items returned and achievements; they buy the trader ship's rare seeds and saplings.
- Stall dishes are cooked at their stall from storehouse ingredients (`RecipeData.stall`); farm workshops make the
  ingredients (miso, soy sauce, sweet bean paste, noodle dough, umeboshi, dashi).
- Land: market plots rented by the day (6 % of the price) or bought; farm meadows bought; extra plots, paddies and
  ponds priced per piece.
- Ships: cargo crates pay ×1.35 of value; the trader sells for kokorozuke.

## Fixed sell prices and specials (polish-01 item 17, D281)
Goods sell for their fixed price (`ItemData.price`). The player no longer sets low / suggested / high prices, and a
customer's spend no longer changes the price (tips are apart: kokorozuke). Only specials change it: ×2 when the weather
or the season wants the good (`Demand`), ×2 when it is the day's special, ×3 when both (`MarketRules.special`,
`MarketRules.sell_price`). Stall setups, workshop recipes, plots and every details card show the price now and its
special.

## Shelves and upgrades (polish-01 item 15, D283)
Shop shelves by level: 5×15, 6×25, 8×35, 10×50 (goods × each); restaurant menus 4×12, 5×18, 6×26, 8×36. A place's
upgrade costs 100·n^1.9 coins. Selling a placed piece gives back half its price (D283).

## Rush (polish-01 item 18, D285; polish-04 #19, D368)
Finishing a timer now costs 6 coins per minute left (at least 1) or 1 kokorozuke per 5 minutes left (at least 1).
Every timer can be rushed: a field, a pen's animal, and every making place of a factory (each its own price).

## Plots (polish-04 #17–18, D366; was polish-01 item 19, D288)
15 open, all bare soil (till them first). Then one plot at a time up to the field's 50: `60 + 20k + k²/2` coins for the
k-th (60, 80, 102 … 1,318), a level later every four (levels 1–9). Past 50, each plot placed anywhere costs 400, at
most 50 of them.

## Forest and tools (polish-01 items 26–28, D292)
- Forest spots grow back after 10 minutes. Wood, stone and bamboo give 2–3 each; yomogi herbs 2 (6 coins each);
  matsutake 1; a rhinoceros beetle 1 (18 coins), only with the insect net.
- Iwao's tool shop: cleaning tool 120 and insect net 60, bought once and kept. The cleaning tool clears a tree in build
  mode for half its shop price back. (The market's obstacles, and the axe, saw and pickaxe drops, are gone: D295.)

## Paddies one at a time (polish-02 #14, D306)
4 open; the other 8 are bought one at a time, the one clicked: 150, 180 (Lv3), 400, 450 (Lv6), 750, 800 (Lv8), 1200,
1300 (Lv10). (Were four pairs: 300, 800, 1,500, 2,400.) Plots keep their prices (D288), the clicked plot only.

## Changing an order (polish-02 #46, D321)
Any board order, ship crate or customer's order being delivered can be swapped for a new one: 20 coins, then +10 for
each change already made today (20, 30, 40…), or 1 kokorozuke (+1 every three changes today). Resets with the day.
The new order follows the season and what can be made now (#40).

## Factories in parallel (polish-02 #8, D323)
Every Make starts at once and runs beside the others, as many at a time as the factory has places (5 as built, 12 at
the last step: the owner's numbers of 11 Dec are kept). A factory can now turn out up to its places × its recipes'
pace, so its real limit is the ingredients (crops and the farm's goods take their own time). Watch in a playtest: if
goods pile up too fast, the levers are fewer places at the start (e.g. 3 → 8) or longer recipe times, not the queue.

## Today's tasks (polish-02 #10–#12, D324)
15 tasks at level 1, one more per level, 30 from level 16. A good's task pays 3 coins per harvest or 14 (+ a quarter of
its price) per make; the general tasks keep their rates; a second round pays one coin more per piece. Claim all claims
everything finished at once.

## Where things are bought (polish-02 #26, D331)
Tama's store: seeds, trees, farming items and tools (clearing tool, net), decorations. Farm build mode (Place…):
workshops, animals, waters. Storehouse: selling. Market build mode: everything in the market.

## Sea trade (polish-02 #34, D339)
Trader ship, each visit: porcelain 95, silk 130, glassware 115, brown sugar 48 (shop prices) bought at 0.55× in lots of
6–10; sold in the Imported goods store (Town level 10, 480 coins). Export stays the cargo ship's crates (1.35×).
Fishing boats (#36): sea bream ×8, nori ×10 at 1.3× while the cargo ship is away.

## Tools (polish-03 #15, D346)
Tools are used up: each has a number of uses, and they are bought in stacks at Tama's store (Tools). The one in hand
wears down; when it is worn out, the next of the stack takes over (`MarketRules.use_tool`). Data: data/farm_items.

| Tool | Price | Uses | Level | Gathers |
| --- | --- | --- | --- | --- |
| Forager's basket | 20 | 15 | 1 | mushrooms, berries, wild plants |
| Sickle | 25 | 15 | 1 | herbs, grass, reeds |
| Bug net | 30 | 12 | 1 | insects on the old trees |
| Saw | 40 | 10 | 1 | wood from trees, bamboo |
| Shovel | 35 | 12 | 2 | bamboo shoots, roots, clay |
| Pickaxe | 45 | 10 | 2 | stone, moss, iron ore |
| Animal trap | 50 | 8 | 3 | small animals (a wild hare), unhurt |
| Clearing tool | 120 | 3 | 1 | a tree or rock on your own land (half the tree's price back) |

New goods from the forest: clay (8), iron ore (30), wild hare (45).

## Farm buildings (polish-03 #14, D346)
Factories and animal pens are bought in Tama's store (Factories, Animal pens) or in build mode's shop, one of each,
then placed with build mode. Data: data/farm_buildings (tools/data/farm_buildings.py), same prices as before: feed
mill 300 (level 4), smokehouse 800 (9), chicken coop 180 (2), cow barn 450 (4), fish pond 250 (4).

## Polish-03 farm content (D349)
- New plants (data/orchard, tools/data/economy_data.py TREES), each with its kind and its care (#18): chestnut, yuzu
  and peach trees (worms); a sakura tree (water); a tea bush (prune); a bamboo grove (clear the old shoots); a banana
  plant (prune); a blueberry bush (prune); a chrysanthemum bed and a hydrangea bush (water). New fruit and flowers:
  peaches 24, bananas 20, blueberries 18, chrysanthemums 16, hydrangeas 20.
- Care: after each harvest a plant needs its care one time in two; until it has it, it grows no fruit. Given late,
  that cycle's harvest is lost (it starts again from the care).
- New pens (data/farm_buildings), each fed from the feed mill:
  | Pen | Feed | Gives |
  | --- | --- | --- |
  | duck house | duck feed | duck eggs 18 |
  | bee hives | chrysanthemums | honeycomb 34 |
  | goat shed | goat feed | goat milk 28 |
  | sheep fold | sheep feed | wool 30 |
  | rabbit hutch | rabbit feed | angora wool 40 |
- New factories and their goods:
  - jam kitchen: berry jam 85, citrus marmalade 95;
  - honey press: honey 75, beeswax 120;
  - candle workshop: candles 290;
  - pickle house: tsukemono 60;
  - soap workshop: goat milk soap 160;
  - dye house: hydrangea dye 70;
  - loom house: woollen cloth 110, dyed cloth 230;
  - charcoal kiln: charcoal 36.
  Every recipe makes money (test_economy_check).
- Craft table (#21): planks, rope, nails; every tool (saw, pickaxe, sickle, shovel, basket, trap); a bench and a
  street lantern to place.

## The farmhouse (polish-03 #29, D352)

| Step | Opens | Coins | Town level |
| --- | --- | --- | --- |
| 1 → 2 | entrance, tea room | 2,000 | 4 |
| 2 → 3 | study, guest room | 5,000 | 7 |
| 3 → 4 | storeroom | 10,000 | 10 |

Furniture 40–300 coins (`HouseRules.FURNITURE`); the new pieces 70–220. Each step gives 30 XP.

## The market's new land (polish-03 #25, D356)

| Plot | Size (m) | Coins | Deeds | Town level | Rent a day |
| --- | --- | --- | --- | --- | --- |
| West fields | 62 × 46 | 1,400 | 4 | 7 | LandRent.daily |
| West wood | 62 × 52 | 1,600 | 5 | 9 | ″ |
| South-west shore | 60 × 34 | 1,800 | 5 | 10 | ″ |
| North ridge | 96 × 40 | 2,200 | 6 | 11 | ″ |
| North-east terraces | 90 × 50 | 2,600 | 6 | 12 | ″ |
| East terraces | 52 × 46 | 3,000 | 7 | 13 | ″ |
| East meadows | 52 × 44 | 3,400 | 7 | 14 | ″ |

## Thieves' bags (market events Phase 1, D1117)
A caught thief gives back what it stole (into the storehouse) plus its bag: `loot_rolls` draws from its loot table
(data/events/thieves/*.tres), and +1 material of the middle price third for a manual catch. Item pools are the goods
the player can have now (materials any; crops, products, fish unlocked and in season), never rare crops, cut by price
into thirds (common, good, rare). An escaped thief keeps what it took: at most its steal_max goods, from one stall,
never from the storehouse.
| Kind | Rolls | Loot (weight) |
| --- | --- | --- |
| Pickpocket | 2 | 20–60 coins (6), 1–3 common materials (5) |
| Cat burglar | 2 | 30–80 coins (4), 1–3 good materials (5), 1–2 good products (2) |
| Tanuki trickster | 2 | 1 rare seed (3), 1–3 kokorozuke (4), 20–50 coins (2) |
| Master thief | 3 | 1–2 rare-third products (4), 1–2 rare-third fish (3), 1–2 rare seeds (2), 2–5 kokorozuke (3), 80–160 coins (3) |

## Giant spirits (D1126, D1139)
A giant eats only farm crops, farm factory goods and fish, in season (its liked list; favourites fill ×2), one good at
a time (0.7 s each). Hunger by giant (D1166, in goods: each 1, favourites 2): Daidarabotchi 120, Ōgama 108, Mikoshi-nyūdō and Yuki-nyūdō 132,
Umibōzu 144, Bakekujira 180; × 0.7 / 1 / 1.4 by the night's strength. Its time: 150 s (calm ×1.2, strong ×0.85).
| Outcome | Pack | Coins | Kokorozuke | Its own gifts |
| --- | --- | --- | --- | --- |
| full in time | grand (pink) | (300 + 30 × level) × 3 | 60 | its rolls + 1, +1 favourites ≥ half, +1 strong |
| time up, ≥ 60% | fine (blue) | × 2 | 25 | its rolls |
| time up, < 60% | normal (yellow) | × 1 | 0 | one roll at 60% |
| defended calm night | normal | × 1 | 0 | one roll |
All amounts × 0.7 / 1 / 1.4 by strength. No skill point or land deed (those are the day's grand pack's).
Losses (time up under 60%): 5–10% of the goods of the three fullest stalls (Umibōzu: fish stalls first; Ōgama: the
stall it sat on), never rare goods or the storehouse; Bakekujira never. Smashed buildings: every building and service a hungry giant
reaches (D1148, no limit), never inside a shrine's or temple's circle; a repair costs 150 coins, 3 planks and 2 nails a building level.
Defences: shrine and temple circles, stone lanterns, the shimenawa gate (360 coins), the brazier (240), watchtowers.

## Souvenirs (D1318, level 9)
Gift packs made at the craft table (180 s), sold at the goods store; while the liner is in port its tourists go to a
shop with one on the shelf first (70%) and take it first.

| Souvenir | Inputs | Inputs' worth | Price |
| --- | --- | --- | --- |
| Matcha gift tin | matcha ×2, bamboo ×1 | 164 | 220 |
| Senbei gift box | senbei ×3, wood ×1 | 130 | 175 |
| Honey gift jar | honey ×2, cloth ×1 | 260 | 340 |
| Yokan in furoshiki | imo yokan ×2, dyed cloth ×1 | 500 | 640 |

## The sea's and the island's goods in recipes (D1320)
| Good | Workshop | Inputs | Inputs' worth | Price | Level |
| --- | --- | --- | --- | --- | --- |
| Coffee milk | tea roaster | coffee beans, milk | 105 | 165 | 9 |
| Hot cocoa | tea roaster | cocoa, milk | 110 | 170 | 9 |
| Spiced milk tea | tea roaster | tea leaves ×2, spices, milk | 125 | 190 | 9 |
| Coconut mochi | sweets kitchen | coconut, mochi | 55 | 95 | 9 |
| Pineapple jam | jam kitchen | pineapple ×2, shikwasa | 146 | 230 | 10 |
| Smoked parrotfish | smokehouse | parrotfish ×2 | 140 | 220 | 10 |
