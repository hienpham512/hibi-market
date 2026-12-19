class_name FarmhouseInterior
extends CanvasLayer
## D260, D271 (the owner, 11 Dec: "change the layout inside the farmhouse: open, 360, like Hibi Town's farmhouse, not
## just simple like this"): the whole farmhouse as one open floor plan seen from above, the way Hibi Town shows its
## house: every room at once, low partitions between them with gaps to walk through, each room its own floor (the
## kitchen's earthen doma a step down, tatami in the living room round its irori hearth and in the bedroom, wooden slats
## in the bathroom, planks on the engawa veranda along the front), tall outer walls with a wooden wainscot, plaster,
## posts and shoji windows. The camera circles the house (drag, Q/E or ◀ ▶; the wheel zooms), and the outer walls on
## the camera's side drop away so the inside is always in view. Each room has SLOTS soft rings where furniture goes:
## tap one to furnish it, tap a piece to put it back in the furniture box. A view; HouseRules does the rules.

signal closed

const ORIGIN: Vector3 = Vector3(0, 300, 0)  # (built far above the farm, out of every view)
## The house's rooms on the floor (x, z, width, depth; metres from the house's middle). The engawa is outside the walls.
const RECTS: Dictionary = HouseRules.RECTS  # (polish-02 #2: the rules check footprints against the same rooms)
const WALLS: Rect2 = Rect2(-10.0, -7.0, 20.0, 12.0)  # (polish-03 #29: twice the house; the engawa is in front of it)
const WALL_H: float = 2.4
const PART_H: float = 0.75  # (the partitions between rooms: low, so every room shows)
const DOMA_DROP: float = 0.22
const CENTRE: Vector3 = Vector3(0, 0, -0.8)
const PITCH: float = 54.0
const ZOOM_MIN: float = 9.0
const ZOOM_MAX: float = 34.0

const DETAIL: String = "res://assets/textures/detail/"

var play: GamePlay
var game: GameState
var farm: PlaceBase
var _root: Node3D
var _static: Node3D  # (the house itself: merged into a few meshes once built)
var _camera: Camera3D
var _old_camera: Camera3D
var _pieces: Dictionary = {}   # item id -> Node3D
## Polish-02 #2: the house's build mode (Hibi Town's way: the farm's bar, a piece in hand, its footprint).
var _held: Dictionary = {}     # {piece, id ("" new), node, turn, from: {x, z, turn}}
var _foot: MeshInstance3D
## Polish-03 #4–8: the shared build session (cart, undo/redo), the bar, the pieces set down from the cart (shown, placed
## when Done pays), the placed piece the pill is over, and sales and removals that happen on Done.
var session := BuildSession.new()
var _bar: BuildBar
var _carts: Array = []   # [{piece, x, z, turn, node, alive}]
var _later: Array = []   # [{kind: "sell" | "destroy", id, alive}]
var _chosen: String = ""
var _mouse: Vector2 = Vector2.ZERO
var _outer: Array = []         # [node, outward normal (x, z)] the outer walls, for the cutaway
var _mats: Dictionary = {}
var _yaw: float = 35.0
var _yaw_to: float = 35.0
var _dist: float = 24.0
var _press: Vector2 = Vector2.INF
var _dragging: bool = false
var _hint: Label


func _ready() -> void:
	set_meta(&"fits_itself", true)  # (D1212: a full screen sized by itself: ModalFit leaves it be)
	ModalGate.join(self)  # (polish-01 item 34: while open, the world gets no input)
	layer = 30
	_build_house()
	_camera = Camera3D.new()
	_camera.fov = 40.0
	_root.add_child(_camera)
	_old_camera = farm.get_viewport().get_camera_3d()
	_camera.current = true
	if play.hud != null:
		play.hud.visible = false
	if play.places != null and play.places.switch_ui != null:
		play.places.switch_ui.visible = false
	_build_bar()
	_build_view_bar()
	_build_room_panel()
	_show_mode(false)
	_place_camera()


# --- polish-04 #24: the room, then its build mode ---------------------------------------------------------------------
## The owner: "entering the farmhouse shows the room with two buttons: Build and Lights on/off. Build opens the interior
## build mode: place, move and remove furniture, change wall and floor designs, and unlock rooms; like Hibi Town's
## interior build mode with rooms; the same shop as the outside build mode."
var building: bool = false
var _view_bar: Control
var _room_panel: UiPanel
var _room_col: VBoxContainer
var _room_pick: int = 0
var _room_patch: MeshInstance3D


func _build_view_bar() -> void:
	var holder := MarginContainer.new()
	holder.name = "HouseViewBar"
	holder.anchor_left = 0.5
	holder.anchor_right = 0.5
	holder.anchor_top = 1.0
	holder.anchor_bottom = 1.0
	holder.grow_horizontal = Control.GROW_DIRECTION_BOTH
	holder.grow_vertical = Control.GROW_DIRECTION_BEGIN
	holder.offset_bottom = -16
	add_child(holder)
	var card: UiPanel = UiPanel.make(&"tag", Vector4(14, 8, 14, 6))
	holder.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	card.add_child(row)
	for spec: Array in [["build", "Build", func() -> void: start_build(), &"primary", "HouseBuild"],
			["lantern", "Lights on / off", func() -> void: _toggle_lights(), &"default", "HouseLights"],
			["undo", "Turn left (Q)", func() -> void: _turn(-45.0), &"default", "TurnLeft"],
			["redo", "Turn right (E)", func() -> void: _turn(45.0), &"default", "TurnRight"],
			["close", "Leave the house (Esc)", func() -> void: close(), &"cancel", "Leave"]]:
		var b: Button = Icons.round_button(String(spec[0]), tr(String(spec[1])), 48.0, spec[3])
		b.name = String(spec[4])
		b.pressed.connect(spec[2] as Callable)
		row.add_child(Icons.captioned(b, tr(String(spec[1])).get_slice(" (", 0), 70.0))
	_view_bar = holder


## Polish-04 #24: build mode inside: the shared bar, and the Rooms panel on the left.
func start_build() -> void:
	if building:
		return
	_show_mode(true)


func _show_mode(on: bool) -> void:
	building = on
	if _bar != null:
		_bar.visible = on
		_bar.hide_pill()
		_bar.show_x(Vector2.INF)
		_bar.clear_session_xs()
	if _view_bar != null:
		_view_bar.visible = not on
	if _room_panel != null:
		_room_panel.visible = on
		if on:
			_fill_rooms()
	if _hint != null and not on:
		_hint.text = ""
	_outline_room(on)


## The open rooms (the engawa is outside: no designs).
func _open_rooms() -> Array[String]:
	var out: Array[String] = []
	for id: String in HouseRules.ROOMS:
		if id != "engawa" and HouseRules.room_open(game, id):
			out.append(id)
	return out


func _build_room_panel() -> void:
	_room_panel = UiPanel.make(&"small", Vector4(12, 10, 12, 10))
	_room_panel.name = "RoomPanel"
	_room_panel.position = Vector2(16, 70)
	_room_panel.custom_minimum_size = Vector2(250, 0)
	add_child(_room_panel)
	_room_col = VBoxContainer.new()
	_room_col.add_theme_constant_override(&"separation", 6)
	_room_panel.add_child(_room_col)
	_room_panel.visible = false


