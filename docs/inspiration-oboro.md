# HIBI Market — Inspiration from Oboro no Ichi (and how we do better)

Oboro no Ichi (TheLaba, Steam Early Access, Nov 2026) is a cozy spirit-market builder that players love (very
positive reviews at launch, compared to Spirited Away). HIBI Market takes **inspiration** from its mood and its
working loop. It never copies it.

Sources: its Steam page (features: "A Market Between Memories", "Build and Grow Your Market", "A Simple Yet Deep
Gameplay Loop", "A Calm and Cozy Experience") and press coverage (lantern-lit market among bamboo, an "Open Market"
button that starts the night's trading, spirits of many shapes who sit at stall seats around a hotpot, stroll by
the water and leave their murmurs, a library of their stories, small boats and fishing on the water, an appeal
value that draws more spirits).

## 1. The non-copy rules (always)
- **Never copy** its art, models, textures, UI, icons, logo, fonts, screenshots, layouts, spirit designs, names,
  texts or music. Never trace or paint over its images; never feed its images to an AI tool.
- Do not reuse its distinctive names or framing: no "lost souls between memories", no "Library" of soul stories,
  no "Open Market" button wording.
- Our spirits are designed from Japanese folklore and our own concept art (kitsune, tanuki, kappa,
  zashiki-warashi, lantern spirits, moon rabbits, tsukumogami), in Hibi Town's style.
- When a reference image is used for mood (lighting, a feeling), it goes in `art_source/ref/mood/` with a note
  "mood only", and nothing in our assets is derived from it.
- If in doubt: describe the feeling in words, then design from Hibi Town and real Japanese places.

## 2. What we take as inspiration, and how HIBI Market improves it

| Inspiration (what players love) | HIBI Market's own version (better / different) |
| --- | --- |
| A lantern-lit Japanese spirit market at night | **Day and night markets**: humans by day, spirits by night, with the **ōmagatoki** transition as a staged daily moment (bell, lanterns lighting one by one, floating lanterns, boats from the mist) |
| Calm, no rush, wind sounds, slow drifting spirits | Same calm (no fail states, no countdown pressure, never closed); spirits float slowly; plus **adaptive music** that grows with the market and full seasonal soundscapes |
| Freely connect stalls, buildings and paths | Free decorating on a **grid** in a full **3D** world: zoom to one stall, **rotate to 4 corners** (free in decoration/photo mode), undo/redo, preview at night, saved views, **photo mode** |
| Production buildings supply the stalls | A whole second place: **the farm**, with fields, paddies, orchard, animals, workshops and gathering, linked by a shared storehouse; switching places is instant |
| Appeal draws more spirits | **Atmosphere (雰囲気)** per area: decorations, seating, lanterns, greenery and water views raise it; it changes **who** comes (rarer spirits, regulars) not just how many |
| Spirits sit at stall seats and eat together | **Seating and dining spots** (benches, tatami platforms, stools at noodle stalls, picnic mats on the beach): customers buy, sit, eat and chat; seats near food stalls raise spend and stay time; groups share a hotpot or a tray of dango |
| Murmurs from visitors, a collection of their stories | **No dialogue**, but **picture bubbles** (painted pictograms: a cup of tea, a heart, rain, a moon) show what they feel or want; **regulars (常連さん)** have small wordless story arcs told in illustrated cards in the **Regulars' book (常連さん帳)**, unlocked by serving them over time |
| Water paths, small boats, fishing scenes | The market **sits on the water**: river street, arched bridge, lakeside boardwalk, pier, beach, islet shrine; the ferry, lantern boats, a merchant boat for big orders; water decorations (`world.md`) |
| A simple yet deep loop | Same promise, deeper long-term: store upgrades to full automation, regulars, festivals, **seasons** with themes and rewards, **player trading** and the **market tour** to share layouts |
| Cozy illustrated look, cute spirits | Hibi Town's proven style: hand-painted gouache finish, warm plum shadows, outlines in a darker tone of each object's colour, painted chibi faces on 3D characters, Ghibli-like skies and water (`art-bible.md`) |
| Single-player | Single-player at heart, with optional social layers: trading board, market tour, gifts, neighbourhood goals |

## 3. Atmosphere goals (feel, not look)
Use these as targets when judging a scene. Each must be achieved with **our** art.
1. **The first lantern moment:** the switch from day to night must feel magical every time. Light comes on in a
   rhythm along the river, reflections bloom on the water, music turns, the first boat appears.
2. **Lived-in stalls:** steam from pots, food piled on counters (painted cards), cushions, noren moving in the wind,
   customers sitting and eating. A stall should look like someone's little world.
3. **Small stories everywhere:** a child chasing a dragonfly, a tanuki napping under a bridge, two spirits sharing
   dango on the pier, a cat stealing a fish. Ambient vignettes that reward zooming in.
4. **Water as the soul of the market:** almost every view has water; its colour tells the time of day.
5. **Comfort and function in balance:** a layout that looks lovely should also work well; the game rewards both
   (atmosphere + reachable, efficient stalls).

## 4. Working-feel goals (how it plays)
- **One click to act, nothing fiddly:** restock, collect, set price; drag to harvest at the farm.
- **Readable at a glance:** each stall shows its stock level and mood with small painted icons, never numbers
  floating everywhere.
- **The market runs itself more as it grows** (helpers, automatic stores), so players spend more time decorating,
  watching and planning: the cozy end state.
- **Clear goals without pressure:** regulars' wishes, the merchant boat, festival preparations and season goals.

## 5. Where Oboro no Ichi's lessons go in our docs
| Topic | Doc |
| --- | --- |
| Day/night crowds, regulars, seating, atmosphere | `gdd.md` |
| Waterfront market, boats, ferry, zones, ambient vignettes | `world.md` |
| Look of lanterns, water, stalls, spirits | `art-bible.md`, `asset-pipeline.md`, `lighting.md`, `vfx.md` |
| Picture bubbles, Regulars' book | `ui-localization.md`, `gdd.md` |
| Calm sound and adaptive music | `music-sound.md` |
