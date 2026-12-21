# Polish 05 — island and sea: levels 8 to 10, trade, mothership, island (20 Dec 2026)

Note: giant spirits and thieves unlock at **level 3** (already in the game), not at 5 and 8.

Status: requested, not built yet. Comes after `polish-01.md` to `polish-04.md` and `market-events-01.md`. Where this file changes an earlier one, **this file wins**.

**For Claude Code**
- First write `docs/island.md` and `docs/sea-trade.md` from this file. If an older island design exists in `gdd.md`, `world.md`, `game-flow-v5.md` or `docs/endgame.md`, **replace it** and say in `docs/decisions.md` what was replaced.
- Record every rule in `docs/decisions.md` (next free D numbers).
- Update `economy.md`, `game-flow-v5.md`, `world.md`, `mvp-roadmap.md`, `seasons.md`, and the NEXT block in `HANDOFF.md`.
- Build in the phases at the end.
- Follow CLAUDE.md: work on a branch, run `tools/run_tests.sh` + `tools/smoke_play.sh` on the synced copy, don't push, no helper agents, close leftover "AutoFill (Godot)" processes after each run.
- Hibi Town (`~/Documents/GitHub/work/kayba/hibi-town`) is the read-only reference for its ship flow and chapters. Read it, never change it.
- Everything data-driven (`.tres` in `data/`); every reward or payment is a request → validated result with a request id (rule 6); timers are UTC timestamps (rule 5); all text in 10 languages; filled icons, names under icons, currency as icons.

---

