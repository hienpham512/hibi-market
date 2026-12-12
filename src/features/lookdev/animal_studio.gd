class_name AnimalStudio
extends Node3D
## The Animal Studio (a dev tool, the owner 12 Dec: "a screen for dev only that can customize like the character one,
## so I can check the animals too"): every animal and bug model in a list; the chosen one on a lit stage, turned and
## zoomed with the mouse; its actions (idle, walk, eat, sleep) played, paused, slowed, or left to live as in the game
## (AnimalMotion); morning, golden hour and night. Tweaks: its size, its actions' speed, and a turn added to any bone
## for one action or all of them, seen at once; Save writes data/animals/fixes/<id>.tres (AnimalFix) and the game
## uses it wherever the animal appears. Opened from Settings (Developer, in dev builds) or with F6 in the editor.
## Not gameplay.

const SKY_SHADER: Shader = preload("res://src/world/lighting/painted_sky.gdshader")
const GROUND_SHADER: Shader = preload("res://src/world/toon/ground.gdshader")
const FOLDERS: Array[String] = ["res://assets/models/animals/", "res://assets/models/world/"]
const WORLD_ANIMALS: Array[String] = ["hare_a", "serow_a"]  # (the two that live in the world folder)
## The list's groups: [heading, test on the id].
const GROUPS: Array[Array] = [["Farm", "a0"], ["Pets", "pet_"], ["Bugs", "bug_"], ["Wild", ""]]
const ACTIONS: Array[StringName] = [&"idle", &"walk", &"eat", &"sleep"]
const LIGHTS: Array[Array] = [["Morning", 8.5], ["Golden", 17.0], ["Night", 21.5]]
const PANEL_W: float = 300.0

var ids: Array[String] = []
var paths: Dictionary = {}   # id -> model path
var selected: String = ""
var model: Node3D
var player: AnimationPlayer
var fix: AnimalFix           # (the one being edited: a copy of the saved one, or new)
var action: StringName = &"idle"
var dirty: bool = false
var camera: Camera3D
var lighting: DayLighting
var yaw: float = 35.0
var pitch: float = 14.0
var dist: float = 2.0
var _target: Vector3 = Vector3(0, 0.3, 0)
var _size_box: float = 1.0
var _drag: bool = false
var _live: AnimalMotion
var _turns: AnimalBoneTurns
var _bug_t: float = 0.0
var _wings: Array[Node3D] = []
var _wing_rest: Dictionary = {}

var _list: VBoxContainer
var _search: LineEdit
var _title: Label
var _info: Label
var _status: Label
var _action_row: HFlowContainer
var _speed_slider: HSlider
var _size_slider: HSlider
var _bone_pick: OptionButton
var _all_actions: CheckBox
var _turn_sliders: Array[HSlider] = []
var _syncing: bool = false
var _live_check: CheckBox
var _pause: Button


func _ready() -> void:
	_find_models()
	_build_stage()
	_build_ui()
	_set_hour(8.5)
	if not ids.is_empty():
		show_animal(ids[0])


# ---------------------------------------------------------------- the models

func _find_models() -> void:
	for folder: String in FOLDERS:
		for f: String in DirAccess.get_files_at(folder):
			if not f.ends_with(".glb"):
				continue
			var id: String = f.get_basename()
			if folder.ends_with("world/") and not WORLD_ANIMALS.has(id):
				continue
			ids.append(id)
			paths[id] = folder + f
	ids.sort()


func group_of(id: String) -> String:
	for g: Array in GROUPS:
		if String(g[1]) != "" and id.begins_with(String(g[1])):
			return String(g[0])
	return "Wild"


