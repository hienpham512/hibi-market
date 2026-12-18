# HIBI Market — The World: Farm and Market

HIBI Market takes place in two places the player moves between at any time: **the farm (ひびの畑)** in the
hills, where things are grown and made, and **the market (ひびの市)** on the water, where they are sold to humans
by day and spirits by night. This doc describes both places, how the player switches between them, what lives in
each, and how they change with time, weather and seasons.

Names marked *(working name)* are placeholders until the owner chooses.

Related docs: `gdd.md` (loop, stores, customers), `economy.md` (numbers), `art-bible.md` and `asset-pipeline.md`
(how it looks and is made), `lighting.md`, `vfx.md`, `music-sound.md`, `seasons.md`, `tech-architecture.md`.

---

## 1. The feeling

> A small valley where a firefly river runs down from terraced hills into a wide, calm lake. Up the slope, an old
> family farm with a thatched farmhouse, rice paddies and a creaking water wheel. Down by the water, a sleepy
> market along the river bank, a wooden pier, and a crescent of pale sand. By day, villagers and travellers wander
> the stalls. When the evening bell rings at ōmagatoki, lanterns float down the river, boats glide out of the
> lake's mist, and the spirits come to shop.

- Warm, gentle, nostalgic, slightly magical. Nothing is ever urgent, dangerous or sad.
- Everyday Japanese countryside made beautiful: wood, tile, paper, stone, water, rice, lanterns.
- The two places feel connected: the river that waters the farm flows down past the market into the lake; the
  farm can be glimpsed on the hillside from the market, and the lake shimmers below the farm.
- Same art, light and sound rules everywhere (art bible); each place has its own colour identity (section 9).

## 2. The two places at a glance

| | Farm (畑) | Market (市) |
| --- | --- | --- |
| Where | Terraced hillside above the valley | River bank, lakeside and beach below |
| The player | Grows, raises, gathers, makes | Stocks, prices, decorates, sells, trades |
| Who is there | The player's helpers, farm animals, a farm cat and dog | Human customers by day, spirits by night, regulars, helpers |
| Main surfaces | Fields, paddies, paths, grass, a stream | Stone embankment, wooden boardwalk, sand, water |
| Day mood | Golden, open, breezy | Bustling, bright, sparkling water |
| Night mood | Quiet, fireflies, frogs, farmhouse windows | The brightest place: lanterns on water, spirit crowds |
| Grows by | Buying land, clearing debris, building | Opening stores, bridges, piers, new waterfront zones |

## 3. Switching places

### 3.1 How
- **HUD switch:** a two-tab control in a top corner, drawn as two small wooden plaques: 畑 *Farm* and 市 *Market*.
  One click switches. Keyboard: `Tab` toggles; `F1` farm, `F2` market.
