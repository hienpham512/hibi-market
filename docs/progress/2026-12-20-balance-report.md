# Balance report — 20/21 Dec 2026 overnight (polish-05 §12.4)

**What played:** the balance bot (D1260, `tools/playtest/run_bot.sh <style> <hours>`), a headless pacing simulator that
plays a **new game through the game's own rules** (plant, harvest, till, craft, collect, sell, board orders, goals and
chapters, farm buildings, land, waters, the port, contracts, imports, the Import shop's requests, the mothership,
voyages, the crew, island projects) with a modeled player: actions cost a human's time (2–8 s each), the player acts
40–55% of the time (the rest reading, looking round), customers come at 2 a shop a minute × the mood × the liner.
Three styles, 110 h each: **farm** (fields and workshops first), **market** (shops first, upgrades), **decorator**
(half its spare coins into decorations).

**What it is not:** the scenes. It can't judge feel, UI, layouts or FPS (a window is needed: see the HANDOFF list),
and it can't do what only the scene does (placing pieces on the grid, talking to someone): such chapter steps are
done "the scene's way" after 25 idle minutes and counted below. Human players will differ: slower early (learning),
faster later (helpers and order keepers automate what the bot does by hand). Treat these as relative numbers.

## Final pacing vs the targets (after the changes below)

| Milestone | Target | farm | market | decorator |
| --- | --- | --- | --- | --- |
| Level 2 | 20–30 min | 18 min | 18 min | 18 min |
| Level 3 (giants, thieves) | ~1 h | 0.8 h | 0.8 h | 1.0 h |
| Level 5 | 3–4 h | 2.7 h | 2.7 h | 3.4 h |
| Level 8 (mountain) | 12–15 h | 10.6 h | 11.3 h | 14.8 h |
| Level 9 (sea, trade) | 18–22 h | 15.8 h | 16.9 h | 21.6 h |
| Level 10 | 25–35 h | 22.5 h | 24.5 h | 31.1 h |
| Mothership unlocked | (with level 10) | 29.3 h | 32.3 h | 38.5 h |
| Lantern Shrine relit (Project 8) | 60–80 h | not reached (lodge blocked) | not reached | not reached |
| Everything collected | 100 h+ | level 20 at 109 h | level 19 at 109 h | level 17 at 104 h |

The bot is an efficient player, so landing at or a little under the low end of each range was the aim; a person
lands in the middle. Level 2 at 18 min is 2 min short of the range for the bot: left as is (people read the opening
story and the first chapter's guide; the tutorial costs them time the bot doesn't spend).

## Before / after for every balance change

| Change | Before | After | Why |
| --- | --- | --- | --- |
| XP per level (D1261) | 100 × L^1.5 (×1.5 for 1–3): 150, 420, 780, 800, 1120 … 3160 (level 10) | table: 420, 970, 2790, 3710, 6680, 9780, 21920, 35680, 45650, then 47k → 73k | before: level 10 at 2.5–3.3 h (bot), ten times faster than the targets; set from the bot's XP a minute × each level's target minutes |
| Mothership koban (D1262) | 20 | 10 | koban only from caves (8%) and chests; the ship waited ~14 h after level 10 for gold alone |
| Island projects (D1262) | 8k–80k coins, 20–200 心付, full materials | 60% coins and materials, ⅓ kokorozuke | the stone tower at 100 h; now ports → reef pier at 32–69 h |
| Import shop's level (D1259) | 10 | 9 | Chapter 14 (level 9) asks to open it |
| Sea (D1244) | level 12 | level 9 | polish-05 §2 |
| Mountain (D1244) | level 4 | level 8 | polish-05 §2 |
| Trade ship (D1250) | cargo 20 min in / 40 away; trader 15 / 45 | both a game day in, a game day away; contracts 3–6 crates of 30–150 | polish-05 §3 |

## What feels good / what still feels slow or boring (from the numbers)
- **Good:** the first hour has a level-up every 20–30 min and a chapter every 30 min (chapters 1–10 in ~5 h); the sea
  opens with level 9 and the port ~½ h later, so level 9 brings a run of new things (contracts at 18–23 h,
  imports, the liner); kokorozuke are plentiful by level 10 (~1,350), so the 666 for the mothership isn't the wall.
