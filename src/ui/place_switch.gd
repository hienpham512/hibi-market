class_name PlaceSwitch
extends CanvasLayer
## The two places' switch (world.md 3.1): two small wooden plaques at the top, 畑 Farm and 市 Market; the one shown
## is pressed in. A view only: it asks (switch_requested), the Places scene switches.

signal switch_requested(place: StringName)

var _buttons: Dictionary = {}


func _ready() -> void:
	layer = 20
	var pill: GlassPanel = GlassPanel.make(22.0, Color(1.0, 0.97, 0.91, 0.55), Vector4(6, 5, 6, 5))
	pill.anchor_top = 1.0  # (the bottom-left corner: the dock is bottom right, the counters along the top)
	pill.anchor_bottom = 1.0
	pill.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pill.offset_left = 14
	pill.offset_bottom = -16
	add_child(pill)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 4)
	pill.add_child(bar)
	for entry: Array in [[&"farm", "畑", tr("Farm"), "sickle"], [&"market", "市", tr("Market"), "lantern"]]:
		var b := Button.new()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(124, 44)
		b.icon = Icons.get_icon(String(entry[3]))
		b.expand_icon = false
		b.add_theme_constant_override(&"icon_max_width", 26)
		b.text = "%s %s" % [entry[1], entry[2]]
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.add_theme_font_override(&"font", UiStyle.title("", 13).get_theme_font(&"font"))
		b.add_theme_font_size_override(&"font_size", UiStyle.text_size(13))
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]:
			var box := StyleBoxFlat.new()
			box.set_corner_radius_all(18)
			box.anti_aliasing = true
			box.content_margin_left = 10
			box.content_margin_right = 12
			box.bg_color = Color(1, 1, 1, 0.0)
			if state == &"hover":
				box.bg_color = Color(1, 1, 1, 0.35)
			elif state == &"pressed" or state == &"hover_pressed":
				box.bg_color = Color(UiStyle.VERMILION, 0.92)
			elif state == &"focus":
				box.draw_center = false
			b.add_theme_stylebox_override(state, box)
		b.add_theme_color_override(&"font_color", UiStyle.TITLE)
		b.add_theme_color_override(&"font_hover_color", UiStyle.TITLE)
		b.add_theme_color_override(&"font_pressed_color", UiStyle.WORLD_TEXT)
		b.add_theme_color_override(&"font_hover_pressed_color", UiStyle.WORLD_TEXT)
		var place: StringName = entry[0]
		b.pressed.connect(func() -> void: switch_requested.emit(place))
		bar.add_child(b)
		_buttons[place] = b


## Shows which place is in view.
func show_place(place: StringName) -> void:
	for key: StringName in _buttons:
		(_buttons[key] as Button).set_pressed_no_signal(key == place)