func _fill_rooms() -> void:
	for c: Node in _room_col.get_children():
		_room_col.remove_child(c)
		c.queue_free()
	var rooms: Array[String] = _open_rooms()
	_room_pick = clampi(_room_pick, 0, maxi(0, rooms.size() - 1))
	_room_col.add_child(UiStyle.title(tr("Rooms"), 12))
	if not rooms.is_empty():
		var room: String = rooms[_room_pick]
		var pick := HBoxContainer.new()
		pick.add_theme_constant_override(&"separation", 4)
		var prev: Button = UiStyle.button("◀", 10)
		prev.name = "PrevRoom"
		prev.custom_minimum_size = Vector2(32, 30)
		prev.pressed.connect(func() -> void:
			_room_pick = posmod(_room_pick - 1, rooms.size())
			_fill_rooms()
			_outline_room(true))
		pick.add_child(prev)
		var name_label: Label = UiStyle.label(tr(String(HouseRules.ROOM_NAMES[room])), 11, UiPanel.TEXT)
		name_label.name = "RoomName"
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pick.add_child(name_label)
		var next: Button = UiStyle.button("▶", 10)
		next.name = "NextRoom"
		next.custom_minimum_size = Vector2(32, 30)
		next.pressed.connect(func() -> void:
			_room_pick = posmod(_room_pick + 1, rooms.size())
			_fill_rooms()
			_outline_room(true))
		pick.add_child(next)
		_room_col.add_child(pick)
		for part: Array in [["floor", "Floor", HouseRules.FLOOR_LOOKS], ["wall", "Walls", HouseRules.WALL_LOOKS]]:
			_room_col.add_child(UiStyle.label(tr(String(part[1])), 9, UiStyle.MUTED))
			var flow := HFlowContainer.new()
			flow.add_theme_constant_override(&"h_separation", 4)
			flow.add_theme_constant_override(&"v_separation", 4)
			_room_col.add_child(flow)
			var now: String = HouseRules.room_look(game, room, String(part[0]))
			for look: String in part[2]:
				flow.add_child(_swatch(room, String(part[0]), look, (part[2][look] as Array), now == look))
	# the house's next step: its rooms opened (Hibi Town's renovations: Make it bigger)
	_room_col.add_child(UiStyle.title(tr("Make it bigger"), 11))
	var lv: int = HouseRules.house_level(game)
	if lv - 1 >= HouseRules.HOUSE_STEPS.size():
		_room_col.add_child(UiStyle.label(tr("Every room of the house is open."), 9, UiStyle.GOOD))
	else:
		var step: Array = HouseRules.HOUSE_STEPS[lv - 1]
		var opens: PackedStringArray = []
		for id: String in HouseRules.ROOMS:
			if int(HouseRules.ROOM_LEVEL.get(id, 99)) == lv + 1:
				opens.append(tr(String(HouseRules.ROOM_NAMES[id])))
		var what: Label = UiStyle.label(tr("Opens: %s") % ", ".join(opens), 9, UiPanel.TEXT)
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.custom_minimum_size = Vector2(226, 0)
		_room_col.add_child(what)
		var grow: Button = UiStyle.button((tr("Town level %d") % int(step[1])) if game.level < int(step[1]) else Money.t("%d銭") % int(step[0]), 10)
		grow.name = "MakeBigger"
		UiStyle.kind(grow, &"buy")
		grow.disabled = game.level < int(step[1])
		grow.pressed.connect(func() -> void: _make_bigger())
		_room_col.add_child(grow)


## A design's swatch: its colour over its texture; chosen ones ringed.
func _swatch(room: String, part: String, look: String, spec: Array, chosen: bool) -> Button:
	var b := Button.new()
	b.name = "%s_%s" % [part.capitalize(), look]
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tr(String(spec[0]))
	b.custom_minimum_size = Vector2(32, 32)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var box := StyleBoxTexture.new()
	box.texture = load(DETAIL + String(spec[2]) + "_detail.png") as Texture2D
	box.modulate_color = spec[1] as Color
	var ring := StyleBoxFlat.new()
	ring.bg_color = spec[1] as Color
	ring.set_corner_radius_all(6)
	ring.set_border_width_all(3 if chosen else 1)
	ring.border_color = Color("ffd27a") if chosen else Color(0, 0, 0, 0.5)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
		b.add_theme_stylebox_override(state, ring)
	b.pressed.connect(func() -> void: _set_look(room, part, look))
	return b


func _set_look(room: String, part: String, look: String) -> void:
	var r: BackendResult = await play.ask(&"set_room_look", {"room": room, part: look})
	if not r.accepted:
		return
	play._sound(&"click")
	await _rebuild_house()
	_fill_rooms()
	_outline_room(true)


## The chosen room ringed on the floor (a soft gold patch), while building.
func _outline_room(on: bool) -> void:
	var rooms: Array[String] = _open_rooms()
	if not on or rooms.is_empty():
		if _room_patch != null and is_instance_valid(_room_patch):
			_room_patch.visible = false
		return
	if _room_patch == null or not is_instance_valid(_room_patch):
		_room_patch = Footprint.patch()
		_root.add_child(_room_patch)
	var r: Rect2 = RECTS[rooms[clampi(_room_pick, 0, rooms.size() - 1)]]
	_room_patch.position = Vector3(r.get_center().x, 0.06, r.get_center().y)
	_room_patch.scale = Vector3(r.size.x + 0.4, 1.0, r.size.y + 0.4)
	Footprint.tint(_room_patch, Color(1.0, 0.82, 0.42, 0.35))
	_room_patch.visible = true


## The house built again (a new design, a bigger house): the furniture stays, the camera too.
func _rebuild_house() -> void:
	_drop()
	var cam_yaw: float = _yaw
	_root.queue_free()
	_outer.clear()
	_pieces.clear()
	_foot = null
	_room_patch = null
	await get_tree().process_frame
	_build_house()
	_camera = Camera3D.new()
	_camera.fov = 40.0
	_root.add_child(_camera)
	_camera.current = true
	_yaw = cam_yaw
	_place_camera()


# --- building the house ---------------------------------------------------------------------------------------------

## A material: a soft colour over one of the detail textures (wood, plaster, straw, stone, paper), world-scaled.
func _mat(c: Color, detail: String = "plain", scale: float = 1.0) -> StandardMaterial3D:
	var key: String = "%s|%s|%.2f" % [c.to_html(), detail, scale]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.92
		var tex := load(DETAIL + detail + "_detail.png") as Texture2D
		if tex != null:
			m.albedo_texture = tex
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE * scale
		var nrm := load(DETAIL + detail + "_normal.png") as Texture2D
		if nrm != null:
			m.normal_enabled = true
			m.normal_texture = nrm
			m.normal_scale = 0.6
		_mats[key] = m
	return _mats[key]


