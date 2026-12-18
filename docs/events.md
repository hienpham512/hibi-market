# Market events: thieves, giant spirits, forecast

Source: the owner's request `docs/requests/market-event-01.md` (18 Dec 2026). Decisions: D1109 onward.
Status: **Phases 1–4 built (D1117–D1135), Phase 5's collection pages (D1136); seen in the game 18 Dec. Not built: the giants' own sounds and special animations (Phase 5), the bell button on the temple itself.** Build
order below.

## Goal
Moments of action in the calm market loop, and a new use for farm goods at night, while staying **cozy**: playful,
never scary, never ruining a player's day.

## Rules for every event
1. Events happen only while the game runs. No offline losses.
2. Unlocks (data): thieves from Town level 5, giants from Town level 8.
3. At most one thief and one giant at a time. Thieves 3–6 per game day (data); a giant every night.
4. Timing: UTC timestamps from one seeded schedule (architecture rule 5); the forecast reads the same schedule, so
   what it shows always happens.
5. Rewards, item use and losses are requests with request ids, validated (rule 6); success sounds and animations only
   after acceptance (rule 7).
6. Data-driven: thief types, giants, liked items, loot tables, defences and weather rules are `.tres` in
   `data/events/` and `data/weather/`. No code per type.
7. Performance: one giant with LOD; thieves and guards pooled; no per-frame scans (signals and timers); FPS reported
   before and after.
8. All text in all 10 languages; full-art icons, names under item icons, currency as icons.

## Phases (build in this order)
1. **Thieves (day):** a thief walks in, steals from a stocked stall (shaking ❗ on it), banner "A thief is stealing
   from <stall>! Catch them!", runs with a dust trail, an edge arrow after 15 s. Clicks fill a catch meter while it
   dodges; full: it gives up (falls, hands up), drops the bag and runs. Timer out (~30 s, per type): it escapes with
   what it stole from that stall only, capped. Types: pickpocket (slow), cat burglar (fast, jumps stalls), tanuki
   trickster (disguised as a customer, tail showing, smoke puff when found), master thief (rare, very fast, needs two
   guards or a manual catch). Guards hired at the guard post cover a radius and catch automatically; a manual catch
   gives +1 item. Reward modal, a loot table per type.
2. **Giant spirits (night):** six friendly, hungry giants; handled with farm crops, farm factory goods and fish only
   (never stall dishes), each with liked items (season-available) and favourites. Warnings (forecast, dusk hint, 30
   game minutes before) list the liked items with how many the player has. In the market: customers flee, sales
   pause, a satisfaction meter; throw liked items (favourites fill more, each throw pushes it back), "Feed" all at
   once, the temple bell (push, long cooldown), its weaknesses on its path. Full meter: it sits, eats, waves, leaves
   with a reward bag (strength, favourites). Failure (it reaches the centre for ~60 s): 5–10% of the affected stalls'
   stock, capped, never rare items or storage; Bakekujira never causes loss. A defended town ends calm nights.
   Daidarabotchi first, then the others one by one.
3. **Defences** (build mode): small shrine, temple (bell), stone lanterns, shimenawa gate, braziers, watchtower, guard
   post; a coverage overlay (blue guards, gold shrines).
4. **Forecast and weather:** the time/weather group opens a 7-day forecast (weather by part of day, temperatures,
   specials, the giant with its window, strength and liked items); 2–4 weather changes a day with ~20 s crossfades;
   days 1–3 exact, 4–7 "likely" but never wrong on the day.
5. **Collections, sounds, polish:** wanted posters, a page per giant; the throw arc; each giant's sounds.

## Phase 1 as built (D1117)
- Data: `data/events/events.tres` (EventsConfig: thief level 5, 3–6 a game day, the hours 07–17, 60 s apart at least,
  a planned one not met within 180 s does not come) and `data/events/thieves/*.tres` (ThiefData).
- Rules: `src/features/events/thief_rules.gd` (requests thief_plan, thief_come, thief_steal, thief_click,
  thief_caught, thief_escaped, thief_tidy, thief_debug); state GameState.thief and thief_day.
- In the market: `src/features/events/thief_event.gd` (ThiefEvent, made by GamePlay) and its edge arrow
  (`thief_arrow.gd`). The thief comes only while the player is at the market by day; leaving lets it go.
- Kinds: pickpocket (Nezumi, slow, 5 clicks, 30 s, takes 3), cat burglar (Koneko, fast, 7 clicks, 28 s, takes 4,
  from Town level 6), tanuki trickster (Bake-danuki, strolls like a customer until clicked, 6 clicks, 40 s, takes 4,
  level 7), master thief (Kitsune-kamen, very fast, 12 clicks, 25 s, takes 6, level 9, rare).
- A catch: the stolen goods back to the storehouse, the kind's loot rolls, +1 material (manual catch); the reward
  card "Thief caught!"; the day report's income "Thieves caught". An escape: what it took is gone (that stall only).