func show_animal(id: String) -> void:
	if dirty and selected != "" and selected != id:
		_set_status("Unsaved changes on %s were dropped." % selected)
	if is_instance_valid(model):
		model.queue_free()
	selected = id
	dirty = false
	var scene := load(String(paths[id])) as PackedScene
	model = scene.instantiate() as Node3D
	add_child(model)
	ToonMaterials.apply(model)
	var saved: AnimalFix = AnimalFix.of(id)
	fix = saved.duplicate(true) as AnimalFix if saved != null else AnimalFix.new()
	player = AnimalMotion.player_of(model)
	_wings.clear()
	_wing_rest.clear()
	for n: Node in model.find_children("AnimWing*", "Node3D", true, false):
		_wings.append(n as Node3D)
		_wing_rest[n] = (n as Node3D).transform
	_turns = AnimalBoneTurns.attach(model, fix, player) if player != null else null
	_live = null
	_live_check.set_pressed_no_signal(false)
	_frame_model()
	_apply_fix()
	_fill_bones()
	_fill_actions()
	play(&"idle")
	_title.text = id
	_info.text = "%s · %s · %s" % [group_of(id), "skeleton + actions" if player != null else ("wings that flutter" if not _wings.is_empty() else "no moving parts"),
		"saved tweaks" if AnimalFix.of(id) != null else "no tweaks yet"]
	_rebuild_list()


func _frame_model() -> void:
	var box := AABB()
	var first: bool = true
	for mi: Node in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var b: AABB = m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	_size_box = maxf(0.05, box.size.length())
	_target = box.get_center()
	dist = _size_box * 2.6  # (the whole animal between the two panels)


func _apply_fix() -> void:
	model.scale = Vector3.ONE * fix.size
	if _turns != null:
		_turns.fix = fix
	if player != null:
		player.speed_scale = fix.speed if not _pause.button_pressed else 0.0
	_repose()


# ---------------------------------------------------------------- playing

func play(a: StringName) -> void:
	action = a
	if _live != null:
		_set_live(false)
	if player != null and player.has_animation(a):
		player.play(a, 0.2)
		player.speed_scale = 0.0 if _pause.button_pressed else fix.speed
	_sync_turn_sliders()
	for b: Node in _action_row.get_children():
		if b is Button:
			(b as Button).modulate = Color(1.25, 1.15, 0.8) if b.name == String(a) else Color.WHITE


func _set_live(on: bool) -> void:
	if on and _live == null:  # (as in the game: it wanders a little, eats, sleeps, flutters on its own)
		_live = AnimalMotion.new()
		_live.roam = 0.8
		add_child(_live)
		_live.setup(model)
		if fix.speed != 1.0 and player != null:
			_set_status("Live: plays at the saved speed only after Save.")
	elif not on and _live != null:
		_live.queue_free()
		_live = null
		model.position = Vector3.ZERO
		model.rotation = Vector3.ZERO
		model.scale = Vector3.ONE * fix.size
	_live_check.set_pressed_no_signal(on)


