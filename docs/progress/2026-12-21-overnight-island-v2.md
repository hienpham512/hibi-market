# Overnight 21→22 Dec 2026 — the island trip, the giant, Hoshimi-jima v2 (D1375–D1379)

Branch `feature/polish-05`, committed, **not merged, not pushed**. 596 unit tests pass (translations and fonts
included). Pictures: `docs/screenshots/morning-21dec/` (local, not committed).

## New
- **Hoshimi-jima redrawn** (D1377): an old fishing village round its bay: flagstone main street from a stone quay,
  a shopping street with a little square and well, ~20 old machiya and a thatched farmhouse, stone lanterns, lamp
  posts, sakura and plum, hydrangea, jizo, a torii lane to the shrine, nets, boats and barrels on the beach. Before
  restoration its streets are overgrown (weeds, tall grass, storm debris), clearing project by project.
- **The island town** (D1378): tourists once the port and keeper's house stand (more with every project, the onsen
  and lodge most); three shops (Souvenir shop, Island tea house, Import shop, which is the market's Import shop moved
  here) with shelves you stock and tills you collect; a **souvenir workshop** with 7 new souvenirs from island goods
  (star sand bottle, shell charm, driftwood owl, kombu & nori gift box, sea glass wind chime, kokuto candy, pearl
  kanzashi, modelled in Blender with clear glass and pearl sheen); **tourists' wishes** on the notice board by the
  quay (coins + sea glass); **helpers**: each islander home keeps a shop (+25%), works the workshop (−30% time) or
  gathers on the shore (a basket every 3 h); **renown** stars from visitors (shelves +1 at ★2 and ★4). Tourists
  stroll the streets with their cameras.
- **Fireworks nights** (D1379): once the lodge stands, on new-moon and quarter-moon nights from 18:00: food stalls on
  the beach, lantern strings over the streets, fireworks over the bay, twice the tourists.
- **The Hoshimi Grand Festival** (D1379): every project restored + ★4 renown → "Hold the Grand Festival" (notice board,
  Town tab): the show, 30,000銭 + 150心付, the last step of Chapter 18 → the ending card → free play.
- Chapter goals: make 3 souvenirs (16); take 3,000銭 in island shops, grant 3 wishes (17); open the sea cave, hold
  the festival (18). Story lines updated.

## Changed
- **Island trip** (D1375): no ticket office, tourists' liner, voyage/loading screen, big trade/trader ships or the
  market's Import shop. Click the mothership at the port: unlock → hire the captain → the sailors → sail (instant).
  Your placed ticket office and Import shop were taken back and refunded; their stock returned to the storehouse.
- **The giant** (D1376): walks right up to its target building's wall; a real **smash** animation (both fists over
  the head, slammed down, the building shudders and dust flies) and a **stagger** when the bell throws it back; the
  bell resets its countdown and it must walk back to start again; once fed into the blue part of its bar it strolls
  around the market, looking about, instead of standing still.
- Island project descriptions no longer mention tickets or tourist income.

## Fixed
- The giant smashed from 6.5 m away with its "pushed back" clip; the countdown kept running after a bell.

## My readings of the brief (please check)
- "the big board of import export … keep the small one only": read as **the big trade ship and trader ship** going;
  the fishing boats' Import / Export / Requests tabs stay. With the trader ship went its rare seeds and saplings.
- "fireborn festivals": read as **fireworks (hanabi) festivals**; the full moon keeps its Lantern Festival.
- ShopAsks (customers asking for import goods) stays dormant: the import shop is on the island now and tourists buy
  from it directly.

## Not done / not checked
- Fireworks: seen in one frame only; the grand festival's level-up card covers the show for a few seconds.
- No full play-through from Chapter 15 to the ending in a window; the probes set the state directly
  (`tools/smoke/d1376_giant.gd`, `d1378_island_town.gd`, `d1379_grand_festival.gd`, `island_look.gd`, all `--no-save`).
- Tourist income numbers are first guesses (about 25 tourists an hour late game, most buy if stocked); worth a
  balance-bot run.
- Still open from before: GodotSteam download, full-moon festival length, Tripo models for the Amami rabbit and gull.
