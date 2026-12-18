# Market events 01 — thieves, giant spirits, forecast (18 Dec 2026)

Status: requested, not built yet. Comes after `polish-01.md` to `polish-04.md`.
Model prompts: `docs/requests/market-events-01-prompts.md`.

**For Claude Code**
- First write `docs/events.md` with this design.
- Record decisions in `docs/decisions.md` (next free D numbers).
- Update `economy.md` (loot tables, losses, item values), `game-flow-v5.md`, `world.md`, `seasons.md` (weather) and the NEXT block in `HANDOFF.md`.
- Then build in the phases below.
- Follow CLAUDE.md: work on a branch, run `tools/run_tests.sh` + `tools/smoke_play.sh` on the synced copy, don't push, no helper agents, close leftover "AutoFill (Godot)" processes after each run.
- Hibi Town (`~/Documents/GitHub/work/kayba/hibi-town`) is read-only reference only.

## Goal
Add moments of action to the calm market loop, and give farm goods a new use at night, while keeping the game **cozy**: playful, never scary, never ruining a player's day.

## General rules
1. **Events only happen while the game is running.** No offline losses.
2. **Unlocks** (tunable in data): thieves from Town level 5, giant spirits from Town level 8.
3. **At most one thief and one giant at a time.** Thieves: 3–6 per game day (data). Giants: one every night.
4. **Timing** uses UTC timestamps and one seeded schedule (architecture rule 5). The same schedule drives the forecast (Phase 4), so what's shown is always true.
5. **All rewards, item use and losses** are requests → validated results with request ids (rule 6). Success sound and animation only after acceptance (rule 7).
6. **Data-driven**: thief types, giants, liked items, loot tables, defence buildings and weather rules as `.tres` in `data/events/` and `data/weather/`. No code per type.
7. **Performance**:
   - One active giant, with LOD.
   - Thieves and guards pooled.
   - No per-frame scans: signals and timers only.
   - Report FPS before and after.