func _box(size: Vector3, at: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = at
	(parent if parent != null else _static).add_child(mi)
	return mi


func _floor_y(id: String) -> float:
	return -DOMA_DROP if id == "kitchen" else 0.0


func _build_house() -> void:
	_root = Node3D.new()
	_root.name = "FarmhouseInterior"
	farm.add_child(_root)
	_root.global_position = ORIGIN
	_static = Node3D.new()
	_static.name = "House"
	_root.add_child(_static)
	var wood_dark: StandardMaterial3D = _mat(Color(0.36, 0.24, 0.16), "wood", 0.8)
	var wood: StandardMaterial3D = _mat(Color(0.62, 0.45, 0.30), "wood", 0.7)
	var under := MeshInstance3D.new()  # (a dark warm ground all round, as Hibi Town's house sits in the dark)
	var plane := PlaneMesh.new()
	plane.size = Vector2(160, 160)
	under.mesh = plane
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.11, 0.08, 0.07)
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	under.material_override = dark
	under.position = Vector3(0, -0.75, 0)
	_root.add_child(under)
	# the ground the house stands on (a soft dark plinth so the floor plan reads as a building)
	_box(Vector3(WALLS.size.x + 1.2, 0.5, WALLS.size.y + 3.4), Vector3(0, -0.5, WALLS.get_center().y + 0.8), _mat(Color(0.30, 0.26, 0.22), "stone", 0.5))
	_floors(wood)
	_irori()
	_partitions(wood_dark, wood)
	_room_walls()
	_outer_walls(wood_dark)
	MeshMerge.merge(_static)  # (hundreds of boards and mats: a few draw calls)
	for side: Array in _outer:
		MeshMerge.merge(side[0] as Node3D)
	_room_lights.clear()
	for id: String in HouseRules.ROOMS:  # (a warm lamp over each open room: the switch turns them on and off)
		if id == "engawa" or not HouseRules.room_open(game, id):
			continue
		var c: Vector2 = (RECTS[id] as Rect2).get_center()
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.84, 0.62)
		light.omni_range = 6.5
		light.light_energy = 1.1
		light.shadow_enabled = false
		light.position = Vector3(c.x, 2.9, c.y)
		_root.add_child(light)
		_room_lights.append(light)
	_apply_lights()
	_refresh()


## Polish-03 #29 (the owner: "add a lights on/off option"): the rooms' lamps and the pieces that glow, on or off.
var _room_lights: Array[OmniLight3D] = []


func _apply_lights() -> void:
	var on: bool = HouseRules.lights_on(game)
	for l: OmniLight3D in _room_lights:
		if is_instance_valid(l):
			l.visible = on
	for id: Variant in _pieces:
		var n := _pieces[id] as Node3D
		var glow := n.get_node_or_null("PieceLight") as OmniLight3D if n != null else null
		if glow != null:
			glow.visible = on


## Polish-03 #29 (Hibi Town's house: "Make it bigger · N coins, from level L"): the next rooms open; the house is
## built again round them (the furniture stays where it is).
func _make_bigger() -> void:
	var lv: int = HouseRules.house_level(game)
	if lv - 1 < HouseRules.HOUSE_STEPS.size() and game.level < int(HouseRules.HOUSE_STEPS[lv - 1][1]):
		play.hud.toast(tr("The house grows from Town level %d.") % int(HouseRules.HOUSE_STEPS[lv - 1][1]))
		return
	var r: BackendResult = await play.ask(&"upgrade_house", {})
	if not r.accepted:
		return
	play._sound(&"fanfare")
	await _rebuild_house()
	if building:
		_fill_rooms()
		_outline_room(true)


func _toggle_lights() -> void:
	var r: BackendResult = await play.ask(&"house_lights", {"on": not HouseRules.lights_on(game)})
	if r.accepted:
		play._sound(&"click" if bool(r.data.on) else &"pop")
		_apply_lights()


## Each room's floor (polish-03 #29: from the rooms' data: the kitchen's doma, tatami, the entrance's stone, slats, the
## storeroom's planks, the engawa); a room not opened yet lies dark, its floor bare, until the house is made bigger.
func _floors(wood: StandardMaterial3D) -> void:
	for id: String in HouseRules.ROOMS:
		var r: Rect2 = RECTS[id]
		if not HouseRules.room_open(game, id):
			_box(Vector3(r.size.x, 0.2, r.size.y), Vector3(r.get_center().x, -0.1, r.get_center().y), _mat(Color(0.10, 0.08, 0.07), "plain"))
			continue
		var look: String = HouseRules.room_look(game, id, "floor")  # (polish-04 #24: the room's chosen design)
		match look:
			"doma":  # (beaten earth a step down, with a wooden step up to the next room)
				_box(Vector3(r.size.x, 0.2, r.size.y), Vector3(r.get_center().x, -DOMA_DROP - 0.1, r.get_center().y), _mat(Color(0.58, 0.47, 0.36), "stone", 0.35))
				_box(Vector3(0.24, DOMA_DROP, r.size.y), Vector3(r.end.x - 0.12, -DOMA_DROP / 2.0, r.get_center().y), _mat(Color(0.48, 0.32, 0.20), "wood", 1.0))
			"tatami":
				_tatami(r)
			"stone":
				_box(Vector3(r.size.x, 0.2, r.size.y), Vector3(r.get_center().x, -0.1, r.get_center().y), _mat(Color(0.46, 0.44, 0.42), "stone", 0.8))
				var sz: float = r.position.y + 0.4
				while sz < r.end.y - 0.3:
					_box(Vector3(0.6, 0.04, 0.45), Vector3(r.get_center().x + (0.4 if int(sz * 2) % 2 else -0.4), 0.01, sz), _mat(Color(0.62, 0.60, 0.56), "stone", 1.4))
					sz += 0.7
			"slats":
				_box(Vector3(r.size.x, 0.2, r.size.y), Vector3(r.get_center().x, -0.12, r.get_center().y), _mat(Color(0.22, 0.20, 0.18), "stone", 0.6))
				var sx: float = r.position.x + 0.1
				while sx < r.end.x - 0.05:
					_box(Vector3(0.18, 0.05, r.size.y - 0.2), Vector3(sx + 0.09, 0.0, r.get_center().y), _mat(Color(0.74, 0.58, 0.40), "wood", 1.2))
					sx += 0.24
			"planks", "wood_honey", "wood_dark":
				var base_c: Color = (HouseRules.FLOOR_LOOKS[look] as Array)[1]
				var pz2: float = r.position.y
				var k2: int = 0
				while pz2 < r.end.y - 0.01:
					var tone2: float = [1.0, 0.92, 1.05][k2 % 3]
					_box(Vector3(r.size.x, 0.14, 0.3), Vector3(r.get_center().x, -0.07 + _floor_y(id), pz2 + 0.15), _mat(Color(base_c.r * tone2, base_c.g * tone2, base_c.b * tone2), "wood", 0.9))
					pz2 += 0.31
					k2 += 1
			"carpet_indigo":  # (a woven rug over boards, a border round it)
				_box(Vector3(r.size.x, 0.14, r.size.y), Vector3(r.get_center().x, -0.07 + _floor_y(id), r.get_center().y), _mat(Color(0.56, 0.40, 0.26), "wood", 0.9))
				_box(Vector3(r.size.x - 0.8, 0.03, r.size.y - 0.8), Vector3(r.get_center().x, 0.015 + _floor_y(id), r.get_center().y), _mat(Color(0.62, 0.52, 0.36), "straw", 2.0))
				_box(Vector3(r.size.x - 1.1, 0.04, r.size.y - 1.1), Vector3(r.get_center().x, 0.02 + _floor_y(id), r.get_center().y), _mat(Color(0.22, 0.28, 0.46), "straw", 2.0))
			"engawa":
				var pz: float = r.position.y
				var shade: int = 0
				while pz < r.end.y - 0.01:
					var tone: float = [1.0, 0.94, 1.06][shade % 3]
					_box(Vector3(r.size.x, 0.14, 0.26), Vector3(r.get_center().x, -0.07, pz + 0.13), _mat(Color(0.66 * tone, 0.48 * tone, 0.31 * tone), "wood", 0.9))
					pz += 0.27
					shade += 1
				_box(Vector3(r.size.x + 0.1, 0.2, 0.14), Vector3(r.get_center().x, -0.1, r.end.y), wood)  # (its edge beam; open, no roof)


