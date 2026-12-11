class_name FarmhouseInterior
extends CanvasLayer
## D260 (the owner: "a farmhouse with an interior: see it inside and outside; open rooms: kitchen, bedroom, living
## room, bathroom, engawa; the player decorates the rooms with furniture, Hibi Town's farmhouse is the model"): the
## farmhouse opened like a doll's house, seen from the front: five rooms side by side under one long roof line (the
## kitchen's earthen floor and kamado corner, the tatami living room with the engawa veranda in front, the bedroom,
## the wooden bathroom), each with SLOTS soft rings where furniture goes. Its own camera; the farm's HUD steps away.
## A bar: the room's name, ◀ ▶ to walk between rooms, Outside (Esc). Tap a ring to furnish it (or tap a piece to put
## it back in the furniture box). A view; HouseRules does the rules.

signal closed

const ORIGIN: Vector3 = Vector3(0, 300, 0)  # (built far above the farm, out of every view)
const ROOM_W: float = 4.6
const ROOM_D: float = 3.8
const WALL_H: float = 2.5
## Each room's spots (x, z inside the room, from its centre).
const SPOTS: Array[Vector2] = [Vector2(-1.4, 0.9), Vector2(0.0, 0.9), Vector2(1.4, 0.9), Vector2(-1.4, -0.6), Vector2(0.0, -0.4), Vector2(1.4, -0.6)]
const FLOORS: Dictionary = {"kitchen": Color(0.62, 0.52, 0.42), "living": Color(0.78, 0.74, 0.52), "bedroom": Color(0.76, 0.72, 0.50),
	"bathroom": Color(0.70, 0.62, 0.48), "engawa": Color(0.70, 0.52, 0.34)}

var play: GamePlay
var game: GameState
var farm: PlaceBase
var room: int = 1
var _root: Node3D
var _camera: Camera3D
var _old_camera: Camera3D
var _pieces: Dictionary = {}   # "room:slot" -> Node3D
var _rings: Dictionary = {}    # "room:slot" -> MeshInstance3D
var _title: Label
var _mats: Dictionary = {}


func _ready() -> void:
	layer = 30
	_build_house()
	_camera = Camera3D.new()
	_camera.fov = 45.0
	_root.add_child(_camera)
	_old_camera = farm.get_viewport().get_camera_3d()
	_camera.current = true
	if play.hud != null:
		play.hud.visible = false
	if play.places != null and play.places.switch_ui != null:
		play.places.switch_ui.visible = false
	_build_bar()
	_show_room()


func _mat(c: Color) -> StandardMaterial3D:
	var key: String = c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 1.0
		_mats[key] = m
	return _mats[key]


func _box(size: Vector3, at: Vector3, c: Color, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = _mat(c)
	mi.position = at
	(parent if parent != null else _root).add_child(mi)
	return mi


func _room_centre(i: int) -> Vector3:
	return Vector3((i - 2) * (ROOM_W + 0.2), 0, 0)


func _build_house() -> void:
	_root = Node3D.new()
	_root.name = "FarmhouseInterior"
	farm.add_child(_root)
	_root.global_position = ORIGIN
	var plaster := Color(0.93, 0.89, 0.80)
	var beam := Color(0.36, 0.24, 0.16)
	for i: int in HouseRules.ROOMS.size():
		var id: String = HouseRules.ROOMS[i]
		var c: Vector3 = _room_centre(i)
		_box(Vector3(ROOM_W, 0.2, ROOM_D), c + Vector3(0, -0.1, 0), FLOORS[id])
		if id == "living" or id == "bedroom":  # (tatami edges)
			for k: int in 3:
				_box(Vector3(ROOM_W - 0.1, 0.02, 0.05), c + Vector3(0, 0.01, -ROOM_D / 2 + ROOM_D * (k + 1) / 4.0), Color(0.36, 0.30, 0.20))
		if id == "bathroom":
			for k: int in 6:
				_box(Vector3(0.04, 0.02, ROOM_D - 0.1), c + Vector3(-ROOM_W / 2 + ROOM_W * (k + 1) / 7.0, 0.01, 0), Color(0.56, 0.48, 0.36))
		if id != "engawa":
			_box(Vector3(ROOM_W, WALL_H, 0.12), c + Vector3(0, WALL_H / 2, -ROOM_D / 2), plaster)  # (back wall)
			_box(Vector3(ROOM_W, 0.14, 0.16), c + Vector3(0, WALL_H, -ROOM_D / 2), beam)
			for x: float in [-ROOM_W / 2, ROOM_W / 2]:
				_box(Vector3(0.12, WALL_H, ROOM_D), c + Vector3(x, WALL_H / 2, 0), plaster.darkened(0.06))
				_box(Vector3(0.16, WALL_H + 0.1, 0.16), c + Vector3(x, WALL_H / 2, ROOM_D / 2), beam)
			if id != "kitchen":  # (shoji on the back wall: a soft light)
				_box(Vector3(1.6, 1.2, 0.02), c + Vector3(0, 1.4, -ROOM_D / 2 + 0.07), Color(1.0, 0.96, 0.84))
		else:
			_box(Vector3(ROOM_W, 0.1, 0.12), c + Vector3(0, -0.05, ROOM_D / 2), beam)
		for s: int in HouseRules.SLOTS:
			var ring := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = 0.34
			t.outer_radius = 0.4
			ring.mesh = t
			var rm := StandardMaterial3D.new()
			rm.albedo_color = Color(1.0, 0.86, 0.5, 0.75)
			rm.emission_enabled = true
			rm.emission = Color(1.0, 0.8, 0.4)
			rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ring.material_override = rm
			ring.position = c + Vector3(SPOTS[s].x, 0.03, SPOTS[s].y)
			_root.add_child(ring)
			_rings["%s:%d" % [id, s]] = ring
	var light := OmniLight3D.new()  # (a warm lamp inside: the rooms are lit, whatever the hour outside)
	light.light_color = Color(1.0, 0.86, 0.66)
	light.omni_range = 30.0
	light.light_energy = 1.2
	light.shadow_enabled = false
	light.position = Vector3(0, 6, 6)
	_root.add_child(light)
	_refresh()


## Pieces as the rooms hold them now.
func _refresh() -> void:
	for key: Variant in _pieces.keys():
		(_pieces[key] as Node3D).queue_free()
	_pieces.clear()
	for i: int in HouseRules.ROOMS.size():
		var id: String = HouseRules.ROOMS[i]
		var placed: Dictionary = game.house_rooms.get(id, {})
		for s: int in HouseRules.SLOTS:
			var key: String = "%s:%d" % [id, s]
			var has: bool = placed.has(str(s))
			(_rings[key] as Node3D).visible = not has
			if has:
				var scene := load("res://assets/models/furniture/%s.glb" % String(placed[str(s)])) as PackedScene
				if scene == null:
					continue
				var n: Node3D = scene.instantiate()
				_root.add_child(n)
				ToonMaterials.apply(n)
				n.position = _room_centre(i) + Vector3(SPOTS[s].x, 0, SPOTS[s].y)
				if s < 3 and String(placed[str(s)]) in ["kakejiku", "bookshelf", "tansu", "byobu"]:
					n.position.z = -ROOM_D / 2 + 0.3  # (tall things stand against the back wall)
				_pieces[key] = n


func _build_bar() -> void:
	var bar: UiPanel = UiPanel.make(&"tag", Vector4(14, 8, 14, 8))
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -16
	add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	bar.add_child(row)
	var left: Button = Icons.round_button("undo", tr("Previous room"), 40.0)
	left.pressed.connect(func() -> void: _go(-1))
	row.add_child(left)
	_title = UiStyle.title("", 14, UiPanel.TEXT)
	_title.custom_minimum_size = Vector2(170, 0)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_title)
	var right: Button = Icons.round_button("redo", tr("Next room"), 40.0)
	right.pressed.connect(func() -> void: _go(1))
	row.add_child(right)
	var out: Button = UiStyle.button(tr("Outside (Esc)"), 12)
	out.pressed.connect(close)
	row.add_child(out)
	var hint: Label = UiStyle.label(tr("Tap a glowing ring to furnish it; tap a piece to put it away."), 10, UiStyle.WORLD_TEXT)
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.offset_left = -300
	hint.offset_right = 300
	hint.offset_top = 20
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_constant_override(&"outline_size", 6)
	hint.add_theme_color_override(&"font_outline_color", UiStyle.OUTLINE)
	add_child(hint)


