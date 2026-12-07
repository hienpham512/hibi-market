# HIBI Market — Game flow (v2, D74, 7 Dec)

The owner, 7 Dec (v2): "You have your farm, grow stuff, prepare for the market to sell. In the market the customers come
and ask for items with a time limit, so you prepare the orders and deliver them. You earn money and EXP through the
market to upgrade your farm, build more stalls in town, unlock boat stalls and ship stalls to earn more coins. Coins
also buy decorations that attract rarer customers, because rare customers give more. The farm has rivers, a lake and
the sea too, for seafood and river goods: farm only is not enough. Every 24 minutes the game day ends and shows how
much the player made, how many customers came… Oboro no Ichi + Hay Day + SimCity."

This v2 keeps D70's story, town building and interface, and adds timed orders, water farming, boats and ships,
decoration-driven customers and the day-end report. The three inspirations, each in one line:
- **Hay Day:** farm and waters make goods; customers and ships order them; deliver for coins and EXP.
- **Oboro no Ichi (mood only, D24):** a lantern-lit market where who visits depends on how lovely the place is.
- **SimCity (cozy):** the player builds the town lot by lot: shops, homes, services, paths, bridges, decorations.

## 1. The story: the Lantern Market (灯の市)
The lakeside market town fell asleep the year its lantern festival stopped. The shops closed, the people moved away,
and the spirits who used to shop by lantern light stopped coming. Your grandmother kept her farm in the hills going
to the end. Village head **Kuroda** hands you her farm and the deed to the empty market: "Bring the town back to life,
and maybe one day we will light the Great Lantern again."

Chapters (each a few goals; a short illustrated scene with the cast when it opens and when it ends):
1. **Grandmother's farm** — plant, harvest, the first workshop. (Kuroda; Hiro the field hand)
2. **The first stall** — build the vegetable stall on an empty lot; Okane-san comes back to run it.
3. **Neighbours** — build homes; the first residents move in (Hana, Grandma Fumi…).
4. **The tea house** — Shizu returns; Grandpa Genzo's story starts.
5. **Lanterns at dusk** — the first lanterns lit; the Lantern Ferryman brings the first spirits at night.
6. **The merchant boat** — Kinzo docks in the port; big orders.
7. **The temple bell** — rebuild the temple; Akane the shrine maiden; rarer spirits.
8. **The Great Lantern Festival** — the town at full life; the festival night (the end of the main story; play goes on).

## 2. The loop
```
 FARM & WATERS ──► STOREHOUSE ──► MARKET ──► COINS · EXP · 狐火 · TIPS · GIFTS ──► SPEND ──┐
 grow · raise ·     (shared)      customers'                                    farm upgrades,│
 catch · gather ·                 timed orders,                                 stalls & boats,│
 cook                             walk-in sales,                                homes & services,
                                  ship orders                                   DECORATIONS ──► rarer customers
 ▲                                                                                              │
 └──────────────────────────── the town grows, the story moves on ◄───────────────────────────┘
```
1. **Make** goods at the farm: fields, paddies, orchard, animals, **river, lake and sea** (section 6), workshops.
2. **Sell** at the market: customers arrive with **timed orders** (section 3); shops also sell walk-in.
3. **Earn** coins by day, kitsunebi (狐火) by night, EXP always, plus tips and gifts from rarer customers.
4. **Spend** on the farm (land, buildings, boats), the **town** (stalls, boat stalls, homes, services, paths) and
   **decorations** that draw rarer customers (section 8).
5. **Each game day ends** with the day-end report (section 4); the town and the story grow day by day.

## 3. Orders: customers ask, you prepare and deliver
### 3.1 How an order works
- A customer walks up to a stall (or the order counter) with an **order bubble**: 1–3 item icons with amounts and a
  **patience ring** around their portrait that slowly empties.
- The player taps the customer: the order card opens with what is in the storehouse; **Deliver** when everything is
  there; missing items show where they come from (farm field, workshop, river…), one tap jumps there.
- Delivered: coins and EXP fly to the counters; fast delivery adds a **speed tip** (+10–30%); a happy picture bubble.
- Patience runs out: the customer leaves with a small sad bubble. **No coins are lost, nothing breaks**; the area's
  happiness dips a little. Cozy, never punishing.
- **Relaxed mode** (setting): patience ×2, for players who just want to decorate and farm.