## Tatami: mats of 0.9 x 1.8 m with dark cloth edges, laid in the usual way.
func _tatami(r: Rect2) -> void:
	_box(Vector3(r.size.x, 0.2, r.size.y), Vector3(r.get_center().x, -0.1, r.get_center().y), _mat(Color(0.30, 0.24, 0.16), "plain"))
	var straw: StandardMaterial3D = _mat(Color(0.80, 0.76, 0.52), "straw", 1.6)
	var edge: StandardMaterial3D = _mat(Color(0.20, 0.17, 0.12), "plain")
	var z: float = r.position.y + 0.05
	var row: int = 0
	while z + 0.9 <= r.end.y + 0.01:
		var x: float = r.position.x + 0.05 + (0.9 if row % 2 == 1 else 0.0)
		if row % 2 == 1:
			_mat_tile(Vector2(r.position.x + 0.05, z), Vector2(0.9, 0.9), straw, edge)
		while x + 1.8 <= r.end.x + 0.01:
			_mat_tile(Vector2(x, z), Vector2(1.8, 0.9), straw, edge)
			x += 1.8
		if x < r.end.x - 0.3:
			_mat_tile(Vector2(x, z), Vector2(r.end.x - 0.05 - x, 0.9), straw, edge)
		z += 0.9
		row += 1


func _mat_tile(at: Vector2, size: Vector2, straw: StandardMaterial3D, edge: StandardMaterial3D) -> void:
	_box(Vector3(size.x - 0.03, 0.04, size.y - 0.03), Vector3(at.x + size.x / 2.0, 0.02, at.y + size.y / 2.0), straw)
	var long_side: bool = size.x >= size.y
	for s: float in [-1.0, 1.0]:  # (the cloth edges along the mat's long sides)
		if long_side:
			_box(Vector3(size.x - 0.03, 0.045, 0.05), Vector3(at.x + size.x / 2.0, 0.022, at.y + size.y / 2.0 + s * (size.y / 2.0 - 0.04)), edge)
		else:
			_box(Vector3(0.05, 0.045, size.y - 0.03), Vector3(at.x + size.x / 2.0 + s * (size.x / 2.0 - 0.04), 0.022, at.y + size.y / 2.0), edge)


## The living room's sunken hearth: a wooden frame, grey ash, a hanging hook (jizai-kagi) with an iron kettle, embers.
func _irori() -> void:
	var c: Vector2 = HouseRules.HEARTH.get_center()
	_box(Vector3(1.2, 0.08, 1.2), Vector3(c.x, 0.05, c.y), _mat(Color(0.30, 0.20, 0.13), "wood", 1.2))
	_box(Vector3(0.96, 0.06, 0.96), Vector3(c.x, 0.06, c.y), _mat(Color(0.52, 0.50, 0.48), "stone", 2.0))
	_box(Vector3(0.05, 2.3, 0.05), Vector3(c.x, 1.25, c.y), _mat(Color(0.25, 0.18, 0.12), "wood", 1.0))
	var kettle := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.2
	s.height = 0.32
	kettle.mesh = s
	kettle.material_override = _mat(Color(0.12, 0.11, 0.10), "stone", 2.0)
	kettle.position = Vector3(c.x, 0.4, c.y)
	_root.add_child(kettle)
	var ember := _box(Vector3(0.3, 0.04, 0.3), Vector3(c.x, 0.1, c.y), StandardMaterial3D.new(), _root)
	var em := ember.material_override as StandardMaterial3D
	em.albedo_color = Color(1.0, 0.45, 0.15)
	em.emission_enabled = true
	em.emission = Color(1.0, 0.42, 0.12)
	em.emission_energy_multiplier = 2.0


## Polish-04 #24: each open room's walls in its chosen design: a lining round the room just inside its edges (as high
## as the low partitions, so every room still shows from above), its gaps where the partitions have theirs.
func _room_walls() -> void:
	for id: String in _open_rooms():
		var r: Rect2 = RECTS[id]
		var spec: Array = HouseRules.WALL_LOOKS.get(HouseRules.room_look(game, id, "wall"), HouseRules.WALL_LOOKS["plaster_cream"])
		var m: StandardMaterial3D = _mat(spec[1] as Color, String(spec[2]), float(spec[3]))
		var y0: float = _floor_y(id)
		var h: float = PART_H - 0.08
		var inset: float = 0.09
		for side: Array in [[Vector2(r.position.x, r.position.y + inset), Vector2(r.end.x, r.position.y + inset), true],
				[Vector2(r.position.x, r.end.y - inset), Vector2(r.end.x, r.end.y - inset), true],
				[Vector2(r.position.x + inset, r.position.y), Vector2(r.position.x + inset, r.end.y), false],
				[Vector2(r.end.x - inset, r.position.y), Vector2(r.end.x - inset, r.end.y), false]]:
			var a: Vector2 = side[0]
			var b: Vector2 = side[1]
			var along_x: bool = side[2]
			var mid_gap: float = ((a.x + b.x) if along_x else (a.y + b.y)) / 2.0
			var lo: float = a.x if along_x else a.y
			var hi: float = b.x if along_x else b.y
			for seg: Vector2 in [Vector2(lo + 0.15, mid_gap - 0.55), Vector2(mid_gap + 0.55, hi - 0.15)]:
				if seg.y - seg.x < 0.1:
					continue
				var mid: float = (seg.x + seg.y) / 2.0
				var at: Vector3 = Vector3(mid, y0 + h / 2.0, a.y) if along_x else Vector3(a.x, y0 + h / 2.0, mid)
				_box(Vector3(seg.y - seg.x, h, 0.04) if along_x else Vector3(0.04, h, seg.y - seg.x), at, m)


## The low walls between rooms, each with a gap to walk through (polish-03 #29: found from the rooms' rectangles:
## every edge two rooms share inside the house, a 1 m gap at its middle).
func _partitions(dark: StandardMaterial3D, wood: StandardMaterial3D) -> void:
	var plaster: StandardMaterial3D = _mat(Color(0.92, 0.88, 0.79), "plaster", 0.6)
	var inside: Array[String] = []
	for id: String in HouseRules.ROOMS:
		if id != "engawa":
			inside.append(id)
	var walls: Array = []  # [along_x, line, from, to]
	for a: String in inside:
		var ra: Rect2 = RECTS[a]
		for b: String in inside:
			if a >= b:
				continue
			var rb: Rect2 = RECTS[b]
			if is_equal_approx(ra.end.x, rb.position.x) or is_equal_approx(rb.end.x, ra.position.x):
				var x: float = ra.end.x if is_equal_approx(ra.end.x, rb.position.x) else ra.position.x
				var z0: float = maxf(ra.position.y, rb.position.y)
				var z1: float = minf(ra.end.y, rb.end.y)
				if z1 - z0 > 0.4:
					walls.append([false, x, z0, z1])
			if is_equal_approx(ra.end.y, rb.position.y) or is_equal_approx(rb.end.y, ra.position.y):
				var z: float = ra.end.y if is_equal_approx(ra.end.y, rb.position.y) else ra.position.y
				var x0: float = maxf(ra.position.x, rb.position.x)
				var x1: float = minf(ra.end.x, rb.end.x)
				if x1 - x0 > 0.4:
					walls.append([true, z, x0, x1])
	for wl: Array in walls:
		var along_x: bool = wl[0]
		var mid_gap: float = (float(wl[2]) + float(wl[3])) / 2.0
		for seg: Vector2 in [Vector2(float(wl[2]), mid_gap - 0.5), Vector2(mid_gap + 0.5, float(wl[3]))]:
			var length: float = seg.y - seg.x
			if length <= 0.05:
				continue
			var mid: float = (seg.x + seg.y) / 2.0
			var at: Vector3 = Vector3(mid, PART_H / 2.0, float(wl[1])) if along_x else Vector3(float(wl[1]), PART_H / 2.0, mid)
			var size: Vector3 = Vector3(length, PART_H, 0.12) if along_x else Vector3(0.12, PART_H, length)
			_box(size, at, plaster)
			var cap: Vector3 = Vector3(length, 0.06, 0.16) if along_x else Vector3(0.16, 0.06, length)
			_box(cap, at + Vector3(0, PART_H / 2.0 + 0.03, 0), dark)
			for end: float in [seg.x, seg.y]:
				var post: Vector3 = Vector3(end, 0.55, float(wl[1])) if along_x else Vector3(float(wl[1]), 0.55, end)
				_box(Vector3(0.14, 1.1, 0.14), post, wood)


