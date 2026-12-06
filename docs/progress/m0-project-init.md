# Milestone 0 — Project init

Branch: `feature/m0-project-init` (from `main`). Started and finished 2026-12-06.
Roadmap: docs/mvp-roadmap.md, "Milestone 0".

## Done
- Godot 4.7 project: `project.godot` (Forward+, 960×540 UI base, 10 locales), audio bus layout,
  placeholder icon, folders (`src/autoload`, `src/core`, `src/features`, `src/ui`, `src/main`,
  `data`, `locale`, `assets`, `tests`, `tools`).
- Autoloads (the only five): `EventBus`, `GameClock`, `SaveSystem`, `Audio`, `Backend`.
- Brought over from Hibi Town, adapted (not copied):
  - `UiStyle` + `UiMotion` (wood frame, cream, 18 px corners, button kinds, theme, Reduce
    motion, Large text) with vermilion accents.
  - `Audio` autoload + `SoundLibrary` (crossfades, 70 ms cooldown, 8 voices, saved volumes,
    quiet quit), plus an Ambient loop and a UI bus.
  - Game clock (`GameClock`, time of day) + `UtcClock` (real timers).
  - Localization: `GameLanguage` (10 languages), `.po` files, `tools/localization/update_po.py`.
  - Test runner (`tests/run_tests.gd`, `tests/test_case.gd`).
- `Backend` interface with a local implementation (request ids, one apply per id, replay).
- `SaveSystem`: versioned JSON slots, safe writes, migrations.
- Boot scene: placeholder title card with the live clock, in the player's language.
- `tools/run_tests.sh`: translation check + synced copy + import + tests.
- Fonts: Baloo 2 and Nunito (OFL) from Hibi Town; system CJK fallbacks (docs/decisions.md D8).

## How to test
1. `tools/run_tests.sh` → `66 passed, 0 failed` (checks translations first).
2. Open the project in Godot 4.7 and press Play: a cream title card, "HIBI Market", a tagline,
   and a vermilion ribbon with the day, period and time updating every second.
3. Language check: Settings UI does not exist yet; to see Japanese, call
   `GameLanguage.set_language("ja")` (saved on the device) or set the OS language.

## Verified
- 66 unit tests pass, 3 full runs in a row plus 8 runs of the audio suite (one test was flaky
  and was fixed: it waited on an engine timer).
- A fresh clone imports with no errors or warnings.
- The boot screen renders in English and in Japanese (movie-writer frames checked by eye).

## Not done / open
- **Shipped CJK fonts** (M PLUS Rounded 1c etc.) and Hibi Town's `subset_cjk_fonts.py`: waiting
  for the owner's font choice. Until then, system fonts.
- **`check_glossary.py`**: no glossary yet; bring it over with the first real content.
- **Russian titles**: Baloo 2 has no Cyrillic (checked), so Russian titles currently use the
  first system fallback (Hiragino Maru Gothic on the Mac). Nunito covers Russian body text, and
  both fonts cover Vietnamese. A rounded Cyrillic title font is still to choose
  (docs/ui-localization.md).
- **Not run on Windows yet**: the system-font fallback names for Windows are untested.
- **Translations are machine-made** (9 short texts); native review before launch.
- **Day count on the boot screen** is large (D4); the real HUD should not show it.
- Online backend (Nakama), GodotSteam, camera, art: later milestones by design.
