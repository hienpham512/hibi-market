class_name ActionPanel
extends UiPanel
## The game's one interaction panel (a view only: src/ui): a title, lines, progress bars and buttons, filled by
## whoever opened it (a field, a workshop, a store, the storehouse, the shop). It rebuilds itself every half second
## while open, so timers count down. Esc or the close button closes it.

signal closed

var _fill: Callable
## D226 (the owner: "keep the orders window open until the player closes it"): world clicks and other pop-ups leave a
## sticky panel open; only its own close (or Esc) closes it.
var sticky: bool = false
var _box: VBoxContainer
var _title: Label
var _refresh: float = 0.0
var _scroll: ScrollContainer
const MAX_HEIGHT: float = 380.0


func _ready() -> void:
	kind = &"sheet"
	pad = Vector4(26, 20, 26, 24)
	super._ready()
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -250  # (centred, above the HUD's row of buttons)
	offset_right = 250
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_bottom = -78
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	mouse_filter = Control.MOUSE_FILTER_STOP
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override(&"separation", 6)
	add_child(outer)
	var head := HBoxContainer.new()
	outer.add_child(head)
	_title = UiStyle.title("", 15)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var close: Button = UiStyle.seal_close()
	close.pressed.connect(hide_panel)
	head.add_child(close)
	var scroll := ScrollContainer.new()  # (long lists, like the shop, scroll inside a panel no taller than the screen)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(470, 0)
	outer.add_child(scroll)
	_scroll = scroll
	_box = VBoxContainer.new()
	_box.add_theme_constant_override(&"separation", 5)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_box)
	visible = false


## Opens with a title and a filler (called now and every half second with this panel to add its rows).
func open(title: String, fill: Callable) -> void:
	sticky = false  # (the fill sets it again for the orders window: D226)
	if _scroll != null and _title.text != title:
		_scroll.scroll_vertical = 0
	_title.text = title
	_fill = fill
	visible = true
	var hud := get_parent() as GameHud
	if hud != null:  # (one thing open at a time: the others go)
		hud.close_popups(self)
	_rebuild()


func hide_panel() -> void:
	sticky = false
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


## The contents are built in a fresh box and swapped in only if they differ from what is shown; the old box leaves
## at once (never two sets on screen for a frame: no blinking).
func _rebuild() -> void:
	if UiStyle.dropdown_open(self):  # (polish-01 item 35: never under an open dropdown)
		return
	var kept: int = _scroll.scroll_vertical if _scroll != null else 0
	var old: VBoxContainer = _box
	_box = VBoxContainer.new()
	_box.add_theme_constant_override(&"separation", 5)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _fill.is_valid():
		_fill.call(self)
	if old != null and is_instance_valid(old) and old.get_parent() != null and UiStyle.signature(old) == UiStyle.signature(_box):
		_box.free()
		_box = old
		return
	if old != null and is_instance_valid(old):
		if old.get_parent() != null:
			old.get_parent().remove_child(old)
		old.queue_free()
	_scroll.add_child(_box)
	_scroll.custom_minimum_size.y = minf(_box.get_combined_minimum_size().y, MAX_HEIGHT)
	_scroll.set_deferred(&"scroll_vertical", kept)  # (the timers' refresh never moves the list)
	UiStyle.recheck_hover(self)  # (polish-01 item 33)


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


## A row built by the caller (icons, amounts, buttons).
func add_row(row: Control) -> void:
	_box.add_child(row)


## A section title on a coloured ribbon.
func ribbon(text: String) -> void:
	var pill: UiPanel = UiPanel.make(&"title")  # (an indigo noren cloth)
	var l: Label = UiStyle.label(text, 10, UiPanel.ON_TITLE)
	pill.add_child(l)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_box.add_child(pill)


## A grid of picture cards: each [icon id, name, action, enabled, price/count text]. The name shows under the
## picture, small; the price on a pill.
func grid(entries: Array, columns: int = 5) -> void:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override(&"h_separation", 8)
	g.add_theme_constant_override(&"v_separation", 8)
	for e: Array in entries:
		var col := VBoxContainer.new()
		col.add_theme_constant_override(&"separation", 6)
		col.custom_minimum_size = Vector2(64, 0)
		var action: Callable = e[2]
		var art: bool = Icons.get_icon(String(e[0])) != null  # (full art when there is some, else the line icon)
		var b: Button = Icons.round_button(String(e[0]), String(e[1]), 58.0, &"default", String(e[4]) if e.size() > 4 else "", "", art)
		b.disabled = not bool(e[3]) if e.size() > 3 else false
		b.pressed.connect(func() -> void: action.call())
		var holder := CenterContainer.new()
		holder.add_child(b)
		col.add_child(holder)
		var name_label: Label = UiStyle.label(String(e[1]), 8, UiStyle.MUTED)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		Icons.fit_caption(name_label, 64.0)  # (polish-04 #5: a fixed two-line name area)
		col.add_child(name_label)
		g.add_child(col)
	_box.add_child(g)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		hide_panel()
		get_viewport().set_input_as_handled()
