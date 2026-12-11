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
const RECTS: Dictionary = {
	"kitchen": Rect2(-7.0, -5.0, 5.0, 8.0),
	"living": Rect2(-2.0, -5.0, 5.0, 8.0),
	"bedroom": Rect2(3.0, -5.0, 4.0, 4.5),
	"bathroom": Rect2(3.0, -0.5, 4.0, 3.5),
	"engawa": Rect2(-7.0, 3.0, 14.0, 1.6),
}
const WALLS: Rect2 = Rect2(-7.0, -5.0, 14.0, 8.0)  # (the outer walls: the engawa is in front of them)
const WALL_H: float = 2.4
const PART_H: float = 0.75  # (the partitions between rooms: low, so every room shows)
const DOMA_DROP: float = 0.22
const CENTRE: Vector3 = Vector3(0, 0, -0.6)
const PITCH: float = 54.0
const ZOOM_MIN: float = 9.0
const ZOOM_MAX: float = 24.0

const DETAIL: String = "res://assets/textures/detail/"

var play: GamePlay
var game: GameState
var farm: PlaceBase
var _root: Node3D
var _static: Node3D  # (the house itself: merged into a few meshes once built)
var _camera: Camera3D
var _old_camera: Camera3D
var _pieces: Dictionary = {}   # "room:slot" -> Node3D
var _rings: Dictionary = {}    # "room:slot" -> MeshInstance3D
var _outer: Array = []         # [node, outward normal (x, z)] the outer walls, for the cutaway
var _mats: Dictionary = {}
var _yaw: float = 35.0
var _yaw_to: float = 35.0
var _dist: float = 17.0
var _press: Vector2 = Vector2.INF
var _dragging: bool = false
var _hint: Label


func _ready() -> void:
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
	_outer_walls(wood_dark)
	_rings_and_names()
	MeshMerge.merge(_static)  # (hundreds of boards and mats: a few draw calls)
	for side: Array in _outer:
		MeshMerge.merge(side[0] as Node3D)
	for at: Vector3 in [Vector3(-4.5, 3.2, -1.0), Vector3(0.5, 3.2, -1.0), Vector3(5.0, 3.2, -1.5)]:  # (warm lamps: cheap)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.84, 0.62)
		light.omni_range = 7.5
		light.light_energy = 1.1
		light.shadow_enabled = false
		light.position = at
		_root.add_child(light)
	_refresh()


## Each room's floor.
func _floors(wood: StandardMaterial3D) -> void:
	# the kitchen's doma: beaten earth a step down, with a wooden step (agari-kamachi) up to the living room
	var k: Rect2 = RECTS.kitchen
	_box(Vector3(k.size.x, 0.2, k.size.y), Vector3(k.get_center().x, -DOMA_DROP - 0.1, k.get_center().y), _mat(Color(0.58, 0.47, 0.36), "stone", 0.35))
	_box(Vector3(0.24, DOMA_DROP, k.size.y), Vector3(k.end.x - 0.12, -DOMA_DROP / 2.0, k.get_center().y), _mat(Color(0.48, 0.32, 0.20), "wood", 1.0))
	# tatami: mats of 0.9 x 1.8 m with dark cloth edges, laid in the usual way
	for id: String in ["living", "bedroom"]:
		var r: Rect2 = RECTS[id]
		_box(Vector3(r.size.x, 0.2, r.size.y), Vector3(r.get_center().x, -0.1, r.get_center().y), _mat(Color(0.30, 0.24, 0.16), "plain"))
		var straw: StandardMaterial3D = _mat(Color(0.80, 0.76, 0.52), "straw", 1.6)
		var edge: StandardMaterial3D = _mat(Color(0.20, 0.17, 0.12), "plain")
		var z: float = r.position.y + 0.05
		var row: int = 0
		while z + 0.9 <= r.end.y + 0.01:
			var x: float = r.position.x + 0.05 + (0.9 if row % 2 == 1 else 0.0)
			if row % 2 == 1:  # (a half step: a mat turned across at the row's start)
				_mat_tile(Vector2(r.position.x + 0.05, z), Vector2(0.9, 0.9), straw, edge)
			while x + 1.8 <= r.end.x + 0.01:
				_mat_tile(Vector2(x, z), Vector2(1.8, 0.9), straw, edge)
				x += 1.8
			if x < r.end.x - 0.3:
				_mat_tile(Vector2(x, z), Vector2(r.end.x - 0.05 - x, 0.9), straw, edge)
			z += 0.9
			row += 1
	# the bathroom: wooden slats over a dark floor
	var b: Rect2 = RECTS.bathroom
	_box(Vector3(b.size.x, 0.2, b.size.y), Vector3(b.get_center().x, -0.12, b.get_center().y), _mat(Color(0.22, 0.20, 0.18), "stone", 0.6))
	var sx: float = b.position.x + 0.1
	while sx < b.end.x - 0.05:
		_box(Vector3(0.18, 0.05, b.size.y - 0.2), Vector3(sx + 0.09, 0.0, b.get_center().y), _mat(Color(0.74, 0.58, 0.40), "wood", 1.2))
		sx += 0.24
	# the engawa: long planks along the front, open to the garden
	var e: Rect2 = RECTS.engawa
	var pz: float = e.position.y
	var shade: int = 0
	while pz < e.end.y - 0.01:
		var tone: float = [1.0, 0.94, 1.06][shade % 3]
		_box(Vector3(e.size.x, 0.14, 0.26), Vector3(e.get_center().x, -0.07, pz + 0.13), _mat(Color(0.66 * tone, 0.48 * tone, 0.31 * tone), "wood", 0.9))
		pz += 0.27
		shade += 1
	_box(Vector3(e.size.x + 0.1, 0.2, 0.14), Vector3(e.get_center().x, -0.1, e.end.y), wood)  # (its edge beam; open, no roof)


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
	var c: Vector2 = RECTS.living.get_center() + Vector2(0, -0.4)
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