- **In the world:** a signpost at the farm's lower path ("To the market ↓") and at the market's upper road ("To the
  farm ↑"); clicking either also switches.
- **Transition:** about 0.8–1.2 s: a noren curtain sweeps across the screen with a soft wooden clack and a breath of
  wind, then the other place appears at the player's last camera view there. No loading screen. Reduce motion:
  a simple fade.

### 3.2 Both places keep living
- Everything runs on timestamps (tech-architecture), so crops grow, workshops make and stores sell whether the
  player looks at that place or not.
- **Automatic stores** keep making and selling at the market while the player is at the farm.
- **Manual stores** keep selling what is already on their shelves until they are empty.
- The game clock, weather and season are the same in both places.

### 3.3 Knowing what happens in the other place
- **Badges on the switch tab:** a small icon shows when something needs attention there (crops ready, a workshop
  finished, a store's shelf empty, a regular waiting, spirits arriving soon). Never more than one badge per tab
  (the most important), so it never nags.
- **Welcome-back card:** switching to the market after a while shows a small paper card: "While you were at the
  farm: 23 sales, 410 銭, 12 狐火, the tea house is out of matcha." One click to dismiss, or it fades.
- **Shared storehouse:** both places use the same storehouse (蔵) stock and the same wallet; there is no carrying or
  shipping between them. The storehouse building stands at the farm; a small market warehouse (問屋) at the market
  is its counter, so the player can check stock in either place.

### 3.4 Rules learned from Hibi Town
- Switching never interrupts an action already sent (the server answer applies wherever the player is).
- No lockouts: a place is never closed by time or weather; time only changes who comes and what sells.
- The switch remembers each place's camera view and the last open window.

---

## 4. The Farm (ひびの畑)

### 4.1 Layout
> Update (D74): the farm land now reaches down from the hills to a **river bend, the lake shore and a sea cove**, for
> fishing, traps, clam raking, lotus plots, seaweed lines, oyster rafts, salt pans and a fishing boat
> (`game-flow.md` sections 9–10).

A terraced hillside facing the lake, built in steps from the top (forest edge) down to the lower path toward
the market.

```
        [ woodlot · bamboo grove · rock outcrop ]        ← gathering edge (forest)
   [ orchard terrace ]   [ farmhouse · well · kura ]     ← top terrace: home
   [ upper fields ]  ~stream~  [ animal paddocks ]       ← middle terraces
   [ rice paddies (wet) ] ~ water wheel ~ [ workshops ]  ← lower terraces
        [ lower path · signpost "To the market ↓" ]
                   (the lake beyond)
```

- A **stream** comes down from the forest, turns a **water wheel (水車)**, feeds the **rice paddies** and leaves
  the farm toward the market river. It is decorative and also gives the paddies their water.
- **Terraces** are separated by low stone walls and grassy banks with steps; new terraces open as land is bought.
- Locked land shows **overgrown debris** (stumps, boulders, tall weeds, fallen bamboo) to clear before use
  (Hay Day-style); clearing gives small amounts of wood, stone or herbs.

### 4.2 What the farm takes from Hibi Town
Hibi Town's farm already proved these systems (its docs: farming.md, ranch.md, farm_trees.md, crafting.md,
farm_layout.md, decorations.md). HIBI Market keeps the system and changes the look and contents to fit a Japanese
farm without an avatar.

| Hibi Town | HIBI Market version |
| --- | --- |
| Field plots, bought one at a time at a rising price; locked plots refused by the server | Field plots on terraces + **rice paddy plots** (wet); land bought in terrace sections; debris clearing on new land |
| Hoe → seed → sickle with the avatar | No avatar: **tap or drag** tools over plots like Hay Day: drag seeds to plant, drag the sickle to harvest, drag the watering can in dry weather (optional) |
| 8 crops (wheat, carrot, corn, tomato, potato, pumpkin, strawberry, sunflower) | Japanese-first crop list (4.3), keeping some Hibi crops |
| Chicken coop, cow barn, pig pen, fish pond | Chicken coop, cow barn, **fish pond (ayu/trout)**, **bee hives**; pig pen dropped (less fitting); ducks optional later |
| Feed mill, bakery (queues, levels, upgrades) | **Workshops (工房)** with queues: sweets kitchen, tofu press, tea roaster, noodle bench, pickle shed, dairy, feed shed, juice press |
| Fruit trees and berry bushes on the farm (first fruit, then regrow; moved in build mode, timer kept) | **Orchard terrace**: persimmon (柿), yuzu, ume plum, nashi pear, mikan, apple; same timers and rules |
| Workbench (wood plank, stone tile, decorations) | **Carpenter's bench (大工台)**: planks, tiles, bamboo poles, rope, paper; decorations and building parts |
| Gathering spots elsewhere in town (wood, stone, flowers, herbs) | **Gathering edge** on the farm: woodlot, bamboo grove, rock outcrop, wild herbs, mushroom logs (shiitake), stream clay; respawn timers |
| Farmhouse with an interior | Thatched **farmhouse (古民家)** with an engawa veranda; inside (D260, D352): 20 × 12 m, nine rooms (kitchen doma, living room with the irori, tea room, study, entrance, bedroom, bathroom, guest room, storeroom) and the engawa; five open at first, the rest in three "Make it bigger" steps like Hibi Town's house; no text inside; a lights switch |
| Order board (orders from townsfolk) | Orders come from the **market** (regulars, merchant boat); the farm has none |
| Build mode on a shared grid (farm_layout.json), paddocks as movable footprints, reachability check | Same: farm layout grid shared with the server; paddocks move with their fences; every building front must stay reachable |
| Decorations (hundreds; scarecrow, well, wheelbarrow, hay bales, beehive, stone lantern, wind chimes...) | Japanese farm decorations (4.8) |
| Pets | A farm cat and a farm dog as ambient life (no customization, no care system in the MVP) |
| Fertilizer | Compost heap (makes fertilizer from scraps; speeds one crop) |

### 4.3 Crops
| Crop | Plot | Feeds | MVP |
| --- | --- | --- | --- |
| Rice (米) | paddy | mochi, dango, onigiri, sake lees (later) | yes |
| Daikon (大根) | field | pickles, oden, raw sale | yes |
| Soybeans (大豆) | field | tofu, aburaage, edamame, miso (later) | yes |
| Tea (茶) | perennial bush row | green tea, matcha, hojicha | yes |
| Azuki beans (小豆) | field | dango, sweet bean paste | yes |
| Buckwheat (蕎麦) | field | soba | yes |
| Wheat (小麦) | field | udon, feed | later |
| Sweet potato (さつまいも) | field | roasted sweet potato (autumn stall) | later |
| Carrot, tomato, pumpkin, strawberry, corn | field | juices, sweets, feed (from Hibi Town) | later |
| Shiso, ginger, wasabi (by the stream) | small beds | flavourings, premium dishes | later |

Crops grow in visible stages (sprout → young → ripe) as painted cards, sway in wind, and pop when harvested.

### 4.4 Animals
| Building | Animals | Eats | Gives | MVP |
| --- | --- | --- | --- | --- |
| Chicken coop (鶏小屋) | 3 → 6 chickens | feed or rice bran | eggs (tamagoyaki, castella, cakes) | later in M2 |
| Fish pond (生け簀) | ayu / trout | feed | fish (grilled fish stall, fishmonger) | later |
| Bee hives (巣箱) | bees | flowers nearby (decorations count!) | honey, beeswax (candles) | later |
| Cow barn (牛舎) | 2 → 4 cows | cow feed | milk (milk tea, soft serve, pudding) | later |

Animals wander in fenced paddocks, show a bubble with what they want or have ready, and react happily when fed.
They sleep at night (curled up, tiny "zzz" cards).

### 4.5 Workshops (工房)
| Workshop | Makes | MVP |
| --- | --- | --- |
| Sweets kitchen (甘味処の台所) | mochi, dango, warabimochi, sakura mochi (spring) | yes |
| Tea roaster (焙炉) | green tea, matcha, hojicha | yes |
| Tofu press (豆腐小屋) | tofu, aburaage | yes |
| Noodle bench (麺打ち台) | soba, udon | later |
| Pickle shed (漬物小屋) | takuan, umeboshi | later |
| Dairy (乳製品小屋) | butter, milk pudding | later |
| Feed shed (飼料小屋) | chicken feed, cow feed | later |
| Juice press | yuzu juice, mikan juice, persimmon drinks | later |

Workshops have queues (Hibi Town factories): visible working animation (steam, turning stones, simmering pots)
and a bouncing ready icon. Upgrading adds queue slots and speed, and changes the building's look (lv1 open shed →
lv2 walled workshop → lv3 tiled-roof workshop with a chimney and noren).

