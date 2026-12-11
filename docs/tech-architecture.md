# HIBI Market — Technical Architecture

## Stack
- **Godot 4.7** (same version as Hibi Town), GDScript with static typing.
- Renderer: Forward+ (PC 3D). Hibi Town uses Compatibility because of Web and phones; HIBI Market is PC/Steam first.
- Blender → glTF (.glb) for models.
- GodotSteam for Steam (achievements, cloud saves, login ticket).
- **Backend: reuse Hibi Town's Nakama + Go + PostgreSQL stack (recommended).** It already has a tested market board with escrow and ledger, request ids, batching, weak-connection queues, seasonal passes, themes, an admin app, a janitor and deploy scripts with backups. Supabase was the first idea; switching to Nakama reuses months of proven work. *Decision for the owner.*
- Tests: Hibi Town's test runner (`tests/run_tests.gd`) and Go tests on the server.

## Code layout (same as Hibi Town)
- Feature folders: `src/features/<feature>/` with scenes and scripts side by side; a feature can be removed without breaking others.
- `src/ui/` is presentation only: it shows state and sends intents; it never computes prices, rewards or production.
- `src/core/resources/` for Resource classes; `data/` for `.tres` content.
- Few, small autoloads in `src/autoload/`: EventBus, GameClock, SaveSystem, Audio, Network/Backend. Gameplay rules never live in autoloads.
- Signals between systems (past tense: `product_sold`, `coins_changed`); one EventBus for global events.

## Data
- Content as Resources in `data/`: CropData, RecipeData, StoreData, DecorationData, CustomerData, SeasonData, LightingPreset.
- New content = new .tres files, no code changes.
- Ids shared with the server must match (a test checks, as in Hibi Town).

## Production timing
- Every timer is `start_time + duration` in UTC Unix time (`Time.get_unix_time_from_system()`); nothing counts down per frame.
- On load, compute everything that finished while the game was closed (offline progress).
- Online, the server's clock is authoritative. The game clock (time of day) is never used for production.

## Authority
- Anything that grants coins, kitsunebi, XP, items or unlocks is a request → validated result.
- Offline/MVP: a local implementation stands behind the same interface, so it can later be replaced by a server RPC without touching gameplay or UI.
- Every write carries a request id; the server applies each once and replays the answer on retry.

## Customers
- Spawner reads demand (time, weather, season, festival, atmosphere) and picks customer types.
- Customers follow paths between stalls; pool instances; cap the number on screen.
- Customers are visual and local; sales results go through the economy authority.

## Saving
- Local save per slot (main + season, farm shared), with a version number and migrations.
- Steam Cloud syncs local saves; online data lives on the server.

## Online (Nakama, reusing Hibi Town's server modules)
| Feature | Reuse from Hibi Town |
| --- | --- |
| Accounts, Steam login | Nakama custom auth with a verified Steam ticket |
| Storehouse + market board | `internal/farming/market.go` (escrow, fee, ledger, limits) |
| Market tour, likes, gifts | farm visits + gifts patterns |
| Seasons and themes | seasonal pass drafts, `themes.json`, admin Start button |
| Admin | the admin web app behind Cloudflare Access |
| Cleanup | the daily janitor |

- **Weak connections:** predict at once, confirm with the server; a saved queue resends with the same request id (2 s doubling to 30 s, max 50 waiting); resync when it drains; an offline banner.
- **Batch quick actions:** after a 0.2 s pause, at most 0.8 s, or 30 actions; one transaction with a savepoint per action.
- **Database rules:** one row per player updated in place; temporary rows deleted in the finishing transaction; a janitor rule for anything that piles up; never delete balances, inventories, purchases or anti-double-reward keys.
- **Migrations:** numbered, never edited; move data before dropping; tested from empty and from a production copy; a way back; deploy with a backup; no production work without the owner's yes.
- **Compatibility:** older game builds keep working with a newer server (RPC names and answers keep their shape).
- Keys: never committed; loaded from gitignored local config.

## Places
- Two scenes (farm, market) kept loaded; the hidden one stops drawing and pauses visual processing; systems never pause; background customer sales computed when the market is hidden. Details: `world.md` section 14.

## Camera
- One `MarketCamera` scene: a pivot on the ground + a spring arm; zoom changes the arm length, rotation turns the pivot, pan moves it.
- Limits from data (zoom range, tilt range, map bounds); smooth easing on every move.
- Saved views stored in the local save as (pivot position, rotation, tilt, zoom).
- Inputs: mouse wheel zoom, right-drag or Q/E rotate, middle-drag or WASD pan; controller sticks later.
- Photo mode hides the HUD layer and unlocks the limits within safe bounds.

## Decorations
- Placement on a grid that both client and server know (a shared layout file, as Hibi Town's `farm_layout.json`), so the server can validate positions online.
- Rotation in 90° steps (finer steps optional); 3D models need no painted facings, so Hibi Town's turned-art bugs can't happen.
- Placement rules: no overlap, paths to every store must stay reachable (reuse Hibi Town's reachability check idea), stores keep a free front tile for customers.
- Customer paths are rebuilt after a layout change.
- Undo/redo stack in decoration mode; the layout is saved only when the player confirms.

## Performance targets
- 60 fps on a mid-range PC (GTX 1060 class) at 1080p.
- MultiMesh for crops and grass; instancing for repeated props.
- Limit dynamic lights (`lighting.md`) and particles (`vfx.md`); stop everything off screen.

## Market size and performance (polish-03 #25, D356)

- `MarketGrid.MIN` (−20, −20) and `SIZE` (116, 92): cells run from MIN; loop with `MarketGrid.all_cells()` or add MIN,
  never 0..SIZE. Kinds are stored from MIN; the path map's `path_rect` starts at ORIGIN + MIN × CELL.
- `MultiMeshChunks.split`: the market's grass, flowers, reeds and stones in 40 m tiles (frustum-culled each), none
  drawn past 150 m. `MarketWorld` hides grass under pieces across the tiles (`MultiMeshChunks.tiles`).
- `NpcBudget`: every 0.3 s, market characters off screen or past 140 m are hidden (a far visibility range, never
  `visible` or render layers: changing layers crashed the renderer, an engine bug) and their animation stops; at most 36
  drawn on screen.
- Small placed pieces stop drawing past 110 m, middling ones past 170 m (`MarketWorld._set_draw_range`); buildings and
  bridges always. Rivers skip by their bounding box in `WorldTerrain.height` (start-up over 2× the cells).
- FPS probe: `tools/smoke/market_fps.gd` (pass `-- --keep-speed`, or the game's 60 fps cap hides the headroom). Measure
  before and after alternately: the Mac warms up over runs and drifts by 3–4 ms.

## Workflow rules
- Never import, export or run headless tests in the main folder while the Godot editor is open; use a synced copy.
- Keep the test suite fast and split it into parts; fix flaky tests early.
- Develop on the Mac; test Windows builds and Steam on the PC regularly. Linux/Steam Deck later.