## The low walls between rooms, each with a gap to walk through: [from, to, gap from, gap to] on a line.
func _partitions(dark: StandardMaterial3D, wood: StandardMaterial3D) -> void:
	var plaster: StandardMaterial3D = _mat(Color(0.92, 0.88, 0.79), "plaster", 0.6)
	# along x = const (from z to z), and along z = const (from x to x); each [line, a, b, gap a, gap b]
	for p: Array in [["x", -2.0, -5.0, 3.0, -0.6, 0.8], ["x", 3.0, -5.0, -0.5, -3.4, -2.4], ["x", 3.0, -0.5, 3.0, 0.6, 1.6],
			["z", -0.5, 3.0, 7.0, 4.6, 5.6]]:
		var along_x: bool = p[0] == "z"
		for seg: Vector2 in [Vector2(float(p[2]), float(p[4])), Vector2(float(p[5]), float(p[3]))]:
			var length: float = seg.y - seg.x
			if length <= 0.05:
				continue
			var mid: float = (seg.x + seg.y) / 2.0
			var at: Vector3 = Vector3(mid, PART_H / 2.0, float(p[1])) if along_x else Vector3(float(p[1]), PART_H / 2.0, mid)
			var size: Vector3 = Vector3(length, PART_H, 0.12) if along_x else Vector3(0.12, PART_H, length)
			_box(size, at, plaster)
			var cap: Vector3 = Vector3(length, 0.06, 0.16) if along_x else Vector3(0.16, 0.06, length)
			_box(cap, at + Vector3(0, PART_H / 2.0 + 0.03, 0), dark)
			for end: float in [seg.x, seg.y]:  # (a post at each end)
				var post: Vector3 = Vector3(end, 0.55, float(p[1])) if along_x else Vector3(float(p[1]), 0.55, end)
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


## The rings where furniture goes and each room's name on its floor.
func _rings_and_names() -> void:
	for id: String in HouseRules.ROOMS:
		var r: Rect2 = RECTS[id]
		for s: int in HouseRules.SLOTS:
			var ring := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = 0.3
			t.outer_radius = 0.36
			ring.mesh = t
			var rm := StandardMaterial3D.new()
			rm.albedo_color = Color(1.0, 0.86, 0.5, 0.7)
			rm.emission_enabled = true
			rm.emission = Color(1.0, 0.8, 0.4)
			rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ring.material_override = rm
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring.position = _spot(id, s) + Vector3(0, 0.06, 0)
			_root.add_child(ring)
			_rings["%s:%d" % [id, s]] = ring
		var name_tag := Label3D.new()
		name_tag.text = tr(String(HouseRules.ROOM_NAMES[id]))
		name_tag.font = UiStyle.BODY_FONT
		name_tag.font_size = 44
		name_tag.pixel_size = 0.012
		name_tag.modulate = Color(1.0, 0.96, 0.86, 0.85)
		name_tag.outline_size = 10
		name_tag.outline_modulate = Color(0.1, 0.07, 0.05, 0.7)
		name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		name_tag.position = Vector3(r.get_center().x, 0.5 + _floor_y(id), r.position.y + minf(1.7, r.size.y * 0.42) if id != "engawa" else r.get_center().y)
		_root.add_child(name_tag)


