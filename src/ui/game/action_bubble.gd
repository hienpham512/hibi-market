class_name ActionBubble
extends Control
## What can be done with the thing just clicked, beside it in the world (game-flow.md section 4: "actions beside what
## you click"; Hibi Town's plot bubbles): a small wood tray of round picture buttons over the object's screen spot,
## following it as the camera moves. Rebuilt twice a second (timers move on); Esc or a click elsewhere closes it.
## A view only: its buttons call what GamePlay gives them.

const REFRESH: float = 0.5
var camera: Camera3D
var anchor: Vector3 = Vector3.INF
var _fill: Callable
var _tray: PanelContainer
var _row: HBoxContainer
var _top: VBoxContainer
var _refresh: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_tray = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(UiStyle.CREAM, 0.94)
	box.border_color = UiStyle.WOOD
	box.set_border_width_all(3)
	box.border_width_bottom = 6
	box.set_corner_radius_all(22)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 6
	box.content_margin_bottom = 12
	box.shadow_color = Color(0, 0, 0, 0.2)
	box.shadow_size = 6
	box.anti_aliasing = true
	_tray.add_theme_stylebox_override(&"panel", box)
	add_child(_tray)
	_top = VBoxContainer.new()
	_top.add_theme_constant_override(&"separation", 4)
	_tray.add_child(_top)
	visible = false


## `at` in the place's own space (places stand at the origin); the camera is the screen's current one.
func open(at: Vector3, _rig: Node, fill: Callable) -> void:
	anchor = at
	_fill = fill
	visible = true
	_rebuild()


func close() -> void:
	visible = false
	_fill = Callable()


func is_open() -> bool:
	return visible


func _process(delta: float) -> void:
	if not visible:
		return
	_refresh -= delta
	if _refresh <= 0.0:
		_rebuild()
	camera = get_viewport().get_camera_3d()
	if camera == null or anchor == Vector3.INF or camera.is_position_behind(anchor):
		_tray.visible = false
		return
	_tray.visible = true
	var spot: Vector2 = camera.unproject_position(anchor)
	var size_now: Vector2 = _tray.get_combined_minimum_size()
	var screen: Vector2 = get_viewport_rect().size
	_tray.size = size_now
	_tray.position = Vector2(clampf(spot.x - size_now.x / 2.0, 8.0, screen.x - size_now.x - 8.0),
		clampf(spot.y - size_now.y - 18.0, 60.0, screen.y - size_now.y - 70.0))


func _rebuild() -> void:
	_refresh = REFRESH
	for c: Node in _top.get_children():
		c.queue_free()
	_row = null
	if _fill.is_valid():
		_fill.call(self)


func _ensure_row() -> HBoxContainer:
	if _row == null:
		_row = HBoxContainer.new()
		_row.add_theme_constant_override(&"separation", 8)
		_row.alignment = BoxContainer.ALIGNMENT_CENTER
		_top.add_child(_row)
	return _row


## A title line: an icon (optional) and a few words (the object's name).
func header(icon_id: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 4)
	if not icon_id.is_empty() and Icons.get_icon(icon_id) != null:
		var pic := TextureRect.new()
		pic.texture = Icons.get_icon(icon_id)
		pic.custom_minimum_size = Vector2(22, 22)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(pic)
	var l: Label = UiStyle.title(text, 12)
	row.add_child(l)
	_top.add_child(row)
	_row = null


## A round picture button in the current row.
func action(icon_id: String, tip: String, do: Callable, enabled: bool = true, badge: String = "",
		button_kind: StringName = &"default", size: float = 52.0) -> Button:
	var b: Button = Icons.round_button(icon_id, tip, size, button_kind, badge)
	b.disabled = not enabled
	b.pressed.connect(func() -> void:
		do.call()
		_refresh = 0.05)
	_ensure_row().add_child(b)
	return b


## A progress bar with a clock and the time left, on its own line.
func progress(fraction: float, text: String) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 4)
	row.add_child(Icons.amount("clock", "", 20.0))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(120, 14)
	bar.max_value = 1.0
	bar.value = fraction
	bar.show_percentage = false
	row.add_child(bar)
	var l: Label = UiStyle.label(text, 10)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(l)
	_top.add_child(row)
	_row = null


## A line of icons with numbers (what a shelf holds, what a recipe needs).
func amounts(pairs: Array) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 8)
	for pair: Array in pairs:
		row.add_child(Icons.amount(String(pair[0]), String(pair[1]), 22.0, pair[2] if pair.size() > 2 else UiStyle.TEXT))
	_top.add_child(row)
	_row = null


## A new row of buttons.
func new_row() -> void:
	_row = null


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
