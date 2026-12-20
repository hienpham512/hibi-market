# Overnight 20 → 21 Dec 2026 — polish-05 (running log)

Branch `feature/polish-05` (from main 2efe4fb8). Not pushed, not merged.

## Rules of the night
- polish-01–04 and market-events-01 are built (their progress files list only art left): the night is polish-05.
- Godot headless while the owner was up; windowed runs once asleep (D1243). The full game crashes headless while
  loading scenes, so scene probes, screenshots and FPS need a window (list below).
- Tests run directly in the project (CLAUDE.md, 20 Dec).

## Done (tested by unit tests unless said)
| Part | Decision | Test |
| --- | --- | --- |
| §0 Tetsu: one per owned water part, at his own water, 9 m apart | D1242 | code only; probe d1242 needs a window |
| §2 levels: mountain 8, sea 9, island 10 | D1244 | test_polish05_sea.test_levels_moved |
| §2 chapters 13–18 rewritten (mountain path, open sea, Grandmother's lantern, 3 island chapters) | D1245 | test_chapter_order |
| §3 port, partners, contracts, friendship, pre-orders | D1250 | test_port_and_contract, test_waters, test_weather_rules |
| §3 import requests (5/48 min, 5 open, fair goods, 30% payback, heart) | D1251 | test_import_requests |
| §6 market mood (sources, drift, tiers, effects on crowd and tips) | D1246 | test_mood |
| §5 mothership (cost, once), travel | D1252 | test_mothership_voyage_crew |
| §5 tickets, voyages, events, pirates (≤10%), crew, wages, debt (+10%/day, cap +100%) | D1253–D1254 | same |
| §4 liner schedule, tourists by mood and beauty, crowd and tips | D1255 | rules only |
| §1 nine island projects with stages, old saves migrated | D1257 | test_island_projects, test_old_island_save_migrates, test_island_rules |
| §11 beauty scores (market, farm, house) | D1247 | not yet |

## Half-done / not started (updated as the night goes)
- UI for all of the above (ticket office, port, Import shop requests, mood bar, voyages, pirates mini-game): next.
- Translations of the new texts: next, in one batch.
- §10 Lantern Festival, §13 challenge markers, §14 milestones, the playtest bot, balance, art: after.

## Window-only checks (to run once the owner sleeps)
- tools/smoke/d1242_tetsu_apart.gd (Tetsu seats on the owner's save, --no-save).
- smoke_play, screenshots of the new windows, FPS per area.
