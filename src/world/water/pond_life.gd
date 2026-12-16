class_name PondLife
extends Node3D
## D181, a real fish pond's life (the owner: "fish swimming around"): koi swimming slow wandering loops under the water
## of a pond model, each its own pattern, size, depth and pace, bending as they swim; and the pond's water given the
## clear pond water. Added to any model with a "PondArea" (an empty: its scale the swimming half sizes) by PlaceBase.

const KOI: Array[String] = ["res://assets/models/world/koi_a.glb", "res://assets/models/world/koi_b.glb", "res://assets/models/world/koi_c.glb"]
const WATER_SHADER: Shader = preload("res://src/world/water/pond_water.gdshader")
const KOI_SHADER: Shader = preload("res://src/world/water/koi_swim.gdshader")
const COUNT: int = 11

var half: Vector2 = Vector2(1.8, 1.4)
## D181 (the owner: "add animation to the lotus and the plants under the water"): the pond's plants, each moved in its
## own time: [node, rest transform, pivot (parent space), kind, phase]. Kinds: 0 a floating pad (bobs, turns a little),
## 1 something on a stalk (sways from where the stalk meets the water), 2 a weed (sways from the bed, slower, wider).
var _plants: Array = []
var _fish: Array[Node3D] = []
var _ways: Array[Vector4] = []  # per fish: x frequency, y frequency, phase, pace
var _time: float = 0.0
static var _koi_material: ShaderMaterial


var _hole: int = -1
var _ground: ShaderMaterial
var _model: Node3D


## D742 (the owner: "moving the fish pond, its water stays: whatever is attached moves with it"): the hole in the ground
## over the pond's bed put where its model stands now.
func moved() -> void:
	if _hole < 0 or _ground == null or _model == null or not is_instance_valid(_model):
		return
	var water_mesh := _model.find_child("PondWater", true, false) as MeshInstance3D
	if water_mesh == null:
		return
	var box: AABB = water_mesh.global_transform * water_mesh.get_aabb()
	var c: Vector3 = box.get_center()
	var basis_x: Vector3 = _model.global_transform.basis.x.normalized()
	var holes: Array = _ground.get_shader_parameter(&"holes")
	var yaws: PackedFloat32Array = _ground.get_shader_parameter(&"hole_yaw")
	var h: Vector4 = holes[_hole]
	holes[_hole] = Vector4(c.x, c.z, h.z, h.w)
	yaws[_hole] = atan2(-basis_x.z, basis_x.x)
	_ground.set_shader_parameter(&"holes", holes)
	_ground.set_shader_parameter(&"hole_yaw", yaws)


