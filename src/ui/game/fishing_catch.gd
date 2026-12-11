class_name FishingCatch
extends CanvasLayer
## The timing catch (D100, a view only): a bar under the screen's middle with a float gliding back and forth and a
## bright zone where the fish bites; click (or Space) while the float is in it. "perfect" in its middle, "good" in it,
## "miss" outside or after 4 seconds. Never a punishment: a miss still lands a small catch (the rules decide what).

signal finished(quality: String)

const WIDTH: float = 360.0
const SPEED: float = 1.15        # (bar widths a second)
const TIMEOUT: float = 4.0

var _t: float = 0.0
var _pos: float = 0.0
var _dir: float = 1.0
var _zone: Vector2 = Vector2(0.55, 0.75)
var _float: Control
var _done: bool = false


func _ready() -> void:
	ModalGate.join(self)  # (polish-01 item 34: while open, the world gets no input)
	layer = 36
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_strike())
	add_child(root)
	var card: UiPanel = UiPanel.make(&"sheet", Vector4(20, 14, 20, 16))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.62
	card.anchor_bottom = 0.62
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(col)
	col.add_child(Icons.close_row(func() -> void: _finish("miss")))  # (11 Dec: every pop-up has its ✕: give up)
	var hint: Label = UiStyle.label(tr("Click when the float is in the light!"), 11, UiPanel.TEXT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(hint)
	var bar := Panel.new()
	bar.custom_minimum_size = Vector2(WIDTH, 26)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.12, 0.26, 0.38, 0.9)
	box.set_corner_radius_all(13)
	bar.add_theme_stylebox_override(&"panel", box)
	col.add_child(bar)
	var start: float = randf_range(0.15, 0.7)
	_zone = Vector2(start, start + randf_range(0.16, 0.22))
	var zone := ColorRect.new()
	zone.color = Color(0.55, 0.92, 0.66, 0.75)
	zone.position = Vector2(_zone.x * WIDTH, 3)
	zone.size = Vector2((_zone.y - _zone.x) * WIDTH, 20)
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(zone)
	var sweet := ColorRect.new()  # (the perfect middle)
	sweet.color = Color(1.0, 0.86, 0.45, 0.95)
	var mid: float = (_zone.x + _zone.y) / 2.0
	sweet.position = Vector2((mid - 0.03) * WIDTH, 3)
	sweet.size = Vector2(0.06 * WIDTH, 20)
	sweet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(sweet)
	_float = TextureRect.new()
	(_float as TextureRect).texture = Icons.best("ayu")
	(_float as TextureRect).expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	(_float as TextureRect).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_float.size = Vector2(34, 34)
	_float.position = Vector2(-17, -4)
	_float.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(_float)
	UiMotion.pop_in(card, 0.94)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_pos += _dir * SPEED * delta
	if _pos >= 1.0 or _pos <= 0.0:
		_pos = clampf(_pos, 0.0, 1.0)
		_dir = -_dir
	_float.position.x = _pos * WIDTH - 17.0
	if _t >= TIMEOUT:
		_finish("miss")


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and (key.keycode == KEY_SPACE or key.keycode == KEY_ENTER):
		get_viewport().set_input_as_handled()
		_strike()


func _strike() -> void:
	if _done:
		return
	var mid: float = (_zone.x + _zone.y) / 2.0
	if absf(_pos - mid) <= 0.035:
		_finish("perfect")
	elif _pos >= _zone.x and _pos <= _zone.y:
		_finish("good")
	else:
		_finish("miss")


func _finish(quality: String) -> void:
	_done = true
	finished.emit(quality)
	queue_free()