func _go(by: int) -> void:
	room = posmod(room + by, HouseRules.ROOMS.size())
	_show_room()


func _show_room() -> void:
	var c: Vector3 = _root.global_position + _room_centre(room)
	_camera.global_position = c + Vector3(0, 3.6, 6.2)
	_camera.look_at(c + Vector3(0, 0.6, -0.4), Vector3.UP)
	_title.text = tr(String(HouseRules.ROOM_NAMES[HouseRules.ROOMS[room]]))


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		match key.keycode:
			KEY_ESCAPE:
				close()
			KEY_LEFT, KEY_A:
				_go(-1)
			KEY_RIGHT, KEY_D:
				_go(1)
		get_viewport().set_input_as_handled()
		return
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var id: String = HouseRules.ROOMS[room]
	var best: int = -1
	var best_d: float = 60.0
	for s: int in HouseRules.SLOTS:
		var p: Vector3 = _root.global_position + _room_centre(room) + Vector3(SPOTS[s].x, 0.2, SPOTS[s].y)
		var d: float = _camera.unproject_position(p).distance_to(mb.position)
		if d < best_d:
			best_d = d
			best = s
	if best < 0:
		return
	get_viewport().set_input_as_handled()
	if (game.house_rooms.get(id, {}) as Dictionary).has(str(best)):
		var r: BackendResult = await play.ask(&"clear_furniture", {"room": id, "slot": best})
		if r.accepted:
			play._sound(&"knock")
			_refresh()
	else:
		_pick(id, best)


## The furniture that suits this room: its price, or "in the box" (free).
func _pick(id: String, slot: int) -> void:
	var w := CatalogWindow.new()
	w.title = tr(String(HouseRules.ROOM_NAMES[id])) + "  ·  " + tr("Furniture")
	w.tabs = [["home", tr("Furniture"), func(win: CatalogWindow) -> void:
		var box: Dictionary = HouseRules.boxed(game)
		for piece: String in HouseRules.FURNITURE:
			if not HouseRules.suits(piece, id):
				continue
			var spec: Array = HouseRules.FURNITURE[piece]
			var free: bool = int(box.get(piece, 0)) > 0
			var pc: String = piece
			win.card("home", tr(String(spec[0])), tr("In the box") if free else Money.t("%d銭") % int(spec[1]),
				free or game.coins >= int(spec[1]), func() -> void:
					var r: BackendResult = await play.ask(&"place_furniture", {"room": id, "slot": slot, "piece": pc})
					if r.accepted:
						play._sound(&"pop")
						win.close()
						_refresh())]]
	play.open_window(w)


func close() -> void:
	if play.hud != null:
		play.hud.visible = true
	if play.places != null and play.places.switch_ui != null and not play.hud.hidden_ui:
		play.places.switch_ui.visible = true
	if _old_camera != null and is_instance_valid(_old_camera):
		_old_camera.current = true
	_root.queue_free()
	closed.emit()
	queue_free()
