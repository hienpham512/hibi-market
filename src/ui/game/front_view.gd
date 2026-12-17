class_name FrontView
extends CanvasLayer
## The front view of a place (game-flow v4 3.3, D102): the camera glides down to eye level in front of a stall, store
## or restaurant: its counter, its seller, the line on the path, its steam and lanterns. The interface and the place
## switch step away; a small bar shows the place's name, its line and its sales this market day, the last sale, and:
## turn a little left / right, Serve the next (no seller here), Photo (saved like photo mode's), Back (Esc). The
## player may stay and watch as long as they like. A view only.

signal closed

## Where the camera stands: metres out in front of the place, to the side, and up; and what it looks at.
const OUT: float = 7.0
const SIDE: float = 4.6
const UP: float = 2.3
const LOOK_OUT: float = 1.8
const LOOK_UP: float = 1.2
const FOV: float = 42.0
const GLIDE: float = 0.9
const TURN_STEP: float = 0.38   # radians a press
const _WORDS: Array = ["Back (Esc)", "Photo", "Turn", "Serve the next", "%d waiting", "Sold here %d · %s",  # i18n
	"Last: %s bought %s", "Photo saved: %s"]  # i18n

var market: MarketBase
var slot: BuildingSlot
var play: GamePlay
var hud: GameHud
var hide_also: Array[Node] = []
var folder: String = PhotoMode.FOLDER
var _camera: Camera3D
var _bar: Control
var _line: Label
var _last: Label
var _serve: Button
var _serve_box: Control
var _angle: float = 0.0
var _glide: float = 0.0
var _from: Transform3D
var _from_fov: float = 30.0
var _from_local: Transform3D
var _closing: bool = false
var _refresh: float = 0.0


func _ready() -> void:
	layer = 44
	if hud != null:
		hud.visible = false
	for n: Node in hide_also:
		n.set(&"visible", false)
	# (the market's own camera is borrowed: its rig stops placing it while the front view runs; no second camera)
	_camera = market.camera.camera
	_from = _camera.global_transform
	_from_local = _camera.transform
	_from_fov = _camera.fov
	market.camera.input_enabled = false
	market.camera.set_process(false)
	_glide = 0.0
	_build_bar()
	_update_bar()


## The camera's place in front of the building (turned by `_angle` around it).
func target_transform() -> Transform3D:
	return transform_for(market, slot, _angle)


static func transform_for(on: MarketBase, at: BuildingSlot, angle: float = 0.0) -> Transform3D:
	var node := on.building_nodes.get(at.id) as Node3D
	var base: Vector3 = node.global_position if node != null else at.position
	var f: Vector3 = at.front().rotated(Vector3.UP, angle)
	var side: Vector3 = f.cross(Vector3.UP).normalized()
	var eye: Vector3 = base + f * OUT + side * SIDE + Vector3.UP * UP
	var look: Vector3 = base + at.front() * LOOK_OUT + Vector3.UP * LOOK_UP
	return Transform3D(Basis.looking_at(look - eye, Vector3.UP), eye)


## A front view taken quietly, without moving the player's camera (the report's highlight, game-flow 6): a small
## second viewport on the same world renders once from the front view's spot.
static func capture(on: MarketBase, at: BuildingSlot, size: Vector2i = Vector2i(480, 270)) -> Image:
	var vp := SubViewport.new()
	vp.size = size
	vp.world_3d = on.get_viewport().world_3d
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.fov = FOV
	vp.add_child(cam)
	on.add_child(vp)
	cam.global_transform = transform_for(on, at)
	cam.current = true
	for i: int in 2:
		await RenderingServer.frame_post_draw
	var img: Image = null
	if is_instance_valid(vp):
		img = vp.get_texture().get_image()
		vp.queue_free()
	return img


func _process(delta: float) -> void:
	if _camera == null:
		return
	var goal: Transform3D = target_transform()
	if _closing:
		_glide = maxf(0.0, _glide - delta / GLIDE)
	else:
		_glide = minf(1.0, _glide + delta / GLIDE)
	var t: float = smoothstep(0.0, 1.0, _glide)
	_camera.global_transform = _from.interpolate_with(goal, t)
	_camera.fov = lerpf(_from_fov, FOV, t)
	if _closing and _glide <= 0.0:
		_finish()
		return
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.5
		_update_bar()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
	elif key.keycode == KEY_H:
		get_viewport().set_input_as_handled()
		_toggle_bar()
	elif key.keycode == KEY_Q or key.keycode == KEY_LEFT:
		get_viewport().set_input_as_handled()
		_angle -= TURN_STEP
	elif key.keycode == KEY_E or key.keycode == KEY_RIGHT:
		get_viewport().set_input_as_handled()
		_angle += TURN_STEP


