# Polish 04 — owner's list (12 Dec 2026, 01:18)

Status: requested, not built yet. Comes after `polish-01.md`, `polish-02.md` and `polish-03.md`. Where an item here changes an earlier one, **this file wins** (each item says which one it replaces).
Screenshot: `docs/requests/polish-04/menu-buttons-misaligned.png`.

**For Claude Code**
- Record each rule in `docs/decisions.md` (next free D numbers).
- Update the docs it touches (`ui-localization.md`, `economy.md`, `art-bible.md`, `world.md`, `game-flow-v5.md`, `lighting.md`) and the NEXT block in `HANDOFF.md`.
- Build in the priority order at the end.
- Follow CLAUDE.md: work on a branch, run `tools/run_tests.sh` + `tools/smoke_play.sh` on the synced copy, don't push, no helper agents, and close leftover "AutoFill (Godot)" processes after each run.
- Hibi Town (`~/Documents/GitHub/work/kayba/hibi-town`) is the read-only reference for the build mode (rooms included), walls and floors, the lost & found modal and the 3D map. Read it, never change it.

## Bugs
1. **Modal input** (root cause of the hover blinking: polish-01 #33, #34; polish-02 #15). While the mouse is over a modal, only the modal gets hover, click and scroll. Nothing under it may react: no world hover highlight, no camera scroll, no tooltips from the map. Fix it once in a shared input gate and add a test.
2. **Build mode in the market still shows the footprint grid**, even though it was removed (polish-03 #9). Remove it.
3. **"Make" lags.** After clicking Make, the item must appear on the slot at once. Update the UI optimistically as "pending", then confirm when the result comes back. Roll back with a message if it's refused. Success sound and animation play only after it's accepted (architecture rule 7).
4. **Text over NPCs spills out of its card** (polish-01 #42 is still not fixed). The card must fit any text in all 10 languages. Use autowrap with a max width, and the card resizes from the real text size after the font loads. Test it with the longest strings.
5. **Misaligned buttons** (see `menu-buttons-misaligned.png`: "Hide the interface" wraps to two lines and pushes its icon up). This must never happen anywhere in the game:
   - Every grid button gets a fixed-size cell, with the icon at a fixed position.
   - The label area has a fixed height of 2 lines, aligned to the top. Long labels wrap or shrink; they never move the icon.
   - Fix it in the shared button and menu components and audit every screen.
6. **Buttons have a fixed size** and never scale. The content fits inside: the "X" in the stall modal is scaled right now. Remove every scale-on-hover or scale-to-fit on buttons and use a colour or glow change for hover instead.

## Font
7. **Change the game font** to one with a Japanese feel.
   - Pick an open-licence font (SIL OFL) with a Japanese brush or soft-gothic style, for titles and for body text.
   - It must cover all 10 languages: Latin with Vietnamese diacritics, Cyrillic, Japanese, Simplified Chinese and Korean. Use matching fallback fonts where one font can't cover everything.
   - Before switching, show the owner 2–3 options as a screenshot of the same UI.
   - Update `ui-localization.md` and keep the number font readable (polish-01 #3).

## Build mode (fixes polish-03 #4–11; this flow wins)
8. **Opening Place** shows the owned items first. The **Shop** button sits at the top and is a normal small button, not a big one.
9. **Selecting an owned item** lets the player place it right away. Right click or Esc deselects it.
10. **Every item placed in this session** shows a small "X" above it to remove it.
11. **Clicking a placed item** selects it:
    - A green outline appears around its footprint, the same as while placing.
    - Small buttons appear above it, with no card background: **X**, **Move**, **Sell**, **Put back** (only those possible for that item).
    - Right click or Esc deselects it.
12. **Trees, bushes and other plants** can be selected and moved in the normal build mode. In **tree build mode** (planting trees, polish-03 #11), only trees can be placed.
13. **Save button**: saves the layout without leaving build mode and with no confirmation. Done and Discard keep their confirmation (polish-03 #7).
14. **Next to the Place button**, show the currently selected item and a **Buy one more** button.
15. **Build mode only exists in the farm and the market.** The farmhouse has its own interior build (#24). There's no build mode in the forest, the mountain or on the map.
16. **Pens bring their own fences.** Remove the old fences around the default cow barn and chicken coop. Fences are part of each pen model and move with it.

## Farm plots
17. **Plots start untilled**, both new plots and the plots at the start of the game. The player tills them (till action) before planting. Add chapter tasks for **till a plot** and **plant rice**.
18. **Plot counts** (replaces polish-01 #19, keeping Hibi Town's buying flow from polish-03 #30): start with **15 plots**; a plot group holds at most **50**.
19. **Rush on every timer slot**:
    - Every making slot, and every plot, pen or factory with a timer, has a Rush option (polish-01 #18).
    - Redesign the Rush button: a filled icon, the price shown with a currency icon, and a fixed size (#6).
20. **Redraw the tea leaf factory** in the realistic style used for crops and trees.
21. **New factory icons** that match the new art (filled icons).

## Animals and nature art
22. **Redraw all animals and bugs** in the realistic style used for crops and trees. They move around on their own with real animations (idle, walk, eat, sleep; bugs flutter and hop).
    - **More wild animal kinds** in the forest and the mountain, with rarity ranks.
    - **Performance**: animate only what's on screen and use cheap animations for faraway animals.
23. **Remove the willow trees** under the guard post.

## Farmhouse
24. **Entering the farmhouse** shows the room with two buttons: **Build** and **Lights on/off**.
    - Build opens the interior build mode: place, move and remove furniture, change wall and floor designs, and unlock rooms.
    - It works like Hibi Town's interior build mode with rooms. Read it and match it.
    - It uses the same shop as the outside build mode (polish-03 #29).

## Market and world
25. **Market size** (replaces polish-03 #25): go back to the original size, then make it **2× bigger** by extending the area near the lake. Keep chunking and LOD for FPS.
26. **The bridge to the temple** lines up with the middle of the temple gate.
27. **A luxury ship always sits in the sea**, about 4× bigger than the current ship. It's a big beautiful landmark, separate from the trade ships (polish-02 #36). It must use LOD.
28. **Land that isn't bought yet**: clicking it in the market opens a small modal saying the land isn't owned yet, with an **Open land office** button.
    - **Remove renting**: land is only bought (replaces the rent wording in polish-02 #25 and polish-03 #27).
29. **The forest store** sells the clearing and gathering tools (polish-03 #15).
30. **Clearing tools work on everything in the forest**: every tree, rock and bush there, decorative ones included.
31. **The guard post modal** works like Hibi Town's lost & found modal (read it and match it).

## Maps
32. **Redraw the world map and the land office map in 3D**, like Hibi Town's map but 3D: real terrain, buildings, water and trees, with light animation (water, clouds, smoke, boats). They're currently flat with no animation. Keep the cost low: a small dedicated scene, rendered only while the map is open.
33. **Remove the Farm / Market / Forest switch**, since the map replaces it. The map button gets a clear map icon.

## HUD (updates polish-02 #17–18)
34. **Burger menu** now also holds **Storehouse** and **Collection book**.
35. **Bottom right**:
    - Remove the "+" button.
    - Stack the remaining buttons vertically, in this order from top to bottom: **Orders – Quests – Shop – Build** (Build last).
    - All buttons the same fixed size (#5, #6).

## Modals
36. **Level-up modal**:
    - It gets a **Got it** button to close it.
    - When a level unlocks hiring staff, it explains what that staff does.
37. **Decorations**: clicking a decoration in the world no longer opens a details modal (replaces polish-01 #5 for decorations). Details stay available from the store and the inventory.
38. **Chapter hint button**: shows a hint for the current step. It can point at the right building or button with a gentle highlight or arrow.

## Progression and skills
39. **Slower levelling**: planting crops alone must not reach level 2.
    - Rebalance the XP curve in `economy.md`. Early levels should take a real play session: about 20–30 minutes for level 2. Later levels get slower.
    - Show the curve in the decision.
40. **Skill tree like Diablo 4** (updates polish-03 #24):
    - A visual tree of nodes linked by lines. Hovering a node shows a tooltip with its name, effect, rank, requirements and what it leads to.
    - **3× as many nodes** as now, spread over the branches.
    - A **notice dot** on the Town level card while skill points are unspent.
    - Data-driven (`data/`); effects are applied by the backend (architecture rule 6).

## Priority
- A. Bugs: 1, 2, 3, 4, 5, 6
- B. Build mode: 8–16
- C. HUD and modals: 34, 35, 33, 36, 37, 38
- D. Plots and progression: 17, 18, 39, 19
- E. Skills: 40
- F. Market and world: 28, 25, 26, 29, 30, 31, 23, 27
- G. Farmhouse: 24
- H. Font: 7 (show the owner the options first)
- I. Art: 20, 21, 22
- J. Maps: 32

**Watch the FPS:** the ×2 market, the 4× luxury ship, the animated animals and the 3D maps must stay within budget. Report FPS before and after on the Mac.

## Report at the end
Changed files, how to test each item, what's not done, and the test results. Never say something works without testing it.

## Readings to confirm with the owner
- #15: "build mode only in farm and market" still allows the farmhouse's own interior build (#24).
- #18: 15 plots at the start, at most 50 per plot group, prices follow Hibi Town's flow.
- #39: about 20–30 minutes of play to reach level 2.
- #37: decoration details are still shown from the store and the inventory.