func _process(delta: float) -> void:
	if _live == null and not _wings.is_empty() and not _pause.button_pressed:  # (a bug's wings, as the game beats them)
		_bug_t += delta * fix.speed
		var a: float = (0.5 + 0.5 * sin(_bug_t * 26.0)) * 1.1
		for w: Node3D in _wings:
			var side: float = -1.0 if String(w.name).ends_with("L") else 1.0
			w.transform = _wing_rest[w] * Transform3D(Basis(Vector3.BACK, -side * a), Vector3.ZERO)
	var rad_y: float = deg_to_rad(yaw)
	var rad_p: float = deg_to_rad(pitch)
	var aim: Vector3 = _target * fix.size if fix != null else _target
	camera.position = aim + Vector3(sin(rad_y) * cos(rad_p), sin(rad_p), cos(rad_y) * cos(rad_p)) * dist
	camera.look_at(aim, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			dist = maxf(_size_box * 0.3, dist * 0.9)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			dist = minf(_size_box * 8.0, dist * 1.1)
		elif mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_drag = mb.pressed
	elif event is InputEventMouseMotion and _drag:
		var mm := event as InputEventMouseMotion
		yaw -= mm.relative.x * 0.35
		pitch = clampf(pitch + mm.relative.y * 0.35, -10.0, 80.0)


# ---------------------------------------------------------------- tweaks

func _fill_bones() -> void:
	_bone_pick.clear()
	var skel: Skeleton3D = null
	for n: Node in model.find_children("*", "Skeleton3D", true, false):
		skel = n as Skeleton3D
	_syncing = true
	for s: HSlider in _turn_sliders:
		s.value = 0.0
		s.editable = skel != null
	_syncing = false
	if skel == null:
		_bone_pick.add_item("(no skeleton)")
		_bone_pick.disabled = true
		return
	_bone_pick.disabled = false
	for i: int in skel.get_bone_count():
		_bone_pick.add_item(skel.get_bone_name(i))
	_sync_turn_sliders()


func _bone() -> String:
	return "" if _bone_pick.disabled or _bone_pick.selected < 0 else _bone_pick.get_item_text(_bone_pick.selected)


func _turn_key() -> String:
	return (AnimalFix.ALL if _all_actions.button_pressed else String(action)) + "/" + _bone()


func _sync_turn_sliders() -> void:
	if _bone() == "" or fix == null:
		return
	_syncing = true
	var v: Vector3 = fix.bone_turns.get(_turn_key(), Vector3.ZERO)
	for i: int in 3:
		_turn_sliders[i].value = v[i]
	_syncing = false


func _turn_changed(_value: float) -> void:
	if _syncing or _bone() == "":
		return
	var v := Vector3(_turn_sliders[0].value, _turn_sliders[1].value, _turn_sliders[2].value)
	if v.is_zero_approx():
		fix.bone_turns.erase(_turn_key())
	else:
		fix.bone_turns[_turn_key()] = v
	_repose()
	_mark_dirty()


## Paused, the skeleton is not posed again by itself: a tweak is seen at once anyway.
func _repose() -> void:
	if player != null and player.is_playing():
		player.advance(0.0)


func _mark_dirty() -> void:
	dirty = true
	_set_status("Changed (not saved)")


func _save() -> void:
	if selected == "":
		return
	var err: Error = AnimalFix.save(selected, fix)
	if err == OK:
		dirty = false
		fix = AnimalFix.of(selected).duplicate(true) as AnimalFix
		_apply_fix()
		_set_status("Saved data/animals/fixes/%s.tres: the game uses it from the next time %s appears." % [selected, selected])
	else:
		_set_status("Could not save (error %d)." % err)


func _revert() -> void:
	var saved: AnimalFix = AnimalFix.of(selected)
	fix = saved.duplicate(true) as AnimalFix if saved != null else AnimalFix.new()
	dirty = false
	_syncing = true
	_size_slider.value = fix.size
	_speed_slider.value = fix.speed
	_syncing = false
	_apply_fix()
	_sync_turn_sliders()
	_set_status("Back to the saved tweaks.")


func _set_hour(h: float) -> void:
	lighting.fixed_hour = h
	lighting.apply_now()


func _set_status(t: String) -> void:
	_status.text = t


# ---------------------------------------------------------------- the stage

func _build_stage() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ShaderMaterial.new()
	sky.shader = SKY_SHADER
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ssao_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.adjustment_enabled = true
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	sun.shadow_normal_bias = 2.5
	sun.directional_shadow_max_distance = 12.0
	add_child(sun)
	lighting = DayLighting.new()
	lighting.sun = sun
	lighting.environment = world
	add_child(lighting)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	var earth := ShaderMaterial.new()
	earth.shader = GROUND_SHADER
	earth.set_shader_parameter(&"plaza", Vector4(0, 0, 1.0, 1.0))
	ground.material_override = earth
	add_child(ground)
	var post := MeshInstance3D.new()  # (a 1 m post beside it: the sizes at a glance)
	var pm := CylinderMesh.new()
	pm.top_radius = 0.012
	pm.bottom_radius = 0.012
	pm.height = 1.0
	post.mesh = pm
	post.position = Vector3(-0.7, 0.5, -0.3)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.85, 0.3, 0.25)
	post.material_override = pmat
	add_child(post)
	camera = Camera3D.new()
	camera.fov = 30.0
	camera.near = 0.01
	camera.current = true
	add_child(camera)


