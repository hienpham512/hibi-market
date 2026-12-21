# Hoshimi-jima (星見島) — the island, v2 (polish-05, 21 Dec 2026)

> v1 (20 Dec: the nine projects reached by the mothership) is in git history; the Lighthouse Island before it in
> `island-lighthouse-old.md`. v2 (D1375–D1379, the owner's overnight brief of 21 Dec): no tickets, tourists' liner or
> voyage screen; the island is restored, then lives again as a town with tourists, shops, souvenirs, helpers,
> fireworks nights, and a grand festival that ends the story.

## Story
Grandmother kept the island's **Lantern Shrine**, whose spirit flame guided friendly spirits to the night market.
When she moved to the farm the flame went out, the spirits lost their way, the giants began wandering into the market
at night, and the islanders drifted away. At level 10 her letter (Chapter 15) tells the player her ship still waits at
the port. On the island: **Isamu** (i01), who kept the lighthouse with her, and **Lady Byakko** (y01), the shrine's
fox. Every place restored brings an islander home; once the port and the keeper's house stand, tourists come back;
the last steps relight the flame, open the sea cave and hold the **Hoshimi Grand Festival** — the story's end, after
which the game is the player's to play on.

## Getting there (Voyages, D1375)
Click the mothership at the port: **unlock** her (level 10, the port repaired), **hire the captain** then **the
sailors** (her Crew tab), then **Sail to Hoshimi-jima** — at once, no loading screen (the ship is seen leaving the
first time only). The Map's island button opens the mothership's window until her crew is aboard.

## The village (D1377, `tools/data/island_layout.py`)
An old fishing village round its bay: a flagstone main street from the stone quay up past the lodge to the shrine
lane; across it the shopping street (shotengai) with its little square and well; about twenty old machiya and a
thatched farmhouse, each turned to its street with a rain barrel or flowers by it; stone lanterns down the main street,
lamp posts on the quay; sakura and plum in the gaps, hydrangea along the lanes, jizo at the corners, a torii at the
foot of the shrine lane; on the beach nets drying, boats pulled up, barrels and crates. Pine woods and the gather
spots (driftwood, tide pools, seaweed, rocks, fishing rocks, hares) all round, kept off the village.

## Projects (data/island/places, in order; each 2–3 stages, each paying its cost and waiting)
| # | Project | Brings |
| --- | --- | --- |
| 1 | Port and beach | the quay mended; with 2: tourists |
| 2 | Keeper's house | Isamu home; island storehouse and build mode; with 1: tourists, the souvenir shop and workshop |
| 3 | Island fields | kokuto; the island tea house; kokuto candy |
| 4 | Onsen | tourists ×1.25 |
| 5 | Lantern Shrine 1: stone tower | calmer nights; Lady Byakko |
| 6 | Reef pier | pearls; the import shop; pearl kanzashi |
| 7 | Lodge | tourists ×1.5; fireworks nights |
| 8 | Lantern Shrine 2: the flame | the Lantern Festival on full moons |
| 9 | Sea cave and hilltop forest | sea glass; the last project |

## The town (IslandTown, D1378)
- **Tourists**: 4 an hour when the island opens, +2 for each further project, ×1.25 onsen, ×1.5 lodge, ×2 on a
  fireworks night. Worked out from UTC (at most 10 hours at once when away). Each visits a shop with stock and buys
  one thing at the shop's price (15% only look round). They stroll the streets with their cameras (more with renown).
- **Renown** (★1–5 at 0 / 40 / 120 / 300 / 600 visitors): a shelf more at ★2 and ★4.
- **Shops** (data/island/shops), shelves of 10 stocked from the storehouse, takings in each till:
  Souvenir shop (souvenirs ×1.5), Island tea house (sweets and tea ×1.35, after the fields), Import shop (the boats'
  imports ×1.3, after the reef pier: the market's Import shop moved here).
- **Souvenir workshop** (data/island/crafts, a queue of 3): star sand bottle, shell charm, driftwood owl, kombu and
  nori gift box, sea glass wind chime, kokuto candy (fields), pearl kanzashi (reef pier).
- **Wishes**: three tourists' wishes on the notice board by the quay: a good for coins and sea glass; a new tourist
  2 hours after one is granted.
- **Helpers**: each islander home takes a job: keep a shop (prices +25%), the workshop (waits ×0.7) or gather on the
  shore (a basket of island finds every 3 hours).

## Nights and the end (D1379)
- **Fireworks nights** (花火の夜): once the lodge stands, on new-moon and quarter-moon nights from 18:00: food stalls
  on the beach, lantern strings over the streets, fireworks over the bay, twice the tourists, who stay out late.
- **Lantern Festival**: full-moon nights once the flame burns (GiantRules).
- **The Hoshimi Grand Festival**: every project restored and ★4 renown: from the notice board's Town tab, once —
  a great show (the festival dressing for good, fireworks without pause), 30,000銭 + 150心付, the last step of
  Chapter 18; then the ending card, and free play.

## Windows
Island notice board by the quay → Hoshimi-jima window (Town · Wishes · Helpers · Workshop); a shop → its shelves and
till. Chapter goals: make 3 souvenirs (16), take 3,000銭 in the shops and grant 3 wishes (17), open the sea cave and
hold the grand festival (18).
