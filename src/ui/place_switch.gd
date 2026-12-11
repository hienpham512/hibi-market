class_name PlaceSwitch
extends CanvasLayer
## The two places' switch (world.md 3.1): two small wooden plaques at the top, 畑 Farm and 市 Market; the one shown
## is pressed in. A view only: it asks (switch_requested), the Places scene switches.

signal switch_requested(place: StringName)
signal map_requested  # (polish-03 #38: the World Map)

var _buttons: Dictionary = {}


var _forest_dot: Label


func _ready() -> void:
	layer = 20
	var tag: UiPanel = UiPanel.make(&"tag", Vector4(12, 6, 12, 6))
	# polish-02 #17: the top left holds the cards, the burger and Chapters; the place plaques go bottom left
	tag.anchor_top = 1.0
	tag.anchor_bottom = 1.0
	tag.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tag.offset_left = 14
	tag.offset_bottom = -16
	add_child(tag)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 2)
	tag.add_child(bar)
	var map_b := Button.new()  # (polish-03 #38: the World Map, like Hibi Town's Map button; M)
	map_b.name = "Map"
	map_b.flat = true
	map_b.focus_mode = Control.FOCUS_NONE
	map_b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	map_b.icon = Icons.best("map")
	map_b.add_theme_color_override(&"icon_normal_color", Color(UiPanel.TEXT, 0.8))
	map_b.expand_icon = true
	map_b.custom_minimum_size = Vector2(36, 30)
	map_b.tooltip_text = tr("World map") + " (M)"
	map_b.pressed.connect(func() -> void: map_requested.emit())
	bar.add_child(map_b)
	# (polish-01 item 26: the Forest, reached from the farm: its plaque shows beside the farm's while on the farm or in it)
	for entry: Array in [[&"forest", "森", tr("Forest")], [&"farm", "畑", tr("Farm")], [&"market", "市", tr("Market")]]:
		var b := Button.new()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.flat = true
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size = Vector2(92, 30)
		b.text = "%s %s" % [entry[1], entry[2]] if GameLanguage.current() == "ja" else String(entry[2])  # (no Japanese in other languages)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.add_theme_font_override(&"font", UiStyle.title("", 13).get_theme_font(&"font"))
		b.add_theme_font_size_override(&"font_size", UiStyle.text_size(13))
		var stroke := StyleBoxTexture.new()  # (the place shown: a peach brush stroke under its name)
		stroke.texture = load("res://assets/ui/strokes/underline.png") as Texture2D
		stroke.expand_margin_top = -18
		for state: StringName in [&"normal", &"hover", &"focus"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		b.add_theme_stylebox_override(&"pressed", stroke)
		b.add_theme_stylebox_override(&"hover_pressed", stroke)
		b.add_theme_color_override(&"font_color", Color(UiPanel.TEXT, 0.55))
		b.add_theme_color_override(&"font_hover_color", UiPanel.TEXT)
		b.add_theme_color_override(&"font_pressed_color", UiPanel.TEXT)
		b.add_theme_color_override(&"font_hover_pressed_color", UiPanel.TEXT)
		var place: StringName = entry[0]
		b.pressed.connect(func() -> void: switch_requested.emit(place))
		bar.add_child(b)
		if entry[0] != &"market":
			var dot: Label = UiStyle.label("·", 13, Color(UiPanel.TEXT, 0.4))
			dot.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			bar.add_child(dot)
			if entry[0] == &"forest":
				_forest_dot = dot
		_buttons[place] = b


## Shows which place is in view.
## Polish-01 item 12: how many things wait on the farm (ripe plots, goods made, a pond's fish): a small count on the
## Farm button, instead of a notification each time.
var _ready_badge: Label


func set_farm_ready(n: int) -> void:
	if not _buttons.has(&"farm"):
		return
	if _ready_badge == null:
		_ready_badge = UiStyle.label("", 8, Color(1, 0.97, 0.9))
		_ready_badge.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_ready_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_ready_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var dot := StyleBoxFlat.new()
		dot.bg_color = Color("6bbf59")
		dot.set_corner_radius_all(9)
		dot.content_margin_left = 5
		dot.content_margin_right = 5
		_ready_badge.add_theme_stylebox_override(&"normal", dot)
		_ready_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ready_badge.position = Vector2(92.0 - 18.0, -8)  # (its top right corner: the Forest's plaque is on its left)
		(_buttons[&"farm"] as Button).add_child(_ready_badge)
	_ready_badge.text = str(n) if n < 100 else "99+"
	_ready_badge.tooltip_text = ""
	_ready_badge.visible = n > 0


func show_place(place: StringName) -> void:
	for key: StringName in _buttons:
		(_buttons[key] as Button).set_pressed_no_signal(key == place)
	if _buttons.has(&"forest"):  # (reached from the farm: shown on the farm and in the forest)
		var near: bool = place == &"farm" or place == &"forest"
		(_buttons[&"forest"] as Button).visible = near
		if _forest_dot != null:
			_forest_dot.visible = near