### 4.6 Storehouse (蔵)
- A white-walled kura with a dark tiled roof on the top terrace; holds everything harvested and made.
- **Capacity** rises with upgrades using building materials (planks, tiles, rope) gathered or crafted, like Hay
  Day's barn and silo; shown on the HUD as a small bar when it's nearly full.
- Items moved into the "trade shelf" of the storehouse become tradeable (server-owned, see tech-architecture).

### 4.7 Gathering edge
> Polish-01 (D292): gathering moved to the **Forest**, its own place reached from the farm (plaque 森, F3); the farm's
> edge spots are gone. The rest of this section is the older plan.
| Spot | Gives | Respawn |
| --- | --- | --- |
| Woodlot (雑木林) | wood | 10–20 min |
| Bamboo grove (竹林) | bamboo poles, bamboo shoots (spring) | 15–30 min |
| Rock outcrop | stone, smooth pebbles | 15–30 min |
| Wild herb patch | herbs, wildflowers | 10 min |
| Mushroom logs | shiitake | 30 min |
| Stream bank | river clay, (rare) river stones | 20 min |

Tap a spot to gather (a short helper animation plays); the server rolls the find (Hibi Town gathering rules).

### 4.8 Farm decorations
Scarecrow (案山子), well (井戸) and water pump, rain barrel, wheelbarrow, hay bales, rice drying racks (稲架),
stone lanterns, a small roadside jizō, a tiny shrine (祠) with a fox pair, bamboo fences and gates, persimmons
drying on strings (干し柿, autumn), wind chimes (風鈴), bird houses, a koi pond, flower beds (hydrangea, morning
glory, chrysanthemum), stepping stones, a bench under a tree, a tea table on the engawa, a sunflower patch (summer).
Flower decorations near bee hives make more honey; decorations raise the farm's charm (cosmetic score shown on the
market tour).

