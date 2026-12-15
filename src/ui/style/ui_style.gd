class_name UiStyle
extends RefCounted
## HIBI Market's one UI look (docs/ui-localization.md, "UI style"). Started
## from Hibi Town's design system (its src/ui/widgets/ui_style.gd and
## docs/ui_style.md): warm wood frames round cream insides, 18 px rounded
## corners, soft shadows, ribbon headers, chunky pill buttons in kinds with a
## darker lip that squashes when pressed, a round red close button. All
## drawn in code (StyleBoxFlat), so it stays crisp at any size.
##
## Japanese skin (vermilion accents now; washi texture, ink-brush icons and
## hanko stamps arrive with the painted UI art). Every window and button
## gets its look from here; never style widgets one by one.
##
## Sizes are for the 960x540 base resolution (project.godot; canvas_items
## stretch scales them to the window).

## Text and colours on cream.
const TEXT: Color = Color("5a3a1e")
const MUTED: Color = Color("8a6848")
const TITLE: Color = Color("7a3e18")
const ERROR: Color = Color("c8402a")
const GOOD: Color = Color("3a8a2a")
const ACCENT: Color = Color("d8780e")
## Japanese skin: vermilion (朱色) for highlights, stamps and ribbons.
const VERMILION: Color = Color("d8452e")
## Night currency, kitsunebi (狐火): a pale blue-white flame.
const KITSUNEBI: Color = Color("6fb4e8")
const BAR_BACK: Color = Color("e8d4a8")
## Text drawn over the world: cream with a dark outline.
const WORLD_TEXT: Color = Color("fff8e6")
const OUTLINE: Color = Color(0.17, 0.12, 0.08)

## Materials: wood frame, cream (washi) inside. Never pure white or black.
const WOOD: Color = Color("a86a36")
const WOOD_DARK: Color = Color("6e4220")
const WOOD_LIGHT: Color = Color("d49a5a")
const CREAM: Color = Color("fff6dc")
const CREAM_DEEP: Color = Color("f6e4b8")
const HONEY: Color = Color("e0b878")

## Window corner radius (docs/ui-localization.md: 18 px rounded corners).
const WINDOW_RADIUS: int = 18

## Button kinds: [face, lip, text]. Primary green, buy yellow, info blue,
## cancel red, default cream with a wood edge.
const KINDS: Dictionary[StringName, Array] = {
	&"default": [Color("fff2d0"), Color("c8945a"), Color("5a3a1e")],
	&"primary": [Color("78c850"), Color("3e8a28"), Color("fff8e6")],
	&"buy": [Color("ffc83a"), Color("c88a14"), Color("6a3e0e")],
	&"info": [Color("58b8ec"), Color("2a78b0"), Color("fff8e6")],
	&"cancel": [Color("ec604a"), Color("a83226"), Color("fff8e6")],
}
const DISABLED_FACE: Color = Color("d8d0c0")
const DISABLED_LIP: Color = Color("a8a090")
const DISABLED_TEXT: Color = Color("8a8070")
const FOCUS_RING: Color = Color("ffd23a")

## The kind a button gets from its (English) words, so main actions are
## coloured without per-window code (kind() can still set another).
const AUTO_KINDS: Dictionary[StringName, Array] = {
	&"buy": ["Buy", "Upgrade", "Unlock", "Expand"],
	&"primary": ["Confirm", "Yes", "OK", "Done", "Start", "Collect", "Harvest", "Plant", "Sell", "Make", "Place", "Save"],
	&"info": ["Info", "Details", "Help"],
	&"cancel": ["Cancel", "No", "Close", "Delete", "Remove"],
}

## Settings > Large text: every label and button made here is this much bigger.
const LARGE_TEXT_SCALE: float = 1.15
const LARGE_TEXT_KEY: String = "large_text"
static var large_text: bool = false
static var _text_loaded: bool = false
static var _theme_installed: bool = false

const TITLE_FONT: FontVariation = preload("res://assets/fonts/ui/title_font.tres")
const BODY_FONT: FontVariation = preload("res://assets/fonts/ui/body_font.tres")


