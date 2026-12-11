# Polish 03 — owner's list (11 Dec 2026, 20:58)

Status: requested, not built yet. Comes after `polish-01.md` and `polish-02.md`; where an item here changes an earlier one, **this file wins** (noted per item).

For Claude Code: record each rule in `docs/decisions.md` (next free D numbers); update `gdd.md`, `economy.md`, `game-flow-v5.md`, `world.md`, `art-bible.md`, `ui-localization.md`, `tech-architecture.md`, `mvp-roadmap.md` where they change; update the NEXT block in `HANDOFF.md`. Then build in the priority order at the end.
Follow CLAUDE.md: branch, `tools/run_tests.sh` + `tools/smoke_play.sh` on the synced copy, no push, no helper agents, close leftover "AutoFill (Godot)" processes after each run.
Hibi Town (`~/Documents/GitHub/work/kayba/hibi-town`) is the read-only reference for: build mode, plot buying, farmhouse rooms, world map, shop, staff. Read it, never change it.

## Bugs
1. **Moving a default object duplicates it.** In build mode, moving an object that was placed by default (pre-placed in the scene) creates a copy and leaves the original. It must move the original. Likely cause: default objects aren't registered in the placement/save system, so "move" spawns a new placed item. Fix: register all pre-placed objects as normal placed items on load (with ids), then move works the same for all. Test: move a default object, save, reload → exactly one.
2. **Rush hour card**: the special text overlaps the icon. Fix the layout (icon left, text right, no overlap, all 10 languages).
3. **River pond/bridge**: the pond/bridge piece on the river must cross the river fully, bank to bank (both ends on land, no gap, no part floating in water). *Reading: "pond" = the bridge/crossing over the river — confirm with owner.*

## Build mode (rewrite — replaces polish-01 #25 and polish-02 #4 where different)
Same build mode for farm, market and farmhouse. Match Hibi Town's flow; these are the rules:
4. **Entering build mode**: only the build-mode UI is on screen (hide all other HUD).
5. **Place modal**: one section, **Owned** (inventory), plus a **Shop** button.
   - Shop opens the shop directly, where the player can buy several items. Clicking an item opens a quantity modal (like buying seeds). Closing the shop returns to the Place modal.
6. **Placing**: after choosing an item, the player keeps holding it to place several in a row.
   - Cursor ghost is **green** while that item is still in stock, **red** when out of stock.
   - An **"X"** button above the held item drops it from placing.
7. **Toolbar**: **Undo**, **Redo**, **Discard**, **Done**.
   - Discard and Done open a confirmation modal.
   - If the session includes items bought in the shop, the confirmation shows the **total cost and a list (item, quantity, price)**; the player chooses to pay or not. Without purchases, a normal confirmation.
   - One request for the whole session's purchases (architecture rule 6).
8. **Clicking an object already placed** (in build mode): only **Move**, or the actions **Put back to inventory** / **Sell (50%)** / **Destroy**. Trees follow polish-01 #23 (move only; removal needs the tool and gives 50%).
9. **No footprint grid in the market** in build mode — same look as the farm.
10. **Outside build mode**, clicking an item in a shop only buys it into inventory; it never opens build mode.
11. **Planting trees** uses the same flow; the shop opens on the Trees section.

