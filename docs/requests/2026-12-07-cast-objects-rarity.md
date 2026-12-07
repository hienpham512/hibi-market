# Request (owner, 7 Dec 2026): finish the cast, build the world objects, add customer rarity

Read first: `CLAUDE.md`, `HANDOFF.md`, `docs/cast.md`, `docs/faces.md`, `docs/rarity.md`, `docs/object-prompts.md`,
`docs/asset-pipeline.md`, `docs/art-bible.md`, `docs/world.md`, `docs/inspiration-oboro.md`, decisions up to D55.
Work in phases. **Stop at each checkpoint (★) and show the owner screenshots before continuing.**

---

## Phase A — the rest of the cast (62 characters)
All raw models are in `art_source/characters/<id>/raw/<id>_raw.glb`. The 24 day customers are done (rounds 1–5).
Remaining: 12 sellers (s01–s12), 6 farm workers (f01–f06), 6 special (x01–x06), 24 spirits (y01–y24),
8 helpers (h01–h08), 6 animals (a01–a06).

1. Process each group with the same pipeline as the day customers (D46–D53): orientation, class height, head-bone
   correction, palette repaint, our toon material, rig and animations, character data in `data/characters/<id>.tres`.
2. **Faces:** write each character's face into `docs/faces.md` (same table format as the day customers) from its
   personality in `cast.md`, then paint it in the approved style (round 5 look). Special cases:
   - animal spirits: the painted face sits on the muzzle/face area; keep animal features (fox, cat, tanuki, rabbit…);
   - Ichi (y19): one big eye; Chochin (y16): one big mouth in the paper; Karakasa (y17): one eye;
     Ittan-momen (y18): two small dot eyes; Kodama (y20): two dot eyes and a tiny mouth;
   - the Lantern Ferryman (x06): no face, only a soft glow inside the hood;
   - Nurarihyon (y24): calm old face on his tall head;
   - helpers and animals: simple cute faces (dot or bean eyes, tiny mouth) that still blink.
3. Spirits get their effects (`vfx.md`): glow, slight transparency (zashiki-warashi), frost (Yuki), fox fire
   (Lady Byakko), floating (Ittan-momen, Kodama).
4. Animations per type from `asset-pipeline.md` 6.5 (sellers: idle behind the counter, serve, call out, wave;
   farm workers: their work loops; spirits: float/glide, signature move; helpers: hop, work; animals: idle, walk,
   react).

★ **Checkpoint A1:** after the 12 sellers + 6 farm workers: line-up and face sheet.
★ **Checkpoint A2:** after the 24 spirits + 6 special: line-up (night), face sheet, a short clip of each signature move.
★ **Checkpoint A3:** after helpers + animals.

---

## Phase B — customer rarity (data and look, no full gameplay yet)
1. Add rarity, conditions, favourite goods, visit limits and book hints to every customer's `.tres` from
   `docs/rarity.md`.
2. Arrival effects per tier (`rarity.md` §1) and name-plate colours; an idle aura for Mythic and Legendary.
3. A debug view in the look-dev: spawn any customer with their arrival effect, and a Customer Book page mock-up
   (portrait card per tier colour, silhouette for undiscovered).
4. Spawn logic itself (weights, conditions, atmosphere shift) is built in Milestone 2; write its tests then.

★ **Checkpoint B:** video or screenshots of each tier's arrival and the book mock-up.

---

## Phase C — world objects built by Claude Code (not Tripo)
The owner decided (D55) **not** to spend Tripo credits on the 125 objects. Build them yourself:
1. Use `docs/object-prompts.md` as the **spec list**: every entry's prompt text is the description of what to build
   (shape, materials, colours, details), with its polycount and final budget.
2. Build with the scripted Blender kit (`tools/blender/`), extended with Hibi Town's toon-kit shape helpers
   (asset-pipeline §14): chunky cozy proportions, bevelled boxes, thick posts, deep eaves, slight hand-made lean,
   detail painted not modelled, painted cards for foliage, food piles, noren and signs (§15).
3. **Match the cast:** objects must sit naturally next to the approved characters: same palette, same soft
   collectible-figure finish, same toon material and lighting; compare every object beside 2–3 characters.
4. **Oboro no Ichi = mood only** (`inspiration-oboro.md`, D24): use the written atmosphere goals (lantern-lit,
   lived-in stalls with steam and seats, water everywhere, calm drifting life) and make it our own. Do not look for,
   download, trace or reproduce its images, designs, layouts or UI.
5. Reference first (asset-pipeline §14): each object needs a reference image in `art_source/env/<id>/ref/` (real
   Japanese buildings and objects, public-domain prints such as the ones already used for the stall, or the owner's
   sketches). Record sources in the ref README and `LICENSES.md`.
6. Visual check on every object: default camera, 4 corners, closest zoom, day and night (asset-pipeline §19).
7. Order (MVP first):
   1. the three MVP stores lv1–lv4 (vegetable, sweets, tea), the market gate, river-street pieces (embankment,
      railing, steps), lanterns, benches and seating;
   2. the MVP farm: sweets kitchen, tea roaster, tofu press (lv1–lv3), kura storehouse, fields/paddy edges,
      water wheel, well, farmhouse;
   3. nature set (keyaki, sakura, willow, pine, bamboo, tea bushes, rocks), water objects (rowboat, lantern boat,
      floating lantern, mooring post);
   4. the rest of the stores, landmarks (bridge, tea house on stilts, islet shrine), decorations, seasonal items,
      food and goods props.
   Hero pieces (gate, bridge, shrine, farmhouse, final store levels) get extra care and an owner review.

★ **Checkpoint C1:** the three MVP stores at all levels beside the cast, day and night.
★ **Checkpoint C2:** the MVP farm set.
★ **Checkpoint C3:** nature + water; then batches of ~20 objects per review.

If an object can't reach the quality bar with scripts (statues, komainu, lucky cat, pottery, food), list it; the
owner may generate only those with Tripo.

---

## Always
- One progress file per phase in `docs/progress/`; decisions in `docs/decisions.md` (next number after the last);
  keep `HANDOFF.md` current; commit on a branch per phase; don't merge or push without the owner's yes.
- Never import, export or run headless tests in the main folder while the Godot editor is open.
- Budgets from `asset-pipeline.md`; licences in `LICENSES.md`.