static func is_large_text() -> bool:
	if not _text_loaded:
		_text_loaded = true
		large_text = bool(DeviceSettings.get_value(UiMotion.settings_path, UiMotion.SECTION, LARGE_TEXT_KEY, false))
	return large_text


static func set_large_text(value: bool) -> void:
	_text_loaded = true
	large_text = value
	DeviceSettings.set_value(UiMotion.settings_path, UiMotion.SECTION, LARGE_TEXT_KEY, value)


## A font size with the Large text setting applied.
static func text_size(size: int) -> int:
	return roundi(size * LARGE_TEXT_SCALE) if is_large_text() else size


## A card or section inside a window: deeper cream, a thin honey border.
static func panel(background: Color = CREAM_DEEP, radius: int = 10, margin: float = 8.0) -> StyleBoxFlat:
	if night:  # (D189: no cream left in the game: the lantern-night panel)
		return UiPanel.style(&"small", Vector4(margin + 2, margin, margin + 2, margin))
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = HONEY
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	style.anti_aliasing = true
	style.shadow_color = Color(0.35, 0.2, 0.08, 0.18)
	style.shadow_size = 2
	style.shadow_offset = Vector2(0, 2)
	return style


## A window's frame: warm wood (thicker along the bottom, like a slab) round
## a cream inside, 18 px corners, a soft drop shadow.
static func window_frame(margin: float = 10.0) -> StyleBoxFlat:
	if night:
		return UiPanel.style(&"sheet", Vector4(margin + 6, margin + 4, margin + 6, margin + 6))
	var style := StyleBoxFlat.new()
	style.bg_color = CREAM
	style.border_color = WOOD
	style.set_border_width_all(5)
	style.border_width_bottom = 7
	style.set_corner_radius_all(WINDOW_RADIUS)
	style.set_content_margin_all(margin + 3.0)
	style.content_margin_bottom = margin + 5.0
	style.anti_aliasing = true
	style.shadow_color = Color(0.2, 0.1, 0.04, 0.35)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 5)
	return style


## A popup's or speech bubble's frame: cream in a thinner wood frame.
static func popup_frame(margin: float = 8.0) -> StyleBoxFlat:
	if night:
		return UiPanel.style(&"small", Vector4(margin + 4, margin + 2, margin + 4, margin + 4))
	var style := panel(CREAM, 16, margin)
	style.border_color = WOOD
	style.set_border_width_all(3)
	style.border_width_bottom = 5
	style.shadow_color = Color(0.2, 0.1, 0.04, 0.3)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 3)
	return style


## A soft see-through pill behind text drawn over the world (the clock),
## so it reads on grass, wood and snow alike.
static func world_pill() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.24, 0.14, 0.06, 0.42)
	style.set_corner_radius_all(10)
	style.content_margin_left = 7.0
	style.content_margin_right = 7.0
	style.content_margin_top = 1.0
	style.content_margin_bottom = 2.0
	style.anti_aliasing = true
	return style


## A ribbon for a section header: a coloured band with rounded ends
## (vermilion by default: the Japanese skin).
static func ribbon(colour: Color = VERMILION) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.border_color = colour.darkened(0.3)
	style.border_width_bottom = 3
	style.set_corner_radius_all(10)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 2.0
	style.content_margin_bottom = 4.0
	style.anti_aliasing = true
	return style


## One state of a button of a kind: a rounded pill face with a darker lip
## along its bottom; pressed, the face sinks onto the lip; disabled, grey.
static func button_box(state: StringName, margin: float = 6.0, button_kind: StringName = &"default") -> StyleBoxFlat:
	var colours: Array = KINDS.get(button_kind, KINDS[&"default"])
	var face: Color = colours[0]
	var style := StyleBoxFlat.new()
	style.anti_aliasing = true
	style.set_corner_radius_all(14)
	style.border_color = colours[1]
	style.set_border_width_all(2)
	style.border_width_bottom = 5
	style.set_content_margin_all(margin)
	style.content_margin_left = margin + 4.0
	style.content_margin_right = margin + 4.0
	style.content_margin_bottom = maxf(margin - 2.0, 1.0)
	style.shadow_color = Color(0.25, 0.14, 0.06, 0.22)
	style.shadow_size = 2
	style.shadow_offset = Vector2(0, 2)
	match state:
		&"hover":
			face = face.lightened(0.08)
		&"pressed":
			face = face.darkened(0.06)
			style.border_width_bottom = 2
			style.border_width_top = 4
			style.shadow_size = 0
		&"disabled":
			face = DISABLED_FACE
			style.border_color = DISABLED_LIP
	style.bg_color = face
	return style


