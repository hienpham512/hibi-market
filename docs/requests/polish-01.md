# Polish 01 — owner's polish list (11 Dec 2026)

Status: requested, not built yet.
For Claude Code: record each rule below in `docs/decisions.md` (next free D numbers), update `economy.md`, `art-bible.md`, `ui-localization.md` and `game-flow-v5.md` where they change, and add a NEXT block to `HANDOFF.md`. Then build in the priority order at the end.

Follow CLAUDE.md: work on a branch, run `tools/run_tests.sh` and `tools/smoke_play.sh` on the synced copy, don't push, no helper agents.
Hibi Town (`~/Documents/GitHub/work/kayba/hibi-town`) is a read-only reference for Wildwood, Rosa's shop, build mode, animal pens and store details: read it, never change it.
After every test or smoke run, close leftover "AutoFill (Godot)" processes (`pkill -f "AutoFill (Godot)"`), and add this to both scripts. The Mac has 16 GB and ran out of memory on 11 Dec.

## UI and feedback
1. **Dialogue** (village head Kuroda etc.): clicking anywhere *inside* the dialogue box advances or skips. Clicks outside the box do nothing.
2. **NPC head icon**: 50% smaller.
3. **Number next to floating icons**: change the font (use the UI font from `ui-localization.md`) and make it smaller.
4. **Hover highlight on everything you can interact with.** Missing now on trees and the order board. Add a test that checks every interactable has a highlight.
5. **Info modal**: clicking any building or object opens a modal with clear details.
   - Shop: buy price, sell price.
   - Factory/stall: make time, ingredients, sell price.
   - Crops/plots: grow time, yield, sell price.
   - No object without an info modal.
6. **Confirmation modal** for every purchase, sale and trade (item, quantity, price, money after).
7. **Reward modal** for every reward, listing what was claimed.
8. **"My stalls & stores" button**: lists everything the player owns (stock, status, earnings) with quick access. Works from the farm and the market.

## Notifications
9. Show only important things: stall out of stock, rare customer arrived, tips received, rare seed found (and similar rare events). Do **not** show crops or goods ready.
10. Buttons: **Read all** and **Delete all**.
11. Notifications delete themselves after 24 real minutes (one game day) or when the game closes.
12. **Ready to collect** (crops, goods, fish pond): small notice on the farm icon in the HUD. The fish pond also shows a ready icon over itself, like the plots.

## Stalls and customers
13. **Seats**: stalls can buy seats (cost coins). Seats make customers wait longer before leaving (patience bonus). Show it in the stall modal.
14. **Eating customers**: customers who buy food or drink move straight to an empty seat (instant teleport with a soft fade) and eat for 6–8 s. If every seat is full, they go to a rest spot (bench or standing) and eat for 10–12 s.
15. **More sell slots by default**; upgrades cost more to match. Rebalance in `economy.md`.
16. **Resell stalls** for 50% of their price (with confirmation).
17. **Fixed sell prices** for crops and goods. They change only during specials (x2, x3…) set by the weather and the day. Show the current price and any special in the stall modal and the info modals.
18. **Rush action**: finish any timer now. Pay with coins or with night customer tips (心付け, D244). Price scales with the time left. Needs a confirmation modal and goes through request → validated result (architecture rule 6).

