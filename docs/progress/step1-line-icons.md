# Step 1 of the owner's plan (7 Dec): the line icons (D76, D78)

Branch `feature/line-icons`. The owner's plan: icons → market build mode → timed orders → day-end report →
decorations draw customers → the farm's waters → boats and ships; stop after each step with screenshots.

## Done
- 178 line icons (assets/ui/icons/line, `python3 tools/ui/line_icons.py`), IconGlow shader, Icons.line /
  line_texture / glow_material, states and tier colours.
- Every interface icon swapped to the line icons; full art (assets/ui/art/items, 256 px, `tools/capture_icons.sh`)
  only where one thing is looked at.
- Review sheets: `docs/screenshots/icons/` (day and night, 24/32/64 px, the states); in the game:
  `line_icons_in_game.jpg`. The sheet tool: `res://src/ui/icons/line_icon_sheet.tscn`.
- Test: `tests/unit/test_icons.gd` (both levels for every id, white strokes on the 64 grid, the interface set).

## Honest notes
- The four town homes share one house shape, and the lantern shop and the izakaya one lantern; fences of different
  kinds share the fence shape (walls have their own). Distinct shapes can be drawn later if wanted.
- 3D markers over fields and stalls use the line icon in warm cream without the shader glow (Sprite3D).
- The Customer Book's own buttons still use its older style.