## The tall outer walls: a dark wooden wainscot, plaster above, posts, a beam, and shoji windows. Each side is its own
## node so the sides facing the camera can drop away.
func _outer_walls(dark: StandardMaterial3D) -> void:
	var plaster: StandardMaterial3D = _mat(Color(0.93, 0.89, 0.80), "plaster", 0.5)
	var paper: StandardMaterial3D = _mat(Color(1.0, 0.96, 0.86), "paper", 1.0)
	paper.emission_enabled = true  # (daylight through the paper)
	paper.emission = Color(1.0, 0.9, 0.7)
	paper.emission_energy_multiplier = 0.35
	var lattice: StandardMaterial3D = _mat(Color(0.42, 0.30, 0.20), "wood", 1.0)
	var sides: Array = [  # [from (x, z), to (x, z), outward (x, z)]
		[Vector2(WALLS.position.x, WALLS.position.y), Vector2(WALLS.end.x, WALLS.position.y), Vector2(0, -1)],
		[Vector2(WALLS.position.x, WALLS.end.y), Vector2(WALLS.end.x, WALLS.end.y), Vector2(0, 1)],
		[Vector2(WALLS.position.x, WALLS.position.y), Vector2(WALLS.position.x, WALLS.end.y), Vector2(-1, 0)],
		[Vector2(WALLS.end.x, WALLS.position.y), Vector2(WALLS.end.x, WALLS.end.y), Vector2(1, 0)],
	]
	for side: Array in sides:
		var a: Vector2 = side[0]
		var b: Vector2 = side[1]
		var out: Vector2 = side[2]
		var holder := Node3D.new()
		_root.add_child(holder)  # (its own node: it drops away when it faces the camera)
		var length: float = a.distance_to(b)
		var dir: Vector2 = (b - a).normalized()
		var mid: Vector2 = (a + b) / 2.0
		var along_x: bool = absf(dir.x) > 0.5
		var size_of := func(l: float, h: float, t: float) -> Vector3:
			return Vector3(l, h, t) if along_x else Vector3(t, h, l)
		_box(size_of.call(length, 0.9, 0.16), Vector3(mid.x, 0.45, mid.y), dark, holder)
		_box(size_of.call(length, WALL_H - 0.9, 0.12), Vector3(mid.x, 0.9 + (WALL_H - 0.9) / 2.0, mid.y), plaster, holder)
		_box(size_of.call(length + 0.2, 0.18, 0.2), Vector3(mid.x, WALL_H, mid.y), dark, holder)
		var posts: int = maxi(2, int(round(length / 2.4)) + 1)
		for i: int in posts:
			var p: Vector2 = a.lerp(b, float(i) / float(posts - 1))
			_box(Vector3(0.18, WALL_H + 0.1, 0.18), Vector3(p.x, (WALL_H + 0.1) / 2.0, p.y), dark, holder)
		for i: int in posts - 1:  # (a shoji window between each pair of posts, in from the wall)
			var p: Vector2 = a.lerp(b, (float(i) + 0.5) / float(posts - 1))
			var inward: Vector3 = Vector3(-out.x, 0, -out.y) * 0.075
			_box(size_of.call(1.2, 0.9, 0.03), Vector3(p.x, 1.55, p.y) + inward, paper, holder)
			for k: int in 3:
				var off: float = -0.3 + 0.3 * k
				var bar_at: Vector3 = Vector3(p.x + (off if along_x else 0.0), 1.55, p.y + (0.0 if along_x else off)) + inward * 1.4
				_box(size_of.call(0.03, 0.9, 0.04), bar_at, lattice, holder)
			for k: int in 2:
				_box(size_of.call(1.2, 0.03, 0.04), Vector3(p.x, 1.4 + 0.3 * k, p.y) + inward * 1.4, lattice, holder)
		_outer.append([holder, out])


func _refresh() -> void:
	for key: Variant in _pieces.keys():
		(_pieces[key] as Node3D).queue_free()
	_pieces.clear()
	for it: Variant in HouseRules.items(game):
		if not _held.is_empty() and String(_held.get("id", "")) == String(it.id):
			continue  # (in hand)
		var n: Node3D = _model(String(it.piece))
		if n == null:
			continue
		n.position = Vector3(float(it.x), _floor_y(HouseRules.room_at(float(it.x), float(it.z))), float(it.z))
		n.rotation_degrees.y = -90.0 * int(it.turn)
		_pieces[String(it.id)] = n
		if HouseRules.kind_of(String(it.piece)) == "light":
			var glow := OmniLight3D.new()  # (polish-03 #29: a piece that glows lights the room round it)
			glow.name = "PieceLight"
			glow.light_color = Color(1.0, 0.78, 0.5)
			glow.omni_range = 3.2
			glow.light_energy = 1.4
			glow.shadow_enabled = false
			glow.position = Vector3(0, 0.8, 0)
			n.add_child(glow)
	_apply_lights()


func _model(piece: String) -> Node3D:
	var scene := load("res://assets/models/furniture/%s.glb" % piece) as PackedScene
	if scene == null:
		return null
	var n: Node3D = scene.instantiate()
	_root.add_child(n)
	ToonMaterials.apply(n)
	return n


# --- the camera ------------------------------------------------------------------------------------------------------

## Polish-03 #29 (the owner: "animated decorations"): the moving parts of the pieces, by their names in the model:
## AnimSwing (a wind chime's tanzaku, a clock's pendulum: swings), AnimWave (a cat's paw: waves), AnimSpin (goldfish
## round their bowl), AnimFlicker (fireflies: glow up and down), AnimTail (a sleeping cat's tail).
var _anim_t: float = 0.0


func _animate(delta: float) -> void:
	_anim_t += delta
	for id: Variant in _pieces:
		var n := _pieces[id] as Node3D
		if n == null or not is_instance_valid(n):
			continue
		if not n.has_meta(&"anims"):
			var found: Array = []
			for part: Node in n.find_children("Anim*", "Node3D", true, false):
				found.append([part, (part as Node3D).rotation, (part as Node3D).scale])
			n.set_meta(&"anims", found)
		for a: Variant in n.get_meta(&"anims"):
			var part := a[0] as Node3D
			if not is_instance_valid(part):
				continue
			var rest: Vector3 = a[1]
			var nm := String(part.name)
			var ph: float = float(hash(nm) % 100) * 0.07
			if nm.begins_with("AnimSwing"):
				part.rotation = rest + Vector3(0.28 * sin(_anim_t * 2.2 + ph), 0, 0)
			elif nm.begins_with("AnimWave"):
				part.rotation = rest + Vector3(0.5 * maxf(0.0, sin(_anim_t * 3.0)), 0, 0)
			elif nm.begins_with("AnimSpin"):
				part.rotation = rest + Vector3(0, _anim_t * 0.8 + ph, 0)
			elif nm.begins_with("AnimTail"):
				part.rotation = rest + Vector3(0, 0, 0.35 * sin(_anim_t * 1.6))
			elif nm.begins_with("AnimFlicker"):
				part.scale = (a[2] as Vector3) * (0.6 + 0.4 * absf(sin(_anim_t * 2.6 + ph)))


