# HIBI Market — Game flow (v4, D102, 8 Dec)

**The owner's core, 7 Dec (v3):** the player first builds a stall, grows crops and makes goods, and takes customers'
orders and farms **by hand**. Money and levels upgrade the farm and the market (stalls, stores, restaurants, the tea
shop) and unlock the river, lake and sea at the farm and at the market (boat stalls, ship stalls and crates). Later the
player **hires sellers** (every stall needs one; several per stall allowed) who take orders, and **farm helpers**
(several) who farm and make goods. Money buys seeds, factories, upgrades and decorations; every kind of decoration
raises the chance of rare customers, who place big, expensive orders. Orders have time limits: a taken order that
isn't delivered costs hearts and lowers that customer's chance to come back. Customers only ask for goods available
at the player's level. Each 24-minute day sends a record of income and spending. The farm store sells seeds, trees,
factories and farming items (like Rosa's store in Hibi Town). **The farm plays like Hibi Town's; the market is taking
and delivering NPC orders like Hibi Town's order board, plus decorating.**

**v4 (D102, 8 Dec):** the game alternates between **preparing at the farm** and **running a market session** of up to
24 minutes (sections 2 and 3), customers **queue at the stalls**, and each building shows its sales and a **front
camera** while the market is open. v4 replaces v3 where they differ. v3 replaced v2 where they differ; it keeps the story, building from scratch (D75), decorations drawing customers,
the waters, and the icons (D76).

## 0. Starting a new game
1. **Title screen → New game.**
2. **Name your market and farm** (one name for both, e.g. "Hibi" → ひびの市 and ひびの畑); it appears on the market
   gate sign, the farm sign, the day-end record and the market tour. Allowed: letters in every supported language,
   2–16 characters, a gentle word filter.
3. **Tutorial?** Yes / Skip (can be replayed from the menu; skipping gives the same starting items).
4. **The tutorial** (about 10–15 minutes, Kuroda guides with picture bubbles, very little text). **The player starts
   at the farm:**
   1. *Grandmother's farm:* buy daikon seeds at the farm store, plant, harvest (tutorial crops grow in seconds).
   2. *Make a good:* put rice in the sweets kitchen, collect mochi.
   3. *The market:* switch to the market; build the first stall (vegetables) on a path next to the gate ruin.
   4. *Stock it:* put daikon and mochi on its shelves and set prices (suggested prices pre-filled).
   5. *Open the market:* press the big **Open market** lantern; the first customers queue and buy.
   6. *Look closer:* tap the stall: its sales list and the **front view** camera.
   7. *A special request:* Grandma Fumi asks for 3 daikon; deliver it before her ring runs out.
   8. *End the market:* when the shelves are empty, **End market**; the **market report** explains income and
      spending. Back at the farm, free play begins (chapter 1 goals).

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

## 2. The loop: prepare at the farm, then run the market
```
 ┌─────────── FARM (no time limit) ────────────┐      ┌──────── MARKET SESSION (up to 24 min) ────────┐
 │ grow · raise · catch · make goods           │      │ customers arrive, queue at stalls and buy     │
 │ build and upgrade the farm                   │ ───► │ special requests with time limits              │
 │ stock the stalls' shelves, set prices        │ Open │ watch sales, restock, serve, decorate          │
 │ build and decorate the market (build mode)   │market│ day → ōmagatoki → night (spirits) → dawn       │
 └──────────────────────────────────────────────┘      └───── ends at 24 min, or early ─────┬──────────┘
          ▲                                                                                   │
          └──── coins · EXP · 狐火 · hearts → seeds, factories, stalls, staff, decorations ◄── MARKET REPORT
```
- **The farm is the preparation time.** It has no time limit: crops, animals and workshops run on real timers as in
  Hibi Town, and the player can farm, cook, build and decorate as long as they like.
- **The market opens when the player is ready** (the **Open market** lantern at the gate). One opening = **one market
  day**.
- **After the market**, the report, then back to the farm to prepare the next one.

| Stage | The player does | Unlocks |
| --- | --- | --- |
| **1. By hand** (levels 1–5) | farms and cooks, stocks every shelf, serves every queue and request | more stalls, the tea shop, more land, first factories |
| **2. Growing** (levels 6–12) | stores and restaurants, decorations for rarer customers, **the river, lake and sea** | the first **hires** |
| **3. Running a town** (13+) | several sellers per stall and several farm helpers; planning, rare customers, the story | ship stalls, districts, the temple, legendary visitors |

## 3. The market session (up to 24 minutes)
### 3.1 Before opening: set up each stall (D111)
Tap a stall, store or restaurant (at the farm's market view or before opening) to open its **setup card**:
| Setting | What the player chooses |
| --- | --- |
| **Goods** | which goods this place sells today, from the goods its type can sell and the player has unlocked (a stall of a given type shows only its goods; restaurants pick **dishes for the menu**) |
| **Quantity** | how many of each good to put out for this market, with a slider or − / + / Max; limited by the storehouse stock and the place's **capacity** |
| **Price** | suggested price pre-filled; lower sells faster, higher pays more but picky customers skip it |
| **Order** | which good goes on the front shelf (sells first) |

- **Capacity by level** (data, tunable): lv1 3 goods × up to 10 each · lv2 4 × 20 · lv3 5 × 30 · lv4 6 × 40;
  restaurants: lv1 2 dishes × 8 portions … lv4 5 × 30.
- The chosen quantities are **reserved** from the storehouse for this market; what isn't sold goes back after the
  report.
- The card shows the **expected income** if everything sells, and how long the stock may last at the expected traffic.
- **Shortcuts:** "Same as last market", "Fill from storehouse" (fills to capacity with what's in stock), "Clear".
- While the market runs, the player (or the sellers) can **raise quantities or add goods** from the same card; sellers
  restock only up to the quantities the player set.
- When a place sells everything it was given, it shows a **Sold out** sign; when every place is sold out, the game
  suggests **End market** (section 3.4).
- A **preview** shows which customers are likely today (weather, moon, festival, decorations).

### 3.2 While the market is open
- **Time:** the session lasts **at most 24 real minutes**: morning, noon, afternoon, golden hour, **ōmagatoki**
  (about minute 14: lanterns, floating lanterns, the spirit boats), night (spirits), dawn. A clock ring on the HUD
  shows the time left.
- **Customers** (residents, visitors, ferry travellers by day; spirits by night) walk the paths, choose a place by
  what it sells, its price, atmosphere and their likes, and **line up in a queue in front of it**.
- **Queues:** customers wait in line on the path in front of the counter (restaurants: they wait for a free seat).
  The seller (or the player, by tapping the counter, in stage 1) serves the first in line: the customer picks goods
  from the shelf, pays, and leaves happy (picture bubble). Restaurants: the customer sits, eats, pays.
  - Serving speed comes from the number and level of sellers; more sellers open more counter windows.
  - Each customer has a **queue patience**; if the line is too slow they leave with a small sad bubble (no hearts lost,
    but the place's atmosphere rating dips a little for this session).
  - Long queues are shown with a small icon over the stall so the player can help or move goods.
- **Restocking:** the player (or sellers, automatically) moves goods from the storehouse to emptying shelves; the
  farm keeps producing during the session, so new harvests can be brought in.
- **Special requests** (section 4) appear above some customers' heads: regulars and rarer customers.
- **Building and decorating stay possible** during the market (build mode pauses customers near the edited spot).

### 3.3 Looking closer: a building's live view
Tap any stall, store or restaurant during the market:
| Tab | Shows |
| --- | --- |
| **Sales** | a live list: time, customer portrait (tier colour), goods, price; totals for this session; best seller |
| **Stock** | each shelf slot with what is left; restock buttons |
| **Queue** | how many wait, average wait, customers who left |
| **Staff** | sellers working there, their speed and mood |
| **Front view** | the camera moves to a **front shot of the building** at eye level: the counter, the seller, the queue, steam and lanterns; the player can stay and watch (a cozy "watching the shop" moment); a button returns to the market view |
The front views are also used by photo mode.

### 3.4 Ending the market
- The session ends **automatically at 24 minutes** (dawn), **or early** with **End market**:
  - always available from the HUD (one confirm);
  - **suggested automatically when every shelf in the market is empty** and the storehouse has nothing left that the
    open places sell ("Everything is sold out! End the market?").
- Customers still in line finish their purchase; then the **market report** (section 6).
- Ending early skips the rest of the day: if the player ends before ōmagatoki, no spirits come that day.

## 4. Special requests (orders with a time limit)
During a market session, besides normal queue purchases, **regulars and rarer customers bring special requests**.

### 4.1 Taking an order
- A regular or a rarer customer walks up with an **order bubble**: line icons of 1–3 goods with amounts, the reward (coins,
  EXP, sometimes kitsunebi) and the **time it allows**.
- The player taps the customer and chooses **Take** or **Not today**. Declining costs nothing (the customer smiles and
  shops walk-in instead).
- **Taken orders** go to the order list (slots: 3 at the start, up to 8 with upgrades) and their **patience ring**
  starts.
- **Deliver** when everything is in the storehouse: coins, EXP and **a heart** fly up; fast delivery adds a **speed
  tip**.

### 4.2 When a taken order runs out
- The customer leaves with a sad bubble. No coins are lost, but:
  - that customer **loses a heart** (friendship, D71);
  - their **chance to come back is lower** for the next few game days;
  - for rare customers, a lost order also lowers the **chance of rare visits** in that district for a day.
- Hearts come back by delivering their next orders. **Relaxed mode** (setting) doubles every time limit.

### 4.3 What customers ask for
- **Only goods the player can make at their current level** (unlocked crops, goods, catches and dishes) and only for
  **stalls the player has built** (Hibi Town's rule: orders ask for items you can make at your level).
- Quantities fit the item's value (cheap crops in bigger numbers); an order pays **about 50% more than selling the
  items**, plus a small bonus and EXP (Hibi Town's balance).
- Rarer customers ask for more, rarer and more expensive goods (workshop dishes, seafood, festival items) and allow
  more time:

| Customer tier | Goods | Time allowed (real) | Pays |
| --- | --- | --- | --- |
| Common | 1–2 crops or simple goods | 3–4 min | ×1.0 + order bonus |
| Uncommon | 1–2 goods | 3–5 min | ×1.15 |
| Rare | 2–3 incl. a dish | 4–6 min | ×1.3 + tip chance |
| Epic | 2–3 dishes or seafood | 5–7 min | ×1.5 + tip + gift chance |
| Mythic | 3 special dishes | 6–8 min | ×1.8 + tip + gift |
| Legendary | 3–4 finest goods | 8–10 min | ×2.5 + a unique gift on the first visit |

### 4.4 Other orders
| Kind | Where | Time | Notes |
| --- | --- | --- | --- |
| Queue purchases | every stall, store and restaurant | the session | the main way goods sell (section 3.2) |
| Regulars' requests | their favourite stall | longer | story and hearts (D71) |
| **Crate orders** | the port, the merchant ship | 1–3 game days | fill every crate for big coins, EXP and rare items |
| **Ship stall orders** | ship stalls at the port | 1 game day | bulk goods for far towns |
| Festival orders | festival stalls | the festival | seasonal goods |

## 5. Staff: sellers and farm helpers
Unlocked in stage 2; hired with coins and paid a **daily wage** (shown in the day-end record).

### 5.1 Sellers (market)
- **Every stall, store and restaurant needs at least one seller to open** for walk-in sales; until then the player
  runs it by hand (takes its orders, restocks).
- **Several sellers per place** (1 at lv1–2, up to 2 at lv3, 3 at lv4): more sellers = more customers served at once
  and orders taken automatically.
- What a seller does: serves the queue at their counter, restocks shelves from the storehouse during the session, and
  **takes Common and Uncommon special requests** and delivers them when the goods are in stock. Rare and above always come to the player (the fun part).
- The 12 named stall sellers of the cast are the head sellers; each has a favourite stall where they get a bonus.

### 5.2 Farm helpers
- **Several helpers**, each assigned to a job: fields (plant and harvest), animals (feed and collect), a workshop
  (keep its queue running from the storehouse), a water (fishing, traps, nets), gathering.
- The 6 farm workers of the cast and the 8 tsukumogami helpers are the helpers; tsukumogami are cheap and do one small
  job each (the broom sweeps and keeps atmosphere up, the watering can waters, the basket carries…).
- Helpers follow simple rules set by the player (e.g. "keep 20 daikon in stock", "always replant the same crop").

### 5.3 Staff growth
- Staff **level up** with work: faster, carry more, better tips; a level-up shows their happy face.
- **Friendship hearts** with staff unlock their small stories and a personal bonus.
- Too many staff for the income shows in the day-end record (wages vs income), so hiring is a real choice.

## 6. The market report (日報)
- Shown when a market session ends (at 24 minutes or early), as a paper scroll (one tap closes it).

| Income | Spending | Result |
| --- | --- | --- |
| queue sales, special requests, tips, crates and ship stalls, kitsunebi | staff wages, seeds and trees bought, factory and building purchases, upgrades, decorations, land (since the last report) | **profit of the market day**, compared with the last one |

- Plus: customers served by tier and by place, queue walk-aways, requests delivered / expired, hearts won and lost,
  best seller and best place, sold-out times, new Customer Book pages, atmosphere stars, and **the next market**:
  weather, tide, moon, festival, the ship's arrival, a hint about a rare visitor.
- A short **highlight**: the front view of the best stall at its busiest moment.
- Every 7 market days: the **weekly record** with a small chart. No streak penalties, no login pressure.

## 7. The farm (like Hibi Town's)
- Fields (land bought plot by plot), rice paddies, orchards, chickens and cows, feed mill, workshops (sweets kitchen,
  tea roaster, tofu press, bakery…), farmhouse and storehouse, decorations; Hibi Town's rules for growing, animals,
  factories with queues, fruit trees, gathering and build mode (`world.md` section 4.2).
- Tools by tap or drag (no avatar), as in Hay Day.

## 8. The farm store (like Rosa's in Hibi Town)
A general store at the farm gate, run by **Tama** (farm cook) or a new shopkeeper later:
| Section | Sells |
| --- | --- |
| Seeds | every crop unlocked at the player's level |
| Trees and bushes | persimmon, yuzu, ume, nashi, mikan, apple, tea bushes |
| Factories | workshops and their upgrades (sweets kitchen, tea roaster, tofu press, noodle bench, smokehouse, salt house…) |
| Farming items | fertilizer (speeds a crop), animal feed, fishing bait, traps and nets, seaweed lines, oyster rafts, tools |
| Animals | chickens, cows, coop and barn upgrades |
| Decorations | farm decorations (scarecrows, rice racks, lanterns…) |
| Sell | the player can sell surplus goods here at base price (orders always pay more) |

## 9. Unlocking the waters
The river, lake and sea are visible from the start but **locked**: each opens at a level and for coins, at the farm
(fishing, traps, plots, boats) and at the market (piers, boat stalls, the port).

| Water | Level | Cost | Farm | Market |
| --- | --- | --- | --- | --- |
| River | 4 | low | fishing spot, traps, watercress | river piers, the first boat stall |
| Lake | 8 | medium | fishing, clams, lotus plots | lakeside boardwalk, tea house on stilts, more boat stalls |
| Sea | 12 | high | seaweed lines, oyster rafts, salt pans, the fishing boat | the port, the merchant ship and crates, ship stalls |

## 10. The farm's waters: river, lake and sea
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

## 11. Building the market from scratch (SimCity, cozy)
The market is **built by the player from an almost empty map**. The **terrain is fixed**: the river, the lake, the
beach and the sea, the hills, the old road from the farm. Everything people build is **placed by the player on the
grid**: ground tiles, paths, stalls, stores, restaurants, homes, services, bridges, piers and decorations.

### 11.1 What the player starts with
- The fixed landscape (water, shore, hills, trees on the edges), one dirt road arriving from the farm, and the **ruins**
  the story restores: the old market gate, the broken pier and the temple on the hill (chapters, `section 1`).
- A first area of buildable land around the river mouth; more land opens along the shore as the town level rises
  (land plots bought with coins, like the farm's fields).

### 11.2 What the player places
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
| **Decorations** | lanterns, benches, trees, statues, fences, water features, sets | 1×1 to 3×3 | atmosphere and attraction tags (section 12) |

### 11.3 Planning tools
- **Build mode** with a grid overlay; pieces snap to the grid and rotate in 90° steps.
- **Free to move:** moving, rotating or storing anything costs nothing; only buying new pieces costs coins.
- **Blueprint (ghost) mode:** plan a layout in see-through pieces first, then build them when there are enough coins.
- **Copy and paste** a group of tiles or decorations; **undo/redo**; a **day/night preview** to check lanterns.
- **Overlays** (toggle): customer flow along the paths, atmosphere per district, which customers each area attracts,
  happiness around homes, path connections (unconnected buildings glow red).
- **Validity shown live:** green when a piece can stand there, red with an icon for why (no path, on deep water,
  blocks a path, outside owned land).

### 11.4 How the layout matters
- **Paths decide traffic:** customers walk only on path tiles, bridges and piers; stalls on busy paths sell more.
- **Neighbour bonuses:** a tea house next to the sweets stall sells more of both; restaurants near the water get a
  view bonus; homes near services are happier.
- **Districts form by themselves** from what stands there (river street, lakeside, beach, temple hill, port), each
  with its own atmosphere stars and customers.
- **Water is an asset:** waterfront tiles, piers and bridges carry the "water" attraction tag.
- **Town level** from population and happiness unlocks pieces, land, districts, boats and chapters.

### 11.5 Technical
- The market grid (shared with the server later for validation) stores cells as: fixed terrain type (land, shore,
  shallow water, deep water, slope, cliff) plus the placed piece. Placement rules come from each piece's data
  (footprint, allowed cells, needs path at front, water piece or not).
- Customer navigation is rebuilt from path tiles after each change.
- Saving: a list of placed pieces (id, cell, rotation) plus ground-tile layers.

## 12. Decorations draw customers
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

## 13. Currencies and progression
| | Earned | Spent on |
| --- | --- | --- |
| Coins 銭 | orders, walk-in sales, tips, crates, ship stalls | seeds, trees, factories, land, waters, buildings, upgrades, staff wages, decorations |
| Kitsunebi 狐火 | spirits' orders at night | spirit buildings, lantern upgrades, night boat stalls, rare decorations |
| EXP → level | every order, harvest, product, catch | unlocks goods, buildings, waters, order slots, staff |
| Hearts | delivered orders (lost when a taken order expires) | customers' stories, return chance, gifts |
| Town level | population + happiness | districts, story chapters |

## 14. More ideas to make it fun
- **Daily special:** one stall each day has a "today's special" (a good that pays double), shown in the morning.
- **Market fair (weekly):** every 7th day is a fair: more customers, festival music, a fair-only decoration to win.
- **Rush hours:** lunchtime and ōmagatoki bring crowds; staff and decorations shine here.
- **Recipes to discover:** combining goods in workshops unlocks new dishes; the Customer Book shows who loves them.
- **Spirit favours:** a happy Mythic spirit grants a one-night blessing (crops grow faster, fish bite more).
- **Weather and tides** change what sells and what you catch.
- **Collections:** the Customer Book, the fish book, the recipe book, decoration sets: each with completion rewards.
- **Achievements and titles** shown on the market sign.
- **Photo mode and the market tour** to share your town.

## 15. What keeps players coming back
- Building their own market from scratch and seeing it fill with life.
- The rhythm of days: orders, the day-end record, tomorrow's forecast and ship.
- The Customer Book: 48 customers to meet, rare visits to chase, regulars' stories.
- Growing from doing everything by hand to running a town with a staff they know by name.
- Seasons, festivals, the waters and the story chapters.
- Always cozy: no game over, declining is free, Relaxed mode.

## 16. The interface
> Icons (D76): simple glowing **line icons** everywhere in the interface; **full painted art** only in detail views
> (cards, catalogue, Customer Book). `ui-localization.md` "Icons: two levels".

- **Icons, not words.** Every item, currency and action has an icon; numbers next to icons.
- **Actions beside what you click** (round picture buttons over the field, the workshop, the shop): plant shows the
  seeds as icons; harvest is one button. Windows only for lists (shop catalogue, storehouse).
- **The HUD:** coins, kitsunebi and level at the top; a round button bar at the bottom (storehouse, build, shop, book,
  goals); the chapter's goals as small cards with icons.
- **Hibi Town's design system** (wood frame, cream, pill buttons by kind, Baloo 2 / Nunito), with rewards flying to
  their counters.

## 17. The world
- Characters at a readable size next to the buildings (a cozy-game scale, not real scale).
- People walk on the streets, bridges and paths only; never on water or through buildings.

## 18. Phases (v4)
0. New game, naming, the tutorial starting at the farm (section 0).
1. Market build mode from scratch (section 11, D75).
2. **The market session:** stocking shelves and prices, Open market, the 24-minute clock, customers choosing places,
   **queues** and serving, restocking, End market (early or sold out) (section 3).
3. **The building live view:** sales, stock, queue, staff tabs and the **front view camera** (section 3.3).
4. The market report with income and spending (section 6).
5. Special requests with time limits and hearts (section 4).
6. The farm store and the farm like Hibi Town's (sections 7–8).
7. Staff: sellers per counter and farm helpers, wages, jobs (section 5).
8. Decorations draw customers (section 12) and rarity (`rarity.md`).
9. Waters unlock: river → lake → sea at the farm and the market (sections 9–10); boat stalls, the port, crates, ship
   stalls.
10. Icons (D76), the story chapters (section 1) and the extras (section 14) alongside.
