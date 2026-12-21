class_name FarmBase
extends PlaceBase
## The farm base (Phase C batch 2, world.md section 4): the terraces from data/farm/farm_base.tres (farmhouse, well,
## kura, six fields, two rice paddies, the stream turning the water wheel, the three workshops at any level, the
## signpost toward the market) with the farm hands at their work and the farm cat and dog (FarmLife).
## Not gameplay yet: fields don't grow and workshops don't make (Milestone 2).

const LAYOUT: String = "res://data/farm/farm_base.tres"
const CAMERA_LIMITS: String = "res://data/camera/farm_base_camera.tres"
const STREAM_X: float = 12.0
const STREAM_WIDTH: float = 1.3
## The water wheel's turn, radians per second.
const WHEEL_SPEED: float = 0.5

var life: FarmLife
var menu: PlaceMenu
var _wheels: Array[Node3D] = []


func _init() -> void:
	layout_path = LAYOUT
	camera_limits_path = CAMERA_LIMITS
	place_id = &"farm"


func _ready() -> void:
	clears_grass = REAL_GRASS
	await super._ready()
	if layout != null:
		var r: Rect2 = layout.street
		ground_material.set_shader_parameter(&"street", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
		ground_material.set_shader_parameter(&"plaza", Vector4(9999.0, 9999.0, 0.01, 0.01))  # (D252: no earth yard: grass everywhere)
	for node: Node in find_children("WaterWheel", "", true, false):
		_wheels.append(node as Node3D)
	menu = PlaceMenu.new()
	menu.name = "PlaceMenu"
	menu.place = self
	menu.title_text = tr("Farm")
	menu.levels_text = tr("Workshop levels (preview)")
	menu.show_book = false
	add_child(menu)
	_build_boundary()
	if lighting != null:
		lighting.night_lift = DayLighting.NIGHT_LIFT_FARM  # (D227: the farm, with few lanterns, is lighter at night)
	if building_nodes.has(&"farm_store"):  # (Tama's store at the gate: its name over it)
		show_sign(tr("Tama's farm store"), building_nodes[&"farm_store"] as Node3D, 5.4)  # (over its signboard)
	if layout != null:  # (polish-01 item 28: Iwao's tool shop, its name over it)
		for i: int in layout.pieces.size():
			var piece: PlacePiece = layout.pieces[i]
			if piece.model != null and piece.model.resource_path.ends_with(GamePlay.TOOL_SHOP_MODEL) and i < piece_nodes.size() \
					and piece_nodes[i] != null:
				show_sign(tr("Iwao's tool shop"), piece_nodes[i], 5.0)


## D166: the full grass kept off everything standing on the farm (D462: spread over frames while loading).
func _finish_build() -> void:
	if clears_grass:
		for node: Variant in building_nodes.values() + piece_nodes:
			if node is Node3D:
				await clear_grass_under(node as Node3D)
				await BuildBudget.pause()


func _process(delta: float) -> void:
	super._process(delta)
	for wheel: Node3D in _wheels:
		wheel.rotate_object_local(Vector3.RIGHT, -WHEEL_SPEED * delta)


const TERRAIN: String = "res://data/terrain/farm_world.tres"
## Boats on the farm's lake below (a fisherman by day, a spirit lantern boat at night).
const BOAT_ROUTES: Array[Dictionary] = [
	{"name": "Fishing", "model": "res://assets/models/world/boat_fishing_a.glb", "speed": 0.25, "when": "day", "loop": true,
		"points": [Vector2(-14, 60), Vector2(8, 56), Vector2(20, 66), Vector2(-4, 70), Vector2(-14, 60)]},
	{"name": "LanternBoat", "model": "res://assets/models/world/boat_lantern_a.glb", "speed": 0.35, "when": "night", "loop": true,
		"points": [Vector2(-22, 64), Vector2(0, 58), Vector2(24, 64), Vector2(0, 72), Vector2(-22, 64)]},
]
## The waterfall's lip and foot (world.md 4.1: the stream comes down from the mountain over the cliff).
const FALL_LIP: Vector3 = Vector3(STREAM_X, 10.6, -33.6)
const FALL_FOOT: Vector3 = Vector3(STREAM_X, WATER_LEVEL, -29.2)


func _terrain() -> WorldTerrain:
	return load(TERRAIN) as WorldTerrain


func _shape_backdrop(backdrop: WorldBackdrop) -> void:
	# (D800, the owner: "remove the sea in the far part, keep only the lake": the far mountains close the south too)
	backdrop.volcano = Vector4(320.0, -360.0, 250.0, 220.0)


func _ground_strips() -> Array[Vector2]:
	return [Vector2(-46.0, 46.0)]


## D166, the owner: "full ground grass": modelled grass patches over the whole farm.
func _grass_area() -> Rect2:
	return Rect2(-46, -46, 92, 92) if REAL_GRASS else super()


func _grass_count() -> int:
	return 27000 if REAL_GRASS else super()


## D1374 (the owner: "laggy, make it smooth"): the farm's grass was one block of ~9,500 tufts (567k triangles) drawn
## whole every frame; in 16 m tiles the camera culls what is off screen, and none is drawn past FARM_GRASS_RANGE.
const FARM_GRASS_TILE: float = 16.0
const FARM_GRASS_RANGE: float = 70.0


func _after_grass() -> void:
	for child: Node in get_children():
		var m := child as MultiMeshInstance3D
		if m == null or m.multimesh == null or m.multimesh.instance_count < 200 or m.has_meta(&"chunk_of"):
			continue
		var box: AABB = m.multimesh.get_aabb()
		if maxf(box.size.x, box.size.z) > FARM_GRASS_TILE * 1.5:
			MultiMeshChunks.split(m, FARM_GRASS_TILE, FARM_GRASS_RANGE)


## The stream (world.md 4.1): from the forest at the back down past the water wheel toward the market, a ribbon of
## the river's water with stones along its banks.
func _build_place() -> Array[Vector3]:
	if terrain != null:  # (the stream is cut into the land; it falls from the cliff behind the farm)
		var fall := Waterfall.new()
		fall.name = "Waterfall"
		fall.lip = FALL_LIP
		fall.foot = FALL_FOOT
		fall.width = 3.2
		add_child(fall)
		fall.build()
		var water_life := WaterLife.new()
		water_life.name = "WaterLife"
		water_life.place = self
		water_life.routes = BOAT_ROUTES
		add_child(water_life)
		return []
	var water := MeshInstance3D.new()
	water.name = "Stream"
	var surface := PlaneMesh.new()
	surface.size = Vector2(STREAM_WIDTH, 30.0)
	surface.subdivide_depth = 30
	water.mesh = surface
	var stream_material := ShaderMaterial.new()  # (the river's shader colours by depth: a stream on flat ground is all foam)
	stream_material.shader = ToonMaterials.TOON_SHADER
	stream_material.set_shader_parameter(&"albedo", Color(0.46, 0.68, 0.76))
	water.material_override = stream_material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = Vector3(STREAM_X, 0.03, 0.0)
	add_child(water)
	var bank := MultiMeshInstance3D.new()
	bank.name = "StreamStones"
	var stone := SphereMesh.new()
	stone.radius = 0.22
	stone.height = 0.24
	stone.radial_segments = 7
	stone.rings = 4
	var material := ShaderMaterial.new()
	material.shader = ToonMaterials.TOON_SHADER
	material.set_shader_parameter(&"albedo", Color(0.74, 0.72, 0.66))
	stone.surface_set_material(0, material)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = stone
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var at: Array[Transform3D] = []
	for i: int in 70:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var z: float = -14.5 + (i / 2) * 0.85 + rng.randf_range(-0.2, 0.2)
		var s: float = rng.randf_range(0.7, 1.4)
		at.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.3, s * 0.7, s)),
			Vector3(STREAM_X + side * (STREAM_WIDTH / 2.0 + rng.randf_range(-0.05, 0.15)), 0.02, z)))
	mm.instance_count = at.size()
	for i: int in at.size():
		mm.set_instance_transform(i, at[i])
	bank.multimesh = mm
	add_child(bank)
	return []