func _process(delta: float) -> void:
	_animate(delta)
	if not is_equal_approx(_yaw, _yaw_to):
		_yaw = lerpf(_yaw, _yaw_to, 1.0 - exp(-delta * 10.0))
		if absf(_yaw - _yaw_to) < 0.05:
			_yaw = _yaw_to
		_place_camera()
	if _bar != null and building:  # (polish-03 #6, #8: the × over the piece in hand, the pill over the chosen one)
		_bar.show_x(_screen_top(_held.node as Node3D) if not _held.is_empty() else Vector2.INF)
		if not _chosen.is_empty() and _pieces.has(_chosen):
			_bar.place_pill(_screen_top(_pieces[_chosen] as Node3D))
		# (the new piece in hand, or the last one set down, beside Place…; nothing while a placed one is moved)
		if not _last_piece.is_empty() and (_held.is_empty() or String(_held.id).is_empty()):
			var e: Dictionary = _furniture_entry(_last_piece)
			_bar.show_current(Icons.best(String(e.icon)), "%s  ×%d" % [String(e.name), maxi(0, _left(_last_piece))], true, int(e.price))
		else:
			_bar.show_current(null)


func _place_camera() -> void:
	var yaw: float = deg_to_rad(_yaw)
	var pitch: float = deg_to_rad(PITCH)
	var centre: Vector3 = _root.global_position + CENTRE
	var offset := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * _dist
	_camera.global_position = centre + offset
	_camera.look_at(centre, Vector3.UP)
	var toward := Vector2(offset.x, offset.z).normalized()
	for side: Array in _outer:  # (the walls between the camera and the rooms drop away)
		(side[0] as Node3D).visible = (side[1] as Vector2).dot(toward) < 0.25


func _turn(by: float) -> void:
	_yaw_to += by


# --- the bar and input -------------------------------------------------------------------------------------------------

func _build_bar() -> void:
	_bar = BuildBar.make([["undo", "Turn left (Q)", func() -> void: _turn(-45.0)],
		["redo", "Turn right (E)", func() -> void: _turn(45.0)]])  # (polish-04 #24: lights in the room's own bar; bigger in Rooms)
	_bar.place_pressed.connect(open_place)
	_bar.undo_pressed.connect(func() -> void: session.undo())
	_bar.redo_pressed.connect(func() -> void: session.redo())
	_bar.discard_pressed.connect(ask_discard)
	_bar.done_pressed.connect(ask_done)
	_bar.drop_pressed.connect(_drop)
	_bar.action_pressed.connect(_on_action)
	_bar.save_pressed.connect(func() -> void: finish(true, true, true))  # (polish-04 #13: Save: kept, still building)
	_bar.buy_more_pressed.connect(_buy_one_more)
	_bar.current_pressed.connect(_take_another)
	_bar.bind(session)
	_bar.show_coins(game)
	add_child(_bar)
	_hint = UiStyle.label("", 10, UiStyle.WORLD_TEXT)  # (polish-03 #29: no text inside but why a piece can't stand there)
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.offset_left = -380
	_hint.offset_right = 380
	_hint.offset_top = 48
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_constant_override(&"outline_size", 6)
	_hint.add_theme_color_override(&"font_outline_color", UiStyle.OUTLINE)
	add_child(_hint)


func _furniture_entry(piece: String) -> Dictionary:
	var spec: Array = HouseRules.FURNITURE[piece]
	var room: String = String(spec[2])
	return {"key": "furniture:" + piece, "piece": piece, "name": tr(String(spec[0])), "price": int(spec[1]), "unlock": 1,
		"icon": "furniture_" + piece if Icons.get_icon("furniture_" + piece) != null else "home",
		"owned": int(HouseRules.boxed(game).get(piece, 0)),
		"note": " ".join(PackedStringArray([(tr("For the %s.") % tr(String(HouseRules.ROOM_NAMES[room]))) if not room.is_empty() else "",
			{"light": tr("It glows, and lights the room round it."), "anim": tr("Something in it moves.")}.get(HouseRules.kind_of(piece), "")])).strip_edges()}
const _WORDS_KIND: Array = ["It glows, and lights the room round it.", "Something in it moves.", "The house grows from Town level %d.",  # i18n
	"Every room of the house is open."]  # i18n


## Polish-03 #5 → the owner, 12 Dec: Place…: the furniture box first, then the shop's furniture (paid at once, into
## the box).
func open_place(first: int = 0) -> void:
	_drop()
	_choose("")
	var all := func() -> Array:
		var out: Array = []
		for piece: String in HouseRules.FURNITURE:
			out.append(_furniture_entry(piece))
		return out
	BuildShop.open_place(play, session, tr("Furniture"), all, func(e: Dictionary) -> void: _take(String(e.piece), ""),
		[["home", tr("Shop"), all.call()]], first)


## Polish-03 #29: the farmhouse's shop is Place…'s shop section.
func open_shop() -> void:
	open_place(1)


## The furniture last taken from Place…: beside Place… after it is set down, to take another or buy one more.
var _last_piece: String = ""


func _take_another() -> void:
	if _last_piece.is_empty() or not _held.is_empty():
		return
	if _left(_last_piece) <= 0:
		play.hud.toast(tr("None left: buy one more, or buy more in Place…"))
		return
	_choose("")
	_take(_last_piece, "")


## Polish-04 #14 → the owner, 12 Dec: one more paid at once (into the box), then it is in hand.
func _buy_one_more() -> void:
	if _last_piece.is_empty():
		return
	var r: BackendResult = await play.ask(&"pay_build_cart", {"items": [{"key": "furniture:" + _last_piece, "qty": 1}], "confirmed": true})
	if not r.accepted:
		return
	play._sound(&"coin")
	if _held.is_empty():
		_choose("")
		_take(_last_piece, "")
	else:
		_follow()  # (green again now that one is in the box)


## How many of a piece are left to place: the box, plus the cart, less what was set down from the cart.
func _left(piece: String) -> int:
	return int(HouseRules.boxed(game).get(piece, 0)) + session.left("furniture:" + piece, 0)


## A click with a piece in hand: set down where it fits; where it can't stand nothing happens and it stays in hand,
## red (the owner, 12 Dec: "just don't allow it, and keep it selected").
func _click_held() -> void:
	_follow()
	_set_down()


## A piece in hand: a new one (id "") or a placed one picked up.
func _take(piece: String, id: String) -> void:
	_drop()
	var n: Node3D = _model(piece)
	if n == null:
		return
	var from: Dictionary = {}
	var turn: int = 0
	for it: Variant in HouseRules.items(game):
		if String(it.id) == id:
			from = {"x": float(it.x), "z": float(it.z), "turn": int(it.turn)}
			turn = int(it.turn)
	_held = {"piece": piece, "id": id, "node": n, "turn": turn, "from": from}
	if id.is_empty():
		_last_piece = piece
	if not id.is_empty() and _pieces.has(id):
		(_pieces[id] as Node3D).queue_free()
		_pieces.erase(id)
	if _foot == null:
		_foot = MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE
		_foot.mesh = plane
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_foot.material_override = fm
		_foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(_foot)
	_foot.visible = true
	_follow()