- Debug: the F8 panel (debug builds) sends any kind now and adds a free test guard (D1121).
- Guards (D1118): staff with the role GUARD and the fixed job "guard" (data/staff/e01_guard_a.tres Captain
  Gonzaemon, e02_guard_b.tres Kaze), hired in the Staff window's Guards tab (wages as all staff), at most
  EventsConfig.guards_most (4). At the market (day and night, D1121) each walks a beat in front of the stalls
  (GuardPatrol); a found, running thief within guard_radius (12 m round their post, D1121) is chased at guard_run_pace; when enough are within
  guard_reach (two for the master thief) they throw the net and grab it: thief_caught {by} (no clicks needed, no
  manual bonus), the bag and the card as usual, an alert "<guard> caught the <thief>!". The tanuki must be found by
  the player first. Until the guard post (Phase 3) the guards are hired straight from Staff.
- Not yet: the guard post and the coverage overlay (Phase 3), the exclusive decoration in the master thief's bag, the
  cat burglar jumping over stalls, thief sounds of their own, the guards' portraits (a Godot capture run).

## The cast (D1109)
From the owner's Tripo models (`art_source/ref/new-market-events/`), in `docs/cast.md` section 10. People get the
shared skeleton and a painted face card; spirits keep the face painted on their model (no card). The giants are
built a person's size; in the game every giant is shown at ×2 and everyone else at ×1 (the owner, D1116).

| Id | Who | Model | Rig | Face |
| --- | --- | --- | --- | --- |
| `e01_guard_a` | Captain Gonzaemon, guard | samurai | shared, two legs | card (eyes; his own brows, beard, mouth) |
| `e02_guard_b` | Kaze, guard | ninja boy | shared, two legs | card, **eyes only** (the owner) |
| `e03_pickpocket` | Nezumi | wandering boy | shared | card, no mouth (his cloth mask) |
| `e04_cat_burglar` | Koneko | cat ninja | shared | card, cat mouth |
| `e05_master_thief` | Kitsune-kamen | masked character | shared (sleeves follow the arms) | card |
| `e06_tanuki` | Bake-danuki | raccoon | shared, hand-read joints, centred on his feet; tail owned by the hips, hood by the head (D1111) | own |
| `e07_daidarabotchi` | Daidarabotchi | earth spirit | shared, arm joints on his level arms; face and moss owned by the head (D1111) | own |
| `e08_mikoshi_nyudo` | Mikoshi-nyūdō | monk | shared (sleeves follow the arms) | own |
| `e09_umibozu` | Umibōzu | sea spirit | **own**: wave base, spine, head, arms | own |
| `e10_ogama` | Ōgama | frog | shared | own |
| `e11_yuki_nyudo` | Yuki-nyūdō | snowman | shared, arms from the cape's edge; hat owned by the head, cape by the chest (D1111) | own |
| `e12_bakekujira` | Bakekujira | glowing whale | **own**: body, head, three tail bones, two fins | own |

Clips (besides the shared idle, walk, sit, wave, look, buy):
- guards: alert, net_throw, grab, escort, salute;
- thieves: sneak, steal, dodge, jump, give_up;
- two-legged giants: look_around, catch_eat, pushed_back, eat.
- Umibōzu: rise, sink, reach, catch_eat, pushed_back (walk = wading).
- Bakekujira: look_down, catch_eat, happy_spin (idle and walk = swimming).
- Running, patrolling and fleeing are the walk played faster with a lean (the game's); Mikoshi-nyūdō growing and
  shrinking, and fading away, are scale and opacity in the game.

Tools: `tools/blender/cast_character.py -- e01_guard_a ...` (the two-legged ones), `tools/blender/event_creatures.py`
(Umibōzu, Bakekujira), `tools/blender/rerig_character.py -- <id>` with `art_source/characters/<id>/rig_fix.json`
(the owner spheres above), faces painted by `tools/paint/paint_cards.py` (CAST_FACES; `no_nose` for an eyes-only face).

## To confirm with the owner (from the request)
- Unlock levels: thieves at Town level 5, giants at Town level 8.
- Failure loss: 5–10% of the affected stalls' stock.
- Liked items: farm crops, farm factory goods and fish only; no stall dishes.
- The temple bell pushes the giant back but doesn't fill its meter.
- Six giants built one by one from Daidarabotchi; Bakekujira the rare full-moon event.

## Guard posts and the D1122 changes
Guard posts (the town's bansho and the ones built from Build › Services) each secure 16 m round them and keep up to 4
guards, who go round their post day and night. Thieves come day and night. The cat burglar sometimes runs over the
shops' roofs. The thief's icon is the game's marker (a bundle with the clicks left), the run is its own clip. See
D1122.

## Phase 2 as built so far (D1126)
GiantData (data/events/giants/), GiantRules (giant_plan, giant_come, giant_end, giant_tidy), GiantEvent and GiantBar
in the market. Daidarabotchi only (the fallback); the other giants are data plus their behaviours, next.

## As built (D1117–D1154)
See docs/game-flow-v5.md "Market events: giant spirits" for the player's view and docs/decisions.md D1117–D1154 for
each rule. Changes from the design above, at the owner's word: no push back on throws (D1140), no Feed button and no
confirmation (D1145, D1152: goods are thrown from the tray), the bell only near a shrine or the temple (D1152), a time
limit with grand / fine / normal packs instead of patience (D1139), a hungry giant smashing every building it reaches
instead of a capped shelf loss alone (D1148, D1150), plain clicks counting slowly (D1146).