func _build_characters() -> void:
	life = FarmLife.new()
	life.name = "FarmLife"
	life.farm = self
	add_child(life)


## The farm's name over its signpost on the lane to the market.
func show_name(town_name: String) -> void:
	if layout == null:
		return
	for i: int in layout.pieces.size():
		var piece: PlacePiece = layout.pieces[i]
		if piece.model != null and piece.model.resource_path.contains("signpost") and i < piece_nodes.size():
			show_sign(NameScreen.sign_texts(town_name)[1], piece_nodes[i], 2.8)



# --- D216: the farm's boundary -------------------------------------------------------------------------------------
## The owner: "add fences around the farm to separate it from the outside". A wooden fence round the meadow's edge, at
## the foot of the hills, with a garden gate where the lane leaves at each end and gaps where the stream runs through.
## Part of the land (not a piece: it can't be picked up, and saves are untouched), merged into one model.
const BOUNDARY: Rect2 = Rect2(-42.5, -32.5, 84.0, 63.0)  # (x, z of the west-north corner; width, depth)
const BOUNDARY_FENCE: String = "res://assets/models/world/fence_wood_a.glb"
const BOUNDARY_GATE: String = "res://assets/models/world/gate_small_a.glb"
const BOUNDARY_SEGMENT: float = 2.0
const LANE_GAP: Vector2 = Vector2(16.6, 21.6)  # (z: where the lane leaves on the west and east)
const STREAM_GAP: Vector2 = Vector2(9.6, 14.4)  # (x: where the stream runs out north and south)


