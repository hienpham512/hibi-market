# HIBI Market — The Cast

HIBI Market has a **fixed cast** of unique characters. Each one has **one body and one outfit that never change**;
there are no mix-and-match variants and no customization. Players learn to recognise every face in the market.
This doc lists every character with a ready-to-paste Tripo prompt that follows the template:

```
[STYLE BLOCK] Character: {who}, {age and build}. Outfit: {clothes, colours, pattern}. Hair/headwear: {hair}.
Small details: {1–2 details only}. Mood: {gentle/cheerful/sleepy}.
```

Rules: `art-bible.md` (Characters and spirits), `asset-pipeline.md` Part A, `npc-prompts.md` (settings, first test, cleanup).
Names are working names. Each prompt is checked against Tripo's 10,000-character limit.

Customer rarity tiers (Common → Legendary) and spawn conditions: `rarity.md`.

## Cast overview (86 characters)

| Group | Count | Polycount in Tripo | Final in game |
| --- | --- | --- | --- |
| Day customers (humans) | 24 | 10,000 | 3,000–6,000 |
| Stall sellers | 12 | 10,000 | 3,000–6,000 |
| Farm workers | 6 | 10,000 | 3,000–6,000 |
| Special characters | 6 | 10,000 (ferryman 12,000) | 3,000–8,000 |
| Night customers (spirits) | 24 | 12,000 (creatures 6,000) | 3,000–8,000 (creatures 1,500–4,000) |
| Tsukumogami helpers | 8 | 6,000 | 1,500–4,000 |
| Farm animals and pets | 6 | 6,000 | 1,500–4,000 |

## Proportion classes (head size by age and height)

Every human and humanoid spirit belongs to one class. The prompt states the class with exact numbers, so heads stay
consistent across the cast. Average adult = 1.35 m. **Approved reference:** `art_source/characters/_reference/approved_proportions_child.png`
(Mio, child class, about 3.8 heads tall, head about 26% of the height): every class is scaled from it.

| Class | Heads tall | Head share of height | Game height | Body notes |
| --- | --- | --- | --- | --- |
| small_child | 3.5 | 29% | 0.85 m | the head is a little wider than the shoulders; a small round body; short legs (about 1.1 heads long) |
| child | 3.8 | 26% | 1.0 m | the head is about as wide as the shoulders; a slim small body; legs about 1.3 heads long |
| teen | 4 | 25% | 1.2 m | the head is slightly narrower than the shoulders; a slim body; legs about 1.5 heads long |
| adult | 4.25 | 24% | 1.35 m | the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long |
| big_adult | 4.25 | 24% | 1.45 m | the head is clearly narrower than the broad shoulders and wide body; legs about 1.7 heads long |
| tall | 4.5 | 22% | 1.5 m | the head is narrower than the shoulders; a slim tall body; long legs (about 1.9 heads long) |
| elder | 4 | 25% | 1.2 m | the head is slightly narrower than the shoulders; a slightly bent back and rounded shoulders; legs about 1.4 heads long |
| tall_elder | 4.25 | 24% | 1.3 m | the head is narrower than the shoulders; a thin body standing fairly straight; legs about 1.6 heads long |

If a generated head is still the wrong size, Claude Code corrects it after rigging by scaling the head bone
(within ±15%) to match the class, and the line-up test checks every character against the height chart.

Negative prompt for every character (if the tool has the field):

```
realistic, photorealistic, glossy, plastic, detailed face, anime eyes, mouth, nose, oversized head, giant head, bobblehead, tiny head, square head, box head, blocky, modern clothes, hoodie, jeans, sneakers, t-shirt, logos, text, weapons, multiple characters, base, pedestal, dynamic pose, holding objects, thin hair strands, baked shadows, realistic proportions, scary, horror, blood
```

Every prompt also ends with an "Avoid:" sentence for tools without a negative field.

## 1. Day customers (humans) — 24

| Id | Name | Role | Personality |
| --- | --- | --- | --- |
| `c01_hana` | Hana (花) | Day customer | Bright schoolgirl who buys sweets after class. |
| `c02_kenta` | Kenta (健太) | Day customer | Energetic boy who always runs. |
| `c03_mio` | Mio (美緒) | Day customer | Shy little girl who loves dango. |
| `c04_fumi` | Grandma Fumi (ふみ) | Day customer | Kind grandmother who knows every recipe. |
| `c05_genzo` | Grandpa Genzo (源蔵) | Regular | Tea lover who comes every morning; his story is about his late wife's tea bowl. |
| `c06_yui` | Yui (結衣) | Day customer | Young mother, always busy, always smiling. |
| `c07_sota` | Sota (颯太) | Day customer | Serious schoolboy saving for a fishing rod. |
| `c08_tetsu` | Old Tetsu (鉄) | Regular | Old fisherman who trades stories for tea; his story is about a lost lucky lure. |
| `c09_kaito` | Kaito (海斗) | Day customer | Travelling merchant who buys in bulk. |
| `c10_sakura` | Sakura (さくら) | Day customer | Painter who sketches the river every day. |
| `c11_ren` | Ren (蓮) | Day customer | Street musician who plays by the bridge. |
| `c12_daichi` | Daichi (大地) | Day customer | Carpenter who fixes everyone's roof. |
| `c13_akane` | Akane (茜) | Day customer | Shrine maiden from the hill shrine, buys sweets as offerings. |
| `c14_shun` | Shun (俊) | Day customer | Young monk, quiet, loves tofu. |
| `c15_chiyo` | Chiyo (千代) | Day customer | Elegant lady who only comes when it rains. |
| `c16_haru` | Haru (春) | Day customer | Pilgrim passing through on a long walk. |
| `c17_kotaro` | Kotaro (小太郎) | Regular | Gentle sumo apprentice with a huge appetite; his story is his first tournament. |
| `c18_nao` | Nao (直) | Regular | Quiet poet who writes haiku at the tea house; his story is a poem for the moon. |
| `c19_midori` | Midori-sensei (翠) | Regular; the town's doctor at the pharmacy (D216) | Retired teacher who corrects everyone's signs; her story is a letter from an old student. By day she keeps the pharmacy (kusuriya). |
| `c20_riku` | Riku (陸) | Day customer | Town clerk on his lunch break. |
| `c21_emi` | Emi (恵美) | Day customer | Young woman who never misses a festival. |
| `c22_goro` | Goro (吾郎) | Day customer | Grumpy old woodcutter with a soft heart. |
| `c23_asa` | Little Asa (朝) | Regular | Tiny girl who runs her sick father's errands; her story is about him getting better. |
| `c24_yoshi` | Yoshi (義) | Regular | Shy noble boy in disguise who escapes to the market; his story is choosing his own path. |

