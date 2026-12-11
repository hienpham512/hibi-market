# HIBI Market — MVP and Roadmap

## Milestone 0 — Project init
- Godot 4.7 project, folders, autoloads, git setup, localization skeleton.
- Bring over from Hibi Town (adapted, not copied blindly): `UiStyle`, the `Audio` autoload and `SoundLibrary`, the game clock, the localization tools, the test runner.

## Milestone 1 — Look-dev (1–2 weeks)
Goal: prove the Hibi Town style in 3D before building gameplay.
- Market camera with zoom, 4-corner rotation and pan; one stall, one field, one tree, one 3D human customer and one 3D spirit (painted faces, toon shader, idle + walk).
- Check the style holds from all 4 corners and at the closest zoom.
- One stretch of river embankment with the stylized water shader (the market's identity, `world.md`).
- Toon shader with colored shadows, painted textures, leaf-card tree, shader grass.
- Full day → ōmagatoki → night cycle with lighting presets.
- Compare screenshots side by side with Hibi Town; adjust until it matches.

## Milestone 2 — Core loop MVP (offline)
In:
- 6 crops, 3 workshops, 6 products.
- 3 stores (vegetable, sweets, tea), manual + helper upgrades.
- Day humans and night spirits; coins and kitsunebi.
- Price setting per store.
- Two places: farm (fields, paddies, 3 workshops, storehouse) and market (gate + river street, 3 stores), switching with HUD plaques, Tab/F1/F2, badges and the welcome-back card (`world.md` section 13).
- Seating near food stalls; picture bubbles.
- Basic decoration mode: place, move, rotate and store decorations and stores on the grid; saved views.
- Market level and unlocks.
- Clear and rain weather.
- Save/load with offline progress.
- Japanese and English UI (other languages added before Early Access).
- Placeholder music and basic sounds.

Out: trading, seasons, market tour, Steam, festivals.

## Milestone 3 — Polish vertical slice
- Final art for the MVP content, animations, VFX, adaptive music test.
- Ōmagatoki moment fully staged.
- Photo mode.
- Steam page, trailer capture, wishlist campaign.

### Polish-03 (11 Dec 2026, D342–D360)
Done on `feature/d247-overnight`: build mode shared by every place, stores, tools with uses, farm content (plants,
pens, factories, craft table, staff roles), skills, Hibi-style plots, the farmhouse ×2 with rooms, the market ×3 with
its performance kept, the land office building, book sections, the World Map and the Mountain's first floor.
Waiting on the owner: the readings (docs/progress/2026-12-11-polish-03.md) and the endgame's first step
(docs/endgame.md). Mountain floors 2–5 and the Island stay future work (rule 9).

## Milestone 4 — Online
- Steam login, storehouse, market board trading, market tour, likes and gifts.

## Milestone 5 — Early Access
- More stores and recipes, festivals, regulars, full decoration mode, all 10 languages with native review, Steam achievements and cloud saves.

## Milestone 6 — Seasons
- Season system and the first season pack; first 2–3 seasons planned before Early Access launch.
