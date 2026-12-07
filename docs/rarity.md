# HIBI Market — Customer Rarity

Every customer (the 24 day customers and the 24 spirit night customers in `cast.md`) has a **rarity tier**. Rarity
decides how often a customer appears and under which conditions, what they pay and give, and how special their
arrival feels. It drives the **Customer Book (お客さま図鑑)**: collecting every visitor is a long-term goal.

**Rarity is never bought.** HIBI Market is premium: no gacha, no paid lures, no real-money boosts. Players attract
rarer customers by playing: atmosphere, decorations, stocking favourite goods, opening stores, time, weather,
seasons and festivals.

## 1. Tiers
| Tier | Japanese | Name plate / card colour | Arrival | Base share of visits* |
| --- | --- | --- | --- | --- |
| Common | 並 | cream | normal | 50% |
| Uncommon | 稀 | moss green | a small leaf swirl | 25% |
| Rare | 珍 | indigo blue | a soft blue sparkle | 13% |
| Epic | 秘 | plum purple | sparkles + a chime | 7% |
| Mythic | 幻 | vermilion with gold edge | petals or fox fire + a special sound; nearby customers turn to look | 4% |
| Legendary | 伝説 | gold with a glow | the music dips, lanterns brighten, a short camera hint (skippable) and a toast on screen | 1% |

*Shares among customers whose conditions are met at that moment. Atmosphere shifts the shares toward rarer tiers
(section 3).

## 2. What rarity changes
| | Common → Legendary |
| --- | --- |
| Spending | price tolerance and basket size grow by tier (×1.0, ×1.15, ×1.3, ×1.5, ×1.8, ×2.5 of normal spend) |
| Tips | Rare and above may leave a tip; Mythic and Legendary always do |
| Gifts | Rare+: chance of a gift (seeds, a recipe, a decoration blueprint, kitsunebi); Legendary: a unique decoration on the first visit |
| Story | Regulars (any tier) have story cards; Epic+ non-regulars have one short card each |
| Book | first meeting fills their page (silhouette before); visit count, favourite goods discovered by serving them |
| Visit limits | Epic: once per in-game day max; Mythic: about once per real-time day when conditions hold; Legendary: at most once per real-time week |
| VFX polish | Mythic and Legendary get extra arrival VFX and an idle aura (`vfx.md`) |

Day customers pay coins (銭); spirits pay kitsunebi (狐火) and some coins.

## 3. Attracting rarer customers
> Decorations carry **attraction tags** (lantern, water, flowers, shrine, fox, cats, festive, calm, sweets, nature,
> moon, snow) and districts have atmosphere stars; each customer likes some tags. Placing a decoration shows which
> customers it draws; themed **decoration sets** give a strong draw (`game-flow.md` section 11).

- **Atmosphere (雰囲気)** of the area: each level shifts 2–3% of the Common share up into the higher tiers.
- **Favourite goods in stock:** each customer has 2–3 favourites; having them in stock raises that customer's chance.
- **Signature decorations:** some customers are drawn by specific decorations (e.g. kitsune statues for the fox
  spirits, a koi pond for the kappa).
