class_name BuildBar
extends Control
## Polish-02 #4 (the owner: "market build mode = farm build mode: Place button, owned items + shop, Done / X; one
## shared build mode, not two"): the one bar both build modes show (Hibi Town's BuildModePanel): Place on the left
## (what the player owns, and the shop); Cancel (✕, undoes the whole session) and Done on the right. A place may add a
## few small tools beside Cancel (the market: undo, redo, more tools); everything else is a click on a piece or a key.

signal place_pressed
signal cancel_pressed
signal done_pressed

var _extras_row: HBoxContainer


## `extras`: [[line icon, tooltip, Callable]], shown small beside Cancel.
static func make(extras: Array = []) -> BuildBar:
	var bar := BuildBar.new()
	bar._build(extras)
	return bar


func _build(extras: Array) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left: UiPanel = UiPanel.make(&"tag", Vector4(12, 6, 12, 6))
	left.anchor_top = 1.0
	left.anchor_bottom = 1.0
	left.offset_left = 24
	left.offset_top = -170  # (above the place switch)
	left.offset_bottom = -96
	left.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(left)
	var place: Button = Icons.round_button("build", tr("Place..."), 48.0, &"primary")
	place.pressed.connect(func() -> void: place_pressed.emit())
	left.add_child(Icons.captioned(place, tr("Place..."), 70.0))
	var right: UiPanel = UiPanel.make(&"tag", Vector4(12, 6, 12, 6))
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.anchor_top = 1.0
	right.anchor_bottom = 1.0
	right.offset_right = -24
	right.offset_top = -100
	right.offset_bottom = -16
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(right)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	right.add_child(row)
	_extras_row = HBoxContainer.new()
	_extras_row.add_theme_constant_override(&"separation", 8)
	row.add_child(_extras_row)
	for e: Array in extras:
		var b: Button = Icons.round_button(String(e[0]), tr(String(e[1])), 36.0, &"default")
		b.pressed.connect(e[2] as Callable)
		_extras_row.add_child(Icons.captioned(b, tr(String(e[1])).get_slice(" (", 0).get_slice(":", 0), 52.0))
	var cancel: Button = Icons.round_button("close", tr("Cancel: undo this session"), 44.0, &"cancel")
	cancel.pressed.connect(func() -> void: cancel_pressed.emit())
	row.add_child(Icons.captioned(cancel, tr("Cancel"), 62.0))
	var done: Button = Icons.round_button("check", tr("Done (G)"), 48.0, &"primary")
	done.pressed.connect(func() -> void: done_pressed.emit())
	row.add_child(Icons.captioned(done, tr("Done"), 62.0))