### 4.9 Farm life (ambient)
- Day: birdsong, butterflies, dragonflies over the paddies (summer), the water wheel turning, the cat napping on the
  engawa, the dog trotting along the paths, laundry moving in the wind.
- Helpers (tsukumogami) work visibly: a broom spirit sweeping, a straw-hat spirit watering, a lantern spirit lighting
  the paths at dusk.
- Night: fireflies over the stream, frogs in the paddies, warm farmhouse windows, the moon over the lake below.

---

## 5. The Market (ひびの市) — on the water

### 5.1 Setting
> Update (D75): the terrain below is fixed, but the **market is built by the player from scratch** on a grid: ground
> tiles, paths, piers, bridges, stalls, stores, restaurants, homes, services and decorations. The zones in 5.2 are
> where land and water allow building, not pre-placed buildings (`game-flow.md` section 11).

The market lies where the **firefly river** *(working name: 蛍川 Hotaru-gawa)* meets the **mirror lake**
*(working name: 鏡湖 Kagami-ko)*, beside a small crescent **beach** *(working name: 小春浜 Koharu-hama)*. Willow
trees lean over the stone embankment; the far side of the lake fades into soft mist and blue mountains. The
water is the market's identity: almost every view has water in it.

### 5.2 Zones (unlocked over time)
```
                 (hills · the farm on the slope)
   [1 Gate] → [2 River Street: stalls along the embankment] ⌒[3 Arched bridge]⌒ [far bank]
                         ↓ river flows
              [4 Lakeside Promenade: boardwalk, tea house on stilts]
                         |
              [5 Pier & boat landing] ——— (lake, mist, lantern boats at night)
                         |
              [6 Beach: summer stalls, bonfire spot]        [7 Islet shrine] (in the lake)
```

| # | Zone | Description | Unlocks |
| --- | --- | --- | --- |
| 1 | **Market gate (市の門)** | A wooden gate arch with a big sign board and hanging lanterns at the top of the river street; the road from the farm and the village arrives here | start |
| 2 | **River street (川通り)** | Stone-paved street along the embankment; stalls on the land side, a wooden railing, willows, stone steps down to the water on the river side | start (MVP) |
| 3 | **Arched bridge (太鼓橋)** | A red-lacquered arched bridge over the river; crossing it opens the **far bank** with more store plots | market level ~5 |
| 4 | **Lakeside promenade (湖畔の遊歩道)** | A wooden boardwalk along the lake shore; benches, lantern posts, a **tea house on stilts** over the water | ~level 8 |
| 5 | **Pier and boat landing (桟橋)** | A long wooden pier: the ferry stops here by day, **lantern boats bring spirits** at night, and the **merchant boat** arrives for big orders | ~level 10 |
| 6 | **Beach (浜辺)** | Pale sand, gentle waves, driftwood; **summer stalls** (kakigōri, yakisoba, ramune), a bonfire spot for festivals; quiet but lovely in other seasons | ~level 12 |
| 7 | **Islet shrine (中島の祠)** | A tiny island with a shrine and a single pine, reached by a stepping-stone causeway or a small boat; a **spirit-only night shop** opens here late in the game | late game |

Each new zone extends the camera bounds; the market grows **along the water**, never away from it.

### 5.3 Stores by the water
All stores from the GDD fit the river street. Water zones add their own:

| Store | Zone | Notes |
| --- | --- | --- |
| Fishmonger (魚屋) | river street / pier | sells fish from the farm's pond |
| Grilled-fish stall (焼き魚) | river street | skewered ayu over charcoal; smoke cards |
| Tea house on stilts (水上茶屋) | promenade | premium tea and sweets; a favourite of regulars |
| Lantern shop (提灯屋) | river street | needed for the floating-lantern festival (Obon) |
| Boat-rental hut (貸しボート) | pier | decoration/ambience; enables lake decorations later |
| Beach stalls (浜の屋台) | beach | summer menu; open all year, best in summer |
| Floating restaurant (屋形船) | pier, moored | late upgrade: a moored pleasure boat serving dishes at night |
| Spirit night shop (夜の祠市) | islet | spirit-only rare goods, late game |

