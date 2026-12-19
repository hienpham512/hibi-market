class_name SkillTreeScreen
extends CanvasLayer
## D409 (the owner 12 Dec: "the window overflows the screen; the skill tree can be zoomed and dragged like Path of
## Exile"): the skill tree on its own full screen over the game, as Path of Exile shows its passive tree: the round
## tree (SkillTreeView) filling it, drag to look round, the wheel to zoom; the points to spend at the top; ✕ or Esc
## closes it. Built again (keeping its place and zoom) after a point goes in. A view only: `build` fills the tree.

signal closed

var build: Callable              # (view: SkillTreeView) -> void: fills the tree with skills, ranks, branches
var title_text: String = ""
var _view: SkillTreeView
var _holder: MarginContainer
var _title: Label
var zoom: float = 0.62
var pan: Vector2 = Vector2.ZERO


func _ready() -> void:
	layer = 36  # (over the windows)
	set_meta(&"fits_itself", true)  # (D1212: a full screen of its own: ModalFit leaves it be)
	ModalGate.join(self)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.08, 0.97)  # (the window behind hidden: the tree alone)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 16
	col.offset_right = -16
	col.offset_top = 12
	col.offset_bottom = -12
	col.add_theme_constant_override(&"separation", 6)
	add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	_title = UiStyle.title(title_text, 16)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	# D484 (the owner: "the skill tree can be zoomed in and out; right-click takes the point back"): − and + beside the
	# wheel, and how to use the tree in one line
	var how: Label = UiStyle.label(tr("Click: learn · Right-click: take back · Drag: move · Wheel: zoom"), 9, Color(UiPanel.TEXT, 0.65))
	how.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(how)
	for step: int in [-1, 1]:
		var zb: Button = UiStyle.button("−" if step < 0 else "+", 14)
		zb.custom_minimum_size = Vector2(32, 30)
		zb.focus_mode = Control.FOCUS_NONE
		zb.tooltip_text = tr("Zoom out") if step < 0 else tr("Zoom in")
		var s: int = step
		zb.pressed.connect(func() -> void:
			if _view != null:
				_view.zoom_step(s))
		top.add_child(zb)
	var x: Button = UiStyle.close_button()
	x.pressed.connect(close)
	top.add_child(x)
	_holder = MarginContainer.new()
	_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_holder)
	refresh()


## The tree made again (after a point goes in), where it was looked at and as zoomed.
func refresh(new_title: String = "") -> void:
	if not new_title.is_empty():
		_title.text = new_title
	if _view != null:
		zoom = _view.zoom
		pan = _view.pan
		_view.queue_free()
	_view = SkillTreeView.new()
	_view.fill = true
	_view.zoom = zoom
	_view.pan = pan
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if build.is_valid():
		build.call(_view)
	_holder.add_child(_view)


func view() -> SkillTreeView:
	return _view


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
	elif key != null and key.pressed and _view != null and key.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]:
		get_viewport().set_input_as_handled()
		_view.zoom_step(1 if key.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD] else -1)
