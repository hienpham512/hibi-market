class_name ActionPanel
extends PanelContainer
## The game's one interaction panel (a view only: src/ui): a title, lines, progress bars and buttons, filled by
## whoever opened it (a field, a workshop, a store, the storehouse, the shop). It rebuilds itself every half second
## while open, so timers count down. Esc or the close button closes it.

signal closed

var _fill: Callable
var _box: VBoxContainer
var _title: Label
var _refresh: float = 0.0
var _scroll: ScrollContainer
const MAX_HEIGHT: float = 330.0


func _ready() -> void:
	add_theme_stylebox_override(&"panel", UiStyle.window_frame())
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -150  # (starts right of the HUD's buttons and grows to the right: it never covers them)
	offset_right = 230
	grow_horizontal = Control.GROW_DIRECTION_END
	offset_bottom = -12
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	mouse_filter = Control.MOUSE_FILTER_STOP
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override(&"separation", 6)
	add_child(outer)
	var head := HBoxContainer.new()
	outer.add_child(head)
	_title = UiStyle.title("", 13)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var close: Button = UiStyle.close_button()
	close.pressed.connect(hide_panel)
	head.add_child(close)
	var scroll := ScrollContainer.new()  # (long lists, like the shop, scroll inside a panel no taller than the screen)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(360, 0)
	outer.add_child(scroll)
	_scroll = scroll
	_box = VBoxContainer.new()
	_box.add_theme_constant_override(&"separation", 5)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_box)
	visible = false


## Opens with a title and a filler (called now and every half second with this panel to add its rows).
func open(title: String, fill: Callable) -> void:
	if _scroll != null and _title.text != title:
		_scroll.scroll_vertical = 0
	_title.text = title
	_fill = fill
	visible = true
	_rebuild()


func hide_panel() -> void:
	if visible:
		visible = false
		_fill = Callable()
		closed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.5
		_rebuild()


func _rebuild() -> void:
	var kept: int = _scroll.scroll_vertical if _scroll != null else 0
	for c: Node in _box.get_children():
		c.queue_free()
	if _fill.is_valid():
		_fill.call(self)
	await get_tree().process_frame
	if _scroll != null and is_instance_valid(_box):
		_scroll.custom_minimum_size.y = minf(_box.get_combined_minimum_size().y, MAX_HEIGHT)
		_scroll.scroll_vertical = kept  # (the timers' refresh never moves the list)


func line(text: String, colour: Color = UiStyle.TEXT, size: int = 10) -> Label:
	var l: Label = UiStyle.label(text, size, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(l)
	return l


func bar(value: float, text: String) -> void:
	var row := HBoxContainer.new()
	var p := ProgressBar.new()
	p.min_value = 0.0
	p.max_value = 1.0
	p.value = value
	p.show_percentage = false
	p.custom_minimum_size = Vector2(200, 14)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(p)
	row.add_child(UiStyle.label(text, 10))
	_box.add_child(row)


## A button; disabled (with a reason shown) when `enabled` is false.
func button(text: String, action: Callable, enabled: bool = true) -> Button:
	var b: Button = UiStyle.button(text, 10)
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not enabled
	b.pressed.connect(func() -> void:
		action.call()
		_refresh = 0.0)
	_box.add_child(b)
	return b


## Several small buttons on one row.
func buttons(entries: Array) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 4)
	for e: Array in entries:
		var b: Button = UiStyle.button(String(e[0]), 9)
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = e.size() > 2 and not bool(e[2])
		var act: Callable = e[1]
		b.pressed.connect(func() -> void:
			act.call()
			_refresh = 0.0)
		row.add_child(b)
	_box.add_child(row)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		hide_panel()
		get_viewport().set_input_as_handled()