### c01_hana — Hana (花)
*Day customer.* Bright schoolgirl who buys sweets after class. Proportion class: **teen** (4 heads, about 1.2 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c01_hana/raw/c01_hana_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (teenager (about 13-16 years old), fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slim body; legs about 1.5 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a schoolgirl, teenage, slim. Outfit: cream blouse-style top with a maroon hakama skirt and brown lace-up boots. Hair/headwear: shoulder-length dark brown hair with a big maroon ribbon. Small details: a cloth book bag strap across the chest; a small charm on the bag. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c02_kenta — Kenta (健太)
*Day customer.* Energetic boy who always runs. Proportion class: **child** (3.8 heads, about 1.0 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c02_kenta/raw/c02_kenta_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft chubby cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (child (about 7-10 years old), fixed for the whole cast): exactly 3.8 heads tall; the head is about 26% of the total height; the head is about as wide as the shoulders; a slim small body; legs about 1.3 heads long; total height about 1.0 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a little boy, about 7 years old, small and wiry. Outfit: light blue jinbei top and shorts with a white wave pattern, straw sandals. Hair/headwear: messy short black hair sticking up. Small details: a plaster on one knee; a bamboo dragonfly toy tucked in the waistband. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c03_mio — Mio (美緒)
*Day customer.* Shy little girl who loves dango. Proportion class: **small_child** (3.5 heads, about 0.85 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c03_mio/raw/c03_mio_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft chubby cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (small child (about 4-6 years old), fixed for the whole cast): exactly 3.5 heads tall; the head is about 29% of the total height; the head is a little wider than the shoulders; a small round body; short legs (about 1.1 heads long); total height about 0.85 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a little girl, about 6 years old, small and round. Outfit: pink yukata with a small white flower pattern, a big yellow obi bow, red geta. Hair/headwear: two short black pigtails with red ties. Small details: a tiny drawstring purse at the obi. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c04_fumi — Grandma Fumi (ふみ)
*Day customer.* Kind grandmother who knows every recipe. Proportion class: **elder** (4 heads, about 1.2 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c04_fumi/raw/c04_fumi_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (elderly person, fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slightly bent back and rounded shoulders; legs about 1.4 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: an elderly woman, small, round and slightly bent. Outfit: plum-coloured kimono with a cream obi and a soft knitted grey shawl, wooden geta. Hair/headwear: grey hair in a neat bun with a wooden hairpin. Small details: a woven shopping basket strap on the arm. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c05_genzo — Grandpa Genzo (源蔵)
*Regular.* Tea lover who comes every morning; his story is about his late wife's tea bowl. Proportion class: **elder** (4 heads, about 1.2 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c05_genzo/raw/c05_genzo_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (elderly person, fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slightly bent back and rounded shoulders; legs about 1.4 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: an elderly man, small and round. Outfit: muted green haori jacket over a brown kimono, wooden geta. Hair/headwear: bald top with fluffy white side hair and a small white beard. Small details: round wire glasses; a small tobacco pouch at the obi. Mood: sleepy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c06_yui — Yui (結衣)
*Day customer.* Young mother, always busy, always smiling. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c06_yui/raw/c06_yui_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a young woman in her late twenties, average build. Outfit: soft green kimono with a cream apron, straw sandals. Hair/headwear: dark hair in a low bun. Small details: a baby wrapped and carried on her back in an orange cloth sling. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c07_sota — Sota (颯太)
*Day customer.* Serious schoolboy saving for a fishing rod. Proportion class: **teen** (4 heads, about 1.2 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c07_sota/raw/c07_sota_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (teenager (about 13-16 years old), fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slim body; legs about 1.5 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a schoolboy, teenage, slim. Outfit: dark navy high-collar school jacket with brass-coloured buttons, dark trousers, geta. Hair/headwear: short neat black hair under a navy student cap. Small details: a canvas satchel strap; a pencil behind the ear. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c08_tetsu — Old Tetsu (鉄)
*Regular.* Old fisherman who trades stories for tea; his story is about a lost lucky lure. Proportion class: **elder** (4 heads, about 1.2 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c08_tetsu/raw/c08_tetsu_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (elderly person, fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slightly bent back and rounded shoulders; legs about 1.4 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: an old fisherman, small, wiry and slightly bent. Outfit: patched indigo happi coat with a faded white wave pattern, rolled grey trousers, straw sandals. Hair/headwear: thin white hair and a thin white beard, a straw hat hanging on his back. Small details: a tiny carved wooden fish charm on his belt. Mood: sleepy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c09_kaito — Kaito (海斗)
*Day customer.* Travelling merchant who buys in bulk. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c09_kaito/raw/c09_kaito_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a travelling merchant, adult, slim. Outfit: brown travel kimono tied up at the knees, grey leggings, straw sandals. Hair/headwear: short hair under a wide conical sedge hat (sugegasa). Small details: a big furoshiki bundle tied on his back. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c10_sakura — Sakura (さくら)
*Day customer.* Painter who sketches the river every day. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c10_sakura/raw/c10_sakura_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a young woman, slim. Outfit: loose cream painter's smock with small paint dots over an indigo kimono, geta. Hair/headwear: short wavy auburn hair under a soft beret-like cap. Small details: a rolled sketchbook in a cloth case on the back. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c11_ren — Ren (蓮)
*Day customer.* Street musician who plays by the bridge. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c11_ren/raw/c11_ren_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a young man, slim. Outfit: mustard yellow kimono with a brown obi, geta. Hair/headwear: long dark hair in a low ponytail. Small details: a bamboo flute tucked in the obi. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c12_daichi — Daichi (大地)
*Day customer.* Carpenter who fixes everyone's roof. Proportion class: **big_adult** (4.25 heads, about 1.45 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c12_daichi/raw/c12_daichi_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (large, broad adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is clearly narrower than the broad shoulders and wide body; legs about 1.7 heads long; total height about 1.45 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a carpenter, adult, sturdy and broad. Outfit: dark navy happi coat with a white crest on the back, tight dark trousers, black split-toe boots. Hair/headwear: short spiky hair with a white tenugui headband. Small details: a pencil behind the ear; a folding ruler at the hip. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c13_akane — Akane (茜)
*Day customer.* Shrine maiden from the hill shrine, buys sweets as offerings. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c13_akane/raw/c13_akane_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a shrine maiden, young adult, slim. Outfit: white kimono top with wide sleeves and a red hakama, straw sandals. Hair/headwear: long straight black hair tied low with a white paper ribbon. Small details: a small bell on a red cord at the waist. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c14_shun — Shun (俊)
*Day customer.* Young monk, quiet, loves tofu. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c14_shun/raw/c14_shun_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a young monk, adult, slim. Outfit: grey and black monk robe with a simple belt, straw sandals. Hair/headwear: shaved head. Small details: a wooden prayer bead bracelet on the wrist. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c15_chiyo — Chiyo (千代)
*Day customer.* Elegant lady who only comes when it rains. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c15_chiyo/raw/c15_chiyo_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: an elegant woman, middle-aged, slim. Outfit: lavender kimono with a grey haori and a silver obi, tall geta. Hair/headwear: neat black bun with a jade hairpin. Small details: a folded oiled-paper umbrella hanging from the wrist. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c16_haru — Haru (春)
*Day customer.* Pilgrim passing through on a long walk. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c16_haru/raw/c16_haru_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a pilgrim, adult, slim. Outfit: all-white pilgrim robe and white leggings, straw sandals. Hair/headwear: short hair under a conical straw hat. Small details: a small bell at the waist; a walking staff as a separate prop. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c17_kotaro — Kotaro (小太郎)
*Regular.* Gentle sumo apprentice with a huge appetite; his story is his first tournament. Proportion class: **big_adult** (4.25 heads, about 1.45 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c17_kotaro/raw/c17_kotaro_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (large, broad adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is clearly narrower than the broad shoulders and wide body; legs about 1.7 heads long; total height about 1.45 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a big round young man, very sturdy. Outfit: simple brown yukata with a wide dark belt, geta. Hair/headwear: black hair in a small topknot. Small details: a towel around the neck. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c18_nao — Nao (直)
*Regular.* Quiet poet who writes haiku at the tea house; his story is a poem for the moon. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c18_nao/raw/c18_nao_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a gentle young man, slim. Outfit: pale lavender kimono with a dark navy obi, geta. Hair/headwear: soft long dark hair tied loosely at the nape. Small details: a slim brush case tucked at the waist. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c19_midori — Midori-sensei (翠)
*Regular; the town's doctor (D216: she stands at the pharmacy by day).* Retired teacher who corrects everyone's signs; her story is a letter from an old student. Proportion class: **tall_elder** (4.25 heads, about 1.3 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c19_midori/raw/c19_midori_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (tall elderly person, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; a thin body standing fairly straight; legs about 1.6 heads long; total height about 1.3 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a retired teacher, elderly woman, tall for a chibi. Outfit: dark green haori over a grey kimono, geta. Hair/headwear: neat white hair in a short bob. Small details: round spectacles on a cord. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c20_riku — Riku (陸)
*Day customer.* Town clerk on his lunch break. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c20_riku/raw/c20_riku_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a young man, slim. Outfit: striped grey kimono with a dark haori, geta. Hair/headwear: short neat hair under a straw boater hat. Small details: a small notebook in the haori pocket. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c21_emi — Emi (恵美)
*Day customer.* Young woman who never misses a festival. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c21_emi/raw/c21_emi_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a young woman, slim. Outfit: indigo yukata with a white dragonfly pattern and a soft pink obi, geta. Hair/headwear: dark hair in a high bun with a pink flower pin. Small details: a round paper fan tucked in the obi. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c22_goro — Goro (吾郎)
*Day customer.* Grumpy old woodcutter with a soft heart. Proportion class: **elder** (4 heads, about 1.2 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c22_goro/raw/c22_goro_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (elderly person, fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slightly bent back and rounded shoulders; legs about 1.4 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: an old man, stocky and broad. Outfit: brown padded vest over a dark work kimono, straw sandals, cloth leg wraps. Hair/headwear: grey bushy hair and a big grey beard, a twisted headband. Small details: a coil of rope over one shoulder. Mood: grumpy but kind. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c23_asa — Little Asa (朝)
*Regular.* Tiny girl who runs her sick father's errands; her story is about him getting better. Proportion class: **small_child** (3.5 heads, about 0.85 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c23_asa/raw/c23_asa_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft chubby cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (small child (about 4-6 years old), fixed for the whole cast): exactly 3.5 heads tall; the head is about 29% of the total height; the head is a little wider than the shoulders; a small round body; short legs (about 1.1 heads long); total height about 0.85 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a tiny girl, about 5 years old, small. Outfit: cream kimono with a red half apron, sleeves tied back with a red cord, small geta. Hair/headwear: short black bob with a red hair clip. Small details: a small coin purse on a string around the neck. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### c24_yoshi — Yoshi (義)
*Regular.* Shy noble boy in disguise who escapes to the market; his story is choosing his own path. Proportion class: **teen** (4 heads, about 1.2 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/c24_yoshi/raw/c24_yoshi_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (teenager (about 13-16 years old), fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slim body; legs about 1.5 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a shy noble boy, teenage, slim. Outfit: a very fine pale blue kimono mostly hidden under a plain brown cloak, geta. Hair/headwear: neat glossy black hair. Small details: a small gold crest just visible at the collar. Mood: shy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

## 2. Stall sellers — 12 (one per store)

| Id | Name | Role | Personality |
| --- | --- | --- | --- |
| `s01_okane` | Okane-san (お金) | Vegetable stall (yaoya) | Loud, warm, gives everyone an extra daikon. |
| `s02_momo` | Momo (桃) | Sweets stall (kanmidokoro) | Sweet and round, tastes everything she makes. |
| `s03_shizu` | Shizu (静) | Tea house (chaya) | Calm and graceful tea master. |
| `s04_jiro` | Jiro (次郎) | Tofu shop | Old tofu maker, up before dawn every day. |
| `s05_ryo` | Ryo (亮) | Noodle stall (soba) | Young cook proud of his broth. |
| `s06_masa` | Masa (政) | Fishmonger | Booming voice, best fish on the river. |
| `s07_benji` | Benji (弁二) | Grilled fish stall | Old man who fans the charcoal and hums. |
| `s08_kiku` | Kiku (菊) | Umbrella shop | Quiet craftswoman who paints umbrellas. |
| `s09_toshi` | Toshi (俊) | Charm shop (omamori) | Shrine assistant who believes in every charm. |
| `s10_sanzo` | Sanzo (三蔵) | Lantern shop | Old lantern maker, a little forgetful. |
| `s11_natsu` | Natsu (夏) | Beach stall | Sunny girl who loves the summer crowd. |
| `s12_ishida` | Ishida (石田) | Market warehouse (tonya) | Careful bookkeeper who counts everything twice. |

### s01_okane — Okane-san (お金)
*Vegetable stall (yaoya).* Loud, warm, gives everyone an extra daikon. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/s01_okane/raw/s01_okane_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a vegetable seller, middle-aged woman, sturdy. Outfit: indigo work kimono with tied-back sleeves and a green apron, straw sandals. Hair/headwear: dark hair in a bun under a white tenugui headscarf. Small details: a small money pouch at the apron; a pencil in the bun. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### s02_momo — Momo (桃)
*Sweets stall (kanmidokoro).* Sweet and round, tastes everything she makes. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/s02_momo/raw/s02_momo_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a sweets maker, young woman, round and soft. Outfit: white cook's kimono with a pink sash and a cream apron with a peach pattern, geta. Hair/headwear: light brown hair in two low buns under a white cap. Small details: a little dust of rice flour on the apron. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### s03_shizu — Shizu (静)
*Tea house (chaya).* Calm and graceful tea master. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/s03_shizu/raw/s03_shizu_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a tea master, middle-aged woman, slim and graceful. Outfit: deep green kimono with a gold obi and a cream apron, white tabi socks, zori. Hair/headwear: black hair in an elegant bun with a lacquered comb. Small details: a folded purple silk cloth (fukusa) tucked at the obi. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### s04_jiro — Jiro (次郎)
*Tofu shop.* Old tofu maker, up before dawn every day. Proportion class: **elder** (4 heads, about 1.2 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/s04_jiro/raw/s04_jiro_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (elderly person, fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slightly bent back and rounded shoulders; legs about 1.4 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: an old tofu maker, elderly man, small. Outfit: white work kimono with rolled sleeves, a dark rubber-like apron, wooden geta. Hair/headwear: short grey hair with a white headband. Small details: a damp towel over the shoulder. Mood: sleepy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### s05_ryo — Ryo (亮)
*Noodle stall (soba).* Young cook proud of his broth. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/s05_ryo/raw/s05_ryo_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a noodle cook, young man, sturdy. Outfit: cream cook jacket with rolled sleeves and a dark navy apron, geta. Hair/headwear: short spiky black hair with a twisted red headband. Small details: a small flour dusting on the sleeves. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### s06_masa — Masa (政)
*Fishmonger.* Booming voice, best fish on the river. Proportion class: **big_adult** (4.25 heads, about 1.45 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/s06_masa/raw/s06_masa_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (large, broad adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is clearly narrower than the broad shoulders and wide body; legs about 1.7 heads long; total height about 1.45 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a fishmonger, adult man, big and sturdy. Outfit: blue and white striped kimono with rolled sleeves, a dark rubber-like apron, tall boots. Hair/headwear: short black hair with a twisted headband. Small details: a towel around the neck. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### s07_benji — Benji (弁二)
*Grilled fish stall.* Old man who fans the charcoal and hums. Proportion class: **elder** (4 heads, about 1.2 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/s07_benji/raw/s07_benji_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (elderly person, fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slightly bent back and rounded shoulders; legs about 1.4 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a grilled-fish cook, elderly man, small and round. Outfit: brown work kimono with a cream apron, straw sandals. Hair/headwear: bald with a white headband. Small details: a round paper fan tucked behind the headband. Mood: sleepy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### s08_kiku — Kiku (菊)
*Umbrella shop.* Quiet craftswoman who paints umbrellas. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/s08_kiku/raw/s08_kiku_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: an umbrella maker, young woman, slim. Outfit: purple kimono with a chrysanthemum pattern and a cream apron with paint dots, geta. Hair/headwear: long black hair in a braid. Small details: a thin brush tucked behind the ear. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### s09_toshi — Toshi (俊)
*Charm shop (omamori).* Shrine assistant who believes in every charm. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/s09_toshi/raw/s09_toshi_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a shrine assistant, young man, slim. Outfit: white kimono top with a light blue hakama, straw sandals. Hair/headwear: short neat hair. Small details: a string of small colourful charms at the belt. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### s10_sanzo — Sanzo (三蔵)
*Lantern shop.* Old lantern maker, a little forgetful. Proportion class: **elder** (4 heads, about 1.2 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/s10_sanzo/raw/s10_sanzo_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (elderly person, fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slightly bent back and rounded shoulders; legs about 1.4 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a lantern maker, elderly man, small. Outfit: brown work kimono with paper scraps on a cream apron, wooden geta. Hair/headwear: grey hair in a short tail. Small details: a brush behind the ear; round glasses pushed up on the forehead. Mood: sleepy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### s11_natsu — Natsu (夏)
*Beach stall.* Sunny girl who loves the summer crowd. Proportion class: **teen** (4 heads, about 1.2 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/s11_natsu/raw/s11_natsu_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (teenager (about 13-16 years old), fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slim body; legs about 1.5 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a beach stall girl, teenage, slim and energetic. Outfit: light blue short happi coat with a white wave pattern over a white top, rolled shorts, straw sandals. Hair/headwear: short brown bob with a straw sun hat. Small details: a towel around the neck. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### s12_ishida — Ishida (石田)
*Market warehouse (tonya).* Careful bookkeeper who counts everything twice. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/s12_ishida/raw/s12_ishida_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a bookkeeper, adult man, thin. Outfit: dark grey kimono with a black haori and white tabi, zori. Hair/headwear: neat short hair parted in the middle. Small details: round spectacles; an abacus as a separate prop. Mood: serious. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

## 3. Farm workers — 6

| Id | Name | Role | Personality |
| --- | --- | --- | --- |
| `f01_hiro` | Hiro (浩) | Field hand | Hard-working young man who sings while hoeing. |
| `f02_ume` | Ume (梅) | Rice paddy worker | Steady and patient, plants rice in perfect rows. |
| `f03_kazu` | Kazu (和) | Orchard keeper | Old man who talks to the persimmon trees. |
| `f04_nana` | Nana (奈々) | Animal keeper | Girl who names every chicken. |
| `f05_tama` | Tama (珠) | Workshop cook | Round, warm, runs the farm kitchens. |
| `f06_iwao` | Iwao (巌) | Gatherer and woodcutter | Big, silent, gentle giant of the woodlot. |

### f01_hiro — Hiro (浩)
*Field hand.* Hard-working young man who sings while hoeing. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/f01_hiro/raw/f01_hiro_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a field hand, young man, sturdy. Outfit: brown work jacket with tied sleeves, dark trousers rolled at the knee, straw sandals. Hair/headwear: short black hair with a twisted cream headband. Small details: a straw hat hanging on the back; a towel at the waist. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### f02_ume — Ume (梅)
*Rice paddy worker.* Steady and patient, plants rice in perfect rows. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/f02_ume/raw/f02_ume_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a rice farmer, adult woman, sturdy. Outfit: indigo work kimono with tied-back sleeves, red arm covers, mompe trousers, straw sandals. Hair/headwear: dark bun under a white tenugui headscarf and a wide straw hat. Small details: a small basket of rice seedlings on the hip. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### f03_kazu — Kazu (和)
*Orchard keeper.* Old man who talks to the persimmon trees. Proportion class: **tall_elder** (4.25 heads, about 1.3 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/f03_kazu/raw/f03_kazu_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (tall elderly person, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; a thin body standing fairly straight; legs about 1.6 heads long; total height about 1.3 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: an orchard keeper, elderly man, thin. Outfit: faded green work kimono with a brown vest, straw sandals. Hair/headwear: white hair and a short white beard. Small details: pruning shears in a leather holster at the belt. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### f04_nana — Nana (奈々)
*Animal keeper.* Girl who names every chicken. Proportion class: **teen** (4 heads, about 1.2 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/f04_nana/raw/f04_nana_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (teenager (about 13-16 years old), fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slim body; legs about 1.5 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: an animal keeper, teenage girl, slim. Outfit: cream work top, a brown apron with straw bits, mompe trousers, small boots. Hair/headwear: short brown hair in two small tufts with a bandana. Small details: a feather stuck in the bandana. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### f05_tama — Tama (珠)
*Workshop cook.* Round, warm, runs the farm kitchens. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/f05_tama/raw/f05_tama_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a farm cook, middle-aged woman, round. Outfit: white kimono with a red sash and a big cream apron, geta. Hair/headwear: dark hair in a bun under a white cap. Small details: a wooden ladle hanging from the apron. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### f06_iwao — Iwao (巌)
*Gatherer and woodcutter.* Big, silent, gentle giant of the woodlot. Proportion class: **big_adult** (4.25 heads, about 1.45 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/f06_iwao/raw/f06_iwao_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (large, broad adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is clearly narrower than the broad shoulders and wide body; legs about 1.7 heads long; total height about 1.45 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a woodcutter, adult man, very big and broad. Outfit: brown padded vest over a dark work kimono, cloth leg wraps, straw sandals. Hair/headwear: short black hair and a black beard. Small details: a coil of rope over the shoulder; a straw cape on the back. Mood: calm. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

## 4. Special characters — 6

| Id | Name | Role | Personality |
| --- | --- | --- | --- |
| `x01_kuroda` | Chief Kuroda (黒田) | Gives goals and festival news | Formal, proud, secretly loves sweets. |
| `x02_funaki` | Captain Funaki (船木) | Ferry captain (day travellers) | Jolly captain who rings the ferry bell. |
| `x03_kinzo` | Kinzo (金蔵) | Merchant boat trader (big orders) | Shrewd but fair trader from far away. |
| `x04_matsuri` | Matsuri-san (祭) | Festival master | Loud, joyful, organises every festival. |
| `x05_hayato` | Hayato (隼人) | Postman (letters and requests) | Fast, always slightly late. |
| `x06_ferryman` | Lantern Ferryman (灯守) | Rows the spirits across the lake at night | Silent, kind, never shows his face. |

### x01_kuroda — Chief Kuroda (黒田)
*Gives goals and festival news.* Formal, proud, secretly loves sweets. Proportion class: **elder** (4 heads, about 1.2 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/x01_kuroda/raw/x01_kuroda_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (elderly person, fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slightly bent back and rounded shoulders; legs about 1.4 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: the village head, elderly man, round. Outfit: formal black haori with a white family crest, grey striped hakama, white tabi, zori. Hair/headwear: grey hair in a neat topknot and a grey moustache. Small details: a folding fan tucked in the obi. Mood: proud. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### x02_funaki — Captain Funaki (船木)
*Ferry captain (day travellers).* Jolly captain who rings the ferry bell. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/x02_funaki/raw/x02_funaki_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: the ferry captain, adult man, sturdy. Outfit: navy jacket with brass-coloured buttons, cream trousers, black boots. Hair/headwear: short grey hair under a navy captain cap, a bushy grey moustache. Small details: a coiled rope on one shoulder; a small brass bell on the belt. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### x03_kinzo — Kinzo (金蔵)
*Merchant boat trader (big orders).* Shrewd but fair trader from far away. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/x03_kinzo/raw/x03_kinzo_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a boat trader, adult man, slim. Outfit: rich brown kimono with a gold-patterned haori, white leggings, straw sandals. Hair/headwear: black hair in a short tail under a flat black hat. Small details: a big abacus on the back and a ledger at the obi. Mood: proud. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### x04_matsuri — Matsuri-san (祭)
*Festival master.* Loud, joyful, organises every festival. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/x04_matsuri/raw/x04_matsuri_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a festival master, adult man, round and energetic. Outfit: red happi coat with white festival patterns, white shorts, split-toe boots. Hair/headwear: short hair with a twisted red and white headband. Small details: a small taiko drum on a strap at the hip. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### x05_hayato — Hayato (隼人)
*Postman (letters and requests).* Fast, always slightly late. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **10,000**. Save as `art_source/characters/x05_hayato/raw/x05_hayato_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a postman, young man, slim. Outfit: dark blue uniform jacket with brass buttons, dark trousers, canvas shoes. Hair/headwear: short hair under a round postman cap. Small details: a big leather mailbag across the body. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### x06_ferryman — Lantern Ferryman (灯守)
*Rows the spirits across the lake at night.* Silent, kind, never shows his face. Proportion class: **tall** (4.5 heads, about 1.5 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/x06_ferryman/raw/x06_ferryman_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (tall adult, fixed for the whole cast): exactly 4.5 heads tall; the head is about 22% of the total height; the head is narrower than the shoulders; a slim tall body; long legs (about 1.9 heads long); total height about 1.5 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a mysterious spirit ferryman, tall and slim. Outfit: a long dark indigo hooded cloak with a faint pattern of waves and stars. Hair/headwear: the face hidden in the shadow of the hood, only a soft glow inside. Small details: a small round paper lantern hanging from the belt. Mood: calm and mysterious. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

## 5. Night customers (spirits) — 24

| Id | Name | Role | Personality |
| --- | --- | --- | --- |
| `y01_kitsune_lady` | Lady Byakko (白狐) | Night customer | Graceful fox spirit, a messenger of Inari; loves fried tofu. |
| `y02_kitsune_kit` | Konta (コン太) | Night customer | Little fox spirit who tries to pay with leaves. |
| `y03_tanuki` | Ponkichi (ぽん吉) | Night customer | Jolly tanuki merchant who haggles for fun. |
| `y04_bakeneko` | Tama-neko (玉猫) | Night customer | Playful cat spirit who loves fish. |
| `y05_nekomata` | Mother Nekomata (猫又) | Night customer | Wise two-tailed cat, oldest of the night crowd. |
| `y06_tsuru` | Tsuru (鶴) | Night customer | Quiet crane spirit who weaves cloth; from the crane-wife tale. |
| `y07_tengu` | Kurobane (黒羽) | Night customer | Young crow tengu who brags about flying. |
| `y08_moon_rabbit` | Usagi (兎) | Night customer | Moon rabbit who pounds mochi; comes on full-moon nights. |
| `y09_kamaitachi` | Hayate (疾風) | Night customer | Quick weasel wind spirit who never stands still. |
| `y10_mujina` | Old Mujina (狢) | Night customer | Sleepy badger spirit who naps on benches. |
| `y11_kame` | Grandfather Kame (亀) | Night customer | Turtle spirit from the sea-palace tale, slow and kind. |
| `y12_komainu` | Koma (狛) | Night customer | Proud guardian lion-dog from the shrine gate. |
| `y13_kappa` | Kappa-kun (河童) | Night customer | River kappa who trades cucumbers and bows politely. |
| `y14_zashiki` | Zashiki-warashi (座敷童子) | Night customer | House spirit child who brings luck to stores she likes. |
| `y15_yuki` | Yuki (雪) | Night customer (winter) | Calm snow spirit who loves cold sweets. |
| `y16_chochin` | Chochin (提灯) | Night customer | Lantern spirit who lights the way for others. |
| `y17_karakasa` | Karakasa (唐傘) | Night customer | Umbrella spirit who hops on one leg. |
| `y18_ittan` | Ittan-momen (一反木綿) | Night customer | Floating cloth spirit who flutters around the stalls. |
| `y19_hitotsume` | Ichi (一つ目小僧) | Night customer | Mischievous one-eyed little monk who loves tofu. |
| `y20_kodama` | Kodama (木霊) | Night customer | Tiny tree spirit from the forest edge. |
| `y21_amabie` | Amabie (アマビエ) | Night customer | Sea spirit of good health who visits from the beach. |
| `y22_ao_oni` | Ao (青鬼) | Night customer | Big gentle blue oni who is shy about his size. |
| `y23_aka_oni` | Akko (赤鬼) | Night customer | Cheerful little red oni who wants to be friends with humans. |
| `y24_nurarihyon` | Nurarihyon (ぬらりひょん) | Night customer (rare) | Elegant elder of the yokai who visits only the best markets. |

### y01_kitsune_lady — Lady Byakko (白狐)
*Night customer.* Graceful fox spirit, a messenger of Inari; loves fried tofu. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y01_kitsune_lady/raw/y01_kitsune_lady_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a kitsune fox spirit in human form, a graceful young woman. Outfit: red and white kimono with a fox-fire pattern and a black obi. Hair/headwear: long white hair; cream-white fox ears; one big fluffy white tail with orange tips. Small details: a small fox mask worn at the side of the head. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y02_kitsune_kit — Konta (コン太)
*Night customer.* Little fox spirit who tries to pay with leaves. Proportion class: **child** (3.8 heads, about 1.0 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y02_kitsune_kit/raw/y02_kitsune_kit_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (child (about 7-10 years old), fixed for the whole cast): exactly 3.8 heads tall; the head is about 26% of the total height; the head is about as wide as the shoulders; a slim small body; legs about 1.3 heads long; total height about 1.0 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a little fox spirit child in human form. Outfit: cream kimono with a red obi, straw sandals. Hair/headwear: short orange hair; orange fox ears; one short fluffy tail. Small details: a little bell on a red cord. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y03_tanuki — Ponkichi (ぽん吉)
*Night customer.* Jolly tanuki merchant who haggles for fun. Proportion class: **big_adult** (4.25 heads, about 1.45 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y03_tanuki/raw/y03_tanuki_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (large, broad adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is clearly narrower than the broad shoulders and wide body; legs about 1.7 heads long; total height about 1.45 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a tanuki raccoon-dog spirit in human form, a jolly round man. Outfit: brown happi coat with a leaf pattern, a big round belly. Hair/headwear: brown hair; round tanuki ears; a striped bushy tail; a straw hat. Small details: a leaf on top of the hat (for shapeshifting) and a small gourd at the hip. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y04_bakeneko — Tama-neko (玉猫)
*Night customer.* Playful cat spirit who loves fish. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y04_bakeneko/raw/y04_bakeneko_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a bakeneko cat spirit in human form, a playful young woman. Outfit: plum kimono with a paw-print pattern and a small cream apron. Hair/headwear: short black hair; black and white cat ears; one long tail. Small details: a bell collar. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y05_nekomata — Mother Nekomata (猫又)
*Night customer.* Wise two-tailed cat, oldest of the night crowd. Proportion class: **elder** (4 heads, about 1.2 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y05_nekomata/raw/y05_nekomata_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (elderly person, fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slightly bent back and rounded shoulders; legs about 1.4 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a nekomata, an old two-tailed cat spirit in human form, a wise elderly lady. Outfit: dark blue kimono with a silver obi. Hair/headwear: grey hair in a bun with a hairpin; grey cat ears; two short tails. Small details: a small pipe tucked in the obi (separate prop). Mood: calm. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y06_tsuru — Tsuru (鶴)
*Night customer.* Quiet crane spirit who weaves cloth; from the crane-wife tale. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y06_tsuru/raw/y06_tsuru_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a crane spirit in human form, a quiet slim young woman. Outfit: white kimono with a red obi and a black hem. Hair/headwear: long black hair tied low; white feather details at the sleeves; a small white feather crest. Small details: a small bundle of woven silk at the obi. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y07_tengu — Kurobane (黒羽)
*Night customer.* Young crow tengu who brags about flying. Proportion class: **teen** (4 heads, about 1.2 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y07_tengu/raw/y07_tengu_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (teenager (about 13-16 years old), fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slim body; legs about 1.5 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a young karasu tengu, a crow spirit in human form. Outfit: red-brown mountain-monk robe with white pompoms, tall one-tooth geta. Hair/headwear: short black hair; small folded black feathered wings; a little black cap (tokin). Small details: a feather fan tucked in the belt. Mood: proud. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y08_moon_rabbit — Usagi (兎)
*Night customer.* Moon rabbit who pounds mochi; comes on full-moon nights. Proportion class: **child** (3.8 heads, about 1.0 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y08_moon_rabbit/raw/y08_moon_rabbit_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (child (about 7-10 years old), fixed for the whole cast): exactly 3.8 heads tall; the head is about 26% of the total height; the head is about as wide as the shoulders; a slim small body; legs about 1.3 heads long; total height about 1.0 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a moon rabbit spirit in human form, small and soft. Outfit: pale blue kimono with a crescent-moon pattern and a cream apron. Hair/headwear: white bob hair; long white rabbit ears; a small round white tail. Small details: a little mochi mallet as a separate prop. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y09_kamaitachi — Hayate (疾風)
*Night customer.* Quick weasel wind spirit who never stands still. Proportion class: **child** (3.8 heads, about 1.0 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y09_kamaitachi/raw/y09_kamaitachi_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (child (about 7-10 years old), fixed for the whole cast): exactly 3.8 heads tall; the head is about 26% of the total height; the head is about as wide as the shoulders; a slim small body; legs about 1.3 heads long; total height about 1.0 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a kamaitachi, a weasel wind spirit in human form, a quick boy. Outfit: short green kimono with a wind-swirl pattern, bare feet. Hair/headwear: messy brown hair; brown weasel ears; a long thin tail. Small details: a small sickle-shaped charm on a cord. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y10_mujina — Old Mujina (狢)
*Night customer.* Sleepy badger spirit who naps on benches. Proportion class: **elder** (4 heads, about 1.2 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y10_mujina/raw/y10_mujina_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (elderly person, fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slightly bent back and rounded shoulders; legs about 1.4 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a mujina badger spirit in human form, a sleepy old man. Outfit: loose grey kimono and a straw rain cape. Hair/headwear: grey shaggy hair; small badger ears; a grey and white striped tail. Small details: a small pillow tied to the back. Mood: sleepy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y11_kame — Grandfather Kame (亀)
*Night customer.* Turtle spirit from the sea-palace tale, slow and kind. Proportion class: **elder** (4 heads, about 1.2 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y11_kame/raw/y11_kame_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (elderly person, fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slightly bent back and rounded shoulders; legs about 1.4 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a turtle spirit in human form, a kind old man. Outfit: sea-green kimono with a wave pattern. Hair/headwear: long white beard; a wide straw hat; a small green turtle shell on the back like a backpack. Small details: a small jewelled box tied at the obi. Mood: calm. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y12_komainu — Koma (狛)
*Night customer.* Proud guardian lion-dog from the shrine gate. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y12_komainu/raw/y12_komainu_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a komainu guardian lion-dog spirit in human form, a proud young guard. Outfit: white and teal shrine guard outfit with a short tabard. Hair/headwear: curly teal mane-like hair; small lion-dog ears; a short curly tail. Small details: a small bell on a red cord. Mood: proud. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y13_kappa — Kappa-kun (河童)
*Night customer.* River kappa who trades cucumbers and bows politely. Proportion class: **child** (3.8 heads, about 1.0 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y13_kappa/raw/y13_kappa_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (child (about 7-10 years old), fixed for the whole cast): exactly 3.8 heads tall; the head is about 26% of the total height; the head is about as wide as the shoulders; a slim small body; legs about 1.3 heads long; total height about 1.0 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a kappa river spirit, small and green. Outfit: a cucumber-green scarf and a simple loincloth. Hair/headwear: a water dish on top of the head with a ring of short hair; a small brown turtle shell on the back. Small details: webbed hands; a cucumber tucked in the scarf. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y14_zashiki — Zashiki-warashi (座敷童子)
*Night customer.* House spirit child who brings luck to stores she likes. Proportion class: **small_child** (3.5 heads, about 0.85 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y14_zashiki/raw/y14_zashiki_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (small child (about 4-6 years old), fixed for the whole cast): exactly 3.5 heads tall; the head is about 29% of the total height; the head is a little wider than the shoulders; a small round body; short legs (about 1.1 heads long); total height about 0.85 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a zashiki-warashi, a house spirit child. Outfit: red kimono with a black obi, barefoot. Hair/headwear: short straight black bob with straight bangs. Small details: a soft translucent glow around her; a small spinning top at the obi. Mood: shy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y15_yuki — Yuki (雪)
*Night customer (winter).* Calm snow spirit who loves cold sweets. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y15_yuki/raw/y15_yuki_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a yuki-onna snow spirit, a calm young woman. Outfit: white kimono with a pale blue snowflake pattern. Hair/headwear: long flowing white hair in large clumps; a frosty glow. Small details: tiny snowflakes floating around her. Mood: calm. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y16_chochin — Chochin (提灯)
*Night customer.* Lantern spirit who lights the way for others. Polycount in Tripo: **6,000**. Save as `art_source/characters/y16_chochin/raw/y16_chochin_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a chochin-obake lantern spirit. Outfit: a round red paper lantern body with black top and bottom rims, two tiny legs and small arms. Hair/headwear: a small black lantern cap on top. Small details: a soft warm inner glow; a split in the paper where a big painted mouth will go. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y17_karakasa — Karakasa (唐傘)
*Night customer.* Umbrella spirit who hops on one leg. Polycount in Tripo: **6,000**. Save as `art_source/characters/y17_karakasa/raw/y17_karakasa_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a kasa-obake umbrella spirit. Outfit: a closed oiled-paper umbrella in purple and cream standing on one leg with a straw sandal, small stubby arms. Hair/headwear: the umbrella tip as a little hat. Small details: a soft single eye area on the paper (painted later). Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y18_ittan — Ittan-momen (一反木綿)
*Night customer.* Floating cloth spirit who flutters around the stalls. Polycount in Tripo: **6,000**. Save as `art_source/characters/y18_ittan/raw/y18_ittan_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: an ittan-momen cloth spirit. Outfit: a long floating strip of white cotton cloth with two small arm-like flaps. Hair/headwear: a gentle curl at the top like a head. Small details: a soft fluttering shape in the air. Mood: playful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y19_hitotsume — Ichi (一つ目小僧)
*Night customer.* Mischievous one-eyed little monk who loves tofu. Proportion class: **child** (3.8 heads, about 1.0 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y19_hitotsume/raw/y19_hitotsume_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (child (about 7-10 years old), fixed for the whole cast): exactly 3.8 heads tall; the head is about 26% of the total height; the head is about as wide as the shoulders; a slim small body; legs about 1.3 heads long; total height about 1.0 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a hitotsume-kozo, a mischievous little monk spirit boy. Outfit: simple grey monk robe, straw sandals. Hair/headwear: shaved head. Small details: a big single-eye area in the middle of the face (painted later); a small tofu block in a cloth (separate prop). Mood: playful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y20_kodama — Kodama (木霊)
*Night customer.* Tiny tree spirit from the forest edge. Polycount in Tripo: **6,000**. Save as `art_source/characters/y20_kodama/raw/y20_kodama_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a kodama tree spirit, tiny. Outfit: a pale white-green round body with stubby limbs. Hair/headwear: a small leaf sprout on the round head. Small details: a faint soft glow. Mood: shy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y21_amabie — Amabie (アマビエ)
*Night customer.* Sea spirit of good health who visits from the beach. Proportion class: **adult** (4.25 heads, about 1.35 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y21_amabie/raw/y21_amabie_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: an amabie sea spirit. Outfit: a scaled fish-tail lower body with three small fins as legs, soft pastel scales. Hair/headwear: long flowing hair in green and pink clumps; a small bird-like beak area. Small details: tiny shell ornaments in the hair. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y22_ao_oni — Ao (青鬼)
*Night customer.* Big gentle blue oni who is shy about his size. Proportion class: **big_adult** (4.25 heads, about 1.45 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y22_ao_oni/raw/y22_ao_oni_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (large, broad adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is clearly narrower than the broad shoulders and wide body; legs about 1.7 heads long; total height about 1.45 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a friendly blue oni, big and gentle. Outfit: tiger-stripe loincloth over a simple brown vest. Hair/headwear: curly dark hair; two small rounded cream horns; light blue skin. Small details: a wooden club as a separate prop (not held). Mood: shy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y23_aka_oni — Akko (赤鬼)
*Night customer.* Cheerful little red oni who wants to be friends with humans. Proportion class: **small_child** (3.5 heads, about 0.85 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y23_aka_oni/raw/y23_aka_oni_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (small child (about 4-6 years old), fixed for the whole cast): exactly 3.5 heads tall; the head is about 29% of the total height; the head is a little wider than the shoulders; a small round body; short legs (about 1.1 heads long); total height about 0.85 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a friendly red oni child, round and cheerful. Outfit: yellow tiger-stripe shorts and a little green scarf. Hair/headwear: spiky black hair; one small rounded cream horn; soft red skin. Small details: a paper pinwheel tucked in the scarf. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y24_nurarihyon — Nurarihyon (ぬらりひょん)
*Night customer (rare).* Elegant elder of the yokai who visits only the best markets. Proportion class: **elder** (4 heads, about 1.2 m). Polycount in Tripo: **12,000**. Save as `art_source/characters/y24_nurarihyon/raw/y24_nurarihyon_raw.glb`.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (elderly person, fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slightly bent back and rounded shoulders; legs about 1.4 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: nurarihyon, the elegant elder of the yokai, a calm old gentleman. Outfit: a fine dark green haori over a grey kimono, geta. Hair/headwear: a long smooth gourd-shaped head with a little white hair at the back. Small details: a pipe as a separate prop (not held). Mood: calm. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

## 6. Tsukumogami helpers — 8

| Id | Name | Role | Personality |
| --- | --- | --- | --- |
| `h01_broom` | Hōki (箒) | Sweeps paths, keeps atmosphere up | A hundred-year-old object come to life. |
| `h02_teapot` | Kyūsu (急須) | Helps at the tea house | A hundred-year-old object come to life. |
| `h03_basket` | Kago (籠) | Carries goods | A hundred-year-old object come to life. |
| `h04_geta` | Geta (下駄) | Runs errands | A hundred-year-old object come to life. |
| `h05_lantern` | Tōrō (灯籠) | Lights paths at dusk | A hundred-year-old object come to life. |
| `h06_ricebale` | Tawara (俵) | Helps in the storehouse | A hundred-year-old object come to life. |
| `h07_wateringcan` | Jōro (如雨露) | Waters crops | A hundred-year-old object come to life. |
| `h08_ricetub` | Ohitsu (お櫃) | Helps in the farm kitchens | A hundred-year-old object come to life. |

### h01_broom — Hōki (箒)
*Sweeps paths, keeps atmosphere up.* A hundred-year-old object come to life. Polycount in Tripo: **6,000**. Save as `art_source/characters/h01_broom/raw/h01_broom_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a straw broom spirit helper. Outfit: a straw broom standing on its bristles, a bamboo handle body, stubby arms. Hair/headwear: a tiny tenugui headband. Small details: a few loose straws. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### h02_teapot — Kyūsu (急須)
*Helps at the tea house.* A hundred-year-old object come to life. Polycount in Tripo: **6,000**. Save as `art_source/characters/h02_teapot/raw/h02_teapot_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a round iron teapot spirit helper. Outfit: a round black iron teapot body with tiny legs and arms, a spout like a nose. Hair/headwear: the lid worn like a little hat. Small details: a tiny wisp of steam. Mood: sleepy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### h03_basket — Kago (籠)
*Carries goods.* A hundred-year-old object come to life. Polycount in Tripo: **6,000**. Save as `art_source/characters/h03_basket/raw/h03_basket_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a woven bamboo basket spirit helper. Outfit: a round woven bamboo basket body with tiny arms and legs. Hair/headwear: a handle arching over the top like a crest. Small details: a leaf stuck in the weave. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### h04_geta — Geta (下駄)
*Runs errands.* A hundred-year-old object come to life. Polycount in Tripo: **6,000**. Save as `art_source/characters/h04_geta/raw/h04_geta_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a wooden geta sandal spirit helper. Outfit: a wooden geta sandal standing up, two tiny arms. Hair/headwear: a red strap like a headband. Small details: two wooden teeth as legs. Mood: playful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### h05_lantern — Tōrō (灯籠)
*Lights paths at dusk.* A hundred-year-old object come to life. Polycount in Tripo: **6,000**. Save as `art_source/characters/h05_lantern/raw/h05_lantern_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a small stone lantern spirit helper. Outfit: a small mossy grey stone lantern body with tiny feet. Hair/headwear: a mushroom-shaped stone roof as a hat. Small details: a warm glow inside the window. Mood: calm. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### h06_ricebale — Tawara (俵)
*Helps in the storehouse.* A hundred-year-old object come to life. Polycount in Tripo: **6,000**. Save as `art_source/characters/h06_ricebale/raw/h06_ricebale_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a straw rice-bale spirit helper. Outfit: a plump round straw rice-bale body with a rope belt and tiny arms. Hair/headwear: a straw tuft on top. Small details: a few rice grains. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### h07_wateringcan — Jōro (如雨露)
*Waters crops.* A hundred-year-old object come to life. Polycount in Tripo: **6,000**. Save as `art_source/characters/h07_wateringcan/raw/h07_wateringcan_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a copper watering can spirit helper. Outfit: a copper watering can body with tiny legs, a spout like a long nose. Hair/headwear: a little straw hat. Small details: a drop of water at the spout. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### h08_ricetub — Ohitsu (お櫃)
*Helps in the farm kitchens.* A hundred-year-old object come to life. Polycount in Tripo: **6,000**. Save as `art_source/characters/h08_ricetub/raw/h08_ricetub_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: an old wooden rice tub spirit helper. Outfit: a round wooden rice tub body with copper bands painted on, tiny arms and legs. Hair/headwear: the lid worn like a hat. Small details: a rice paddle as a separate prop. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

## 7. Farm animals and pets — 6

| Id | Name | Role | Personality |
| --- | --- | --- | --- |
| `a01_chicken` | Chickens (鶏) | Chicken coop | Ambient life. |
| `a02_cow` | Cow (牛) | Cow barn | Ambient life. |
| `a03_shiba` | Pochi (ポチ) | Farm dog | Ambient life. |
| `a04_cat` | Mike (三毛) | Farm cat | Ambient life. |
| `a05_duck` | Ducks (鴨) | Market river | Ambient life. |
| `a06_heron` | Heron (鷺) | Market river | Ambient life. |

### a01_chicken — Chickens (鶏)
*Chicken coop.* Ambient life. Polycount in Tripo: **6,000**. Save as `art_source/characters/a01_chicken/raw/a01_chicken_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a round chibi chicken. Outfit: cream white feathers, a round body, tiny orange legs. Hair/headwear: a small red comb. Small details: a single brown feather on the wing. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### a02_cow — Cow (牛)
*Cow barn.* Ambient life. Polycount in Tripo: **6,000**. Save as `art_source/characters/a02_cow/raw/a02_cow_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a round chibi cow. Outfit: black and white patches, a round body, short legs. Hair/headwear: small cream horns. Small details: a little bell on a red collar. Mood: sleepy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### a03_shiba — Pochi (ポチ)
*Farm dog.* Ambient life. Polycount in Tripo: **6,000**. Save as `art_source/characters/a03_shiba/raw/a03_shiba_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a chibi shiba inu farm dog. Outfit: orange and cream fur, a curled tail. Hair/headwear: small pointed ears. Small details: a red scarf. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### a04_cat — Mike (三毛)
*Farm cat.* Ambient life. Polycount in Tripo: **6,000**. Save as `art_source/characters/a04_cat/raw/a04_cat_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a chibi calico farm cat. Outfit: white with orange and black patches, sitting upright, tail curled around the feet. Hair/headwear: small triangle ears. Small details: a tiny bell collar. Mood: sleepy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### a05_duck — Ducks (鴨)
*Market river.* Ambient life. Polycount in Tripo: **6,000**. Save as `art_source/characters/a05_duck/raw/a05_duck_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a chibi duck. Outfit: white feathers, an orange beak and feet, a round body. Hair/headwear: a small tuft on the head. Small details: none. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### a06_heron — Heron (鷺)
*Market river.* Ambient life. Polycount in Tripo: **6,000**. Save as `art_source/characters/a06_heron/raw/a06_heron_raw.glb`.

```
Cute stylized chibi 3D creature for a cozy Japanese countryside market game. Simple soft rounded shapes, clear readable silhouette, soft flat hand-painted colours, a smooth blank face area (no eyes, no mouth; the face is painted later), standing pose, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a chibi grey heron. Outfit: a soft grey and white body on long thin legs, a slim beak. Hair/headwear: a thin black crest feather. Small details: none. Mood: calm. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```


## 8. The player's hero (D578, D579)

The player, walking in third person (the Walk button, V), is **Hana** (`c01_hana`, the cast standard): no new
character is made (the owner: "use a character we have"). While you walk as her, her own character is hidden.

## 9. The Lighthouse Island people (docs/island.md, D820)

The island's people come back as the player restores its places; the sea spirits shop at the islet shrine's night
stall. Same rules as the cast: blank faces, palette, one character per prompt. Polycount in Tripo: **10,000** (spirits
**12,000**). Save as `art_source/characters/<id>/raw/<id>_raw.glb`.

### i01_isamu — Isamu (勇)
*The ferryman: rows the island ferry from the port; quiet and steady, first to come back.* Proportion class: **adult**.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a ferryman, adult, broad-shouldered and calm. Outfit: short indigo happi coat over a white undershirt, rolled dark trousers, a rope belt, straw sandals. Hair/headwear: short black hair tied back with a white tenugui headband. Small details: a coil of rope over one shoulder. Mood: calm. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### i02_shio — Shio (汐)
*The salt-maker: runs the salt house; cheerful, always a little dusted white.* Proportion class: **adult**.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a salt-maker woman, adult, sturdy and cheerful. Outfit: plain cream work kimono with sleeves tied back by a red tasuki cord, a straw-coloured apron, dark leggings, straw sandals. Hair/headwear: black hair in a low bun under a white cloth. Small details: a few white salt specks painted on the apron. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### i03_ami — Ami (網)
*The net-mender: dries seaweed on the racks; patient, hums while she works.* Proportion class: **adult**.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a net-mender woman, adult, slim. Outfit: indigo kimono with a fine white net pattern, a moss green obi, rolled sleeves, straw sandals. Hair/headwear: long black hair in a single braid. Small details: a small wooden net shuttle tucked in the obi. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### i04_umi — Umi (海)
*The pearl diver (ama): tends the pearl rafts; bold and laughing.* Proportion class: **adult**.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a young pearl diver (ama), adult, athletic. Outfit: a white cotton diving top and short white trousers, a red cord tied at the waist, bare feet. Hair/headwear: black hair tied up under a white headscarf. Small details: round wooden diving goggles pushed up on the headscarf. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### i05_nagi — Nagi (凪)
*The island cook: cooks with salt, seaweed and the day's catch; an old friend of the keeper.* Proportion class: **elder**.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft rounded cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (elderly person, fixed for the whole cast): exactly 4 heads tall; the head is about 25% of the total height; the head is slightly narrower than the shoulders; a slightly bent back and rounded shoulders; legs about 1.4 heads long; total height about 1.2 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: an old island cook, small and round. Outfit: a brown kimono with a white cooking apron, a dark obi, straw sandals. Hair/headwear: grey hair in a small bun with a wooden pin. Small details: a little wooden ladle hanging from the apron. Mood: warm. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### i06_hikari — Hikari (光)
*The lighthouse keeper's grandchild: came back to light the lamp again; curious, a little shy.* Proportion class: **child**.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game. Round head with soft chubby cheeks and a smooth blank face (no eyes, no nose, no mouth), full soft hair volume in a few large clumps, simple hands. Proportions (child (about 7-10 years old), fixed for the whole cast): exactly 3.8 heads tall; the head is about 26% of the total height; the head is about as wide as the shoulders; a slim small body; legs about 1.3 heads long; total height about 1.0 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age. Hand-painted look with soft flat colours in a warm earthy palette: cream, straw yellow, indigo, vermilion, moss green, warm brown. Clothes as simple volumes with few folds and painted patterns. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides and palms down, legs slightly apart, feet flat, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a child, the lighthouse keeper's grandchild, curious and a little shy. Outfit: a short indigo kimono with a white wave hem, a vermilion sash, dark leggings, straw sandals. Hair/headwear: short black hair with a small cowlick. Small details: a little brass key on a cord around the neck. Mood: shy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y25_umibozu — Umibōzu (海坊主)
*Sea spirit: a big gentle shape that rises from the waves at night; buys salt.* Proportion class: **adult**.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a gentle umibozu sea spirit, round and big, like a soft dark-blue sea monk. Outfit: no clothes, a smooth round dark-blue body that fades to sea foam at the bottom, two small round arms. Hair/headwear: a smooth bald round head with a soft white foam ring. Small details: a few tiny glowing bubbles. Mood: sleepy. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y26_ningyo — Ningyo (人魚)
*Sea spirit: a mermaid who trades sea glass for pearls.* Proportion class: **adult**.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (adult, fixed for the whole cast): exactly 4.25 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a ningyo mermaid sea spirit. Outfit: a pale teal fish tail with soft scales instead of legs, a simple short white wrap top. Hair/headwear: long wavy hair in sea-green clumps. Small details: a small pearl hair ornament. Mood: gentle. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

### y27_shiranui — Shiranui (不知火)
*Sea spirit: the lighthouse's ghost light; a little flame that guided boats before the lamp went dark.* Proportion class: **small_child**.

```
Stylized anime chibi 3D game character for a cozy Japanese countryside market game: a gentle, friendly Japanese yokai spirit, cute not scary, slightly mysterious. Round head with soft rounded cheeks and a smooth blank face (no eyes, no mouth), full soft hair or fur volume, simple hands or paws. Proportions (adult, fixed for the whole cast): about 3.5 heads tall; the head is about 24% of the total height; the head is narrower than the shoulders; an adult body with a clear waist; legs about 1.7 heads long; total height about 1.35 m in a cast where an average adult is 1.35 m. Like a soft stylized collectible figure: a round head that is big but not huge, a natural small body with visible neck, simple hands with fingers. The head is never oversized or tiny for the age.  Soft flat hand-painted colours, gentle magical feel. Clear readable silhouette, simple soft shapes, no fine detail. T-pose with arms straight out to the sides, empty hands, full body, front view, centred, plain background, no base, even flat lighting. Low-poly game asset. Character: a shiranui ghost-light spirit, tiny and round like a soft flame. Outfit: a round soft body of warm orange and gold flame shapes, two tiny arms, no legs (it floats). Hair/headwear: a flame-tip top like a little curl of fire. Small details: a faint blue glow at the base. Mood: cheerful. Avoid: realistic proportions, oversized or tiny head, square or box head, modern clothes, facial features, props held in the hands, ground or base.
```

## 10. Market events: thieves, guards and giant spirits (docs/events.md, D1109)
The owner's own Tripo models (18 Dec, `art_source/ref/new-market-events/`), copied to `art_source/characters/<id>/raw/`.
Humans get the shared rig and a painted face card (the guard Kaze: eyes only); spirits keep the face painted on the
model (no card). The giants are built at a person's size here and made huge in the game (their event data's scale).
Umibōzu (no legs, a wave for a base) and Bakekujira (a whale) have their own rigs (tools/blender/event_creatures.py).

| Id | Name | Role | Summary |
| --- | --- | --- | --- |
| `e01_guard_a` | Captain Gonzaemon (権左衛門) | Guard | A bearded samurai guard captain, calm and kind. |
| `e02_guard_b` | Kaze (風) | Guard | A young ninja guard with a headband, quick on his feet. |
| `e03_pickpocket` | Nezumi (鼠) | Thief | A scruffy boy pickpocket with a big sack and a cloth mask. |
| `e04_cat_burglar` | Koneko (子猫) | Thief | A cat-eared ninja girl who jumps over stalls. |
| `e05_master_thief` | Kitsune-kamen (狐面) | Thief | The master thief in a dark robe, a fox mask on the side of his head. |
| `e06_tanuki` | Bake-danuki (化け狸) | Thief | A tanuki trickster in a leaf hat, disguised as a customer. |
| `e07_daidarabotchi` | Daidarabotchi (ダイダラボッチ) | Giant | A mossy mountain giant with a shimenawa rope. |
| `e08_mikoshi_nyudo` | Mikoshi-nyūdō (見越し入道) | Giant | A tall gentle monk spirit who grows while he stands. |
| `e09_umibozu` | Umibōzu (海坊主) | Giant | A dark sea giant rising from a wave. |
| `e10_ogama` | Ōgama (大蝦蟇) | Giant | A giant toad with a lotus on its head. |
| `e11_yuki_nyudo` | Yuki-nyūdō (雪入道) | Giant | A snow giant in a straw hat and cape. |
| `e12_bakekujira` | Bakekujira (化け鯨) | Giant | A glowing ghost whale that floats over the town. |

### e01_guard_a — Captain Gonzaemon (権左衛門)
*Guard.* Character: a bearded samurai guard captain. Proportion class: **big_adult**. Raw: samurai character.

### e02_guard_b — Kaze (風)
*Guard.* Character: a young ninja guard boy with a headband. Proportion class: **teen**. Raw: ninja boy. Face: eyes only.

### e03_pickpocket — Nezumi (鼠)
*Thief.* Character: a scruffy boy with a sack and a cloth mask. Proportion class: **child**. Raw: wandering boy.

### e04_cat_burglar — Koneko (子猫)
*Thief.* Character: a cat-eared ninja girl. Proportion class: **teen**. Raw: cat ninja.

### e05_master_thief — Kitsune-kamen (狐面)
*Thief.* Character: a master thief in a dark robe with a fox mask. Proportion class: **adult**. Raw: masked anime character.

### e06_tanuki — Bake-danuki (化け狸)
*Thief (spirit).* Character: a round tanuki trickster. Proportion class: **big_adult**. Raw: raccoon character.

### e07_daidarabotchi — Daidarabotchi (ダイダラボッチ)
*Giant spirit.* Character: a heavy mossy mountain giant. Proportion class: **big_adult**. Raw: earth spirit.

### e08_mikoshi_nyudo — Mikoshi-nyūdō (見越し入道)
*Giant spirit.* Character: a tall thin monk spirit. Proportion class: **tall**. Raw: monk character.

### e09_umibozu — Umibōzu (海坊主)
*Giant spirit.* Character: a dark sea giant rising from a wave. Raw: sea spirit. Its own rig.

### e10_ogama — Ōgama (大蝦蟇)
*Giant spirit.* Character: a heavy round giant toad. Proportion class: **big_adult**. Raw: frog character.

### e11_yuki_nyudo — Yuki-nyūdō (雪入道)
*Giant spirit.* Character: a heavy round snow giant. Proportion class: **big_adult**. Raw: snowman character.

### e12_bakekujira — Bakekujira (化け鯨)
*Giant spirit.* Character: a glowing ghost whale. Raw: glowing whale. Its own rig.
