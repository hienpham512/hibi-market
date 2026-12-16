class_name RiverLife
extends Node3D
## D186, life in a place's rivers and lakes (the owner: "clear and see-through like the fish pond, with fish, water
## animals, plants, lotus"): read from the terrain's depth below the water's level,
##   - koi wandering slow loops in the deeper water, each its own size, depth and pace;
##   - lotus clumps in the shallows by the banks (each a different clump, turned and sized its own way), their pads
##     bobbing and their flowers swaying;
##   - waterweed on the bed, swaying;
##   - spot-billed ducks paddling slow loops near the banks, bobbing.

const KOI: Array[String] = ["res://assets/models/world/koi_a.glb", "res://assets/models/world/koi_b.glb", "res://assets/models/world/koi_c.glb"]
const LOTUS: Array[String] = ["res://assets/models/world/lotus_cluster_a.glb", "res://assets/models/world/lotus_cluster_b.glb",
	"res://assets/models/world/lotus_cluster_c.glb"]
const WEEDS: Array[String] = ["res://assets/models/world/weed_clump_a.glb", "res://assets/models/world/weed_clump_b.glb"]
const DUCK: String = "res://assets/models/animals/mallard_a.glb"  # (D700: the owner's mallard, not the old blob duck)
## Polish-02 #35 (the owner: "the right water for the right life: no koi in the sea; lotus only in fresh water; sea
## plants"): the sea has its own fish and weed, and wakame drying on racks along its beach.
const SEA_FISH: Array[String] = ["res://assets/models/world/sea_tai_a.glb", "res://assets/models/world/sea_aji_a.glb"]
const SEA_WEED: Array[String] = ["res://assets/models/world/sea_kelp_a.glb", "res://assets/models/world/sea_eelgrass_a.glb",
	"res://assets/models/world/sea_eelgrass_a.glb"]
const WAKAME_RACK: String = "res://assets/models/world/wakame_rack_a.glb"
const KOI_SHADER: Shader = preload("res://src/world/water/koi_swim.gdshader")

var terrain: WorldTerrain
var water_level: float = -0.75
var fish_count: int = 90  # (D210, the owner: "there should be fish in the market's rivers and lake": more, nearer)
var lotus_count: int = 28
var weed_count: int = 120
var duck_count: int = 10
var sea_fish_count: int = 40
var sea_weed_count: int = 26
var rack_count: int = 4
var lotus_spots: Array[Vector3] = []  # (where the lotus clumps are: for the captures)
var fish_spots: Array[Vector3] = []
var _swimmers: Array = []  # [node, anchor (Vector3), radius, Vector4 ways, float depth, bool duck]
var _time: float = 0.0
var _koi_material: ShaderMaterial