- **Slow:** after chapter 10 (~5 h) the chapters wait on levels (chapter 13 opens at level 8, ~11 h): about 6 h with
  no new chapter — the daily tasks and challenges must carry those hours (they open after chapter 12). Levels 10–20
  are long by design (reward levels, ~8 h each).
- **Slow:** the mothership comes 7–8 h after level 10 for the farm and market players, the decorator later (it spends
  its coins). Coins are the last thing missing (88,888); fine as a long goal, but say so on the level-10 card.
- **Boring risk:** the bot harvests and replants 15–25 plots thousands of times (2,400 crop cycles by 40 h): helpers
  automate it in the real game (the bot doesn't hire them for work) — make sure the crop keeper is offered early.
- **Blocked:** Project 7 (the lodge) needs dyed cloth and porcelain; the bot never makes cloth → dye, and Seiran's ship
  (porcelain) comes every third visit. A player can, but it's the longest chain on the island: consider allowing the
  Import shop to stock porcelain, or a lodge stage without it.

## Expected time to each milestone (§14, not built yet: estimates from the runs)
- Farm landowner (all farm plots): the bot stops buying at 25 plots; the full 50+ by ~40–50 h at its pace.
- Farm/market waters: river ~3 h, lake ~8 h, sea ~16–22 h; all market water parts: not modeled (scene grid).
- Mountain explorer (all 9 areas): levels 8–12 → ~11–45 h; mountain cleared: not modeled (scene objects).

### Time to each level (play time; game days = play minutes / 24)

| Level | farm | market | decorator | target |
|---|---|---|---|---|
| 2 | 0.3 h (day 0) | 0.3 h (day 0) | 0.3 h (day 0) | 20–30 min |
| 3 | 0.8 h (day 2) | 0.8 h (day 2) | 1.0 h (day 2) | ~1 h |
| 4 | 1.7 h (day 4) | 1.7 h (day 4) | 2.1 h (day 5) |  |
| 5 | 2.7 h (day 6) | 2.7 h (day 6) | 3.4 h (day 8) | 3–4 h |
| 6 | 4.6 h (day 11) | 4.5 h (day 11) | 5.9 h (day 14) |  |
| 7 | 6.7 h (day 16) | 7.3 h (day 18) | 9.5 h (day 23) |  |
| 8 | 10.6 h (day 26) | 11.3 h (day 28) | 14.8 h (day 36) | 12–15 h |
| 9 | 15.8 h (day 39) | 16.9 h (day 42) | 21.6 h (day 54) | 18–22 h |
| 10 | 22.5 h (day 56) | 24.5 h (day 61) | 31.1 h (day 77) | 25–35 h |
| 11 | 29.6 h (day 74) | 32.4 h (day 80) | 41.0 h (day 102) |  |
| 12 | 37.1 h (day 92) | 41.0 h (day 102) | 50.5 h (day 126) |  |
| 13 | 44.7 h (day 111) | 49.7 h (day 124) | 60.3 h (day 150) |  |
| 14 | 52.7 h (day 131) | 58.3 h (day 145) | 70.5 h (day 176) |  |
| 15 | 60.9 h (day 152) | 67.4 h (day 168) | 81.2 h (day 202) |  |
| 16 | 69.3 h (day 173) | 77.1 h (day 192) | 92.4 h (day 230) |  |
| 17 | 78.5 h (day 196) | 87.4 h (day 218) | 104.2 h (day 260) |  |
| 18 | 88.4 h (day 220) | 98.0 h (day 245) | — |  |
| 19 | 98.3 h (day 245) | 109.0 h (day 272) | — |  |
| 20 | 108.8 h (day 271) | — | — |  |

### Unlocks

| Unlock | farm | market | decorator |
|---|---|---|---|
| farm_chicken_coop | 0.3 h | 0.3 h | 1.1 h |
| farm_feed_mill | 1.7 h | 1.7 h | — |
| farm_cow_barn | 1.8 h | 1.8 h | 2.1 h |
| water_river | 1.7 h | 1.7 h | 2.1 h |
| water_lake | 10.6 h | 11.3 h | 14.8 h |
| mountain | 10.6 h | 11.3 h | 14.8 h |
| water_sea | 15.8 h | 16.9 h | 21.7 h |
| port | 16.3 h | 17.4 h | 22.2 h |
| first_export | 18.5 h | 18.6 h | 23.4 h |
| mothership | 29.3 h | 32.3 h | 38.5 h |
| project_port_beach | 31.7 h | 35.0 h | — |
| project_keeper_house | 32.8 h | 36.0 h | — |
| project_fields | 36.3 h | 39.5 h | — |
| project_onsen | 48.1 h | 51.6 h | — |
| project_lantern_tower | 54.6 h | 65.9 h | — |
| project_reef_pier | 57.7 h | 68.9 h | — |
| project_lodge | — | — | — |
| project_lantern_flame | — | — | — |
| lantern_relit | — | — | — |

### Coins and kokorozuke held at each milestone level

| Level | farm | market | decorator |
|---|---|---|---|
| 2 | 729 銭 / 6 心付 | 1237 銭 / 4 心付 | 815 銭 / 7 心付 |
| 3 | 3245 銭 / 16 心付 | 1713 銭 / 20 心付 | 809 銭 / 15 心付 |
| 5 | 9833 銭 / 116 心付 | 6189 銭 / 180 心付 | 1436 銭 / 226 心付 |
| 8 | 13722 銭 / 665 心付 | 10822 銭 / 816 心付 | 5786 銭 / 756 心付 |
| 9 | 23671 銭 / 884 心付 | 22048 銭 / 1046 心付 | 9299 銭 / 1047 心付 |
| 10 | 176191 銭 / 1348 心付 | 177102 銭 / 1376 心付 | 91279 銭 / 1533 心付 |
| 12 | 35712 銭 / 1223 心付 | 31005 銭 / 906 心付 | 447568 銭 / 1613 心付 |
| 15 | 63133 銭 / 372 心付 | 39443 銭 / 85 心付 | 1581272 銭 / 2772 心付 |

### Income by source and spending by sink (whole run, coins)

| Income | farm | market | decorator |
|---|---|---|---|
| crates | 32 | 66 | 32 |
| exports | 112,607 | 86,582 | 17,922 |
| goals | 9,670 | 9,670 | 9,670 |
| import_shop | 75,705 | 57,848 | 14,504 |
| sales | 5,413,285 | 4,964,105 | 4,199,697 |
| tickets | 487,140 | 419,640 | 720 |
| tips | 0 | 0 | 0 |
| voyages | 440,808 | 381,120 | 480 |

| Spending | farm | market | decorator |
|---|---|---|---|
| buildings | 18,040 | 24,670 | 13,480 |
| crew | 5,000 | 5,000 | 0 |
| decorations | 5,472,398 | 4,876,362 | 1,204,381 |
| hiring | 1,300 | 1,300 | 1,300 |
| import_payback | 77,666 | 76,884 | 13,059 |
| island | 222,000 | 222,000 | 0 |
| land | 19,280 | 17,028 | 17,028 |
| mothership | 88,888 | 88,888 | 88,888 |
| port | 3,000 | 3,000 | 3,000 |
| rush | 28,059 | 28,005 | 0 |
| seeds | 402,391 | 371,896 | 248,087 |
| upgrades | 11,660 | 23,020 | 9,940 |
| wages | 127,080 | 122,700 | 0 |

### XP by source (whole run)

| Source | farm | market | decorator |
|---|---|---|---|
| build_farm | 360 | 360 | 360 |
| buy_land | 150 | 75 | 75 |
| claim_goal | 1,390 | 1,390 | 1,390 |
| deliver_import_request | 2,155 | 1,766 | 400 |
| fill_crate | 1,672 | 1,320 | 352 |
| fill_order | 5 | 10 | 5 |
| harvest | 572,321 | 510,791 | 430,609 |
| island_finish | 3,255 | 3,255 | 0 |
| next_chapter | 225 | 225 | 225 |
| open_water | 90 | 90 | 90 |
| repair_port | 120 | 120 | 120 |
| sell | 95,436 | 87,678 | 73,032 |
| till | 32,780 | 29,725 | 24,411 |
| unlock_mothership | 500 | 500 | 500 |
| upgrade | 250 | 490 | 210 |

### Loops

| Loop | farm (count, avg) | market | decorator |
|---|---|---|---|
| crop | 32920, 228s | 29855, 222s | 24509, 229s |
| export_crate | 38 | 30 | 8 |
| import_request | 148 | 125 | 27 |
| order | 1 | 2 | 1 |
| sale | 19521 | 17659 | 19368 |
| voyage | — | — | 1, 45s |

### Idle and forced

- farm: idle steps 2 of 19800; stretches ≥2 min with nothing to do: 0; goals done the scene's way: 267 (unique 34)
- market: idle steps 52 of 19800; stretches ≥2 min with nothing to do: 0; goals done the scene's way: 266 (unique 33)
- decorator: idle steps 1 of 19800; stretches ≥2 min with nothing to do: 0; goals done the scene's way: 107 (unique 33)

### Mood over time (every 10 min sample → min / mean / max per 10 h)

- farm: 0–10h: 0/0/0; 10–20h: -9/-1/2; 20–30h: -22/-7/3; 30–40h: -15/-7/3; 40–50h: -32/-13/0; 50–60h: -92/-41/0; 60–70h: -83/-46/-22; 70–80h: -87/-71/-51; 80–90h: -100/-74/-38; 90–100h: -100/-75/-44; 100–110h: -100/-81/-58
- market: 0–10h: -40/-5/0; 10–20h: -100/-67/-42; 20–30h: -100/-100/-94; 30–40h: -100/-100/-94; 40–50h: -100/-100/-95; 50–60h: -100/-100/-91; 60–70h: -100/-100/-94; 70–80h: -100/-100/-95; 80–90h: -100/-100/-94; 90–100h: -100/-100/-94; 100–110h: -100/-100/-94
- decorator: 0–10h: 0/0/0; 10–20h: 0/0/0; 20–30h: -72/-17/3; 30–40h: -100/-69/-46

Last mood changes (farm): [(-1.0, 'A customer left without being served'), (-1.0, 'A customer left without being served'), (-1.0, 'A customer left without being served'), (-1.0, 'A customer left without being served'), (-1.0, 'A customer left without being served'), (-1.0, 'A customer left without being served'), (-1.0, 'A customer left without being served'), (3.0, 'An import request delivered in time')]

Partners' friendship at the end: {'farm': {}, 'market': {}, 'decorator': {}}

## Giants and thieves
Not in the bot (they are scene events: walking, clicking, feeding). Their rules are unchanged tonight; the mood counts
their results (fed +4, defended +2, left hungry −4, a smash −3, thief caught +3/escaped −4). To measure: a windowed
smoke play over a few nights (on the HANDOFF list).

## How to run again
`tools/playtest/run_bot.sh farm 110` (or market, decorator); the JSON lands in docs/progress/playtest/bot_<style>.json
(levels, unlocks, ledger, XP by source, loops, idle, forced steps, mood). ~10 s for 110 h.

## Addendum, 21 Dec (after D1279 halving and D1292–D1306)
The bot's forced steps now stand things up the way the scene would (D1294 build steps count what stands, D1296 sellers,
bridges/restaurants, market land, beauty), so it walks the whole story again. Farm style, 110 h:
level 5 1.0 h, level 8 2.6 h, level 10 4.3 h, level 15 10.8 h, level 20 20.2 h; port 3.8 h, mothership 11.5 h;
chapters: 6 at 2.5 h, 12 at 5.6 h, 15 at 7.0 h, 18 at 40 h; island: port beach 14 h, onsen 31 h, stone tower 37 h,
reef pier 40 h, lodge 70 h; the flame (Lantern Festival) not reached by 110 h (the lodge's dyed cloth/porcelain).
Talk XP (D1293) is not in the bot (talks are a scene action).
