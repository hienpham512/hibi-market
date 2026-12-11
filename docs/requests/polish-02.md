# Polish 02 — owner's polish list (11 Dec 2026, 15:10)

Status: requested, not built yet. Comes after `polish-01.md`; where an item here changes a polish-01 item, this file wins (noted per item).
Screenshots: `docs/requests/polish-02/missing-grass.png`, `docs/requests/polish-02/river-too-smooth.png`.

For Claude Code: record each rule in `docs/decisions.md` (next free D numbers), update `economy.md`, `art-bible.md`, `ui-localization.md`, `game-flow-v5.md`, `lighting.md`, `seasons.md` where they change, and update the NEXT block in `HANDOFF.md`. Then build in the priority order at the end.
Follow CLAUDE.md: branch, `tools/run_tests.sh` + `tools/smoke_play.sh` on the synced copy, no push, no helper agents, close leftover "AutoFill (Godot)" processes after each run.
Hibi Town (`~/Documents/GitHub/work/kayba/hibi-town`) is the read-only reference for: farmhouse, footprints, build mode, burger menu, ships, store details. Read it, never change it.

## Build mode, footprints, ground
1. **Footprints smaller, no gaps.** Every footprint hugs the visible base of its model; two items can sit side by side with no gap. Keep decorations at their old visual size, or rescale them to fit the new footprint where that looks better. Pairs with polish-01 #21 and #39.
2. **Farmhouse redo**: rebuild the farmhouse and its decoration footprints the way Hibi Town's farmhouse is made (read its scene, footprint and decor setup, then do the same here).
3. **Repaintable tiles**: the player can repaint/replace ground tiles, using the same auto-tile system that already paints under a stall or building when placed.
4. **Market build mode = farm build mode** (Place button, owned items + shop, Done / X — polish-01 #25). One shared build mode, not two.
5. **Bug — light stays behind when moving**: when an object with a light/glow (lanterns etc.) is moved in build mode, its light and glow must move with it. Lights must be children of the object, not placed separately.
6. **Bug — no grass around objects** (see `missing-grass.png`: dark bare ground around the well/stall area). Grass removal must use only the part of the object that actually touches the ground (base contact shape), not the interaction/click area or the full bounds. Same in the market. Grass must grow right up to the base.

## Stalls and factories
7. **Hired staff restock**: a stall with a hired seller restocks itself automatically from storage (same rules and prices as the player restocking; shows in the stall modal; stops with a notification when storage runs out — polish-01 #9 "out of stock").
8. **Factories: no queue order.** Remove reorder (replaces polish-01 #36). Each "Make" starts its own timer at once and runs in parallel; the number of parallel jobs = the factory's slots (upgrade adds slots). Rebalance in `economy.md`.

## Tasks and chapters
9. **Bug — tasks ask for what's already done** (e.g. "Build your first chicken coop" when one exists). On creating or loading a task or chapter step, check the current state; if it's already met, mark it done and give the reward at once (reward modal, polish-01 #7).
10. **Claim all**: a Claim all button for task rewards. It sends **one batch request** (one request id, validated together — architecture rule 6), never one request per task, and shows one reward modal with everything.
11. **More daily tasks**: 15–30 per day, scaling with Town level.
12. **Tasks only ask for what the player can do now** (unlocked items, buildings owned, level reached, materials reachable). Add a test that generates tasks at each level and checks each is doable.
13. **Chapters** follow rule 9: already done → reward straight away.

## Bugs
14. **Bug — buying one crop plot also buys far-away plots.** Investigate (likely: plots share one id or group key, the purchase loops over all plots with the same price tier, or the click hits several overlapping buy areas). Fix at the source; add a test that buying one plot changes exactly one plot.
15. **Bug — items in modals still blink on hover** (polish-01 #33, still happening on item cards in grids). Find the real cause and fix it in the shared item card.
16. **Bug — NPCs walk on the bridge railings.** Navigation must use only the bridge deck; rails are blocked. Check the navmesh bake for the bridge.

## HUD layout (follow Hibi Town)
17. **Top left**: Town level card + currency card together. Under them a **burger button** that opens all other buttons, Settings included (like Hibi Town). Next to the burger: **Chapters**.
18. **Bottom right**: all the buttons that are now in the bottom centre go into one button that expands.
19. **Top right**: time, day, today's special, weather + temperature, customers in town now, notifications — together in one group.
20. **Town level card → overview** (merge with polish-01 #44): analytics of the town — stalls, stores, homes, citizens, customers today, income, farm stats, progress to the next level.

## Modals
21. **Homes**: clicking a home shows who lives there with their **NPC avatars** (names, short info).
22. **Notifications** use the filled icons (polish-01 #40) and show the NPC avatar when the notification is about a person.
23. **Order modal**: sections as tabs on the left.
24. **Land sale modal**: clicking an unbought plot or a land-for-sale sign opens a Land sale modal with sections on the left (**Crop land**, **Rice land**); it opens on the section that matches what was clicked, and the player can keep buying more (prices from polish-01 #19–20, confirmation modal).
25. **Land rent office in the market**: a building that opens a modal with a beautiful, realistic map of the market showing owned land, land for rent and the price of each plot; the player rents more land from it.

## Stores
26. **Tama's store** sells only: seeds, trees, clearing tools, farming items, decorations.
27. **Stores list the items available at the player's level first**, locked items after.
28. **Store icons**: many are old art or outline icons. Replace every store icon with a filled icon in the new art (with polish-01 #29). List them in `docs/requests/`.

## Farm helpers
29. **Helpers visibly work**: a hired farm helper walks to the plots/pens and does the work with animations, matching the actual progress (no invisible progress).
30. **Helper info modal**: clicking a helper shows time left on the contract, price, and what they did in the last 24 minutes.

## Forest (replaces polish-01 #26)
31. **No collect points.** The player buys tools from Tama's store (clearing tool for trees/rocks/bushes, net/catch tool for animals) and uses them in the forest to gather materials and catch animals.
   - Make the forest much bigger.
   - Add more kinds of forest animals and materials, each with a rarity rank (same tiers as `rarity.md`).
   - Everything gathered goes to storage; respawn on UTC timers (architecture rule 5).

## Water, fishing, sea
32. **Fisherman** (character from polish-01 #30): real fishing animation and his belongings around him (rod, basket, small boat, net rack).
33. **More fishermen**: opening land toward the river, lake or sea adds fishing spots; the player can hire more fishermen.
34. **Sea trade** (opens at a Town level): ships bring goods from other countries into a new **Imported goods store**; the player can also **export** goods by ship. Read Hibi Town's ship code and match its flow (schedules, polish-01 / overnight list "sea ships with schedules").
35. **Right water for the right life**:
   - Add a **port** on the sea.
   - Sea fish only in the sea; river/lake fish (koi etc.) only in rivers, lakes and ponds. **No koi in the sea.**
   - Same for plants: lotus only in fresh water. Add sea plant art (seaweed, kelp, eelgrass, wakame drying racks on the shore).
36. **Ships**:
   - The big trade ship is much bigger and beautiful: a realistic old Japanese merchant ship (sengoku-bune / kitamae-bune style: one big square sail, wooden hull, rope rigging).
   - Add small fishing boats that come back from the sea; while the big ship is away, the player can buy sea fish from them.
37. **River redraw** (see `river-too-smooth.png`: straight channel, smooth plastic banks, looks AI-generated). Make it wider, with a natural winding shape, uneven width, irregular banks with rocks, pebbles, reeds and grass at the edge, and shallow/deep water colour. Keep the fence only where it makes sense.

## Art
38. **Sunflower bed**: redraw — it doesn't read as sunflowers. Tall stems, big yellow petals around a dark brown centre, big leaves.

## Weather, temperature and customers
39. **Weather changes how customers eat** (seats from polish-01 #13–14):
   - **Rain**: customers can't sit in open seats. Customers with an umbrella can eat outside, standing or seated. Customers without one try to buy an umbrella at the umbrella store; if there's no umbrella store or it's out of stock, they wait for a covered rest place or a seat under a parasol/roof. So more covered seats and umbrella stock mean more sales.
   - **Hot**: customers want shade, seats near the river or lake, hand fans and hats (sold in stores); without them they eat faster and leave sooner, with less patience.
   - **Cold / snow**: customers want warm food and drinks, covered or warmed places to eat (braziers, the tea house).
   - **Wind**: lighter seats and parasols can't be used.
   - Add **temperature** to the weather system, shown top right with weather, time, day and customers in town (#19).
   - When the weather changes, show a short **tips modal** explaining what customers need now (can be turned off in Settings).
   - Keep it data-driven: weather rules in `data/` (`.tres`), no code per weather type.

## Seasons and orders
40. **Orders follow the season.** Customer orders, delivery orders, the order board, tasks (#11–12) and ship/export orders (#34) never ask for anything that can't be made in the current season (seasonal crops, rare seeds, seasonal fish, goods whose ingredients are out of season — use `seasons.md` and the recipe ingredient chain, not just the item itself).
   - Exception: an item the player already has in storage may be asked for, if it's clearly marked as an out-of-season request with a better reward.
   - When the season changes, open orders that became impossible are swapped for new ones (no penalty, small notice).
   - Test: generate orders in every season and check each is doable in that season.

## Added 15:35 — store info and reward modal
41. **Info button in every market store** too (not only Tama's store; same as polish-01 #38): every item has an Info button that opens its details modal.
42. **Decoration info is interactive**: the details modal shows a live 3D preview of the decoration that the player can rotate (drag to turn 360°, optional slow auto-turn), plus size/footprint, where it can be placed (polish-01 #39 surfaces), atmosphere and price. One shared preview viewport, freed when the modal closes (no cost when closed).
43. **Bigger item icons** in stores and storage so items are easy to recognise (roughly 1.5× the current size; keep names readable, grid reflows to fewer columns).
44. **Reward modal shows right away**: as soon as a reward is accepted by the server/local backend, the reward modal opens at once — no delay, not waiting for another modal, animation or day end. If another modal is open, the reward modal appears on top. (Still only after the action is accepted — architecture rule 7.)

## Added 15:40 — item names under icons
45. **Every item icon shows the item's name** (in the player's language): orders, ingredients, recipes, rewards, storage, stores, stalls, notifications, tasks, ship import/export, land and pen modals — anywhere an item icon appears.
   - Name under the icon (or beside it in list rows), short and readable; long names wrap to two lines or shrink slightly, never overflow (check all 10 languages, same rule as polish-01 #42).
   - Quantity stays on the icon corner (e.g. ×3); currency stays icon-only (polish-01 #41 — names are for items, not currencies).
   - Do it once in the shared item icon/card widget so every screen gets it; add a test that every item icon instance has a visible name.

## Added 15:44 — changing orders, ship notice, icon numbers
46. **Change an order**: the player can swap any order (board orders, delivery orders and ship orders) for a new one by paying coins or another currency (e.g. 心付け). Price shown with currency icons (polish-01 #41), confirmation modal, one request → validated result with a request id (architecture rule 6). The new order follows the season and doability rules (#12, #40). Price rises a little with each change in the same day, resets at midnight; set it in `economy.md`.
47. **Ship order ready notice**: when a ship order can be filled or a ship arrives, show a badge on the Orders button and a ready marker on the order board in the world (same style as the farm ready notice, polish-01 #12).
48. **Numbers on icons above stalls and NPCs**: the number sits too far from its icon. Make it smaller and tuck it right against the icon (corner badge style), same for stalls and NPCs, in the shared world-icon widget.

## Priority
- A. Bugs: 44, 40, 14, 15, 16, 5, 6, 9, 13
- B. HUD and modals: 45, 48, 47, 17, 18, 19, 20, 22, 23, 24, 21
- C. Systems: 46, 7, 8, 10, 11, 12, 29, 30, 39
- D. Build and ground: 1, 3, 4, 2
- E. Stores: 41, 43, 42, 26, 27, 28
- F. Land and market: 25
- G. Forest: 31
- H. Water and sea: 37, 35, 32, 33, 36, 34
- I. Art: 38

Watch the FPS: grass, weather, extra fishermen, boats and forest animals must stay within the performance budget in `tech-architecture.md` / `lighting.md`. No new per-frame work where a timer or signal will do.

## Report at the end
Changed files, how to test each item, what's not done, and the test results. Never say something works without testing it.

## Readings to confirm with the owner
- #8: parallel jobs are limited by the factory's slots.
- #36: the big ship is styled as an old Japanese merchant ship (sengoku-bune).
- #39: the extra hot/cold/wind effects are suggestions; the owner can trim them.
