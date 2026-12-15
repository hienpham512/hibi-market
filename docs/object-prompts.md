# HIBI Market — Object Prompt Guide (Tripo for buildings, props, nature and decorations)

How to generate world objects with Tripo (or a similar image/text-to-3D tool) so they look like HIBI Market, and how
they become game-ready. Characters have their own guide: `npc-prompts.md`. Rules come from `art-bible.md`,
`asset-pipeline.md` (Part B) and `world.md` (what exists where). Never use Oboro no Ichi images or names in prompts
(`inspiration-oboro.md`).

## 0. Start here: the first test (three objects)
Approve the style before generating many objects. Generate these three first (prompts in section 6):
1. `store_sweets_lv2` (a market stall, the most common building type)
2. `decor_stone_lantern` (a small decoration)
3. `tree_keyaki` (nature)

Then ask Claude Code to process them (section 5) and put them in the look-dev scene next to the current stall.
If they match the Hibi Town look, continue with the lists; if not, adjust the style blocks first.

## 1. When to use Tripo, and when not
| Object | Tripo? | Why |
| --- | --- | --- |
| Buildings, stalls, stores, workshops (all levels) | **Yes**, then cleanup | Gives appealing overall shapes fast; Claude Code straightens, reduces and repaints |
| Statues, pottery, boats, food, seasonal items, decorations | **Yes** | Organic or detailed shapes that scripts do badly |
| Trees and bushes | **Yes for trunk and shape** | Crowns are often replaced by painted leaf cards (asset-pipeline 15) |
| Modular pieces that must snap on the grid (pier planks, boardwalk, fences in long runs, paths, walls) | **No**: scripted kit | Exact sizes and seamless joins |
| Crops, flowers, grass, piles of goods, noren, banners, signs with text | **No**: painted cards | Flat painted art reads better and is cheap |
| Water, terrain, sky | **No**: shaders | asset-pipeline 17 |

Signs and banners are generated **blank**; text and kanji are painted later in the texture (translatable).

## 2. The style blocks
Each prompt in section 6 already includes one of these four blocks:

| Block | For | Core words |
| --- | --- | --- |
| **Buildings** | buildings, stalls, stores, landmarks | chunky, slightly oversized, bevelled boxes, thick posts, deep eaves, leaning post, sagging roof, painted detail |
| **Props** | decorations, statues, food, goods, seasonal | chunky, rounded and bevelled, hand-made, painted detail |
| **Nature** | trees, bushes, rocks, lotus | big soft foliage clumps (not spheres), organic, layered greens |
| **Water** | boats, pier pieces, nets | lakeside and river market, hand-made wood, no water in the model |

All blocks ask for: soft flat hand-painted colours, the warm palette (cream, warm wood brown, indigo, vermilion,
moss green, straw yellow), a single object, plain background, no ground, even flat lighting, no text, low-poly.

## 3. Polycount
Generate a little above the final budget; Claude Code reduces cleanly.

| Object type | In Tripo | Final in game (asset-pipeline 18) |
| --- | --- | --- |
| Small prop, food, goods | 2,000 | 100–800 |
| Decoration, statue, seasonal | 2,000–4,000 | 300–2,000 |
| Stall lv1 (cart) / lv2 | 8,000 / 10,000 | 1,500–5,000 |
| Store lv3 / lv4, workshop | 15,000 / 20,000 | 4,000–12,000 |
| Farmhouse, barn | 25,000 | 8,000–15,000 |
| Landmark (gate, bridge, tea house on stilts, shrine) | 25,000 | 8,000–20,000 |
| Boat (small / yakatabune) | 8,000 / 15,000 | 500–6,000 |
| Tree (trunk and shape) | 6,000 | 1,000–2,000 + leaf cards |

If Tripo's low-poly mode gives **quads**, halve the number (5,000 quads ≈ 10,000 triangles). Never ultra-detail.

## 4. Settings, picking and export
- **Mode:** text-to-3D with the prompts below; for hero pieces, image-to-3D from a concept sketch is better.
- **Mesh:** low-poly / smart mesh, polycount from section 3; texture on; PBR off if offered.
- **Versions:** 3–4 per object; keep the cleanest silhouette, not the most detail.
- **Pick checklist:**
  - [ ] Chunky, cozy proportions; thick posts and deep roofs; reads clearly as one object.
  - [ ] No ground plate, no extra objects, no people.
  - [ ] Japanese countryside feel; no modern items, no concrete or metal shine.
  - [ ] Signs and banners blank (generated letters will be removed anyway).
  - [ ] All sides finished (the player can rotate the camera).
