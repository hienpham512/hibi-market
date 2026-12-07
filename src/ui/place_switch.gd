class_name PlaceSwitch
extends CanvasLayer
## The two places' switch (world.md 3.1): two small wooden plaques at the top, 畑 Farm and 市 Market; the one shown
## is pressed in. A view only: it asks (switch_requested), the Places scene switches.

signal switch_requested(place: StringName)

var _buttons: Dictionary = {}


func _ready() -> void:
	layer = 20
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 6)
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.offset_left = -110
	bar.offset_right = 110
	bar.offset_top = 10
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(bar)
	for pair: Array in [[&"farm", "畑", tr("Farm")], [&"market", "市", tr("Market")]]:
		var text: String = "%s  %s" % [pair[1], pair[2]]
		var b: Button = UiStyle.button(text, 12)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(100, 34)
		var place: StringName = pair[0]
		b.pressed.connect(func() -> void: switch_requested.emit(place))
		bar.add_child(b)
		_buttons[place] = b


## Shows which place is in view.
func show_place(place: StringName) -> void:
	for key: StringName in _buttons:
		(_buttons[key] as Button).set_pressed_no_signal(key == place)
