class_name PhotoMode
extends CanvasLayer
## Photo mode (D100, game-flow 13): the interface and the markers step away; the camera moves freely (drag to move,
## right-drag to turn and tilt, the wheel to zoom: MarketCamera already does all of it); the light can be set to day,
## dusk or night for the picture; Take photo (Space) saves the screen to the player's photos folder (user://photos).
## Esc or Done goes back, with the real hour again. A view only: nothing in the game changes.

signal closed

const FOLDER: String = "user://photos"
const HOURS: Array = [["day", "Day", 11.0], ["daynight", "Dusk", 18.2], ["moon", "Night", 21.5]]
const _WORDS: Array = ["Day", "Dusk", "Night", "Take photo (Space)", "Done (Esc)",  # i18n
	"Drag to move · right-drag to turn and tilt · wheel to zoom", "Photo saved: %s"]  # i18n

var place: PlaceBase
var hud: GameHud
## Other things that step away too (the place switch).
var hide_also: Array[Node] = []
## Where photos go (a demo points it elsewhere: never the player's folder).
var folder: String = FOLDER
var _bar: Control
var _saved_hour: float = -1.0
var _flash: ColorRect
var _saved: Label


func _ready() -> void:
	layer = 45
	if hud != null:
		hud.visible = false
	for n: Node in hide_also:
		n.set(&"visible", false)
	if place != null and place.lighting != null:
		_saved_hour = place.lighting.fixed_hour
	_bar = UiPanel.make(&"sheet", Vector4(16, 10, 16, 10))
	_bar.anchor_left = 0.5
	_bar.anchor_right = 0.5
	_bar.anchor_top = 1.0
	_bar.anchor_bottom = 1.0
	_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bar.offset_bottom = -14
	add_child(_bar)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	_bar.add_child(col)
	var hint: Label = UiStyle.label(tr("Drag to move · right-drag to turn and tilt · wheel to zoom"), 9, Color(UiPanel.TEXT, 0.75))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(hint)
	_saved = UiStyle.label("", 9, Color("b8f0a0"))
	_saved.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_saved.visible = false
	col.add_child(_saved)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	for h: Array in HOURS:
		var b: Button = Icons.round_button(String(h[0]), tr(String(h[1])), 40.0)
		var hour: float = float(h[2])
		b.pressed.connect(func() -> void:
			if place != null:
				place.set_hour(hour))
		row.add_child(Icons.captioned(b, tr(String(h[1])), 52.0))
	if place is MarketBase and _fronts().size() > 0:  # (the places' front views: game-flow v4 3.3)
		var fb: Button = Icons.round_button("shop", tr("Front views"), 40.0)
		fb.pressed.connect(next_front)
		row.add_child(Icons.captioned(fb, tr("Front views"), 64.0))
	var shoot: Button = Icons.round_button("camera", tr("Take photo (Space)"), 50.0, &"primary")
	shoot.pressed.connect(take_photo)
	row.add_child(Icons.captioned(shoot, tr("Take photo (Space)").get_slice(" (", 0), 66.0))
	var done: Button = Icons.round_button("close", tr("Done (Esc)"), 40.0)
	done.pressed.connect(close)
	row.add_child(Icons.captioned(done, tr("Done (Esc)").get_slice(" (", 0), 52.0))
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


var _front_index: int = -1


## The market's places that sell (stalls, stores, restaurants), in order.
func _fronts() -> Array[BuildingSlot]:
	var out: Array[BuildingSlot] = []
	if place != null and place.layout != null:
		for b: BuildingSlot in place.layout.buildings:
			if b.in_menu:
				out.append(b)
	return out


## The camera goes low in front of the next place.
func next_front() -> void:
	var fronts: Array[BuildingSlot] = _fronts()
	if fronts.is_empty():
		return
	_front_index = (_front_index + 1) % fronts.size()
	var b: BuildingSlot = fronts[_front_index]
	var node := place.building_nodes.get(b.id) as Node3D
	place.camera.look_from_front((node.global_position if node != null else b.position) + b.front() * 1.5, b.front())


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		take_photo()
	elif key.keycode == KEY_ESCAPE or key.keycode == KEY_P:
		get_viewport().set_input_as_handled()
		close()


## The screen without the bar, saved as a PNG; a white flash; the path is returned (and told).
func take_photo() -> String:
	_bar.visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	_bar.visible = true
	DirAccess.make_dir_recursive_absolute(folder)
	var t: Dictionary = Time.get_datetime_dict_from_system()
	var path: String = folder.path_join("hibi_market_%04d%02d%02d_%02d%02d%02d.png" % [t.year, t.month, t.day, t.hour, t.minute, t.second])
	img.save_png(path)
	_flash.color.a = 0.8
	create_tween().tween_property(_flash, ^"color:a", 0.0, 0.35)
	_saved.text = tr("Photo saved: %s") % ProjectSettings.globalize_path(path)
	_saved.visible = true
	return path


func close() -> void:
	if is_queued_for_deletion():
		return
	if place != null and place.lighting != null:
		place.lighting.fixed_hour = _saved_hour
		place.lighting.apply_now()
	if hud != null:
		hud.visible = true
	for n: Node in hide_also:
		if is_instance_valid(n):
			n.set(&"visible", true)
	closed.emit()
	queue_free()
