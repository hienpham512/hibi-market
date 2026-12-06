# HIBI Market — Handoff

Where things stand, for the next session. Keep this current.

## Now
- **Milestone 0 (project init): done**, branch `feature/m0-project-init` (pushed, not merged).
- **Milestone 1 (look-dev): first pass done**, branch `feature/m1-look-dev` (on top of M0, not pushed).
  Shots: `docs/screenshots/lookdev/` (contact sheet, `compare_hibi_town.jpg`).
  Details and honest gaps: `docs/progress/m1-look-dev.md`. Decisions D12–D19.
- `main` holds the docs and repo setup only.

## Next
- **D23/D24:** read docs/world.md (farm + waterfront market, switching) and docs/inspiration-oboro.md (inspiration only,
  never copy). Add a river embankment with the water shader to the look-dev; build environment art by
  docs/asset-pipeline.md Part B.
- **D22: characters follow docs/asset-pipeline.md.** Swap the scripted look-dev characters for CC0
  placeholders (Quaternius Universal Base Characters + Universal Animation Library) with our toon material, outline and
  painted face plane. Final characters wait for the owner's choice: artist or AI image-to-3D.
- **Owner's rule (D21): characters, spirits and animals are 3D models, not sprites.** Docs updated
  (CLAUDE.md, art-bible, animation, vfx, mvp-roadmap, hibi-town-lessons). Replace the D19 sprite
  placeholders in the look-dev scene with placeholder 3D characters (one human, one spirit).
- Owner review of M0 and of the M1 look-dev shots (is the direction right? sun following the camera?).
- Then M1 tuning toward Hibi Town's lighter, cleaner look, and the gaps in the M1 progress file.
- Milestone 2 (core loop, offline) only after the owner approves the look.

## Waiting on the owner
- Backend: Nakama + Go + PostgreSQL (reuse Hibi Town) — final yes. Until then, `LocalBackend`.
- Shipped fonts for Japanese, Chinese, Korean and Russian titles (system fonts until then).
- UI base size 960×540 (decisions D2) and the period hours (D4): fine to tune in look-dev.

## How to work here
- Art: `blender -b --factory-startup --python tools/blender/lookdev_models.py --` rebuilds the
  models; `python3 tools/paint/paint_cards.py` repaints the cards; `tools/capture_lookdev.sh`
  re-renders the look-dev shots.
- Run tests with `tools/run_tests.sh` only (synced copy; never headless in the main folder while
  the editor is open). After adding scripts, copy the generated `.uid` files back from the copy.
- After adding player-facing text: `python3 tools/localization/update_po.py`, then fill the empty
  `msgstr` in `locale/*.po`.
- Git LFS is set up (`.gitattributes`); hooks live in `.git/hooks` (this repo overrides the
  global husky `core.hooksPath`). A fresh clone needs `git lfs install` once.
