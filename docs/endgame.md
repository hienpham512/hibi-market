# Endgame: a proposal (polish-03 #40, D360)

> The owner (11 Dec 2026): "Endgame: when the farm and market are automated, the player needs more to do. Write
> docs/endgame.md as a proposal for the owner. Options: mountain depths, the island, sea trade routes, festivals,
> collection completion, rare spirit visitors." **A proposal for the owner to choose from: nothing here is built.**

## 1. The problem

By Town level ~15 the staff run the fields, animals and orchard (polish-03 #22), the stalls are stocked by helpers,
and orders fill themselves. The player still decorates and collects, but the daily loop has little left to decide.
An endgame should give **long goals that stay cozy**: no timers that punish, no grind walls, no real-money anything.

## 2. Options

| Option | What the player does | Why it fits | Size | Builds on |
| --- | --- | --- | --- | --- |
| **A. Mountain depths** | climb floors 2–5 (docs/mountain.md), each opened by building something (rope bridge, lantern, spring house, summit offering) | a clear "next place" with its own look, finds and animals; long goals by Town level | M per floor | the Woods' gathering, tools, rarity |
| **B. The island** | a second market by the sea, reached by boat once the port is built: its own customers (sea spirits by night), its own goods (salt, pearls, seaweed), shipments between the two markets | a big new place; uses the sea that is already drawn; doubles the market loop without repeating it | L | the market, ships, waters |
| **C. Sea trade routes** | send your boats on voyages (hours, real UTC) to named ports with crates of your goods; they come back with imports, rare seeds and stories; routes open as you fill them | a light "send and come back" loop on top of automation; makes surplus goods matter | S–M | ships (polish-02 #34), crates, imports |
| **D. Festivals** | seasonal festivals in the market (Tanabata, Obon lanterns, autumn moon, New Year): a week of special stalls, decorations to build together, a festival goal ladder with unique rewards | strong mood; gives every season a peak; decorations and customers already exist | M | seasons, decorations, rarity customers |
| **E. Collection completion** | finish the book's sections (polish-03 #37), each finished section a lasting reward (a title, a decoration, a garden statue of the section) and a master book reward | zero new systems; turns everything already in the game into goals | S | Books, rewards |
| **F. Rare spirit visitors** | legendary spirits that only come when the town meets their wish (a certain decoration set, a dish, a season, a festival); each brings a story chapter and a unique decoration | the game's heart (humans by day, spirits by night); story for long-term players | M | rarity, conditions, Customer Book, stories |

## 3. Recommendation

A first endgame in three steps, each shippable alone:

1. **E. Collection completion** (small): rewards for finished sections and a master reward; a "town treasures" shelf
   in the farmhouse showing them. Gives goals at once with no new systems.
2. **D. Festivals** (medium): four seasonal festivals, each a week long, with festival stalls, a shared decoration
   build and a goal ladder. Gives every season a peak and uses the decorations players already own.
3. **A. Mountain depths** then **F. Rare spirit visitors**: new places and story for the long run; the mountain's
   floor 4 visitor and floor 5 guardian tie into F.

**B. The island** is the biggest and best saved for an expansion once the above have shown what players enjoy.
**C. Sea trade routes** is a small add-on that can slot in any time.

## 4. Rules every option keeps

- Cozy: nothing lost, nothing punishing; timers are UTC (architecture rule 5) and only ever wait, never expire badly.
- Requests → validated results for every reward (rule 6); success sound and animation only after acceptance (rule 7).
- No gambling, no real-money currency, no gacha (rule 8): festival prizes are earned, never rolled for.
- Content as data (rule 2): a new festival, route, spirit or floor is a `.tres` file, not code.

## 5. Questions for the owner

1. Which first: collection rewards (E), festivals (D) or mountain floors (A)?
2. Should festivals be fixed to real calendar dates or to the in-game season?
3. The island: a second market to run, or a place to visit (no shop of your own)?
4. Should automation have a cost later on (staff wages) so the endgame keeps the player deciding, or stay free?