func _build_bar() -> void:
	_bar = UiPanel.make(&"sheet", Vector4(18, 10, 18, 12))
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
	var title: Label = UiStyle.title(tr(slot.display_name), 14, UiPanel.TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	_line = UiStyle.label("", 10, Color("ffd27a"))
	_line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_line)
	_last = UiStyle.label("", 9, Color(UiPanel.TEXT, 0.75))
	_last.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_last.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_last)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	for side: int in [-1, 1]:
		var tb: Button = Icons.round_button("rotate", tr("Turn"), 40.0)
		if side < 0:
			(tb.get_child(0) as TextureRect).flip_h = true
		var dir: int = side
		tb.pressed.connect(func() -> void: _angle += TURN_STEP * dir)
		row.add_child(Icons.captioned(tb, tr("Turn"), 50.0))
	_serve = Icons.round_button("person", tr("Serve the next"), 44.0, &"primary")
	_serve.pressed.connect(func() -> void:
		if play != null:
			play.serve_line(market, String(slot.id)))
	_serve_box = Icons.captioned(_serve, tr("Serve the next"), 80.0)
	row.add_child(_serve_box)
	var shoot: Button = Icons.round_button("camera", tr("Photo"), 44.0)
	shoot.pressed.connect(take_photo)
	row.add_child(Icons.captioned(shoot, tr("Photo"), 56.0))
	# D706 (the owner: "a hide button for this card, so the player can see the full screen"): the card away; a small eye
	# in the corner (or H) brings it back
	var hide_b: Button = Icons.round_button("eye_off", tr("Hide (H)"), 40.0)
	hide_b.pressed.connect(_toggle_bar)
	row.add_child(Icons.captioned(hide_b, tr("Hide (H)").get_slice(" (", 0), 50.0))
	var back: Button = Icons.round_button("close", tr("Back (Esc)"), 40.0)
	back.pressed.connect(close)
	row.add_child(Icons.captioned(back, tr("Back (Esc)").get_slice(" (", 0), 52.0))
	_show_b = Icons.round_button("eye", tr("Show the card (H)"), 40.0)
	_show_b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_show_b.offset_left = -64
	_show_b.offset_top = -64
	_show_b.offset_right = -20
	_show_b.offset_bottom = -20
	_show_b.visible = false
	_show_b.pressed.connect(_toggle_bar)
	add_child(_show_b)


var _show_b: Button


func _toggle_bar() -> void:
	_bar.visible = not _bar.visible
	_show_b.visible = not _bar.visible


func _update_bar() -> void:
	var game: GameState = market.game
	var store := String(slot.id)
	var waiting: int = market.visitors.line_length(store) if market.visitors != null else 0
	var sales: Array = MarketRules.sales_at(game, store) if game != null else []
	var coins: int = 0
	for e: Variant in sales:
		if not bool(e.fox):
			coins += int(e.paid)
	_line.text = (tr("%d waiting") % waiting) + "   ·   " + (tr("Sold here %d · %s") % [sales.size(), Money.t("%d銭") % coins])
	if not sales.is_empty() and play != null:
		var e: Dictionary = sales[0]
		var pr: CustomerProfile = play._profile(String(e.who))
		var item: ItemData = game.items.get(StringName(String(e.item))) as ItemData
		_last.text = tr("Last: %s bought %s") % [tr(pr.character.display_name) if pr != null else "?", tr(item.display_name) if item != null else String(e.item)]
	else:
		_last.text = ""
	if _serve != null:
		var by_hand: bool = false  # (D224: places serve themselves)
		_serve_box.visible = by_hand
		_serve.disabled = waiting <= 0


## The view without the bar, saved as a PNG in the photos folder (like photo mode's).
func take_photo() -> String:
	var was: bool = _bar.visible
	_bar.visible = false
	_show_b.visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	_bar.visible = was
	_show_b.visible = not was
	DirAccess.make_dir_recursive_absolute(folder)
	var t: Dictionary = Time.get_datetime_dict_from_system()
	var path: String = folder.path_join("hibi_market_%04d%02d%02d_%02d%02d%02d_front.png" % [t.year, t.month, t.day, t.hour, t.minute, t.second])
	img.save_png(path)
	_last.text = tr("Photo saved: %s") % ProjectSettings.globalize_path(path)
	_refresh = 3.0  # (the message stays a moment)
	return path


func is_closing() -> bool:
	return _closing


## Back to the market view: the camera glides back up, then the interface returns.
func close() -> void:
	if _closing or is_queued_for_deletion():
		return
	_closing = true
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	create_tween().tween_property(_bar, ^"modulate:a", 0.0, 0.25)  # (the bar fades as the camera glides back)


## Done at once (another front view opens while this one is still gliding back).
func finish_now() -> void:
	if not is_queued_for_deletion():
		_finish()


func _finish() -> void:
	if is_queued_for_deletion():
		return
	if _camera != null and is_instance_valid(_camera):
		_camera.transform = _from_local
		_camera.fov = _from_fov
	_camera = null
	if market.camera != null:
		market.camera.set_process(true)
		market.camera.input_enabled = true
	if hud != null:
		hud.visible = true
	for n: Node in hide_also:
		if is_instance_valid(n):
			n.set(&"visible", true)
	closed.emit()
	queue_free()
