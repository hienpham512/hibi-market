class_name RarityArrival
extends Node3D
## How a customer of a rarity tier arrives (docs/rarity.md section 1, docs/vfx.md): spawned round the character as it
## appears, driven only by its tier's data (RarityTier.arrival), and it frees itself when done.
##   ""              Common: nothing (play() returns null)
##   leaf_swirl      Uncommon: a small swirl of painted leaves rising round its feet
##   blue_sparkle    Rare: a soft blue sparkle round its body
##   sparkle_chime   Epic: plum, cream and gold sparkles and a soft chime
##   petals_foxfire  Mythic: falling petals (day customers) or circling fox fire (spirits) with a special sound (a wind
##                   chime / a low "rin" bell); the customers within LOOK_RADIUS_M turn to look for LOOK_SECONDS
##   legendary       a rising column of gold light and a bell; the music dips, the lanterns brighten for a few seconds,
##                   the market camera gives a short hint (skippable with any click or key; never with Reduce motion),
##                   a toast says "A legendary guest has arrived: <name>", and nearby customers turn to look
## Every part it has nothing for (no lighting, camera, crowd) is skipped. Soft painted shapes in the tier's and the
## palette's colours, never realistic fire; under PARTICLE_BUDGET particles each. Unknown arrival names warn.

## It finished and is about to free itself.
signal ended

const KNOWN: PackedStringArray = ["leaf_swirl", "blue_sparkle", "sparkle_chime", "petals_foxfire", "legendary"]
const PARTICLE_BUDGET: int = 80
const LOOK_RADIUS_M: float = 3.0
const LOOK_SECONDS: float = 2.0
## Seconds each arrival lasts (at least as long as its sound).
const SECONDS: Dictionary[StringName, float] = {
	&"leaf_swirl": 2.4, &"blue_sparkle": 2.2, &"sparkle_chime": 2.6, &"petals_foxfire": 3.6, &"legendary": 6.0,
}
## Palette colours (art-bible: warm, slightly desaturated; cream, never pure white).
const CREAM: Color = Color(1.0, 0.96, 0.86)
const STRAW: Color = Color(0.9, 0.8, 0.46)
const SAKURA: Color = Color(0.97, 0.8, 0.82)
const GOLD: Color = Color(0.98, 0.84, 0.46)
const FOXFIRE_BLUE: Color = SpiritEffects.FOXFIRE_BLUE
const FOXFIRE_FLAMES: int = 5
## The lanterns: up in LANTERN_UP, held, down in LANTERN_DOWN (seconds).
const LANTERN_UP: float = 0.8
const LANTERN_HOLD: float = 2.6
const LANTERN_DOWN: float = 1.4
const MUSIC_DIP_DB: float = -10.0

var tier: RarityTier
var character: MarketCharacter
var context: ArrivalContext
## Its customer's height (where its effects sit).
var height_m: float = 1.35
## Every particle it spawns (CPUParticles3D amounts plus its flames).
var particle_count: int = 0
## The customers it made turn to look.
var turned: Array[MarketCharacter] = []
var toast: ArrivalToast
var camera_hint: CameraHint
var sound: RarityChime
var seconds_left: float = 0.0
var _flames: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _pillar: MeshInstance3D
var _time: float = 0.0
var _boosted: DayLighting


## Plays a tier's arrival round a character (in its parent, at its feet). Null for Common, for no tier, or for a
## character outside the scene.
static func play(for_tier: RarityTier, at_character: MarketCharacter, with_context: ArrivalContext = null,
		height: float = 1.35) -> RarityArrival:
	if for_tier == null or for_tier.arrival == &"" or at_character == null or not at_character.is_inside_tree():
		return null
	if not String(for_tier.arrival) in KNOWN:
		push_warning("RarityArrival: unknown arrival '%s' (known: %s)" % [for_tier.arrival, ", ".join(KNOWN)])
		return null
	var node := RarityArrival.new()
	node.name = "Arrival_" + String(for_tier.arrival)
	node.tier = for_tier
	node.character = at_character
	node.context = with_context if with_context != null else ArrivalContext.new()
	node.height_m = height
	var parent: Node = at_character.get_parent()
	# placed before it enters the tree: its particles start where it stands
	node.position = (parent as Node3D).to_local(at_character.global_position) if parent is Node3D else at_character.global_position
	parent.add_child(node)
	return node


