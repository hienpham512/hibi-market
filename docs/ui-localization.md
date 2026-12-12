# HIBI Market — UI and Localization

## UI style
- Start from Hibi Town's design system (`kayba/hibi-town/src/ui/widgets/ui_style.gd`, `docs/ui_style.md`): warm wood frame, cream inside, 18 px rounded corners, soft shadow, ribbon headers, round red ✕, chunky bouncy buttons.
- Give it a Japanese skin: washi paper texture on the cream, ink-brush icons, hanko (stamp) accents, vermilion highlights.
- Every window and button gets its look from one `UiStyle` class; never style widgets one by one.
- Minimal HUD: coins, kitsunebi, town level, clock/weather, menu.

## Icons: two levels (D76)
The owner, 7 Dec: "All the icons in the game need to be simple, minimized like Oboro with just the outline glowing for
the simple icon; for the details, still show full art." Oboro no Ichi is the mood reference only (D24): draw our own.

### Level 1 — simple glowing line icons (everywhere in the interface)
**Used for:** the HUD (coins 銭, kitsunebi 狐火, level, day, clock, weather), the bottom button row, build-mode
tools and categories, action bubbles over fields, workshops and stalls, customers' order bubbles, patience rings,
picture bubbles (wants and moods), map and overlay markers, notifications, the place switch, menus and settings.

**Style:**
- **Outline only**, one continuous weight, rounded caps and joins; no fill (at most a 10% tint inside).
- **Minimal:** the fewest strokes that still read (a fish is a body, a tail and an eye; a lantern is an oval with a top
  and bottom rim). Same visual weight across the whole set.
- **Soft glow** around the stroke, like lantern light on paper: a warm outer glow (2–4 px at 64 px size).
- **One colour per state:**
  | State | Line | Glow |
  | --- | --- | --- |
  | Default | warm ink brown on light paper panels; cream on dark/night backgrounds | soft warm gold, low |
  | Hover / focus | same | brighter gold |
  | Active / selected | gold | strong warm gold |
  | Disabled | 40% opacity | none |
  | Alert / needs attention | vermilion | soft vermilion pulse (none with Reduce motion) |
  | Rarity (customers, rewards) | the tier colour (`rarity.md`) | same colour, stronger for Mythic and Legendary |
- **Grid and sizes:** drawn on a 64 px grid with a 4 px safe margin; stroke 3 px at 64 px (2 px at 32 px);
  shown at 24, 32, 48 or 64 px; never below 24 px.
- **Production:** SVG sources in `assets/ui/icons/line/<name>.svg`, drawn as white strokes; colour and glow come from
  one `IconGlow` shader/material in Godot (so states, night mode and rarity colours need no extra files).
- Every item and action has a line icon: crops, fish, dishes, tools, buildings, decorations, currencies, weather, tiers.
- Readability test: every icon recognisable at 24 px and at night; a sheet of all icons is reviewed before shipping.

### Level 2 — full art (details)
**Used for:** item detail cards and tooltips, the shop and build catalogue (large tiles), the storehouse detail view,
order cards when opened, the Customer Book (portrait cards), recipe and workshop windows, the day-end report's
highlights, rewards and unlock pop-ups, the story scenes.

**Style:** the full painted illustration in the game's gouache style (art bible): colour, light, texture; items
painted at 256 or 512 px (`assets/ui/art/items/<id>.png`), customers as portrait cards in their tier frame.

### Rules
- **Small and many = line icon; one thing looked at closely = full art.**
- Every item id has both: `line/<id>.svg` and `art/items/<id>.png`; a test checks that none is missing.
- Numbers sit next to line icons in the body font; no text labels where an icon is clear (labels in tooltips).
- The two levels share the same silhouettes, so the line icon is a simplified trace of the full art's shape.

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

### Polish-01 additions (11 Dec)
- The place plaques: 森 Forest · 畑 Farm · 市 Market (Japanese keeps the kanji; other languages the word only); the
  Forest's plaque shows only on the farm and in the forest (D292).
- The farm's build mode bar (D291): Place… bottom left, Cancel and Done bottom right; the dock steps aside.
- Every purchase, sale and trade goes through one confirmation card (D280); currencies are always pictures (D279).
- Shop windows with a keeper: Tama's farm store, Iwao's tool shop (tabs Tools, Farming items, Clearing).

## Fonts (polish-04 #7, D372)
- The game ships its own fonts (SIL OFL, `assets/fonts/ui/`, their OFL texts beside them); no language borrows the
  computer's. `UiFonts` sets the two shared fonts (`UiStyle.BODY_FONT`, `TITLE_FONT`) for the look and the language.
- **Chosen look, "maru": M PLUS Rounded 1c** (Medium for the body, ExtraBold for titles): a soft round Japanese
  gothic that also covers Latin with every Vietnamese diacritic and Cyrillic, so English, French, German, Spanish,
  Italian, Russian, Vietnamese and Japanese all share one face. Its digits are clear and even (numbers stay readable:
  polish-01 #3).
- Other looks kept for the owner to pick (`UiFonts.LOOKS`, device setting `display/font_look`): "kiwi" (Kiwi Maru
  titles, a soft round mincho, with the M PLUS body) and "zen" (Zen Maru Gothic). Comparison picture:
  docs/screenshots/polish04/h4_font_options.jpg.
- Chinese: **Noto Sans SC** at weight 500 is the base while the game is in Chinese (so shared hanzi take their Chinese
  shapes), subset to the translations plus GB 2312's 3,755 commonest hanzi. Korean: **Gowun Dodum** (a soft Hangul)
  is the base in Korean, subset to the translations plus KS X 1001's 2,350 syllables. Titles in both get a touch of
  embolden. Every look falls back to M PLUS, then Gowun Dodum, then Noto Sans SC.
- `tools/localization/subset_cjk_fonts.py` downloads (builds/font_cache, not committed) and writes the subsets; run it
  after translating. `test_fonts.gd` checks every translated character in every look and language.
- Signs keep Yuji Syuku (a brush font) for the place names.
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

## HUD top cards (polish-02, D334–D335)
"Together" means one card: the level and the money share one card top left, the day, time and weather, today's
special, the customers and the bell share one card top right, their parts sections divided by a faint line. Both sit
in one wrapping row: small, and when the screen is too narrow the right card drops to a second line instead of
covering the left. Catalogue cards are bigger (88 px pictures, four to a row) with the "i" details button everywhere.

## Polish-03 UI notes (D352–D358)

- The farmhouse shows no text inside (only why a piece can't stand somewhere); its bar adds Lights on / off and Make it
  bigger.
- The land office's map is a painted map in a lacquered frame: names on cream slips, wooden price tags, vermilion
  seals, a legend under it (LandMap).
- The World Map: place names on cream slips, "You are here" in vermilion, a card with Travel; Esc or M closes it.

## Polish-04 UI rules (D361–D364)
- One input gate: while the mouse is anywhere over a pop-up (its labels and gaps too), the world gets no hover, click,
  wheel or tooltip (`ModalGate.pointer_over_ui`).
- Buttons never change size: hover brightens, a press dims. Captioned buttons are fixed cells: the button at the top,
  a label area two lines high under it (the words shrink, then an ellipsis); catalogue cards the same.
- Name plates over people wrap into two lines at most before they shrink; the plate is sized from the real text.
- Rush is one fixed button everywhere (filled lightning, price, currency picture).