func _ready() -> void:
	if terrain == null:
		return
	_koi_material = ShaderMaterial.new()
	_koi_material.shader = KOI_SHADER
	var rng := RandomNumberGenerator.new()
	rng.seed = 186
	var x0: float = terrain.centre.x - terrain.size.x / 2.0
	var z0: float = terrain.centre.y - terrain.size.y / 2.0
	var placed: Array[Vector3] = []
	var lotus_n: int = 0
	var weed_n: int = 0
	var fish_n: int = 0
	var duck_n: int = 0
	var sea_fish_n: int = 0
	var sea_weed_n: int = 0
	var rack_n: int = 0
	var racks: Array[Vector3] = []
	for attempt: int in 120000:
		if lotus_n >= lotus_count and weed_n >= weed_count and fish_n >= fish_count and duck_n >= duck_count \
				and sea_fish_n >= sea_fish_count and sea_weed_n >= sea_weed_count and rack_n >= rack_count:
			break
		var x: float = x0 + rng.randf() * terrain.size.x
		var z: float = z0 + rng.randf() * terrain.size.y
		var depth: float = water_level - terrain.height(x, z)
		if depth <= 0.05:
			# (#35: on the sea's beach, a few wakame racks drying the catch, each facing the water)
			if rack_n < rack_count and depth > -0.9 and terrain.on_sea_beach(x, z) and _near_shore(x, z, 3.0) and _clear(racks, x, z, 14.0):
				_place_plant(WAKAME_RACK, Vector3(x, terrain.height(x, z), z), 1.0, rng)
				racks.append(Vector3(x, 0, z))
				rack_n += 1
			continue
		if terrain.in_sea(x, z):  # (#35: the sea's own life only: kelp and eelgrass, sea bream and horse mackerel)
			if sea_weed_n < sea_weed_count and depth > 0.4 and depth < 2.6 and _near_shore(x, z, 14.0) and _clear(placed, x, z, 3.0):
				_place_plant(SEA_WEED[sea_weed_n % SEA_WEED.size()], Vector3(x, terrain.height(x, z), z),
					rng.randf_range(0.5, 0.8) if sea_weed_n % SEA_WEED.size() == 0 else rng.randf_range(0.9, 1.4), rng)
				placed.append(Vector3(x, 0, z))
				sea_weed_n += 1
			elif sea_fish_n < sea_fish_count and depth > 0.7 and _near_shore(x, z, 16.0):
				_add_swimmer(SEA_FISH[sea_fish_n % SEA_FISH.size()], Vector3(x, water_level, z), rng.randf_range(1.5, 3.2), rng,
					-rng.randf_range(0.2, 0.45), false)
				fish_spots.append(Vector3(x, water_level, z))
				sea_fish_n += 1
			continue
		if lotus_n < lotus_count and depth > 0.12 and depth < 0.7 and _near_shore(x, z, 2.5) and _clear(placed, x, z, 2.6):
			_place_plant(LOTUS[lotus_n % LOTUS.size()], Vector3(x, water_level, z), rng.randf_range(0.8, 1.35), rng)
			placed.append(Vector3(x, 0, z))
			lotus_spots.append(Vector3(x, water_level, z))
			lotus_n += 1
		elif weed_n < weed_count and depth > 0.3 and depth < 1.6:
			_place_plant(WEEDS[weed_n % WEEDS.size()], Vector3(x, terrain.height(x, z), z), rng.randf_range(0.8, 1.6), rng)
			weed_n += 1
		elif fish_n < fish_count and depth > 0.45 and _deep_around(x, z, 1.4, 0.3) and _near_shore(x, z, 9.0):
			# (D210: where the camera looks, by the banks, just under the surface: seen through the clear water)
			_add_swimmer(KOI[fish_n % KOI.size()], Vector3(x, water_level, z), rng.randf_range(1.2, 2.6), rng, -rng.randf_range(0.12, 0.28), false)
			fish_spots.append(Vector3(x, water_level, z))
			fish_n += 1
		elif duck_n < duck_count and depth > 0.3 and _near_shore(x, z, 4.0) and _deep_around(x, z, 2.5, 0.2):
			_add_swimmer(DUCK, Vector3(x, water_level, z), rng.randf_range(1.5, 3.5), rng, 0.0, true)
			duck_n += 1


func _near_shore(x: float, z: float, r: float) -> bool:
	for i: int in 8:
		var a: float = i * TAU / 8.0
		if water_level - terrain.height(x + cos(a) * r, z + sin(a) * r) < 0.02:
			return true
	return false


func _deep_around(x: float, z: float, r: float, need: float) -> bool:
	for i: int in 8:
		var a: float = i * TAU / 8.0
		if water_level - terrain.height(x + cos(a) * r, z + sin(a) * r) < need:
			return false
	return true


func _clear(placed: Array[Vector3], x: float, z: float, gap: float) -> bool:
	for p: Vector3 in placed:
		if Vector2(p.x - x, p.z - z).length() < gap:
			return false
	return true


## D456: water plants (weed, lotus, kelp: every leaf its own mesh, for their sway) are drawn up to this far from the
## camera (the market's camera reaches 88 m: further, they are a few green pixels on the water).
const PLANT_RANGE: float = 60.0