func _ready() -> void:
	seconds_left = SECONDS.get(tier.arrival, 2.0)
	match tier.arrival:
		&"leaf_swirl":
			_leaf_swirl()
		&"blue_sparkle":
			_blue_sparkle()
		&"sparkle_chime":
			_sparkles(30, [tier.colour.lightened(0.2), tier.colour.lightened(0.5), GOLD])
			_sound(&"chime")
		&"petals_foxfire":
			if context.night:
				_foxfire()
				_sound(&"rin")
			else:
				_petals()
				_sound(&"wind_chime")
			turned = turn_nearby(global_position, context.crowd, character)
		&"legendary":
			_legendary()


func _process(delta: float) -> void:
	_time += delta
	_move_flames()
	if _pillar != null:
		var shown: float = smoothstep(0.0, 0.5, _time) * (1.0 - smoothstep(2.0, 3.2, _time))
		(_pillar.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = 0.55 * shown
	if _light != null:
		_light.light_energy = 1.4 * smoothstep(0.0, 0.4, _time) * (1.0 - smoothstep(1.6, 3.2, _time))
	seconds_left -= delta
	if seconds_left <= 0.0:
		ended.emit()
		queue_free()


func _exit_tree() -> void:
	if _boosted != null and is_instance_valid(_boosted):
		_boosted.lantern_boost = 0.0  # never leaves the lanterns bright


# --- the arrivals ------------------------------------------------------------------------------------------------

func _leaf_swirl() -> void:
	var p := _burst(24, 1.8, 0.26, RarityTextures.leaf(), [tier.colour, tier.colour.darkened(0.12), STRAW])
	p.name = "Leaves"
	p.explosiveness = 0.55
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.5
	p.emission_ring_inner_radius = 0.3
	p.emission_ring_height = 0.2
	p.position.y = 0.25
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 0.9
	p.gravity = Vector3(0, 0.25, 0)
	p.tangential_accel_min = 1.6  # the swirl round its feet
	p.tangential_accel_max = 2.4
	p.radial_accel_min = -0.4
	p.radial_accel_max = -0.2
	p.damping_min = 0.4
	p.damping_max = 0.7
	_tumble(p)


func _blue_sparkle() -> void:
	var p := _burst(22, 1.4, 0.3, RarityTextures.sparkle(), [tier.colour.lightened(0.2), Color(0.6, 0.72, 1.0), CREAM])
	p.name = "Sparkles"
	p.explosiveness = 0.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.3, height_m * 0.42, 0.3)
	p.position.y = height_m * 0.5
	p.direction = Vector3.UP
	p.spread = 30.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.3
	p.gravity = Vector3(0, 0.15, 0)
	p.damping_min = 0.3
	p.damping_max = 0.5


func _sparkles(amount: int, colours: Array[Color]) -> CPUParticles3D:
	var p := _burst(amount, 1.6, 0.3, RarityTextures.sparkle(), colours)
	p.name = "Sparkles"
	p.explosiveness = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45
	p.position.y = height_m * 0.55
	p.direction = Vector3.UP
	p.spread = 180.0  # opens outward like a soft flower
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 0.9
	p.gravity = Vector3(0, 0.12, 0)
	p.damping_min = 0.3
	p.damping_max = 0.5
	return p