### 3.2 Patience and order size
| Customer | Items | Patience (real time) | Reward |
| --- | --- | --- | --- |
| Common | 1–2 | 3–4 min | normal price |
| Uncommon | 1–2 | 3–5 min | ×1.15 |
| Rare | 2–3 | 4–6 min | ×1.3 + tip chance |
| Epic | 2–3, one workshop dish | 5–7 min | ×1.5 + tip + gift chance |
| Mythic | 3, special dishes | 6–8 min | ×1.8 + tip + gift |
| Legendary | 3–4, finest goods | 8–10 min | ×2.5 + unique gift on first visit |
(A game day is 24 real minutes, so 4 minutes is about 4 game hours.) Numbers live in data (`economy.md`).

### 3.3 Kinds of orders
| Kind | Where | Timer | Notes |
| --- | --- | --- | --- |
| Walk-in sales | every shop | none | shops sell from their shelves on their own (D70) |
| Customer orders | at a stall or the order counter | minutes | the main loop above |
| Regulars' requests | their favourite stall | longer | move their story and friendship hearts (D71) |
| Rare customers' special orders | anywhere | longer | bigger rewards, gifts, Customer Book pages |
| **Merchant ship orders** | the port | 1–3 game days | a crate list; filling every crate pays big + a rare item (section 7) |
| Festival orders | festival stalls | the festival | seasonal goods, festival tokens |

### 3.4 Order slots and helpers
- The **order counter** starts with 3 open orders at once and is upgraded to 8.
- **Stall sellers** prepare simple items themselves (pour tea, wrap mochi).
- **Tsukumogami helpers**, unlocked later, deliver Common and Uncommon orders automatically so the player can focus
  on rare customers, building and decorating.

## 4. The day and the day-end report (日報)
- **One game day = 24 real minutes** (06:00 → 06:00): morning, afternoon, golden hour, ōmagatoki, night (spirits),
  dawn.
- **At dawn the day ends.** As the last spirits leave by boat, a hand-drawn scroll unrolls (the game keeps running
  behind it; one tap closes it; it can auto-close after 8 s in settings):

| Section | Shows |
| --- | --- |
| Earnings | coins 銭, kitsunebi 狐火, EXP, tips: each with its icon and the change from yesterday |
| Customers | how many came, by tier (coloured icons), orders done / missed, best seller |
| New friends | new Customer Book pages, regulars' hearts gained |
| The town | atmosphere stars per district, happiness, population |
| The farm | harvests, catches, dishes made |
| Tomorrow | weather forecast, tide, moon phase, festival, the merchant ship's arrival, a hint about a rare visitor |

- **Every 7 days: the weekly report** with a small chart of earnings and customers, and a "best day".
- Day count shown in the HUD ("Market day 12"). No streak penalties, no daily login pressure.

## 5. The farm (land)
D70's farm stays: a wide meadow in the hills (one big field, 12 plots up to 48), rice paddies by the stream, chicken
coop and cow barn, feed mill, workshops, bakery, farmhouse, storehouse, orchards. Below it, the farm land now reaches
the water (section 6).

## 6. The farm's waters: river, lake and sea
The farm runs from the hills down to a **river bend**, the **lake shore** and a small **sea cove**. Each water gives its
own goods, so the market can sell much more than vegetables.

| Water | Activities | Goods | Unlock |
| --- | --- | --- | --- |
| **River** | fishing spot; eel and crab traps (set, collect after a timer); shrimp nets; watercress beds | ayu, trout, eel, river crab, river shrimp, watercress, river clay | early |
| **Lake** | fishing (carp, wakasagi smelt); clam raking (shijimi); **lake plots** for lotus root and water chestnut | carp, smelt, shijimi clams, lotus root, water chestnut | mid |
| **Sea cove** | **seaweed lines** (nori, kombu: plant, grow, harvest); **oyster rafts**; clam digging on the tide flats (by the tide calendar); **salt pans**; the **fishing boat** for sea trips (timed) | sea bream, mackerel, squid, oysters, clams, nori, kombu, salt, (rare) sea urchin | mid–late |

- **Fishing:** tap a spot for a short, gentle one-tap timing catch; helpers and the fishing boat later fish on their
  own.
- **Traps, lines, rafts and plots** work like fields: set them, wait, collect.
- **Conditions:** rain brings eels; the full moon brings rare fish; tides decide clam digging; seasons change the catch.
- **New workshops:** drying racks and smokehouse (himono), the salt house, the sushi and onigiri bench, the dashi and
  miso kitchen.
- **New dishes for the market:** grilled ayu, eel bowl, clam miso soup, nori onigiri, oyster hotpot, sushi, smoked fish.