func _build_boundary() -> void:
	# D812 (the owner: "the farm has fences: after buying land, the fences update too"): the fence runs round the land
	# the player owns (the base land and each meadow bought), 1.5 m outside it; a side shared by two owned pieces has none
	var fence := load(BOUNDARY_FENCE) as PackedScene
	if fence == null:
		return
	var old: Node = get_node_or_null("Boundary")
	if old != null:
		remove_child(old)
		old.queue_free()
	var root := Node3D.new()
	root.name = "Boundary"
	add_child(root)
	var owned: Array[Rect2] = owned_land()
	var out: float = (BOUNDARY.size.x - FarmLandRules.FARM_RECT.size.x) / 2.0  # (1.5 m)
	var owns := func(pt: Vector2) -> bool:
		for r0: Rect2 in owned:
			if r0.has_point(pt):
				return true
		return false
	for r: Rect2 in owned:
		var g: Rect2 = r.grow(out)
		var x: float = g.position.x + BOUNDARY_SEGMENT / 2.0
		while x < g.end.x:  # (north and south sides)
			if x < STREAM_GAP.x or x > STREAM_GAP.y:
				for z: float in [g.position.y, g.end.y]:
					var beyond := Vector2(x, z + (-out if z == g.position.y else out))
					if not owns.call(beyond) and not owns.call(Vector2(x, z)):
						_boundary_piece(root, fence, Vector3(x, 0, z), 0.0)
			x += BOUNDARY_SEGMENT
		var z2: float = g.position.y + BOUNDARY_SEGMENT / 2.0
		while z2 < g.end.y:  # (west and east sides)
			if z2 < LANE_GAP.x or z2 > LANE_GAP.y:
				for xs: float in [g.position.x, g.end.x]:
					var beyond2 := Vector2(xs + (-out if xs == g.position.x else out), z2)
					if not owns.call(beyond2) and not owns.call(Vector2(xs, z2)):
						_boundary_piece(root, fence, Vector3(xs, 0, z2), 90.0)
			z2 += BOUNDARY_SEGMENT
	var gate := load(BOUNDARY_GATE) as PackedScene
	if gate != null:  # (the lane's gates: on the west side, and the east side where the land ends there)
		var lane_z: float = (LANE_GAP.x + LANE_GAP.y) / 2.0
		var east: float = -INF
		for r2: Rect2 in owned:
			if lane_z >= r2.position.y and lane_z <= r2.end.y:
				east = maxf(east, r2.end.x)
		for xs: float in [FarmLandRules.BASE_LAND.position.x - out, east + out]:
			if is_finite(xs):
				_boundary_piece(root, gate, Vector3(xs, 0, lane_z), 90.0)
	ToonMaterials.apply(root)
	MeshMerge.merge(root, true)  # (D955: every fence piece's parts together: ~320 pieces before, one a material now)


## D812: the farm land the player owns: the base land and each meadow bought.
func owned_land() -> Array[Rect2]:
	var out: Array[Rect2] = [FarmLandRules.BASE_LAND]
	if game != null:
		for a: Variant in game.farm_areas:
			if FarmLandRules.AREAS.has(String(a)):
				out.append(FarmLandRules.AREAS[String(a)][0] as Rect2)
	return out


## D812: after land is bought: the fence again, round what is owned now.
func refresh_boundary() -> void:
	_build_boundary()


func _boundary_piece(root: Node3D, scene: PackedScene, at: Vector3, yaw: float) -> void:
	if terrain != null:
		var h: float = terrain.height(at.x, at.z)
		if h < LookDev.WATER_LEVEL + 0.05:
			return  # (never in the water)
		# (D892, the owner: "the fence goes where the land reaches the lake": none along a shore, the water the edge)
		for d: Vector2 in [Vector2(5, 0), Vector2(-5, 0), Vector2(0, 5), Vector2(0, -5)]:
			if terrain.height(at.x + d.x, at.z + d.y) < LookDev.WATER_LEVEL:
				return
		at.y = h
	var n: Node3D = scene.instantiate()
	root.add_child(n)
	n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
