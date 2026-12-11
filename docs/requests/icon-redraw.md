# Icons to redraw (polish-01 item 29)

Status: **done for the full art (D301, 11 Dec)**: groups 1–5 redrawn, group 6 re-rendered; group 7 (line icons) kept
as the simple level. Don't hold up other work for it (the owner, 11 Dec).

The owner: "the current icons look like a different game". The full-art icons were made with the old market kit
(`tools/blender/item_icons.py`: chunky toy shapes, flat colours, every edge rounded by `toy_smooth`) and rendered by
`src/ui/icons/icon_capture.gd`. The world is now soft stylized-realistic (D115, `docs/art-bible.md`): textured
materials, warm layered light, real parts. Every icon below gets redrawn to match that world; the rule is in
`docs/art-bible.md` ("Icons match the world").

How (a suggestion for whoever picks it up): the same pipeline, with the world's look: real proportions and parts
(veined leaves, grain on wood, a fish's fins and scales painted), the world's textured materials instead of flat
colours, no `toy_smooth`, the world's morning light in the capture. One test sheet of 8 first (rice, daikon, dango,
ayu, wood, fertilizer, coin, storehouse) for the owner's yes, then the rest.

## 1. Goods and materials — full art (`assets/ui/art/items/<id>.png`), 98
Crops, fruit, fish, products, materials and tools from `data/items`:
  `aburaage`, `ancient_tea`, `anko`, `axe`, `ayu`, `ayu_zushi`, `azuki`, `bamboo`, `bamboo_shoot`, `black_soybean`
  `cabbage`, `carp`, `carp_kabayaki`, `castella`, `chestnut`, `clam_soup`, `cow_feed`, `cucumber`, `daikon`, `dango`
  `dashi`, `edamame`, `egg`, `eggplant`, `golden_rice`, `green_tea`, `grilled_ayu`, `gyoza`, `hojicha`, `houtou`
  `iburigakko`, `ichigo_daifuku`, `imo_yokan`, `inari`, `kabocha`, `kabutomushi`, `kakigori`, `kitsune_udon`, `kunsei_tamago`, `kuwa`
  `land_deed`, `matcha`, `matcha_latte`, `matsutake`, `mikan`, `milk`, `miso`, `mochi`, `nail`, `napa_cabbage`
  `noodle_dough`, `nori`, `norimaki`, `oden`, `okonomiyaki`, `onigiri`, `persimmon`, `pickaxe`, `plank`, `purin`
  `purple_carrot`, `rice`, `rope`, `sakura_leaf`, `saw`, `senbei`, `sesame`, `sesame_tea`, `shijimi`, `smoked_ayu`
  `smoked_carp`, `soy_sauce`, `soybeans`, `stone`, `strawberry`, `sweet_potato`, `tai`, `tai_nigiri`, `tai_shioyaki`, `taiyaki`
  `tako`, `takoyaki`, `tamagoyaki`, `tea_leaves`, `tempura`, `tofu`, `tsukimi_udon`, `udon`, `ume`, `umeboshi`
  `watermelon`, `wheat`, `white_strawberry`, `wood`, `yaki_onigiri`, `yomogi`, `yusura`, `yuzu`

## 2. Farm items — full art, 5
  `cleaning_tool`, `fertilizer`, `fish_trap`, `net`, `sapling`

## 3. Currencies — full art and the font glyphs (`CurrencyGlyphs`), 3
  `coin`, `kitsunebi`, `kokorozuke`
After redrawing, rebuild the glyph fonts (D279) so amounts show the new pictures.

## 4. Lost belongings — full art, 8
  `lost_bell`, `lost_charm`, `lost_comb`, `lost_fan`, `lost_letter`, `lost_pipe`, `lost_pouch`, `lost_scarf`

## 5. HUD and menu pictures — full art, 15
  `storehouse`, `shop`, `build`, `book`, `goals`, `orders`, `settings`, `lantern`, `home`, `person`
  `heart`, `star`, `clock`, `sickle`, `seed_bag`