## Sets the pond up from its model's PondArea and PondWater.
func setup(model: Node3D, ground: ShaderMaterial = null) -> void:
	var area := model.find_child("PondArea", true, false) as Node3D
	if area == null:
		return
	var water_mesh := model.find_child("PondWater", true, false) as MeshInstance3D
	if ground != null and water_mesh != null:  # (a hole in the ground over the pond's bed)
		var box: AABB = water_mesh.global_transform * water_mesh.get_aabb()
		var c: Vector3 = box.get_center()
		var basis_x: Vector3 = model.global_transform.basis.x.normalized()
		var yaw: float = atan2(-basis_x.z, basis_x.x)
		var hx: float = water_mesh.get_aabb().size.x * 0.5 * model.global_transform.basis.get_scale().x * 0.97
		var hz: float = water_mesh.get_aabb().size.z * 0.5 * model.global_transform.basis.get_scale().z * 0.97
		var holes: Array = ground.get_shader_parameter(&"holes") if ground.get_shader_parameter(&"holes") != null else []
		var yaws: Array = ground.get_shader_parameter(&"hole_yaw") if ground.get_shader_parameter(&"hole_yaw") != null else []
		var hole_n: int = int(ground.get_shader_parameter(&"hole_count")) if ground.get_shader_parameter(&"hole_count") != null else 0
		holes.resize(4)
		yaws.resize(4)
		if hole_n < 4:
			holes[hole_n] = Vector4(c.x, c.z, hx, hz)
			yaws[hole_n] = yaw
			_hole = hole_n  # (D742: which hole is this pond's: moved with it)
			_ground = ground
			_model = model
			hole_n += 1
		for i: int in 4:
			if holes[i] == null:
				holes[i] = Vector4.ZERO
			if yaws[i] == null:
				yaws[i] = 0.0
		ground.set_shader_parameter(&"holes", holes)
		ground.set_shader_parameter(&"hole_yaw", PackedFloat32Array(yaws))
		ground.set_shader_parameter(&"hole_count", hole_n)
	position = area.position
	half = Vector2(absf(area.scale.x), absf(area.scale.z))
	var water := model.find_child("PondWater", true, false) as MeshInstance3D
	if water != null:
		var m := ShaderMaterial.new()
		m.shader = WATER_SHADER
		water.material_override = m
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gather_plants(model, area.position.y)
	_watch_screen(model)
	if _koi_material == null:
		_koi_material = ShaderMaterial.new()
		_koi_material.shader = KOI_SHADER
	var rng := RandomNumberGenerator.new()
	rng.seed = 181
	var count: int = clampi(int(round(half.x * half.y * 1.2)), 3, COUNT)  # (D445: a small pond, a few koi)
	for i: int in count:
		var scene := load(KOI[i % KOI.size()]) as PackedScene
		if scene == null:
			continue
		var f: Node3D = scene.instantiate()
		add_child(f)
		f.scale = Vector3.ONE * rng.randf_range(0.8, 1.45)  # (each koi its own size)
		for mi: Node in f.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = _koi_material
		MeshMerge.merge(f)  # (D957: its 7 parts one mesh)
		var phase: float = rng.randf() * TAU
		for mi2: Node in f.find_children("*", "MeshInstance3D", true, false):
			(mi2 as MeshInstance3D).set_instance_shader_parameter(&"phase", phase)
		_fish.append(f)
		_fish_meshes.append(f.find_children("*", "MeshInstance3D", true, false))  # (D456: found once, not every frame)
		_ways.append(Vector4(rng.randf_range(0.11, 0.19), rng.randf_range(0.14, 0.24), rng.randf() * TAU, rng.randf_range(0.8, 1.25)))


## D186: only the plants of a model move (a lotus clump or weeds in a river), no water, no koi.
func animate_only(model: Node3D, water_y: float) -> void:
	_gather_plants(model, water_y)
	_watch_screen(model)


## D456 (the owner 13 Dec: "laggy with many decorations…"): 180 ponds and river plants each moved every frame cost
## ~3 ms: they move only while on screen, every other frame (the time between kept).
var _fish_meshes: Array = []
var _seen: bool = true
var _skip: bool = false
var _held: float = 0.0


func _watch_screen(model: Node3D) -> void:
	var box := AABB()
	var first: bool = true
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var b: AABB = model.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		box = AABB(Vector3(-half.x, -0.5, -half.y), Vector3(half.x * 2.0, 1.5, half.y * 2.0))
	var eye := VisibleOnScreenNotifier3D.new()
	eye.aabb = box.grow(0.5)
	eye.screen_entered.connect(func() -> void: _seen = true)
	eye.screen_exited.connect(func() -> void: _seen = false)
	model.add_child.call_deferred(eye)
	_seen = false


