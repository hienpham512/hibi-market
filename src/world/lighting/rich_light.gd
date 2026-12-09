class_name RichLight
extends Node
## The lighting upgrade (D111, art bible "Light is the star"): soft stylized-realistic light over the hand-painted
## look. Bounce light (screen-space indirect light: nothing goes black, warm wood lights the ground beside it), deeper
## soft ambient occlusion in corners and under eaves, bloom on lanterns and glowing shoji, a night grade of warm
## lantern light against deep teal shadows, real lantern light pools around the shops near the camera (a pool of
## lights moved to the nearest glowing parts), and a gentle tilt-shift blur at the top and bottom of the screen.
## Forward+ only; `enabled` false gives the old look (a before/after comparison).

## The lights moved around the shops near the camera (on top of DayLighting's few fixed lantern lights).
const POOL: int = 14
const POOL_REACH: float = 28.0
const POOL_ENERGY: float = 1.2
const POOL_RANGE: float = 4.2
const CHECK: float = 0.4
## The tilt-shift: sharp around the camera's pivot, soft nearer and farther.
const DOF_NEAR_MARGIN: float = 5.0
const DOF_FAR_MARGIN: float = 7.0
const DOF_AMOUNT: float = 0.07

static var enabled: bool = true

var place: PlaceBase
var _pool: Array[OmniLight3D] = []
var _check: float = 0.0
var _attributes: CameraAttributesPractical
var _on: bool = false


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
	_attributes = CameraAttributesPractical.new()
	_switch(enabled)


func _process(delta: float) -> void:
	if enabled != _on:
		_switch(enabled)
	if not _on or place == null or place.camera == null:
		return
	_tilt_shift()
	_check -= delta
	if _check > 0.0:
		return
	_check = CHECK
	_move_pool()


## Turns the upgrade on or off (the environment, the camera's blur, the night grade, the pool).
func _switch(on: bool) -> void:
	_on = on
	var env: Environment = place.world_environment.environment if place != null and place.world_environment != null else null
	if env != null:
		apply_environment(env, on)
	if place != null and place.lighting != null:
		place.lighting.rich = on
		place.lighting.apply_now()
	if place != null and place.camera != null and place.camera.camera != null:
		place.camera.camera.attributes = _attributes if on else null
	if not on:
		for light: OmniLight3D in _pool:
			light.visible = false


## The environment's steady settings for the rich look (the hour's changes are DayLighting's: its night grade).
static func apply_environment(env: Environment, on: bool) -> void:
	env.ssil_enabled = on  # (bounce light)
	env.ssil_radius = 3.0
	env.ssil_intensity = 1.1
	env.ssil_sharpness = 0.9
	env.ssil_normal_rejection = 1.0
	env.ssao_radius = 0.9 if on else 0.6
	env.ssao_intensity = 1.6 if on else 1.2
	env.ssao_power = 1.4 if on else 1.5
	env.ssao_detail = 0.6
	env.ssao_light_affect = 0.15 if on else 0.0
	env.glow_enabled = true
	env.glow_normalized = on
	for level: int in 7:  # (a wider, softer bloom: the middle and large levels)
		env.set_glow_level(level, (1.0 if level in [2, 3, 4, 5] else 0.0) if on else (1.0 if level in [2, 4] else 0.0))
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN if on else Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.volumetric_fog_enabled = false


## The tilt-shift blur follows the camera's distance to its pivot.
func _tilt_shift() -> void:
	var d: float = place.camera.distance()
	_attributes.dof_blur_far_enabled = true
	_attributes.dof_blur_far_distance = d + DOF_FAR_MARGIN
	_attributes.dof_blur_far_transition = d * 0.8
	_attributes.dof_blur_near_enabled = true
	_attributes.dof_blur_near_distance = maxf(d - DOF_NEAR_MARGIN, 1.0)
	_attributes.dof_blur_near_transition = maxf(d - DOF_NEAR_MARGIN - 1.0, 0.5) * 0.7
	_attributes.dof_blur_amount = DOF_AMOUNT


## Puts the pool's lights on the glowing parts (lanterns, shoji, lit counters) nearest the camera's pivot.
func _move_pool() -> void:
	var glow: float = place.lighting.current.lantern_glow if place.lighting != null and place.lighting.current != null else 0.0
	if glow <= 0.01:
		for light: OmniLight3D in _pool:
			light.visible = false
		return
	var at: Vector3 = place.camera.target_position
	var near: Array[Vector3] = []
	for node: Variant in place.glow_points.keys():
		if not is_instance_valid(node) or not (node as Node3D).is_inside_tree():
			place.glow_points.erase(node)
			continue
		for p: Vector3 in place.glow_points[node]:
			if Vector2(p.x - at.x, p.z - at.z).length() < POOL_REACH:
				near.append(p)
	near = LookDev.merge_points(near, 1.2)
	near.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(at) < b.distance_squared_to(at))
	for i: int in _pool.size():
		var light := _pool[i]
		light.visible = i < near.size()
		if light.visible:
			light.global_position = near[i] + Vector3(0, -0.15, 0)
			light.light_energy = POOL_ENERGY * glow * (1.0 + place.lighting.lantern_boost * DayLighting.LANTERN_BOOST_LIGHT)