## 6. Shop pictures of decorations and stalls (`catalog_*`), 84, and town buildings (`town_*`), 34
These are renders of the world's own models, so they already use its materials. Check each against the world; re-render
(not redraw) the ones whose model changed since: `tools/capture_icons.sh <ids>`.
  `catalog_andon`, `catalog_azalea_bush_a`, `catalog_bamboo`, `catalog_barrel_pile_a`, `catalog_bench_felt`, `catalog_bench_shogi_red_a`
  `catalog_bench_stone_a`, `catalog_bench_wood`, `catalog_border_stones_a`, `catalog_crate_pile_a`, `catalog_daruma_stand_a`, `catalog_fence_bamboo_a`
  `catalog_fence_bamboo_tall_a`, `catalog_fence_plaster_wall_a`, `catalog_fence_stone_wall_a`, `catalog_fence_wood_a`, `catalog_flowerbed_a`, `catalog_flowerbed_b`
  `catalog_gate_small_a`, `catalog_grass_tall_a`, `catalog_handcart_a`, `catalog_hedge_box_a`, `catalog_hydrangea_bush_a`, `catalog_jizo_statue_a`
  `catalog_keyaki`, `catalog_koi_pond_a`, `catalog_lantern_post`, `catalog_lantern_string_a`, `catalog_lotus_patch_a`, `catalog_maneki_signboard_a`
  `catalog_nobori_banner_a`, `catalog_nobori_banner_b`, `catalog_nobori_banner_c`, `catalog_notice_board`, `catalog_pavilion`, `catalog_pine`
  `catalog_planter_wood_a`, `catalog_pot_cluster_a`, `catalog_pot_plant_a`, `catalog_pot_plant_b`, `catalog_rain_barrel_a`, `catalog_rocks`
  `catalog_sakura`, `catalog_shrine_mini_a`, `catalog_stall_fans_kites`, `catalog_stall_flowers`, `catalog_stall_fortune`, `catalog_stall_goldfish`
  `catalog_stall_masks`, `catalog_stall_oden`, `catalog_stall_pottery`, `catalog_stall_sake`, `catalog_stall_sushi`, `catalog_stall_taiyaki`
  `catalog_stall_takoyaki`, `catalog_stall_yakitori`, `catalog_stepping_stones_a`, `catalog_stone_lantern_small_a`, `catalog_stone_lantern_tall_a`, `catalog_store_charm`
  `catalog_store_fishmonger`, `catalog_store_lantern`, `catalog_store_tofu`, `catalog_store_umbrella`, `catalog_tea_row`, `catalog_tile_brick_a`
  `catalog_tile_cobble_a`, `catalog_tile_grass_a`, `catalog_tile_gravel_a`, `catalog_tile_stone_a`, `catalog_tile_wood_a`, `catalog_toro`
  `catalog_town_dango_shop`, `catalog_town_izakaya`, `catalog_town_noodle_shop`, `catalog_tree_ginkgo_a`, `catalog_tree_maple_a`, `catalog_tree_persimmon_a`
  `catalog_tree_plum_a`, `catalog_tree_small_round_a`, `catalog_tsukubai_a`, `catalog_well`, `catalog_willow`, `catalog_wind_chime_stand_a`
  `town_charm_shop`, `town_dango_cafe`, `town_fans_kites`, `town_fishmonger`, `town_flowers`, `town_fortune`
  `town_goldfish`, `town_gyoza`, `town_home_machiya_a`, `town_home_machiya_b`, `town_home_machiya_c`, `town_home_machiya_d`
  `town_izakaya`, `town_kakigori`, `town_lantern_shop`, `town_lot`, `town_masks`, `town_noodle`
  `town_oden`, `town_okonomiyaki`, `town_pottery`, `town_ryokan`, `town_sake`, `town_sento`
  `town_sushi`, `town_sweets_store`, `town_taiyaki_stall`, `town_takoyaki`, `town_tea_store`, `town_tempura`
  `town_tofu_shop`, `town_umbrella`, `town_vegetable_store`, `town_yakitori`

## 7. Line icons (level 1, `assets/ui/icons/line/<id>.svg`), 294
White outline icons on the 64 grid (the dock, tabs, small lists). They are a separate, simpler level (D76); restyle
them only if the owner wants them to match too. Besides one per item above, these:
  `atmosphere`, `bell`, `blueprint`, `boat_stall`, `book`, `bridge`, `build`, `bundle`, `camera`, `category_decor`
  `category_ground`, `category_restaurant`, `category_service`, `check`, `clock`, `close`, `cloud`, `coin`, `copy`, `day`
  `daynight`, `dirt_path`, `eye`, `eye_off`, `farm`, `fish`, `goals`, `guard`, `heart`, `herbs`
  `hoe`, `home`, `house_in`, `kitsunebi`, `kokorozuke`, `land`, `land_office`, `lantern`, `lock`, `market`
  `medal`, `menu`, `moon`, `move`, `news`, `orders`, `overlay`, `paste`, `person`, `pier`
  `plus`, `rain`, `redo`, `road`, `rotate`, `sapling`, `scroll`, `seed_bag`, `seed_rare`, `settings`
  `ship`, `shop`, `sickle`, `star`, `store_piece`, `storehouse`, `tier_common`, `tier_epic`, `tier_legendary`, `tier_mythic`
  `tier_rare`, `tier_uncommon`, `undo`
