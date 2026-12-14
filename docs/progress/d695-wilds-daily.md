# D695 — The forest and the mountain, new every day

**Asked:** "make the forest and the mountain better, more interesting to play; check Stardew Valley, how it draws players".

**Done:**
- `src/features/wilds/wilds_rules.gd`: requests `wilds_new` (once a game day), `wilds_pick`, `wilds_dig` (needs a shovel,
  uses one), `wilds_chest`, `wilds_kodama`. Seasonal forage, rare finds, dig loot (koban and land deeds rarely).
- `src/features/wilds/wilds_view.gd`: forage pictures on glowing rings, twitching mounds, the chest, the kodama.
- `GamePlay._wilds_tick` (every second in the forest or on the mountain) and `_wilds_click`; `GameState.wilds` saved.
- Translations in all 9 languages; `tests/unit/test_wilds.gd` (4 tests).

**How to test:** go to the forest or the mountain: glowing finds lie about; click one to pick it; with a shovel click a
mound; look for the gold-ringed chest (forest or mountain) and, 2 days in 3, the kodama in the forest.
Probe: `tools/smoke/wilds_shot.gd` (on a copy of the owner's save).

**Not yet:** a hover tooltip for the finds (the meta is set; the hover system doesn't read it); the kodama has no talk
line or animation beyond bobbing; the chest is built from boxes, not a modelled asset.
