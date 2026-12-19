class_name InfoCard
extends CanvasLayer
## Polish-01 items 5, 38 (a view only): the details of one thing (a good, a decoration, a building): its picture and
## name, then lines of facts with pictures (buy price, sell price and any special, grow time and yield, where it is
## made, from what and how long, what it does). Opens over a store window, which stays; × or Esc closes it.

var icon_id: String = ""
var title_text: String = ""
var lines: Array = []  # [icon id, words, value]
## Polish-02 #42: a decoration or building's model, shown turning in a small 3D view the player can drag round 360°.
## One view, made with the card and freed with it (nothing runs while it is closed).
var preview: PackedScene = null
const PREVIEW_SIZE: Vector2i = Vector2i(300, 260)
const AUTO_TURN: float = 14.0  # (degrees a second while not dragged)
var _turntable: Node3D
var _view: SubViewport
var _dragging: bool = false
var _auto: bool = true


## D531 (the owner: "the staff details should show the staff's avatar"): a picture of its own (a portrait), over icon_id.
var picture: Texture2D


func _ready() -> void:
	ModalGate.join(self)
	layer = 44
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.72)  # (over a store window: the window behind fades back)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	# (D1011, the owner: "a pop-up closes only with its close button or Esc, not a click outside": the shade only
	# blocks the world)
	add_child(shade)
	var card: UiPanel = UiPanel.make(&"sheet", Vector4(24, 14, 24, 20))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(420, 0)
	add_child(card)
	card.resized.connect(func() -> void:  # (polish-03 #34: never bigger than the screen: scaled to fit)
		var room: Vector2 = card.get_viewport_rect().size - Vector2(32, 32)
		var k: float = minf(1.0, minf(room.x / maxf(card.size.x, 1.0), room.y / maxf(card.size.y, 1.0)))
		card.pivot_offset = card.size / 2.0
		card.scale = Vector2.ONE * k)
	var solid := (card.get_theme_stylebox(&"panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	if solid != null:  # (over a window: a solid sheet, so nothing behind shows through the words)
		solid.bg_color.a = 0.97
		card.add_theme_stylebox_override(&"panel", solid)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 12)
	col.add_child(head)
	var pic := TextureRect.new()
	pic.texture = picture if picture != null else Icons.best(icon_id)  # (D531: a person's portrait when given)
	pic.custom_minimum_size = Vector2(64, 64)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(pic)
	var t: Label = UiStyle.title(title_text, 17)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.add_child(t)
	var x: Button = Icons.round_button("close", tr("Close (Esc)"), 30.0)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.pressed.connect(queue_free)
	head.add_child(x)
	# D938 (the owner: "over the screen again: put a scrollbar"): the facts scroll inside the card when there are more
	# than the screen holds; the card itself keeps its full size, its title and ✕ always on screen
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var facts := VBoxContainer.new()
	facts.add_theme_constant_override(&"separation", 8)
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var gap := MarginContainer.new()  # (room on the right for the bar)
	gap.add_theme_constant_override(&"margin_right", 12)
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.add_child(facts)
	scroll.add_child(gap)
	if preview != null:  # (the model on the left, its facts beside it: the card stays on the screen)
		var split := HBoxContainer.new()
		split.add_theme_constant_override(&"separation", 18)
		col.add_child(split)
		split.add_child(_preview_box())
		facts.add_theme_constant_override(&"separation", 6)
		facts.custom_minimum_size = Vector2(340, 0)
		scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		split.add_child(scroll)
	else:
		col.add_child(scroll)
	for line: Array in lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 10)
		var p := TextureRect.new()
		p.texture = Icons.best(String(line[0]))
		p.custom_minimum_size = Vector2(28, 28)
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if Icons.is_line(String(line[0])):
			p.material = Icons.glow_material(&"default")
		row.add_child(p)
		var w: Label = UiStyle.label(String(line[1]), 11, Color(UiPanel.TEXT, 0.8))
		w.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(w)
		if line[2] is Dictionary:  # (D1189, the owner: "show the items' icons here"): goods as pictures with how many
			var goods := HFlowContainer.new()
			goods.add_theme_constant_override(&"h_separation", 10)
			goods.alignment = FlowContainer.ALIGNMENT_END
			goods.custom_minimum_size = Vector2(170, 0)
			for gid: Variant in (line[2] as Dictionary):
				goods.add_child(Icons.amount(String(gid), "×%d" % int(line[2][gid]), 34.0))
			row.add_child(goods)
		else:
			var v: Label = UiStyle.title(String(line[2]), 12, Color("ffd27a"))
			v.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			if String(line[2]).length() > 16:  # (polish-03 #34: a long value wraps in its own width: never past the card)
				v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				v.custom_minimum_size = Vector2(170, 0)
				v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(v)
		# (D786, the owner: "every line of where and how to get it clickable: to that place, its window, its section"):
		# a line with somewhere to go: an arrow, a glow under the mouse, a click closes the card and goes there
		var go: Callable = line[3] if line.size() > 3 and line[3] is Callable else Callable()
		if go.is_valid():
			var arrow_sign: String = "→"
			var arrow: Label = UiStyle.title(arrow_sign, 14, Color("ffd27a"))
			row.add_child(arrow)
			var hit := PanelContainer.new()
			var calm := StyleBoxFlat.new()
			calm.bg_color = Color(1.0, 0.85, 0.6, 0.05)
			calm.set_corner_radius_all(8)
			calm.content_margin_left = 6
			calm.content_margin_right = 6
			calm.content_margin_top = 3
			calm.content_margin_bottom = 3
			var lit := calm.duplicate() as StyleBoxFlat
			lit.bg_color = Color(1.0, 0.85, 0.6, 0.16)
			lit.border_color = Color(1.0, 0.82, 0.48, 0.6)
			lit.set_border_width_all(1)
			hit.add_theme_stylebox_override(&"panel", calm)
			hit.mouse_filter = Control.MOUSE_FILTER_STOP
			hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			hit.tooltip_text = tr("Go there")
			hit.mouse_entered.connect(func() -> void: hit.add_theme_stylebox_override(&"panel", lit))
			hit.mouse_exited.connect(func() -> void: hit.add_theme_stylebox_override(&"panel", calm))
			hit.gui_input.connect(func(e: InputEvent) -> void:
				var mb := e as InputEventMouseButton
				if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					hit.accept_event()
					queue_free()  # (the card goes; the place opens)
					go.call())
			for ch: Node in row.get_children():
				if ch is Control:
					(ch as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
			hit.add_child(row)
			facts.add_child(hit)
			continue
		facts.add_child(row)
	_fit_scroll(scroll, gap, 0.0)
	gap.minimum_size_changed.connect(_fit_scroll.bind(scroll, gap, 0.0))  # (wrapped lines measured once laid out)
	UiMotion.pop_in(card, 0.9)


## D938: the facts' scroll as tall as they are, at most what the screen leaves under the title.
func _fit_scroll(scroll: ScrollContainer, content: Control, _col_h: float) -> void:
	if not is_instance_valid(scroll) or not is_instance_valid(content) or not scroll.is_inside_tree():
		return  # (the card is closing)
	var need: Vector2 = content.get_combined_minimum_size()
	var screen_h: float = scroll.get_viewport().get_visible_rect().size.y if scroll.get_viewport() != null else 720.0
	var most: float = maxf(160.0, screen_h - 64.0 - 140.0)  # (the card's margins, its title row, a gap at top and bottom)
	scroll.custom_minimum_size = Vector2(need.x, minf(need.y, most))


## The 3D view: the model on a turntable under a soft light, the camera fitted to its size.
func _preview_box() -> Control:
	var box := SubViewportContainer.new()
	box.stretch = false  # (a fixed little view: it never grows the card)
	box.custom_minimum_size = Vector2(PREVIEW_SIZE)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.mouse_default_cursor_shape = Control.CURSOR_DRAG
	box.tooltip_text = tr("Drag to turn it")
	_view = SubViewport.new()
	_view.size = PREVIEW_SIZE
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	box.add_child(_view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.8, 0.75)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.94, 0.84)
	_view.add_child(sun)
	_turntable = Node3D.new()
	_view.add_child(_turntable)
	var model: Node3D = preview.instantiate()
	_turntable.add_child(model)
	ToonMaterials.apply(model)
	var aabb: AABB = _bounds(model)
	model.position = -Vector3(aabb.get_center().x, aabb.position.y, aabb.get_center().z)
	var reach: float = maxf(aabb.size.length(), 0.5)
	var cam := Camera3D.new()
	cam.fov = 32.0
	_view.add_child(cam)
	var look := Vector3(0, aabb.size.y * 0.45, 0)
	cam.position = look + Vector3(0, reach * 0.55, reach * 1.25)
	cam.look_at_from_position(cam.position, look, Vector3.UP)
	box.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			_auto = false
		var mm := e as InputEventMouseMotion
		if mm != null and _dragging:
			_turntable.rotation_degrees.y += mm.relative.x * 0.6)
	return box


## The model's bounds in its own space (every part's transform down the tree, in or out of a scene).
static func _bounds(n: Node) -> AABB:
	var acc: Array = [null]
	_walk(n, Transform3D(), acc, true)
	return acc[0] if acc[0] != null else AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)


static func _walk(n: Node, xf: Transform3D, acc: Array, root: bool) -> void:
	var t: Transform3D = xf if root else xf * ((n as Node3D).transform if n is Node3D else Transform3D())
	var m := n as MeshInstance3D
	if m != null and m.mesh != null:
		var b: AABB = t * m.mesh.get_aabb()
		acc[0] = b if acc[0] == null else (acc[0] as AABB).merge(b)
	for c: Node in n.get_children():
		_walk(c, t, acc, false)


func _process(delta: float) -> void:
	if _turntable != null and _auto and not _dragging:
		_turntable.rotation_degrees.y += AUTO_TURN * delta


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:  # (D1011: Esc only, not any key)
		get_viewport().set_input_as_handled()
		queue_free()
