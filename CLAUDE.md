# HIBI Market — Project Guide for Claude Code

## What this game is
HIBI Market is a cozy farm + market management game for PC (Steam), a sister game to Hibi Town.
It mixes Hay Day (farm → products → orders, player trading) with a Japanese spirit market:
humans shop by day, spirits (妖怪) by night. The player owns a farm in the hills and a market on the water (river, lake and beach), two places they switch between at any time, seen from a Hay Day-style camera they can zoom, pan and rotate.
No character customization. A fixed hero can walk the map in third person (Walk, V; D578); the overhead camera stays the main view.

- Premium, buy once. No real-money currency, no gacha, no betting, no pay-to-win.
- Japanese-styled UI; 10 languages: English, Japanese, Simplified Chinese, Korean, French, German, Spanish, Italian, Russian, Vietnamese.
- Sound and feel match Hibi Town. Art (D115, the owner 9 Dec): soft stylized-realistic 3D — textured materials, warm
  layered light, lush plants — at the quality of the owner's Oboro no Ichi reference (never copied); see `docs/art-bible.md`.

## Read the right doc before each kind of task
| Task | Read first |
| --- | --- |
| Anything (first session) | `docs/gdd.md`, `docs/mvp-roadmap.md`, `docs/hibi-town-lessons.md` |
| The farm and the market (places, switching, zones, water) | `docs/world.md` |
| Mood and feel references (Oboro no Ichi: inspiration only, never copy) | `docs/inspiration-oboro.md` |
| Art, models, shaders, textures | `docs/art-bible.md` |
| Making any 3D art: characters, buildings, props, nature, water | `docs/asset-pipeline.md` + `docs/art-bible.md` |
| The cast: every character, role, personality and Tripo prompt | `docs/cast.md` |
| Faces: shared style and each character's face | `docs/faces.md` |
| Customer rarity, conditions, Customer Book | `docs/rarity.md` |
| **Game flow (current): orders, day-end report, waters, boats, decorations → customers, town building** | `docs/game-flow-v5.md` (the market never closes; older v1–v4 flows in git history) |
| Generating NPCs with Tripo (settings, first test, cleanup) | `docs/npc-prompts.md` |
| Generating buildings, props, nature, decorations with Tripo | `docs/object-prompts.md` |
| Generating animals and bugs with Tripo (the cow/hen/shiba style) | `docs/animal-prompts.md` |
| Lighting, time of day, weather | `docs/lighting.md` |
| Animation | `docs/animation.md` |
| Particles and effects | `docs/vfx.md` |
| Music and sound | `docs/music-sound.md` |
| UI, fonts, translations | `docs/ui-localization.md` |
| Prices, recipes, trading rules | `docs/economy.md` |
| Seasons | `docs/seasons.md` |
| Code structure, saving, server | `docs/tech-architecture.md` |

Hibi Town's repo (`~/Documents/GitHub/work/kayba/hibi-town`) is the reference for proven code and tools
(UI style, audio, localization, game clock, server). Read from it; never change it from this project.

## Tech stack
- Godot 4.7, GDScript with static typing everywhere. Forward+ renderer.
- 3D world; camera with zoom, pan, 4-corner rotation (free in decoration/photo mode) and saved views; characters, spirits and animals are 3D chibi models with painted faces, same shader as the world, no outlines (D56).
- Blender → glTF (.glb).
- GodotSteam (achievements, cloud saves, login).
- Backend: Nakama + Go + PostgreSQL, reusing Hibi Town's server modules (pending the owner's final yes; until then, everything online sits behind an interface with a local implementation).

## Architecture rules
1. Feature folders `src/features/<feature>/`; UI in `src/ui/` is a view only; content in `data/` as `.tres`.
2. Adding content (crop, recipe, store, decoration, season) never requires code.
3. Few small autoloads (EventBus, GameClock, SaveSystem, Audio, Backend); gameplay rules never live in autoloads.
4. Signals between systems, named in past tense.
5. Timers are UTC timestamps (start + duration), never frame counts and never the in-game clock.
6. Anything that grants currency, items or unlocks is a request → validated result, with a request id.
7. Success sounds and animations only after an action is accepted.
8. No character customization, gambling or real-money currency, ever.
9. Do not build future milestones early.

## Workflow
1. Inspect the project, explain the plan, list the files to change.
2. Implement only the requested task; run the tests.
3. Report changed files, how to test, and unfinished work honestly. Never claim something works without testing it.
4. Record decisions in `docs/decisions.md`; one progress file per task in `docs/progress/`; keep `HANDOFF.md` current.
5. Work on a branch; don't merge or push without the owner's yes.
6. Tests and probes run directly in the project (`tools/run_tests.sh`, Godot on the project); no synced copy needed (the owner, 20 Dec 2026). `HIBI_USE_COPY=1` still runs them in the copy. Probes pass `-- --no-save`.
7. Never commit keys or `.env` files; never print passwords. No helper agents (they slow the Mac).

## Repo rules
- Mac is the main dev machine; the Windows PC tests Windows builds and Steam.
- `.godot/` ignored; line endings LF (`.gitattributes`); large binaries via Git LFS.
- Small, focused commits.
