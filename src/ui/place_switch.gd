class_name PlaceSwitch
extends CanvasLayer
## The places' switch (world.md 3.1). Polish-04 #33: only the Map button now (the World Map's Travel moves between
## places). A view only: it asks (map_requested), the Places scene opens the map.

@warning_ignore("unused_signal")
signal switch_requested(place: StringName)
signal map_requested  # (polish-03 #38: the World Map)

var _buttons: Dictionary = {}




func _ready() -> void:
	layer = 20
	# Polish-04 #33 (the owner: "remove the Farm / Market / Forest switch, since the map replaces it; the map button gets
	# a clear map icon"): one round Map button bottom left (a folded map with a pin); the farm's waiting count on it.
	var holder := MarginContainer.new()
	holder.anchor_top = 1.0
	holder.anchor_bottom = 1.0
	holder.grow_vertical = Control.GROW_DIRECTION_BEGIN
	holder.offset_left = 14
	holder.offset_bottom = -12
	add_child(holder)
	var map_b: Button = Icons.round_button("map", tr("World map") + " (M)", 50.0, &"default", "", "", false, true)
	map_b.name = "Map"
	map_b.pressed.connect(func() -> void: map_requested.emit())
	holder.add_child(Icons.captioned(map_b, tr("Map"), 66.0))
	_map_button = map_b
	holder.visible = false  # (D493: the Map is in the HUD's bottom bar now)


var _map_button: Button


## Shows which place is in view.
## Polish-01 item 12: how many things wait on the farm (ripe plots, goods made, a pond's fish): a small count on the
## Farm button, instead of a notification each time.
var _ready_badge: Label


func set_farm_ready(n: int) -> void:
	if _map_button == null:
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
		_ready_badge.position = Vector2(50.0 - 14.0, -6)  # (its top right corner)
		_ready_badge.tooltip_text = tr("Things ready on the farm")
		_map_button.add_child(_ready_badge)
	_ready_badge.text = str(n) if n < 100 else "99+"
	_ready_badge.visible = n > 0


func show_place(place: StringName) -> void:
	for key: StringName in _buttons:
		(_buttons[key] as Button).set_pressed_no_signal(key == place)