8. All new text in all 10 languages. Filled icons in the new art (polish-01 #29, #40), names under item icons (polish-02 #45), currency as icons (polish-01 #41).

## Phase 1 — Thieves (day)

### Flow
- A thief spawns at a market edge, walks to a random stall that has stock, and steals. The stall shows a shaking ❗.
- A glowing banner notification appears: *"A thief is stealing from <stall>! Catch them!"*
- The thief runs, leaving a small dust trail. After 15 s, an arrow at the screen edge points to the thief.

### Catching (no guard)
- Each click on the thief fills a **catch meter**; the thief dodges and zig-zags.
- When the meter is full, the thief plays a comic give-up animation (falls over, hands up), drops the bag and runs off.
- If the timer runs out (~30 s, per type), the thief escapes with what it stole. Only from that stall, capped.

### Thief types (data)
| Thief | Behaviour | Bag |
| --- | --- | --- |
| Pickpocket | slow, easy | coins, common materials |
| Cat burglar | fast, jumps over stalls | better materials |
| Tanuki trickster | disguised as a customer, tail visible; smoke puff when found | rare seeds, 心付け |
| Master thief (rare) | very fast; needs 2 guards or a manual catch | rare items, exclusive decoration chance |

### Guards
- Hired at the guard post (staff system, details button — polish-03 #23).
- Each guard covers a radius. A thief inside coverage is chased and caught automatically (run, net throw, grab).
- The player still gets the bag plus a notification.
- A **manual catch gives +1 bonus item**, so clicking stays worth it.

### Reward
- Reward modal (polish-01 #7), with a loot table per thief type (coins, materials, rare seeds, 心付け, rare exclusive decoration).

## Phase 2 — Giant spirits (night)

### Who they are
Six giant spirits from Japanese folklore. None of them is evil: they are huge, hungry, lonely spirits drawn by the lights and smells of the market. Cute and friendly, never horror. Our own designs, following D24: inspiration only, never copied.

### What they eat: farm goods only
- Giants are handled with **things the player already makes**: **farm crops, farm factory goods, fish and sea food**. No special items and no new models for them.
- Market dishes cooked at stalls are **not** used, so the farm gets a new purpose at night.
- Each giant has a **liked items** list, with one or two **favourites** that count more.
- Liked items follow the season (polish-02 #40): a giant only asks for things the player can get in that season.

### The six giants
| Giant | Comes when | Behaviour type | Likes (examples from farm, factories, fishing) | Favourite | Weak to | Special reward |
| --- | --- | --- | --- | --- | --- | --- |
| **Daidarabotchi** (mountain giant) | any season, clear nights | `walk_to_centre`: slow, steady walk to the centre | rice, sweet potatoes, pumpkins, chestnuts | rice | temple bell, shrine circles | mountain materials, moss decor |
| **Mikoshi-nyūdō** (growing monk) | autumn, foggy nights | `grows_until_feet_clicked`: grows taller while it stands; clicking its **feet** shrinks it | tea leaves, persimmons, honey, jam | tea leaves | temple bell, lit lanterns | temple decor, incense |
| **Umibōzu** (sea giant) | only after the sea is unlocked, stormy nights | `from_sea_targets_fish_stalls`: rises from the sea on the port side, goes for fish stalls first | sea fish, river fish, seaweed, shellfish | sea fish | shimenawa gate on the port path | sea treasures, pearls, ship decor |
| **Ōgama** (giant toad) | rainy nights, spring and summer | `hops_onto_stalls`: hops and lands on a stall, blocking it | fruit (strawberries, melons, peaches), honey, lotus root, bugs from the woods | honey | lit stone lanterns (light dazzles it) | rain decor, lotus seeds |
| **Yuki-nyūdō** (snow giant) | winter, snowy nights | `freezes_stalls`: stalls it passes freeze and sell slowly until thawed | daikon, cabbage, winter crops, candles, charcoal | candles | braziers, temple bell | winter decor, rare winter seeds |
| **Bakekujira** (ghost whale, very rare) | full moon, at most once per season | `floats_calm_only`: floats over the town; nothing is lost, but sales stop until it's calmed | a mix of rare farm goods (jam, honey, pickles, rare crops, rare fish) | rare fish | can only be calmed with liked items, never pushed | exclusive glowing whale decor, big 心付け bag |

- The lists above are examples. Final liked-item lists use the real items in `data/` and are set per giant in its `.tres`.
- Each giant is one `.tres` in `data/events/giants/` with: name, portrait, unlock (Town level / sea unlocked), conditions (season, weather, moon), arrival side, behaviour type, liked items with weights, favourites, weaknesses, loss rules, reward table, collection entry. Adding a giant needs no code.
- **Build order**: Daidarabotchi first, make it fun and tested, then add the others one by one.

### Frequency and warning
- **A giant comes every night** from Town level 8.
- The nightly seeded schedule picks **one** giant whose conditions match that night (season, weather, moon). Daidarabotchi is the fallback when no other one matches.
- Each night has a seeded **arrival window**, strength (calm / normal / strong; strong nights are rarer and give better rewards) and arrival side (Umibōzu always comes from the port side).
- **Every warning tells the player what to prepare**, with item icons, names and how many they have in storage:
  - **Forecast** (Phase 4): which giant, its portrait, arrival window, strength, and its liked items for that night.
  - **Dusk HUD hint**: *"Yuki-nyūdō likely between 21:00 and 22:30 tonight. It loves candles 🕯, daikon and cabbage. You have 6 candles, 12 daikon."*
  - **30 game minutes before arrival**: a soft warning banner with the same liked items and quantities, a button to open the storehouse, and that giant's warning sound (footsteps, waves, croaks, cold wind…).
- If the player has none of the liked items, the warning says so and suggests what to make or harvest ("Plant daikon" / "Make candles at the candle workshop").

### Flow
- The giant appears at a market edge and moves toward the centre following its behaviour type, with a light camera shake on heavy footsteps.
- Customers in range flee, and sales pause while it's inside the market.
- Banner: *"<Giant> is coming! Customers are running away!"*
- A **satisfaction meter** appears above the giant.

### How to handle it
1. **Throw liked items**: a quick bar shows the liked items the player has in storage (icon, name, quantity). Pick one and click the giant to throw it. The giant catches it, eats it happily, and its satisfaction meter fills. **Favourites fill it much more.** Each throw also pushes it back a little. Items the giant doesn't like can't be thrown.
2. **Give all at once**: if the player has enough liked items to fill the meter, a "Feed" button gives them in one go (confirmation showing the items and quantities — polish-01 #6).
3. **Temple bell**: a button on the temple gives a strong push, with a long cooldown. It buys time but doesn't fill the meter.
4. **Its weakness**: lit lanterns, braziers, shrine circles or a shimenawa gate on its path slow it down or stop it.
- When the meter is full, the giant sits, finishes eating, waves happily and leaves.
- Thrown items are used up. One batch request covers all items thrown during the visit (rule 6), validated when the giant leaves, with the running total shown on screen.

### Results
- **Success** (meter full): a reward bag scaled by strength and by how many favourites were used: 心付け, rare seeds, that giant's special reward, plus a collection entry. A giant fed mostly favourites gives the best bag.
- **Failure** (it reaches the centre and stays ~60 s): it knocks over stalls (Ōgama eats the stall's stock, Yuki-nyūdō leaves stalls frozen). Lose **5–10%** of the affected stalls' stock: capped, never rare items, never storage. Bakekujira never causes loss.
- **Defended town**: if the defences match that giant's weaknesses well enough (shrine/temple coverage, lit lanterns, braziers, shimenawa gates, watchtower), **calm nights end automatically**. The giant stops at the edge, bows and leaves, and the player still gets a small reward bag.

## Phase 3 — Defences (build mode, bought from the shop)
| Building | Effect |
| --- | --- |
| Small shrine | the giant won't enter its circle |
| Temple (upgradable) | bigger safe circle, unlocks the bell |
| Stone lanterns (lit at night) | slow the giant; stop Ōgama |
| Shimenawa rope gate | blocks one path into the market |
| Braziers | warm the area; thaw frozen stalls and slow Yuki-nyūdō |
| Watchtower | earlier warning; the giant spawns farther away |
| Guard post | more guards and coverage against thieves |

- **Coverage overlay** in build mode: blue circles for guards, gold for shrines and temples.
- Placement follows the polish-04 build mode flow.

## Phase 4 — Forecast and weather

### Clickable time and weather
- Clicking the time/weather group (top right, polish-02 #19) opens a **Forecast modal**.
- It shows the **next 7 game days**, one card per day:
  - the weather through the day (morning / afternoon / evening / night) and the temperature range;
  - the day's special (x2/x3) when known;
  - the **giant forecast**: which giant (portrait), arrival window, strength, and **its liked items** with icons, names and how many the player has.
- Today's card is highlighted, with the current weather and the next change ("Rain from 14:00").

### More frequent weather changes
- **2–4 weather changes per game day** (e.g. sunny morning → cloudy → rain shower → clear night).
- Smooth transitions: sky, light, particles and rain/wind sound crossfade over ~20 s.
- Customer behaviour from polish-02 #39 follows each change (umbrellas, seats, shade).
- The weather tips modal only shows the **first time a weather type appears that day**, and can be turned off in Settings.
- The forecast always matches what happens. Days 1–3 are shown as exact; days 4–7 carry a small "likely" icon for flavour, but are never wrong on the day itself.

## Phase 5 — Collections, models, animations, sound
- **Collection book pages**: "Wanted posters" (thieves caught, by type) and **one page per giant** (times met, fed, pushed away, strongest night, favourite items it was given).
- **Models** come from the owner via Tripo (prompts in `docs/requests/market-events-01-prompts.md`). Use placeholder capsules until they arrive.
  - Auto-rig: guards, thieves, tanuki, Ōgama. The other giants may need a custom Blender rig.
  - **Thrown items reuse the existing item models and icons.** No new models for them.
- **Model ids**: `e01_guard_a`, `e02_guard_b`, `e03_pickpocket`, `e04_cat_burglar`, `e05_master_thief`, `e06_tanuki`, `e07_daidarabotchi`, `e08_mikoshi_nyudo`, `e09_umibozu`, `e10_ogama`, `e11_yuki_nyudo`, `e12_bakekujira`. Raw files in `art_source/characters/<id>/raw/<id>_raw.glb`.

| Model | Animations |
| --- | --- |
| Guard (2 variants) | idle, patrol walk, alert, run, net throw, grab, escort, salute |
| Pickpocket, cat burglar, master thief | sneak, steal, run, dodge, jump, give up (fall, hands up), flee |
| Tanuki trickster | customer idle/walk (disguise), smoke puff, run, give up |
| Daidarabotchi | slow heavy walk, look around, catch and eat, pushed back, sit and eat, happy wave, fade away |
| Mikoshi-nyūdō | slow walk with staff, grow taller, shrink, catch and eat, sit and drink tea, bow, fade away |
| Umibōzu | rise from the sea, wade, reach for a stall, catch and eat, pushed back, sink back into the waves |
| Ōgama | idle breathing, big hop, land on a stall, catch with tongue, pushed off, happy croak, hop away |
| Yuki-nyūdō | heavy walk with snowfall, freeze breath, flinch from heat, catch and eat, sit and warm up, wave, melt into snow |
| Bakekujira | slow float and swim in the sky, look down, catch and eat, happy spin, rise and fade into the moon |

- **Player throw**: an item arc from the camera side to the giant, with a small sparkle when caught. Reuse the item's model or icon sprite.
- **Sounds**: thief alert jingle, comic give-up sound, throw whoosh, happy munch, temple bell, plus each giant's own warning, movement, happy and leaving sounds (footsteps and rumble; robe swish; waves; croaks and splats; icy wind and crunching snow; whale song). Follow the audio setup in `music-sound.md`.

## Tests
- No events while the game is closed or below the unlock level.
- Only 1 thief and 1 giant at a time; the thief cap is respected.
- A guard in coverage catches the thief, and the bag is granted exactly once.
- Each night picks only a giant whose conditions match; Umibōzu never appears before the sea is unlocked; Bakekujira at most once per season and only on a full moon, and it never causes loss.
- Liked items are only farm crops, farm factory goods and fish, and only items available in that season.
- The forecast, dusk hint and arrival banner list the same liked items, with correct storage counts.
- Only liked items can be thrown; favourites fill the meter more; thrown items are removed from storage exactly once (one batch request).
- The giant never enters a shrine circle.
- A failure loss is capped at 10% and never takes rare items or storage.
- A full meter makes the giant leave, and the reward is granted once.
- A defended town ends calm nights automatically.
- Each behaviour type works: Mikoshi-nyūdō shrinks only from feet clicks, Ōgama blocks the stall it lands on, Yuki-nyūdō's frozen stalls thaw with braziers.
- The forecast matches the actual weather and giant arrival for 7 days; there are 2–4 weather changes per day; the giant arrives inside the shown window every night after Town level 8.

## Debug
Add debug commands to spawn each thief type and each giant at each strength, to skip to tonight's arrival window, and to add liked items to storage.

## Report at the end
Changed files, how to test each event in game, what's not done, test results, and FPS before and after. Never say something works without testing it.

## Readings to confirm with the owner
- Unlock levels: thieves at Town level 5, giants at Town level 8.
- Failure loss: 5–10% of the affected stalls' stock.
- Liked items are farm crops, farm factory goods and fish only; market dishes are not used.
- The temple bell pushes the giant back but doesn't fill its meter.
- Six giants, built one by one starting with Daidarabotchi; Bakekujira is the rare full-moon event.