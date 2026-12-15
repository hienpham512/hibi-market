# Mountain clearing (D772), 15 Dec 2026

The owner: the mountain becomes a place to clear, area by area, with the clearing tools; nothing grows back; each area
hides a chest and has its own rare animal; a Mountain permit from the town hall opens the next area; the goal is the
whole mountain cleared. Chose: hold to clear; 3×3 areas (deed + Town level); cleared areas get the old gathering spots
back; Gathering helpers chip in slowly.

## Built and checked (461 tests pass; pictures on a copy of the owner's save)
- `src/features/mountain/mountain_clear_rules.gd` (MountainClear): areas, objects drawn from the area's number (away from
  the mountain's own scenery), swings (the player's pace ~5/s checked), clearing (one tool use, finds), the chest (under
  one object), the rare animal (half cleared, once a game day, the net), opening an area (beside a cleared one, a
  permit, Town level 6/8/…/20), the permit at the town hall (1500 coins, 6 kokorozuke, 10 planks, 6 rope, 12 stone,
  15 minutes). Saved in `GameState.mountain`.
- `src/features/mountain/mountain_view.gd` (MountainView): objects of open areas and their neighbours only (for the Mac),
  the chest, the animal, a sign on a closed area beside a cleared one, gathering spots hidden until their area is
  cleared (the rule refuses them too: `area_uncleared`), the progress ring while holding, the object sinking when cleared.
- GamePlay: hold starts at the press (clicks are on release), swings sent every 0.4 s; chest opens as a reward pack
  ("A chest hidden on the mountain"); the area card (Open / Town hall); the town hall's Mountain permits tab; Gathering
  helpers spend half their turns on the mountain (25 swings a turn, with the player's tools).
- `data/items/mountain_permit.tres` (kept: never shelved or sold); its picture is the land deed's for now.
- `tests/unit/test_mountain_clear.gd`.

## Checked
- 235 objects shown (the open area and its four neighbours), 50–55 fps on the copy; the ground covered (one object every
  3.3 m, 10% bare), the path and the man-made pieces kept clear; the natural scenery hidden where objects stand, back once
  an area is cleared. The hold ring (40%) over an object. docs/screenshots/d772_*.png (local only).
- Not yet seen: the chest, the rare animal and the closed-area sign in a picture (they need an area half or fully
  cleared); the owner's own feel of holding (5 swings a second; a big tree a minute).

## Later / nits
- The permit's own picture (now the land deed's).
- The progress ring is text dots on a Label3D; a drawn ring would look better.
- Helpers clear without walking to the mountain.

## To run when the game is closed (D794)
Cards showing another model's picture (the owner: "the icon doesn't match the object; check all the others"): the Inari
shrine (it showed the small shrine's picture) and the 48 keepsakes (all one generic picture). Their own pictures, from
their own models:

    SKIP_BUILD=1 tools/capture_icons.sh catalog_inari_shrine,catalog_keepsake_c01_hana,catalog_keepsake_c02_kenta,catalog_keepsake_c03_mio,catalog_keepsake_c04_fumi,catalog_keepsake_c05_genzo,catalog_keepsake_c06_yui,catalog_keepsake_c07_sota,catalog_keepsake_c08_tetsu,catalog_keepsake_c09_kaito,catalog_keepsake_c10_sakura,catalog_keepsake_c11_ren,catalog_keepsake_c12_daichi,catalog_keepsake_c13_akane,catalog_keepsake_c14_shun,catalog_keepsake_c15_chiyo,catalog_keepsake_c16_haru,catalog_keepsake_c17_kotaro,catalog_keepsake_c18_nao,catalog_keepsake_c19_midori,catalog_keepsake_c20_riku,catalog_keepsake_c21_emi,catalog_keepsake_c22_goro,catalog_keepsake_c23_asa,catalog_keepsake_c24_yoshi,catalog_keepsake_y01_kitsune_lady,catalog_keepsake_y02_kitsune_kit,catalog_keepsake_y03_tanuki,catalog_keepsake_y04_bakeneko,catalog_keepsake_y05_nekomata,catalog_keepsake_y06_tsuru,catalog_keepsake_y07_tengu,catalog_keepsake_y08_moon_rabbit,catalog_keepsake_y09_kamaitachi,catalog_keepsake_y10_mujina,catalog_keepsake_y11_kame,catalog_keepsake_y12_komainu,catalog_keepsake_y13_kappa,catalog_keepsake_y14_zashiki,catalog_keepsake_y15_yuki,catalog_keepsake_y16_chochin,catalog_keepsake_y17_karakasa,catalog_keepsake_y18_ittan,catalog_keepsake_y19_hitotsume,catalog_keepsake_y20_kodama,catalog_keepsake_y21_amabie,catalog_keepsake_y22_ao_oni,catalog_keepsake_y23_aka_oni,catalog_keepsake_y24_nurarihyon