## Gives a button the shared look: a pill of its kind, lighter on hover,
## sunk when pressed, grey when disabled, a gold ring on keyboard focus.
static func style_button(node: Button, margin: float = 6.0, button_kind: StringName = &"") -> Button:
	if button_kind == &"":
		button_kind = node.get_meta(&"ui_kind", &"default")
	node.set_meta(&"ui_kind", button_kind)
	if night:  # (D189, the owner: "many places still use Hibi Town's button layout": the game's own night button)
		return _night_style(node, button_kind)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		node.add_theme_stylebox_override(state, button_box(state, margin, button_kind))
	node.add_theme_stylebox_override(&"hover_pressed", button_box(&"pressed", margin, button_kind))
	node.add_theme_stylebox_override(&"focus", focus_ring())
	var colours: Array = KINDS.get(button_kind, KINDS[&"default"])
	var text: Color = colours[2]
	for colour: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		node.add_theme_color_override(colour, text)
	node.add_theme_color_override(&"font_disabled_color", DISABLED_TEXT)
	node.add_theme_color_override(&"font_outline_color", colours[1])
	node.add_theme_constant_override(&"outline_size", 0 if button_kind == &"default" else 3)
	node.add_theme_font_override(&"font", TITLE_FONT)
	return node


static func focus_ring() -> StyleBoxFlat:
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = FOCUS_RING
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(16)
	focus.anti_aliasing = true
	focus.set_expand_margin_all(2.0)
	return focus


## The kind a button gets from its English text (&"default" if none).
static func kind_for(text: String) -> StringName:
	for button_kind: StringName in AUTO_KINDS:
		if text in AUTO_KINDS[button_kind]:
			return button_kind
	return &"default"


## Gives a button another kind (keeps its margin).
static func kind(node: Button, button_kind: StringName) -> Button:
	return style_button(node, 6.0, button_kind)


## A button with the shared look, its kind from its words, and press motion.
## `text` is the English text; the button translates itself.
static func button(text: String, size: int = 11) -> Button:
	var node := Button.new()
	node.text = text
	node.add_theme_font_size_override(&"font_size", text_size(size))
	style_button(node, 6.0, kind_for(text))
	UiMotion.attach_button(node)
	return node