## The held piece put back (a new one just goes; a picked-up one returns to its place).
func _drop() -> void:
	if _held.is_empty():
		return
	(_held.node as Node3D).queue_free()
	_held = {}
	if _foot != null:
		_foot.visible = false
	if _bar != null:
		_bar.show_x(Vector2.INF)
	_refresh()


## Where the mouse points on the house's floor (house-local x, z), or INF.
func _floor_point() -> Vector2:
	var from: Vector3 = _camera.project_ray_origin(_mouse)
	var dir: Vector3 = _camera.project_ray_normal(_mouse)
	if absf(dir.y) < 0.0001:
		return Vector2.INF
	var t: float = (_root.global_position.y - from.y) / dir.y
	if t < 0.0:
		return Vector2.INF
	var p: Vector3 = from + dir * t - _root.global_position
	return Vector2(snappedf(p.x, HouseRules.GRID), snappedf(p.z, HouseRules.GRID))


## The held piece follows the mouse; its footprint shows green where it fits (and one is left), red (with why) where
## not.
func _follow() -> void:
	if _held.is_empty():
		return
	var at: Vector2 = _floor_point()
	if at == Vector2.INF:
		return
	var piece: String = String(_held.piece)
	var turn: int = int(_held.turn)
	var why: StringName = HouseRules.fits(game, piece, at.x, at.y, turn, String(_held.id))
	var rect: Rect2 = HouseRules.footprint(piece, at.x, at.y, turn)
	if why == &"":
		for c: Dictionary in _carts:  # (nor over a piece set down from the cart)
			if bool(c.alive) and rect.grow(-0.02).intersects(HouseRules.footprint(String(c.piece), float(c.x), float(c.z), int(c.turn))):
				why = &"occupied"
	if why == &"" and String(_held.id).is_empty() and _left(piece) <= 0:
		why = &"none_left"
	var y: float = _floor_y(HouseRules.room_at(at.x, at.y))
	var n: Node3D = _held.node
	n.position = Vector3(at.x, y, at.y)
	n.rotation_degrees.y = -90.0 * turn
	_foot.position = Vector3(rect.get_center().x, y + 0.03, rect.get_center().y)
	_foot.scale = Vector3(rect.size.x, 1.0, rect.size.y)
	(_foot.material_override as StandardMaterial3D).albedo_color = Color(0.45, 0.95, 0.55, 0.45) if why == &"" else Color(1.0, 0.35, 0.3, 0.5)
	_held["at"] = at
	_held["why"] = why
	_hint.text = tr(String(WHY.get(why, ""))) if why != &"" else ""


const WHY: Dictionary = {&"out_of_house": "Inside one room, clear of the walls", &"wrong_room": "This piece belongs in another room",
	&"occupied": "Something is already here", &"none_left": "None left: Buy one more (bottom left)",
	&"room_closed": "This room opens when you make the house bigger"}
const _WORDS_WHY2: Array = ["This room opens when you make the house bigger", "Lights on / off", "Make it bigger"]  # i18n
const _WORDS_WHY: Array = ["Inside one room, clear of the walls", "This piece belongs in another room", "Something is already here",  # i18n
	"Click to put it here · R turns · × or Esc stops placing", "None left: buy more in the Shop"]  # i18n


func _set_down() -> void:
	if _held.is_empty() or String(_held.get("why", "x")) != "":
		return
	var at: Vector2 = _held.at
	var piece: String = String(_held.piece)
	var id: String = String(_held.id)
	var turn: int = int(_held.turn)
	if id.is_empty() and int(HouseRules.boxed(game).get(piece, 0)) <= 0:
		_set_down_from_cart(piece, at, turn)
		return
	var step := {"id": ""}
	var r: BackendResult
	if id.is_empty():
		r = await play.ask(&"place_furniture", {"piece": piece, "x": at.x, "z": at.y, "turn": turn, "owned_only": true})
		if r.accepted:
			step.id = String(r.data.id)
			session.push(func() -> void:
				await play.ask(&"undo_furniture", {"id": String(step.id)})
				_refresh(), func() -> void:
				var again: BackendResult = await play.ask(&"place_furniture", {"piece": piece, "x": at.x, "z": at.y, "turn": turn, "owned_only": true})
				if again.accepted:
					step.id = String(again.data.id)
				_refresh())
	else:
		var from: Dictionary = _held.from
		r = await play.ask(&"move_furniture", {"id": id, "x": at.x, "z": at.y, "turn": turn})
		if r.accepted:
			session.push(func() -> void:
				await play.ask(&"move_furniture", {"id": id, "x": float(from.x), "z": float(from.z), "turn": int(from.turn)})
				_refresh(), func() -> void:
				await play.ask(&"move_furniture", {"id": id, "x": at.x, "z": at.y, "turn": turn})
				_refresh())
	if r.accepted:
		play._sound(&"knock")
		(_held.node as Node3D).queue_free()
		_held = {}
		_foot.visible = false
		_refresh()
		if id.is_empty():
			_take(piece, "")  # (the owner, 12 Dec: the next one stays in hand; red when none is left: Buy one more)
			_held.turn = turn


## A piece from the cart: shown where it goes; placed (and paid for) when Done pays for the cart.
func _set_down_from_cart(piece: String, at: Vector2, turn: int) -> void:
	var n: Node3D = _held.node
	var c: Dictionary = {"piece": piece, "x": at.x, "z": at.y, "turn": turn, "node": n, "alive": true}
	_carts.append(c)
	session.take("furniture:" + piece, 0)
	_held = {}
	_foot.visible = false
	session.push(func() -> void:
		c.alive = false
		n.visible = false
		session.give_back("furniture:" + piece), func() -> void:
		c.alive = true
		n.visible = true
		session.take("furniture:" + piece, 0))
	play._sound(&"knock")
	_take(piece, "")
	_held.turn = turn


## Delete / Put back: the held piece (or the chosen one) back into the furniture box.
func _put_away(chosen_id: String = "") -> void:
	var id: String = chosen_id if not chosen_id.is_empty() else (String(_held.get("id", "")) if not _held.is_empty() else _piece_under())
	if id.is_empty():
		_drop()
		return
	var it: Dictionary = {}
	for x: Variant in HouseRules.items(game):
		if String(x.id) == id:
			it = (x as Dictionary).duplicate()
	var r: BackendResult = await play.ask(&"clear_furniture", {"id": id})
	if r.accepted:
		var step := {"id": id}
		session.push(func() -> void:
			var back: BackendResult = await play.ask(&"place_furniture", {"piece": String(it.piece), "x": float(it.x), "z": float(it.z), "turn": int(it.turn), "owned_only": true})
			if back.accepted:
				step.id = String(back.data.id)
			_refresh(), func() -> void:
			await play.ask(&"clear_furniture", {"id": String(step.id)})
			_refresh())
		play._sound(&"pop")
		if not _held.is_empty():
			(_held.node as Node3D).queue_free()
			_held = {}
			_foot.visible = false
		_refresh()


