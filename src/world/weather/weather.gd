class_name Weather
extends Node3D
## Seasons and weather (D97, like Hibi Town's: docs/lighting.md "Weather", "Seasons"). Purely a look, never a rule.
## The season follows the real calendar (UTC, northern hemisphere); every real hour the weather is drawn again from the
## season's odds, seeded by the hour, so it is the same for the farm and the market and after a reload. Rain, snow,
## falling petals or leaves come light or heavy (one hour in three). It falls around the camera's target; the light
## dims a little in rain and snow, and each season tints the sun and the colours (DayLighting.season_tint, mood_*).

enum Kind { CLEAR, CLOUDY, RAIN, SNOW, PETALS, LEAVES }

const SEASONS: Array[String] = ["Winter", "Spring", "Summer", "Autumn"]
## each season: [kind, weight]
const ODDS: Dictionary = {
	"Winter": [[Kind.CLEAR, 4], [Kind.CLOUDY, 3], [Kind.SNOW, 4]],
	"Spring": [[Kind.CLEAR, 4], [Kind.CLOUDY, 2], [Kind.RAIN, 2], [Kind.PETALS, 4]],
	"Summer": [[Kind.CLEAR, 6], [Kind.CLOUDY, 2], [Kind.RAIN, 2]],
	"Autumn": [[Kind.CLEAR, 4], [Kind.CLOUDY, 2], [Kind.RAIN, 2], [Kind.LEAVES, 4]],
}
const TINTS: Dictionary = {"Winter": Color(0.9, 0.95, 1.06), "Spring": Color(1.04, 0.98, 1.0), "Summer": Color(1.03, 1.02, 0.94),
	"Autumn": Color(1.07, 0.98, 0.88)}
const NAMES: Dictionary = {Kind.CLEAR: "Clear", Kind.CLOUDY: "Cloudy", Kind.RAIN: "Rain", Kind.SNOW: "Snow",
	Kind.PETALS: "Blossom breeze", Kind.LEAVES: "Falling leaves"}
const _WORDS: Array = ["Winter", "Spring", "Summer", "Autumn", "Clear", "Cloudy", "Rain", "Snow", "Blossom breeze",  # i18n
	"Falling leaves", "Heavy rain", "Heavy snow", "%s · %s"]  # i18n
const AREA: Vector3 = Vector3(46.0, 18.0, 46.0)

## The place's lighting (dimmed and tinted) and camera (the falling things follow its target).
var lighting: DayLighting
var camera: MarketCamera
## A fixed weather for captures (-1: drawn from the hour).
var forced: int = -1
var _kind: int = -2
var _heavy: bool = false
var _particles: GPUParticles3D
var _check: float = 0.0


static func season_of(unix: int) -> String:
	var month: int = int(Time.get_datetime_dict_from_unix_time(unix).month)
	return SEASONS[(month % 12) / 3]


## [kind, heavy] for the hour of `unix`.
static func draw(unix: int) -> Array:
	var season: String = season_of(unix)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("weather:%d" % (unix / 3600))
	var total: int = 0
	for o: Array in ODDS[season]:
		total += int(o[1])
	var roll: int = rng.randi() % total
	var kind: int = Kind.CLEAR
	for o: Array in ODDS[season]:
		roll -= int(o[1])
		if roll < 0:
			kind = int(o[0])
			break
	return [kind, rng.randf() < 0.34]


## "Winter · Heavy snow": the HUD's line.
static func label(unix: int) -> String:
	var w: Array = draw(unix)
	var name_text: String = String(NAMES[int(w[0])])
	if bool(w[1]) and int(w[0]) == Kind.RAIN:
		name_text = "Heavy rain"
	elif bool(w[1]) and int(w[0]) == Kind.SNOW:
		name_text = "Heavy snow"
	return TranslationServer.translate("%s · %s") % [TranslationServer.translate(season_of(unix)), TranslationServer.translate(name_text)]


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 5.0
		var now: int = UtcClock.shared().now()
		var w: Array = draw(now) if forced < 0 else [forced, true]
		if int(w[0]) != _kind or bool(w[1]) != _heavy:
			_change(int(w[0]), bool(w[1]))
		if lighting != null:
			lighting.season_tint = TINTS[season_of(now)]
	if _particles != null and camera != null:
		_particles.global_position = camera.target_position + Vector3(0, AREA.y * 0.5, 0)


