class_name LevelUpCard
extends CanvasLayer
## The market's new level (a view only): a glass card with the level in a big star, and pictures of everything that
## level unlocks (crops, recipes, buildings, decorations), so the player sees what to try next, and the staff it lets
## you hire with what each does (polish-04 #36). Got it, its ✕, a click beside it or a key closes it.

signal closed

const CLOSE_AFTER: float = 3.0  # (D1282: was 5)
var _x: Button
## D583: "Hire one now" pressed (the game opens the staff window to hire).
signal hire_pressed
## D608: "Open the skill tree" pressed.
signal skills_pressed
## Polish-05 §5, D1304: the level-10 card's "Show me" (the mothership waiting at the port).
signal show_me_pressed
## D608 (the owner: "on the first level up, tell the player to fill the skill tree"): a skill point came with it.
var skill_point: bool = false

var level: int = 1
var unlocked: Array = []  # [icon id, name]
## Polish-04 #36: staff this level lets you hire: [portrait path, name, what they do, role]; shown first (D583).
var staff: Array = []
## D1304: words and a "Show me" button over the unlocks ("" none): the level-10 card's mothership.
var show_me_text: String = ""
## D1328 (the owner: "the level up to 7 should tell the player about the lantern festival"): what the market gains at
## this level, over the unlocks: [[line icon, title, words]].
var news: Array = []


func _ready() -> void:
	ModalGate.join(self)  # (polish-01 item 34: while open, the world gets no input)
	layer = 40
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.07, 0.04, 0.2)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	# (D1011, the owner: "a pop-up closes only with its close button or Esc, not a click outside": the shade only
	# blocks the world)
	add_child(shade)
	var card: UiPanel = UiPanel.make(&"sheet", Vector4(28, 16, 28, 18))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(card)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 6)
	card.add_child(col)
	var xrow: HBoxContainer = Icons.close_row(_close)  # (11 Dec: every pop-up has its ✕)
	col.add_child(xrow)
	_x = xrow.get_node("Close") as Button
	CloseCountdown.lock(_x, CLOSE_AFTER)  # (D1281, D1282: the ✕ and Esc work after a 3 s countdown)
	var star := Control.new()
	star.custom_minimum_size = Vector2(64, 64)
	col.add_child(star)
	var pic := TextureRect.new()
	pic.texture = Icons.line_texture("star")
	pic.material = Icons.glow_material(&"active")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	star.add_child(pic)
	var n: Label = UiStyle.title(str(level), 34, UiStyle.WORLD_TEXT)
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	n.add_theme_constant_override(&"outline_size", 8)
	n.add_theme_color_override(&"font_outline_color", Color(0.55, 0.32, 0.05))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.set_anchors_preset(Control.PRESET_FULL_RECT)
	star.add_child(n)
	var title: Label = UiStyle.title(tr("Town level %d!") % level, 20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	# D586 (the owner: "the level card overflows the screen"): the staff and the items in a box that scrolls when they
	# are more than the screen holds; the title and Got it always on screen
	var outer: VBoxContainer = col
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	col = VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	if skill_point:  # (D608: the skill point first; D622: inside the scrolling part, with the way to the tree)
		var sp: Label = UiStyle.title(tr("3 skill points to spend!"), 14)
		sp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(sp)
		var why: Label = UiStyle.label(tr("Learn a skill in the skill tree: each one makes your farm or market better."), 10, UiStyle.MUTED)
		why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.custom_minimum_size = Vector2(420, 0)
		col.add_child(why)
		var tree_b: Button = UiStyle.button(tr("Open the skill tree (K)"), 12)
		UiStyle.kind(tree_b, &"primary")
		tree_b.name = "SkillTree"
		tree_b.custom_minimum_size = Vector2(220, 34)
		tree_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tree_b.pressed.connect(func() -> void:
			skills_pressed.emit()
			_close())
		col.add_child(tree_b)
		col.add_child(HSeparator.new())
	if not staff.is_empty():  # (polish-04 #36: who can be hired now, and what they do)
		# D583 (the owner: "when a level unlocks hiring a seller or a farm helper, tell them to hire one; the special
		# unlock first, the items after"): the staff first, with a button that opens the staff window to hire
		var hire: Label = UiStyle.title(tr("New: you can hire staff!"), 14)
		hire.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(hire)
		var people := GridContainer.new()  # (two to a row: the card stays on screen)
		people.columns = 2
		people.add_theme_constant_override(&"h_separation", 22)
		people.add_theme_constant_override(&"v_separation", 8)
		people.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(people)
		for st: Array in staff.slice(0, 4):
			var row := HBoxContainer.new()
			row.add_theme_constant_override(&"separation", 8)
			var face := TextureRect.new()
			face.texture = load(String(st[0])) as Texture2D if ResourceLoader.exists(String(st[0])) else Icons.line_texture("person")
			face.custom_minimum_size = Vector2(40, 40)
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(face)
			var words := VBoxContainer.new()
			words.add_theme_constant_override(&"separation", 0)
			var who: Label = UiStyle.label(String(st[1]), 10, UiStyle.TEXT)
			who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			words.add_child(who)
			var what: Label = UiStyle.label(String(st[2]), 8, UiStyle.MUTED)
			what.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			what.custom_minimum_size = Vector2(250, 0)
			words.add_child(what)
			row.add_child(words)
			people.add_child(row)
		var go: Button = UiStyle.button(tr("Hire one now"), 12)
		UiStyle.kind(go, &"primary")
		go.name = "HireNow"
		go.custom_minimum_size = Vector2(180, 34)
		go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		go.pressed.connect(func() -> void:
			hire_pressed.emit()
			_close())
		col.add_child(go)
		col.add_child(HSeparator.new())
	for item: Array in news:  # (D1328)
		col.add_child(_news_row(item))
		col.add_child(HSeparator.new())
	if not show_me_text.is_empty():  # (D1304)
		col.add_child(_ship_preview())  # (D1316: the worn mothership turning slowly in the card)
		var ship_l: Label = UiStyle.label(show_me_text, 11, UiStyle.TEXT)
		ship_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ship_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ship_l.custom_minimum_size = Vector2(320, 0)
		col.add_child(ship_l)
		var show_b: Button = UiStyle.button(tr("Show me"), 12)
		UiStyle.kind(show_b, &"primary")
		show_b.icon = Icons.line_texture("ship")
		show_b.add_theme_constant_override(&"icon_max_width", 20)
		show_b.custom_minimum_size = Vector2(180, 34)
		show_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		show_b.pressed.connect(func() -> void:
			show_me_pressed.emit()
			_close())
		col.add_child(show_b)
		col.add_child(HSeparator.new())
	if not unlocked.is_empty():
		var sub: Label = UiStyle.label(tr("New to try:"), 11, UiStyle.MUTED)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(sub)
		var grid := GridContainer.new()
		grid.columns = mini(7, unlocked.size())
		grid.add_theme_constant_override(&"h_separation", 14)
		grid.add_theme_constant_override(&"v_separation", 8)
		col.add_child(grid)
		for u: Array in unlocked.slice(0, 14):
			var cell := VBoxContainer.new()
			cell.add_theme_constant_override(&"separation", 2)
			var icon := TextureRect.new()
			icon.texture = Icons.get_icon(String(u[0]))
			icon.custom_minimum_size = Vector2(42, 42)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			cell.add_child(icon)
			var name_label: Label = UiStyle.label(String(u[1]), 8, UiStyle.TEXT)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			Icons.fit_caption(name_label, 70.0)  # (polish-04 #5)
			cell.add_child(name_label)
			grid.add_child(cell)
	col = outer
	_fit_scroll.call_deferred(scroll)
	# (D1025, the owner: "remove Got it: the ✕ closes it")
	UiMotion.pop_in(card, 0.8)


## D1316 (HANDOFF: "no 3D preview in the level-10 card"): the mothership as she waits at the port, worn under her tarp,
## turning slowly on a calm sea in a small window of its own.
const SHIP_WORN: String = "res://assets/models/world/ship_mothership_worn.glb"
var _ship_pivot: Node3D


func _ship_preview() -> Control:
	var box := SubViewportContainer.new()
	box.custom_minimum_size = Vector2(360, 170)
	box.stretch = true
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_2X
	box.add_child(view)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.9, 0.88, 0.85)
	e.ambient_light_energy = 0.7
	env.environment = e
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -35, 0)
	sun.light_color = Color(1.0, 0.92, 0.8)
	view.add_child(sun)
	_ship_pivot = Node3D.new()
	view.add_child(_ship_pivot)
	var sea := MeshInstance3D.new()  # (a round patch of calm water under her)
	var disc := CylinderMesh.new()
	disc.top_radius = 9.0
	disc.bottom_radius = 9.0
	disc.height = 0.05
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.26, 0.48, 0.6, 0.85)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.roughness = 0.2
	disc.material = wm
	sea.mesh = disc
	sea.position.y = -0.25
	view.add_child(sea)
	var scene := load(SHIP_WORN) as PackedScene
	if scene != null:
		var ship: Node3D = scene.instantiate() as Node3D
		_ship_pivot.add_child(ship)
		ToonMaterials.apply(ship)
	var cam := Camera3D.new()
	cam.fov = 32.0
	view.add_child(cam)
	cam.look_at_from_position(Vector3(0, 7.5, 17.0), Vector3(0, 1.6, 0))
	return box


