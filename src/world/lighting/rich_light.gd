class_name RichLight
extends Node
## The lighting upgrade (D111, art bible "Light is the star"): soft stylized-realistic light over the hand-painted
## look. Bounce light (screen-space indirect light: nothing goes black, warm wood lights the ground beside it), deeper
## soft ambient occlusion in corners and under eaves, bloom on lanterns and glowing shoji, a night grade of warm
## lantern light against deep teal shadows, real lantern light pools around the shops near the camera (a pool of
## lights moved to the nearest glowing parts). No depth-of-field blur: the owner, 9 Dec, wants the whole view sharp.
## Forward+ only; `enabled` false gives the old look (a before/after comparison).

## The lights moved around the shops near the camera (on top of DayLighting's few fixed lantern lights).
const POOL: int = 32  # (D227, the owner: "keep the lights on even when the camera isn't there": more lights, held)
const POOL_REACH: float = 45.0  # (close in; it grows as the camera pulls back: D125)
const POOL_FADE: float = 3.0  # (a light comes on or goes out over a third of a second, never pops)
## Every glowing part beyond the pool still lights its ground: a soft warm disc (ground_glow.gdshader), at any zoom.
const GROUND_GLOW_SHADER: Shader = preload("res://src/world/lighting/ground_glow.gdshader")
const GROUND_GLOW_SIZE: float = 4.2
const GROUND_GLOW_MAX: int = 600
const POOL_ENERGY: float = 1.9
const POOL_RANGE: float = 5.0
const CHECK: float = 0.4

static var enabled: bool = true

var place: PlaceBase
var _pool: Array[OmniLight3D] = []
var _target_energy: float = 0.0
var _check: float = 0.0
var _on: bool = false
var _discs: MultiMeshInstance3D
var _disc_points: Array[Vector3] = []
var _disc_source: int = -1


func _ready() -> void:
	for i: int in POOL:
		var light := OmniLight3D.new()
		light.name = "PoolLantern%d" % i
		light.light_color = Color(1.0, 0.62, 0.34)
		light.omni_range = POOL_RANGE
		light.omni_attenuation = 1.4
		light.shadow_enabled = false
		light.light_volumetric_fog_energy = 1.5
		light.visible = false
		add_child(light)
		_pool.append(light)
	_discs = MultiMeshInstance3D.new()
	_discs.name = "GroundGlow"
	_discs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var quad := PlaneMesh.new()
	quad.size = Vector2(GROUND_GLOW_SIZE, GROUND_GLOW_SIZE)
	var mat := ShaderMaterial.new()
	mat.shader = GROUND_GLOW_SHADER
	quad.material = mat
	mm.mesh = quad
	_discs.multimesh = mm
	_discs.visible = false
	add_child(_discs)
	_switch(enabled)


func _process(delta: float) -> void:
	if enabled != _on:
		_switch(enabled)
	if not _on or place == null or place.camera == null:
		return
	for light: OmniLight3D in _pool:  # (D227: each light fades toward on (its lantern held) or off)
		var goal: float = _target_energy if light.has_meta(&"at") else 0.0  # (D239: has_meta; a get_meta default of null still errors)
		light.light_energy = move_toward(light.light_energy, goal, maxf(_target_energy, 0.1) * POOL_FADE * delta)
		light.visible = light.light_energy > 0.01
	_check -= delta
	if _check > 0.0:
		return
	_check = CHECK
	_move_pool()


## Turns the upgrade on or off (the environment, the night grade, the pool).
func _switch(on: bool) -> void:
	_on = on
	var env: Environment = place.world_environment.environment if place != null and place.world_environment != null else null
	if env != null:
		apply_environment(env, on)
	if place != null and place.lighting != null:
		place.lighting.rich = on
		place.lighting.apply_now()
	if not on:
		for light: OmniLight3D in _pool:
			light.visible = false
		if _discs != null:
			_discs.visible = false


## Half-resolution, low-quality screen-space light (D120: the owner asked for a lighter game).
static func _light_quality() -> void:
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 4, 50.0, 300.0)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2, 50.0, 300.0)