## 7. Stalls, boat stalls and ships
- **Stalls and shops** are built on town lots (D70) and upgraded lv1 → lv4.
- **Boat stalls (舟屋台):** floating stalls on the river and the lake, built on water lots; they sell to customers on
  the banks and bridges, and at night turn into lantern boats that serve the spirits.
- **The port and the merchant ship:** Kinzo's ship docks every few game days with crate orders (Hay Day boat). Fill the
  crates before it leaves for big coins, EXP and rare items (seeds, recipes, decoration blueprints).
- **The shipping office:** send surplus goods to far towns on cargo boats for coins (long timers, best for bulk goods).
- **The ferry** brings day visitors; upgrading the pier brings more and rarer travellers.

## 8. Decorations draw customers
Decorating is not only pretty: it decides **who** comes.
- Every decoration has an **atmosphere value** and one or more **attraction tags**: lantern, water, flowers, shrine,
  fox, cats, festive, calm, sweets, nature, moon, snow.
- Each **district** (river street, lakeside, beach, temple hill, port) has atmosphere stars from its decorations.
- Each customer **likes** some tags (`rarity.md` conditions). The more of their tags near the stalls, the likelier they
  come; atmosphere shifts visits toward rarer tiers.
- **Decoration sets:** completing a themed set (e.g. the fox shrine set: torii, kitsune statues, red lanterns) gives a
  bonus and a strong draw for its customers (Lady Byakko, Konta).
- **Shown clearly:** placing a decoration shows which customers it attracts (portrait icons with ↑); the Customer Book
  lists each customer's liked tags once discovered (silhouette + hint before).
- So coins spent on decorations come back: rarer customers order more, pay more, tip and give gifts.

## 9. Building the market from scratch (SimCity, cozy)
The market is **built by the player from an almost empty map**. The **terrain is fixed**: the river, the lake, the
beach and the sea, the hills, the old road from the farm. Everything people build is **placed by the player on the
grid**: ground tiles, paths, stalls, stores, restaurants, homes, services, bridges, piers and decorations.

### 9.1 What the player starts with
- The fixed landscape (water, shore, hills, trees on the edges), one dirt road arriving from the farm, and the **ruins**
  the story restores: the old market gate, the broken pier and the temple on the hill (chapters, `section 1`).
