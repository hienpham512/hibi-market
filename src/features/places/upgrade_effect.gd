class_name UpgradeEffect
extends Node3D
## The moment a building goes up a level (the owner, 7 Dec: "each building and stall … look beautiful with light
## effect when upgraded"): the new building springs up, a soft golden pillar of light rises through it, a ring of
## light spreads on the ground, golden sparkles drift up, and a warm light swells and fades (about 2.5 s). Shown only
## after the level change is accepted (architecture rule 7).

const SHADER: Shader = preload("res://src/features/places/upgrade_glow.gdshader")
const SECONDS: float = 2.6

## The building's size (width, height, depth) to fit the effect to.
var size: Vector3 = Vector3(3, 4, 3)
var building: Node3D

var _pillar: MeshInstance3D
var _ring: MeshInstance3D
var _light: OmniLight3D
var _time: float = 0.0


func _ready() -> void:
	var radius: float = maxf(size.x, size.z) * 0.5
	_pillar = MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = radius * 0.9
	tube.bottom_radius = radius * 0.75
	tube.height = size.y * 2.2
	tube.cap_top = false
	tube.cap_bottom = false
	_pillar.mesh = tube
	_pillar.position.y = tube.height / 2.0
	_pillar.material_override = _glow(false)
	_pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pillar)
	_ring = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.4
	_ring.mesh = plane
	_ring.position.y = 0.06
	_ring.material_override = _glow(true)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.78, 0.45)
	_light.omni_range = radius * 4.0
	_light.position.y = size.y * 0.6
	_light.shadow_enabled = false
	add_child(_light)
	var sparkles := CPUParticles3D.new()
	sparkles.amount = 70
	sparkles.lifetime = 2.2
	sparkles.one_shot = true
	sparkles.explosiveness = 0.55
	sparkles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparkles.emission_box_extents = Vector3(size.x * 0.5, 0.3, size.z * 0.5)
	sparkles.direction = Vector3.UP
	sparkles.spread = 18.0
	sparkles.initial_velocity_min = 1.2
	sparkles.initial_velocity_max = 2.8
	sparkles.gravity = Vector3(0, 0.25, 0)
	sparkles.scale_amount_min = 0.06
	sparkles.scale_amount_max = 0.14
	var quad := QuadMesh.new()
	var dot := StandardMaterial3D.new()
	dot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dot.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dot.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dot.vertex_color_use_as_albedo = true
	dot.albedo_texture = Waterfall._soft_dot()
	quad.material = dot
	sparkles.mesh = quad
	var colours := Gradient.new()
	colours.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
	colours.set_color(1, Color(1.0, 0.7, 0.35, 0.0))
	sparkles.color_ramp = colours
	add_child(sparkles)
	sparkles.emitting = true
	if building != null:
		_base = building.scale  # (D566: its fitted size: the spring settles there, not at 1)
		building.scale = Vector3(0.82, 0.6, 0.82) * _base


## D566 (the owner: "after an upgrade the size is still too big"): the building's scale before the effect (D564's fit
## to its footprint); the effect used to end at 1, undoing the fit.
var _base: Vector3 = Vector3.ONE


func _process(delta: float) -> void:
	_time += delta
	var t: float = _time / SECONDS
	if t >= 1.0:
		if building != null and is_instance_valid(building):
			building.scale = _base
		queue_free()
		return
	var swell: float = sin(minf(t * 2.2, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.55, 1.0, t))
	(_pillar.material_override as ShaderMaterial).set_shader_parameter(&"fade", swell)
	_pillar.scale = Vector3(1.0 + t * 0.3, 1.0, 1.0 + t * 0.3)
	(_ring.material_override as ShaderMaterial).set_shader_parameter(&"fade", 1.0 - t)
	_ring.scale = Vector3.ONE * (0.4 + t * 1.4)
	_light.light_energy = 3.0 * swell
	if building != null and is_instance_valid(building):  # (springs up: grows past its size and settles)
		var s: float = minf(t / 0.35, 1.0)
		var spring: float = 1.0 + 0.08 * sin(s * PI) * (1.0 - s * 0.3)
		building.scale = (Vector3(lerpf(0.82, 1.0, s), lerpf(0.6, 1.0, ease(s, 0.4)), lerpf(0.82, 1.0, s)) * spring if s < 1.0 else Vector3.ONE) * _base


func _glow(is_ring: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"ring", is_ring)
	return m