## 0. Fix first: Tetsu the fisherman
- Right now all the fishermen (Tetsu) stand together in one place. Wrong.
- **One fisherman per owned water body**: each river section, lake and sea zone the player owns gets its own fisherman, fishing in that water.
- **Owning the water is enough.** The land next to it doesn't need to be bought.
- Fishermen can **swim** as well as walk (new swim animation) and use the shortest way, by water or land, to deliver their catch.
- Hiring more fishermen (polish-02 #33) assigns each new one to a water body without a fisherman. The pen/staff modal shows which water each one works.
- Test: N owned water bodies → N fishermen in N different places; nobody standing in a group.

---

## 1. Recap: the island, rebuilt

### The story
The island is **Hoshimi-jima (星見島, "Star-watching Island")**, out at sea beyond the market's lake and port.

- Long ago, Grandmother (whose farm the player inherits in Chapter 1) was the **keeper of the island's Lantern Shrine**: a great stone lighthouse whose spirit flame guided friendly spirits across the sea to the night market.
- When Grandmother grew old and moved to the farm, the flame went out. The island became quiet and overgrown. Without the light, the spirits lost their way, and the **giant spirits started wandering into the market** confused and hungry. That's why they come every night (`market-events-01.md`).
- At level 10 the player finds out, through a letter in the farmhouse (Chapter 10), that Grandmother's old ship, the **mothership**, is still waiting at the port.
- The player sails to the island, meets the people and spirits who stayed (the **old lighthouse keeper** and a **shy fox shrine-maiden spirit**, both picked from the 86-character cast), and slowly **restores the island**.
- Relighting the Lantern Shrine is the big goal. Each stage of the light makes the giants calmer: they come to the island festival instead of troubling the market.

### What the player does there
1. **Restore the island** in big projects that need lots of farm goods, factory goods, materials and coins. This is the endgame sink once the farm and market run on their own.
2. **Run island tourism**: bring paying passengers from the market (tickets), build attractions (onsen hot spring, viewpoint, beach, shrine, lodge), and earn from visitors.
3. **Island-only resources**: island crops (shīkwāsā citrus, pineapple, sugarcane, island goya), reef fish, pearls, coral-safe seaweed and island materials. They unlock new recipes on the mainland and new export goods.
4. **Explore**: tide pools, a sea cave, a hilltop forest. Same tool rules as the woods (polish-03 #15); deeper places open as the island is restored.
5. **The Lantern Festival**: once the shrine is relit, a festival on full-moon nights where the giant spirits come peacefully, with big rewards (replaces the rare-giant chaos with a celebration).

### Island restoration projects (chapters 10 onwards)
| # | Project | Unlocks |
| --- | --- | --- |
| 1 | Clear the island port and beach | ticket passengers can land; the beach attraction |
| 2 | Repair the keeper's house | island storehouse, island build mode |
| 3 | Revive the island fields | island crops |
| 4 | Restore the onsen | tourist income ×1.5, a rest place for tourists |
| 5 | Lantern Shrine, stage 1 (stone tower) | calm nights more common in the market |
| 6 | Reef pier and diving spot | reef fish, pearls |
| 7 | Island lodge (ryokan) | tourists stay overnight, double ticket value |
| 8 | Lantern Shrine, stage 2 (relight the flame) | **Lantern Festival**; strong giant nights become rare |
| 9 | Sea cave and hilltop forest | rare island materials, collection pages |

Each project has several stages, each asking for goods, materials and coins (set in `economy.md`, sized for automated production). Projects show in a **Restoration board** on the island.

---

## 2. Level plan: 8 → 10

| Level | Unlocks | Chapter |
| --- | --- | --- |
| **8** | **mountain** area (polish-03 #39): iron, stone, rare materials, wild animals; mountain-only crafting materials needed for the mothership | **Chapter 8 — The mountain path** |
| **9** | **sea water** (lowered from its old level to 9), port, trade ship (import/export), import shop, tourist liner, sea fishermen | **Chapter 9 — The open sea** |
| **10** | **mothership**, island, ticket stall becomes the island ticket office | **Chapter 10 — Grandmother's lantern** |

### Chapter 8 — The mountain path
(Giant spirits and thieves already unlock at **level 3** — see `market-events-01.md`. They are not part of this chapter.)
1. Open the mountain on the world map.
2. Buy a pickaxe and break your first mountain rocks.
3. Gather 20 iron.
4. Catch or calm a wild mountain animal.
5. Craft rope at the craft table.
6. Hear the lighthouse rumour from a mountain traveller (first hint of the island story).

### Chapter 9 — The open sea
1. Buy your first sea water.
2. Hire a sea fisherman.
3. Repair the port.
4. Fill your first export contract (at least 1 crate).
5. Open the import shop.
6. Complete 3 import requests in time.
7. Welcome the first tourist liner (serve 10 tourists).

### Chapter 10 — Grandmother's lantern
1. Read Grandmother's letter in the farmhouse.
2. Unlock the mothership.
3. Sell 10 island tickets.
4. Sail to the island.
5. Meet the lighthouse keeper.
6. Start Project 1 (clear the port and beach).

Chapter order rules (polish-03 #36): no step needs something a later step unlocks. Already-done steps reward at once (polish-02 #9).

---

## 3. Sea trade (level 9)

### Unlocking the sea
- Sea water unlocks at **level 9** (was higher). Buying the first sea zone opens the **port**, the **trade ship**, the **import shop** and **sea fishing**.

### Trade partners
Three made-up overseas ports, each with its own flag, likes and goods (no real countries):
| Partner | Wants (exports) | Sells (imports) |
| --- | --- | --- |
| **Port Kohaku** (warm south) | rice, pickles, tea, candles | spices, sugar, tropical fruit, coconut |
| **Port Shirayuki** (cold north) | jam, honey, warm clothes and dyes, charcoal | wool, smoked fish, berries, dairy |
| **Port Seiran** (far west) | silk/woven cloth, pottery, sake ingredients, pearls (after the island) | porcelain, glass, cocoa, coffee beans, books |

Each partner has a **friendship level** (more contracts filled → better contracts and rarer imports).

### Export contracts (big quantities)
- The trade ship docks on a schedule shown in the forecast (e.g. every 2 game days).
- Each visit brings an **export contract**: 3–6 crates, each asking for a big quantity of one item (30–150 units, scaling with level). Items follow the season rule (polish-02 #40).
- Fill crates any time before the ship leaves. Each crate pays on its own; **all crates filled = big bonus** (coins, 心付け, partner friendship, a rare foreign seed or decoration).
- Unfilled crates: no penalty, the bonus is just lost.
- One request per crate fill (rule 6). Ship departure animation; the next ship time shows in the forecast.

### Import shop
- A market store selling **imported goods** bought from the trade ship.
- **Buying cargo**: when the ship docks, the player can buy its cargo (prices in coins or 心付け) and can **pre-order** goods for the next ship.
- **Customer requests**: the shop receives requests automatically, at random:
  - **At most 5 requests per 48 real minutes**, and at most 5 open at the same time.
  - Each request asks for 1–3 imported goods, with a deadline (one game day, 24 min).
  - **The player can't refuse a request.**
  - **Fair rule**: a request only asks for goods that are in stock or arrive on a ship **before** its deadline (same idea as polish-02 #40). The request shows which ship brings each good.
  - Delivered in time → payment + tips + a heart up with that customer.
  - **Missed** → the player **pays back 30%** of the request's value and **loses a heart** with that customer; the market mood drops (§6).
- The import shop has a section dot (polish-04 #31) when a request can be delivered.

---

## 4. The tourist liner (level 9) — the owner's idea, worked out

**The idea**: a smaller cousin of the mothership, a luxury liner, brings tourists from overseas to the market.

**What tourists do**
- Arrive on a schedule (forecast shows it), 20–40 per visit, for about half a game day.
- Spend more than local customers (about 1.5×) and **tip more** (more 心付け).
- Want **souvenirs**: crafted items and farm goods packed as gifts (craft table, polish-03 #21).
- Take photos at decorated landmarks (atmosphere matters).
- From level 10, about half of them **buy island tickets** (feeds §5).
- How many come depends on the **market mood** (§6) and the town's atmosphere.

**Is it worth adding?** Yes, with one change: **reuse the 4× luxury ship that already sits in the sea (polish-04 #27) as the tourist liner**, so it's not a new model.

Rough numbers (to tune in `economy.md`):
- Level 9 day without tourists: ~120 customers × ~25 coins ≈ 3,000 coins.
- Tourist visit: 30 tourists × ~25 × 1.5 ≈ 1,100 coins + ~60 心付け in tips + souvenir sales.
- One visit every 2 game days ≈ **+15–20% income**: a noticeable boost and a reason to keep the market tidy, without breaking the economy.

It connects the loops: tourists → stalls and souvenirs (farm and craft table) → island tickets (ship) → island tourism (endgame). It costs little to build: the ship model exists, and tourists reuse cast models with travel accessories (hat, camera, small suitcase).

---

## 5. Mothership, island tickets and voyages (level 10)

### Remove the old island unlock
Remove whatever unlocked the island before. **The island unlocks only through the mothership at level 10.**

### Unlocking the mothership
1. The **level 10 level-up modal** says the mothership can now be unlocked and shows it (3D preview).
2. Clicking "Show me" (or closing the modal) moves the **camera to the port and zooms in on the mothership** (moored, a little worn, covered with a tarp).
3. Clicking the mothership opens its unlock modal, with confirmation:
   - **88,888 coins**
   - **666 心付け**
   - **materials**: 300 wood, 200 stone, 100 bamboo, 80 rope (craft table), 50 iron (mountain), 20 rare materials (tunable).
4. On unlock: repair animation (tarp off, sails up), reward modal, and chapter step done.

### Travelling
- Click the mothership → **"Go to the island"** → the ship leaves the port (animation, **skippable**) → arrive at the island port.
- **Leaving the island needs the ship too.** On the island, the mothership is **moored at the island port**; click it → "Return to the mainland" → animation (skippable).
- **While on the island, nothing on the mainland can be touched.** Tell the player the first time they arrive ("You're on Hoshimi-jima. To manage the farm or market, sail back first.").
- **Any button that leads to a mainland area** (orders, map to farm, a mainland notification…) asks "Leave the island?" → confirmation → ship animation (skippable) → arrive at the mainland port.
- Mainland staff and automation **keep working** while the player is on the island.
- **Market events while away**: thieves are handled by guards only. Giants are handled by defences only (calm nights end automatically if defended; other nights follow the usual capped loss). A notification offers to sail back.

### The island ticket office (replaces the old ticket stall)
- The ticket stall now **sells tickets to Hoshimi-jima**. Tourists and local customers queue to buy them.
- **Upgrades**: more windows (1 → 3), faster sellers, a longer queue area, higher ticket price tier.
- A queue that's too long lowers the market mood (§6).
- After buying, passengers walk to the port and **board the mothership** (capacity shown, upgradable: 12 → 24 → 40).

### Voyages with passengers
- **Without a crew**: when the ship is full (or any time the player wants), the player presses **"Set sail"** and **rides along** to the island. Passengers waiting too long at the port lower the market mood.
- **The voyage** (~30–60 s, skippable after the first time) can have a random event:

| Event | Chance | What happens |
| --- | --- | --- |
| Calm sea | 50% | nothing |
| Dolphins / whale | 15% | passengers happy: +tips |
| Floating crate | 15% | click it: bonus materials or a foreign seed |
| Fog | 10% | slower trip; lanterns on the ship help |
| **Pirates** | 10% (less with a lookout or ship guards) | mini-game below |

- **Pirates**: a cute, comic pirate crew (the "Kaizoku-neko" — cat-eared pirates, never scary). They throw grappling hooks onto the ship. **Click the hooks to cut them** before time runs out, or **pay a toll** in goods.
  - Success: they sail off sulking and drop a small reward chest.
  - Failure: they take a small part of the cargo/ticket income for that trip (capped at 10%). **Passengers are never harmed.**
  - Defences: ship guards, a water-cannon upgrade, a lookout crew member.

### Hiring a crew (automatic voyages)
- At the port, hire a **captain** (required) plus **sailors** (faster trips), a **lookout** (warns of pirates, fewer pirate events) and a **cook** (happier passengers, more tips).
- **Hire once** (one-time fee in goods and materials), then **pay a daily wage** in coins + goods + materials, taken automatically at midnight. Expensive on purpose: it's an endgame sink.
- With a captain, the ship **sails passenger trips by itself** whenever it's full. The player still travels by clicking "Go to the island": the ship picks them up (short wait, skippable).
- **If the wage can't be paid**: the crew stops working and the unpaid wage becomes **debt that grows every day (interest +10% per day)**. To get the crew back, pay the debt.
  - *Suggested cap*: interest stops at +100% of the original debt, so a player who stops playing for a while isn't ruined. Confirm with the owner.

---

## 6. Market mood (the "angry bar")

A **Market mood** bar (気分) next to the Town level card, from **Thriving** to **Upset**. It shows how happy the town is with the market.

**What lowers it**
- Orders and import requests missed (hearts lost).
- Giant damage (stalls knocked over, frozen).
- Thieves escaping.
- Ticket queues and port waits that are too long.
- Customers leaving without being served (out of stock, no seat in the rain, patience out).
- Stalls empty for a long time.

**What raises it**
- Orders and requests delivered in time.
- Giants fed happily; thieves caught.
- Short queues, served fast.
- Atmosphere (decorations), clean and lit market at night.
- Festivals, tourist satisfaction.

**Effects** (never a game over, never blocks progress):
| Mood | Effect |
| --- | --- |
| Thriving | +20% tips, more rare customers, tourist liner brings more tourists |
| Happy | normal, small tip bonus |
| Calm | normal |
| Grumpy | fewer customers (−15%), lower tips |
| Upset | fewer customers (−30%), no rare customers, the tourist liner skips a visit |

- Mood slowly drifts back toward Calm over time.
- Clicking the bar opens **"Why?"**: the last changes with their reasons ("−5 · Order for Mio missed", "+3 · Fed Ōgama"), and tips to improve.
- Also shown in the Town overview (polish-02 #20).

---

## 7. HUD and modals touched
- Level-up modal: level 10 shows the mothership with a 3D preview (polish-04 #36 style, "Got it" button).
- Forecast (market-events-01 Phase 4) also shows the trade ship, tourist liner and passenger voyage schedule.
- Market mood bar next to the Town level card.
- Section dots on the import shop, port and ticket office.
- All payments, unlocks and wages go through confirmation modals (polish-01 #6) and reward modals (polish-01 #7).

## 8. Models and art (owner generates with Tripo; placeholders until then)
- Mothership: worn version (tarp) and repaired version, at the mainland port and moored at the island port.
- Trade ship (from polish-02 #36), tourist liner (the 4× luxury ship), small pirate ship.
- Island: port, beach, keeper's house, fields, onsen, Lantern Shrine (3 stages: ruined, stone tower, lit), reef pier, lodge, sea cave entrance, hilltop forest.
- Characters: lighthouse keeper and fox shrine maiden (from the 86 cast), crew (captain, sailor, lookout, cook), pirates (3 variants), tourists (cast models + hat/camera/suitcase).
- Fisherman swim animation.
- I'll write the Tripo prompts separately when the owner asks.

## 9. Build phases
1. **Fix Tetsu** (§0).
2. **Level 8 chapter** (§2): the mountain path (mountain from polish-03 #39).
3. **Sea at level 9**: port, trade ship, export contracts, partners (§3).
4. **Import shop** with requests and penalties (§3).
5. **Market mood** (§6).
6. **Tourist liner** (§4).
7. **Mothership unlock, travel, island lock-out rules** (§5).
8. **Ticket office, passengers, voyages, pirates, crew** (§5).
9. **Island**: story, keeper, Restoration board, Projects 1–3 first (§1); then the rest one by one.
10. **Lantern Festival** after Project 8.
11. **Beauty scores and tasks** (§11).
12. **Challenges** (§13).
13. **Milestones** (§14).
14. **Overnight playtest, balance, art and report** (§12): runs after the above and loops until the targets are met.

## 10. Tests
- One fisherman per owned water body, even without the land next to it.
- Sea, trade and import shop locked before level 9; the mothership and island locked before level 10; no other way to reach the island.
- Import requests: max 5 per 48 minutes and 5 open; only for goods available before the deadline; missed → exactly 30% paid back and one heart lost, once.
- Export crates pay once each; the full-contract bonus pays once.
- The mothership unlock takes exactly the listed cost, once.
- On the island, every mainland action asks to leave first; the ship animation can be skipped.
- Voyage events follow their chances; pirates never harm passengers; losses capped at 10%.
- Crew wages taken at midnight; unpaid → crew stops, debt grows 10%/day, capped; paying the debt brings the crew back.
- Market mood changes only from the listed sources, drifts back to Calm, and its effects apply at each tier.
- Restoration stages take their cost once and unlock what they say.

## 11. Beauty tasks: make the town look good
New scores, shown in the Town overview (polish-02 #20) and used by tasks, chapters, the market mood (§6) and the tourist liner (§4). All data-driven.

| Score | Measures | Raised by |
| --- | --- | --- |
| **Market beauty** (atmosphere) | decorations, lights at night, paths, flowers, no empty spots, matching themes | lanterns along paths and the lake, flower beds, benches, banners, tidy stall rows |
| **Farm tidiness** | plots grouped in fields, fences and paths, no debris (weeds, rocks, stumps), animals in pens, workshops lined up | clearing debris, paths, fences, grouping plots, hedges |
| **Farmhouse coziness** | furniture per room, lights, rugs, plants, a room theme set, lights on at night | furniture, lamps, plants, matching sets |

**Tasks and chapters** (mix these into the daily tasks, polish-02 #11, and add a few chapter steps):
- "Place 5 lanterns along the lake path", "Plant 3 flower beds in the market", "Reach market beauty 50".
- "Clear all debris from the farm", "Put a fence around your crop field", "Build a path from the farmhouse to the fields", "Reach farm tidiness 40".
- "Furnish the bedroom with a bed, a lamp and a plant", "Complete a furniture set", "Reach farmhouse coziness 30".
- Rewards: coins, decorations, and small permanent bonuses (higher market beauty → more customers and tourists; higher farm tidiness → helpers work a bit faster; higher coziness → better daily login gift / rested bonus).
- Tasks never ask for decorations the player can't buy yet (polish-02 #12).

## 12. Overnight work: play, balance, finish (owner is asleep)

**Work all night on your own.** Make every decision yourself and write each one in `docs/decisions.md` with a short reason; the owner will review in the morning. Don't stop to ask. Only stop before something that can't be undone (deleting the owner's files, pushing, changing the Hibi Town repo). Keep committing small, focused commits on the branch. Keep `HANDOFF.md` and a running `docs/progress/2026-12-20-overnight.md` up to date so a crash loses nothing.

### 12.1 Order of work
1. Finish the open items of polish-01 to polish-05 and market-events-01, bugs first.
2. Then playtest and balance (12.2–12.4) in loops: play → measure → fix → play again, until the targets in 12.3 are met and nothing feels broken or boring.
3. Then art (12.5).
4. Final report (12.6).

### 12.2 Play the whole game from a new save
- Build an **automated playtest bot** (debug only, never in release builds) that starts a **new game** and plays like a real player: follows the chapters and tasks, plants, harvests, fills stalls and orders, buys plots, hires staff, feeds giants, catches thieves, trades, unlocks the mothership, goes to the island.
- Run it at accelerated time where possible, and also play real-time stretches with `tools/smoke_play.sh` to check feel, UI and FPS.
- Take screenshots at every chapter step and level-up (`docs/progress/playtest/`), and look at them: wrong layouts, overlaps, missing art, text spilling out, ugly spots.
- Check **every detail** on the way: the story makes sense in order, chapter steps are in a logical order and always doable, every button works, every modal fits, no dead ends, no soft-locks, nothing asks for what isn't unlocked, notifications are useful and not spammy.
- Run at least **3 full playthroughs** with different play styles: a farm-focused player, a market-focused player, and a "decorator" who spends a lot on decorations. Fix problems between runs.

### 12.3 Pacing targets (cozy grind for Steam)
The game should feel generous early, steady in the middle, and give long-term goals later. Tune `economy.md` until a normal player lands near these:

| Milestone | Play time (from a new save) |
| --- | --- |
| Level 2 | 20–30 min |
| Level 3 (giants and thieves) | ~1 h |
| Level 5 | 3–4 h |
| Level 8 (mountain) | 12–15 h |
| Level 9 (sea and trade) | 18–22 h |
| Level 10 (mothership, island) | 25–35 h |
| Lantern Shrine relit (Project 8) | 60–80 h |
| Everything collected | 100 h+ |

- Every session of 20–40 minutes should end with at least one "nice moment" (a level-up, an unlock, a rare customer, a big order, a new decoration).
- The player should never wait with nothing to do for more than ~2 minutes in the first 5 hours.
- No single action should feel mandatory and boring. If something is done 50 times, add automation or a bigger version later.
- Money should always have something worth buying, but the next big goal should take a few sessions.

### 12.4 Analytics report
Log during every playthrough and write `docs/progress/2026-12-20-balance-report.md` with:
- **Time to each level** (play time and in-game days) and to each unlock (pens, factories, mountain, sea, mothership, island projects).
- **Coins, 心付け and main materials** at each level: earned, spent, held.
- **Income per source** (crops, factory goods, stalls, orders, exports, import shop, tourists, tickets, events) and **spending per sink** (plots, buildings, staff, wages, decorations, mothership, projects), per level.
- **How long each main loop takes**: one crop cycle, one factory batch, filling a stall, an export contract, a voyage.
- How many times the bot had nothing useful to do, and for how long.
- Giants and thieves: success rate, losses, rewards.
- Market mood over time and what moved it.
- **Before/after tables** for every balance change, with the reason.
- A short "What feels good / what still feels slow or boring" section.

### 12.5 Art
- Make the best art possible with what's in the repo: follow `art-bible.md`, `docs/faces.md`, `docs/cast.md`, `assets/refs/` and the existing models, so everything matches the current style (hand-painted, Ghibli-like, round heads, warm light).
- For missing art, use the tools available on the Mac (Blender scripting if installed, Godot scenes, painted textures, recolours and recombinations of existing assets) to make clean, on-style versions. Replace grey placeholders wherever possible.
- Anything that really needs Tripo: list it in `docs/requests/art-to-generate.md` with a ready-to-paste prompt in the same format as `docs/object-prompts.md` and `market-events-01-prompts.md`, so the owner can generate it in the morning.
- D24: never copy Oboro no Ichi or use its images.

### 12.6 Morning report (top of `HANDOFF.md`)
- What's done, what's partly done, what's not started, with an honest status per item.
- The balance report summary (12.4) and the final pacing table vs the targets.
- The decisions made overnight (links to `decisions.md`).
- FPS on the Mac in farm, market, island, and during a giant night.
- The list of art the owner still needs to generate.
- Never say something works without testing it.

## 13. Challenges (kept, alongside the new story)
- **Keep the existing challenge system.** Challenges are a side activity with their own rewards; they don't change or block the chapters or the story.
- Challenges **appear after chapter 12**, as now. When new chapters are added after chapter 12, challenges keep running next to them. Chapter numbering and challenge unlocks stay independent.
- Check that challenge goals fit the new content (sea, trade, island, giants, beauty scores) and add new challenges for it. Same rules as tasks: never ask for something not unlocked or not available in the season (polish-02 #12, #40).
- **Status markers on the Challenges button and on each challenge card** (shared notice-dot component, polish-04 #31):

| Status | Marker |
| --- | --- |
| New challenge available | small white dot |
| Ongoing | no dot; small progress ring with count (e.g. 3/5) |
| Almost out of time (last 10% of its time, or under 5 min) | orange pulsing dot + timer |
| Done, reward to claim | gold dot with ✓ |

- The button shows the **most urgent** marker: gold ✓ > orange > white. Each marker has its own icon shape (not colour only) for colour-blind players.
- Claim all works for challenges too (one batch request — polish-02 #10).
- Test: each status shows the right marker; the button shows the most urgent; markers clear after claiming or viewing.

## 14. Milestones (side goals)
Long-term side goals for completionists. Separate from chapters, tasks and challenges: they never block the story.

| Milestone | Goal | Big reward (100%) |
| --- | --- | --- |
| **Farm landowner** | buy all farm land | farm monument statue (unique decoration) + title |
| **Farm waters** | buy all farm water (rivers, ponds, lake) | golden koi pond decoration + fishermen work faster |
| **Market landowner** | buy all market land | market gate lantern arch (unique) + title |
| **Market waters** | buy all market water (lake, river, sea zones) | festival boat decoration + more tourists |
| **Mountain explorer** (side) | unlock every mountain area | mountain shrine decoration + title |
| **Mountain cleared** (side) | clear every mountain area (all rocks, trees and spots gathered at least once) | rare mountain pet/companion decoration + tools last longer |

- **Stages**: each milestone pays a small reward at **25%, 50% and 75%**, and the big reward at **100%**.
- **Progress** shown as % bars in the Town overview (polish-02 #20), in a **Milestones** tab of the collection book, and in the land office (land and water %).
- Status markers like challenges (§13): gold ✓ when a stage reward is ready to claim.
- Each 100% milestone is also a **Steam achievement** (GodotSteam).
- Unique rewards can't be bought anywhere else. Permanent bonuses are small, so they feel good but don't break the economy.
- Data-driven (`data/milestones/`); progress computed from the existing land/water ownership and mountain clear state, updated on signals (no per-frame checks).
- Add the expected time to reach each milestone to the balance report (§12.4).
- Test: buying the last plot/water triggers 100% once; stage rewards pay once; progress survives save/reload.

## Report at the end
Changed files, how to test each part in game (add debug commands: set level, spawn trade ship / liner / pirates, set mood, add debt), what's not done, test results, and FPS before and after (the island is a new scene: keep it within budget). Never say something works without testing it.

## Readings to confirm with the owner
- Island name **Hoshimi-jima** and the Grandmother / Lantern Shrine story.
- The **mothership is also the passenger ship**: one ship for the player and the ticket passengers. With a crew, it runs trips by itself and picks the player up when called.
- Mothership cost: 88,888 coins + **666 心付け** + the listed materials ("666" read as 心付け).
- Import requests: max 5 per 48 minutes, deadline one game day, 30% payback + 1 heart lost when missed.
- Crew debt interest +10% per day, capped at +100%.
- Tourist liner = the 4× luxury ship from polish-04 #27.
- Three made-up trade partners (Kohaku, Shirayuki, Seiran).
- Pirates are cute cat-eared pirates; passengers are never harmed.