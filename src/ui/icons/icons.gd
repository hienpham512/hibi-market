class_name Icons
extends RefCounted
## The interface's icons (assets/textures/icons/<id>.png, made by icon_capture.gd): every item by its id, the
## currencies (coin, kitsunebi) and the tools (storehouse, shop, build, book, goals, orders, settings, lantern, home,
## person, heart, star, clock, sickle, seed_bag). Missing ones give null, so a button falls back to its words.

const FOLDER: String = "res://assets/textures/icons/"
static var _cache: Dictionary = {}


static func get_icon(id: String) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	var path: String = FOLDER + id + ".png"
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_cache[id] = tex
	return tex


## A round picture button (Hay Day style, docs/ui_style.md section 3): an icon on a face of its kind with a darker
## lip under it, an optional small badge (a price, a count, a time) at its foot; its name only as a tooltip. Falls back
## to `fallback` words when the icon is missing.
static func round_button(id: String, tip: String, size: float = 54.0, button_kind: StringName = &"default",
		badge: String = "", fallback: String = "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(size, size)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var colours: Array = UiStyle.KINDS.get(button_kind, UiStyle.KINDS[&"default"])
	var seal_kind: String = String(button_kind) if button_kind in [&"primary", &"buy"] else "default"
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
		# (a hanko seal: a lacquer ring round washi, D72; drawn by tools/ui/make_washi_ui.py)
		var file: String = {&"hover": "hover", &"pressed": "pressed", &"hover_pressed": "pressed", &"disabled": "disabled"}.get(state, "normal")
		var box := StyleBoxTexture.new()
		box.texture = load("res://assets/ui/washi/seal_%s_%s.png" % [seal_kind, file]) as Texture2D
		if state == &"focus":
			box = StyleBoxTexture.new()
		b.add_theme_stylebox_override(state, box)
	var tex: Texture2D = get_icon(id)
	if tex != null:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.draw.connect(func() -> void: pic.modulate = Color(1, 1, 1, 0.45) if b.disabled else Color.WHITE)
		var inset: float = size * 0.22  # (the icon sits on the seal's washi centre)
		pic.offset_left = inset
		pic.offset_top = inset * 0.95
		pic.offset_right = -inset
		pic.offset_bottom = -inset * 1.15
		b.add_child(pic)
	else:
		b.text = fallback if not fallback.is_empty() else tip
		b.add_theme_font_size_override(&"font_size", UiStyle.text_size(9))
		b.add_theme_color_override(&"font_color", colours[2])
	if not badge.is_empty():
		b.add_child(badge_label(badge))
	return b


## A small cream pill with a number on it (prices, counts, times), at the foot of a round button.
static func badge_label(text: String, colour: Color = UiStyle.TEXT) -> Control:
	var pill := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = UiStyle.CREAM
	box.border_color = UiStyle.WOOD
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	box.content_margin_left = 5
	box.content_margin_right = 5
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	box.anti_aliasing = true
	pill.add_theme_stylebox_override(&"panel", box)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: Label = UiStyle.label(text, 9, colour)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(l)
	pill.anchor_left = 0.5
	pill.anchor_right = 0.5
	pill.anchor_top = 1.0
	pill.anchor_bottom = 1.0
	pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pill.grow_vertical = Control.GROW_DIRECTION_BOTH
	pill.offset_top = -9  # (sitting on the button's foot)
	pill.offset_bottom = 5
	return pill


## An icon and a number side by side (a counter, an ingredient: "[icon] 3/5").
static func amount(id: String, text: String, size: float = 22.0, colour: Color = UiStyle.TEXT) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = get_icon(id)
	if tex != null:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.custom_minimum_size = Vector2(size, size)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
	var l: Label = UiStyle.label(text, 10, colour)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(l)
	return row
