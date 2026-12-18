# Game flow v5: the market that never closes (10 Dec)

The owner (10 Dec): "the market will keep open day and night, not opened by the player; the time in the game keeps
running; the customers in the market depend on the stalls, the homes, the decorations — the more, the more customers
come. The player takes orders by hand or serves customers at a stall by hand until they upgrade or hire a seller, who
is paid every day. In stalls, stores and restaurants, set the price and quantity, and fill them any time. What
customers want depends on the weather and the season (rain: umbrellas), and the weather tips tell the player what to
prepare. Materials are collected like Hay Day. The player's flow: on the farm make crops and goods, sell them in the
market, take the money to upgrade, open more stores, rent more land, build more, open the boats and the sea, add
decorations — like Sim and Hay Day."

Decisions the owner made (10 Dec):
- A game day stays **24 real minutes** (GameClock: one real second is one game minute).
- **While the game is closed**, the market sells only through **hired sellers** (from their stalls' stock, and they
  are paid their wages). Without sellers the stalls wait for the player.
- **Materials like Hay Day:** random drops and gathering in the Forest (polish-01, D292). The market's land has no obstacles (D295).
- **At each day's end** a small summary toast (earned, sold, wages) with the full report in the ledger. Play never
  stops.

Replaces the market sessions of v4 (D102: the player opened the market for 24 minutes, then the report, then back to
the farm).

## The loop

Farm (crops, animals, workshops) → goods in the storehouse → stalls, stores and restaurants stocked → customers buy
(by hand, or by sellers) → coins → upgrades, new buildings, land, waters and boats, decorations → more customers.

## Phases

**A. The market never closes (first).**
- A market day is the game clock's day (midnight to midnight, 24 real minutes). It starts by itself; there is no
  Open or End market button. The sign at the bottom left shows the day and the time.
- At each day's end, by itself:
  - the sellers' wages are paid (as much as the purse holds, no debt);
  - the day's record is kept and a fresh one starts;
  - a toast tells the day's takings, sales and wages, with the report one tap away.
  - Goods stay on the shelves (nothing goes back to the storehouse); orders run on their own timers.
- Days missed while the game was closed are closed one by one (at most 3 records), with the away sales: only stores
  with sellers sell, and the sellers' wages are paid.
- The light follows the running clock (no more session hour).
- **How many customers:** the crowd and how often people arrive grow with the town:
  - homes (residents);
  - stalls, stores and restaurants;
  - decorations (atmosphere).
- The tutorial's "open the market" step passes by itself.

**B. Serving.**
- Without a seller, customers queue and the player serves them (tap the line), as now. Orders are taken by hand.
- A hired seller serves by themselves and is paid every day.
- Open question for the owner: should a stall's top level also serve slowly on its own ("till upgrade")?

**C. Shops any time.**
- Price (lower, suggested, higher) and setup (which goods, how many) can be changed at any moment, from the building's
  window. The shelves are filled from the storehouse whenever the player likes.

**D. Weather and season decide what sells.**
- Each family of goods has a demand that rises or falls with the weather (rain: umbrellas, hot noodles and oden;
  snow: oden, sake, charms; clear summer days: fans and kites, goldfish; blossom: dango and sake; autumn leaves:
  sweet potato and tea) and the season.
- Customers choose the wanted goods first and pay a little more for them.
- **Weather tips:** the next hours' weather (drawn per real hour, so it can be told in advance) and what will be
  wanted, shown on the HUD and in the store windows.
- **Weather and where customers eat (polish-02 #39, D326):** rain and snow close the stalls' open-air seats (customers
  with an umbrella still eat outside; an umbrella shop in town means more carry one); the others sit only on benches by
  a covered place (a rest pavilion) and, without one near the stall, wait less in line. Heat: shade (trees, the
  pavilion) and cool places (water pieces) keep them; without shade or a fan they eat faster and leave sooner. Cold:
  covered or warm places. Wind: light seats can't be used. All in `data/weather_rules`; a tips card when it changes.

**E. Materials, Hay Day style.**
- **Random drops:** harvesting, making goods and serving customers sometimes drop a material (planks, nails, rope,
  stone; land deeds for renting land), more for longer jobs.
- **Obstacles:** new land has rocks, logs and bamboo clumps. Clearing one takes a tool (axe, saw, pickaxe), dropped
  or bought, and gives materials and a little XP.