func _place_plant(path: String, at: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	var scene := load(path) as PackedScene
	if scene == null:
		return
	var n: Node3D = scene.instantiate()
	add_child(n)
	n.position = at
	n.rotation.y = rng.randf() * TAU
	n.scale = Vector3.ONE * s
	ToonMaterials.apply(n)
	# D955 (the owner: "do the mesh merging too"): a plant was every leaf its own mesh, moved one by one for its sway
	# (a lotus cluster 170-352 meshes: ~7,300 of the market's 12,300 pieces drawn): now its leaves sway in the shader
	# (the toon shader's wind, by height: pads on the water barely, flowers and weeds more) and the plant is joined into
	# one mesh per material
	var sway: float = SWAY_WEED if path.contains("weed") or path.contains("kelp") or path.contains("eelgrass") else SWAY_LOTUS
	for g0: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := g0 as MeshInstance3D
		if mi.mesh == null:
			continue
		for si: int in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(si)
			if m is ShaderMaterial:
				mi.set_surface_override_material(si, _swaying(m as ShaderMaterial, sway))
	MeshMerge.merge(n)
	for g: Node in n.find_children("*", "GeometryInstance3D", true, false):  # (D215: water plants cast no shadow)
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(g as GeometryInstance3D).visibility_range_end = PLANT_RANGE  # (D456)


## D955: how much a river plant sways in the shader's wind.
const SWAY_LOTUS: float = 0.035
const SWAY_WEED: float = 0.08
static var _sway_copies: Dictionary = {}  # "material id|amount" -> its swaying copy, shared by every plant


static func _swaying(m: ShaderMaterial, amount: float) -> ShaderMaterial:
	var key: String = "%d|%s" % [m.get_instance_id(), amount]
	if not _sway_copies.has(key):
		var copy := m.duplicate() as ShaderMaterial
		copy.set_shader_parameter(&"sway_amount", amount)
		_sway_copies[key] = copy
	return _sway_copies[key]


func _add_swimmer(path: String, anchor: Vector3, radius: float, rng: RandomNumberGenerator, depth: float, is_duck: bool) -> void:
	var scene := load(path) as PackedScene
	if scene == null:
		return
	var f: Node3D = scene.instantiate()
	add_child(f)
	f.scale = Vector3.ONE * (rng.randf_range(0.85, 1.15) if is_duck else rng.randf_range(1.4, 2.4))  # (koi a bit bigger: D210)
	if is_duck:
		ToonMaterials.apply(f)
	else:
		for mi: Node in f.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = _koi_material
		# (D957: a koi's 7 parts (body, fins, eyes) one mesh: 90 koi were ~630 pieces drawn; the swim is in the shader, by
		# the vertex's place along the body, the same in the joined mesh)
		MeshMerge.merge(f)
		var phase: float = rng.randf() * TAU
		for mi2: Node in f.find_children("*", "MeshInstance3D", true, false):
			if (mi2 as MeshInstance3D).material_override == null and (mi2 as MeshInstance3D).mesh != null \
					and (mi2 as MeshInstance3D).mesh.surface_get_material(0) == null:
				(mi2 as MeshInstance3D).material_override = _koi_material
			(mi2 as MeshInstance3D).set_instance_shader_parameter(&"phase", phase)
	var ways := Vector4(rng.randf_range(0.05, 0.11), rng.randf_range(0.07, 0.13), rng.randf() * TAU, rng.randf_range(0.7, 1.2))
	# (D953: its meshes found once, not every frame)
	_swimmers.append([f, anchor, radius, ways, depth, is_duck, [] if is_duck else f.find_children("*", "MeshInstance3D", true, false)])


func _process(delta: float) -> void:
	_time += delta
	for s: Array in _swimmers:
		var f: Node3D = s[0]
		var anchor: Vector3 = s[1]
		var radius: float = s[2]
		var w: Vector4 = s[3]
		var depth: float = s[4]
		var is_duck: bool = s[5]
		var t: float = _time * w.w
		var p: Vector3 = _at(anchor, radius, w, t, depth, is_duck)
		var ahead: Vector3 = _at(anchor, radius, w, t + 0.1, depth, is_duck)
		f.position = p
		var d: Vector3 = ahead - p
		if Vector2(d.x, d.z).length() > 0.0001:
			f.rotation.y = lerp_angle(f.rotation.y, atan2(-d.z, d.x), minf(1.0, delta * 3.0))
		if is_duck:
			f.rotation.x = sin(_time * 1.7 + w.z) * 0.04
		else:
			var pace: float = d.length() / 0.1
			for mi: Node in (s[6] as Array):
				(mi as MeshInstance3D).set_instance_shader_parameter(&"speed", clampf(pace * 1.6, 0.5, 1.8))


func _at(anchor: Vector3, radius: float, w: Vector4, t: float, depth: float, is_duck: bool) -> Vector3:
	var x: float = cos(t * w.x * TAU + w.z) * radius
	var z: float = sin(t * w.y * TAU + w.z * 1.3) * radius * 0.8
	var y: float = anchor.y + (sin(t * 1.6 + w.z) * 0.012 if is_duck else depth + 0.08 * sin(t * 0.3 + w.z))
	return Vector3(anchor.x + x, y, anchor.z + z)