## The environment's steady settings for the rich look (the hour's changes are DayLighting's: its night grade).
static func apply_environment(env: Environment, on: bool) -> void:
	_light_quality()
	env.ssil_enabled = on and GraphicsQuality.bounce_light()  # (bounce light; D215: on High only)
	env.ssao_enabled = GraphicsQuality.corner_shade()  # (D400: the soft corner shade on High only)
	env.ssil_radius = 3.0
	env.ssil_intensity = 1.1
	env.ssil_sharpness = 0.9
	env.ssil_normal_rejection = 1.0
	env.ssao_radius = 0.9 if on else 0.6
	env.ssao_intensity = 2.1 if on else 1.2  # (D138: deeper contact shade in corners and under eaves)
	env.ssao_power = 1.6 if on else 1.5
	env.ssao_detail = 0.6
	env.ssao_light_affect = 0.15 if on else 0.0
	env.glow_enabled = true
	env.glow_normalized = on
	for level: int in 7:  # (a wider, softer bloom: the middle and large levels)
		env.set_glow_level(level, (1.0 if level in [2, 3, 4, 5] else 0.0) if on else (1.0 if level in [2, 4] else 0.0))
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN if on else Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.volumetric_fog_enabled = false
	# (filmic contrast: deep shadows, warm highlights that roll off softly instead of clipping)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC if on else Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0 if on else 1.0
	env.tonemap_white = 4.0 if on else 1.0


## Puts the pool's lights on the glowing parts (lanterns, shoji, lit counters) nearest the camera's pivot.
func _move_pool() -> void:
	var glow: float = place.lighting.current.lantern_glow if place.lighting != null and place.lighting.current != null else 0.0
	if glow <= 0.01:
		for light: OmniLight3D in _pool:
			light.set_meta(&"at", null)  # (they fade out: _process)
		_target_energy = 0.0
		_discs.visible = false
		return
	var at: Vector3 = place.camera.target_position
	var reach: float = lerpf(POOL_REACH, POOL_REACH * 3.0, clampf(place.camera.target_zoom, 0.0, 1.0))  # (wider when far out)
	var near: Array[Vector3] = []
	var every: Array[Vector3] = []
	for node: Variant in place.glow_points.keys():
		if not is_instance_valid(node) or not (node as Node3D).is_inside_tree():
			place.glow_points.erase(node)
			continue
		var xf: Transform3D = (node as Node3D).global_transform  # (polish-02 #5: points in the node's own space)
		for lp: Vector3 in place.glow_points[node]:
			var p: Vector3 = xf * lp
			every.append(p)
			if Vector2(p.x - at.x, p.z - at.z).length() < reach:
				near.append(p)
	near = LookDev.merge_points(near, 1.2)
	var sig: int = hash(every)  # (#5: merged again when the lanterns change or move)
	if sig != _disc_source:
		_disc_source = sig
		_disc_points = LookDev.merge_points(every, 1.5)
	_lay_discs(_disc_points, glow)
	near.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(at) < b.distance_squared_to(at))
	near = near.slice(0, _pool.size())
	# (D227: each light keeps its lantern while that lantern stays among the nearest: no shuffling as the camera moves)
	var wanted: Dictionary = {}
	for p: Vector3 in near:
		wanted[p] = true
	var free: Array[OmniLight3D] = []
	for light: OmniLight3D in _pool:
		var held: Variant = light.get_meta(&"at") if light.has_meta(&"at") else null
		if held != null and wanted.has(held):
			wanted.erase(held)
		else:
			light.set_meta(&"at", null)
			free.append(light)
	for p: Variant in wanted:
		if free.is_empty():
			break
		var light: OmniLight3D = free.pop_back()
		light.set_meta(&"at", p)
		light.global_position = (p as Vector3) + Vector3(0, -0.15, 0)
		light.light_energy = 0.0
	_target_energy = POOL_ENERGY * (1.7 if ToonMaterials.soft_world else 1.0) * glow * (1.0 + place.lighting.lantern_boost * DayLighting.LANTERN_BOOST_LIGHT)


## The warm discs on the ground under every glowing part (D125), brighter as the night deepens.
func _lay_discs(points: Array[Vector3], glow: float) -> void:
	var mm: MultiMesh = _discs.multimesh
	var n: int = mini(points.size(), GROUND_GLOW_MAX)
	if mm.instance_count != n:
		mm.instance_count = n
	var ground: Callable = place.camera.ground_height
	for i: int in n:
		var p: Vector3 = points[i]
		var y: float = float(ground.call(p.x, p.z)) if ground.is_valid() else p.y - 1.4
		y = minf(y, p.y - 0.2) + 0.06
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x, y, p.z)))
		mm.set_instance_custom_data(i, Color(clampf(glow, 0.0, 1.0), 0, 0, 0))
	_discs.visible = n > 0
