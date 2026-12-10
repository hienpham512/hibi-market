# Request (owner, 10 Dec 2026, night): the overnight list

The owner is asleep and wants as much of this done as possible by morning. **Work through it without stopping for
approval**, in the priority order of section 4. Make your own decisions where the list leaves room (the decisions
already taken are in section 2), record each in `docs/decisions.md` (next number after the last), commit after every
item on the current branch, keep `HANDOFF.md`'s "Start here" block current, and **never let performance slip**
(section 5). Stop only for something irreversible (deleting the owner's art, history rewrites, pushing or merging).

Read first: `CLAUDE.md`, `HANDOFF.md` (Start here), `docs/game-flow-v5.md`, `docs/economy.md`, `graphify-out/GRAPH_REPORT.md`
(use `graphify query` before reading code), `docs/art-bible.md`, `docs/rarity.md`, `docs/cast.md`.

## 1. The owner's list (verbatim intent, grouped)

### General
1. **Remove all floating text over objects** (labels hovering over buildings, crops, props): it looks bad. Use the
   glowing line icons (D76) only where needed, and tooltips or the tap card for words.
2. **NPC name plates:** the background must fit the text (padding around the text, no overflow); long names in every
   language must fit (measure the text, then size the plate; shrink the font a step before truncating).
3. **Currency:** decide the night currency (decision in section 2.1).
4. **Notifications:** a notification system (section 2.5).
5. **Achievements book** (section 2.6).
6. **Stories for every NPC:** tapping any NPC shows a story line, not only orders (section 2.7).
7. **Buttons:** fix the HUD button positions so they make sense and take less screen; a **hide-all-UI** toggle to just
   watch and play (section 2.8).

### Farm
8. **Land signs outside the fence:** the sign to buy plots stands outside the field's fence and buys plots inside it;
   after all 25 field plots, the player can **buy more plots and place them anywhere free on the farm**.
9. **Rice plots** the same: the sign outside the paddy area; buy as many as wanted.
10. **Free rotation:** every decoration and tree can turn 360° when placing (15° steps, free with a modifier key).
11. **Farmhouse with an interior:** see it inside and outside (front view); open rooms (kitchen, bedroom, living room,
    bathroom, engawa); the player decorates the rooms with furniture (Hibi Town's farmhouse is the model).
12. **More goods** to make and sell (section 2.2 decides farm vs stall).
13. **Food dishes are stall recipes, not factories:** ramen, sushi, takoyaki, gyoza and similar are cooked **at their
    stalls** from farm ingredients; the vegetable stall sells produce only; remove the factories that make such dishes
    (section 2.2).
14. **More ponds.**
15. **The farm land can be expanded** (new land areas, not only plots).
16. **Seasonal crops** and **rare seeds and trees** that drop randomly from delivered orders and customers (rare
    customers give a better chance) (section 2.3).
17. **Rare customers always bring a long order** with a bigger benefit (section 2.4).
18. **Grass everywhere:** the farm ground is full grass, including under factories; buildings sit on it and cover only
    their footprint.
19. **NPCs walk on water at the farm:** fix; they use bridges and paths only.
20. **Redraw the tree base plots** (the green circles under trees, farm and market): replace with a natural base
    (soft soil and moss blend, a few roots and fallen leaves) or none.

### Market
21. **Lamps by the lake** so the lakeside isn't dark at night (lantern posts with warm pools of light; keep the light
    budget, section 5).
22. **Homes:** when a home is placed, show **who moved in** (portrait card + name); tapping a home shows its info
    (residents, their hearts, needs, what they like).
23. **The pharmacy** is a story point, and the player can deliver goods to it (herbal requests).
24. **The guard post (番所, bansho)**, the Edo-period equivalent of a police box: the player returns lost items here
    (like Hibi Town's lost and found). NPCs sometimes drop belongings; they appear **glowing** at random spots on the
    map; picking one up and returning it gives hearts with its owner and a reward.
25. **NPC fishermen** fish at the lake and rivers; the player can buy fish from them cheaply.
26. **The boat store** is too small: redraw it bigger and more beautiful.
27. **The sea and ships:** when the sea opens, the port has a **cargo ship to load crates**, and a **trader ship**
    that brings goods from other lands and rare seeds. Both **come and go on a schedule**; a notification **5 minutes
    before a ship leaves** and **when it comes back** (section 2.5).
28. **Land rent office in the market** (section 2.9).

### Free additions (Claude's choice, keep them small and cozy)
- Seasonal events tied to the new seasonal crops.
- More decoration sets for the new buildings (pharmacy herbs set, harbour set).
- A "town news" board near the gate listing today's weather tip, ships and festivals.

## 2. Decisions taken for the owner (record as decisions)

### 2.1 Currencies
- **Coins (銭)** stay the main currency for everything.
- **Kitsunebi as a night-only currency is retired.** It becomes **心付け Kokorozuke ("tips")**: a special currency
  that **any customer may give at random** when served or when an order is delivered: Common rarely, rarer tiers more
  often, spirits at night a little more. Each tip shows a notification ("Lady Byakko left you 3 心付け").
- Kokorozuke buys special things: rare seeds and trees, rare decorations, the trader ship's foreign goods, and a few
  premium upgrades. **Never sold for real money.**
- Migration: existing kitsunebi in saves convert 1:1 into kokorozuke; every text, icon and the report change name.

### 2.2 What the farm makes vs what stalls cook
**Rule: if it keeps or is an ingredient, the farm makes it; if it's eaten hot or fresh at the counter, the stall
cooks it.**
| The farm makes (workshops) | Stalls and restaurants cook (stall recipes) |
| --- | --- |
| rice, flour, buckwheat flour, tofu, aburaage, miso, soy sauce, dashi (kombu + bonito), noodle dough, mochi, sweet bean paste, pickles (takuan, umeboshi), dried and smoked fish, salt, tea leaves (sencha, matcha powder), milk, butter, honey, eggs, juices, sake lees | **noodle stall:** ramen, soba, udon · **sushi stall:** nigiri, maki, onigiri · **takoyaki stand:** takoyaki · **gyoza stall:** gyoza · **yakitori stall:** yakitori · **okonomiyaki stall:** okonomiyaki · **tempura stall:** tempura · **sweets stall:** dango, taiyaki, warabimochi · **tea house:** brewed tea, matcha with wagashi · **grilled fish stall:** grilled ayu, sea bream · **oden cart (winter)** · **kakigori stand (summer)** · restaurants: set meals |
| The vegetable stall sells raw produce only. | Each stall has a **recipe list**; a dish needs its ingredients from the storehouse and a short cook time at the stall (done by the player by tapping, or by the seller). |
- Remove the factories that make counter food (sushi bench, noodle bench, the taiyaki/yakitori makers, any similar);
  keep and expand the ingredient workshops; existing saved goods of removed dishes stay sellable.
- Stall setup (quantities, D111) applies to the dishes a stall will cook: the player sets how many portions to prepare.

### 2.3 Seasonal crops and rare seeds
- Each season adds crops (spring: bamboo shoots, strawberries, sakura leaves; summer: edamame, cucumber, eggplant,
  watermelon; autumn: sweet potato, chestnut, matsutake, kabocha; winter: napa cabbage, daikon, yuzu, mikan). Out of
  season they can't be planted (already planted ones finish).
- **Rare seeds and trees** (golden rice, black soybean, white strawberry, Kyoto purple carrot, ancient tea, moon
  persimmon, crimson maple sapling, sakura sapling…) drop at random from delivered orders and customers; rarer
  customers give better odds; the trader ship sells some for kokorozuke. Rare crops sell for much more and some are
  liked by legendary customers.

### 2.4 Rare customers' orders
- Every **Rare and above** customer comes with a **long order**: more items (3–6), a longer time limit, a bigger reward
  (coins, kokorozuke, a rare seed chance, Customer Book progress). Legendary orders can need goods from several
  places (farm, waters, stalls).

### 2.5 Notifications
- A small stack at the top right (max 3 visible, others in a bell list with a badge), each with a line icon, short
  text and a tap target (jump to the place). Types: tips, rare customer arrived, order about to expire, ship leaving
  in 5 min, ship arrived, crop/workshop ready, lost item found, achievement unlocked, new resident.
- **Settings:** each type on or off; a Do-not-disturb toggle. Grouping: same-type notifications merge ("3 tips").
- Optional OS notifications when the game is in the background (ships, ready goods), off by default.

### 2.6 Achievements book
- A book (like the Customer Book) with pages: Farm, Market, Customers, Waters, Town, Story, Collections.
- ~60 achievements to start (first stall, 100 orders, every customer of a tier, every fish, full Customer Book, a
  legendary visit, 10 homes, every rare seed…); each with a line icon, progress bar and a reward (titles, decorations,
  kokorozuke). Steam achievements later map to the same ids.

### 2.7 Stories for every NPC
- Tapping any NPC opens their card: portrait, name, role, hearts, and **a story line** for today (a short wordless
  picture-bubble scene or one line of text in every language), plus their order if they have one.
- Each cast member has a small **story arc of 3–5 chapters** unlocked by hearts (`cast.md` personalities and the
  regulars' stories are the source); chapters appear as illustrated cards in their Customer Book page.
- Kept short and translatable; text written in English, translated with the localization tools.

### 2.8 HUD and buttons
- Counters (coins, kokorozuke, level, day/time) top left in one compact strip; the notification bell top right with
  settings; the main buttons in one small row at the bottom centre (storehouse, build, catalogue, books, goals), line
  icons only, tooltips on hover; contextual buttons appear next to what is tapped, not in fixed screen spots.
- **Hide UI:** a small eye button and the `H` key hide everything except notifications; any click on the world still
  works. A photo-mode option hides notifications too.
- Nothing covers the centre of the screen except cards the player opens.

### 2.9 The land office (market)
- A new building, **土地屋 the land office**, run by **Ishida** (the careful bookkeeper of the cast; his warehouse
  role moves to the storehouse counter) — or another cast member if Ishida is busy in code; record the choice.
- Tapping it opens **the market map**: all areas (river street, lakeside, beach, temple hill, port…) drawn as a
  painted map with **plots** coloured by state (owned, for rent, locked by level), each with its size, price and rent
  (paid per day, shown in the day report) or a one-time price to buy.
- Renting or buying adds the area to the buildable land (game-flow v5 "rent more land").

## 3. Assets to make or redraw
- Land office, guard post (bansho), pharmacy story pieces, fishermen NPC actions, bigger boat store, cargo ship and
  trader ship, lake lamps, farmhouse interior rooms and furniture, new pond shapes, natural tree bases, seasonal crops
  (stage art), rare seed items, new stall buildings (takoyaki, gyoza, okonomiyaki, tempura, oden cart, kakigori),
  glowing lost items, achievement and notification icons (line icons), kokorozuke icon.
- Follow `docs/art-bible.md` ("Buildings and the look of the market", open fronts, roofs on) and `asset-pipeline.md`.

## 4. Priority order (work top to bottom)
1. Floating text removed; name plates fitted; HUD layout + Hide UI. *(quick, visible)*
2. Currency change to kokorozuke tips + notifications system.
3. Farm fixes: grass everywhere, NPCs off the water, natural tree bases, land signs outside fences, extra plots
   placeable anywhere, rice plots, free 360° rotation.
4. Farm vs stall recipes (2.2): stall recipe lists, remove counter-food factories, new ingredient goods.
5. Rare customers' long orders; rare seeds and trees drops; seasonal crops.
6. Market: lake lamps, home move-in card and home info, NPC stories (card + first chapter for every cast member).
7. Land office with the market map; guard post and lost items; pharmacy deliveries and story point; NPC fishermen.
8. Sea: cargo ship and trader ship schedules with notifications; bigger boat store.
9. Farmhouse interior and decorating; more ponds; farm land expansion.
10. Achievements book; free additions.

## 5. Performance rules (the owner's Mac lags)
- Keep 60 fps at the default zoom with a full market at night; check with the existing frame-time tools after each
  item; never regress D243 (60 fps cap, 10 fps in background) or D237–D238 (threaded loading, 512 px textures).
- Lights: lake lamps and new lanterns use cheap light cards and emissive textures, with at most a few real lights
  near the camera.
- New buildings and props go through MeshMerge (D110) and the budgets; new NPCs (fishermen) reuse existing models.
- Notifications and cards are pooled; no per-frame allocations.
- Run `tools/run_tests.sh` and `tools/smoke_play.sh` after every item; both must pass (the known budget test aside).

## 6. Morning report
In `HANDOFF.md` Start here: what was done (with decision numbers), screenshots folder per item, what is left, what
needs the owner's eye, and any balance numbers that are first guesses.
