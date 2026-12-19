class_name CardPicker
extends CanvasLayer
## D559 (the owner, a screenshot of a job dropdown: "make a selector for the game and use it instead of this, like a
## list of item cards"): the game's own selector. CardPicker.button() is the field: what is chosen now (its picture,
## its name, a ▾); pressed, it opens a sheet of small cards (a picture and a name each, the chosen one lit), with a ✕;
## a card chosen closes it and calls back. Used in place of every OptionButton in the game.

const CARD: Vector2 = Vector2(132, 92)
const CARD_DETAILED: Vector2 = Vector2(176, 168)  # (D607: room for what each one is; D720: and who works there)
var _card_size: Vector2 = CARD
const COLUMNS: int = 4

var title_text: String = ""
var options: Array = []  # [[label, icon id or "", (what it is: D607)], …]
## D607: a face beside the title (who is being given a job).
var face: Texture2D
var current: int = -1
var on_pick: Callable


## The field showing `options[current]`; pressing it opens the picker. `on_pick(i)` when a card is chosen.
static func button(choices: Array, chosen: int, picked: Callable, sheet_title: String = "", width: float = 180.0) -> Button:
	var b: Button = UiStyle.night_button("", 10)
	b.custom_minimum_size = Vector2(width, 34)
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.clip_text = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_show(b, choices, chosen)
	# (D563, the owner's log: picking a job refreshed the window, which freed this field while its picker still held it:
	# the field held loosely; the choice made first, the field updated only if it is still there)
	# (D603, the owner: "clicking the job field does nothing" on a staff card: a window that patches its rows in place
	# moved this press onto the button on screen while it still named the copy, freed at once; bound to its own
	# button, the press stays with that button and opens from it)
	var open_from := func(field: Button) -> void:
		if field == null or not is_instance_valid(field) or not field.is_inside_tree():
			return
		var ref: WeakRef = weakref(field)
		var p := CardPicker.new()
		p.title_text = sheet_title
		p.options = choices
		p.current = int(field.get_meta(&"chosen", chosen))
		p.on_pick = func(i: int) -> void:
			var still := ref.get_ref() as Button
			if still != null:
				still.set_meta(&"chosen", i)
				_show(still, choices, i)
			picked.call(i)
		# (D709, the owner: "the language list opened behind the settings": always one layer over what opened it)
		var host: Node = field.get_parent()
		while host != null and not host is CanvasLayer:
			host = host.get_parent()
		p.set_meta(&"layer", maxi(60, (host as CanvasLayer).layer + 1 if host != null else 60))
		field.get_tree().root.add_child(p)
	b.pressed.connect(open_from.bind(b))
	return b


static func _show(b: Button, choices: Array, i: int) -> void:
	var item: Array = choices[i] if i >= 0 and i < choices.size() else ["—", ""]
	b.text = "  %s   ▼" % String(item[0])  # (D870: ▼, which the game's fonts have)
	var icon_id: String = String(item[1]) if item.size() > 1 else ""
	b.icon = Icons.best(icon_id) if not icon_id.is_empty() else null
	b.expand_icon = false
	b.add_theme_constant_override(&"icon_max_width", 20)


func _ready() -> void:
	layer = int(get_meta(&"layer", 60))
	ModalGate.join(self)  # (D709: one pop-up at a time; the one it came from shows again after)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.08, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	# (D1011, the owner: "a pop-up closes only with its close button or Esc, not a click outside": the shade only
	# blocks the world)
	add_child(shade)
	var panel: UiPanel = UiPanel.make(&"sheet", Vector4(20, 16, 20, 18))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 10)
	if face != null:
		var f := TextureRect.new()
		f.texture = face
		f.custom_minimum_size = Vector2(44, 44)
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		head.add_child(f)
	var t: Label = UiStyle.title(title_text, 16)
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var x: Button = UiStyle.close_button()
	x.pressed.connect(queue_free)
	head.add_child(x)
	col.add_child(head)
	_card_size = CARD_DETAILED if options.any(func(o: Array) -> bool: return o.size() > 2 and not String(o[2]).is_empty()) else CARD
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = mini(COLUMNS, maxi(1, options.size()))
	grid.add_theme_constant_override(&"h_separation", 8)
	grid.add_theme_constant_override(&"v_separation", 8)
	scroll.add_child(grid)
	col.add_child(scroll)
	for i: int in options.size():
		grid.add_child(_card(i))
	var rows: int = ceili(float(options.size()) / grid.columns)
	var room: float = get_viewport().get_visible_rect().size.y - 160.0
	scroll.custom_minimum_size = Vector2(grid.columns * (_card_size.x + 8), minf(rows * (_card_size.y + 8), room))
	panel.offset_left = -(scroll.custom_minimum_size.x + 40) / 2.0
	panel.offset_right = -panel.offset_left
	panel.offset_top = -(scroll.custom_minimum_size.y + 90) / 2.0
	panel.offset_bottom = -panel.offset_top


func _card(i: int) -> Button:
	var item: Array = options[i]
	var b := Button.new()
	b.custom_minimum_size = _card_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var chosen: bool = i == current
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.32, 0.22, 0.1, 0.85) if chosen else Color(0.1, 0.1, 0.2, 0.6 if state != "hover" else 0.85)
		box.border_color = Color(1.0, 0.82, 0.48, 1.0 if chosen or state == "hover" else 0.25)
		box.set_border_width_all(2 if chosen or state == "hover" else 1)
		box.set_corner_radius_all(10)
		box.draw_center = state != "focus"
		b.add_theme_stylebox_override(state, box)
	var inner := VBoxContainer.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.offset_top = 8
	inner.offset_bottom = -6
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_theme_constant_override(&"separation", 4)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(inner)
	var icon_id: String = String(item[1]) if item.size() > 1 else ""
	if not icon_id.is_empty():
		var pic := TextureRect.new()
		pic.texture = Icons.best(icon_id)
		pic.custom_minimum_size = Vector2(0, 40)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if Icons.is_line(icon_id):
			pic.material = Icons.glow_material(&"default")
		inner.add_child(pic)
	var n: Label = UiStyle.label(String(item[0]), 9, Color("ffd27a") if chosen else UiPanel.TEXT)
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(_card_size.x - 12, 0)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(n)
	if item.size() > 2 and not String(item[2]).is_empty():  # (D607: what it is, in a few words)
		var what: Label = UiStyle.label(String(item[2]), 8, Color(UiPanel.TEXT, 0.72))
		what.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.custom_minimum_size = Vector2(_card_size.x - 14, 0)
		what.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(what)
	if item.size() > 3 and not String(item[3]).is_empty():  # (D720: a line of its own: who works there by day and night)
		var extra: Label = UiStyle.label(String(item[3]), 8, Color(0.62, 0.86, 1.0))
		extra.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		extra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		extra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		extra.custom_minimum_size = Vector2(_card_size.x - 14, 0)
		extra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(extra)
	# (D1183, the owner: "a card that says it needs a level: disable it"): a fifth entry true: locked, greyed, not chosen
	if item.size() > 4 and bool(item[4]) and i != current:
		b.disabled = true
		b.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
		b.modulate = Color(1, 1, 1, 0.45)
		return b
	b.pressed.connect(func() -> void:
		queue_free()
		if i != current and on_pick.is_valid():
			on_pick.call(i))
	return b


## D1011: Esc closes it (as its ✕); a click outside does nothing.
func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		queue_free()
