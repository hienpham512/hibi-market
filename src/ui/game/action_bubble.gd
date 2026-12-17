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
var _tray: UiPanel
var _row: GridContainer
## Buttons per line: longer choices wrap into a grid (the owner, 8 Dec: no long horizontal lists).
const PER_LINE: int = 4
var _top: VBoxContainer
var _refresh: float = 0.0
var _after_action: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_tray = UiPanel.make(&"small", Vector4(16, 12, 16, 16))
	add_child(_tray)
	_top = VBoxContainer.new()
	_top.add_theme_constant_override(&"separation", 4)
	_tray.add_child(_top)
	UiStyle.recheck_hover(self)  # (polish-01 item 33)
	visible = false


## `at` in the place's own space (places stand at the origin); the camera is the screen's current one.
func open(at: Vector3, _rig: Node, fill: Callable) -> void:
	anchor = at
	_fill = fill
	visible = true
	var hud := get_parent() as GameHud
	if hud != null:  # (one thing open at a time: the others go)
		hud.close_popups(self)
	_rebuild()


func close() -> void:
	visible = false
	_fill = Callable()
	_after_action = false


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


## Built fresh and swapped in only when something shown changed; the old contents leave at once (no blinking).
func _rebuild() -> void:
	_refresh = REFRESH
	var old: VBoxContainer = _top
	_top = VBoxContainer.new()
	_top.add_theme_constant_override(&"separation", 4)
	_row = null
	_top.add_child(Icons.close_row(close, 24.0))  # (the owner, 11 Dec: every pop-up has its ✕)
	if _fill.is_valid():
		_fill.call(self)
	if _after_action:  # (an action was just done: if nothing more can be done here, the bubble goes)
		_after_action = false
		var any: bool = _top.find_children("*", "Button", true, false).any(func(n: Node) -> bool: return not (n as Button).disabled and n.name != "Close")
		if not any:
			_top.free()
			_top = old
			close()
			return
	if old != null and is_instance_valid(old) and old.get_parent() != null and UiStyle.signature(old) == UiStyle.signature(_top):
		_top.free()
		_top = old
		return
	if old != null and is_instance_valid(old):
		if old.get_parent() != null:
			old.get_parent().remove_child(old)
		old.queue_free()
	_tray.add_child(_top)


func _ensure_row() -> GridContainer:
	if _row == null:
		_row = GridContainer.new()
		_row.columns = 1
		_row.add_theme_constant_override(&"h_separation", 8)
		_row.add_theme_constant_override(&"v_separation", 6)
		var holder := CenterContainer.new()
		holder.add_child(_row)
		_top.add_child(holder)
	_row.columns = mini(PER_LINE, _row.get_child_count() + 1)
	return _row


## A title line: an icon (optional) and a few words (the object's name).
func header(icon_id: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 4)
	if not icon_id.is_empty() and Icons.best(icon_id) != null:
		var pic := TextureRect.new()
		pic.texture = Icons.best(icon_id)
		if Icons.is_line(icon_id):
			pic.material = Icons.glow_material(&"active")
		pic.custom_minimum_size = Vector2(22, 22)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(pic)
	var l: Label = UiStyle.title(text, 13)  # (D492: a size larger)
	row.add_child(l)
	_top.add_child(row)
	_row = null


## D656: a short line of words, wrapping (what someone does, what something needs).
func text(words: String) -> void:
	var l: Label = UiStyle.label(words, 9, Color(UiStyle.TEXT, 0.85))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(260, 0)
	_top.add_child(l)
	_row = null


## A round picture button in the current row.
## After an action the bubble stays (the owner, 8 Dec: "no need to close every action, it depends on the situation"):
## it refreshes, and closes by itself only when nothing is left to do there (no button that can be pressed). `close`:
## actions that hand the player a tool to sweep over things (a seed, the sickle) or take them somewhere else.
func action(icon_id: String, tip: String, do: Callable, enabled: bool = true, badge: String = "",
		button_kind: StringName = &"default", size: float = 52.0, close_after: bool = false) -> Button:
	var b: Button = Icons.round_button(icon_id, tip, size, button_kind, badge)
	b.disabled = not enabled
	b.pressed.connect(func() -> void:
		if close_after:
			close()
		else:
			_refresh = 0.2
			_after_action = true
		do.call())
	_ensure_row().add_child(Icons.captioned(b, tip, maxf(size + 10.0, 56.0)))
	return b