### 5.4 How customers arrive
- **Day (humans):** villagers walk down from the gate; travellers arrive over the bridge; the **ferry** brings a
  group from across the lake every few in-game hours (a small bell, then a little crowd on the pier).
- **Ōmagatoki (spirits):** the temple bell across the lake rings; lanterns light up one by one along the river;
  **floating lanterns** drift down the river; **lantern boats** glide out of the lake's mist to the pier (or the
  river steps before the pier exists) and the spirits step ashore. Humans head home over the bridge.
- **Night:** spirits wander the stalls, some float above the water, a kappa peeks from the river, fox fire hovers
  over the boardwalk.
- **Dawn:** spirits leave by boat into the morning mist; the first fishermen push off; the market wakes.
- **Merchant boat (商い船):** big orders (Hay Day's truck/boat orders): a boat with a list of goods docks for a few
  hours; filling it pays well and sometimes gives rare items. Before the pier exists it ties up at the river steps.

### 5.5 Decorating by the water
- The market grid has **land cells**, **water cells** and **shore cells**.
- Ordinary decorations go on land; **pier pieces and boardwalk extensions** can be built onto shallow water cells,
  and some decorations may stand on them (benches, lanterns, planters, fishing nets).
- **Water decorations:** moored boats, floating lanterns (seasonal), lotus patches (lake corners), a wooden swing
  over the beach, beach umbrellas, a lifeguard-free watchtower for photos, fishing nets drying, a duck family.
- Rules: piers must connect to land; customer paths along the street and onto the pier must stay reachable; the
  river's middle stays clear (boats pass).

### 5.6 Market life (ambient)
- Day: market chatter, children skipping stones, a heron fishing on the steps, ducks in the shallows, koi under
  the bridge, kites (鳶) circling and calling, a fisherman's boat on the lake, cats lounging on the pier.
- Water: willow branches touching the water, light ripples, boats rocking gently, sparkles at noon.
- Night: lantern reflections on the river and lake, fireflies along the river in summer, the moon's path on the
  lake, fox fire, the soft murmur of spirit voices.
- **Seating and dining spots:** benches along the railing, tatami platforms (縁台) with red parasols by the tea
  stalls, stools at the noodle and grilled-fish stalls, picnic mats on the beach, a table on the pier. Customers
  buy, sit, eat and chat (picture bubbles); groups share a hotpot or a tray of dango; seats raise atmosphere.
- **Ambient vignettes** (reward zooming in): a child chasing a dragonfly, a tanuki napping under the bridge, two
  spirits sharing dango on the pier, a cat stealing a fish from the fishmonger, a kappa trading cucumbers, an old
  couple watching the sunset from a bench. Inspiration rules: `inspiration-oboro.md`.

---

## 6. Time of day in each place
| Period | Farm | Market |
| --- | --- | --- |
| Dawn | mist in the paddies, a rooster, dew sparkles | morning mist on the lake, spirits leave by boat, fishermen set out |
| Morning | fresh green-gold light, birds | stalls open, ferry arrives, bright water |
| Afternoon | lazy warmth, cicadas (summer) | busiest human crowd, sparkling water |
| Golden hour | long shadows across terraces | the lake turns gold, willows glow |
| Ōmagatoki | the lantern spirit lights the farm paths | the bell, lanterns light up, floating lanterns, boats from the mist |
| Night | fireflies, frogs, quiet | the brightest scene: lanterns on water, spirit crowds |

## 7. Weather in each place
| Weather | Farm | Market |
| --- | --- | --- |
| Rain | crops look fresh, puddles in paths, frogs louder | ripples on river and lake, umbrellas open, more customers at the umbrella shop and tea house |
| Storm (rare) | wind in the bamboo, heavy rain | bigger waves on the beach, boats tied tight; fewer customers but **never closed** |
| Fog | low mist over the terraces | thick lake fog; spirits may appear by day (rare event) |
| Snow | snow on thatched roofs and fields (winter crops only) | snow on the bridge and boats, steam from stalls, ice edges in coves |
| Full moon | silver light on paddies | the moon's road on the lake; rare spirits (moon rabbits) |

## 8. Seasons in each place
| Season | Farm | Market |
| --- | --- | --- |
| Spring | rice planting, bamboo shoots, plum then cherry blossoms on the orchard terrace | sakura along the river, petals drifting on the water, hanami picnics on the bank |
| Summer | green paddies, sunflowers, cicadas, morning glories | the beach is busiest, kakigōri stalls, fireflies on the river, **fireworks over the lake** |
| Autumn | golden rice harvest, persimmons drying, red maples | maple reflections in the lake, **tsukimi**: the full moon over the water, **Obon floating lanterns** |
| Winter | snow, winter vegetables, warm farmhouse | steam from stalls, oden and amazake, mist, **first sunrise of the year from the beach** |

Seasonal events (seasons.md) dress both places: the festival lives mostly at the market; the farm grows its crops
and shows small decorations.

## 9. Colour and light identity per place
Following Hibi Town's per-area lighting (each area has its own night, dawn and sunset colours and lamp strength):

| | Farm | Market |
| --- | --- | --- |
| Day palette | warm greens, straw gold, thatch brown, white kura walls | water teals and blues, vermilion bridge, dark wood, pale sand |
| Sunset | deep gold across the terraces | gold and rose reflected on the lake |
| Night | soft moonlit blue, few warm windows, fireflies | the brightest night: warm lantern orange on deep indigo water |
| Lamp glow strength | low (×1.2) | high (×2.0) |

Night stays at least half as bright as day in both places (readability rule).

## 10. Sound identity per place
| | Farm | Market |
| --- | --- | --- |
| Music (day) | the farm theme: flute and koto over a gentle walking rhythm | the market theme: shamisen and strings, a little busier |
| Music (night) | a soft lullaby variation | the spirit-market night theme: koto, shakuhachi, celesta |
| Ambient (day) | birds, wind in rice and bamboo, the water wheel, cicadas in summer | river babble, lapping lake water, gentle beach waves, kites calling, market chatter, boat creaks |
| Ambient (night) | frogs, crickets, the stream | lanterns fizzing, soft spirit whispers, water against the pier, the distant bell |

The switch transition crossfades music and ambience (1.5 s, music-sound.md).

## 11. Camera in each place
- Same camera system (art bible): zoom, pan, 4-corner rotation, saved views.
- **Farm:** roughly square bounds over the terraces; the default view looks slightly downhill toward the lake.
- **Market:** long bounds following the water; the default view looks along the river street with the water on one
  side; panning follows the shore. New zones extend the bounds.
- Saved views and the last view are kept per place.

## 12. Progression across both places
| Market level | Farm | Market |
| --- | --- | --- |
| 1 | 6 field plots, 2 paddies, sweets kitchen | gate, river street, vegetable and sweets stalls |
| 2–4 | more land, tea roaster, tofu press, gathering edge | tea house, tofu shop, regulars begin |
| 5–7 | chicken coop, orchard terrace, storehouse upgrades | arched bridge and far bank, umbrella and charm shops |
| 8–10 | fish pond, noodle bench, bee hives | lakeside promenade, tea house on stilts, pier, merchant boat, fishmonger |
| 11–14 | cow barn, dairy, juice press | beach and summer stalls, lantern shop, boat hut |
| 15+ | farmhouse interior (later) | floating restaurant, islet shrine and spirit night shop |

Exact unlock levels live in `economy.md`/data and will be tuned.

## 13. MVP scope (Milestone 2)
- **Farm:** one terrace set with 6 fields + 2 paddies, the stream and water wheel (decorative), sweets kitchen,
  tea roaster, tofu press, storehouse (no capacity upgrades yet), a few debris spots, farm cat (ambient).
- **Market:** gate and river street with the embankment and water, 3 stores (vegetable, sweets, tea), spirits
  arriving by floating lanterns and river steps at ōmagatoki.
- **Switching:** HUD plaques, Tab/F1/F2, noren transition, badges, welcome-back card, shared storehouse.
- Not in the MVP: bridge and far bank, promenade, pier, beach, islet, animals, orchard, merchant boat, ferry.
- The **look-dev scene** (Milestone 1) adds one stretch of river embankment and water so the market's water style
  is proven early (asset-pipeline section 20).

## 14. Technical notes
- Two scenes: `src/world/farm/farm.tscn` and `src/world/market/market.tscn`, both under the main scene.
- **Both stay loaded** for instant switching; the hidden one is not drawn and its visual processing is paused
  (animations, particles, ambient life). Game systems (production, economy, customers) live outside the scenes and
  never pause.
- **Background customers:** while the market is hidden, sales are computed by the same customer and demand rules
  in a lightweight form (no walking characters), so results match what the player would have seen.
- **Layout grids per place:** `farm_layout` and `market_layout` (shared with the server for validation, Hibi
  Town's farm_layout model), with cell types land, path, field, paddy, water, shore, pier and kept-clear.
- **Customer paths** rebuild after a layout change; boats and lantern boats follow fixed water paths.
- The switch, badges and welcome-back card are UI (`src/ui/`); the place manager lives in the main scene, not in
  an autoload.
- Save: one layout per place; the camera's last and saved views per place.

## Polish-02 changes to the places (D327, D333, D336, D337)
- Market: the ring canal winds, wider, with ragged banks dressed with pebbles, stones, reeds and grass (RiverBanks);
  the stone quay with its railing only by the river street's steps; the port with its quay and jetties at the sea.
  Sea life only in the sea (kelp, eelgrass, sea bream, horse mackerel, wakame racks on the beach); koi, lotus and
  ducks only in fresh water. Standing pieces on a 1 m half-cell grid (footprints hug their models).
- Forest: twice as wide (120 × 92 m), 62 spots by group; finds by tool and rarity, regrowing on UTC timers.

## Polish-03 changes to the market (D353–D356)

- **×3 the land (D356):** seven more plots round the old town, to rent by the day or buy like the others: West fields,
  West wood, South-west shore, North ridge, North-east terraces, East terraces, East meadows (31,500 m² of plots, was
  10,350). The terrain is flat under them; the hills that stood there moved outward. The grid reaches past cell (0, 0)
  (`MarketGrid.MIN` = (−20, −20), 116 × 92 cells; world x −104…128, z −140…44); older saves keep their cells. The new
  land is open meadow for now (no scenery on it yet).
- **The way in (D354):** no lantern string over the road and the bridge; lantern posts along the way from outside the
  town to the gate (GateLamps), a pair just outside it.
- **The land office (D355):** a real building by the main street near the gate (town_land_office: a counter, shelves of
  rolled maps, the painted land map on a board out front, the land sign, survey stakes); the map window redone as a
  painted map in a lacquered frame.
- **No rare-customer notification (D353):** the player finds rare customers in the crowd themselves.

## Polish-03: the World Map and the Mountain (D358, D359)

- **World Map:** the Map button on the place bar (or M) opens a painted map of the land: Farm, Market, Woods, Mountain
  (opens at Town level 4) and the Island (later). Choose a place, then Travel.
- **The Mountain** rises behind the woods, floor by floor (docs/mountain.md); its first floor, the Foothills, is open:
  rocks, ore veins, herbs, berries and chestnuts, and shy serows calmed with goat feed.

## Polish-04 (D361–D375)
- **The market is about twice its original land** (D370): the old town and five plots in the lake's valley (west
  fields, west wood, south-west shore; east terraces, east meadows). The northern ridge is mountains again. Land is
  only bought (no renting); clicking land not bought yet opens a small card with Open land office.
- **The temple** stands on the north bridge's middle line; no willows by the guard post.
- **A luxury ship** (a lord's gozabune, ~40 m) is always at anchor off the port, a landmark apart from the trade ships.
- **The guard post** is a Lost & Found desk (each thing found with its own Return).
- **The woods**: a forest store by the way in sells the clearing and gathering tools; every tree, stone and plant
  there can be cleared with its tool. Wild animals by rarity: squirrel, hare, tanuki, red fox, sika deer; on the
  mountain: wild piglet, snow monkey, serow, snowshoe hare. They wander, graze and sleep round their spots; insects
  sit on the old trees.
- **The farm**: plots start as bare soil (till first); 15 open, 50 to a group. Every pen has live animals and its own
  fence.
- **The World Map** is a living 3D miniature of the land; the place switch is gone (the Map button, bottom left).

## Market events in the world (D1117–D1139)
Guard posts (the bansho and built ones) each secure a 16 m circle (blue rings in build mode); shrines (6 m) and the
temple (11 m) are circles no giant enters (gold rings); stone lanterns (4 m) and braziers (6 m) slow giants; the
shimenawa gate blocks its path (3.5 m). Giants come in from the market's far streets; Umibōzu rises from the ground
by the water and goes to a fish stall; Bakekujira floats 6 m up. Smashed buildings lean, with planks round them and a
red sign over them until repaired.
