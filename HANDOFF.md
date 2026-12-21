# HANDOFF — start here

## Now (21 Dec 2026 evening): polish-05 merged into `main` and pushed; next session starts from `main`
- Branch from `main` for new work. Not merged, kept parked: `wip/m1-cc0-characters` (old placeholder characters, unfinished).
- Also merged 21 Dec: `feature/shop-pause` (D1108): a shop can be paused from its Setup tab (no selling, no
  restocking, a "Paused" word over it); see docs/progress/shop-pause.md.
- Since the overnight report (D1380–D1382):
  - The sailors take 10 mochi (sweets kitchen, rice) instead of nori onigiri: the whole crew is farm-made (D1380).
  - Sail to Hoshimi-jima from any place, back to the place picked on the Map; the Map closes before "Leave the
    island?" (it hid the question) (D1381). Every trip: Places.switch_to → SeaUi.sail(to_island, dest) → travel rule →
    Places.voyage(place) behind VoyageCurtain.
  - The crossing's own screen, painted like the world map (D1382): assets/ui/art/map/voyage_sea.png + voyage_ship_r/l.png,
    from tools/paint/paint_voyage.py (uses paint_ezu_map.py's brushes; ship pictures rendered from
    assets/models/world/ship_mothership.glb with render_icon.py at ICON_YAW 15/165, ICON_PITCH 12, ICON_SIZE 900).
- Checks: 596 unit tests pass; probe tools/smoke/d1381_sail_anywhere.gd (farm → Map → island → Map → farm, --no-save).
- Open with the owner: GodotSteam download; full-moon festival length; Tripo models for the Amami rabbit and gull; a
  play-through from Chapter 15 to the Grand Festival; tourist income balance (balance bot).

## Latest (21 Dec 2026 night, polish-05, not pushed): D1371–D1379 — read `docs/progress/2026-12-21-overnight-island-v2.md`
- Island trip simplified (D1375): mothership at the port → unlock → captain → sailors → sail at once; no tickets,
  tourists' liner, voyage screen, big ships or market Import shop (placed ones refunded).
- Giant (D1376): to the wall, smash and stagger clips (tools/blender/giant_clips.py), the bell resets the countdown,
  strolls once fed into the blue.
- Hoshimi-jima v2 (D1377–D1379, docs/island.md): the village redrawn (tools/data/island_layout.py), overgrown until
  restored; IslandTown (tourists, 3 shops, souvenir workshop, wishes, helpers, renown), fireworks nights, the Hoshimi
  Grand Festival ends the story. Windows: IslandUi (src/ui/game/island_ui.gd); world: IslandTownView.
- Also tonight: performance (D1374), import requests removed (D1373), Tetsu's junk (D1372).
- Checks: 596 unit tests pass; probes d1376_giant, d1378_island_town, d1379_grand_festival, island_look (--no-save).

## Latest (20 Dec 2026 night, polish-05, not pushed): D1355–D1370
- Lag and load: the festival batched (D1359); Old Tetsu's seat search was 8–26 s a tick on the owner's save: searched
  along his own water now, failures remembered (D1360); the market back at 60 fps, the loading screen 5–7 s after
  "Lighting the lanterns" (was 25 s).
- Mountain: worn-down objects clear with no tool (the stuck 98% area, D1362).
- Goals: every chapter goal has steps (D1361, test_guides fails on a bare one); the import requests say when the next
  comes and show their goods as pictures (D1361, D1368).
- Factories can be paused for the helpers (D1363). Koban for night coins at the temples, a Junk dealer service
  (30 junk a night coin, D1366); filled export lines pay night coins (D1369); the mothership costs no koban and says
  what is short (D1365, D1367).
- Fish traps: set from the fishing card on any bought farm water part, 12 fish in 20 min, 12 at most, the fisher
  empties them (D1364, D1370).
- Not seen in the game yet: the factory pause row, the junk dealer placed in the market, the temple's Exchange tab.

## Earlier (20 Dec 2026 evening, polish-05, not pushed): D1332–D1354
- Level 7 festival decorations over all owned land, on the tiles (D1332–D1336); level 7→8 XP a third (D1337).
- Wild animals: forest and mountain animals run non-stop for their caves from tree to tree (forest: gone in the cave
  after 14 s; mountain: hide under objects not cleared, never lost), a cage on each click, the net for bugs only
  (D1346); mountain animals 1–2 per area, out once their area opens, caught with traps (the serow too) (D1347).
- Clearing: one forest job at a time (D1348); on the mountain a swing is a tool use, held it strikes on until let
  go, a tenth of the old swings (D1343, D1349); hover picks the exact object (D1344); forest hover shows tool uses (D1345).
- Giant's time runs while away (D1350); challenges' Claim all row gone (D1351); challenges give XP, shown (D1352);
  a pet's wish follows it (D1353); the order keeper makes a hungry pen's feed (D1354).
- Checks: 587 unit tests pass; windowed probes on the owner's save (--no-save): d1342_forest_mountain,
  d1346_chase_run, d1350_giant_away. Open with the owner: GodotSteam download; full-moon festival length.

## Morning report, 21 Dec 2026 (overnight on polish-05; branch `feature/polish-05`, not merged, not pushed)
Read with: `docs/progress/2026-12-20-overnight.md` (the log), `docs/progress/2026-12-20-balance-report.md` (§12.4),
`docs/requests/art-to-generate.md` (Tripo prompts), decisions **D1242–D1264** in `docs/decisions.md`.
Checks at the end: **543 unit tests pass** (tools/run_tests.sh, translations and fonts included); smoke play (new game,
window, test copy) **no errors**; probes on your save with `--no-save` (nothing written): Tetsu, the sea's windows.

### Done (tested)
- **§0 Tetsu**: one per owned water part, each at his own water, at least 9 m apart (a sliver of water: beside it).
  Your save: 13 parts → 13 fishermen, closest 13 m (was: all in one group). D1242, probe d1242.
- **§2 Levels 8–10**: mountain at 8, sea at 9, island at 10; **chapters 13–18 rewritten** (The mountain path, The open
  sea, Grandmother's lantern, then Hoshimi-jima, The stone tower, Relight the flame) with every step's goal; the
  "listen" steps (the rumour, the letter, the keeper) play their lines from the goal's Listen/Read button. D1244–D1245,
  D1259; test_chapter_order knows the new steps.
- **§3 Sea trade**: the port to repair; three made-up partners in turn; contracts of 3–6 big crates, a full-contract
  bonus and friendship; pre-orders; **Import shop requests** (5 per 48 min, 5 open, fair goods, can't refuse, 30%
  payback + a heart when missed). D1250–D1251. Port window: Trade and Import requests tabs.
- **§6 Market mood**: listed sources only, drift to Calm, tier effects on customers/tips/rare/tourists; HUD chip under
  the town level, "Why?" window. D1246.
- **§4 Tourist liner** schedule and its crowd/tips effects (rules); **§5 mothership** (88,888 coins, 666 心付, materials,
  koban 10), travel, "Leave the island?", tickets, passengers, voyages with events and the **pirates' hooks**
  mini-game (≤10% taken, nobody harmed), the **crew** with daily wages and debt (+10%/day, capped +100%). D1252–D1255,
  D1258. Ticket office: Mothership / Ticket office / Crew tabs.
- **§1 Hoshimi-jima**: nine projects with stages replace the Lighthouse Island's places (old saves mapped, nothing
  lost); docs/island.md rewritten (the old one kept as island-lighthouse-old.md). D1257.
- **§11 Beauty scores** (market, farm, house) computed and shown in "Why?"; they scale the liner. D1247.
- **§12 Balance bot** (tools/playtest/run_bot.sh) and three 110 h runs; **the XP curve and island costs rebalanced**
  to the targets (D1260–D1262). All new texts in 10 languages; fonts re-subset.

### Since the morning (21 Dec, with the owner; D1265–D1306, all committed, 554 tests pass)
- Art in Blender (ships, island projects, milestone decorations, new goods, icons); level pacing halved (D1279);
  pop-up fixes: Hide tips (D1280), Esc countdowns (level-up 3 s; day report 3 s; reward card none: D1281–D1283,
  D1295), red notices close everything (D1284), Esc never opens the menu behind a pop-up (D1288), clicks on cards
  never reach the world (D1287), every window comes back after what was opened over it (D1286, D1289, D1292).
- Gameplay: no giant on the night a level comes (D1283); chapter 6 order and hires (D1285, D1296); night guards
  Komainu and Tengu, each guard on its own watch (D1290); seats go with their shop (D1291); talks earn XP and chapter 3
  asks for 3 (D1293); Build steps count only what is kept (D1294); helpers a level sooner (D1296).
- polish-05 leftovers: tourists' spending paid (D1297); the market feeds the mood (D1298); the liner and the Lantern
  Festival in the forecast (D1299, D1303); beauty daily tasks, tidy-farm helpers (D1300) and chapter steps (D1306);
  challenge status markers + Claim all (D1301); milestones tab, % in the Town overview and land office, 100% bonuses
  (D1302); the Lantern Festival and the shrine calming giants (D1303); the level-10 card's Show me (D1304).

### Still open (honest)
- Not seen in a window yet: everything since the morning was tested headless only (owner at the Mac). To check when
  windowed runs are allowed: markers on the Challenges button, the Milestones tab, Show me at level 10, the talk →
  window return, night guards patrolling.
- Liner: tourists carry a camera and take photos (D1317) and look for souvenirs, four gift packs from the craft table (D1318). Level-10 card: the worn mothership turns in it (D1316; not yet seen in a window).
- Lantern Festival: scene added (D1310); market touches and their models D1311–D1315 (headless only, not seen in a window).
- Island: the scene shows the old models at the old spots for the new projects (art list); build mode with the keeper's house (D1319, not seen in a window); no separate
  storehouse (the shared one serves). Steam achievements: no GodotSteam wiring in the project yet (milestones record milestone_<id>).
- Partner goods and island crops have their art (D1275–D1276); six recipes use them (D1320).

### Pacing vs the targets (balance bot, efficient player; a person lands a little later)
| Milestone | Target | farm | market | decorator |
| --- | --- | --- | --- | --- |
| Level 2 | 20–30 min | 18 min | 18 min | 18 min |
| Level 3 | ~1 h | 0.8 h | 0.8 h | 1.0 h |
| Level 5 | 3–4 h | 2.7 h | 2.7 h | 3.4 h |
| Level 8 | 12–15 h | 10.6 h | 11.3 h | 14.8 h |
| Level 9 | 18–22 h | 15.8 h | 16.9 h | 21.6 h |
| Level 10 | 25–35 h | 22.5 h | 24.5 h | 31.1 h |
| Mothership | with level 10 | 29.3 h | 32.3 h | 38.5 h |
| Lantern relit | 60–80 h | not reached by 110 h: the lodge's dyed cloth/porcelain never sourced by the bot (projection ~75–90 h) |
**Big change for you to confirm (D1261):** the XP needed per level is now a table set from the bot (level 2: 420 XP,
was 150; level 10→11: 47,000, was 3,160). Before it, the bot reached level 10 in under 3 h. This reverses the feel of
D427 ("still so slow"); it follows polish-05's newer targets. One table (GameState.LEVEL_XP) to change back.

### FPS on the Mac (1600×900 / 1280×720, uncapped probes)
| Place | Median | p99 | Worst | Source |
| --- | --- | --- | --- | --- |
| Market + farm (new game) | 9.7 ms | 12.4 ms | 22 ms | smoke play |
| Forest (new game) | 10.0 ms | 12.0 ms | 24 ms | smoke play |
| Island (your save) | 8.6 ms | 15.0 ms | 40 ms | perf_spikes |
| Market (your save, night, a thief out) | 12.6 ms | 30.5 ms | 323 ms | perf_spikes: regular ~120 ms hitches about once a second, **not attributed** (not the fishermen: 0.02–0.08 ms; the periodic jobs ≤12 ms); compare with main |
| Giant night | — | — | — | not measured (needs a giant scheduled: on the list) |

### Decisions made overnight (docs/decisions.md)
D1242 Tetsu apart · D1243 working rules (headless while you were up) · D1244 levels · D1245 chapters 13–18 · D1246 mood ·
D1247 beauty · D1250 sea trade · D1251 import requests · D1252 mothership · D1253 tickets and voyages · D1254 crew ·
D1255 liner · D1257 Hoshimi-jima · D1258 the sea's windows · D1259 listening steps, Import shop at 9 · D1260 the bot ·
D1261 XP table · D1262 koban 10, island costs · D1263 window checks · D1264 milestone stages. Readings for you: Haru as the mountain traveller, Isamu as the
lighthouse keeper, Lady Byakko as the fox shrine maiden; the three partners' goods (existing items only).