## D189: a button in the lantern-night look, its kind showing as a warm edge (primary, buy) or a red one (danger).
static func _night_style(node: Button, button_kind: StringName) -> Button:
	var edge: Color = Color(UiPanel.GLOW, 0.95) if button_kind in [&"primary", &"buy"] else (Color("ff8a72") if button_kind == &"danger" else Color(UiPanel.GLOW, 0.45))
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		var box: StyleBoxFlat = UiPanel.style(&"tag", Vector4(14, 6, 14, 7))
		box.border_color = edge
		if button_kind in [&"primary", &"buy"]:
			box.bg_color = Color(0.32, 0.18, 0.08, 0.78)
		if state == &"hover":
			box.border_color = Color(UiPanel.GLOW, 1.0)
			box.shadow_color = Color(UiPanel.GLOW, 0.4)
			box.shadow_size = 12
		elif state == &"pressed" or state == &"hover_pressed":
			box.bg_color = Color(UiPanel.NIGHT, 0.85)
		elif state == &"disabled":
			box.bg_color = Color(UiPanel.NIGHT, 0.3)
			box.border_color = Color(UiPanel.GLOW, 0.15)
		elif state == &"focus":
			box.draw_center = false
			box.shadow_size = 0
		node.add_theme_stylebox_override(state, box)
	for colour: StringName in [&"font_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		node.add_theme_color_override(colour, UiPanel.TEXT)
	node.add_theme_color_override(&"font_hover_color", Color("ffe2b0"))
	node.add_theme_color_override(&"font_disabled_color", Color(UiPanel.TEXT, 0.4))
	node.add_theme_constant_override(&"outline_size", 0)
	node.add_theme_font_override(&"font", TITLE_FONT)
	return node


## The round red close button (✕) for windows.
static func close_button() -> Button:
	if night:  # (D189: the night seal's close)
		return seal_close()
	var node := Button.new()
	node.text = "✕"
	node.tooltip_text = "Close"  # i18n
	node.custom_minimum_size = Vector2(28, 28)
	node.add_theme_font_size_override(&"font_size", text_size(12))
	style_button(node, 2.0, &"cancel")
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed"]:
		var box := node.get_theme_stylebox(state) as StyleBoxFlat
		box.set_corner_radius_all(14)
	UiMotion.attach_button(node)
	return node


## A label in the shared look. `text` is the English text (auto-translated).
## In the game the interface is the lantern-night look (D74): dark see-through panels, so the ink colours become
## light ones (the dev tools keep the light look). Places turns it on.
static var night: bool = false
const NIGHT_COLOURS: Dictionary = {
	"5a3a1e": Color("f4ecda"), "8a6848": Color("cdbfa6"), "7a3e18": Color("ffd59a"), "3a8a2a": Color("a6e3a0"),
	"c8402a": Color("ff9c86"), "d8780e": Color("ffbe6a"), "4a382e": Color("f4ecda"),
}


static func ink(color: Color) -> Color:
	if not night:
		return color
	var key: String = color.to_html(false)
	return NIGHT_COLOURS.get(key, color) if NIGHT_COLOURS.has(key) else color


static func label(text: String = "", size: int = 10, color: Color = TEXT) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override(&"font_size", text_size(size))
	node.add_theme_color_override(&"font_color", ink(color))
	# Text is never cut off with "…": labels wrap (docs/ui-localization.md).
	node.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	return node


## A title label (Baloo 2).
static func title(text: String, size: int = 16, color: Color = TITLE) -> Label:
	var node := label(text, size, color)
	node.add_theme_font_override(&"font", TITLE_FONT)
	return node


## Installs the shared look as the default theme for every control, once.
## What a built piece of interface shows, as text (its words, its bars' values, which buttons are on), so a refresh
## can tell whether anything changed and skip swapping identical contents (no blinking).
static func signature(node: Node) -> String:
	var parts: PackedStringArray = []
	for c: Node in node.find_children("*", "", true, false):
		if _unsigned(c, node):  # (D408: a live part, e.g. the skill tree's hover card: not what the window shows)
			continue
		if c is Label:
			parts.append((c as Label).text)
		elif c is Range:
			parts.append(str(snappedf((c as Range).value, 0.01)))
		elif c is BaseButton:
			parts.append("b%d%s" % [int((c as BaseButton).disabled), (c as BaseButton).tooltip_text])
		elif c is TextureRect and (c as TextureRect).texture != null:
			parts.append((c as TextureRect).texture.resource_path)
	return "|".join(parts)


## Whether `c` sits under a node marked "no_signature" (below `top`).
static func _unsigned(c: Node, top: Node) -> bool:
	var p: Node = c
	while p != null and p != top:
		if p.has_meta(&"no_signature"):
			return true
		p = p.get_parent()
	return false


## Whether a dropdown inside `node` has its list open (polish-01 item 35: a pop-up mustn't rebuild under an open
## dropdown: rebuilding freed the dropdown, so its list closed the moment it opened).
static func dropdown_open(node: Node) -> bool:
	for c: Node in node.find_children("*", "OptionButton", true, false) + node.find_children("*", "MenuButton", true, false):
		var popup: PopupMenu = (c as OptionButton).get_popup() if c is OptionButton else (c as MenuButton).get_popup()
		if popup != null and popup.visible:
			return true
	return false


## After a pop-up rebuilt its buttons under a still mouse (polish-01 item 33): the control under the mouse gets its
## hover at once (Godot otherwise waits for the next mouse move, so the hovered button blinked back to normal).
static func recheck_hover(node: Node) -> void:
	if node != null and node.is_inside_tree():
		node.get_viewport().update_mouse_cursor_state.call_deferred()


## Polish-01 item 32 (the owner: "many places still use the old button and dropdown design"): the shared theme in
## the lantern-night look, set when the game turns `night` on (Places), so any plain Button, OptionButton, MenuButton,
## CheckBox, its dropdown list, tooltip, text field and panel matches the game's own buttons (D189) without a style
## of its own. Before this the theme kept the day look: wood buttons, cream dropdown lists and tooltips.
static func apply_night_theme() -> void:
	install_theme()
	var theme: Theme = ThemeDB.get_default_theme()
	var probe := Button.new()
	_night_style(probe, &"default")
	for type: StringName in [&"Button", &"OptionButton", &"MenuButton", &"CheckBox", &"CheckButton"]:
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
			theme.set_stylebox(state, type, probe.get_theme_stylebox(state))
		for colour: StringName in [&"font_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
			theme.set_color(colour, type, UiPanel.TEXT)
		theme.set_color(&"font_hover_color", type, Color("ffe2b0"))
		theme.set_color(&"font_disabled_color", type, Color(UiPanel.TEXT, 0.4))
		theme.set_font(&"font", type, TITLE_FONT)
	probe.free()
	var popup: StyleBoxFlat = UiPanel.style(&"small", Vector4(10, 8, 10, 8))
	popup.bg_color.a = 0.95
	theme.set_stylebox(&"panel", &"PopupMenu", popup)
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(UiPanel.GLOW, 0.22)
	hover.border_color = Color(UiPanel.GLOW, 0.7)
	hover.set_border_width_all(1)
	hover.set_corner_radius_all(8)
	theme.set_stylebox(&"hover", &"PopupMenu", hover)
	for colour: StringName in [&"font_color", &"font_accelerator_color", &"font_separator_color"]:
		theme.set_color(colour, &"PopupMenu", UiPanel.TEXT)
	theme.set_color(&"font_hover_color", &"PopupMenu", Color("ffe2b0"))
	theme.set_font(&"font", &"PopupMenu", BODY_FONT)
	_note_tooltips(theme)  # (D789)
	var field: StyleBoxFlat = UiPanel.style(&"tag", Vector4(10, 6, 10, 6))
	var field_focus := field.duplicate() as StyleBoxFlat
	field_focus.border_color = Color(UiPanel.GLOW, 0.9)
	for type: StringName in [&"LineEdit", &"TextEdit", &"SpinBox"]:
		theme.set_stylebox(&"normal", type, field)
		theme.set_stylebox(&"focus", type, field_focus)
		theme.set_stylebox(&"read_only", type, field)
		theme.set_color(&"font_color", type, UiPanel.TEXT)
		theme.set_color(&"font_placeholder_color", type, Color(UiPanel.TEXT, 0.5))
		theme.set_color(&"caret_color", type, UiPanel.TEXT)
	for type: StringName in [&"Label", &"RichTextLabel", &"LinkButton"]:
		theme.set_color(&"font_color", type, UiPanel.TEXT)
	theme.set_color(&"default_color", &"RichTextLabel", UiPanel.TEXT)


static func install_theme() -> void:
	if _theme_installed:
		return
	_theme_installed = true
	UiFonts.apply()  # (polish-04 #7: the game's own Japanese-feel fonts, the language's base; the coin pictures first)
	var theme: Theme = ThemeDB.get_default_theme()
	theme.default_font = BODY_FONT
	theme.default_font_size = text_size(11)
	for type: StringName in [&"Label", &"RichTextLabel", &"LinkButton"]:
		theme.set_color(&"font_color", type, TEXT)
	theme.set_color(&"default_color", &"RichTextLabel", TEXT)
	for type: StringName in [&"Button", &"CheckBox", &"CheckButton", &"OptionButton", &"MenuButton"]:
		for colour: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
			theme.set_color(colour, type, TEXT)
		theme.set_color(&"font_disabled_color", type, DISABLED_TEXT)
		theme.set_stylebox(&"focus", type, focus_ring())
	for type: StringName in [&"Button", &"OptionButton", &"MenuButton"]:
		for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
			theme.set_stylebox(state, type, button_box(state))
		theme.set_stylebox(&"hover_pressed", type, button_box(&"pressed"))
	theme.set_font(&"font", &"Button", TITLE_FONT)
	var field := panel(CREAM, 10, 6)
	field.shadow_size = 0
	var field_focus := field.duplicate() as StyleBoxFlat
	field_focus.border_color = ACCENT
	for type: StringName in [&"LineEdit", &"TextEdit", &"SpinBox"]:
		theme.set_stylebox(&"normal", type, field)
		theme.set_stylebox(&"focus", type, field_focus)
		theme.set_stylebox(&"read_only", type, field)
		theme.set_color(&"font_color", type, TEXT)
		theme.set_color(&"font_placeholder_color", type, MUTED)
		theme.set_color(&"caret_color", type, TEXT)
	theme.set_stylebox(&"panel", &"PopupMenu", panel(CREAM, 10, 6))
	var hover := panel(HONEY, 8, 4)
	hover.shadow_size = 0
	theme.set_stylebox(&"hover", &"PopupMenu", hover)
	for colour: StringName in [&"font_color", &"font_hover_color", &"font_accelerator_color", &"font_separator_color"]:
		theme.set_color(colour, &"PopupMenu", TEXT)
	_note_tooltips(theme)  # (D789)
	theme.set_stylebox(&"panel", &"PanelContainer", panel())
	theme.set_stylebox(&"panel", &"Panel", panel(CREAM_DEEP, 10, 0))
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = WOOD_LIGHT
	grabber.set_corner_radius_all(4)
	grabber.anti_aliasing = true
	grabber.set_content_margin_all(3)
	var grabber_hot := grabber.duplicate() as StyleBoxFlat
	grabber_hot.bg_color = WOOD
	var track := StyleBoxFlat.new()
	track.bg_color = Color(HONEY, 0.35)
	track.set_corner_radius_all(4)
	track.anti_aliasing = true
	track.set_content_margin_all(3)
	for type: StringName in [&"VScrollBar", &"HScrollBar"]:
		theme.set_stylebox(&"grabber", type, grabber)
		theme.set_stylebox(&"grabber_highlight", type, grabber_hot)
		theme.set_stylebox(&"grabber_pressed", type, grabber_hot)
		theme.set_stylebox(&"scroll", type, track)
	var slot := StyleBoxFlat.new()
	slot.bg_color = CREAM_DEEP
	slot.border_color = HONEY
	slot.set_border_width_all(1)
	slot.set_corner_radius_all(6)
	slot.anti_aliasing = true
	slot.content_margin_top = 4.0
	slot.content_margin_bottom = 4.0
	var filled := slot.duplicate() as StyleBoxFlat
	filled.bg_color = KINDS[&"primary"][0]
	filled.border_color = KINDS[&"primary"][1]
	theme.set_stylebox(&"slider", &"HSlider", slot)
	theme.set_stylebox(&"grabber_area", &"HSlider", filled)
	theme.set_stylebox(&"grabber_area_highlight", &"HSlider", filled)


## A progress bar's groove (a dark see-through channel) or its lantern-orange fill (D74).
static func night_bar(filled: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(5)
	box.anti_aliasing = true
	if filled:
		box.bg_color = Color("f2a64c")
		box.shadow_color = Color(1.0, 0.6, 0.25, 0.4)
		box.shadow_size = 4
	else:
		box.bg_color = Color(0, 0, 0, 0.35)
		box.border_color = Color(1.0, 0.75, 0.45, 0.25)
		box.set_border_width_all(1)
	return box


## The close button: a soft cream cross that glows on hover (D74).
static func seal_close() -> Button:
	var b := Button.new()
	b.text = "✕"
	b.flat = true
	b.add_theme_font_size_override(&"font_size", text_size(14))
	b.add_theme_color_override(&"font_color", Color(UiPanel.TEXT, 0.75))
	b.add_theme_color_override(&"font_hover_color", Color("ffcf8a"))
	b.custom_minimum_size = Vector2(30, 30)
	b.tooltip_text = "Close"  # i18n
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	return b


## A text button on a lantern-night tag with cream words that glows warm on hover (the title menu, settings) (D74).
static func night_button(text: String, size: int = 13) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override(&"font", title("", size).get_theme_font(&"font"))
	b.add_theme_font_size_override(&"font_size", text_size(size))
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		var box: StyleBoxFlat = UiPanel.style(&"tag", Vector4(18, 8, 18, 9))
		if state == &"hover":
			box.border_color = Color(UiPanel.GLOW, 0.85)
			box.shadow_color = Color(UiPanel.GLOW, 0.4)
			box.shadow_size = 12
		elif state == &"pressed" or state == &"hover_pressed":
			box.bg_color = Color(UiPanel.NIGHT, 0.8)
		elif state == &"disabled":
			box.bg_color = Color(UiPanel.NIGHT, 0.3)
		elif state == &"focus":
			box.draw_center = false
			box.shadow_size = 0
		b.add_theme_stylebox_override(state, box)
	b.add_theme_color_override(&"font_color", UiPanel.TEXT)
	b.add_theme_color_override(&"font_hover_color", Color("ffe2b0"))
	b.add_theme_color_override(&"font_pressed_color", UiPanel.TEXT)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


## Polish-04 #19 (the owner: "redesign the Rush button: a filled icon, the price shown with a currency icon, and a
## fixed size"): a warm button of one size everywhere: the filled lightning, the price, the coin (or kokorozuke).
const RUSH_SIZE: Vector2 = Vector2(96, 32)


static func rush_button(price: int, fox: bool = false) -> Button:
	var b := Button.new()
	b.name = "Rush"
	b.custom_minimum_size = RUSH_SIZE
	b.size = RUSH_SIZE
	b.clip_contents = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = GameLanguage.t("Rush: finish now")
	style_button(b, 2.0, &"buy")
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	for part: Variant in ["rush", str(price), "kokorozuke" if fox else "coin"]:
		if String(part) == str(price):
			var l: Label = label(str(price), 11, Color("fff3d6"))
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(l)
			continue
		var pic := TextureRect.new()
		pic.texture = Icons.best(String(part))
		pic.custom_minimum_size = Vector2(22, 22)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
	UiMotion.attach_button(b)
	return b


## D789 (the owner: "change every tooltip in the game: like a Japanese note, the words wrapping, never too long"): a
## tooltip is a slip of washi paper: cream, a vermilion strip down its left edge like a seal
## ribbon, a soft shadow, the words in dark ink. (Their wrapping: GamePlay._wrap_tooltip.)
## D824 (the owner: "all tooltips the same one, the Japanese style: check everything"): the paper note every tooltip
## wears (the engine's tooltips, the world's hover label, the skill tree's card): its box and its inks.
const NOTE_INK: Color = Color(0.18, 0.12, 0.08)
const NOTE_RED: Color = Color(0.62, 0.16, 0.1)
const NOTE_GREEN: Color = Color(0.2, 0.42, 0.18)


static func note_box() -> StyleBoxFlat:
	var note := StyleBoxFlat.new()
	note.bg_color = Color(0.965, 0.93, 0.85, 0.98)
	note.set_corner_radius_all(4)
	note.shadow_color = Color(0, 0, 0, 0.35)
	note.shadow_size = 6
	note.shadow_offset = Vector2(1, 3)
	note.content_margin_left = 14
	note.content_margin_right = 12
	note.content_margin_top = 7
	note.content_margin_bottom = 8
	note.border_color = Color(0.78, 0.2, 0.15, 0.95)  # (the vermilion ribbon down the left)
	note.border_width_left = 5
	return note


## D824: a label in the note's ink (no outline), the body font.
static func note_label(text: String, size: int, colour: Color = NOTE_INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override(&"font", BODY_FONT)
	l.add_theme_font_size_override(&"font_size", text_size(size))
	l.add_theme_color_override(&"font_color", colour)
	l.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0))
	l.add_theme_constant_override(&"outline_size", 0)
	return l


static func _note_tooltips(theme: Theme) -> void:
	var note: StyleBoxFlat = note_box()  # (D824: the one note every tooltip wears)
	theme.set_stylebox(&"panel", &"TooltipPanel", note)
	theme.set_color(&"font_color", &"TooltipLabel", NOTE_INK)
	theme.set_color(&"font_outline_color", &"TooltipLabel", Color(0, 0, 0, 0))
	theme.set_constant(&"outline_size", &"TooltipLabel", 0)
	theme.set_font(&"font", &"TooltipLabel", BODY_FONT)
	theme.set_font_size(&"font_size", &"TooltipLabel", text_size(10))
