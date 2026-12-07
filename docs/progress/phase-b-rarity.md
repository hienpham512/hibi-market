# Phase B — customer rarity (owner's request 7 Dec, `docs/requests/2026-12-07-cast-objects-rarity.md`)

Branch `feature/phase-b-rarity`. Decision D61. Data and look only; spawn logic (weights, conditions, atmosphere
shift) is Milestone 2.

## What is in
- **Data** (D61): `data/rarity/<tier>.tres` (`RarityTier`: colour, badge, arrival, aura, share, spend, tips, gifts) and
  `data/customers/<id>.tres` for the 48 customers (`CustomerProfile` + `CustomerConditions`: tier, night, regular,
  conditions, favourite goods, visit limit, book hint, first-visit gift), written by
  `tools/data/customers_from_doc.py` from `docs/rarity.md`. Tier counts as the doc: 11/14/10/7/5/1.
- **Look** (`src/features/customers/rarity/`): one entry point `CustomerRarity.present(profile, character,
  ArrivalContext)` adds the tier's name plate (badge + name; Mythic gold edge, Legendary glow), the idle aura (Mythic,
  Legendary) and plays the arrival: Uncommon leaves, Rare blue sparkle, Epic sparkles + chime, Mythic petals (day) or
  fox fire (spirits) + sound with nearby customers turning to look, Legendary gold column, music dip, lanterns
  brighten, a short skippable camera hint and a toast. Sounds are generated placeholder bells until real files exist.
- **Customer Book mock-up** (`src/features/customers/book/`): day / night tabs, 48 portrait cards in the tier colours
  (portraits in `assets/textures/portraits/`), silhouettes + hints for undiscovered, completion per tier, a detail
  page (visits, favourites found, hint, story cards placeholder).
- **Debug scene** `src/features/lookdev/rarity_test.tscn` (F6): the market with a list of the 48 customers in tier
  colours; spawn any one or a random one of a tier (it walks in with its arrival, buys, leaves); morning / golden /
  night; B opens the Book. `-- --rarity-capture=<dir>` takes the checkpoint pictures.
- Translations: book hints, tier names, Book and debug texts in all languages (`update_po --check` passes).

## Shots (checkpoint ★ B)
`docs/screenshots/rarity/`: arrivals_*.png and arrivals_sheet (each tier), book_day, book_night, book_detail,
book_undiscovered, scene_arrivals.jpg and checkpoint/ (the debug scene, one customer of each tier, and the Book).

## Tests
`tools/run_tests.sh`: 156 passed, 1 failed (the old `test_placeholders_within_budget`, known since Milestone 1).

## Honest gaps
- No real sounds yet (generated bells); nobody has heard them (captures have no audio).
- The Legendary camera-hint skip is unit-tested only.
- Favourite goods are ids; no goods data yet (economy, Milestone 2).
- The Book loads all 48 character models through the profiles (fine for a mock-up).

## Cast fix rounds on this branch (D62)
Two rounds of the owner's review after A3: shoulders near the neck, faces at 80% of the head, no measured arm slope,
props on the characters, Kurobane's wings, Amabie's swim, brows and mouths. Left for later (the owner, 7 Dec:
"faces can be fixed after, let's move on"): Akane's white paper hair tie turns cream and pokes out by her shoulder
(it's in Tripo's model: cut it or keep it white?), Kame's beard keeps Tripo's patchy paint, a few grey slivers of
Kurobane's sleeve lining follow the body, Ponkichi's coat panels swing wide.
