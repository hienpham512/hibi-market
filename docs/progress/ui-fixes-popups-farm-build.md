# The owner's fixes of 8 Dec: pop-ups, farming by hovering, build mode's layout (D85)

Branch `feature/ui-fixes-popups-farm-build` (from `feature/v3-phase3-day-record`).

## Done
- GameHud.close_popups + closers; ActionPanel / ActionBubble / Customer Book / build catalogue / game menu / place
  switch use it. Bubble buttons close the bubble; deliver, give, fill and upgrade close their pop-up.
- GamePlay.hold_overlays; _show_overlay waits for it.
- GamePlay: `held`, hold(), empty_hands(), fits_held(), use_held(), _hover_farm(), the held badge.
- MarketBuilder: the slim bar, the catalogue window (its own layer over the HUD), More tools, the placing chip.
- Translations for the new words (9 languages).
- Demo: `--ui-fixes-demo=<dir> --new-game`; screenshots docs/screenshots/ui_fixes/ (f01–f08). The build, phase 0
  and playtest demos rerun clean.

## Notes
- Hovering needs a mouse; on a touch screen a drag from a field would do the same (not built: PC first).
- The catalogue window is see-through like the other lantern-night windows; a darker shade is one number if wanted.