## Polish-04 #19: the Rush button (one size everywhere: filled icon, price, currency), with its name under it.
func rush(price: int, fox: bool, do: Callable, enabled: bool = true) -> Button:
	var b: Button = UiStyle.rush_button(price, fox)
	b.disabled = not enabled
	b.pressed.connect(func() -> void:
		close()
		do.call())
	_ensure_row().add_child(Icons.captioned(b, tr("Rush with kokorozuke") if fox else tr("Rush: finish now"), 104.0))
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
## `size`: the pictures' size (D589, the owner: "the icon is too small": an order's goods at 44).
func amounts(pairs: Array, size: float = 22.0) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 8 if size < 30.0 else 12)
	for pair: Array in pairs:
		row.add_child(Icons.amount(String(pair[0]), String(pair[1]), size, pair[2] if pair.size() > 2 else UiStyle.TEXT))
	_top.add_child(row)
	_row = null


## D492 (the owner: "too small info", a customer's wish): what someone would like, large: the good's picture, its name
## and how many (have / need, green once there are enough), then the rewards at a readable size.
func wish(item_id: String, have: int, need: int, rewards: Array) -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	var ask: Label = UiStyle.label(tr("Would like"), 10, Color(UiPanel.TEXT, 0.7))
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(ask)
	var item := HBoxContainer.new()
	item.alignment = BoxContainer.ALIGNMENT_CENTER
	item.add_theme_constant_override(&"separation", 10)
	var pic := TextureRect.new()
	pic.texture = Icons.best(item_id)
	pic.custom_minimum_size = Vector2(60, 60)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if Icons.is_line(item_id):
		pic.material = Icons.glow_material(&"default")
	Icons._clickable(pic, item_id)  # (D919)
	item.add_child(pic)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override(&"separation", 0)
	var nm: Label = UiStyle.title(Icons.name_of(item_id), 13, UiPanel.TEXT)
	nm.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_child(nm)
	var count: Label = UiStyle.title("%d / %d" % [have, need], 16, UiStyle.GOOD if have >= need else Color("ff9c86"))
	count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_child(count)
	item.add_child(words)
	col.add_child(item)
	var gain := HBoxContainer.new()
	gain.alignment = BoxContainer.ALIGNMENT_CENTER
	gain.add_theme_constant_override(&"separation", 16)
	for pair: Array in rewards:
		var a: HBoxContainer = Icons.amount(String(pair[0]), String(pair[1]), 26.0, UiPanel.TEXT)
		var l := a.get_child(a.get_child_count() - 1) as Label
		l.add_theme_font_override(&"font", UiStyle.TITLE_FONT)
		l.add_theme_font_size_override(&"font_size", UiStyle.text_size(13))
		gain.add_child(a)
	col.add_child(gain)
	_top.add_child(col)
	_row = null


## D914 (the owner: "the window runs off the screen: make a proper one"): several costs at once, compact: "Needs", then
## each a picture with have / need under it (green once there are enough, red while short), side by side, wrapping.
func needs(list: Array) -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	var ask: Label = UiStyle.label(tr("Needs"), 10, Color(UiPanel.TEXT, 0.7))
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(ask)
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override(&"h_separation", 14)
	flow.add_theme_constant_override(&"v_separation", 8)
	flow.custom_minimum_size = Vector2(300, 0)
	for nd: Array in list:
		var have: int = int(nd[1])
		var need: int = int(nd[2])
		var tile := VBoxContainer.new()
		tile.add_theme_constant_override(&"separation", 2)
		tile.tooltip_text = Icons.name_of(String(nd[0]))
		var pic := TextureRect.new()
		pic.texture = Icons.best(String(nd[0]))
		pic.custom_minimum_size = Vector2(48, 48)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_PASS
		Icons._clickable(pic, String(nd[0]))  # (D919: its details on a click, its name on hover)
		tile.add_child(pic)
		var n: Label = UiStyle.title("%s / %s" % [_short(have), _short(need)], 11, UiStyle.GOOD if have >= need else Color("ff9c86"))
		n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_child(n)
		flow.add_child(tile)
	col.add_child(flow)
	_top.add_child(col)
	_row = null


static func _short(n: int) -> String:
	return "%.1fk" % (n / 1000.0) if n >= 10000 else str(n)


## A new row of buttons.
func new_row() -> void:
	_row = null


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