## Where a room's spot is: three along the back, three nearer the front (the engawa's six in a row).
func _spot(id: String, s: int) -> Vector3:
	var r: Rect2 = RECTS[id]
	if id == "engawa":
		return Vector3(r.position.x + r.size.x * (float(s) + 0.5) / float(HouseRules.SLOTS), 0.0, r.get_center().y)
	var col: int = s % 3
	var back: bool = s < 3
	var x: float = r.position.x + r.size.x * (0.2 + 0.3 * col)
	var z: float = r.position.y + (0.75 if back else r.size.y * 0.6)
	if id == "living" and not back and col == 1:
		z += 1.4  # (in front of the hearth, not on it)
	return Vector3(x, _floor_y(id), z)


## Pieces as the rooms hold them now.
func _refresh() -> void:
	for key: Variant in _pieces.keys():
		(_pieces[key] as Node3D).queue_free()
	_pieces.clear()
	for id: String in HouseRules.ROOMS:
		var placed: Dictionary = game.house_rooms.get(id, {})
		for s: int in HouseRules.SLOTS:
			var key: String = "%s:%d" % [id, s]
			var has: bool = placed.has(str(s))
			(_rings[key] as Node3D).visible = not has
			if not has:
				continue
			var scene := load("res://assets/models/furniture/%s.glb" % String(placed[str(s)])) as PackedScene
			if scene == null:
				continue
			var n: Node3D = scene.instantiate()
			_root.add_child(n)
			ToonMaterials.apply(n)
			n.position = _spot(id, s)
			if s < 3 and id != "engawa" and String(placed[str(s)]) in ["kakejiku", "bookshelf", "tansu", "byobu"]:
				n.position.z = (RECTS[id] as Rect2).position.y + 0.3  # (tall things stand against the back wall)
			_pieces[key] = n


# --- the camera ------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_equal_approx(_yaw, _yaw_to):
		_yaw = lerpf(_yaw, _yaw_to, 1.0 - exp(-delta * 10.0))
		if absf(_yaw - _yaw_to) < 0.05:
			_yaw = _yaw_to
		_place_camera()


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
	var left: Button = Icons.round_button("undo", tr("Turn left (Q)"), 40.0)
	left.pressed.connect(func() -> void: _turn(-45.0))
	row.add_child(left)
	var title: Label = UiStyle.title(tr("Your farmhouse"), 14, UiPanel.TEXT)
	title.custom_minimum_size = Vector2(170, 0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	var right: Button = Icons.round_button("redo", tr("Turn right (E)"), 40.0)
	right.pressed.connect(func() -> void: _turn(45.0))
	row.add_child(right)
	var out: Button = UiStyle.button(tr("Outside (Esc)"), 12)
	out.pressed.connect(close)
	row.add_child(out)
	_hint = UiStyle.label(tr("Drag to look all round; tap a glowing ring to furnish it, a piece to put it away."), 10, UiStyle.WORLD_TEXT)
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.offset_left = -360
	_hint.offset_right = 360
	_hint.offset_top = 20
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_constant_override(&"outline_size", 6)
	_hint.add_theme_color_override(&"font_outline_color", UiStyle.OUTLINE)
	add_child(_hint)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		match key.keycode:
			KEY_ESCAPE:
				close()
			KEY_Q, KEY_LEFT, KEY_A:
				_turn(-45.0)
			KEY_E, KEY_RIGHT, KEY_D:
				_turn(45.0)
		get_viewport().set_input_as_handled()
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		if _press != Vector2.INF and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
			if _dragging or motion.position.distance_to(_press) > 6.0:
				_dragging = true
				_yaw_to -= motion.relative.x * 0.35
				_yaw = _yaw_to
				_place_camera()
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
	if was_drag or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var best: String = ""
	var best_d: float = 46.0
	for key_id: String in _rings:
		var parts: PackedStringArray = key_id.split(":")
		var p: Vector3 = _root.global_position + _spot(parts[0], int(parts[1])) + Vector3(0, 0.25, 0)
		if _camera.is_position_behind(p):
			continue
		var d: float = _camera.unproject_position(p).distance_to(mb.position)
		if d < best_d:
			best_d = d
			best = key_id
	if best.is_empty():
		return
	get_viewport().set_input_as_handled()
	var room_id: String = best.get_slice(":", 0)
	var slot: int = int(best.get_slice(":", 1))
	if (game.house_rooms.get(room_id, {}) as Dictionary).has(str(slot)):
		var r: BackendResult = await play.ask(&"clear_furniture", {"room": room_id, "slot": slot})
		if r.accepted:
			play._sound(&"knock")
			_refresh()
	else:
		_pick(room_id, slot)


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
