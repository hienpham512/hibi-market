# HIBI Market — UI and Localization

## UI style
- Start from Hibi Town's design system (`kayba/hibi-town/src/ui/widgets/ui_style.gd`, `docs/ui_style.md`): warm wood frame, cream inside, 18 px rounded corners, soft shadow, ribbon headers, round red ✕, chunky bouncy buttons.
- Give it a Japanese skin: washi paper texture on the cream, ink-brush icons, hanko (stamp) accents, vermilion highlights.
- Every window and button gets its look from one `UiStyle` class; never style widgets one by one.
- Minimal HUD: coins, kitsunebi, market level, clock/weather, menu.

## UI rules (proven in Hibi Town)
- Button kinds by colour: primary green, buy yellow, info blue, cancel red, default cream with a wood edge.
- Each button has a darker lip; pressed = sink + squash + bounce; disabled = grey with its reason shown; gold focus ring for keyboard.
- Every click gives feedback (squash + soft sound); rewards fly to their counters; loading shows a spinner.
- Accessibility: contrast ≥ 4.5:1, a text-size setting, never colour alone, Reduce motion turns off bounces and flights.
- Text never cut off with "…": labels grow or wrap (Japanese and English lengths differ a lot).
- Hay Day is a style and UX reference only: never copy its art, icons, fonts or logos.

## Main screens
1. Title screen (save slots: main market + active season)
2. Farm view (plant, harvest, workshops)
3. Market view (stores, customers, decoration mode)
4. Store panel (stock, price, display, hours, upgrade)
5. Storehouse (蔵) and market board (trading)
6. Market tour (other players' markets)
7. Season scroll (reward track)
8. Regulars book (常連さん帳)
9. Settings (language, audio, display, controls)

## Fonts
- Japanese: M PLUS Rounded 1c (or similar rounded font) for UI; a brush-style font only for titles and signs.
- Latin and Vietnamese: Baloo 2 (titles, numbers) and Nunito (body), as in Hibi Town (SIL OFL; both cover every Vietnamese diacritic).
- Russian: Baloo 2 has no Cyrillic, so titles need a rounded fallback with Cyrillic; check Nunito's Cyrillic for body text.
- Korean: a rounded Hangul font (for example NanumSquare Round); M PLUS has no Hangul.
- Chinese: a matching rounded font; subset CJK and Hangul fonts to the characters actually used (Hibi Town's `subset_cjk_fonts.py`).
- Godot font fallbacks per language; check glyph coverage for every language with a test.
- Test the longest languages (German, Russian) for wrapping, and CJK for line breaks.

## Languages at launch (10)
| Language | Code | Why |
| --- | --- | --- |
| English | en | default, largest Steam audience |
| Japanese | ja | the game's identity |
| Simplified Chinese | zh_CN | one of Steam's largest audiences |
| Korean | ko | strong cozy-game audience |
| French | fr | owner's country; Hibi Town translation exists |
| German | de | large PC market |
| Spanish (Spain) | es | Spain and Latin America |
| Italian | it | same set as Oboro no Ichi |
| Russian | ru | large Steam audience |
| Vietnamese | vi | Hibi Town translation exists |

- The first nine match Oboro no Ichi's languages; Vietnamese is added.
- Later candidates: Portuguese (Brazil) and Traditional Chinese (Hibi Town already has both).
- On Steam, tick "Interface" and "Subtitles" only; the game has no voice acting, so not "Full audio".
- The game has no dialogue, so the text volume is small (UI, items, stores, customers, seasons), which keeps translation cheap.
- Reuse Hibi Town's translations and glossary where the words are the same (coins, crops, UI buttons).
- Native-speaker review before launch, at least for Japanese, Chinese and Korean; then the others.

## Localization (Hibi Town's proven setup)
- Godot TranslationServer with gettext `.po` files in `locale/`; **keys are the English texts** (no separate key names); auto-translate on Labels and Buttons.
- Texts with values: `tr("You have %d · %s") % [...]`; translations keep the same placeholders (a test checks).
- Item names inside sentences use `get_display_name()`; never build sentences from pieces.
- Reuse Hibi Town's tools: `update_po.py` (finds new texts), `build_common.py`, `check_glossary.py`, `subset_cjk_fonts.py`.
- A test fails while any translation is empty.
- Language follows the device/browser on first start, with a manual choice in Settings.
- Item and character names: Japanese names kept in romaji in English, with a short description.
- Native speakers review Japanese and Chinese before launch.

## Input
- Mouse first; keyboard shortcuts for common actions; controller support later (Steam Deck friendly).
