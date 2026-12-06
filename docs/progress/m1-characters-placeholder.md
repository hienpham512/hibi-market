# Milestone 1 — 3D placeholder characters (asset-pipeline route A)

Branch `feature/m1-look-dev`. Decisions D21, D22, D35. Requested by the owner on 2026-12-06 (parked once on
`wip/m1-cc0-characters`, finished here).

## Done
- Customer: Quaternius Universal Base Character (female) + Hair_Buns; idle and walk from the Universal Animation
  Library (same skeleton). Flat palette colours by region (robe, obi, skin, tabi), outline shell, flattened face under
  a painted face plane. 5,796 triangles (budget 6k), 65 bones.
- Fox spirit: Quaternius Fox (CC0, Poly Pizza), recoloured white with cream and dark tips, outline, face plane with
  the fox atlas; idle and walk; floats 15 cm at night. 1,968 triangles, 51 bones.
- Expression atlases (4 x 2: neutral, blink, happy, surprised, sleepy, worried, talking a/b), drafts painted in code.
- `MarketCharacter`: idle/walk AnimationTree, looping paths, face expressions and blinking, chibi proportions, size,
  day/night presence, float, contact shadow. Sprite placeholders, the sprite shader and `character_tint` removed.
- Build bug found by the budget test: solidify rim faces and missing outline slots doubled the triangles and left
  shell faces in body colours; fixed (rims off, outline in every offset slot).
- Tests: 106 pass (rig and animations, face plane, budgets, expressions and blink, paths, day/night, proportions).
- Shots 24-27 (customer by day from two corners, fox at night from two corners);
  `docs/screenshots/lookdev/compare/characters_3d_placeholders.jpg`.

## Honest gaps
- Off-style, as the pipeline doc expects of route A: the base body is a realistic adult in a form-fitting "robe";
  even with the bigger head it reads as a bodysuit, not a chibi in a yukata. The bangs hide much of the face plane
  at game zoom. The region colouring leaves a jagged obi edge.
- No browse/buy/wave animations yet (only idle and walk); no appear/disappear sparkle for the spirit.
- Final characters need route B (AI image-to-3D from concept art) or C (an artist): the owner's choice.