### Art you still need to generate
`docs/requests/art-to-generate.md`: the mothership (worn + repaired), the cat pirates' boat, island onsen (+ruin), lodge,
Lantern Shrine tower and lit, reef pier, sea cave, sugar cane field, five milestone decorations, crew (sailor, lookout,
cook), three cat pirates, tourist props (hat, camera, suitcase), nine new goods' icons. No in-repo art was redrawn tonight
(§12.5 not done beyond the list).

### Window checks still to run
A giant night's FPS; the market hitch against main; screenshots per chapter step (§12.2) — the bot can't take them.


## 20 Dec — merged to main (D1182–D1241); next session: a new branch from main
**Workflow change (the owner, 20 Dec):** tests and probes run **directly in the project** from Godot; the synced copy
is no longer needed. `tools/run_tests.sh` runs in the project now (535 passing); `HIBI_USE_COPY=1` keeps the old copy
way. Probes still take `-- --no-save`. CLAUDE.md workflow 6 updated.

**Start next:** `docs/requests/polish-05.md` (the owner's spec, 20 Dec): levels 8–10, the sea and trade (import/export
by boat, the Import shop's forced requests: 5 per 48 min, 30% payback and a heart lost when missed), the mothership
at level 10 (88 888 coins, 666 kokorozuke + materials; the island reached only by ship, its own rules while there),
the island rebuilt (story, what to do), a tourist ship and the ticket stall (tickets to the island; a market "anger"
bar from missed orders, smashed shops, long lines, customers leaving), pirates on the way, a captain and sailors to
hire (paid daily, interest when unpaid). Its section 0 first: **Tetsu**: one fisherman per owned water body (the
land beside it need not be owned), swimming or walking to deliver — the owner's picture: all of them standing
together at one spot.

**Waiting on the owner:** the character stories — four samples (Hana, Konta, Akane, Ao: three chapters at 0, 5, 10
hearts) were shown in the chat; on a yes, write all ~54 (island customers too), move the seven existing 3/6-heart
stories to 5/10, translate (tools/data/story_pages.py). **Not merged:** `feature/shop-pause` (D1108, pausing a shop
from Setup: 2 commits, never merged; it conflicts with main's docs and locale) — ask before merging.

### What D1182–D1241 brought (see docs/decisions.md for each)
- Customers: talked for good, a speech bubble till then; Toolkit → Customers (one list); Orders → Customers' orders,
  Pause order takers; hearts full for good, the gift card (HeartGiftCard), a solid red heart by their name and on
  their plate (FullHeart) (D1220, D1224, D1240).
- Orders are filled, not held: Fill on every kind, the keeper fills all it can (D1223); task rewards never lost after
  the challenge pack (D1237); a pack's claim opens once, on the press (D1238).
- Make now everywhere in Priority (workshops, dishes, crops, orchard, animals), one window, ×2 with the ingredients
  in stock, ×3 without, Max by the money (D1231–D1236).
- Food stalls pre-cook their dishes; dishes load in by themselves, come in packs, Make now (D1233, D1239).
- Thieves run off when a giant comes; held notices have a ✕ (D1225, D1230). Treasure chests open (D1227).
- Art: Tetsu swims lying flat (add_swim_clip.py), shrine/Jizo/temple level-2/3 models (shrine_levels.py), the
  owner's rig fixes applied (D1226, D1228, D1229). The pharmacy away from the town hall (D1241).

## 19 Dec, last (D1230–D1233, same branch, not merged or pushed)
- A thief in town runs off (its loot back) when a giant arrives (D1230).
- "Make now…" replaces "Priority order…" with a redone window; the Orders window's sections are named constants so
  every link opens the right one (D1231); Make now costs ×3 (D1232).
- Food stalls pre-cook their dishes up to their most, ingredients load below; dishes can be made now (Priority →
  Market), come in reward packs and load into their stall by themselves; the loading tips start with it (D1233).

## 19 Dec, late night (D1225–D1229, same branch, not merged or pushed)
- Held thief/giant notices have a ✕ (D1225). The owner's Studio rig fixes applied to e01–e05, e08–e10 and committed
  with the event references (D1226). The sunken treasure chest opens into a reward pack and pearls (D1227).
- Old Tetsu swims lying flat, a crawl (tools/blender/add_swim_clip.py; HandHold leaves a swimmer's arms) (D1228).
- Shrines, Jizo and the temple: their own level-2/3 models (tools/blender/shrine_levels.py → <model>_lv2/3.glb),
  shown in place of the level-1 meshes (D1229).
- Open: only the merge/push of this branch and `feature/shop-pause`, on the owner's word.

## 19 Dec, night (D1221–D1224, same branch, not merged or pushed)
- Orders are filled, not held (D1223): nothing is kept back for orders; a Fill on every kind (taken, board, neighbours'
  wishes, "Fill what you have"), filled goods out of the storehouse; the order keeper fills all it can each turn;
  filled goods come back when an order or wish goes undelivered (ran out, cancelled, changed, market closed, season
  swap, resident moved out).
- Customers window: one list of those talked with (CatalogWindow.no_side); the profile can always Talk (D1224);
  smaller talk bubble (D1222); the Toolkit three by three (D1221).

## 19 Dec, evening (D1211–D1220, same branch, not merged or pushed)
- Customers reworked (D1220): talked for good (MarketRules.talked; the island's customers too, MarketRules.profile_of);
  a speech bubble over everyone never talked with, then their order or wish; Toolkit → Customers (talked with / not
  yet); Orders → Customers' orders (Take, Not now, search) and Pause order takers in Taken orders; hearts full for
  good at ten (no reset, no loss for a full one, older saves restored); the collection counts full hearts only, a heart
  by collected names; a one-time gift from their profile on HeartGiftCard. Talked customers marked (D1214).
- Shops: with the switch on, the seller drops a sold-out good (none to spare, priority or sale alike) for another or
  off the list, and brings it back when restocked (D1215, D1218).
- Helpers: order keepers prepare told orders not taken yet (D1214).
- Fixes: no willows in the market (D1213); every action saved within a second (D1216: a claimed pack can't come back);
  the level-up card no longer reopens (D1217); notifications grow to their words and pictures (D1219); full-screen
  views not shrunk by ModalFit (D1212).
- Open: the owner says the thief's and giant's reward cards "can't close, only open"; a probe (d1220_reward_close)
  closed both with ✕: waiting on a screenshot.
- Checks: 528 tests; probes tools/smoke/d1213_*–d1220_*.

## 19 Dec (D1182–D1210, branch `feature/market-events`, not merged or pushed)
- Events: thieves and giants from Town level 3 (D1182); a week of giants, each once in 7 nights, one quiet night
  (D1191); a night reopens after an undecided visit (D1195); no thief while a giant visits; clickable held notices
  for both with their portraits, the thief's glow and the camera finding it (D1183, D1186, D1188); Jizō guards;
  rings on the ground and on hover (D1183, D1186); the giant's bar follows its float (D1207); giants eat only crops
  and tree goods, every liked list rewritten (D1207); richer giant packs (D1195); Bakekujira near the ground (D1200).
- Customers: chat with their own model (CustomerChat, D1184), the collection counts all customers once talked to,
  a request delivered and hearts filled (D1184); orders and wishes told only by talking (D1194); who is in town from
  the count, the profile's Orders tab (D1198); orders of at most 3 goods; the order taker leaves 2 slots (D1199).
- Helpers: no spending cap, coins then kokorozuke (D1187, D1203: rare seeds too, at least one packet); empty shops'
  goods first after the player's priorities (D1192), and the order keeper makes them with no order (D1202); flows
  checked against the owner's list (D1200: crops always sown, keeper queue 2:1:1, the fisher stays and rotates water
  with rods, the gatherer varies tools); the crop keeper works the nearest plots (D1205); slower forest clearing
  (D1193). Priority is Instant only, for any good (D1206).
- UI: ModalFit keeps every pop-up inside the screen (D1188; `fits_itself` for the day report, D1198); washi reward
  cards (D1195); rewards fly home from packs, the picker and the thief's bag (D1193, D1195, D1197); item card links
  open the right tab with the good blinking (D1190); goods as pictures in notices and From (D1189); stall-only goods
  never listed for other shops (D1204); Your places with shrines and homes (D1185); 3 skill points a level (D1193).
- World: the umbrella in the hand, sized to each holder, drawn on both sides (D1201, D1208); Tetsu on the player's own
  free land (D1209), swimming through water (D1210); 46 stale icons re-rendered, tools/ui/stale_icons.py (D1184).
- Not done / for the owner: a swim animation for Tetsu (needs Blender); bespoke shrine level models; merge/push of this branch and `feature/shop-pause`;
  the Studio rig_fix.json edits (e01–e05, e08–e10, untracked e09) left uncommitted.
- Checks: 524 tests; probes tools/smoke/d1183_*–d1210_* (--no-save, in the test copy on a copy of the owner's save
  while they played). Fonts: subset_cjk_fonts.py only while the game is closed (it floods Godot's font errors).

## 18 Dec, late (D1156–D1181, same branch, not merged or pushed)
- Giants: repairs open first on a click (D1156, D1173); the giant keeps walking while fed (D1162); guardian levels for
  shrines and the temple, buildings touching a ring guarded (D1163–D1167, D1174), glowing rings (D1165, D1168);
  the countdown starts at the building (D1169); one held thief notice (D1170); per-shrine bells and wishes, the meter
  on top (D1171–D1172); a summary notice of what the giant smashed (D1174). Tetsu fishes only the chosen kinds (D1161).
- Production twice as fast (D1175). Catching: a net swing, bugs hopping on, restless wild animals, every try uses the
  tool (D1176).
- Then (D1177–D1181): catch any bug, a bug caught on the tree it flew to, trails, level 3 untouchable, the night
  clock on a moved clock; one animal per spot (the still twin hidden), caves (3 forest, 3 mountain) with animal spots
  by them, mountain boars/macaques/white hares chased, harder catches; gatherers clear the woods' own trees and are
  drawn where they last worked; each shrine's own donations and protection; shrine upgrades with the shop's light
  moment and level dressing (bespoke level models not made).
- Checks: 515 tests; probes d1173–d1181 (--no-save; while the owner played, in the test copy on a copy of their save,
  the test copy's own save restored after).

## 18 Dec, night (D1117–D1155, branch `feature/market-events`, not merged or pushed)
- Market events (docs/requests/market-event-01.md, docs/events.md "As built"), all phases: thieves, guards, guard
  posts, bags; six giants with their clips and sounds; a meter over the head with a countdown; a small foldable tray
  whose goods are thrown by a click (D1162: it keeps walking while it eats), plain clicks counting slowly; grand / fine /
  normal packs by how it went; a hungry giant roaming and smashing every building and service it reaches, repaired by
  clicking them; people fleeing it; bells over nearby shrines and the temple; defences; the forecast and 2–4 weather
  changes a day; Wanted posters and giant pages; debug tools in F8 and Settings › Developer (release any giant).
- Also: two skill points a level, +1 from a grand pack (D1132); sell challenges' tips and smaller targets (D1133).
- Saving: save_game() never writes while saving is off (D1135); probes run with `-- --no-save` (D1153).
- Checks: 513 tests; tools/smoke_play.sh clean; 60 fps with a giant and a thief (tools/smoke/d1141_fps.gd).
- Not built: Mikoshi-nyūdō's tea clip (it bent the sleeve), a bigger circle for an upgraded temple (one level).
  The owner's Studio rig_fix.json edits (e01–e05, e08–e10) stay uncommitted (they would undo D1114).
- Separately, branch `feature/shop-pause` (D1108) is committed, not merged.

## 18 Dec, later (D1109, branch `feature/market-events` from main, not merged or pushed)
- Market events (docs/requests/market-event-01.md): design in docs/events.md; the twelve event models built, rigged
  and faced (D1109-D1114), an F8 developer panel to release them (D1115; giants x2, D1116), and Phase 1 thieves and
  guards in the game (D1117, D1118). docs/progress/market-events-phase1-thieves.md says how to test.
- Separately, branch `feature/shop-pause` (D1108: pausing a shop from Setup) is committed, not merged.
- No Godot runs (standing instruction): the event characters were checked in Blender renders only.

## 18 Dec (D1091-D1107; `feature/grass-colour` merged to main and pushed at D1107, merge 813aab40)
Everything up to D1107 is on main and on origin. The owner played on their new game (Town level 9, Vietnamese) and sent
fixes one by one (each a D-number in docs/decisions.md):
- **Language (D1098):** the game starts in places.tscn, never boot.gd, so the saved language was never applied at
  start: now applied first in Places._ready; a language picked later reloads the scene (saved on the way, straight back
  into play). Missed texts translated (Tetsu's lines, build bar, catch kinds, "Lv" → tr("Lv%d")); job names (D1097).
  Mark every line of a multi-line list with `# i18n` (the marker must END the line), else the tool skips it.
  tools/smoke/d1098_untranslated.gd lists any English text shown in 29 screens.
- **Offline (D1095):** no networking anywhere; tests/unit/test_offline.gd fails if any appears.
- **Chapters:** a finished chapter's pack opens at once, not when the next chapter (level-gated) opens (D1099, request
  chapter_done).
- **Challenges' guides:** fishing in order (hire Tetsu → buy market water → fish at the market / on the farm, D1101);
  gathering tips a gathering helper (D1102).
- **Helpers:** rare seeds (golden rice) bought by the crop keeper in Tama's rare corner with kokorozuke, for a
  Helpers-first crop (D1103) and when a wanted or last-grown rare crop runs out (D1104), quietly (D1107); buy_seeds
  refuses rare crops (they were free for coins). Resting gatherers show "Resting · m:ss" (D1093). The order keeper
  rushes only for taken orders (D1090).
- **Shops:** a shop that cooks sells only its own dishes: the dango café and the taiyaki stall get three each
  (mitarashi and goma dango, custard and matcha taiyaki, D1105). Every shop type has at least three goods now.
- **Art:** the banana plant redrawn real (D1100, tools/blender/soft_trees.py; tools/blender/plant_preview.py renders a
  plant with its vertex colours); taiyaki drawn as a moulded cake, not a fish (D1106, item_icons_real.taiyaki_cake);
  the fish shadow's motion fixed frame by frame (D1091, tools/smoke/d1091_fish_shadow.gd).
- **UI:** the out-of-tools card's picture (D1092); the developer place menu never opens in play (H hides the UI, D1094);
  the town hall off the main street's tiles again (D1096: one cell north; left has no path at its front).
- Tests: 486 passed at D1106 (D1107 parse-checked only). Smoke play clean at D1098.
- **The owner's standing instructions:** run Godot directly in the project on the real save (no copies), BUT
  (18 Dec, at the merge) "do not run tests or the game until I say so": no tests, probes or game runs until they ask;
  still parse-check changed .gd with --check-only before committing. Never merge or push without their yes.
- Open / to watch: probes ran on the owner's live save and changed it a little (D1101's probe turned the day's first
  challenge into a fishing one; tips and coins moved while probes played). Untracked leftovers in the repo root
  (d1060_cycle_*.png and .import) and an Ishida backup .glb in art_source/ can be deleted or kept; docs/requests/
  test-assets/ must never be committed.

## 17 Dec (D953-D1090; `feature/build-polish` merged to main and pushed at D1032; then branch `feature/grass-colour`,
## merged and pushed 18 Dec at D1107)
The owner played and sent fixes one by one (each a D-number in docs/decisions.md). Highlights since the merge:
- The game stands still while closed (D1053: UtcClock and GameClock leave out closed_total); nothing pops up behind the
  title (D1052); saved numbers come back as whole numbers (D1063: the mountain's open areas, gifts, level rewards).
- 21 new shop goods with recipes and full-art pictures (D1045, D1047); nothing asks for a shop-made good (D1050).
- Gatherers: drawn in the forest, walk to the nearest spot and work it with their tool (GatherWork, D1056-D1060),
  hovered and clicked, paid by the day with no contract to run out (D1062, D1067).
- Woods animals wander and keep apart, run when chased, escape into the cave; bugs fly tree to tree (D1055, D1061).
- Mountain: an area opens only beside one fully cleared (D1070); the forest's tool stroke, bits while clearing, the
  ring on hover (D1070, D1073); its area map in the town hall (D1069).
- Pets: the cat and shiba's card, a feeding cooldown, no flying (D1051); sitters by their own hips (D1041); Ishida
  stays at night and at his class's height (D1071, D1072); helpers first counted from marking (D1042, D1054).
- Checked with probes on copies of the owner's save (tools/smoke/d10*.gd); 480 tests pass.
- Path tiles only under lanterns and banners now (D1074, the owner's choice).
- Later the same day: the mountain's areas on a photo map in the town hall (D1075); no gate lamp near the gate
  (D1076); "Make it a priority" for stall-made goods goes to their ingredient or the Market tab (D1077); people walk
  on the player's land, tiles first, by A* (D1078, D1079; customers up to 80, townsfolk 20; the market ~84 fps on the
  owner's save); helpers first Until 5 by default, 0 takes it off (D1080); Ishida's collapsed rig fixed by his
  pre-D577 model (D1081: every other model checked on the ground at its size).
- Then: the camera frames what is upgraded (D1082, D1084); Your places has a search and filters (D1083); pack cards are
  real: the card picked is the pack given (D1085); same-kind shops' sellers and Fill shelf avoid each other's goods
  (D1086, D1088); gatherers' and the mountain's finds are notices anywhere (D1087), gathering checked to stop while
  closed (D1088); gatherers and the mountain show the player's tool animation, the mountain map zooms and pans like the
  land office's (D1089); the order keeper rushes only for taken orders (D1090).
- The owner asked (17 Dec) to run Godot directly in the project on the real (test) save, no copies.
- The paused clock checked with a real quit and reload (D1053 note).
- The fish shadow was checked and fixed on 18 Dec (D1091). The "Lambda capture was freed"
  log lines are harmless (D1051 note).

## 16 Dec, afternoon (D842-D952, branch `feature/build-polish`, not merged or pushed)
The owner played and sent fixes one by one (each a D-number in docs/decisions.md). Highlights: windows of one fixed
size whose rows shrink to fit (FitRow, D919/D929); item details scroll (D938); Priority, Put first, Take off; Your
places (D898, comes back on close D932); creatures set free at the temple (D918, D930); fishing free camera and night
light; island chapters named place by place, sooner (D926, D939); challenges run their own 24 minutes (D928), open
when chapter 12 is done (D949), no out-of-season goods anywhere (D937), pens and animals (D950), fewer decorations
(D946); order keeper rushes last (D927) and shows his 24 minutes' earnings (D940-D941); unpaid staff leave with a
notice (D936, D943); Tetsu in a boat at the sea only (D935, D942); the animals' pictures from the Tripo models (D945,
tools/blender/render_icon.py frames rigged models now); farm banners on the shed (D947).
- Checked at the end (D952): 473 tests pass; smoke play clean; tools/smoke/d952_shots.gd on a copy of the owner's save
  (shop rows fit, Priority columns, details card, sheep fold banner, Tetsu at the lake).
- Open questions for the owner: what to do with catches no shop uses and with junk (ideas given: recipes, a recycling
  bench, a junk dealer, decorations, treasures that open); whether the beach Tetsu (a lake part) should have the boat
  too; a loading screen on travel (the noren curtain only holds for two frames while a new place builds).
- Not seen in the game yet: Tetsu's boat at a sea part (the owner has none), the boat's height on the water.
- Performance (D953-D959, measured on a copy of the owner's save with tools/smoke/save_fps, perf_spikes, d953_ticks,
  d955_census, d956_compare, d959_spikes): periodic jobs throttled (the Menu's dots, achievements, the world's markers);
  river plants, koi, the harbour, umbrellas, fences, the wild places' trees and trap sites merged; buildings' plain parts
  joined across colours with vertex colours (MeshMerge.colour_join). Market pieces drawn 12,330 → ~3,400, farm 10,055
  → ~3,000; market median 16–17 → 10.6–12.7 ms, the farm ~10 ms, forest and mountain on the 60 fps cap. Left: rare
  25–100 ms hitches that don't repeat run to run; look again with the Godot editor closed.

## Overnight — 16 Dec (D826-D841, branch `feature/build-polish`, not merged or pushed)
The owner went to sleep asking for non-stop work: the island, temples, new content, then a full check. Done so far:
- D826-D829: tests brought up to date; the 49 missing card pictures; no pale slab under the Inari shrine; the UI sweep
  clean; tooltips no longer lost to window refreshes.
- D830: prayers at temples (visitors buy an offering nearby, pray, leave coins / kokorozuke / materials in a donation
  box; the old temple's Donations tab collects).
- D831: the town's own buildings' card pictures.
- D832: the Lighthouse Island, first playable: the ticket office (charter the ship), the island place with its village,
  gather spots and restorable places (models in tools/blender/island_models.py).
- D833: the island's fish from six fishing rocks (isaki, kanpachi, akamutsu, kue), with their pictures; the layout is
  made by tools/data/island_layout.py.
- D834: twelve island people (cast bodies in island clothes, tools/art/island_cast.py) with portraits; they move in
  as places are restored.
- D835: island chapters 13-18 (charter, landing, salt and seaweed, the shrine, pearls, the lighthouse; level 20).
- D836: restored places make goods to collect (sea salt, kombu, pearls, sea glass...); fixes for engine errors when
  the player is away from the market.
- D837: two island trees for the orchard, loquat (level 11) and camellia (level 13), also growing wild on the island.
- D838: the chartered ship moored on open water by the market's ticket office.
- D839: sea glass exchange (a second tab at the ticket office); the sea's spirits leave sea glass at temples at night
  once the islet shrine is restored.
- D840: the island's wild animals (Amami rabbit, black-tailed gull), caught with the trap; fix: the new trees'
  textures were missing from the project (the island failed to load), now in.
- D841: islanders ride the ship to shop in the market once their place is restored (not in the Customer Book).
- New check: tools/smoke/load_everything.gd loads every model, data file and picture (5005, none fail).
- Checked at the end: 469 tests pass; every resource loads; ui_sweep, island and ship probes clean (only the Mac's
  audio device message); farmhouse buttons run (see below).
- Left out on purpose: a Diver helper job (Umi's pearl beds already "dive" for pearls through their basket; a new
  walking job on the island is a big change for a later day). The islanders reuse cast bodies (new faces/models would
  need Tripo or the cast pipeline: the owner's call). `project.godot` has an editor reorder left uncommitted (the
  owner's). Waiting on the owner: merge/push of `feature/build-polish`.

## Latest — 15 Dec, night (D773-D811, branch `feature/build-polish`, not merged or pushed)
- Tests: 464 pass (tools/run_tests.sh). Pictures: tools/smoke/d811_shots.gd (achievements, books, Menu dot, chapter guide,
  a gatherer's card, the need-a-tool card, a good's details card, a forest find pointed at) — checked by eye.
- Big pieces: the Gathering job (D808: forest clearing, allowance, 2 h / 30 min shifts, one-day contract, level 8);
  28 more chapter tasks from chapter 4 (D810); guide steps and details-card lines that go to the place, window and
  section with the thing blinking or an arrow over it (D803, D811); every missing tool opens the buying card (D804);
  item pictures everywhere open their details (D806); Menu dot and book rewards ×5 on top, washi book pages (D802, D807);
  chapter 10 buys a market water part before the bridge, Tetsu's own catch slow (D801); smaller town hall, land office,
  pharmacy (D795); bamboo fences on the mountain (D797); sales pull customers (D798); farm camera past the lake (D800).
- Still to do: the Inari shrine's and the 48 keepsakes' own pictures (D794: the capture command is in
  docs/progress/mountain-clearing.md); D790 ground patches and D776 UI sweep probes not yet run.
- Later the same night (D812-D816): farm land in Tama's store (Land, a map) with the fence following owned land;
  stream-only farm water; decoration tasks; farmhouse shop crash fixed (tools/smoke/farmhouse_buttons.gd presses
  every farmhouse button); order tasks count every order (2/3/5/6); the sickle picks trees anywhere; orders filled
  item by item with Fill all (filled goods leave the storehouse). 465 tests pass; pictures d812/d816 checked.
- Owner decisions pending: merge/push; the gatherer's contract length (one game day = 24 real min) and shift lengths.

## Latest — 15 Dec, evening (D753-D772, branch `feature/build-polish`, not merged or pushed)
- Priority window (Toolkit): sales 10–90% off (3 per kind of shop), priority making and growing for coins, sections,
  filters, search (D757–D768); restaurants' dishes numbered, priced, on sale (D763–D767).
- One Port window (Import, Export, Requests, the trader, the cargo ship); Import shop customers ask (D766, D769).
- Never a tiny picture (tiles ≥ 44 px, D765); the reward pack fits the screen, our own sakura/hanabi celebration (D770).
- The mountain cleared area by area with Mountain permits from the town hall (D772, docs/progress/mountain-clearing.md).
- 461 tests pass. Waiting on the owner: merge/push; Tetsu speeds; challenge targets; wilds rates.

## Latest — 15 Dec, late afternoon (D733-D752, branch `feature/build-polish`, not merged or pushed)
- Tetsu's own window, round of all places, rehire notice; order keeper rushes only what in-time orders lack (D733–D739).
- Shops merged with filters; seats for waiting and eating apart, procedural, moving with the shop; eating 1.25× (D724–D745).
- Challenge guides: a "Go there" button per kind, store section opened and card blinking and scrolled to (D746, D748);
  shop cards say "you have N" (D747); impossible Build and imported Sell challenges swapped (D749, D752).
- Building materials (wood, bamboo, stone, clay, iron ore, moss, plank, nail, rope) never shelved or sold; 16 craft
  recipes now use dye, cloth, charcoal, wool, candles, beeswax (D750). Animal keeper makes feed and plants rice and soybeans (D751).
- Waiting on the owner: merge/push; Tetsu level speeds; challenge sales targets; wilds rare rates.

## Latest — 15 Dec, afternoon (D717-D732, branch `feature/build-polish`, not merged or pushed)
**All 452 tests pass.** Tetsu: 30-day hires, his own window, a minute a catch, his round to every shop that takes his
fish (seen on the owner's save: a full bag of aji delivered to the two fishmongers in ~40 s). Orders: room = max(3,
takers + keepers + 1), takers pick what the farm has first, goods held for orders untouchable by other staff, the keeper
rushes just what the orders lack (one thing a turn, ready goods counted). Shops: one Build section with filters; eaters
sit anywhere free, one to a spot; waiting bench apart from eating seats (tray tables); times: patience only while
someone is ahead (+10% a level), eating ×1.25 (−8% a level). Not yet seen in a picture: the new seat art.
Probes refresh their save copy from saves/main.json (tools/smoke/d733_probe.gd).

## Latest — 15 Dec, afternoon (D703-D716, branch `feature/build-polish`, not merged or pushed)
**All 452 tests pass** (new: tests/unit/test_modal_stack.gd). Order notices go to their fix (store card blinking);
Tetsu hired for 30 game days; staff fill empty list places; Hide on the front view; the port buyable; one pop-up at a
time (ModalGate stack) and the picker above what opened it; Settings fits; the fish shadow's blurred tail; land deeds
at the town hall (drops rarer); signs under their roof figure; staff tags bigger and outlined; both hands hold, eat,
and rest. Captures: docs/screenshots/d703_*.png. Not seen in a picture yet: customers holding with the left hand and
eating, the arms' rest pose, the staff tags' new look.

## Latest — 15 Dec, midday (D696-D702, branch `feature/build-polish`, not merged or pushed)
**All 449 tests pass.** Captured on a copy of the owner's save: docs/screenshots/d696_*.png, sign_*.png (local only).
- Challenges card: no fold button, scrolls inside, reward pictures to claim at the right, the pack row on top (D696);
  task guide fills its width, has a Reward section, reopens when the day turns over; pack details page (D696).
- Every building its own sign shape and colours (NameBanner.DESIGNS, ten shapes), on the ridge found from the roof's
  wide parts, beside a roof mascot when there is one (D697).
- Catch card: the ensō round the picture (D698).
- Fishing: Go fishing? card; fishing goes on until Quit; fish-shaped shadows with a tail, sizes vary, giant; the float
  on the water (D699). River ducks are the owner's mallard (D700, new assets/models/animals/mallard_a.glb).
- Old Tetsu: a bag of 12 a trip, sent out again any time (60), delivery round at level 3, notice when full, catch on
  his line, chosen catches highlighted (D701). tests/unit/test_weather_rules.gd updated for it.
- Wilds: hover names, a real chest, the kodama's lines and farewell (D702).
To check in captures: a market street of signs by day and night; the challenges card with 6 tasks on a short window;
first-person fishing (float on the water, a fish shadow, Quit); Tetsu's round at level 3.

## Earlier — 15 Dec, overnight (D681-D695, branch `feature/build-polish`, not merged or pushed)
**All 449 tests pass.** Worked through the owner's night list:
- Challenges (the orders of the day): sales targets grow with the town, Hiro is ヒロ (D681); the card folds (D682); a
  reward for each task plus a preview of the full-list pack (D683, D688); a Challenges button like Menu/Chapters, a
  check on Chapters when the story is done; clicking a task opens its guide; the book shows a challenges book (today,
  past days, packs) (D688). The "?" crash and the farmhouse "Place" crash could not be reproduced on a copy of the
  owner's save; guards were added where a freed farm could be touched (D688). Gift notices show avatars (D684).
- No "_" names anywhere: every id falls back to plain words (GamePlay.plain_words, D686).
- Building banners redrawn as real signboards on the roof ridge, two faces, each fitted to its building, five styles
  (shop, restaurant noren, workshop, service, shrine), lanterns at night (D685, D687).
- Waters fish without a cooldown (D689); Tetsu's orders only from Fish Book species, kinds by his level (D690).
- Land deeds: where to get them, and a details card in the land office (D691).
- Settings in sections: General, Sound, Graphics, Gameplay, Controls (+ Developer in dev builds) (D692).
- Fishing: the catch card redrawn on washi with an ink border, ensō, hanko seal, sakura and gold leaf (D693); first-person
  casting with the rod and the catch pulled up on the line (D694).
- Forest and mountain (Stardew-style daily reasons to visit): seasonal forage, twitching dig spots, a hidden chest, a
  kodama to meet, new every game day (D695).
Captures (local only): docs/screenshots/catch_card_*.png, fpp_wait.png, fpp_catch.png, wilds_forest.png.
**Open for the owner:** merging to main; the day orders' sales targets; how often the wilds' rare finds and the kodama
should come (now 1 in 12 and 2 days in 3).

## Earlier — 14 Dec, late night (D578-D680, branch `feature/build-polish`, not merged or pushed)
**All 445 tests pass** (D676: the tests brought up to today's game; trap catches, CJK fonts, line icons fixed). The 61
catches are rendered and finished like photos (D674, D677-D680: real shapes, traced occlusion, gloss; the frog rebuilt).
Every building wears a name banner with its picture, glowing at night (D675; the night glow not yet seen in a capture:
the capture tool can't move the game clock).
Done today, by area:
- Water: bought in parts like land at the market and on the farm, maps with parts, zoom and pan, the part clicked
  opened close up, fishing helpers at the parts (D640-D654). Old Tetsu at each market part: hired, levelled, night
  fishing (D656, D659). Rods at Iwao's and Tama's (D651, D655).
- Fishing like Hibi Town: 61 catches with rarity, kind and shadow (D662), shadow, nibbles, bite, strike, catch card with
  a celebration, the Fish Book by water (D665); models for the new catches (D674).
- End game: the orders of the day after the last chapter (six challenges, a reward pack), with what the town still
  lacks (D671, D673).
- Also: chapter voices script and playback (D642), skill tree in a Japanese style (D670), order reasons (D667), seller
  list switch (D668), ready notices by staff shift (D653), objects' own snow and none on umbrellas (D669, D672).
**Open for the owner:** the day orders' sales targets (about 30 + 6 a level for one kind of goods; the owner's example
was 1000); Hiro's name (浩 vs ヒロ in his line) for the voices.

## Latest — 13 Dec, night (D500-D517, branch `feature/loading-screen`, not merged or pushed)
437 tests pass; smoke play clean. The synced test copy now has its own data folder ("HIBI Market Test", D508): test
games never touch the owner's saves or cache. Done since D499:
- Staff: a dearer helper starts at a higher level (D500) and each has a special skill (D501). Shorter names (D502).
- Market: customers wait on a store's seats and eat at the nearest free seat (D503); item details name the workshop,
  ingredients and sellers (D504).
- UI: no sideways scroll, rows never stretch buttons (D505); the bottom bar is a Toolkit at the bottom right that opens
  upwards (D506, D506b); portraits one size (D506).
- Build: bridges over any water (D507); floating lanterns, flower raft, water torii (D509).
- Farm buildings like Hibi Town: as many as wanted, same name, a new one once the rest are fully upgraded, dearer each
  time (D510, D510b); Tama's store and build mode one card a kind (D510c).
- Woods and mountain: the tool shown and at work, things gone until they grow back, nothing or double by skill (D511);
  animals chased and caught, kept as pets or sold (D512); pets on the farm, fed and petted by circling the mouse
  (D513); a lake and a cave with animal traps (D514); wild fruit trees, berries, flowers, bees' nests (D515); their own
  air and sound (D516). Kokoro wishes at the temple (D517).
**Open for the owner:** wish prices (coins/8) and three a day; keeper rush limit 500/day; the bees' nests use the farm's
hive model (a wild nest model would be new art); the woods' morning mist shows only as haze; the pet card is a full
window; pets have no names of their own.

## Latest — 13 Dec, evening (D461-D499, branch `feature/loading-screen`, not merged or pushed)
423 tests pass; smoke play clean. The owner's redesign choices are in memory (bottom bar HUD, ezu map, line icons for
the interface and pictures for things). Done today on this branch, by area:
- Start: loading screen that keeps moving (D461-D462); Continue instant.
- HUD: status card + Menu/Chapters left, day card right with today's chips under it (D463-D469); one bottom bar: Map,
  Orders (Quests are its 4th tab), Shop, Build, Storehouse, Staff (D493).
- Windows: solid sheet, title rule, tab strip with lit choice and line icons, row cards; Shop as a window; sticky
  header filters; items' details everywhere (D483, D490, D494); icon rule enforced (D495).
- Map: illustrated ezu map with pins (D496). Stories: page-turning book (D497).
- Market: stall window Setup/Staff/Upgrade/Queue/Sales/Front view with rename (D468); shelf slots by type (D468);
  sellers refill at 1 (D480); real seats only, waiting for a free one (D487); build cards say kind and goods (D498).
- Farm: bigger duck pond, ducks swim and walk (D466, D477); no fences on fish pond / hives, bees (D486, D488); helpers
  rest with a countdown and show their level (D475-D476, D485); no fishing ponds for sale (D489).
- Rules: orders only for farm-made goods (D467); trees rushable, order keeper may rush within a day's limit (D499);
  skill points can be taken back (D484); order takers walk ×1.75 (D472); only finds pop up (D471).
**Next / open:** the owner to answer: keeper rush limit (500/day is a guess); 14 long names to shorten (list in the
last chat summary); helper price vs level (a pricier type works no better today). Not yet seen in a picture: the
large wish bubble (D492) and a customer seated on the new benches (D487).

## Latest — 13 Dec, late night (D461-D462, branch `feature/loading-screen`, not merged or pushed)
D462: the loading screen keeps moving the whole start (the build spread over frames, BuildBudget); worst frame 0.39 s
(was 7 s), start 15 s on the owner's save. Remaining single long steps: the market's path network (~0.35 s), the
farm's terrain data (~0.3 s).
A loading screen (night sky, nine paper lanterns lighting with the progress, tips) covers the whole start; the farm is
built behind it, so **Continue no longer pauses** (was 12-17 s, now under 1 ms). Joined meshes are kept on disk
(user://mesh_cache/): later starts on the owner's save take 17 s instead of ~27 s. 415 tests pass; smoke play clean.
Details: docs/progress/d461-loading-screen.md. Next: farm `_apply_game` (~3 s), its first frame (~4 s), market
buildings (~4.7 s).

## Start here — 13 Dec, night (D409–D460)
Everything is merged into `main` and pushed to GitHub (the owner's yes, 13 Dec). Start new work from `main` on a new
branch. The only work not in main: the parked `wip/m1-cc0-characters` (early placeholder characters, replaced by the
Tripo cast). `.vscode/` and the owner's Tripo source models (`art_source/ref/*.glb`, `ref/v2/`) are git-ignored, kept
on disk. Every change has its note in
`docs/decisions.md` (D-number); the probes in `tools/smoke/` run on a COPY of the owner's save (`user://perf_saves/`,
never the real one).

**State:** 411 tests pass, 0 fail (the old placeholder triangle-budget test was removed: D460); smoke play no errors.
Run tests in the synced copy (`tools/run_tests.sh`), never in the main folder while the editor is open.

**How to test quickly:** `tools/run_tests.sh`; `tools/smoke_play.sh`; performance: copy
`~/Library/Application Support/HIBI Market/saves/main.json` to `perf_saves/`, then in the copy
`Godot --path . --resolution 1600x900 -s tools/smoke/perf_spikes.gd -- --keep-speed --place=market` (median, p99, frames
over 25 / 50 ms). Always compare a performance change against the previous code on the SAME save copy (the owner keeps
playing: the save gets heavier; the Mac slows when warm).

**What changed today (13 Dec), by area**
- Staff: names in their own window and over their heads (D423); never two helpers on one spot or a locked plot
  (D429); the order keeper works every order kind, the order takers' first, counts what cooks or grows (D431, D440);
  order takers walk up to customers, one each, 4 takers / 4 held orders at most (D433, D449); the crop keeper sows only
  in-season crops and leaves plots for the orders (D434, D450); the factory keeper leaves 2 places and puts one of each
  good in line (D439, D441); fishers again (D444); helpers ×2.5 speed and hire price (D446); helper levels bought
  with coins, kokorozuke, a good and materials (D447).
- Stalls and stores: limits of each good by type and level, vegetables 20 at most (D436, D442); sellers keep the
  player's list, restock only sold-out goods, leave the orders' goods (D436, D453); taken orders Cancel only (D437).
- Economy: upgrades take far materials (wood, bamboo, stone, clay, iron ore) and cost ×3; land office ×5 (D447);
  buy more than 10 at once (D448); levelling 100·n^1.5, levels 1-3 ×1.5 (D427).
- Windows and UI: a refresh never disturbs what is shown (D424-D425); Back to the window it came from (D426); details
  buttons everywhere: goods, factories, pens, staff, the market's stalls and build catalogue (D443, D451, D454);
  stalls' hover says name and kind (D443); fewer confirmations (D452); the land map hides its plots (D455); no
  rare-guest banner, arrival effect or welcome card (D432, D459).
- World: duck pond like the fish pond (D445); every building turns 360° (D435).
- Performance (D456, D458): the market's 90-140 ms hitch every 1.6 s is gone (farm helpers' round: cheap pen checks,
  turns staggered); water plants move only on screen; tiny far meshes and far water plants not drawn; more merging;
  the staff round staggered. D457 (per-vertex leaf noise, crop merging) was slower and is undone.

**NEXT (for the owner to decide or check)**
1. Play it: the order keeper and takers, stall limits and the setup list, upgrades with materials, the details buttons.
2. Upgrade costs (materials per step, ×3 coins) and the stall limits table: tell which feel too steep.
3. While an order keeper is hired, sellers leave the order board's goods too (D440): keep or change?
4. Crops, trees, animals, factories still finish by real time while the game is closed (D418): keep?
5. Own models still needed: Chōchin (prompt in D421), the goods stall, the fishermen (still the old placeholder
   char_customer_male.glb), the ducks (old models).
6. Performance left: the farm is bound by its trees' and flowers' leaves on the GPU (Low quality halves the 3D);
   one-off frames when a ship, the fishermen or lost things first appear (could be preloaded).

## Earlier
**Start here — 12 Dec, late evening (D409–D422, after the animals' round).** Same branch; nothing pushed or merged.
- Skill tree full screen like Path of Exile (D409). Tree care never loses a cycle (D410). Sellers faster, fill free
  shelf places (D411). Keepers grow their ingredients (D412); the factory keeper keeps the first factories too (D414).
  People at work act (sellers, keepers, fishermen); the pleasure ship's lanterns (D413).
- Market: vegetable stall produce only, a goods stall, the flower stall a shop (D415); food stalls take ingredients,
  dishes made as they are bought (D416). Rare seeds and trees at Tama's for kokorozuke (D417).
- The farm is built at the start so its helpers work wherever the player is; no sales while the game is closed (D418).
- Staff: the order keeper prepares and delivers the orders, no more order shares (D419); order takers in the market
  by settings (sellers by day, Chōchin by night) (D421). Cancel a taken order for a little, keeping the heart (D420).
- Full hearts start again with a gift: a decoration or the customer's keepsake ema (48 generated) (D422).
Tests 402 pass (+ the known placeholder budget); smoke play no errors. Probes in tools/smoke/ run on a COPY of the
owner's save (user://perf_saves/).

**NEXT**
1. The owner plays it: the order keeper and takers, the food stalls' Ingredients tab, the keepsakes, the skill tree.
2. To confirm with the owner: crops, trees, animals and factories still finish by real time while the game is closed
   (D418); Chōchin's own model (prompt in D421); the goods stall's own model.

**Start here — 12 Dec, evening (animals, the Animal Studio, performance, levelling: D391–D401).** Same branch
`feature/d247-overnight`; nothing pushed or merged: waiting for the owner's yes. Per task, how to test and what is left:
`docs/progress/2026-12-12-animals-and-performance.md`.
- **Animals (D391–D396):** every farm, pet and wild animal is now the owner's own Tripo model (art_source/ref, ref/v2;
  not committed: the owner's files), rigged by `tools/blender/animals_tripo.py`: four-legged ones like the cow, birds
  like the hen, the ones Tripo stood up (rabbit, hares, squirrel, tanuki, macaque, serow) on a two-legged skeleton that
  waddles or hops. The batch came out facing +X: `turn=-90`. 15k triangles each (D399). Prompts for more:
  `docs/animal-prompts.md` (animals, pets that come with customers, rig-ready regenerations).
- **Bugs (D398):** drawn and rigged here (`tools/blender/bugs_rig.py`), chibi, every part on its own bone, keyed
  fly or crawl, idle, eat, sleep.
- **Animal Studio (D397):** Settings → Developer (dev builds only) → Animal Studio: every animal and bug, its actions,
  Live, light; tweaks (size, speed, bone turns) saved to data/animals/fixes/<id>.tres and used by the game
  (AnimalFix, AnimalBoneTurns). The Character Studio and the Characters viewer open from there too.
- **Performance (D399–D400):** the 3D keeps within a pixel budget per graphics level on big and Retina screens (FSR,
  UI sharp); Medium has no SSAO and 35% farm grass. Measured on a copy of the owner's save (`tools/smoke/save_fps.gd`,
  `ab_fps.gd`): at 2560 × 1440 the frame went from 40 fps to 53–59. The Mac slows when it warms up (17 → 25–29 ms in
  a minute) and when memory is short.
- **Levelling (D401):** 200 × level^1.5 XP (the first curve, half as fast). docs/economy.md.
Tests 382 pass (+ the known placeholder-budget failure); the Animal Studio probe passes.

**NEXT**
1. The owner reviews in play: the animals in the farm and the woods (not seen moving in a running game by Claude),
   the bugs on the trees, the Animal Studio, the frame rate on their screen, the levelling pace.
2. Regenerate in Tripo when the owner can: serow (still bear-like), goat and heron (not chibi), with the rig-ready
   prompts; then swap them in (`animals_tripo.py` ITEMS).
3. Pets that come with customers: the prompts are written and the ginger cat is built (pet_ginger_cat), the feature
   is not; build it when the owner says.
4. More frame time if needed: the market's draw calls in the owner's save (~4,500), shadows (2–3 ms), glow.

**Start here — 12 Dec, early morning (polish-04 done: D361–D375).** Same branch `feature/d247-overnight`; nothing
pushed or merged: waiting for the owner's yes. All 40 items of `docs/requests/polish-04.md` are built in its priority
order; per item how to test, FPS before/after and the readings: `docs/progress/2026-12-12-polish-04.md`. New: one
input gate for pop-ups, fixed button cells, the build mode's new flow (Save, ✕, Buy one more, small action buttons),
plots start bare, slower levelling, a Diablo-like skill tree, the market ×2 with a luxury ship, the Lost & Found desk,
the farmhouse's room with its own build mode, new fonts, realistic living animals and wild kinds, 3D maps.
Tests 371 pass (+ the known placeholder-budget failure); build probe 40/40; smoke play headless: no errors.

**Then (12 Dec, D376):** the owner's build mode points fixed in every place: Build opens nothing; Place… is Owned
first, then the shop's sections, bought at once (no cart, except farm plots); the hand lets go after a piece is set
down (the "duplicate" was the piece in hand over the one just placed); a click chooses by the model. Probe 57/57;
`docs/progress/2026-12-12-build-mode-fixes.md`.

**Then (D377):** the real "duplicated object": every market piece was built twice at load (MarketWorld, then the
layout loop in PlaceBase._build_props); now once. Probe 59/59.

**Then (D378):** the thing in hand stays in hand after placing (green / red at none: Buy one more); coins shown in
build mode and in Place…. Probe 62/62.

**Then (12 Dec, the owner's play-test fixes D379–D390):** build mode (moves, stalls' levels, sell at once, no NPCs),
no street lantern strings, no rare-guest zoom, the Map button lists places (map removed), item names once on tiles,
no hover on farm decorations, the stall serving bar (restaurants show the meal), no makeshift menu boards, windows
update cards in place (no blink, clicks land, scroll kept), name plates fit on tall cast. Tests 377 (+ the known
placeholder budget); build probe 81/81; smoke play no errors.

**NEXT**
1. The owner reviews (pictures in docs/screenshots/polish04/: a4_*, b3_*, g3_skills, f4_*, g4_*, h4_font_options,
   h4_lang_*, i4_*, l3_world_map, j3_land_office) and answers the readings; picks the font look; says yes to merge.
2. Run `tools/smoke_play.sh` with the screen on (the display slept at the end of the night: windowed runs could not
   start) for frame times.
3. Redraw the other factories like the tea roaster (tools/blender/factory_real.py); dress the market's new plots.
4. Tune first-guess numbers after a playtest (XP curve, plot prices, skill amounts, wild finds' rarity).

**Start here — 11 Dec, late night (polish-03 done: D342–D360).** Same branch `feature/d247-overnight`; nothing pushed
or merged: waiting for the owner's yes. All 40 items of `docs/requests/polish-03.md` are built in its priority order;
per item how to test, the FPS before/after of the ×3 market and the readings to confirm:
`docs/progress/2026-12-11-polish-03.md`. New places and windows: the bigger farmhouse with rooms to open (D352), the
land office building and its painted map (D355), the market ×3 (D356), the book's new sections (D357), the World Map
(Map button, M) (D358) and the Mountain's first floor (D359). Proposal for the owner: `docs/endgame.md` (D360).
Tests 361 pass (+ the known placeholder-budget failure); smoke clean (median 9.5 ms).
**The shot/smoke tools wrote the real save before D344** (fixed): the owner's save may hold test state from 10–11 Dec.

**NEXT**
1. The owner reviews (pictures in docs/screenshots/polish03/: i3_house*, j3_land_office, j3_office_building,
   j3_gate_far, j3_market_*, k3_book_*, l3_world_map, l3_map_card, l3_mountain*) and answers the readings in the
   progress file; says yes to merge, or what to change.
2. The owner picks the endgame's first step (docs/endgame.md, section 5).
3. Dress the market's new land (it is open meadow), give the Mountain a more alpine look and a fuller serow, then
   floor 2 when the owner says (docs/mountain.md).
4. Tune first-guess numbers after a playtest (house steps, new plot prices, mountain finds' regrowth).

**Start here — 11 Dec, night (polish-02 done: D304–D341).** Same branch `feature/d247-overnight`; nothing pushed or
merged: waiting for the owner's yes. All 48 items of `docs/requests/polish-02.md` are built in its priority order;
per item how to test, readings to confirm and what is still simple: `docs/progress/2026-12-11-polish-02.md`. Mid-way
asks also done: all insects redrawn realistic (D333), the HUD's top groups as one card each, small, wrapping (D334–5).
Tests 334 pass (+ the known placeholder-budget failure); smoke clean; the water probe finds nobody in the water.

**NEXT**
1. The owner reviews (pictures in docs/screenshots/overnight/: river, river_b, ships, boats, fishermen, hug,
   farmhouse, decor_info, land_office, forest_finds, weather_tips, today_tasks, helper_work, helper_card…) and
   answers the readings in the progress file (contracts, umbrella stock, parallel jobs = places).
2. Redraw the remaining older models in the realistic style: the fishing boats, the rowboat, the path swatches.
3. Tune first-guess numbers after a playtest (order changes, weather patience, finds' rarity and respawn, imports).

**Start here — 11 Dec, evening (polish-01 done: D272–D294).** Same branch `feature/d247-overnight`; nothing pushed or
merged: waiting for the owner's yes. All 44 items of `docs/requests/polish-01.md` are built in its priority order
(item 29 as asked: a list and a rule, not the redraw). Per item, how to test and the honest gaps:
`docs/progress/2026-12-11-polish-01.md`.
- New this evening: the farm's build mode as Hibi Town's (Place…, Cancel, Done; trees cleared with the cleaning tool for
  half back: D291); the **Forest**, a third place reached from the farm (森 plaque, F3) where all gathering now happens,
  with herbs, mushrooms and beetles (the net) (D292); **Iwao's tool shop** on the farm (kept tools, farming items,
  axe/saw/pickaxe) (D292); the fishermen are Old Tetsu and Sota from the cast (D293); icons-match-the-world rule and
  `docs/requests/icon-redraw.md` (D294). Then: the market's obstacles removed (D295), smaller farm footprints (D296), small market decorations in quarter cells, four to a cell (D297).
- Tests 306 pass (the known `test_placeholders_within_budget` fails). Smoke: no errors; median 9.1 ms market + farm,
  7.6 ms forest. The smoke run now visits the forest too.

**NEXT**
1. The owner reviews the branch (pictures in `docs/screenshots/overnight/`: build_farm, forest, tool_shop,
   tool_shop_farm, fishermen, sits_on, seats, farm_plots, paddies…) and says yes to merge, or what to change.
2. Item 29: all 129 goods pictures redrawn at the crops' level of detail (D302, after the owner's "not detailed
   enough" on D301); `tools/capture_icons.sh` rebuilds them. The owner to look them over.
3. Open questions for the owner: Tetsu as both fisherman and customer (D293)? The tool shop's own building model (it reuses the wholesaler's)?
4. Item 39 complete (paths as a surface: D300; lantern light on the water: D298, faint on bridges).
5. Tune the first-guess prices (plots, shelves, seats, rush, tools) after a playtest.

**Start here — 11 Dec, daytime (the owner's fixes after the overnight list: D262–D271).** Same branch
`feature/d247-overnight`; nothing pushed or merged. Next: `docs/requests/polish-01.md` (44 items, priority order at its
end), started after these.
- D262 farming by clicking the plot (no tool bar: bare soil → hoe, tilled → seeds, growing → details, ripe →
  sickle), simple round-cornered plots, no field fence, unbought plots barely visible, brighter hover, sale boards
  picked by their model, one soft footprint look (farm and market).
- D263 unlimited storehouse (it was refusing harvests), nobody walks in the market's water (`tools/smoke/water_probe.gd`:
  ~40 → 0), the river runs on under bridges.
- D264 goals count homes/shops/residents made before them ("Build your first …").
- D265 a ✕ on every pop-up; the orders window stays open after an action (D85's auto-close rule is gone).
- D266 lost things in full art (8 new icons); people, animals, ships, boats, trees picked by their own body.
- D267 first-time guide cards (24, data in `data/guides`). D268 workshops hold 5 jobs, waiting ones reorder (◀ ▶).
- D269 stalls sell each customer in ~5 s (faster with level/sellers), a sale bar over busy places, take-off ✕.
- D270 `tests/unit/test_economy_check.gd`, and 12 recipe prices it found losing money raised.
- D271 the farmhouse as one open floor plan, seen all round (drag/Q/E), like Hibi Town's.
- Tests 280 pass (the known `test_placeholders_within_budget` fails); smoke: no errors, median 12.8 ms (runs swing
  13–26 ms while the owner's editor plays the game at the same time). ETC2 import is off (Windows only).
- Pictures: `docs/screenshots/overnight/` farm_plots, bridge_a, level_card, bubble, guide, workshop, sale_bar,
  farmhouse, farmhouse_back, lost_item.

**Start here — morning of 11 Dec (the overnight list, D247–D261).** Branch `feature/d247-overnight` (from main).
Nothing pushed or merged: waiting for the owner's yes. All 28 items of
`docs/requests/2026-12-10-owner-overnight-list.md` have a working first version; details per item in
`docs/progress/2026-12-11-overnight-list.md`, decisions in `docs/decisions.md`.

**Done (decision numbers):**
- D247 no floating words (icon pops; words in a mouse tooltip) · D248 name plates fit any name · D249 HUD: one slim
  top-left strip, bell + Hide UI (eye or H) + Settings top right, one row of line icons at the bottom.
- D250 kitsunebi → 心付け kokorozuke tips (coins for every sale; saves convert 1:1) · D251 notifications (3 cards top
  right, bell list, per-type settings, Do-not-disturb, Dock-bounce background alerts).
- D252 farm: grass to every wall, farm hands never on water, natural tree bases (no green circles), 売地 boards outside
  the fences, plots/paddies placed anywhere once the fenced land is bought, free 15° turns (Shift: 1°).
- D253 food stalls cook their dishes (Cook tab, straight onto the shelf); the grill, sushi bench and noodle stall left
  the farm; miso, soy sauce, sweet bean paste, noodle dough, umeboshi, dashi, octopus; gyoza, okonomiyaki, tempura,
  kakigōri stalls.
- D254 Rare+ customers bring 3–6-item orders with kokorozuke; rare seeds and trees drop; 10 seasonal crops (planted
  only in season) and 5 rare crops, all in 3D.
- D255 lake lamps, the new resident's card, a home's residents · D256 every customer has a card and a story
  (62 chapters in 10 languages).
- D257 land office (Ishida, painted map, rent by the day or buy) · D258 番所 guard post with glowing lost items,
  pharmacy herbal requests, two fishermen.
- D259 cargo and trader ships on a schedule, notified 5 min before leaving and on arrival; a bigger boat stall.
- D260 farmhouse interior (5 rooms, 13 furniture pieces), ponds, the east and south meadows to buy.
- D261 achievements book (60 on 7 pages), town news board, seasonal festivals, herb-garden and harbour sets.

**Pictures** (local, not committed): `docs/screenshots/overnight/` — `hud_market`, `hud_hidden`, `hud_farm`,
`notifications`, `farm_ground`, `farm_land`, `stall_recipes`, `seasonal`, `market_night`, `home_card`, `npc_card`,
`land_office`, `lost_item`, `ships`, `farmhouse`, `achievements`, `news`. Remake with `tools/overnight_shots.sh`.

**Needs the owner's eye:**
- Farmhouse rooms are plain coloured boxes (want Hibi Town textures and detail).
- Placeholder buildings: the 4 new stalls reuse stall models; the land office is the notice board + Ishida; the guard
  post is the fire watchtower alone; fishermen reuse the generic townsman.
- The new item icons and crop plants (watermelon slice and golden rice sack especially).
- The HUD's new layout and the line-icon bottom row (D87's full art stays elsewhere).
- The boat stall's footprint turned 3×2: a stall already placed keeps its old cells.

**First-guess balance numbers:** kokorozuke tip odds (2/4/8/14/25/40 %, ×1.5 at night); rare drop odds (1/2/5/8/12/20 %,
+5 % on long orders); long orders (Rare 3–4 goods ×1.6 … Legendary 5–6 ×3.0, kokorozuke 2/3/5/8); stall cook times
(20–60 s a portion); extra plots 400+100 (paddies 700+150, ponds 350+150); meadows 800 / 1,500; rent 6 % of the
plot price a day; lost items 25 coins, 35 % kokorozuke; herbal request ×1.5 value + 20; fish 60 % price, 6 a day;
ships (cargo 20/40 min, trader 15/45 min, crates ×1.35, trader seeds 4+ kokorozuke, sapling 12); furniture 40–300.

**Tests:** `tools/run_tests.sh` 268 pass; the known failure is `test_placeholders_within_budget`.
`tools/smoke_play.sh`: no errors, median frame 10 ms (slow-frame counts swing with this Mac's load).

**Left out (see the progress file):** brewed tea as a tea-house recipe; season-only oden / kakigōri stalls; real OS
notifications (no Godot API); the graphify graph not rebuilt.

> **10 Dec, night (D236–D243):** branch `feature/d123-factories` (merged into main since). Nothing merged or pushed (waiting for the
owner's yes). Unit tests: 256 pass; the one known failure is `test_placeholders_within_budget` (the owner's
modified placeholder models are over the triangle budget: the owner's call). `tools/smoke_play.sh`: no errors.

**The game now (v5 flow, `docs/game-flow-v5.md`):**
- The market never closes. Days follow the clock (24 real minutes), and each ends at midnight by itself, with a
  toast and a report on the day sign.
- Stalls sell by themselves. A hired seller sells faster and restocks; wages are paid at midnight. Orders are taken
  by hand, and Geta delivers ready ones.
- What sells depends on the weather and the season. Hay Day-style materials gate upgrades, land and obstacles.
- The fish pond raises each open water's fish (ayu; carp and clams with the lake; nori and sea bream with the sea).
- **Sound:** music, a market crowd, Japanese sound effects, and placeholder Japanese voices (macOS voices: replace
  with voice actors before release).

**This session (D236–D243):**
- **D236:** the tutorial follows the self-selling market; `TutorialDemo` plays it through.
- **D237:** townsfolk models load on a background thread, and spirit effect shaders are warmed at start: fewer
  hitches.
- **D238:** character textures import at 512 px. The cast's video memory 463 → 118 MB; a test keeps new characters
  at 512.
- **D239:** a market day's end, play-tested. Fixed:
  - same-named buildings numbered in the report;
  - the day-end toast counts kitsunebi;
  - the night light pool logged an error every frame.
- **D240:** `tools/smoke_play.sh`, a ~45 s play that fails on any logged error. Fixed the off-tree clock lookup in
  `DayLighting`.
- **D241:** staff play-tested (seller restocks, Geta delivers, wages at midnight). The report speaks of days
  ("Tomorrow", "Same as yesterday").
- **D242:** the fish pond raises lake and sea fish, chosen in its window. Onigiri, norimaki, clam soup, carp and tai
  dishes can be made again, and orders only ask for fish the pond can raise.
- **D243:** no memory leak (5 min of play: memory, objects and resources flat). The game now caps at 60 fps and
  drops to 10 fps when another app is in front (64% → 19% of a CPU core).

**Performance notes (the owner: "my Mac is laggy when the game is on"):**
- The game uses ~1.2 GB of shared memory and 55–75% of a core at 60 fps, and much less in the background now.
- During the check the Mac (16 GB) had ~12.5 GB wired and ~110 MB free. A virtual machine
  (`com.apple.Virtualization`) was running; check Activity Monitor → Memory for its app. The Godot editor and the
  game both open also add up.
- Frame times on this Mac swing with what else runs (9 to 92 slow frames in identical runs). Judge stutter on a
  quiet Mac or the Windows PC.

**How to test:**
- `tools/run_tests.sh`: syncs to `~/.cache/hibi-market-test-copy`, imports, runs the unit tests.
- `tools/smoke_play.sh`: after the tests, plays ~45 s in a window and fails on any error.
- Never import or run headless in the main folder while the editor is open (CLAUDE.md workflow 6).
- After D238 the editor reimports the 243 character textures once, on focus.

**Waiting on the owner:**
- Chunky building posts (THICKEN 1.65): thin them or keep them?
- `test_placeholders_within_budget`: raise the budget, or leave it failing?
- The komainu needs a Tripo sculpt.
- Balance: drop chances, materials, deeds, prices and pond times are first guesses.
- Online (Nakama) trading and visits: later; everything is behind the Backend interface.
- Play-check by eye: the pond's Raise row in a real game, the 売地 board click, and the D233–D235 sounds.

The dated blocks below are the history, newest first.

> **10 Dec, evening (D201–D235; the owner's 12-item list and the realistic redraw):** on `feature/d123-factories`.
> Nothing merged or pushed. Tests: 255 pass; the known failure is `test_placeholders_within_budget`.
> - **Performance (D201):** LODs for merged meshes; small things lose shadows below High. About 65–74 fps at Medium.
> - **Realistic redraw (D202–D208):** the farm and town props, larger structures, lawn plants, and every plant or
>   thatch-fringe card in the buildings are swapped for real models (`tools/blender/real_props.py`, `RealGreenery`).
> - **The owner's list:**
>   - Hover by the object's own model, with a soft lift and a cream outline (D209).
>   - Fewer plants by buildings (at most 4, never inside them) and smaller footprints (D209).
>   - No farm banners or yards; Tools only on the farm; smaller markers (D209).
>   - Pen upgrades in the coop and barn window, and workshops that breathe while working (D210).
>   - The market's name on a carved lacquer signboard in Yuji Syuku (D210); 90 koi near the banks (D210).
>   - Walkers stand on the ground or a bridge deck, and the townsfolk never cross water without one (D211).
>   - Snow, rain and autumn leaves lie on roofs, tiles, ground and water (D212). Made real (D213): nothing lands
>     under roofs (`WeatherShelter`), goods stay clean, there is less snow and rain, and drops land and splash.
> - **D214:** hover only a bit brighter (own colours and shadows, no outline); snug coop and barn pens (same piece
>   count, so saves are safe); farm build sites at 60%; at most 3 plants, against the walls.
> - **D215 lighter art:** characters' pictures at 256 / 512 / 1024 px by graphics level (`TextureBudget`), a lighter
>   pond, lighter Low and Medium (shadows, grass, no bounce light): Medium 52–54 → 83–84 fps on this Mac.
> - **D216:** farm fence and gates, no orchard plots or default fruit trees; land to rent on 貸地 signboards (click to
>   rent); a pharmacy, a terakoya school and 20 more town decorations, seeded once into every game.
>   Midori-sensei is the doctor: she keeps the pharmacy by day (D217).
> - **D218:** bridges stand on built-up banks; markers are a size in the world (smaller when zoomed out).
> - **Game flow v5** (`docs/game-flow-v5.md`): phases A–C done (D219: the market never closes, days follow the
>   clock, wages at midnight, crowd from homes + stalls + decorations; D220: only hired sellers serve, restaurants
>   seated by hand, shops any time; D221: weather and season demand, weather tips on the HUD; D223: Hay Day
>   materials: drops, upgrades and land need them, obstacles cleared with tools). D222: a calmer HUD (four buttons
>   and one Menu card). Balance (drop rates, upgrade materials, deeds) is first-pass and needs play-testing.
> - **D224–D230 (10 Dec, evening):**
>   - places sell by themselves (sellers only speed up); one sale line per customer; no district stars;
>   - townsfolk sit on benches and chat;
>   - the orders window stays open, and its badge shows only orders ready to deliver;
>   - a lighter farm at night, and lantern lights held and faded;
>   - rice paddies to buy, with 売地 boards; the land office with a map (market);
>   - the coop, barn and pond windows like the factories'.
> - **D231:** generated Japanese-market music (5 tracks), ambient loops, and Japanese voices (macOS voices:
>   PLACEHOLDERS, to be replaced by voice actors before release). Online (Nakama) only when trading and visits are
>   built: the Backend interface is ready.
> - **D232:** orders are taken by hand only; sellers serve and restock, and Geta delivers ready orders.
> - **D233–D235 (sound):**
>   - night music remade as cute music-box lullabies;
>   - a busy market crowd by day and festival day music; sellers call いらっしゃいませ;
>   - ten Japanese-style sound effects (coins, pon, koto, hyōshigi, taiko, fūrin, rin, gong).
> - D236–D243: see **Start here** above.
> - **Shots** (local only): `docs/screenshots/gate_sign.jpg`, `weather_cover.jpg`, `weather_market.jpg`.

> **10 Dec, midday (D197–D200; the owner fixing characters in the Character Studio):** on `feature/d123-factories`.
> Nothing merged or pushed. The character files are the owner's art and stay uncommitted. Backups are in each
> `art_source/characters/<id>/work/`.
> - **Rigs (D197):** 67 characters re-rigged with automatic weights (`rerig_character.py`), each compared before
>   and after.
>   - Kept as before: Toshi, plus the lantern, umbrella, cloth and kodama spirits.
>   - New re-rig rules: the head owns its own skin and hair above the neck, the weights round the neck are smoothed,
>     and an optional rule (`hair_locks`) makes long hair and braids follow the body instead of the arms.
>   - Fixed one by one: Genzo, Sakura, Kiku, Tama-neko.
> - **Face parts (D198):** the studio's Face tab can move, space and size (width and height too) the eyes, brows,
>   mouth, nose and blush; pick any style from the cast; or remove a part.
> - **Hana (D199):** her Tripo-painted face is erased in a front view, so the fringe keeps every strand. Only her
>   carved eyes, nose and mouth are smoothed.
> - **Face card size (D200):** "Face on the head" (size up to 15×, up/down, left/right; Blender lays the card on
>   the head again). Tsuru is 3×. Yuki-onna's card was 1.4 cm wide, now 12.5×, centred and raised.
> - **Open:** the ferryman's face card is small, maybe on purpose (his face is in the hood's shadow). Toshi's rig was
>   not rebuilt.

> **10 Dec, morning (D195–D196; the owner: "the game is too heavy… I don't like the new character generate, help me
> create an app where I can fix the rigs, animation and draw face myself"):** on `feature/d123-factories`. Nothing
> merged or pushed.
> - **Characters:** everyone but Hana is back to the version from before D192. The files come from
>   `art_source/backup_20261210_characters/`; they are the owner's art and stay uncommitted. The new Hana is rebuilt
>   at 15k triangles and 1024 px. The cast went from 1.4 GB to 218 MB. The Hana face style is opt-in (only Hana).
> - **Graphics setting:** Settings > Graphics: Low, Medium (the default) or High. The 3D is drawn at 60%, 75% or 100%
>   and upscaled with FSR.
> - **Character Studio (D196):** open `src/features/lookdev/studio/character_studio.tscn` and press F6. It has Face
>   painting, Animation fixes per bone and clip, and a Rig tab (drag joints, owner balls, Re-rig in Blender). Saved
>   faces and animation fixes show in the game at once. A re-rigged model needs the editor to import it (click into
>   the editor).
> - Tests: 244 pass (the one failure is the old placeholder budget).

> **10 Dec, overnight (D154–D186+; the owner asleep: "keep redrawing everything left, realistic and detailed, every
> piece its own size and state, care about shape, curve and real colour, don't worry about triangles, animate where
> it helps; clear water with life in the market and farm; Hibi Town's farm functions; fewer buttons; a Hibi Town-like
> store with quantity; the game's own button layout everywhere; then the characters"):** on `feature/d123-factories`.
> Nothing merged or pushed. Rules learned are in memory (`realistic-style-rules`).
> - **Done so far:**
>   - The realistic style: trees leaf by leaf (D161–D164), 100 % grass lawn with blades, flowers and mushrooms
>     (D165–D168), the hedge and flower bushes (D169), every crop rebuilt after the real plant (D170–D178), real
>     detail textures and thatch on every building (D179–D180).
>   - The fish pond: clear water, koi, lotus at every stage, weeds, waves and glints (D181–D184).
>   - Tilled vs untilled plots (D185).
>   - Clear water with koi, lotus, weeds and ducks in the rivers and lakes (D186).
> - **Done overnight, after that:** fewer buttons (More fan, tools on demand; D187); the store's buy window like
>   Hibi Town's (D188); the game's night look on every button and panel (D189); workshops at work (pounding,
>   turning, pressing, steam, smoke, firelight; D190); realistic bamboo (D191); the last decor plants (D193); the cast
>   regenerated with one head size and ~220k smooth triangles (D192: the character files are the owner's art,
>   uncommitted; backup in `art_source/backup_20261210_characters/`).
> - **Still open:** the market's shops and stalls detailed further; the farm animals (chickens, cows) and small props
>   (well, carts, lanterns) in the realistic style; the sunflowers; the character colours (what looks wrong?).
> - Screenshots are local only (`docs/screenshots/` is ignored). Focused captures: `--soft-farm-demo=<dir> --pond |
>   --water | --house | --trees | --kit | --factories`.

> **9 Dec, late (D138–D153; the owner's art references, all mood only in `art_source/ref/mood/d142/`, not
> committed):** on `feature/d123-factories`. Nothing merged or pushed.
> - **Crops (D138–D141, D144, D146, D149–D153):** 3D plants (`tools/blender/crop_plants.py`, one mesh a plant, light
>   painted in).
>   - Shaped after the owner's crop references and Hibi Town's four stages.
>   - The produce shows first: two big plants a plot, fresh greens with a crisp midrib fold.
>   - Ripe crops twinkle like Hibi Town's (`src/world/farm/ripe_sparkle.gd`). The paddies' rice is in the same style.
>   - The kabocha is an orange pumpkin now.
> - **Trees (D142):** two-tone clumps, lit like the owner's tree reference.
> - **Shops (D143):** giant smiling food mascots on the roofs, nobori banners, menu boards, stools, crates.
> - **Goods (D145):** smooth glossy toy-like pictures, like the owner's goods reference.
> - **Temple (D148):** the old temple, with a red roof (the owner preferred it to D147's new hall). Smaller snow.
>
> Tests: 237 pass (the one failure is the owner's character models).
> Open: shrine and bell-tower dressing only if the owner asks (they preferred the old temple), and the goods'
> persimmon and kabocha smoothing.

> **9 Dec, night (D135–D137, "keep mirroring Hibi Town's farm, even plots, crops, trees"):** on
> `feature/d123-factories`. Nothing merged or pushed.
> - **The field (D135):** Hibi Town's 50 small plots, 10 × 5. 13 are open, then land pieces of 6/6/5/10/10 at
>   150/450/1000/1800/3000 coins and levels 2/4/6/8/10.
> - **Farming (D136):** till, plant, grow, harvest; after a harvest the plot is bare soil and the hoe tills it. The
>   farm's tool bar holds the hoe, the sickle, the seeds and the saplings.
> - **Trees (D137):** yusura and mulberry bushes join the ume, persimmon and mikan trees, on Hibi Town's timers
>   (30/15 min for trees, 20/10 for bushes).
>
> Screenshots: `docs/screenshots/hibi_farm/`. Tests: 237 pass (the one failure is the owner's character models).

> **9 Dec, evening into the night (D114–D133; the owner napping, "keep working, take your own decisions"):** on
> `feature/d123-factories` (on top of the soft-style work). Nothing merged or pushed.
> - **Soft style (D114–D122):**
>   - The textured soft look for the market and the farm, with no depth-of-field blur.
>   - Redrawn ground, water, bridges, plants and forest trees.
>   - Bridges cross the river; about 3.5× lighter (D120).
>   - Thatch upgrades, the farmhouse, the kura and the workshops dressed (D121–D122).
>   - Japanese text only in Japanese (D113).
> - **Factories like Hibi Town's (D123):**
>   - A 3-place queue and seven upgrades (queue and speed), with a clear Make / Upgrade window in the lantern-night
>     theme.
>   - Each factory is shaped by what it makes; six are outdoor.
> - **Softer, chunkier, greener factories (D124):** rounded parts, thick posts, bushes and flowers.
> - **Lights (D125):** lanterns light their ground at every zoom.
> - **Trees (D126):** a limb from the trunk into every leaf clump, and twigs under the leaves.
> - **The farm's fish pond (D127),** like Hibi Town's (soybeans → ayu); the farm's fishing spots became decoration.
> - **Old-Japan coop and barn (D128):** a thatched hen-house on stilts, a thatched ushi-goya cow stable.
> - **Trees planted anywhere (D129):** saplings on open grass, a green/red ring in plant mode, three growth stages.
> - **Ground contact (D130):** a soft shaded patch under buildings and big props.
> - **The farm's order board (D131),** a kōsatsu by the path that opens the orders.
> - **The market trimmed to selling (D132):** one switch, `MARKET_EXTRAS`. Orders are on the farm, lots build shops
>   only, the Customer Book is hidden.
> - **Chunky frames (D133)** for the farmhouse, the kura, the well and the water wheel.
>
> Progress: `docs/progress/d123-factories.md`. Screenshots: `docs/screenshots/{factories,lights,trees,fish_pond,animals,order_board}/`.
> Tests: 236 pass. The one failure, `test_placeholders_within_budget`, is the owner's character models, as before.
> Owed: a clean fps check with the editor closed, and the 60 fps check on the Windows PC.

> **9 Dec (D111–D113):** on `feature/d111-open-front`:
> - Roofs always stay on (RoofReveal removed).
> - Open-front vegetable, sweets and tea shops at lv1–4 (`tools/blender/open_shops.py`).
> - The lighting upgrade (`RichLight`: bounce light, SSAO, bloom, lantern light pool, night grade, tilt-shift).
> - The stall setup card: goods, quantities, prices, order, room by level, reserved and returned.
>
> `docs/progress/d111-open-front.md`. Next: the other shop types in the open-front style, and the 60 fps check on the
> Windows PC.

> **9 Dec:** a QA pass over every v4 demo (all fine) and MeshMerge halving draw calls (D110) on `feature/v4-qa-pass`.

> **9 Dec:** stall charm (lanterns, menu boards), eating at the seats, no customer twice (D109) on
> `feature/v4-stall-charm`.

> **9 Dec:** ambient life (butterflies, fireflies, steam) on `feature/v4-ambient-life` (D108).

> **9 Dec:** restaurant seats, today's likely visitors and build mode standing still (D107) on
> `feature/v4-session-extras`. Every phase of game-flow v4 is now built. `docs/progress/session-extras.md`.

> **9 Dec, early (while the owner slept):** the cozy world pass and the v4 tutorial on `feature/v4-cozy-world`
> (D106): crops in three stages, roofs that open close up, stalls showing their stock, cute purchases, smarter
> pop-ups, farm countryside props, lantern strings over the market, the 11-step tutorial. `docs/progress/cozy-world.md`.

> **8 Dec, late night (v4):** phase 4, the market report (highlight picture, by place, the next market, the moon),
> is on `feature/v4-market-report` (D105). `docs/progress/market-report.md`. Phases 2–4 of v4 are done.

> **8 Dec, night (v4):** phase 3, the building live view (Sales, Stock, Queue, Staff, Front view tabs) and the
> front view camera, is on `feature/v4-live-view` (D104). `docs/progress/live-view.md`. Phase 4 (the report) is next.

> **8 Dec, evening (v4):** the owner's game flow v4 (D102). Phase 2, the market session, is on
> `feature/v3-market-sessions` (D103): Open/End market, the 24-minute day, queues, prices per good, the stall's Stock
> tab. `docs/progress/market-session.md`. Phases 3 (live view, front camera) and 4 (report) are next.

> **8 Dec, late night:** the noodle stall and the smokehouse (D101) on `feature/v3-noodles-smokehouse` (on top of
> `feature/v3-catch-hearts`). `docs/progress/noodles-smokehouse.md`.

> **8 Dec, late:** the timing catch and photo mode (D100) on `feature/v3-catch-hearts` (on top of
> `feature/v3-traps-sushi`). `docs/progress/catch-photo.md`.

> **8 Dec, night:** fish traps and the sushi bench (D99) on `feature/v3-traps-sushi` (on top of
> `feature/v3-books-workshops`). `docs/progress/traps-sushi.md`.

> **8 Dec, evening:** the Books (recipes, fish, harvest), the charcoal grill and its five dishes, feeding animals by
> hovering (D98) on `feature/v3-books-workshops` (on top of `feature/v3-polish-workshops`). `docs/progress/books-grill.md`.

> **8 Dec, later:** the farm brought up to Hibi Town's (D97) on `feature/v3-polish-workshops` (on top of
> `feature/playtest-fixes-trees`): animals fed and collected one by one, the feed mill, today's tasks, petting the cat
> and dog, seasons and weather. `docs/progress/farm-v2-hibi-town.md`. Nothing merged or pushed.

> **8 Dec morning:** the owner's playtest notes and new trees (D95, D96) are on `feature/playtest-fixes-trees` (on top of
> `feature/v3-dishes-from-the-catch`, which has the whole night's v3 work): goal guides, buildings placed anywhere
> (their path laid by itself), 1000 coins and a 1000-room storehouse to start, ready markers at any zoom, every tree
> redrawn after the owner's painted reference. `docs/progress/playtest-fixes-trees.md`. Nothing merged or pushed.

> **8 Dec night:** the whole v3 plan is built through phase 8 on a chain of branches (newest:
> `feature/v3-phase8-story-extras`); see `docs/progress/night-2026-12-08.md` for every branch, decision (D87–D93) and
> screenshot folder. Nothing merged or pushed.

# HIBI Market — Handoff

Where things stand, for the next session. Keep this current.

## Now
- **Milestone 0 (project init): done**, branch `feature/m0-project-init` (pushed, not merged).
- **Milestone 1 (look-dev): in progress**, branch `feature/m1-look-dev` (on top of M0; pushed up to tuning round 1).
  Shots: `docs/screenshots/lookdev/` (contact sheet, river shots 16–21, `compare_hibi_town.jpg`).
  Details and honest gaps: `docs/progress/m1-look-dev.md` (first pass, round 1) and
  `docs/progress/m1-river-and-stall.md` (river embankment, water shader, stall rebuilt). Decisions D12–D29.
- 3D placeholder characters are in the look-dev (D35, `docs/progress/m1-characters-placeholder.md`); the local
  branch `wip/m1-cc0-characters` is now superseded.
- `main` holds the docs and repo setup only.
- **Cast test round 2 (7 Dec): the 24 Tripo day customers** are built, rigged, faced and in the game (Play opens
  the cast test). 1 pass, 9 need fixes, 14 should be regenerated (mostly heads too big for their class). Report,
  problems and prompt changes: `docs/progress/m1-cast-test.md`; shots `docs/screenshots/cast_test/`; D46–D50.
  Round 3 (the owner's fixes, D51, section 8 of the progress file): the hands and arms rig cleanly, faces no longer
  scratched, Kaito's arms and hat fixed, a gentler walk for the women, closed mouths by default, Tetsu keeps his
  model's face. Round 4 (D52, section 9): Hana, Asa and Genzo's faces placed again, no painted brows where the
  model has them, new cute mouths, the cheek scratches gone (shadows and texture). Round 5 (D53, section 10): cuter
  faces at the same eye size, clean skin, Daichi's scar off.

## Next
- **D111:** remove RoofReveal (roofs always on); redesign the market buildings with open fronts, deep eaves and goods
  on front shelves, plus the lighting upgrade (art-bible "Buildings and the look of the market"); add the stall setup
  card with goods and quantities (game-flow 3.1).
- **D102: game flow v4** (`docs/game-flow.md`): farm first (no time limit), then **Open market** for a session of up to
  24 minutes; customers **queue** at stalls, stores and restaurants; tap a building for its **sales / stock / queue /
  staff** and a **front view camera**; **End market** early or when sold out; then the market report. Phases in
  section 18.
- **Game flow v3 (D77) in progress on `feature/market-build`**: phase 1's build mode (D75, painted paths D80) and
  phase 0 (new game, the name, the tutorial: D81) done; `docs/progress/v3-phase0-phase1.md`. Next: the rest of phase 1
  (copy/paste), then phase 2 (orders).
- **Phase 1 more (D82, copy/paste) on `feature/v3-phase1-more`; phase 2 orders (D83) on `feature/v3-phase2-orders`**:
  `docs/progress/v3-phase2-orders.md`.
- **Phase 3 day record (D84) on `feature/v3-phase3-day-record`**: `docs/progress/v3-phase3-day-record.md`. Next:
  phase 4, the farm store and the farm like Hibi Town's.
- **D77: game flow v3** (`docs/game-flow.md`) is the current plan; follow its phases (section 17): new game and
  tutorial, build mode, orders (take/decline, hearts), day record with spending, farm store, staff, decorations,
  waters.
- **D76: icons in two levels** (`docs/ui-localization.md`): glowing line icons (SVG + IconGlow shader) for the whole
  interface; full painted art only in detail views. Make the icon set and review sheet.
- **D75: the market is built from scratch** on the fixed terrain (game-flow section 9): tiles, paths, piers, bridges,
  stalls, stores, restaurants, homes, services, decorations; phase 0 in section 14 comes first.
- **D74: game flow v2** (`docs/game-flow.md`): timed customer orders with patience rings, the order counter, the
  day-end report every 24-minute day, river/lake/sea at the farm, boat stalls, the port and merchant ship,
  decoration tags that draw customers. Phases in section 14.
- **The owner's 7-step plan (7 Dec)**: step 1 done on `feature/line-icons` (D78, `docs/progress/step1-line-icons.md`):
  the glowing line icons everywhere small, full art where one thing is looked at. Next: step 2, the market build mode
  from scratch (D75, game-flow v2 section 9). Stop after each step with screenshots.
- **The new game flow (D70, `docs/game-flow.md`)**: the story of the Lantern Market (8 chapters with scenes);
  the town rebuilt on lots SimCity-style (shops with keepers, homes and residents, attractions); the big farm like
  Hibi Town's (24-plot field with land to buy, coop and barn with animals, paths); icons everywhere (Hibi Town-style
  HUD, action bubbles over what you click); people 1.55× bigger and kept off water and buildings (`tools/walk_check.sh`).
- **A full loop to market level 10 (D68, D69)**: title screen and game menu, goals, merchant boat orders (click the
  boat in the port), cheap/normal/dear prices, helpers at store level 3, the player's Customer Book, sounds made in
  code, dusk/night/dawn messages, sales while away, 11 crops and 12 recipes. Still needed from the owner: music and
  recorded sounds (none in the project), Steam and the server (later milestones).
- **The first playable (D67, `docs/progress/m2-first-playable.md`)**: Play → farm crops, workshops, stock the
  market's stores, customers buy (coins by day, kitsunebi at night), upgrades with a light moment, the shop and build
  mode (place and move decorations and stalls), atmosphere, saving. Chunkier, rounder art; 49 decorations; paved
  streets; 360° camera. Playtest: `tools/playtest.sh`.
- **The market town and the big world (D65, D66)** on `feature/phase-c-objects`: Play → the market is a compact
  old town round a lake inside a ring canal (temple, shrine, town hall, port, beach), 27 upgradable businesses with
  their own looks at every level, a crowd, boats; the farm has its waterfall, lake and the sea. Shots
  `docs/screenshots/town/`, `town_sheet.jpg`. Camera: left-drag to move, wheel/pinch to zoom, Q/E to turn.
- **The game base (Phase C batch 2, D64)**: Play opens `places.tscn`: the farm and the market, switch with the
  畑 / 市 plaques or Tab / F1 / F2 (a noren curtain). The farm: farmhouse, kura, well, water wheel, six fields, two
  paddies, the three workshops (lv1-lv3 preview), farm hands at work. Shots `docs/screenshots/places/`.
  Batch 3 (nature and water) is in both places: sakura, pine, bamboo, tea rows, rocks, a moored rowboat, floating
  lanterns and a spirit lantern boat on the river at night.
- **Phase C batch 1 (market base, D63)** on `feature/phase-c-objects`: the three MVP stores lv1-lv4, the gate,
  railings, benches, lanterns, built in code and placed by data in the **market base**, now the main scene (Play):
  demo visitors shop by day and spirits by night; the menu previews store levels. `docs/progress/phase-c-objects.md`,
  shots `docs/screenshots/market/`. Next: C2 (the farm set).
- **Phase B done, at checkpoint B** (branch `feature/phase-b-rarity`, D61, `docs/progress/phase-b-rarity.md`):
  rarity data for the 48 customers, arrival effects, plates, auras, the Customer Book mock-up; try it in
  `src/features/lookdev/rarity_test.tscn` (F6). A cast fix round on the same branch (D62). Next: Phase C (world
  objects) after the owner's review.
- **Phase A3 done (checkpoint A3)** (D60): the 8 helpers and 6 animals; shots in `docs/screenshots/cast_a3/`.
  Phase A (all 110 characters) is built; next is Phase B (rarity) after the owner's review. Check any character in
  the viewer: press V in the cast test (Play), or open `src/features/lookdev/cast_viewer.tscn` and press F6; Esc goes back.
- **Phase A2 done (checkpoint A2)** (D59): the 6 special characters and 24 spirits, object spirits, spirit effects;
  shots in `docs/screenshots/cast_a2/`. Next: A3 (helpers + animals).
- **Phase A1 done (checkpoint A1)** (`docs/progress/phase-a-cast.md`, D57): 12 sellers and
  6 farm workers built; shots in `docs/screenshots/cast_a1/`. Next: A2 (24 spirits + 6 special).
- **Owner's request 7 Dec:** `docs/requests/2026-12-07-cast-objects-rarity.md`: Phase A (remaining 62 characters
  and their faces), Phase B (customer rarity, D54), Phase C (125 world objects built by Claude Code, D55). Stop at
  each checkpoint.
- **Cast:** the owner reviews `docs/progress/m1-cast-test.md` and the face and line-up sheets; regenerate the 14
  with the prompt changes in section 7; fix sitting in long skirts, the seat measure and the walking dip.
- **D23/D24:** read docs/world.md and docs/inspiration-oboro.md. River embankment + water shader and the stall
  rebuild are done (D25–D29); open items in `docs/progress/m1-river-and-stall.md` (golden-hour water, lantern
  streaks on water, willows).
- **D22: characters follow docs/asset-pipeline.md.** Done for the look-dev (D35). Swap the
  look-dev characters for CC0 placeholders (Quaternius Universal Base Characters + Universal Animation Library) with our toon material (no outline, D56) and
  painted face plane. Final characters wait for the owner's choice: artist or AI image-to-3D.
- **Owner's rule (D21): characters, spirits and animals are 3D models, not sprites.** Docs updated
  (CLAUDE.md, art-bible, animation, vfx, mvp-roadmap, hibi-town-lessons). Replace the D19 sprite
  placeholders in the look-dev scene with placeholder 3D characters (one human, one spirit).
- Owner review of M0 and of the M1 look-dev shots (is the direction right? sun following the camera?).
- Then M1 tuning toward Hibi Town's lighter, cleaner look, and the gaps in the M1 progress file.
- Milestone 2 (core loop, offline) only after the owner approves the look.

## Waiting on the owner
- See **Start here** at the top for the current list (posts, the placeholder budget, the komainu, balance).
- Backend: Nakama + Go + PostgreSQL (reuse Hibi Town) — final yes. Until then, `LocalBackend`.
- Shipped fonts for Japanese, Chinese, Korean and Russian titles (system fonts until then).
- UI base size 960×540 (decisions D2) and the period hours (D4): fine to tune in look-dev.

## How to work here
- Cast characters: `blender -b --factory-startup --python tools/blender/cast_character.py -- [ids]` (one Tripo
  raw in `art_source/characters/<id>/raw/` to a game character and its `data/characters/<id>.tres`), faces with
  `python3 tools/paint/paint_cards.py face_layers_cast`, shots with `tools/capture_cast_test.sh`.
- Art: `blender -b --factory-startup --python tools/blender/lookdev_models.py --` rebuilds the
  models (stall, field, tree, toro, embankment, embankment_steps, far_bank); references for each model in
  `art_source/env/<id>/ref/`; third-party files in `LICENSES.md`; `python3 tools/paint/paint_cards.py` repaints the cards; `tools/capture_lookdev.sh`
  re-renders the look-dev shots.
- Run tests with `tools/run_tests.sh` only (synced copy; never headless in the main folder while
  the editor is open). After adding scripts, copy the generated `.uid` files back from the copy.
- After adding player-facing text: `python3 tools/localization/update_po.py`, then fill the empty
  `msgstr` in `locale/*.po`.
- Git LFS is set up (`.gitattributes`); hooks live in `.git/hooks` (this repo overrides the
  global husky `core.hooksPath`). A fresh clone needs `git lfs install` once.

- **The owner's fixes of 8 Dec (D85) on `feature/ui-fixes-popups-farm-build`**: pop-ups one at a time and closing
  after actions, cards after animations, farming by hovering with a seed or the sickle in hand, build mode's slim bar
  and catalogue window. `docs/progress/ui-fixes-popups-farm-build.md`. Next: phase 4 (farm store, the farm).
- **Phase 4a (D86) on `feature/v3-phase4-farm-store`**: Tama's farm store, seed packets, fertilizer, workshop
  queues. `docs/progress/v3-phase4a-farm-store.md`. Next: phase 4b (orchard, gathering, animals).
- **Phases 4b–8 and the art pass (D87–D93)**: see docs/progress/night-2026-12-08.md. Next: your review; then the
  "not done yet" list there (staff hearts, traps and boats, weather/tides, dishes, books, photo mode).
