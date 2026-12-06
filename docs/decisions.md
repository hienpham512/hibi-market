# HIBI Market — Decisions

Every decision that shapes a system, newest last. Search here before changing a system.
Format: date · what · why · (who decided).

## 2026-12-06 — Milestone 0 (project init)

**D1. Godot 4.7.2, Forward+, GDScript with static typing.** Untyped declarations are warnings
(`project.godot`). PC/Steam first, so Forward+ (Hibi Town uses Compatibility for Web and phones).
(From CLAUDE.md.)

**D2. UI base resolution 960×540, `canvas_items` stretch, window 1600×900.** Hibi Town's UiStyle
numbers were made for 640×360; at 960×540 they read at about two-thirds of Hibi Town's size on the
same screen, which suits a mouse on PC. 3D is rendered at the window's full resolution regardless.
Tunable in look-dev (Milestone 1). (Claude, to review with the owner.)

**D3. Two clocks, never mixed.** `GameClock` (autoload) is the time of day only: looks, music,
which customers come. `UtcClock` (a class, replaceable in tests) is "now" in UTC seconds for every
real timer (start + duration). (CLAUDE.md rule 5; docs/tech-architecture.md.)

**D4. Game clock = Hibi Town's.** 1 real second = 1 game minute, same epoch (Monday 2026-01-05 00:00
UTC, game minute 360 at the epoch), eased re-syncs (400 ms per second, snap above 2 minutes).
Periods from docs/lighting.md: night 19–5, dawn 5–7, morning 7–11, afternoon 11–16, golden hour
16–18, ōmagatoki 18–19. Spirits shop at night. One consequence: the day count is large
(day 20,136 in December 2026), so the HUD should not show it (Hibi Town hides it too); the
placeholder boot screen still does. (Claude; periods to tune in look-dev.)

**D5. Backend: an interface with a local implementation.** `BackendService` → `LocalBackend` now;
a Nakama RPC service later, pending the owner's yes. Every request carries a request id; the local
authority applies each id once and replays the stored answer on a retry, as the server will.
Gameplay and UI only call `await Backend.submit(...)`. (CLAUDE.md rule 6.)

**D6. Saves: one JSON file per slot** (`user://saves/<slot>.json`: `main`, later one per season),
`{version, saved_at, data}`, written to a temporary file and renamed. Old versions are migrated one
step at a time; migrations are never edited once released. Saves from a newer game are refused.
(docs/tech-architecture.md, "Saving".)

**D7. Localization: gettext `.po` files, English text as keys, loaded directly.** No compiled
`.translation` files yet (Hibi Town added them later for size; not needed at this text volume).
Texts are found explicitly by `tools/localization/update_po.py`: `tr()`, `GameLanguage.t()`,
`UiStyle.label/title/button()`, and any string on a line ending in `# i18n`. The game's name
"HIBI Market" is never translated. A device set to Traditional Chinese gets English until
Traditional Chinese is offered (not Simplified Chinese). Translations made in M0 are machine-made
and need native review before launch. (docs/ui-localization.md.)

**D8. CJK fonts: the system's fonts for now.** Baloo 2 and Nunito (from Hibi Town, SIL OFL) have no
Japanese, Chinese or Korean glyphs. Until the game's own fonts are chosen (docs: M PLUS Rounded 1c
for Japanese, a rounded Hangul font, a rounded Chinese font), `body_font.tres` and
`title_font.tres` fall back to system fonts: Hiragino Maru Gothic / Hiragino Sans GB / Apple SD
Gothic Neo on the Mac; Yu Gothic, Microsoft YaHei, Malgun Gothic on Windows; Noto CJK on Linux.
PingFang SC is left out: Godot 4.7.2 fails to load it on macOS. `tests/unit/test_fonts.gd` checks
every translated character has a glyph. (Claude; the owner picks the shipped fonts.)

**D9. No project-wide custom font in `project.godot`.** It made the very first import of a fresh
clone report errors (the font is read before it is imported). `UiStyle.install_theme()` sets the
same font when the game starts. (Claude.)

**D10. Audio buses Master → Music, Ambient, SFX, UI.** Defaults Master 80 %, Music 50 %, SFX 70 %
(Hibi Town's lessons); Ambient and UI 70 % (Claude's choice). Sound ids starting with `ui_` play on
the UI bus. Hibi Town's area music, night variants and seasonal themes are not brought over; music
is chosen by id (`Audio.play_music(&"...")`). (docs/music-sound.md.)

**D11. Tests run only in a synced copy.** `tools/run_tests.sh` checks translations, rsyncs the
project to `~/.cache/hibi-market-test-copy` (or `$HIBI_TEST_COPY`), imports and runs
`tests/run_tests.gd` there, never in the main folder. The `.uid` and `.import` files Godot
generates in the copy are copied back and committed (they are small and keep resource ids stable).
Tests can declare expected engine warnings (`expect_error`) and wait by real time
(`wait_until`), since one headless frame can jump a whole engine timer. (CLAUDE.md workflow 6.)