func _process(delta: float) -> void:
	if _ship_pivot != null and is_instance_valid(_ship_pivot):
		_ship_pivot.rotation.y += delta * 0.35
		_ship_pivot.position.y = 0.05 * sin(Time.get_ticks_msec() / 700.0)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:  # (D1011: Esc only, not any key)
		get_viewport().set_input_as_handled()  # (D1288: taken even during the countdown: never the menu behind)
		if CloseCountdown.open(_x):  # (D1281: not before its countdown)
			_close()


func _close() -> void:
	closed.emit()
	queue_free()


## D586: the scroll box as tall as its contents, at most what leaves the title and Got it on screen.
func _fit_scroll(scroll: ScrollContainer) -> void:
	if not is_instance_valid(scroll) or scroll.get_child_count() == 0:
		return
	var inner := scroll.get_child(0) as Control
	var room: float = get_viewport().get_visible_rect().size.y - 300.0  # (D622: the star, title and Got it stay on screen)
	var want: Vector2 = inner.get_combined_minimum_size()
	scroll.custom_minimum_size = Vector2(want.x, minf(want.y, maxf(160.0, room)))


## D1328: a piece of the market's news: its icon, a gold title and its words, in a warm framed row.
func _news_row(n: Array) -> Control:
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.72, 0.35, 0.10)
	sb.border_color = Color(1.0, 0.82, 0.48, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	box.add_theme_stylebox_override(&"panel", sb)
	box.custom_minimum_size = Vector2(360, 0)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	box.add_child(row)
	var pic := TextureRect.new()
	pic.texture = Icons.line_texture(String(n[0]))
	pic.custom_minimum_size = Vector2(34, 34)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.modulate = Color("ffd27a")
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override(&"separation", 2)
	row.add_child(col)
	var title: Label = UiStyle.label(String(n[1]), 12, Color("ffd27a"))
	col.add_child(title)
	var words: Label = UiStyle.label(String(n[2]), 10, UiStyle.TEXT)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(290, 0)
	col.add_child(words)
	return box
