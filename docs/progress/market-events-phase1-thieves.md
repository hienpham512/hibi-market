# Market events Phase 1 — thieves (D1117), 18 Dec 2026 — branch `feature/market-events`

Done: data (data/events/events.tres, data/events/thieves/*.tres), rules (src/features/events/thief_rules.gd),
the market side (thief_event.gd, thief_arrow.gd), GameState.thief / thief_day, the "Thieves" notification (pops
up), the day report's "Thieves caught" income, the F8 panel's "Send a thief now" buttons, translations, docs
(events.md, economy.md, game-flow-v5.md), tests/unit/test_thieves.gd.

Checked: every changed script parse-checked (in a scratch project whose class cache knows the three new classes; the
editor had not rescanned yet). NOT run: the game and the tests (the owner tests first, then says when to run).

How to test: Town level 5 or more (or the F8 panel's Send buttons at any level and hour, debug builds), at the
market by day with goods on a shelf. Watch: the thief walking to the stall, the "!" and the alert, the chase, the
meter, the arrow after 15 s (pan away), clicks and dodges, the give-up and the reward card; let one run out its time;
leave the market mid-chase; the tanuki (click him to find him first).

Next: guards (Phase 3's guard post, or hired through staff), then Phase 2's Daidarabotchi.

## Guards (D1118)
Staff role GUARD, a Guards tab in Staff (Gonzaemon from level 6, Kaze from level 5, 4 at most), GuardPatrol (beats,
chase, net, grab, salute), thief_caught {by}. To test: hire a guard, go to the market by day, send a thief from F8;
watch the guard's beat, the chase when the thief comes near, the catch and the alert; the master thief with one
guard (not caught by him alone) and with two; the tanuki (guards ignore him until clicked).

## Run and fixed (D1121)
Runs on the owner's save (tools/smoke/d1121_thief_probe.gd; THIEF_KIND, PROBE_CLICK=1 to click by script). Fixed: a
stale thief record blocking all thieves, guards off duty at night, guards too far from the stalls, labels unreadable,
F8 panel unclear. 493 tests pass. Seen: guard catch, master thief needing two, click catches, planned thieves.