- A first area of buildable land around the river mouth; more land opens along the shore as the town level rises
  (land plots bought with coins, like the farm's fields).

### 9.2 What the player places
| Category | Examples | Footprint | Rules |
| --- | --- | --- | --- |
| **Ground tiles** | dirt path, stone path, cobbles, wooden boardwalk, plaza paving, gravel garden, flower beds, grass | 1×1 | painted onto land; paths are where people walk |
| **Water-edge tiles** | boardwalk over shallow water, piers, jetties, stepping stones, steps down to the water | 1×1, 1×2 | only on shore and shallow-water cells; must connect to land |
| **Bridges** | plank bridge, stone bridge, arched taiko bridge | spans 3–8 cells | across the river or lake inlets; both ends on paths |
| **Stalls** | vegetable, sweets, tea, tofu, grilled fish, charms, umbrellas, lanterns | 2×2 | front cell must touch a path |
| **Stores** | fishmonger, rice merchant, general store, the order counter | 3×3 | front on a path |
| **Restaurants** | noodle house, sushi bar, tea house, oyster hut, izakaya-style eatery | 4×4 + seating area | customers sit and eat; serve dishes from the farm's workshops; longer stays, bigger spend |
| **Boat stalls** | floating stalls (舟屋台) | 2×3 on water | moored to a pier or the bank |
| **Homes** | row house, machiya, fisherman's house | 2×3 to 3×4 | residents = daily customers (D70) |
| **Services** | bathhouse, inn, rest pavilion, shrine, town hall, port office | 3×3 to 5×5 | happiness, visitors, unlocks |
| **Decorations** | lanterns, benches, trees, statues, fences, water features, sets | 1×1 to 3×3 | atmosphere and attraction tags (section 8) |

### 9.3 Planning tools
- **Build mode** with a grid overlay; pieces snap to the grid and rotate in 90° steps.
- **Free to move:** moving, rotating or storing anything costs nothing; only buying new pieces costs coins.
- **Blueprint (ghost) mode:** plan a layout in see-through pieces first, then build them when there are enough coins.
- **Copy and paste** a group of tiles or decorations; **undo/redo**; a **day/night preview** to check lanterns.
- **Overlays** (toggle): customer flow along the paths, atmosphere per district, which customers each area attracts,
  happiness around homes, path connections (unconnected buildings glow red).
- **Validity shown live:** green when a piece can stand there, red with an icon for why (no path, on deep water,
  blocks a path, outside owned land).

### 9.4 How the layout matters
- **Paths decide traffic:** customers walk only on path tiles, bridges and piers; stalls on busy paths sell more.
- **Neighbour bonuses:** a tea house next to the sweets stall sells more of both; restaurants near the water get a
  view bonus; homes near services are happier.
- **Districts form by themselves** from what stands there (river street, lakeside, beach, temple hill, port), each
  with its own atmosphere stars and customers.
- **Water is an asset:** waterfront tiles, piers and bridges carry the "water" attraction tag.
- **Town level** from population and happiness unlocks pieces, land, districts, boats and chapters.

### 9.5 Technical
- The market grid (shared with the server later for validation) stores cells as: fixed terrain type (land, shore,
  shallow water, deep water, slope, cliff) plus the placed piece. Placement rules come from each piece's data
  (footprint, allowed cells, needs path at front, water piece or not).
- Customer navigation is rebuilt from path tiles after each change.
- Saving: a list of placed pieces (id, cell, rotation) plus ground-tile layers.

## 10. Currencies and progression
| | Earned | Spent on |
| --- | --- | --- |
| Coins 銭 | day orders and sales, ship orders, shipping | seeds, land, buildings, stalls, boats, decorations |
| Kitsunebi 狐火 | night spirits' orders | spirit buildings, lantern upgrades, boat stalls at night, rare decorations |
| EXP → market level | every order and sale | unlocks goods, workshops, waters, order slots |
| Town level | population + happiness | unlocks buildings, districts, story chapters |

Rough unlock path: level 1–3 fields, first stall, river fishing · 4–6 homes, tea house, workshops, lake · 7–9 boat
stalls, chickens, port and merchant ship · 10–12 sea cove, fishing boat, shipping office · 13+ temple, islet shrine,
legendary visitors.

## 11. What keeps players coming back
- **The Customer Book:** 48 customers to meet, by tier, with stories and liked tags to discover.
- **Regulars' stories** and friendship hearts (D71).
- **The story chapters** and the town visibly waking up (repaired buildings, lights, people, music layers).
- **Rare moments:** a Mythic arrival on a full-moon night, the Legendary visitor once the town is complete.
- **Days with a rhythm:** the day-end report, tomorrow's forecast and the merchant ship's schedule give small goals.
- **Seasons and festivals** with their own goods, decorations and visitors (`seasons.md`).
- **Fishing, tides and the moon** add variety beyond farming.
- **Photo mode and the market tour** to share the town; trading with other players later.
- **Always cozy:** no fail state, Relaxed mode, nothing lost when an order expires.

## 12. The interface
> Icons (D76): simple glowing **line icons** everywhere in the interface; **full painted art** only in detail views
> (cards, catalogue, Customer Book). `ui-localization.md` "Icons: two levels".

- **Icons, not words.** Every item, currency and action has an icon; numbers next to icons.
- **Actions beside what you click** (round picture buttons over the field, the workshop, the shop): plant shows the
  seeds as icons; harvest is one button. Windows only for lists (shop catalogue, storehouse).
- **The HUD:** coins, kitsunebi and level at the top; a round button bar at the bottom (storehouse, build, shop, book,
  goals); the chapter's goals as small cards with icons.
- **Hibi Town's design system** (wood frame, cream, pill buttons by kind, Baloo 2 / Nunito), with rewards flying to
  their counters.

## 13. The world
- Characters at a readable size next to the buildings (a cozy-game scale, not real scale).
- People walk on the streets, bridges and paths only; never on water or through buildings.

## 14. Phases (updated)
0. **Market build mode from scratch** on the fixed terrain: ground and path tiles, water-edge tiles, bridges, placing
   stalls/stores/restaurants/homes/decorations, path-connection rules, free moving, blueprint mode, overlays.
1. Orders with patience rings at the market, the order counter, delivery from the storehouse, speed tips.
2. The day-end report and the weekly report.
3. The river at the farm: fishing spot, traps, first fish dishes; the lake next.
4. Decoration tags, district atmosphere and the customer draw; decoration sets.
5. Boat stalls, the port and the merchant ship; the shipping office.
6. The sea cove, the fishing boat, salt and seaweed.
D70's phases (walking, the bigger farm, the story chapters) continue alongside; D70's fixed "empty lots" are replaced
by free building on the grid (D75).