- **Conditions:** time of day, weather, season, festival, moon phase, unlocked zone or store.
- **No pity timers, no paid items.** The Customer Book shows hints for undiscovered customers ("comes on rainy
  afternoons", "loves lanterns by the water").

## 4. Day customers (24)
| Id | Name | Tier | Conditions / hints | Favourite goods |
| --- | --- | --- | --- | --- |
| c02_kenta | Kenta | Common | any day, afternoons | dango, ramune |
| c03_mio | Mio | Common | any day, with family | dango, mochi |
| c04_fumi | Grandma Fumi | Common | mornings | daikon, tofu |
| c06_yui | Yui | Common | mornings | vegetables, tofu |
| c07_sota | Sota | Common | after school (afternoon) | onigiri, grilled fish |
| c20_riku | Riku | Common | noon (lunch break) | soba, tea |
| c21_emi | Emi | Common | afternoons, more during festivals | sweets, festival food |
| c01_hana | Hana | Uncommon | after school | sweets, tea |
| c09_kaito | Kaito | Uncommon | when the bridge is open (travellers) | bulk vegetables, rice |
| c10_sakura | Sakura | Uncommon | clear weather, river views | tea, dango |
| c11_ren | Ren | Uncommon | evenings near the bridge | noodles, tea |
| c12_daichi | Daichi | Uncommon | after building or upgrading something | onigiri, soba |
| c14_shun | Shun | Uncommon | mornings | tofu, tea |
| c16_haru | Haru | Uncommon | travellers' days (ferry) | onigiri, tea |
| c22_goro | Goro | Uncommon | cold or rainy days | hot food, tea |
| c13_akane | Akane | Rare | festival days and shrine decorations | sweets as offerings |
| c15_chiyo | Chiyo | Rare | **only when it rains** | tea, wagashi |
| c05_genzo | Grandpa Genzo | Rare (regular) | mornings at the tea house | green tea, matcha |
| c08_tetsu | Old Tetsu | Rare (regular) | mornings by the river (needs the fishmonger) | grilled fish, tea |
| c17_kotaro | Kotaro | Rare (regular) | noon, big appetite | soba, mochi |
| c18_nao | Nao | Epic (regular) | evenings at the tea house, moon nights | matcha, wagashi |
| c19_midori | Midori-sensei | Epic (regular) | afternoons, high atmosphere | tea, tofu |
| c23_asa | Little Asa | Epic (regular) | mornings, errands | vegetables, rice |
| c24_yoshi | Yoshi | Mythic (regular) | foggy mornings, top atmosphere | sweets he has never tried |

## 5. Night customers — spirits (24)
| Id | Name | Tier | Conditions / hints | Favourite goods |
| --- | --- | --- | --- | --- |
| y13_kappa | Kappa-kun | Common | river nights | cucumbers, soba |
| y16_chochin | Chochin | Common | any night, lanterns placed | sweets |
| y17_karakasa | Karakasa | Common | rainy nights more often | dango |
| y20_kodama | Kodama | Common | nights with many trees/plants | tea, mochi |
| y02_kitsune_kit | Konta | Uncommon | kitsune statues help | fried tofu |
| y04_bakeneko | Tama-neko | Uncommon | needs the fishmonger | fish |
| y09_kamaitachi | Hayate | Uncommon | windy nights | onigiri |
| y10_mujina | Old Mujina | Uncommon | late night, benches placed | tea |
| y18_ittan | Ittan-momen | Uncommon | breezy nights | sweets |
| y19_hitotsume | Ichi | Uncommon | any night | tofu |
| y03_tanuki | Ponkichi | Rare | haggles; tanuki statue helps | sake lees, grilled fish |
| y07_tengu | Kurobane | Rare | mountain mist nights | soba |
| y12_komainu | Koma | Rare | shrine decorations | rice, mochi |
| y14_zashiki | Zashiki-warashi | Rare | high atmosphere; brings luck to the store she visits (bonus sales for the night) | old-fashioned sweets |
| y23_aka_oni | Akko | Rare | Setsubun festival more often | beans, sweets |
| y05_nekomata | Old Mother Nekomata | Epic | late night, cats' favourite spots | fish, tea |
| y06_tsuru | Tsuru | Epic | clear cold nights by the lake | rice, tea |
| y11_kame | Grandfather Kame | Epic | needs the pier | seaweed snacks, tea |
| y22_ao_oni | Ao | Epic | after Akko has visited 5 times | big portions |
| y01_kitsune_lady | Lady Byakko | Mythic | kitsune statues + fried tofu in stock + high atmosphere | fried tofu (aburaage) |
| y08_moon_rabbit | Usagi | Mythic | **full moon only** | mochi, tsukimi dango |
| y15_yuki | Yuki | Mythic | **winter, snowy nights** | kakigori, cold sweets |
| y21_amabie | Amabie | Mythic | needs the beach; stormy or rainy seasons | fish, tea |
| y24_nurarihyon | Nurarihyon | Legendary | islet shrine open + top atmosphere + every store type open | the finest tea and sweets |

Special characters, sellers, farm workers, helpers and animals have no rarity (they are not customers).

## 6. Customer Book (お客さま図鑑)
- One page per customer: portrait card in the tier colour, name, tier, visits, favourite goods found, story cards.
- Undiscovered: silhouette + one hint line.
- Completion rewards per tier and per group (decorations, titles), never currency packs.
- Shown on the market tour as a completion percentage.

## 7. Data
Each customer has a profile, `data/customers/<id>.tres` (`CustomerProfile`, pointing at its character data; D61:
kept apart from `data/characters/<id>.tres`, which the art pipeline rewrites), with: `tier` (a `RarityTier`,
`data/rarity/<tier>.tres`), `conditions` (time, weather, season, moon, festival, zone/store
needs, decoration tags, atmosphere minimum), `favourite_goods`, `visit_limit`, `book_hint` (translated).
Spawn logic reads these; numbers live in data so balance needs no code (`economy.md`).