func _petals() -> void:
	var p := _burst(40, 2.6, 0.2, RarityTextures.petal(), [SAKURA, CREAM, SAKURA.lerp(tier.colour, 0.35), tier.colour.lightened(0.15)])
	p.name = "Petals"
	p.explosiveness = 0.35
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.75
	p.emission_ring_inner_radius = 0.1
	p.emission_ring_height = 0.2
	p.position.y = height_m + 0.6
	p.direction = Vector3.DOWN
	p.spread = 30.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.25
	p.gravity = Vector3(0, -0.3, 0)
	p.tangential_accel_min = 0.6  # drifting round, never straight down
	p.tangential_accel_max = 1.0
	p.damping_min = 0.2
	p.damping_max = 0.4
	_tumble(p)
	var glints := _burst(16, 1.4, 0.24, RarityTextures.sparkle(), [GOLD, tier.edge if tier.edge.a > 0.0 else GOLD])
	glints.name = "Glints"
	glints.explosiveness = 0.8
	glints.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	glints.emission_ring_axis = Vector3.UP
	glints.emission_ring_radius = 0.5
	glints.emission_ring_inner_radius = 0.35
	glints.emission_ring_height = 0.0
	glints.position.y = 0.08
	glints.direction = Vector3.UP
	glints.spread = 10.0
	glints.initial_velocity_min = 0.3
	glints.initial_velocity_max = 0.6
	glints.gravity = Vector3.ZERO
	glints.damping_min = 0.4
	glints.damping_max = 0.6


func _foxfire() -> void:
	var quad := particle_quad(0.24, SpiritEffects.soft_disc())
	quad.size = Vector2(0.22, 0.3)  # a little taller than wide: a soft flame blob
	for i: int in FOXFIRE_FLAMES:
		var shade := (quad.material as StandardMaterial3D).duplicate() as StandardMaterial3D
		shade.vertex_color_use_as_albedo = false
		shade.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		shade.albedo_color = Color(FOXFIRE_BLUE, 0.0)
		var mesh := quad.duplicate() as QuadMesh
		mesh.material = shade
		var flame := MeshInstance3D.new()
		flame.name = "Flame%d" % i
		flame.mesh = mesh
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(flame)
		_flames.append(flame)
	particle_count += FOXFIRE_FLAMES
	_move_flames()
	var sparks := _burst(22, 1.8, 0.09, SpiritEffects.soft_disc(), [FOXFIRE_BLUE, Color(0.9, 0.95, 1.0), tier.edge])
	sparks.name = "Sparks"
	sparks.explosiveness = 0.3
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparks.emission_ring_axis = Vector3.UP
	sparks.emission_ring_radius = 0.6
	sparks.emission_ring_inner_radius = 0.4
	sparks.emission_ring_height = 0.3
	sparks.position.y = 0.3
	sparks.direction = Vector3.UP
	sparks.spread = 15.0
	sparks.initial_velocity_min = 0.3
	sparks.initial_velocity_max = 0.55
	sparks.gravity = Vector3(0, 0.1, 0)
	sparks.tangential_accel_min = 0.8
	sparks.tangential_accel_max = 1.2


## The kitsunebi circle it twice, rising from its feet to above its head, fading in and out.
func _move_flames() -> void:
	if _flames.is_empty():
		return
	var span: float = SECONDS[&"petals_foxfire"] - 0.4
	var t: float = clampf(_time / span, 0.0, 1.0)
	for i: int in _flames.size():
		var angle: float = TAU * (float(i) / _flames.size() + t * 1.3)
		var radius: float = lerpf(0.75, 0.45, t)
		var flicker: float = 0.9 + 0.12 * sin(_time * 9.0 + i * 1.7)
		_flames[i].position = Vector3(cos(angle) * radius, lerpf(0.15, height_m * 1.05, t) + 0.08 * sin(_time * 3.0 + i), sin(angle) * radius)
		_flames[i].scale = Vector3.ONE * flicker
		var shade := _flames[i].mesh.surface_get_material(0) as StandardMaterial3D
		shade.albedo_color.a = 0.9 * smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.75, 1.0, t))


