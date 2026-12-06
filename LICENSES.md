# HIBI Market — Third-party files

Every file not made for this project, with its source and licence (docs/asset-pipeline.md).
Placeholders and references never ship without a decision in `docs/decisions.md`.

## Shipped with the game

| File | What | Source | Licence | Added |
| --- | --- | --- | --- | --- |
| `assets/fonts/ui/baloo2.ttf` | Baloo 2 (UI titles) | From Hibi Town (Google Fonts, Ek Type) | SIL OFL 1.1 (`assets/fonts/ui/OFL_Baloo2.txt`) | 2026-12-06 |
| `assets/fonts/ui/nunito.ttf` | Nunito (UI body) | From Hibi Town (Google Fonts, Vernon Adams et al.) | SIL OFL 1.1 (`assets/fonts/ui/OFL_Nunito.txt`) | 2026-12-06 |

## Placeholders (not for release)

| File | What | Source | Licence | Added |
| --- | --- | --- | --- | --- |
| `assets/models/char_customer_male.glb`, `char_customer_female.glb`, `spirit_kitsune.glb` (skeleton and animations only) | Shapes, faces and patterns made for this project (D39, `tools/blender/round_characters.py`); the skeleton (Rig_Medium, from KayKit *Adventurers*) and the idle and walk (KayKit *Character Animations*) are KayKit's | https://kaylousberg.itch.io/kaykit-adventurers and https://kaylousberg.itch.io/kaykit-character-animations (Kay Lousberg) | CC0 1.0 (rig, animations) | 2026-12-06 |
| `assets/models/spirit_kitsune_fox_placeholder.glb` | The kitsune's fox form (D36): Quaternius *Fox* (Ultimate Animated Animal pack), recoloured white, face plane added | https://poly.pizza/m/Bc97C66HKi (Quaternius) | CC0 1.0 | 2026-12-06 |
| `assets/textures/faces/*.png`, `assets/textures/patterns/*.png` | Expression atlases and fabric patterns painted in code by Claude Code | this project | the owner's | 2026-12-06 |

## References (study only, never in the game; `art_source/` is outside the Godot project)

| File | What | Source | Author | Licence | Added |
| --- | --- | --- | --- | --- | --- |
| `art_source/env/stall_sweets/ref/utamaro_sushi_yatai_1786.png` | A sushi stall in Nihonbashi, *Ehon Edo-suzume* (1786) | https://commons.wikimedia.org/wiki/File:Sushi_yatai_(stall).png | Kitagawa Utamaro | Public domain | 2026-12-06 |
| `art_source/env/stall_sweets/ref/edo_soba_yatai_03.jpg` | Edo soba stall, museum reconstruction | https://commons.wikimedia.org/wiki/File:Japanese_Edo_Soba_Yatai_03.jpg | DryPot | CC BY 2.5 | 2026-12-06 |
| `art_source/env/stall_sweets/ref/edo_soba_yatai_01.jpg` | The same stall's shelves | https://commons.wikimedia.org/wiki/File:Japanese_Edo_Soba_Yatai_01.jpg | DryPot | CC BY 2.5 | 2026-12-06 |
| `art_source/characters/customer_male/ref/owner_ref_male_villager.png` | The owner's male reference (a screenshot) | given by the owner | unknown | unknown: study only | 2026-12-06 |
| `art_source/characters/customer_female/ref/owner_ref_female_kimono.png` | The owner's female reference (a stock image with a pngtree watermark) | given by the owner | pngtree | not ours: study only | 2026-12-06 |