- **Uses:** the storehouse, stall and building upgrades, and land rent, need materials as well as coins.
- **Gathering** happens in the Forest, a third place reached from the farm (D292): wood, stone, bamboo, yomogi herbs,
  matsutake, and beetles with the insect net; spots grow back. The farm's old spots are gone. Iwao's tool shop on the
  farm sells the kept tools (cleaning tool, insect net) and the farming items.

Built: A (D219), B and C (D220), D (D221), E (D223). The HUD was made calmer alongside (D222).

## The sea and the fishermen (polish-02 #32–#36, D337–D340)
- The port at the sea's edge: a stone quay, two jetties; the sengoku-bune trade ships lie alongside.
- The trader ship brings goods from other lands (porcelain, silk, glassware, brown sugar) for coins; the new Imported
  goods store (Town level 10) sells them on. The cargo ship takes the player's goods abroad (export crates).
- While the cargo ship is away, the fishing boats come home and sell sea bream and nori: the sea's fish come from the
  sea, never the fresh-water pond.
- The fishermen sit on the banks and really fish; each plot by the water the player owns can have one more (hired).

## The farmhouse (polish-03 #29, D352)

- Twice the old house (20 × 12 m and its engawa), nine rooms. A new house has the kitchen, living room, bedroom,
  bathroom and engawa; **Make it bigger** (the bar, like Hibi Town's house) opens the entrance and the tea room
  (2,000 coins, Town level 4), the study and the guest room (5,000, level 7), then the storeroom (10,000, level 10).
  A room not open yet lies dark; furniture can't stand in it.
- No text inside (no room names, no hint line, no first-time card): only the reason a piece can't stand somewhere.
- 27 pieces, each with its own picture: 13 redrawn, 14 new. Five glow and light the room round them (andon, lantern
  stand, candle stand, firefly cage, the kamado); six move (wind chime, goldfish, pendulum clock, beckoning cat,
  the sleeping cat's tail, the fireflies). **Lights on / off** on the bar switches the room lamps and glowing pieces;
  it is kept in the save.

## Build mode: one for the farm, the market and the farmhouse (polish-03 #4–11, D345)
- Entering it, only the build bar is on screen. Bottom left: Place…. Bottom right: Undo, Redo, Discard, Done.
- Build only turns build mode on (no window opens; D376). Place… is one window: Owned first, then the shop's
  sections, the place's own: the farm has Decorations, Trees, Factories, Animal pens and Land; the market has Paths,
  Water edge, Bridges, Stalls, Stores, Restaurants, Boats, Homes, Services and Decorations; the farmhouse has its
  Shop. A shop card opens the quantity pop-up; "Buy" pays at once and the things wait in Owned. No cart (D376),
  except the farm's plots, still bought as they are set down and paid on Done.
- An owned card takes one in hand: its footprint is green, red where it can't stand (the market shows the reason
  beside the mouse). The × over it stops placing. After it is set down the next stays in hand (D378): green while one
  is left, red at none ("None left: Buy one more"); Buy one more beside Place… pays at once. The coins stand top left
  while building and in Place…'s title row.
- A placed thing is chosen by clicking its model, not its footprint (D376); a path or plaza tile by its cell.
- A click on a placed thing: Move, Put back, Sell (50%), Destroy. Trees: Move, or Clear with the cleaning tool for
  half back. Plots and buildings: Move.
- Sell asks "Sell it?" and sells at once for half (D380). Everything else waits for Done. Discard asks, then puts everything back. Done asks "Keep your changes?", or with a cart,
  lists it (item, quantity, price, total) to Pay and keep, Don't buy (the pieces placed from the cart go, the rest
  stays) or go Back. The whole cart is one request (`pay_build_cart`); sales and removals happen on Done too.
- Outside build mode a shop only buys into the inventory; it never opens build mode. Saplings are planted the same
  way: from Owned, with the shop opening on Trees.
- Leaving the place closes build mode, keeping the changes and dropping the unpaid cart.