func _legendary() -> void:
	var column := _burst(40, 2.2, 0.28, RarityTextures.sparkle(), [GOLD, CREAM, tier.colour])
	column.name = "Column"
	column.explosiveness = 0.25
	column.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	column.emission_ring_axis = Vector3.UP
	column.emission_ring_radius = 0.45
	column.emission_ring_inner_radius = 0.15
	column.emission_ring_height = 0.1
	column.position.y = 0.05
	column.direction = Vector3.UP
	column.spread = 6.0
	column.initial_velocity_min = 0.8
	column.initial_velocity_max = 1.3
	column.gravity = Vector3(0, -0.15, 0)
	column.damping_min = 0.2
	column.damping_max = 0.35
	var ring := _sparkles(18, [GOLD, CREAM])
	ring.name = "Bloom"
	ring.position.y = height_m * 0.4
	# a tall soft glow where it stands, and a warm light on the ground about it
	var quad := particle_quad(1.0, SpiritEffects.soft_disc())
	quad.size = Vector2(1.1, height_m * 2.2)
	var shade := quad.material as StandardMaterial3D
	shade.vertex_color_use_as_albedo = false
	shade.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	shade.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	shade.albedo_color = Color(GOLD, 0.0)
	_pillar = MeshInstance3D.new()
	_pillar.name = "Pillar"
	_pillar.mesh = quad
	_pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pillar.position.y = height_m * 0.9
	add_child(_pillar)
	_light = OmniLight3D.new()
	_light.name = "Light"
	_light.light_color = GOLD
	_light.omni_range = 3.0
	_light.omni_attenuation = 1.5
	_light.shadow_enabled = false
	_light.light_specular = 0.0
	_light.light_energy = 0.0
	_light.position.y = height_m * 0.7
	add_child(_light)
	_sound(&"legendary")
	var audio: Node = get_node_or_null(^"/root/Audio")
	if audio != null and audio.has_method(&"duck_music"):
		audio.call(&"duck_music", MUSIC_DIP_DB, LANTERN_HOLD + 0.6, 0.6)
	else:
		push_warning("RarityArrival: no Audio autoload to dip the music")
	_brighten_lanterns()
	# (the owner, 12 Dec: "remove the camera zoom-in when a rare customer comes": the camera stays where the player has
	# it; the light, the sound, the brighter lanterns and the toast still mark the arrival)
	toast = null  # (D432, the owner 13 Dec: "stop showing the banner when a rare customer comes": the light, the sound
	# and the people turning to look still mark it)
	turned = turn_nearby(global_position, context.crowd, character)


func _brighten_lanterns() -> void:
	if context.lighting == null:
		return
	_boosted = context.lighting
	var tween := create_tween()
	tween.tween_property(_boosted, ^"lantern_boost", 1.0, LANTERN_UP).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(LANTERN_HOLD)
	tween.tween_property(_boosted, ^"lantern_boost", 0.0, LANTERN_DOWN).set_trans(Tween.TRANS_SINE)


func _sound(id: StringName) -> void:
	sound = RarityChime.play(id, self)
	seconds_left = maxf(seconds_left, RarityChime.length(id))


# --- the crowd ---------------------------------------------------------------------------------------------------

## Makes the characters within `radius` of `at` turn to look at it for `seconds` (a surprised face, then back),
## skipping `except`. Returns those that turned. A waiting walker looks via its face_point, a standing one turns.
static func turn_nearby(at: Vector3, crowd: Array[MarketCharacter], except: MarketCharacter = null,
		radius: float = LOOK_RADIUS_M, seconds: float = LOOK_SECONDS) -> Array[MarketCharacter]:
	var looked: Array[MarketCharacter] = []
	for other: MarketCharacter in crowd:
		if other == null or other == except or not is_instance_valid(other) or not other.is_inside_tree() or not other.visible:
			continue
		var to: Vector3 = at - other.global_position
		to.y = 0.0
		if to.length() > radius or to.length() < 0.01:
			continue
		looked.append(other)
		_glance(other, at, atan2(to.x, to.z), seconds)  # (the model's front is +Z)
	return looked