## Stores and shop
12. **Farm store stays open** until the player closes it (no auto-close after buying), including the seed shop opened while planting.
13. **Staff button** in the farm store to hire staff.
14. **Tama's store sections** (updates polish-02 #26): seeds, trees, tools, farming items, decorations, **factories**, **animal pens**. Factories and pens are bought here and placed with build mode.
15. **Tools are consumables**, not one-time purchases (updates polish-01 #28, polish-02 #31). Each tool has a number of uses and is bought in stacks:
    - **Saw** — chop forest trees (wood).
    - **Pickaxe** — break rocks (stone, ore, clay).
    - **Sickle** — cut herbs, grass, reeds.
    - **Basket** — pick mushrooms, berries, wild plants.
    - **Bug net** — catch insects.
    - **Animal net / trap** — catch small animals.
    - **Shovel** — dig roots, bamboo shoots, clay.
    - **Clearing tool** — clear trees/rocks on your own land (polish-01 #23).
    Prices and uses per tool in `economy.md`.
16. **Forest (updates polish-02 #31)**: remove every remaining pick-up spot. Forest resources are the trees, rocks, plants and animals themselves; using the right tool gathers from them, then each one has a UTC cooldown before it can be gathered again (architecture rule 5).

## Farm content
17. **More tree and plant kinds**: fruit trees, flowering trees, bushes/shrubs, bamboo, banana, tea, berry bushes, flowers… all data-driven (`data/`, no code per plant).
18. **Care actions after harvest**: after each harvest, a plant randomly needs one care action before it will produce again:
    - **Flowers** — water them.
    - **Fruit trees** — remove worms.
    - **Bushes and tea** — prune.
    - **Bamboo** — clear old shoots.
    - Add others per kind.
    If the action isn't done, that plant gives no harvest next cycle. Show a care icon over the plant and explain it in its details modal (#27).
19. **More animal pens**: duck, bees (hives), goat, sheep, rabbit (add more). The feed mill makes the matching feed for each animal (new feed recipes).
20. **More farm factories** (farm-only goods, not market cooking): jam, candles, honey press, pickles (tsukemono), soap, dye, loom/weaving, charcoal kiln (add more). Recipes in `data/recipes/`.
21. **Craft table**: a new farm building where the player crafts items (tools, decorations, small useful items) from materials. Recipes in data.

## Staff (farm)
22. **Three farm staff roles**:
    - **Crop keeper** — crops and rice plots.
    - **Animal keeper** — all pens and fish ponds.
    - **Orchard keeper** — trees, bushes, flowers, bamboo, including the care actions from #18.
    Staff **do order items first**. More staff in a role makes that role faster. Show it in the stats (#24). Updates polish-02 #29–30.
23. **Staff cards** have a Details button (role, speed, price, contract time, work done in the last 24 min).

## Skills (new system)
24. **Skill system** (like Stardew Valley's professions):
    - Each Town level-up gives a skill point. The player picks an upgrade from skill branches: **Farming** (crops grow faster), **Orchard** (trees fruit faster), **Animals**, **Market** (customers wait longer, serving in stalls is faster), **Crafting** (factories and craft table faster), **Gathering** (tools last longer, more yield).
    - Data-driven skill tree.
    - Effects are applied by the server/local backend (rule 6), never client-only.
    - **Stats**: clicking the Town level card shows all current stats (skills, staff bonuses, speeds, patience), together with the town overview (polish-01 #44, polish-02 #20).

## Market
25. **Market ×3 bigger** (area).
    - Keep performance: chunk the market, LOD and visibility ranges, MultiMesh for repeated props, grass culled by distance, NPC count capped by what's on screen. Check FPS before/after and report it.
    - Land rent (polish-02 #25) covers the new area.
26. **Lights at the gate**: remove the light string that runs from outside the gate across the bridge; put lanterns along that way instead.
27. **Land office** (updates polish-02 #25): a real building in a visible spot (not a signboard). Its modal and map get a proper redesign that fits the game's art (painted map, Japanese-styled frame, clear owned / for rent / price markers). The current UI looks cheap — raise the quality.
28. **Remove the "rare customer arrived" notification** in the market (updates polish-01 #9).

## Farmhouse
29. **Farmhouse (updates polish-02 #2)**:
    - Remove the text inside — players discover things themselves.
    - Every farmhouse decoration needs its icon art (many are missing). Add many more decorations: normal ones, ones with glowing lights, and animated ones.
    - Add a lights on/off option.
    - Make the farmhouse 2× bigger, with more rooms to unlock, like Hibi Town (read how Hibi Town does rooms and copy the flow).
    - The farmhouse shop is the same shop as build mode (#5).

## Land and plots
30. **Plot buying works like Hibi Town** (read Hibi Town's plot purchase and do the same; replaces polish-01 #19–20 and polish-02 #24 where they differ). Note the old rules in decisions.md as replaced.

## UI
31. **Dot notices on sections**: in the Orders modal (and any modal with sections), a section shows a dot when it has something ready to deliver or claim.
32. **HUD rows**: day and time in one row; Town level and currency in one row (updates polish-02 #17/#19 layout).
33. **Chapter card**: remove fold/expand (there's a Chapters button now).
34. **Details modals say everything** (updates polish-01 #5, polish-02 #42):
    - What the item does and how it's used.
    - Times (grow, harvest, cooldown) and yields.
    - Care actions (#18) and what happens if skipped.
    - Where it's sold or used.
    Decoration details must fit in the window — no text or preview overflowing.

## Chapters (= the tutorial)
35. **Remove the separate tutorial.** The chapters are the tutorial; finishing all chapters means the tutorial is done.
    - Make the chapters go faster (fewer, quicker steps early on).
    - Already-done steps reward at once (polish-02 #9/#13).
36. **Task order inside chapters must make sense**: e.g. "Put 5 goods in a stall" comes before "Sell 5 goods to customers". Review every chapter and fix the order. Add a check that no step needs something only a later step unlocks.

## Collections
37. **More sections in the collection book** for the new content: trees and plants, animals (farm and wild), forest finds, sea and river fish, imported goods, crafted items, decorations, rare customers.

## World map and endgame (design first — architecture rule 9)
38. **World map like Hibi Town** with: Farm, Market, Woods (the forest), Mountain, Island (locked, later). Read Hibi Town's world map and match the flow. Build Farm, Market, Woods and the map itself now.
39. **Mountain**: wild animals and resources to gather, with deeper areas unlocked as you go (like Stardew Valley's mines, floor by floor). Write `docs/mountain.md` first (areas, animals, tools, risks, rewards) and build a first small version after it.
    *Reading to confirm with owner: keep it cozy — no blood; wild animals are caught, calmed or driven off rather than fought.*
40. **Endgame**: when the farm and market are automated, the player needs more to do. Write `docs/endgame.md` as a proposal for the owner. Options:
    - Mountain depths.
    - The island.
    - Sea trade routes.
    - Festivals.
    - Collection completion.
    - Rare spirit visitors.
    - Town reputation.
    - Seasons (already in the GDD).
    **Don't build it** until the owner approves.

## Priority
- A. Bugs: 1, 2, 3
- B. Build mode: 4–11
- C. Stores and tools: 12, 13, 14, 15, 16
- D. UI: 31, 32, 33, 34, 23
- E. Chapters: 35, 36
- F. Farm content: 17, 18, 19, 20, 21, 22
- G. Skills and stats: 24
- H. Plots: 30
- I. Farmhouse: 29
- J. Market: 28, 26, 27, 25
- K. Collections: 37
- L. World map: 38; then the docs for 39 and 40

Watch the FPS: the ×3 market, more plants, animals, staff and lights must stay inside the budget in `tech-architecture.md` / `lighting.md`. Report FPS before and after on the Mac.

## Report at the end
Changed files, how to test each item, what's not done, and the test results. Never say something works without testing it.

## Readings to confirm with the owner
- #3: "pond in the river" read as the bridge/crossing.
- #15: tools have limited uses and are bought in stacks.
- #24: one skill point per Town level; branches as listed.
- #39: mountain stays cozy (catch/calm, no fighting with blood).
- #40: endgame is a proposal doc first.
