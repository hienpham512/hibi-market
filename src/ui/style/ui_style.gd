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


## The round red close button (✕) for windows.
static func close_button() -> Button:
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
static func label(text: String = "", size: int = 10, color: Color = TEXT) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override(&"font_size", text_size(size))
	node.add_theme_color_override(&"font_color", color)
	# Text is never cut off with "…": labels wrap (docs/ui-localization.md).
	node.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	return node


## A title label (Baloo 2).
static func title(text: String, size: int = 16, color: Color = TITLE) -> Label:
	var node := label(text, size, color)
	node.add_theme_font_override(&"font", TITLE_FONT)
	return node


## Installs the shared look as the default theme for every control, once.
static func install_theme() -> void:
	if _theme_installed:
		return
	_theme_installed = true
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
	theme.set_stylebox(&"panel", &"TooltipPanel", panel(CREAM, 8, 5))
	theme.set_color(&"font_color", &"TooltipLabel", TEXT)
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


## A progress bar's groove (dark lacquer, gold edge) or its gold fill (washi-and-lacquer interface, D72).
static func washi_bar(filled: bool) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load("res://assets/ui/washi/bar_fill.png" if filled else "res://assets/ui/washi/bar_back.png") as Texture2D
	for side: int in [SIDE_LEFT, SIDE_RIGHT]:
		box.set_texture_margin(side, 6.0)
	box.set_texture_margin(SIDE_TOP, 5.0)
	box.set_texture_margin(SIDE_BOTTOM, 5.0)
	return box


## The close button: a small vermilion seal with a cross (D72).
static func seal_close() -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = load("res://assets/ui/washi/close.png") as Texture2D
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(34, 34)
	b.tooltip_text = "Close"  # i18n
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	return b


## A text button on a lacquer plaque with cream-gold words (the title menu, settings) (D72).
static func lacquer_button(text: String, size: int = 13) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override(&"font", title("", size).get_theme_font(&"font"))
	b.add_theme_font_size_override(&"font_size", text_size(size))
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		var box: StyleBoxTexture = WashiPanel.style(&"plaque", Vector4(18, 8, 18, 9))
		if state == &"hover":
			box.modulate_color = Color(1.25, 1.18, 1.1)
		elif state == &"pressed" or state == &"hover_pressed":
			box.modulate_color = Color(0.82, 0.78, 0.74)
		elif state == &"disabled":
			box.modulate_color = Color(0.7, 0.7, 0.7, 0.7)
		elif state == &"focus":
			box = StyleBoxTexture.new()
		b.add_theme_stylebox_override(state, box)
	b.add_theme_color_override(&"font_color", WashiPanel.ON_LACQUER)
	b.add_theme_color_override(&"font_hover_color", Color.WHITE)
	b.add_theme_color_override(&"font_pressed_color", WashiPanel.ON_LACQUER)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b