## The placed piece under the mouse ("" none): the nearest footprint round the floor point.
## The owner, 12 Dec ("in build mode, clicking on the object counts, not the footprint"): the piece whose own model
## the mouse's ray meets first (its meshes' boxes, then their triangles: GamePlay._ray_hits); "" for none.
func _piece_under() -> String:
	if _camera == null or _mouse.x < 0.0:
		return ""
	var gone: Dictionary = {}
	for op: Dictionary in _later:
		if bool(op.alive):
			gone[String(op.id)] = true
	var from: Vector3 = _camera.project_ray_origin(_mouse)
	var dir: Vector3 = _camera.project_ray_normal(_mouse)
	var best: String = ""
	var best_d: float = INF
	for id: Variant in _pieces:
		var n: Node3D = _pieces[id] as Node3D
		if n == null or not is_instance_valid(n) or not n.is_visible_in_tree() or gone.has(String(id)):
			continue
		var d: float = play._ray_hits(n, from, dir)
		if d < best_d:
			best_d = d
			best = String(id)
	return best


## Polish-03 #8: a placed piece chosen: Move, Put back, Sell (50%), Destroy over it.
func _choose(id: String) -> void:
	_chosen = id
	if _bar == null:
		return
	if id.is_empty() or not _pieces.has(id):
		_bar.hide_pill()
		return
	_bar.show_pill(_screen_top(_pieces[id] as Node3D), ["x", "move", "sell", "store"])  # (polish-04 #11)


func _screen_top(n: Node3D) -> Vector2:
	if n == null or not is_instance_valid(n):
		return Vector2.INF
	var top: Vector3 = n.global_position + Vector3(0, maxf(PlaceBase._size_of(n).y, 0.5) + 0.15, 0)
	return Vector2.INF if _camera.is_position_behind(top) else _camera.unproject_position(top)


func _on_action(what: String) -> void:
	var id: String = _chosen
	_choose("")
	if id.is_empty():
		return
	match what:
		"move":
			for it: Variant in HouseRules.items(game):
				if String(it.id) == id:
					_take(String(it.piece), id)
		"store":
			await _put_away(id)
		"sell":  # (the owner, 12 Dec: at once, after "Sell it?")
			var piece: String = ""
			for it: Variant in HouseRules.items(game):
				if String(it.id) == id:
					piece = String(it.piece)
			if piece.is_empty():
				return
			var e: Dictionary = _furniture_entry(piece)
			BuildBar.ask_sell(play.hud, String(e.name), int(e.price) / 2, func() -> void:
				var r: BackendResult = await play.ask(&"sell_furniture", {"id": id})
				if r.accepted:
					play._sound(&"coin")
					_refresh()
					game.save_game())
		"destroy":  # (on Done; until then only out of sight)
			var op: Dictionary = {"kind": what, "id": id, "alive": true}
			_later.append(op)
			var show := func(on: bool) -> void:
				var n: Node3D = _pieces.get(id) as Node3D
				if n != null and is_instance_valid(n):
					n.visible = on
			show.call(false)
			session.push(func() -> void:
				op.alive = false
				show.call(true), func() -> void:
				op.alive = true
				show.call(false))
			play._sound(&"pop")


func ask_done() -> void:
	_drop()
	_choose("")
	BuildBar.ask_done(self, session, game.coins, func(choice: String) -> void:
		if choice in ["keep", "pay", "skip"]:
			finish(true, choice == "pay"))


func ask_discard() -> void:
	_drop()
	_choose("")
	BuildBar.ask_discard(self, session, func(choice: String) -> void:
		if choice == "discard":
			finish(false, false))


## Done (`pay`: the cart bought in one request, then its pieces placed) or Discard (everything undone); then back to
## the room (polish-04 #24), or (`stay`, Save) on building.
func finish(keep: bool, pay: bool, stay: bool = false) -> void:
	_drop()
	if keep and pay and not session.cart.is_empty():
		var r: BackendResult = await play.ask(&"pay_build_cart", {"items": session.cart_items()})
		if not r.accepted:
			play.hud.toast(tr("Not enough coins for what is in the cart."))
			return
		play._sound(&"coin")
		for c: Dictionary in _carts:
			if bool(c.alive):
				await play.ask(&"place_furniture", {"piece": String(c.piece), "x": float(c.x), "z": float(c.z), "turn": int(c.turn), "owned_only": true})
	if keep:
		for op: Dictionary in _later:
			if bool(op.alive):
				var r2: BackendResult = await play.ask(&"sell_furniture" if String(op.kind) == "sell" else &"destroy_furniture", {"id": String(op.id)})
				if r2.accepted and String(op.kind) == "sell":
					play._sound(&"coin")
	else:
		await session.undo_all()
	for c: Dictionary in _carts:
		(c.node as Node3D).queue_free()
	_carts.clear()
	_later.clear()
	session.clear()
	game.save_game()
	_choose("")
	_refresh()
	if stay:
		play.hud.toast(tr("Saved."))
	else:
		_last_piece = ""
		_show_mode(false)


## Discard without asking (scripts).
func cancel_session() -> void:
	await finish(false, false)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and not building:  # (the room, not building: look round, or leave)
		match key.keycode:
			KEY_ESCAPE:
				close()
			KEY_Q, KEY_LEFT, KEY_A:
				_turn(-45.0)
			KEY_E, KEY_RIGHT, KEY_D:
				_turn(45.0)
		get_viewport().set_input_as_handled()
		return
	if key != null and key.pressed and not key.echo:
		match key.keycode:
			KEY_ESCAPE:
				if not _held.is_empty():
					_drop()
				elif not _chosen.is_empty():
					_choose("")
				else:
					ask_discard()
			KEY_Q, KEY_LEFT, KEY_A:
				_turn(-45.0)
			KEY_E, KEY_RIGHT, KEY_D:
				_turn(45.0)
			KEY_R:
				if not _held.is_empty():
					_held.turn = (int(_held.turn) + 1) % 4
					_follow()
			KEY_DELETE, KEY_BACKSPACE:
				if not _chosen.is_empty():
					_on_action("store")
				else:
					_put_away()
			KEY_Z:
				if key.ctrl_pressed or key.meta_pressed:
					if key.shift_pressed:
						session.redo()
					else:
						session.undo()
			KEY_Y:
				if key.ctrl_pressed or key.meta_pressed:
					session.redo()
		get_viewport().set_input_as_handled()
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		_mouse = motion.position
		if _press != Vector2.INF and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
			if _dragging or motion.position.distance_to(_press) > 6.0:
				_dragging = true
				_yaw_to -= motion.relative.x * 0.35
				_yaw = _yaw_to
				_place_camera()
		_follow()
		return
	var mb := event as InputEventMouseButton
	if mb == null:
		return
	if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		_dist = clampf(_dist + (-1.2 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.2), ZOOM_MIN, ZOOM_MAX)
		_place_camera()
		get_viewport().set_input_as_handled()
		return
	if mb.button_index != MOUSE_BUTTON_LEFT and mb.button_index != MOUSE_BUTTON_RIGHT:
		return
	if mb.pressed:
		_press = mb.position
		_dragging = false
		return
	var was_drag: bool = _dragging
	_press = Vector2.INF
	_dragging = false
	if was_drag:
		return
	get_viewport().set_input_as_handled()
	_mouse = mb.position
	if not building:
		return  # (polish-04 #24: furniture is moved in Build only)
	if mb.button_index == MOUSE_BUTTON_RIGHT:
		if _held.is_empty():
			_choose("")  # (polish-04 #11: a right click lets go of the choice)
		_drop()
		return
	if not _held.is_empty():
		_click_held()
		return
	_choose(_piece_under())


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
