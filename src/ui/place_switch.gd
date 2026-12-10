class_name PlaceSwitch
extends CanvasLayer
## The two places' switch (world.md 3.1): two small wooden plaques at the top, 畑 Farm and 市 Market; the one shown
## is pressed in. A view only: it asks (switch_requested), the Places scene switches.

signal switch_requested(place: StringName)

var _buttons: Dictionary = {}


func _ready() -> void:
	layer = 20
	var tag: UiPanel = UiPanel.make(&"tag", Vector4(12, 6, 12, 6))
	tag.position = Vector2(14, 66)  # (top left, under the counters' strip: D247)
	add_child(tag)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 2)
	tag.add_child(bar)
	for entry: Array in [[&"farm", "畑", tr("Farm")], [&"market", "市", tr("Market")]]:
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
		if entry[0] == &"farm":
			var dot: Label = UiStyle.label("·", 13, Color(UiPanel.TEXT, 0.4))
			dot.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			bar.add_child(dot)
		_buttons[place] = b


## Shows which place is in view.
func show_place(place: StringName) -> void:
	for key: StringName in _buttons:
		(_buttons[key] as Button).set_pressed_no_signal(key == place)