static func _glance(other: MarketCharacter, at: Vector3, yaw: float, seconds: float) -> void:
	if other.has_meta(&"rarity_glance"):
		var old := other.get_meta(&"rarity_glance") as Tween
		if old != null and old.is_valid():
			old.kill()
	var tween := other.create_tween()
	other.set_meta(&"rarity_glance", tween)
	var surprised: bool = not other.still_face and other.expression == MarketCharacter.FaceExpression.NEUTRAL
	if surprised:
		other.set_expression(MarketCharacter.FaceExpression.SURPRISED)
	if not other.waypoints.is_empty():
		var saved: Vector3 = other.face_point
		other.face_point = at
		tween.tween_interval(seconds)
		tween.tween_callback(func() -> void:
			if other.face_point == at:
				other.face_point = saved)
	else:
		var from: float = other.rotation.y
		var turn_seconds: float = minf(0.35, seconds * 0.25)
		tween.tween_method(func(t: float) -> void: other.rotation.y = lerp_angle(from, yaw, t), 0.0, 1.0, turn_seconds) \
			.set_trans(Tween.TRANS_SINE)
		tween.tween_interval(seconds - turn_seconds * 2.0)
		tween.tween_method(func(t: float) -> void: other.rotation.y = lerp_angle(yaw, from, t), 0.0, 1.0, turn_seconds) \
			.set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		if surprised and other.expression == MarketCharacter.FaceExpression.SURPRISED:
			other.set_expression(MarketCharacter.FaceExpression.NEUTRAL)
		other.remove_meta(&"rarity_glance"))


# --- particles ---------------------------------------------------------------------------------------------------

## A one-shot burst of soft painted shapes in a few colours (picked at random per particle), fading in and out.
func _burst(amount: int, lifetime: float, size: float, texture: Texture2D, colours: Array[Color]) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = true
	p.local_coords = false
	p.mesh = particle_quad(size, texture)
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.2
	p.scale_amount_curve = grow_curve()
	p.color_ramp = fade_ramp(1.0)
	var pick := Gradient.new()
	pick.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	var tints := PackedColorArray()
	for i: int in colours.size():
		offsets.append(float(i) / colours.size())
		tints.append(Color(colours[i], 1.0))
	pick.offsets = offsets
	pick.colors = tints
	p.color_initial_ramp = pick
	add_child(p)
	p.emitting = true
	particle_count += amount
	return p


## Leaves and petals turn as they drift.
func _tumble(p: CPUParticles3D) -> void:
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -160.0
	p.angular_velocity_max = 160.0


## A billboard quad for particles: unshaded, soft-edged, coloured by the particle.
static var _quads: Dictionary = {}  # (D458: one quad and material per size and picture, shared by every arrival)


static func particle_quad(size: float, texture: Texture2D) -> QuadMesh:
	var key: String = "%.3f|%d" % [size, texture.get_instance_id() if texture != null else 0]
	if _quads.has(key):
		return _quads[key]
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	shade.vertex_color_use_as_albedo = true
	shade.albedo_texture = texture
	shade.disable_receive_shadows = true
	quad.material = shade
	_quads[key] = quad
	return quad


## Fades in, holds, fades out (alpha only; the colour comes from the particle).
static func fade_ramp(peak: float) -> Gradient:
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.15, Color(1, 1, 1, peak))
	fade.add_point(0.7, Color(1, 1, 1, peak * 0.8))
	return fade


## Grows in, then shrinks a little as it fades.
static func grow_curve() -> Curve:
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(0.25, 1.0))
	grow.add_point(Vector2(1, 0.5))
	return grow