## Farm
19. **Plots**: start with 12. Buy more one at a time; each costs more than the last, up to 25 plots. After 25, every plot costs the same.
20. **Rice plots**: smaller (they're too big and overlap now). Start with 4, up to 12 in fixed places; after 12 they can go anywhere.
21. **No overlaps**: placing anything is refused if it overlaps (plots, rice, decorations, buildings, trees). Add a test.
22. **Plot art**: add a soft light grid / furrows inside so it doesn't look flat. Must match `art-bible.md`.
23. **Trees**: can be moved in build mode, but cannot go back to storage. Removing one needs the cleaning tool and gives back 50%.
24. **Decorations**: can go back to storage, and rotate 360° when placed.

## Build mode (same as Hibi Town)
25. A **Place** button opens a panel with the items the player owns and the shop. A placed item only counts when the player clicks **Done**; **X** cancels it. Read Hibi Town's build-mode code and match its flow exactly.

## Forest and tools
26. **New Forest map** (like Hibi Town's Wildwood) where the player gathers materials (wood, stone, herbs, small animals with a net…). Reached from the farm.
27. **Remove the old material-gathering spots** on the farm and in the market.
28. **Farm tool shop** (like Rosa's shop in Hibi Town): cleaning tool (trees, rocks), net (forest animals), and the other farm tools Rosa sells. Check Hibi Town's shop data.

## Art
29. **Redraw all icons** to match the new realistic art (the current icons look like a different game). Add this rule to `art-bible.md`: every new icon must match the current art style. List every icon to redraw in `docs/requests/`; don't hold up other work for it.
30. **Fisherman**: replace the current character with one of the 86 in `docs/cast.md` (pick one whose role and look fit a fisherman; note the choice in `decisions.md` so the owner can change it).

## Added 11 Dec, 11:38
31. **Animal pen modal**: shows "Buy more animals" and "Upgrade", exactly like Hibi Town's pen modal (read its code and match the flow, prices shown, confirmation).
32. **Old buttons and dropdowns**: many places still use the old button and dropdown design. Find every one and switch it to the current UI style. List what you changed.
33. **Bug — buttons blink on hover** in some modals. Find the cause (likely hover style resizing the button, a hover/unhover loop between overlapping controls, or a tween restarting every frame) and fix it at the source in the shared button style, not per button.
34. **Bug — input leaks through modals**: scrolling or clicking inside a modal also moves or zooms the map behind it. While a modal is open or the mouse is over it, the modal takes all input; the camera and world get none. Fix it once (shared modal/input gate) and add a test.
35. **Bug — dropdowns close instantly** (e.g. the staff dropdown). Find the cause (likely the opening click also counts as a click outside, or the popup loses focus when the modal rebuilds) and fix it in the shared dropdown. Add a test.
36. **Factory queue reorder by drag and drop** instead of the current reorder buttons.
37. **Notifications as a list**: a scrolling list panel (newest first, icon, short text, time, read/unread), with Read all and Delete all (item 10). Replaces the current layout.
38. **Store details**: every item in every store has a Details button, or clicking the item opens a details modal (price buy, price sell, what it does, time, ingredients). Copy how Hibi Town's store does it.

## Added 11 Dec, 11:40 — decorations on other objects
39. **Place-on rules**: some decorations can be placed on or against other objects (a lamp on a bridge, at the pond edge, next to a house), depending on the item's kind. This is the one exception to item 21 (no overlaps): an item may sit on a host's surface if the rule below allows it; everything else still refuses overlap.

**How it works (data only, no code per item — architecture rule 2)**
- Each catalog entry gets `sits_on: [surfaces]`. Each host gets `surfaces: {surface: slots}`.
- Build mode: while dragging, a valid host surface glows green and the item snaps onto it; invalid shows red. The item can still be nudged along the surface and rotated 360° (item 24).
- Items on a host move and rotate with it. Storing or selling a host sends its items to storage first (confirmation modal lists them).
- Items on the same host still can't overlap each other. Each surface has a slot limit (below).
- "Next to the house" works through tight footprints: building and decoration footprints must hug the visible model so small items can sit right against walls without counting as overlap.

**Surfaces**
| Surface | What it is | Found on (hosts, slots) |
| --- | --- | --- |
| `ground` | normal land | everywhere (default) |
| `path` | tiles: brick, cobble, gravel, stone, wood, grass | tile_* (floor layer; anything that sits on ground can sit on path) |
| `water` | pond, lake, river surface | koi_pond_a (4), farm ponds, market lake/river |
| `rim` | edge of a pond or shore | koi_pond_a (6), farm ponds, lake shore spots |
| `deck` | walkable wood floor | hero_arched_bridge (4), pier_end_platform (6), pavilion (4), tea house engawa (4), rowboat (1) |
| `rail` | bridge or pier railing | hero_arched_bridge (6), pier_end_platform (6) |
| `wall` | front and sides of buildings, tall fences | farmhouse, stalls, stores, town shops (4 each); fence_plaster_wall_a, fence_stone_wall_a, fence_bamboo_tall_a (2 per segment) |
| `counter` | stall and store counters | stall_* and store_* (2 each) |
| `fence_top` | top of low stone or plaster walls | fence_stone_wall_a, fence_plaster_wall_a (1 per segment) |

**Items** (catalog ids; *planned* = in object-prompts.md, not in the catalog yet)
| Item | Can sit on | Notes |
| --- | --- | --- |
| lantern_post, andon | ground, path, deck, rim | the classic "lamp on the bridge / by the pond" |
| toro, stone_lantern_tall_a | ground, path, rim | too heavy for decks |
| stone_lantern_small_a | ground, path, rim, fence_top | |
| lantern_string_a | wall, rail | hangs between two points on the same host, or between two lantern posts |
| water_floating_lantern *planned*, lotus_patch_a | water only | |
| season_obon_lantern *planned* | water, ground, deck | |
| season_sakura_lantern *planned* | ground, path, rail | |
| wind_chime_stand_a | ground, path, deck | |
| nobori_banner_a/b/c | ground, path, deck, wall | beside stall and store fronts |
| pot_plant_a/b, pot_cluster_a, morning glory pot *planned* | ground, path, deck, counter, fence_top | |
| planter_wood_a | ground, path, deck | |
| flowerbed_a/b | ground | |
| daruma_stand_a | ground, path, counter | |
| maneki_signboard_a | ground, path, wall | |
| bench_wood, bench_felt, bench_stone_a, bench_shogi_red_a | ground, path, deck, rim | at the rim it faces the water; benches count as seats (items 13–14) |
| crate_pile_a, barrel_pile_a | ground, path, deck | crates on the pier fit the fishing feel |
| handcart_a, rain_barrel_a | ground, path | |
| tsukubai_a | ground, rim | |
| stepping_stones_a | ground, water | lets players make a stone path across a pond |
| jizo_statue_a, shrine_mini_a | ground only | sacred, never on decks or counters |
| trees, bamboo, bushes (azalea, hydrangea, hedge_box), grass_tall_a, rocks, tea_row | ground only | not on paths either |
| fences, gate_small_a | ground | they are hosts (`wall`, `fence_top`) |
| koi_pond_a | ground | host (`water`, `rim`) |
| well, pavilion, notice_board | ground | pavilion is a host (`deck`) |
| season_kadomatsu *planned* | ground, path | best beside a door or gate |
| season_tanabata_bamboo *planned* | ground, deck | |

**Special effects (small, keep it cozy)**
- A lantern on a deck, rail or rim, or a floating lantern, gets +1 atmosphere at night (light on water).
- Lanterns on water show a reflection (see `lighting.md`).
- Performance: only the nearest lit lanterns get a real light (keep the existing light budget in `lighting.md`); the rest glow with emission only. No new per-frame work.

**Tests**: every catalog entry has `sits_on`; every host has `surfaces`; a jizo is refused on a deck; a lantern_post is accepted on the bridge deck; moving the bridge moves its lanterns; storing the bridge returns its lanterns to storage.

## Added 11 Dec, 11:40 — kokorozuke icon
40. **心付け (kokorozuke) tip icon**: needs a full, filled icon (painted, like the coin icon), not only the glowing outline. Use it everywhere tips appear: HUD counter, rush payment (item 18), notifications, reward modal, stall modal. The outline style stays only for small map/status icons (D76). Make it match the new realistic art (item 29).

## Added 11 Dec, 11:41 — currency as icons
41. **Currencies always shown as icons, never as words.** Every price, cost, reward and balance shows the currency icon next to the number (coin icon, 心付け icon from item 40, and any other currency), never "coins", "mon", "tips", "kokorozuke" or similar text. Applies everywhere: HUD, shops, stall and factory modals, confirmation and reward modals, notifications, rush, upgrades, day report, tooltips.
   - Build one shared price widget (icon + number) and use it everywhere; no hand-made price labels.
   - Translations: remove currency words from price strings in all 10 languages; strings use a placeholder that the widget fills with the icon.
   - Icon and number stay the same height and aligned; the number uses the UI number font (item 3).
   - Test: scan UI scenes and translation files for currency words next to numbers; fail if any are found.

## Added 11 Dec, 11:42 — NPC name plate
42. **Bug — text above NPCs spills outside its background.** The name/label plate over NPCs must always contain its text: the background grows to fit the text plus padding (in all 10 languages, longest names included), the text stays centered, nothing pokes out of the edges. This was asked before (overnight list, "name plates fit") and is still broken, so find why the earlier fix didn't hold (e.g. size computed before the font loads, fixed-size panel, scale applied to the text but not the background) and fix it in the shared plate. Keep it in line with item 2 (icon 50% smaller). Test: plates with the longest name in each language, text rect inside background rect.

## Added 11 Dec, 11:45 — Town level and overview
43. **Rename "Market level" to "Town level"** (it covers the farm too). Japanese UI: 町 (machi). Change it everywhere: UI, all 10 translations, docs (gdd, economy, game-flow-v5, decisions), code names where cheap. Keep old saves working: migrate the old save key, don't reset progress. Record it in decisions.md.
44. **Town overview modal**: clicking the Town level badge opens an overview of the whole town:
   - **Citizens**: how many live in town (moved-in residents), plus day customers and night spirits seen today.
   - **Town progress**: current level, bar to the next level, what's still needed, and what the next level unlocks.
   - **Market**: stalls and stores owned, sellers and helpers, atmosphere, today's income.
   - **Farm**: plots and rice plots, animals and pens, workshops, forest unlocked.
   - Each section has a button that jumps to it (e.g. the "My stalls & stores" list from item 8).
   - Uses the new UI style (item 32), currency icons (item 41), reads from existing data only — no new per-frame work.

## Priority
- A. Bugs and polish: 42, 33, 34, 35, 1, 2, 3, 4, 20, 21, 9–12, 37
- B. Clarity: 41, 43, 44, 5, 6, 7, 8, 17, 32, 38
- C. Stalls and pens: 13–16, 18, 31, 36
- D. Farm and build mode: 19, 22–25, 39
- E. Forest and tools: 26–28
- F. Art: 40, 29, 30

Watch the FPS: no new per-frame work for hover, notifications or seats.

## Report at the end
Changed files, how to test each item, what's not done, and the test results. Never say something works without testing it.

## Readings to confirm with the owner
- "Rust action" was read as **Rush** (finish a timer now).
- Auto-delete after 24 *real* minutes (= one game day).
- Eating customers reach their seat with an instant teleport plus a soft fade.