- **Export:** GLB, saved as `art_source/env/<id>/raw/<id>_raw.glb` (id from section 6).
- **Record** the tool, date and generation id in `LICENSES.md` (Steam AI disclosure; check the plan's terms).

## 5. After generation (Claude Code)
1. Scale to world size (meters; a stall about 2.5 m wide, doors about 1.6× a customer's height), base at the
   origin, front facing −Y, apply transforms.
2. Clean: remove floating bits and ground pieces, merge, fix normals; **straighten** what must be straight enough to
   sit on the grid (floor, footprint edges) while keeping the hand-made lean in roofs and posts.
3. **Remove generated text** and fine noise; flatten tiny details into the texture.
4. **Reduce to budget** (section 3), keeping the silhouette; separate moving parts (noren, lanterns, wheels, water
   wheel, doors) as their own meshes for animation.
5. **Repaint** the texture: palette fills, painted strokes (wood grain, tiles, cloth), no baked light; paint blank
   signs ready for translated text.
6. Apply the toon material (no outline, D56); set shadows (small parts no shadow, D20).
7. Set **footprint, front cell** (where customers stand) and collision; snap to the 1 m grid.
8. Upgrade levels: check that lv1→lv4 share the same footprint and front cell (or a planned bigger footprint).
9. Export to `assets/models/env/<id>.glb`, import, run the environment review checklist (asset-pipeline 19),
   screenshots from the default camera, 4 corners, closest zoom, day and night.

## 6. Ready-to-use prompts (each under 1,000 characters)

Every prompt is complete (style included) and checked to stay under Tripo's 1,000-character limit.
Negative prompt for every object (if the tool has the field):

```
realistic, photorealistic, PBR, glossy, shiny metal, plastic, tiny details, thin wires, readable text, kanji, letters, logos, people, characters, modern items, cars, neon, concrete, spheres for leaves, broken, ruined, dark, scary, ground plane, terrain, multiple objects
```

### A. Farm buildings
At the farm (world.md section 4). Hero pieces get the owner's review.
Polycount in Tripo: **15,000 (farmhouse, barn: 25,000)**.

**farm_farmhouse** (776 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: an old Japanese farmhouse (kominka) with a thick steep thatched roof, dark wooden walls, white plaster panels, a wide wooden engawa veranda along the front, paper sliding doors, a small chimney vent in the roof ridge, hanging dried persimmons at one corner.
```

**farm_kura_storehouse** (725 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a Japanese kura storehouse, thick white plaster walls, dark tiled gabled roof with heavy ends, a black base band, one heavy wooden door with iron studs painted on, a small high window with a wooden shutter.
```

**farm_chicken_coop** (664 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a small wooden chicken coop with a straw roof, a little ramp to a round door, nesting boxes at the side with straw, a small fenced run of bamboo.
```

**farm_cow_barn** (664 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a small rustic cow barn, dark wood planks, a tiled roof with a deep overhang, a wide open door with a hay rack, a wooden feeding trough in front.
```

**farm_bee_hives** (492 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a set of three traditional Japanese wooden box bee hives (stacked square boxes) on a low stand under a tiny shingle roof, flowers painted at the base.
```

**farm_water_wheel** (647 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a wooden water wheel (suisha) attached to a small mill hut, chunky paddles, a short wooden water channel (no water), mossy wood.
```

**farm_well** (464 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a traditional Japanese well with a round stone rim, a small wooden roof on two posts, a pulley, a wooden bucket on a rope.
```

**farm_compost_heap** (469 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a compost heap inside a low bamboo-and-wood frame, with leaves, straw and vegetable scraps, a small wooden scoop leaning on it.
```

**farm_carpenter_bench** (481 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a sturdy carpenter's workbench with wooden planks stacked beside it, a hand plane and a saw lying on top, wood shavings, a small tool rack.
```

**farm_fish_pond_frame** (666 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: the wooden edge of a small square fish pond (no water inside), stone corners, a little wooden walkway on one side, a fishing net hanging on a post.
```

**farm_signpost** (453 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a wooden signpost with two blank arrow boards pointing different ways, a small straw rope tied around the post.
```

### B. Farm workshops (levels)
Upgrades change the look: lv1 open shed, lv2 walled workshop, lv3 tiled-roof workshop with chimney and noren.
Polycount in Tripo: **15,000**.

**ws_sweets_kitchen_lv1** (694 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 1 sweets kitchen: an open wooden shed with a straw roof, a stone mortar with a wooden mallet for pounding mochi, a small charcoal stove with a pot, trays of white mochi.
```

**ws_sweets_kitchen_lv2** (715 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 2 sweets kitchen: a small wooden workshop with plank walls and a shingle roof, an open front with a counter, a mochi mortar and mallet, steam baskets, a pink and white noren curtain (blank).
```

**ws_sweets_kitchen_lv3** (731 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 3 sweets kitchen: a cozy tiled-roof workshop with white walls and dark wood beams, a chimney with soft steam, a big mochi mortar inside the open front, shelves of sweets trays, a pink noren curtain (blank).
```

**ws_tea_roaster_lv1** (671 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 1 tea roaster: an open shed with a straw roof, a big shallow iron roasting pan on a clay stove, baskets of green tea leaves, a bamboo drying tray.
```

**ws_tea_roaster_lv2** (675 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 2 tea roaster: a small wooden workshop with a shingle roof, a clay roasting stove, bamboo drying racks with tea leaves, a green noren curtain (blank).
```

**ws_tea_roaster_lv3** (682 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 3 tea roaster: a tiled-roof workshop with white walls, a chimney, a stone tea mill for matcha, drying racks, jars of tea, a deep green noren curtain (blank).
```

**ws_tofu_press_lv1** (662 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 1 tofu press: an open shed with a straw roof, a wooden barrel of soy milk, a wooden tofu press box with a weight stone, buckets of water.
```

**ws_tofu_press_lv2** (679 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 2 tofu shop workshop: a small wooden building with a shingle roof, a large cooking pot, wooden tofu moulds, a water trough, a white noren curtain (blank).
```

**ws_tofu_press_lv3** (679 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 3 tofu workshop: tiled roof, white walls, a chimney with steam, big pots, stacks of wooden tofu moulds, a stone water basin, a navy noren curtain (blank).
```

**ws_noodle_bench** (685 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a noodle-making workshop: an open-front wooden hut with a big wooden kneading board, a long noodle knife, a rolling pin, flour sacks, bundles of soba drying on poles.
```

**ws_pickle_shed** (670 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a pickle shed: a small dark wooden shed with large wooden pickle barrels with heavy stones on the lids, daikon radishes hanging to dry under the eaves.
```

**ws_dairy** (643 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a small dairy hut: white plaster and wood, wooden milk churns, a butter churn, a cool stone shelf with jars of milk pudding.
```

**ws_feed_shed** (634 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a rustic feed shed: open plank walls, sacks of grain, a hand-turned grain mill, a wooden scoop, straw on the floor.
```

**ws_juice_press** (644 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a juice press stand: a wooden screw press, baskets of yuzu and mikan, glass bottles with cork stoppers, a small shingle roof.
```

### C. Market stores (levels)
The MVP stores in 4 levels (lv1 cart, lv2 stall, lv3 shop, lv4 two-storey shop); other stores as lv2.
Polycount in Tripo: **lv1 8,000 · lv2 10,000 · lv3 15,000 · lv4 20,000**.

**store_vegetable_lv1** (663 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 1 vegetable seller: a small wooden hand cart with two big wheels, baskets of daikon, cabbages and carrots, a cloth canopy on bamboo poles.
```

**store_vegetable_lv2** (681 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 2 vegetable stall (yaoya): a wooden market stall with a slanted shingle roof, tiered wooden shelves of vegetable baskets, a blank sign board, a green noren.
```

**store_vegetable_lv3** (709 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 3 vegetable shop: a small one-storey wooden shop with a tiled roof, an open front with stepped displays of vegetables in baskets and crates, a blank hanging sign board, paper lanterns.
```

**store_vegetable_lv4** (728 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 4 vegetable shop: a two-storey wooden machiya shop, tiled roofs on both floors, an open ground-floor front with abundant vegetable displays, wooden lattice on the upper floor, lanterns and a green noren.
```

**store_sweets_lv1** (651 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 1 sweets seller: a small wooden cart with a red parasol, a tray of colourful dango skewers and mochi, a little charcoal grill.
```

**store_sweets_lv2** (692 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 2 sweets stall (kanmidokoro): a wooden stall with a shingle roof, a glass-like display case with pastel sweets, a red bench with a red parasol beside it, a pink noren.
```

**store_sweets_lv3** (685 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 3 sweets shop: a cozy one-storey shop with a tiled roof, an open counter with trays of dango and mochi, a red-felt bench in front, paper lanterns, a pink noren.
```

**store_sweets_lv4** (701 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 4 sweets house: a two-storey wooden sweets shop, tiled roofs, an open ground floor with display counters, an upper balcony with red lanterns, a red parasol and benches outside.
```

**store_tea_lv1** (652 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 1 tea seller: a small wooden stand with a straw roof, a kettle on a charcoal brazier, tea cups on a tray, a small wooden stool.
```

**store_tea_lv2** (675 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 2 tea stall (chaya): a wooden stall with a shingle roof, a tatami bench (shogi) with a red cloth, a red parasol, a kettle on a brazier, a green noren.
```

**store_tea_lv3** (699 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 3 tea house: a small elegant wooden tea house with a tiled roof, sliding paper doors partly open, a wide bench outside with red cloth, hanging lanterns, a small garden stone.
```

**store_tea_lv4** (689 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: level 4 tea house: a two-storey wooden tea house, tiled roofs, a balcony with a railing, sliding paper doors, lanterns along the eaves, red benches and parasols in front.
```

**store_tofu_lv2** (651 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a tofu shop stall: wooden stall with a shingle roof, a water tank with white tofu blocks, wooden trays of fried tofu, a white noren.
```

**store_umbrella_lv2** (670 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: an umbrella shop stall: wooden stall with a shingle roof, open oiled-paper umbrellas (wagasa) in red, indigo and yellow displayed on top and around it.
```

**store_charm_lv2** (677 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a charm shop stall (omamori): small wooden stall with a vermilion roof edge, rows of small colourful charm bags hanging, wooden ema plaques (blank) on a rack.
```

**store_noodle_lv2** (669 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a noodle stall (yatai): a wooden street stall with a small roof, a big steaming pot, bowls stacked, a red lantern, three wooden stools at the counter.
```

**store_lantern_lv2** (657 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a lantern shop stall: wooden stall hung with many round paper lanterns in red, white and yellow, a lantern frame half-made on the counter.
```

**store_fishmonger_lv2** (661 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a fishmonger stall: wooden stall with a shingle roof, a slanted display of fish on crushed ice in wooden trays, a big barrel, an indigo noren.
```

**store_grilled_fish_lv2** (650 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a grilled fish stall: a small wooden stall with a long charcoal grill, fish on bamboo skewers standing in the ashes, a red lantern.
```

**store_beach_stall_lv2** (666 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a summer beach stall (umi no ie): a light wooden stall with a reed screen roof, a shaved-ice machine, syrup bottles, a blue and white flag (blank).
```

**store_warehouse_tonya** (672 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a small market warehouse (tonya): white plaster walls, dark wooden beams, a tiled roof, big sliding wooden doors, stacked crates and rice bales in front.
```

### D. Market landmarks
Hero pieces players see constantly; owner review required.
Polycount in Tripo: **25,000**.

**hero_market_gate** (695 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a wooden market gate arch over a street: two thick dark wooden posts, a tiled roof beam on top, a large blank wooden sign board, round red paper lanterns hanging from the beam.
```

**hero_arched_bridge** (657 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a red-lacquered arched taiko bridge, high curved wooden deck, red railings with gold-painted caps, stone footings at both ends (no water).
```

**hero_tea_house_stilts** (683 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a tea house built on wooden stilts over water (no water shown): a small wooden house with a tiled roof, a deck with a railing on three sides, paper doors, lanterns.
```

**hero_islet_shrine** (675 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a tiny shrine on a small rocky islet: a small wooden hokora with a vermilion roof, a small red torii in front, a single gnarled pine beside it, mossy rocks.
```

**hero_festival_yagura** (685 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a festival yagura tower: a two-level wooden scaffold tower with a small roof, red and white striped cloth around the platform, strings of lanterns, a big drum on top.
```

### E. Water and boats
For the river, lake, pier and beach (world.md section 5).
Polycount in Tripo: **boats 8,000 (yakatabune 15,000) · small items 2,000**.

**boat_rowboat** (451 chars)
```
Stylized 3D game asset for a cozy Japanese lakeside and river market game, chunky, simple bevelled shapes, slightly uneven hand-made wood, detail painted not modelled, soft flat hand-painted colours, warm wood, indigo, vermilion and cream. Single object, centred, three-quarter view, plain background, no water, no ground, even flat lighting, no text, low-poly. Object: a small wooden rowboat with two oars resting inside, a coil of rope, a straw mat.
```

**boat_lantern_boat** (505 chars)
```
Stylized 3D game asset for a cozy Japanese lakeside and river market game, chunky, simple bevelled shapes, slightly uneven hand-made wood, detail painted not modelled, soft flat hand-painted colours, warm wood, indigo, vermilion and cream. Single object, centred, three-quarter view, plain background, no water, no ground, even flat lighting, no text, low-poly. Object: a small wooden spirit boat with a curved prow, a round paper lantern on a pole at the front, a little roof of woven reeds, gentle glow.
```

**boat_ferry** (497 chars)
```
Stylized 3D game asset for a cozy Japanese lakeside and river market game, chunky, simple bevelled shapes, slightly uneven hand-made wood, detail painted not modelled, soft flat hand-painted colours, warm wood, indigo, vermilion and cream. Single object, centred, three-quarter view, plain background, no water, no ground, even flat lighting, no text, low-poly. Object: a small wooden passenger ferry boat with a reed roof over benches, a long steering oar at the back, a rope coiled at the front.
```

**boat_merchant** (499 chars)
```
Stylized 3D game asset for a cozy Japanese lakeside and river market game, chunky, simple bevelled shapes, slightly uneven hand-made wood, detail painted not modelled, soft flat hand-painted colours, warm wood, indigo, vermilion and cream. Single object, centred, three-quarter view, plain background, no water, no ground, even flat lighting, no text, low-poly. Object: a merchant cargo boat: a wide wooden boat stacked with crates, rice bales and barrels, a small cloth sail rolled up, a long pole.
```

**boat_yakatabune** (512 chars)
```
Stylized 3D game asset for a cozy Japanese lakeside and river market game, chunky, simple bevelled shapes, slightly uneven hand-made wood, detail painted not modelled, soft flat hand-painted colours, warm wood, indigo, vermilion and cream. Single object, centred, three-quarter view, plain background, no water, no ground, even flat lighting, no text, low-poly. Object: a yakatabune pleasure boat: a long wooden boat with a small house on deck, a tiled-look roof, paper windows, red lanterns along the roof edge.
```

**water_floating_lantern** (445 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a floating paper lantern (toro nagashi): a small square paper lantern on a wooden base, soft warm glow.
```

**water_lotus_patch** (406 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a cluster of lotus leaves and two pink lotus flowers, flat round leaves at different sizes (no water).
```

**water_mooring_post** (448 chars)
```
Stylized 3D game asset for a cozy Japanese lakeside and river market game, chunky, simple bevelled shapes, slightly uneven hand-made wood, detail painted not modelled, soft flat hand-painted colours, warm wood, indigo, vermilion and cream. Single object, centred, three-quarter view, plain background, no water, no ground, even flat lighting, no text, low-poly. Object: a thick wooden mooring post with rope wrapped around it, a small lantern hook.
```

**water_net_rack** (467 chars)
```
Stylized 3D game asset for a cozy Japanese lakeside and river market game, chunky, simple bevelled shapes, slightly uneven hand-made wood, detail painted not modelled, soft flat hand-painted colours, warm wood, indigo, vermilion and cream. Single object, centred, three-quarter view, plain background, no water, no ground, even flat lighting, no text, low-poly. Object: a wooden rack with fishing nets hanging to dry, glass floats painted green, a small basket below.
```

**pier_end_platform** (509 chars)
```
Stylized 3D game asset for a cozy Japanese lakeside and river market game, chunky, simple bevelled shapes, slightly uneven hand-made wood, detail painted not modelled, soft flat hand-painted colours, warm wood, indigo, vermilion and cream. Single object, centred, three-quarter view, plain background, no water, no ground, even flat lighting, no text, low-poly. Object: the end platform of a wooden pier: a square deck of planks on thick posts, a railing on two sides, a lantern post, a bell on a small frame.
```

### F. Nature
Generate the trunk and overall shape; Claude Code replaces crowns with painted leaf cards where needed (asset-pipeline 15).
Polycount in Tripo: **6,000 (trunk and shape only)**.

**tree_keyaki** (441 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a Japanese zelkova (keyaki) tree with a broad vase-shaped crown made of big soft leaf clumps, a sturdy trunk with a few visible branches.
```

**tree_sakura** (429 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a cherry blossom tree with a wide spreading crown of soft pink blossom clumps, a dark curved trunk, a few petals at the base.
```

**tree_maple** (389 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a Japanese maple tree with layered red and orange leaf clumps, a slim graceful trunk.
```

**tree_willow** (412 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a weeping willow with long drooping clumps of soft green leaves hanging down like curtains, a leaning trunk.
```

**tree_pine** (404 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a Japanese black pine with flat cloud-shaped clumps of needles on twisting branches, a rugged trunk.
```

**tree_persimmon** (401 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a persimmon (kaki) tree with a round crown of leaf clumps and bright orange fruits, a dark trunk.
```

**tree_yuzu** (397 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a small yuzu citrus tree with glossy dark green leaf clumps and yellow fruits, a short trunk.
```

**bamboo_clump** (410 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a clump of tall green bamboo stalks with joints, leaf clusters at the top, a few young shoots at the base.
```

**tea_bush_row** (384 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a row of rounded tea bushes trimmed into a long smooth hedge shape, dense green.
```

**hydrangea_bush** (381 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a hydrangea bush with big round blue and purple flower clusters among leaves.
```

**rock_cluster** (392 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a cluster of three mossy grey rocks of different sizes, rounded and chunky, moss on top.
```

**mossy_stones** (372 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a few flat mossy stepping stones and small pebbles, soft green moss.
```

### G. Decorations (farm and market)
Placeable decorations; footprint and front cell set after import (asset-pipeline 18).
Polycount in Tripo: **2,000–4,000**.

**decor_scarecrow** (447 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a Japanese scarecrow (kakashi) with a straw hat, a patched indigo jacket on a wooden cross, a straw body.
```

**decor_rice_drying_rack** (441 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a rice drying rack (hasa): wooden poles with bundles of golden rice hanging over a horizontal beam.
```

**decor_wheelbarrow** (421 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a wooden wheelbarrow with one chunky wheel, filled with straw and two pumpkins.
```

**decor_hay_bales** (390 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: three round straw bales stacked, tied with rope.
```

**decor_rain_barrel** (449 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a wooden rain barrel with metal-look bands painted on, a bamboo pipe above it, a ladle hanging on the side.
```

**decor_jizo** (446 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a small roadside jizo stone statue with a red bib and a red knitted cap, a tiny offering of a rice ball.
```

**decor_hokora** (469 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a small wayside shrine (hokora): a little wooden house on a stone base, a tiny vermilion torii in front, two small fox statues.
```

**decor_bamboo_fence** (443 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a section of bamboo fence (takegaki): vertical bamboo poles tied with black rope to horizontal rails.
```

**decor_wooden_gate** (432 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a simple rustic wooden gate with a small shingle roof on top, two posts, a half-open door.
```

**decor_stone_lantern** (447 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a traditional stone lantern (ishidoro) with a mushroom-shaped roof, a square light box, moss on the base.
```

**decor_lantern_post** (428 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a wooden lantern post with a square paper lantern box on top, a small roof, warm glow.
```

**decor_lantern_string** (423 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a string of five round red paper lanterns hanging between two short bamboo poles.
```

**decor_red_parasol_bench** (435 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a red-felt tea bench (nodate bench) with a large red parasol (nodategasa) standing behind it.
```

**decor_wooden_bench** (410 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a simple wooden bench with chunky legs, a folded cushion on one end.
```

**decor_stools_set** (395 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: three small round wooden stools of different heights.
```

**decor_nobori_banner** (449 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a tall vertical nobori banner on a bamboo pole, plain cloth in indigo with a white border (blank, no text).
```

**decor_pine_planter** (402 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a large square wooden planter with a small shaped pine tree.
```

**decor_morning_glory_pot** (430 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a ceramic pot with morning glory vines climbing a bamboo frame, blue and purple flowers.
```

**decor_sake_barrels** (437 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a stack of three straw-wrapped sake barrels (komodaru) with blank paper labels, tied with rope.
```

**decor_vegetable_crates** (414 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: wooden crates stacked with daikon radishes, cabbages and sweet potatoes.
```

**decor_picnic_mat** (437 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a red and white checked picnic mat on the ground with a lacquered bento box and a teapot on it.
```

**decor_wagasa_beach** (430 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a large open oiled-paper parasol (wagasa) in red and cream, stuck in a small sand mound.
```

**decor_ice_box** (433 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a wooden ice box with a lid, glass bottles of ramune-style soda in a tray of ice beside it.
```

**decor_komainu_pair** (478 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a pair of stone komainu guardian lion-dogs sitting on low pedestals, one with mouth open and one closed, mossy grey, cute chunky shapes.
```

**decor_kitsune_statues** (456 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a pair of white stone fox statues with red bibs, sitting on stone pedestals, one holding a key shape in its mouth.
```

**decor_tanuki_statue** (428 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a ceramic tanuki statue with a straw hat, a big belly, a sake flask in hand, cheerful.
```

**decor_lucky_cat** (429 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a ceramic beckoning cat (maneki-neko), white with red and gold details, one paw raised.
```

**decor_small_torii** (427 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a small vermilion torii gate with black top beams, about knee height, on stone bases.
```

**decor_tsukubai** (461 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a stone water basin (tsukubai) with a bamboo pipe dripping into it and a wooden ladle laid across, mossy stones around.
```

**decor_shishi_odoshi** (437 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a bamboo deer scarer (shishi-odoshi) on a stone base, a pivoting bamboo tube and a small stone.
```

**decor_wind_chime_stand** (447 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a wooden stand with three glass wind chimes (furin) with paper strips, painted with goldfish and flowers.
```

**decor_birdhouse** (420 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a small wooden birdhouse with a shingle roof on a post, a round entrance hole.
```

**decor_koi_pond** (466 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a small koi pond with a stone edge and a tiny wooden bridge, two orange and white koi painted under the surface, a lily pad.
```

**decor_persimmon_strings** (425 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: strings of dried persimmons hanging from a wooden beam on two posts, bright orange.
```

### H. Seasonal decorations
Festival dressing (seasons.md).
Polycount in Tripo: **3,000**.

**season_kadomatsu** (463 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a pair of New Year kadomatsu: three cut bamboo stalks with pine branches and plum twigs, wrapped in a straw mat and rope.
```

**season_tanabata_bamboo** (480 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a Tanabata bamboo branch decorated with colourful paper strips (blank tanzaku), paper chains and small paper ornaments, in a wooden stand.
```

**season_tsukimi_stand** (469 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a moon-viewing offering: a small wooden stand with a pyramid of white tsukimi dango, a vase of pampas grass (susuki) beside it.
```

**season_snow_kamakura** (434 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a small snow hut (kamakura) with a round entrance, a tiny lantern glowing inside, soft snow.
```

**season_sakura_lantern** (450 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a pink paper lantern decorated with cherry blossoms, hanging from a short wooden post with blossom branches.
```

**season_obon_lantern** (448 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a white and blue Obon chochin lantern on a wooden stand, soft glow, a small offering of fruit at the base.
```

### I. Food and goods props
Single hero items for counters and close-ups. Piles of goods are better as painted cards (asset-pipeline 15).
Polycount in Tripo: **2,000**.

**food_dango_plate** (431 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a wooden plate with three dango skewers in pink, white and green, glossy, a little steam.
```

**food_mochi_tray** (413 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a lacquered tray with six round mochi, some dusted with kinako, glossy.
```

**food_tea_set** (423 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a cast-iron teapot with two small ceramic tea cups on a bamboo mat, gentle steam.
```

**food_soba_bowl** (453 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a bowl of hot soba noodles with green onions and a slice of fish cake, steam, wooden chopsticks resting on top.
```

**food_fish_skewers** (440 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: three grilled ayu fish on bamboo skewers standing in a small bed of charcoal, glossy, smoke wisps.
```

**food_tofu_tray** (413 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a wooden tray of white tofu blocks in water, with a small bamboo scoop.
```

**food_onigiri_plate** (430 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a plate of three onigiri rice balls wrapped in nori, a pickled plum on one, glossy rice.
```

**food_kakigori** (431 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a glass bowl of shaved ice (kakigori) with strawberry syrup and a spoon, cool and glossy.
```

**goods_daikon_basket** (405 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a woven basket full of white daikon radishes with green leaves.
```

**goods_fish_basket** (390 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a bamboo basket of fresh fish on leaves, glossy.
```

**goods_rice_bale** (384 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a straw rice bale (tawara) tied with rope.
```

**goods_tea_jar** (417 chars)
```
Small 3D game prop for a cozy Japanese countryside market game. Chunky, simple rounded and bevelled shapes, slightly uneven hand-made look, detail painted not modelled, soft flat hand-painted colours, warm earthy palette. Single object, centred, three-quarter view, plain background, no ground, even flat lighting, no text, low-poly. Object: a ceramic tea jar with a wooden lid and a paper label (blank), green glaze.
```


### J. The Lighthouse Island (docs/island.md, D820)
The island's places, each in its abandoned (ruin) and restored version; the lighthouse in three stages. Islet shrine
restored: reuse **hero_islet_shrine** (D). Polycount in Tripo: **buildings 15,000 · lighthouse 20,000 · boats 8,000 ·
small items 3,000**. Order of the first batch (island step 2): the lighthouse ruin, the landing (ruin and restored), the
ferry boat, the driftwood pile, the tide pool.

**island_lighthouse_ruin** (764 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: an old abandoned Japanese lighthouse on a rocky base: a round white plaster tower, cracked and weathered, a dark empty lamp room with broken glass panes, a rusty iron railing, moss and vines climbing the tower, a small wooden door hanging loose.
```

**island_lighthouse_repaired** (754 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a Japanese lighthouse on a rocky base: a round white plaster tower freshly repaired, a new wooden door, a clean iron railing painted indigo, scaffolding of bamboo and rope still around the lamp room, the lamp room glass whole but dark.
```

**island_lighthouse_lit** (775 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a Japanese lighthouse on a rocky base: a round white plaster tower with a vermilion band, an indigo iron railing, a glass lamp room with a big warm golden lamp glowing inside, a small tiled cap on top, a shimenawa rope with paper streamers around the base.
```

**island_landing_ruin** (575 chars)
```
Stylized 3D game asset for a cozy Japanese lakeside and river market game, chunky, simple bevelled shapes, slightly uneven hand-made wood, detail painted not modelled, soft flat hand-painted colours, warm wood, indigo, vermilion and cream. Single object, centred, three-quarter view, plain background, no water, no ground, even flat lighting, no text, low-poly. Object: a broken old wooden landing pier for a small island: a short pier of weathered grey planks with gaps and missing boards, leaning posts, a frayed rope, a cracked wooden lantern post, barnacles on the posts.
```

**island_landing** (578 chars)
```
Stylized 3D game asset for a cozy Japanese lakeside and river market game, chunky, simple bevelled shapes, slightly uneven hand-made wood, detail painted not modelled, soft flat hand-painted colours, warm wood, indigo, vermilion and cream. Single object, centred, three-quarter view, plain background, no water, no ground, even flat lighting, no text, low-poly. Object: a restored wooden landing pier for a small island: a short pier of warm wooden planks on sturdy posts, a mooring post with coiled rope, a red paper lantern on a post, a small blank wooden sign board, a bench.
```

**island_ferry_boat** (576 chars)
```
Stylized 3D game asset for a cozy Japanese lakeside and river market game, chunky, simple bevelled shapes, slightly uneven hand-made wood, detail painted not modelled, soft flat hand-painted colours, warm wood, indigo, vermilion and cream. Single object, centred, three-quarter view, plain background, no water, no ground, even flat lighting, no text, low-poly. Object: a small wooden island ferry boat with a curved prow, a low reed roof over benches for passengers, a long steering oar at the back, a red paper lantern hanging at the front, coils of rope and a wooden crate.
```

**island_salt_house_ruin** (709 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: an abandoned small salt-making hut by the sea: a low wooden shed with a collapsed thatched roof, a broken clay salt-boiling furnace, empty wooden salt troughs, driftwood and weeds around it.
```

**island_salt_house** (732 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a small salt-making hut by the sea: a low wooden shed with a thatched roof and open front, a clay furnace with a big iron pan for boiling sea water, wooden troughs of white salt, straw sacks of salt, wooden rakes.
```

**island_drying_racks_ruin** (669 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: broken old seaweed drying racks: tall wooden frames leaning and half fallen, torn nets, a few bamboo poles on the ground, a tipped-over basket, weeds.
```

**island_drying_racks** (714 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: seaweed drying racks by the sea: tall wooden and bamboo frames hung with dark green and brown sheets of seaweed, a long net strung between posts, woven baskets of kombu below, a low wooden stool.
```

**island_pearl_raft** (578 chars)
```
Stylized 3D game asset for a cozy Japanese lakeside and river market game, chunky, simple bevelled shapes, slightly uneven hand-made wood, detail painted not modelled, soft flat hand-painted colours, warm wood, indigo, vermilion and cream. Single object, centred, three-quarter view, plain background, no water, no ground, even flat lighting, no text, low-poly. Object: a small square floating oyster raft for pearl farming: a frame of bamboo poles lashed with rope on wooden floats, ropes hanging down with oyster baskets, a small wooden box of pearls, a diver's wooden bucket.
```

**island_shrine_ruin** (732 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a tiny forgotten shrine on a small rocky islet: a small wooden hokora with a faded peeling roof, a small torii with its paint gone grey and one beam cracked, tall weeds, a fallen stone lantern, a single bent pine.
```

**island_kitchen_ruin** (685 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: an abandoned small seaside kitchen house: a wooden house with a sagging roof and holes, a cold stone stove, broken shelves, a torn noren curtain, driftwood around it.
```

**island_kitchen** (743 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: a small seaside kitchen house: a wooden house with a tiled roof, an open front with a counter, a stone stove with a pot steaming, shelves of bowls and jars of salt, a blank noren curtain, grilled fish on skewers by the fire.
```

**island_keeper_house_ruin** (702 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: the abandoned house of a lighthouse keeper: a small one-storey wooden house with a broken tiled roof, boarded windows, a faded door, a rusty old lantern by the door, ivy on the walls.
```

**island_keeper_house** (741 chars)
```
3D game asset for a cozy Japanese countryside market game. Stylized and chunky, slightly oversized cozy proportions, simple bevelled box shapes, thick posts, deep eaves, slightly uneven hand-made look (a leaning post, a gently sagging roof), detail painted not modelled, soft flat hand-painted colours, warm earthy palette: cream, warm wood brown, indigo, vermilion, moss green, straw yellow. Single object, centred, three-quarter front view, plain background, no ground, even flat lighting, no text, low-poly. Object: the house of a lighthouse keeper: a small one-storey wooden house with a tiled roof, paper sliding windows, a small veranda with a cushion, an old brass ship's lantern by the door, a pot of flowers, a telescope on a stand.
```

**island_driftwood_pile** (414 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a small pile of pale sun-bleached driftwood branches and logs on sand, a few shells and a tuft of beach grass.
```

**island_tide_pool** (432 chars)
```
Stylized 3D nature asset for a cozy Japanese countryside game, painterly and chunky, foliage as a few big soft clumps (not spheres), slightly uneven organic shapes, soft flat hand-painted colours, layered greens. Single object, centred, plain background, no ground, even flat lighting, low-poly. Object: a small rocky tide pool: a ring of dark mossy rocks around a shallow pool, a starfish, small shells, a little crab, sea lettuce.
```

## 7. Tips
- **Too realistic?** Start the prompt with "chunky stylized toy-like" and remove material words like "metal" or
  "glass".
- **Too detailed?** Add "very simple, few large shapes" after the object name.
- **Roofs too thin?** Add "very thick roof with a deep overhang".
- **Generated text on signs?** Ignore it; it is removed in cleanup and painted again.
- **Same building, different levels:** generate lv1–lv4 in one session, with the same colours, so they read as
  one store growing.