## The chapters are the tutorial (polish-03 #35–36, D348)
There is no separate tutorial (no question on a new game, no Tutorial in the menu). The chapters teach the game:
- Chapter 1 is quick: plant 2, harvest 2, make mochi. While it lasts (a new game's `quick_start`), crops, workshop
  jobs and stall cooking finish in seconds.
- Chapter 2 is in a sensible order: place the vegetable stall, put 5 goods in a stall, sell 5, then build the sweets
  store.
- Goals already done reward at once (polish-02 #9/#13).
- `tests/unit/test_chapter_order.gd` checks every chapter's order: no goal needs what only a later goal gives, and
  what a goal asks to build opens by then.

## Skills (polish-03 #24, D350)
- Each Town level from 2 gives one skill point (`GameState.skill_points()`). The level-up card says so.
- The Town level card opens Your town, which now has Skills and Stats tabs beside the overview. A dot on Skills shows
  while a point is waiting.
- Six branches of three tiers (data/skills): Farming (crops faster), Orchard (fruit faster), Animals (ready sooner),
  Market (customers wait longer, stalls serve faster), Crafting (factories and the craft table faster), Gathering
  (more from each find, tools last longer). A tier needs the one before it.
- The rules apply every effect (`MarketRules.skill_bonus`): crop growth, fruit, animals' time, factory jobs, tool wear
  and forest yields. Customers' patience and stall serving read it from the same rule.
- Stats: every skill's bonus, the customers' wait and a stall's sale time, staff by role with their speed, the
  sellers, and the uses left on each tool.

## Books (polish-03 #37, D357)

Menu → Books has a section for each kind of thing to collect: Harvest Book, Trees and plants (planted), Animals (farm
pens bought, wild animals caught in the forest), Forest finds, Sea and river fish, Recipe Book, Crafted items (the
craft table), Imported goods (bought from the trader ship), Decorations (market pieces and farmhouse furniture
placed), Rare customers (met). A page is found once it has happened; half a section and the whole pay as before.

## Polish-04 changes (D361–D375)
- **Chapter 1:** Till a plot with the hoe → Plant 2 crops → Plant rice in a paddy → Harvest 2 fields → Make mochi.
  The chapter card's "?" gives the next step and points at the building, field or button it is done at.
- **Levelling:** 500 × n^1.6 XP a level (about 20–30 minutes for level 2); a harvest gives its crop's XP once.
- **Build mode (farm and market only):** Place… opens on what you own, the shop's sections below it (bought at once:
  D376); pick one and place it (right click or Esc lets go; it stays in hand to place more, red when none is left); each thing placed this session has a small ✕; clicking a placed thing
  shows a green footprint and small buttons over it (✕, Move, Sell, Put back); beside Place… the thing in hand and
  Buy one more; Save keeps it all and stays, Done and Discard ask. Planted trees can be moved; Tama's Trees →
  Plant trees is a build mode for trees only.
- **The farmhouse:** the room first (Build, Lights, turn, Leave); Build is its own build mode with a Rooms panel
  (floor and wall designs, Make it bigger).
- **HUD:** Orders, Quests, Shop, Build stacked bottom right; the burger also holds the Storehouse and the Collection
  book; the Map button bottom left; a "!" on the Town level card while skill points wait.
- **Skills:** a tree like Diablo 4's: 54 nodes in six branches, ranks, links, points in a branch to go deeper.
- **Rush:** every timer (each making place, fields, pens) with one fixed Rush button.
- **Make:** the job shows on its place at once (pending), then its timer once accepted.

## Market events: thieves (D1117, docs/events.md)
From Town level 5, 3–6 times a game day between 07:00 and 17:00, a thief comes to a stocked stall while the player is
at the market, steals a few goods from it and runs; clicking fills its catch meter (the goods back and a bag of
loot), or it gets away with what it took. Nothing happens while the game is closed or the player is elsewhere.

## Market events: giant spirits (D1126–D1154, docs/events.md)
From Town level 8 a giant comes every night at a random hour (19:00–22:30 or 00:00–03:30), shown in the forecast
(click the clock) and told at dusk and 30 minutes before (with a tip: build a shrine or the temple in its way). At the
market in its window it walks in (about 35 s); no customers come and those near it run. Its meter over its head shows
how full it is and its time left (about 2.5 minutes). Click a good in the small tray to throw it (it stands still to
eat); no food: click the giant itself, slowly. While under 60% full it roams the market smashing every building and
service it reaches; smashed ones are repaired by clicking them (coins, planks, nails). Near a shrine or the temple, a
glowing bell over it rings to push the giant back. Full in time: the grand pack; 60% or more when its time is up: the
fine pack; less: the normal pack. Lanterns and braziers slow it; a defended town turns calm nights' giants away. The
weather changes 2–4 times a game day (the forecast shows 7 days).