func _gather_plants(model: Node3D, water_y: float) -> void:
	var groups: Dictionary = {}  # stalk group name -> nodes
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var nm := String(mi.name)
		var box: AABB = mi.transform * mi.get_aabb()
		if nm.begins_with("LotusPad"):
			_plants.append([mi, mi.transform, box.get_center(), 0, rng.randf() * TAU])
		elif nm.begins_with("Weed"):
			_plants.append([mi, mi.transform, Vector3(box.get_center().x, box.position.y, box.get_center().z), 2, rng.randf() * TAU])
		else:
			var key: String = ""
			for prefix: String in ["StandingLeaf", "LeafStalk", "Bud", "Lotus", "Scroll", "FunnelStalk", "Funnel", "SeedStalk", "SeedHead", "SeedHole"]:
				if nm.begins_with(prefix):
					var rest: String = nm.substr(prefix.length())
					var digits: String = ""
					for ch: String in rest:
						if ch >= "0" and ch <= "9":
							digits += ch
						else:
							break
					if not digits.is_empty():
						key = ("Leaf" if prefix in ["StandingLeaf", "LeafStalk"] else ("Funnel" if prefix.begins_with("Funnel") else ("Seed" if prefix.begins_with("Seed") else prefix))) + digits
					break
			if key.is_empty():
				continue
			if not groups.has(key):
				groups[key] = []
			(groups[key] as Array).append(mi)
	for key: String in groups:
		var nodes: Array = groups[key]
		var centre := Vector3.ZERO
		for mi: MeshInstance3D in nodes:
			centre += (mi.transform * mi.get_aabb()).get_center()
		centre /= nodes.size()
		var pivot := Vector3(centre.x, water_y, centre.z)
		var ph: float = rng.randf() * TAU
		for mi: MeshInstance3D in nodes:
			_plants.append([mi, mi.transform, pivot, 1, ph])


func _move_plants() -> void:
	for p: Array in _plants:
		var mi: MeshInstance3D = p[0]
		var rest: Transform3D = p[1]
		var pivot: Vector3 = p[2]
		var kind: int = p[3]
		var ph: float = p[4]
		var t: float = _time
		var r: Transform3D
		if kind == 0:  # (a pad bobbing on the little waves, turning a touch)
			r = Transform3D(Basis.from_euler(Vector3(sin(t * 0.9 + ph) * 0.03, sin(t * 0.21 + ph) * 0.06, cos(t * 0.8 + ph) * 0.03)),
				Vector3(0, sin(t * 1.1 + ph) * 0.008, 0))
		elif kind == 1:  # (a flower, bud or standing leaf swaying on its stalk)
			r = Transform3D(Basis.from_euler(Vector3(sin(t * 0.85 + ph) * 0.045, 0.0, cos(t * 0.7 + ph * 1.3) * 0.045)), Vector3.ZERO)
		else:  # (a weed swaying in the water, slow and wide)
			r = Transform3D(Basis.from_euler(Vector3(sin(t * 0.55 + ph) * 0.12, 0.0, cos(t * 0.45 + ph) * 0.12)), Vector3.ZERO)
		mi.transform = Transform3D(Basis(), pivot) * r * Transform3D(Basis(), -pivot) * rest


func _process(delta: float) -> void:
	_held += delta
	_skip = not _skip
	if not _seen or _skip:
		return
	delta = _held
	_held = 0.0
	_time += delta
	_move_plants()
	for i: int in _fish.size():
		var w: Vector4 = _ways[i]
		var t: float = _time * w.w
		var p: Vector3 = _at(w, t)
		var ahead: Vector3 = _at(w, t + 0.08)
		var f: Node3D = _fish[i]
		f.position = p
		var d: Vector3 = ahead - p
		if d.length() > 0.0001:
			f.rotation.y = lerp_angle(f.rotation.y, atan2(-d.z, d.x), minf(1.0, delta * 4.0))
		var pace: float = d.length() / 0.08
		for mi: Node in _fish_meshes[i]:
			(mi as MeshInstance3D).set_instance_shader_parameter(&"speed", clampf(pace * 2.2, 0.5, 1.8))


## Where a fish is at time t: a slow wandering loop inside the pond, deeper and shallower by turns.
func _at(w: Vector4, t: float) -> Vector3:
	var x: float = cos(t * w.x * TAU * 0.5 + w.z) * 0.85 + 0.15 * sin(t * 0.37 + w.z * 2.0)
	var z: float = sin(t * w.y * TAU * 0.5 + w.z * 1.3) * 0.85 + 0.15 * cos(t * 0.29 + w.z)
	var depth: float = 0.14 + 0.08 * sin(t * 0.3 + w.z)
	return Vector3(x * half.x, -depth, z * half.y)
