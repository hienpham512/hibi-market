# Market events: thieves, giant spirits, forecast

Source: the owner's request `docs/requests/market-event-01.md` (18 Dec 2026). Decisions: D1109 onward.
Status: **the cast is modelled, rigged and faced (D1109); no gameplay yet.** Build order below.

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