func _change(kind: int, heavy: bool) -> void:
	_kind = kind
	_heavy = heavy
	if _particles != null:
		_particles.queue_free()
		_particles = null
	if lighting != null:
		var dim: float = {Kind.RAIN: 0.84, Kind.SNOW: 0.95, Kind.CLOUDY: 0.92}.get(kind, 1.0)
		lighting.mood_brightness = dim
		lighting.mood_saturation = {Kind.RAIN: 0.9, Kind.CLOUDY: 0.94}.get(kind, 1.0)
	if kind == Kind.CLEAR or kind == Kind.CLOUDY:
		return
	if UiMotion.is_reduced():
		return
	_particles = GPUParticles3D.new()
	_particles.amount = int({Kind.RAIN: 1400, Kind.SNOW: 900, Kind.PETALS: 320, Kind.LEAVES: 260}[kind] * (1.8 if heavy else 1.0))
	_particles.lifetime = {Kind.RAIN: 1.1, Kind.SNOW: 9.0, Kind.PETALS: 10.0, Kind.LEAVES: 10.0}[kind]
	_particles.preprocess = _particles.lifetime
	_particles.visibility_aabb = AABB(-AREA, AREA * 2.0)
	_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(AREA.x * 0.5, AREA.y * 0.5, AREA.z * 0.5)
	pm.gravity = Vector3.ZERO
	var mesh := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# (D121: nothing falls right in front of the lens: flakes, drops and petals fade out within a few metres of the
	# camera, so they never cover the view as big blurry discs)
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 4.0
	mat.distance_fade_max_distance = 9.0
	match kind:
		Kind.RAIN:
			pm.direction = Vector3(0.15, -1, 0)
			pm.spread = 2.0
			pm.initial_velocity_min = 22.0
			pm.initial_velocity_max = 26.0
			pm.color = Color(0.86, 0.92, 1.0, 0.55)
			mesh.size = Vector2(0.07, 1.6)
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		Kind.SNOW:
			pm.direction = Vector3(0, -1, 0)
			pm.spread = 25.0
			pm.initial_velocity_min = 1.2
			pm.initial_velocity_max = 2.0
			pm.turbulence_enabled = true
			pm.turbulence_noise_strength = 0.6
			pm.color = Color(1, 1, 1, 0.75)
			pm.scale_min = 0.7
			pm.scale_max = 1.3
			mesh.size = Vector2(0.09, 0.09)  # (D147: seen from the high camera, 0.2 m flakes read as big white discs)
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.albedo_texture = _dot_texture()
		_:  # petals and leaves: drifting, turning
			pm.direction = Vector3(0.5, -1, 0.2)
			pm.spread = 30.0
			pm.initial_velocity_min = 1.0
			pm.initial_velocity_max = 1.8
			pm.turbulence_enabled = true
			pm.turbulence_noise_strength = 1.2
			pm.angular_velocity_min = -120.0
			pm.angular_velocity_max = 120.0
			pm.angle_min = 0.0
			pm.angle_max = 360.0
			var ramp := Gradient.new()
			if kind == Kind.PETALS:
				ramp.set_color(0, Color(1.0, 0.82, 0.88))
				ramp.set_color(1, Color(1.0, 0.94, 0.96))
			else:
				ramp.set_color(0, Color(0.95, 0.45, 0.2))
				ramp.set_color(1, Color(0.98, 0.78, 0.3))
			var gt := GradientTexture1D.new()
			gt.gradient = ramp
			pm.color_initial_ramp = gt
			mesh.size = Vector2(0.3, 0.2) if kind == Kind.PETALS else Vector2(0.36, 0.25)
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			mat.albedo_texture = _dot_texture()
	mesh.material = mat
	_particles.process_material = pm
	_particles.draw_pass_1 = mesh
	add_child(_particles)


static var _dot: Texture2D


static func _dot_texture() -> Texture2D:
	if _dot == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y: int in 32:
			for x: int in 32:
				var d: float = Vector2(x - 15.5, y - 15.5).length() / 15.5
				img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 2.2, 0.0, 1.0)))
		_dot = ImageTexture.create_from_image(img)
	return _dot
