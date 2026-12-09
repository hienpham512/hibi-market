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
var _fish: Array[Node3D] = []
var _ways: Array[Vector4] = []  # per fish: x frequency, y frequency, phase, pace
var _time: float = 0.0
static var _koi_material: ShaderMaterial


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
		var count: int = int(ground.get_shader_parameter(&"hole_count")) if ground.get_shader_parameter(&"hole_count") != null else 0
		holes.resize(4)
		yaws.resize(4)
		if count < 4:
			holes[count] = Vector4(c.x, c.z, hx, hz)
			yaws[count] = yaw
			count += 1
		for i: int in 4:
			if holes[i] == null:
				holes[i] = Vector4.ZERO
			if yaws[i] == null:
				yaws[i] = 0.0
		ground.set_shader_parameter(&"holes", holes)
		ground.set_shader_parameter(&"hole_yaw", PackedFloat32Array(yaws))
		ground.set_shader_parameter(&"hole_count", count)
	position = area.position
	half = Vector2(absf(area.scale.x), absf(area.scale.z))
	var water := model.find_child("PondWater", true, false) as MeshInstance3D
	if water != null:
		var m := ShaderMaterial.new()
		m.shader = WATER_SHADER
		water.material_override = m
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _koi_material == null:
		_koi_material = ShaderMaterial.new()
		_koi_material.shader = KOI_SHADER
	var rng := RandomNumberGenerator.new()
	rng.seed = 181
	for i: int in COUNT:
		var scene := load(KOI[i % KOI.size()]) as PackedScene
		if scene == null:
			continue
		var f: Node3D = scene.instantiate()
		add_child(f)
		f.scale = Vector3.ONE * rng.randf_range(0.8, 1.45)  # (each koi its own size)
		for mi: Node in f.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = _koi_material
			(mi as MeshInstance3D).set_instance_shader_parameter(&"phase", rng.randf() * TAU)
		_fish.append(f)
		_ways.append(Vector4(rng.randf_range(0.11, 0.19), rng.randf_range(0.14, 0.24), rng.randf() * TAU, rng.randf_range(0.8, 1.25)))


func _process(delta: float) -> void:
	_time += delta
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
		for mi: Node in f.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).set_instance_shader_parameter(&"speed", clampf(pace * 2.2, 0.5, 1.8))


## Where a fish is at time t: a slow wandering loop inside the pond, deeper and shallower by turns.
func _at(w: Vector4, t: float) -> Vector3:
	var x: float = cos(t * w.x * TAU * 0.5 + w.z) * 0.85 + 0.15 * sin(t * 0.37 + w.z * 2.0)
	var z: float = sin(t * w.y * TAU * 0.5 + w.z * 1.3) * 0.85 + 0.15 * cos(t * 0.29 + w.z)
	var depth: float = 0.14 + 0.08 * sin(t * 0.3 + w.z)
	return Vector3(x * half.x, -depth, z * half.y)