# ---------------------------------------------------------------- the panels (a view only)

func _panel(left: bool) -> VBoxContainer:
	var ui: CanvasLayer = get_node_or_null(^"UI") as CanvasLayer
	if ui == null:
		ui = CanvasLayer.new()
		ui.name = "UI"
		add_child(ui)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override(&"panel", UiStyle.panel())
	p.anchor_top = 0.0
	p.anchor_bottom = 1.0
	if left:
		p.offset_left = 8
		p.offset_right = 8 + PANEL_W
	else:
		p.anchor_left = 1.0
		p.anchor_right = 1.0
		p.offset_left = -8 - PANEL_W
		p.offset_right = -8
	p.offset_top = 8
	p.offset_bottom = -8
	ui.add_child(p)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", 5)
	scroll.add_child(box)
	return box


func _btn(text: String, action_fn: Callable, size: int = 9) -> Button:
	var b: Button = UiStyle.button(text, size)
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action_fn)
	return b


func _slider(lo: float, hi: float, step: float, value: float, on_change: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(PANEL_W - 30, 18)
	s.value_changed.connect(on_change)
	return s


func _build_ui() -> void:
	var left: VBoxContainer = _panel(true)
	left.add_child(_ttl("Animal Studio", 14))
	if get_tree().has_meta(&"dev_return"):
		left.add_child(_btn("◀ Back to the game", func() -> void: get_tree().change_scene_to_file(String(get_tree().get_meta(&"dev_return")))))
	_search = LineEdit.new()
	_search.placeholder_text = "Search"
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_t: String) -> void: _rebuild_list())
	left.add_child(_search)
	_list = VBoxContainer.new()
	left.add_child(_list)

	var right: VBoxContainer = _panel(false)
	_title = _ttl("", 14)
	right.add_child(_title)
	_info = _lbl("", 8, UiStyle.MUTED)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(PANEL_W - 30, 0)
	right.add_child(_info)
	right.add_child(_lbl("Actions", 10, UiStyle.MUTED))
	_action_row = HFlowContainer.new()
	right.add_child(_action_row)
	var row := HFlowContainer.new()
	right.add_child(row)
	_pause = _btn("Pause", func() -> void: pass)
	_pause.toggle_mode = true
	_pause.toggled.connect(func(on: bool) -> void:
		if player != null:
			player.speed_scale = 0.0 if on else fix.speed)
	row.add_child(_pause)
	row.add_child(_btn("Step", func() -> void:
		if player != null and _pause.button_pressed:
			player.advance(1.0 / 30.0)))
	_live_check = _check()
	_live_check.text = "Live (as in the game)"
	_live_check.toggled.connect(_set_live)
	row.add_child(_live_check)
	right.add_child(_lbl("Light", 10, UiStyle.MUTED))
	var lights := HFlowContainer.new()
	right.add_child(lights)
	for l: Array in LIGHTS:
		var h: float = l[1]
		lights.add_child(_btn(String(l[0]), func() -> void: _set_hour(h)))
	right.add_child(_lbl("View", 10, UiStyle.MUTED))
	var views := HFlowContainer.new()
	right.add_child(views)
	for v: Array in [["Front", 0.0, 8.0], ["Side", 90.0, 8.0], ["Back", 180.0, 8.0], ["Top", 35.0, 70.0], ["3/4", 35.0, 14.0]]:
		var vy: float = v[1]
		var vp: float = v[2]
		views.add_child(_btn(String(v[0]), func() -> void:
			yaw = vy
			pitch = vp))

	right.add_child(_ttl("Tweaks", 12))
	right.add_child(_lbl("Size (the red post is 1 m)", 9, UiStyle.MUTED))
	_size_slider = _slider(0.3, 3.0, 0.01, 1.0, func(v: float) -> void:
		if _syncing:
			return
		fix.size = v
		_apply_fix()
		_mark_dirty())
	right.add_child(_size_slider)
	right.add_child(_lbl("Action speed", 9, UiStyle.MUTED))
	_speed_slider = _slider(0.2, 3.0, 0.05, 1.0, func(v: float) -> void:
		if _syncing:
			return
		fix.speed = v
		_apply_fix()
		_mark_dirty())
	right.add_child(_speed_slider)
	right.add_child(_lbl("Turn a bone (degrees), for the action playing", 9, UiStyle.MUTED))
	_bone_pick = OptionButton.new()
	_bone_pick.item_selected.connect(func(_i: int) -> void: _sync_turn_sliders())
	right.add_child(_bone_pick)
	_all_actions = _check()
	_all_actions.text = "For every action"
	_all_actions.toggled.connect(func(_on: bool) -> void: _sync_turn_sliders())
	right.add_child(_all_actions)
	for axis: String in ["X (nod)", "Y (twist)", "Z (tilt)"]:
		right.add_child(UiStyle.label(axis, 8, UiStyle.MUTED))
		var s: HSlider = _slider(-90.0, 90.0, 1.0, 0.0, _turn_changed)
		_turn_sliders.append(s)
		right.add_child(s)
	var resets := HFlowContainer.new()
	right.add_child(resets)
	resets.add_child(_btn("Zero this bone", func() -> void:
		for s: HSlider in _turn_sliders:
			s.value = 0.0))
	resets.add_child(_btn("Revert", _revert))
	right.add_child(_btn("Save", _save, 11))
	_status = _lbl("", 8, UiStyle.MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(PANEL_W - 30, 0)
	right.add_child(_status)


## (a dev tool: its words stay out of the game's translations: tools/localization/update_po.py reads literal calls)
func _lbl(text: String, size: int = 10, color: Color = UiStyle.TEXT) -> Label:
	var l: Label = UiStyle.label(text, size, color)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


func _ttl(text: String, size: int = 16) -> Label:
	var l: Label = UiStyle.title(text, size)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


func _check() -> CheckBox:  # (dark words on the cream panel)
	var c := CheckBox.new()
	for k: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		c.add_theme_color_override(k, UiStyle.TEXT)
	c.add_theme_font_size_override(&"font_size", UiStyle.text_size(9))
	return c


func _fill_actions() -> void:
	for c: Node in _action_row.get_children():
		c.queue_free()
	_syncing = true
	_size_slider.value = fix.size
	_speed_slider.value = fix.speed
	_syncing = false
	if player == null:
		_action_row.add_child(_lbl("(its wings flutter on their own; try Live)" if not _wings.is_empty() else "(no actions)", 8, UiStyle.MUTED))
		return
	for a: StringName in ACTIONS:
		var b: Button = _btn(String(a).capitalize(), func() -> void: play(a))
		b.name = String(a)
		_action_row.add_child(b)


func _rebuild_list() -> void:
	for c: Node in _list.get_children():
		c.queue_free()
	var q: String = _search.text.strip_edges().to_lower()
	for g: Array in GROUPS:
		var shown: Array[String] = []
		for id: String in ids:
			if group_of(id) == String(g[0]) and (q.is_empty() or id.to_lower().contains(q)):
				shown.append(id)
		if shown.is_empty():
			continue
		_list.add_child(UiStyle.label(String(g[0]), 10, UiStyle.MUTED))
		for id: String in shown:
			var mark: String = " •" if AnimalFix.of(id) != null else ""
			var b: Button = _btn(id + mark, func() -> void: show_animal(id))
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			if id == selected:
				b.modulate = Color(1.25, 1.15, 0.8)
			_list.add_child(b)
