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
## D537 (the owner: "a dev-only setting to set the weather to test in the game"): the weather everywhere (rain on the
## places, umbrellas, demand, sound) while set; -1: drawn from the hour. Debug builds only, never saved.
static var dev_kind: int = -1
static var dev_heavy: bool = false


## D537: sets (or, with -1, clears) the dev weather; every weather in the scene takes it at once.
static func set_dev(tree: SceneTree, kind: int, heavy: bool) -> void:
	dev_kind = kind
	dev_heavy = heavy
	for n: Node in tree.root.find_children("*", "Node3D", true, false):
		if n is Weather:
			(n as Weather)._check = 0.0


## A fixed weather for captures (-1: drawn from the hour).
var forced: int = -1
var _kind: int = -2
var _heavy: bool = false
var _particles: GPUParticles3D
var _splashes: GPUParticles3D
var _floor: GPUParticlesCollisionHeightField3D
## D213: the place seen from above, so snow and rain stay out from under roofs.
var shelter: WeatherShelter
var _check: float = 0.0


## Polish-02 #19 (and #39): the temperature, °C: the season's mean, warmer in the afternoon and cooler before dawn,
## and the weather's own (clear warmer, rain cooler, snow cold). The same for everyone at the same hour.
const SEASON_MEAN: Dictionary = {"Spring": 14.0, "Summer": 28.0, "Autumn": 17.0, "Winter": 3.0}
const WEATHER_SHIFT: Dictionary = {Kind.CLEAR: 2.0, Kind.CLOUDY: 0.0, Kind.RAIN: -3.0, Kind.SNOW: -5.0, Kind.PETALS: 1.0, Kind.LEAVES: 0.0}


static func temperature(unix: int) -> int:
	var season: String = season_of(unix)
	var hour: float = game_hour(unix)  # (D1134: the game day's hour, as the forecast shows it)
	var day_swing: float = 4.0 * sin((hour - 9.0) / 24.0 * TAU)  # (warmest mid-afternoon, coldest before dawn)
	var kind: int = int(draw(unix)[0])
	return int(round(float(SEASON_MEAN.get(season, 15.0)) + day_swing + float(WEATHER_SHIFT.get(kind, 0.0))))


static func temperature_text(unix: int) -> String:
	return "%d°C" % temperature(unix)


static func season_of(unix: int) -> String:
	var month: int = int(Time.get_datetime_dict_from_unix_time(unix).month)
	return SEASONS[(month % 12) / 3]


## D1134 (docs/requests/market-event-01.md Phase 4: "2–4 weather changes a game day; the forecast always matches"): each
## game day has one seeded plan of 3 to 5 spells, [[from hour, kind, heavy]], the first from midnight; the season's
## odds, and never the same kind twice running when another can come. Everything (the sky, customers, demand, the
## giants, the forecast) reads it, so what the forecast shows is what happens.
static var _plans: Dictionary = {}


static func day_plan(day: int) -> Array:
	if _plans.has(day):
		return _plans[day]
	var season: String = season_of(MarketRules.day_start(day) + 720)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("weather:day:%d" % day)
	var spells: int = rng.randi_range(3, 5)
	var hours: Array[float] = [0.0]
	while hours.size() < spells:
		var h: float = float(rng.randi_range(3, 21)) + (0.5 if rng.randf() < 0.5 else 0.0)
		if hours.all(func(o: float) -> bool: return absf(o - h) >= 2.5):  # (a spell lasts 2.5 hours at least)
			hours.append(h)
	hours.sort()
	var total: int = 0
	for o: Array in ODDS[season]:
		total += int(o[1])
	var plan: Array = []
	var last: int = -1
	for h: float in hours:
		var kind: int = Kind.CLEAR
		for _try: int in 4:
			var roll: int = rng.randi() % total
			for o: Array in ODDS[season]:
				roll -= int(o[1])
				if roll < 0:
					kind = int(o[0])
					break
			if kind != last:
				break
		plan.append([h, kind, rng.randf() < 0.34])
		last = kind
	if _plans.size() > 64:
		_plans.clear()
	_plans[day] = plan
	return plan


## The hour of the game day at `unix` (0..24), as its day counts it.
static func game_hour(unix: int) -> float:
	return float(unix - MarketRules.day_start(MarketRules.game_day(unix))) / 60.0


## [kind, heavy] at `unix`: the spell of its game day's plan.
static func draw(unix: int) -> Array:
	if dev_kind >= 0:  # (D537: the Developer settings' weather)
		return [dev_kind, dev_heavy]
	var plan: Array = day_plan(MarketRules.game_day(unix))
	var h: float = game_hour(unix)
	var now: Array = plan[0]
	for spell: Array in plan:
		if float(spell[0]) <= h:
			now = spell
	return [int(now[1]), bool(now[2])]


## D1134: the next change after `unix` within its day or the next: [UTC, kind, heavy]; [] none in that time.
static func next_change(unix: int) -> Array:
	var now: Array = draw(unix)
	var day: int = MarketRules.game_day(unix)
	for d: int in [day, day + 1]:
		var start: int = MarketRules.day_start(d)
		for spell: Array in day_plan(d):
			var at: int = start + int(float(spell[0]) * 60.0)
			if at > unix and (int(spell[1]) != int(now[0]) or bool(spell[2]) != bool(now[1])):
				return [at, int(spell[1]), bool(spell[2])]
	return []


## A kind's name with its strength ("Heavy rain").
static func kind_name(kind: int, heavy: bool) -> String:
	if heavy and kind == Kind.RAIN:
		return "Heavy rain"
	if heavy and kind == Kind.SNOW:
		return "Heavy snow"
	return String(NAMES[kind])


## "Winter · Heavy snow": the HUD's line.
static func label(unix: int) -> String:
	var w: Array = draw(unix)
	var name_text: String = kind_name(int(w[0]), bool(w[1]))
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
	_place_falling()
	_cover(delta)


func _ready() -> void:
	shelter = WeatherShelter.new()  # (D213: what is under a roof stays dry and clean)
	shelter.name = "Shelter"
	add_child(shelter)
	if camera != null:
		for c: Node in camera.find_children("*", "Camera3D", true, false):
			(c as Camera3D).cull_mask &= ~WeatherShelter.PASS_LAYER


## D1134: a change of weather crossfades over FADE seconds (the light's mood, the falling things thinning out and in);
## the first one of a scene is at once.
const FADE: float = 20.0
var _first: bool = true


func _change(kind: int, heavy: bool) -> void:
	_kind = kind
	_heavy = heavy
	var fade: float = 0.0 if _first or forced >= 0 else FADE
	_first = false
	var old: Array = [_particles, _splashes, _floor]
	_particles = null
	_splashes = null
	_floor = null
	var old_p := old[0] as GPUParticles3D
	if fade > 0.0 and old_p != null and is_instance_valid(old_p):  # (what fell thins out, then goes)
		var tw := old_p.create_tween()
		tw.tween_property(old_p, "amount_ratio", 0.0, fade)
		tw.tween_callback(func() -> void:
			for n: Variant in old:
				if n != null and is_instance_valid(n):
					(n as Node).queue_free())
	else:
		for n: Variant in old:
			if n != null and is_instance_valid(n):
				(n as Node).queue_free()
	if lighting != null:
		var dim: float = {Kind.RAIN: 0.86, Kind.SNOW: 0.96, Kind.CLOUDY: 0.92}.get(kind, 1.0)
		var sat: float = {Kind.RAIN: 0.92, Kind.CLOUDY: 0.94}.get(kind, 1.0)
		if fade > 0.0:
			var lt := create_tween().set_parallel()
			lt.tween_property(lighting, "mood_brightness", dim, fade)
			lt.tween_property(lighting, "mood_saturation", sat, fade)
		else:
			lighting.mood_brightness = dim
			lighting.mood_saturation = sat
	if kind == Kind.CLEAR or kind == Kind.CLOUDY:
		return
	if UiMotion.is_reduced():
		return
	# D213: what falls lands on what is under it (roofs, eaves, trees, the ground) instead of passing through: a
	# height field of the area round the camera's target, drawn again only when the target moves a few metres
	_floor = GPUParticlesCollisionHeightField3D.new()
	_floor.size = Vector3(AREA.x, AREA.y + 12.0, AREA.z)
	_floor.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	_floor.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	_floor.heightfield_mask = 1  # (not the characters, layer 2)
	add_child(_floor)
	_particles = GPUParticles3D.new()
	_particles.amount = int({Kind.RAIN: 1100, Kind.SNOW: 700, Kind.PETALS: 160, Kind.LEAVES: 140}[kind] * (1.8 if heavy else 1.0))
	_particles.lifetime = {Kind.RAIN: 1.2, Kind.SNOW: 16.0, Kind.PETALS: 10.0, Kind.LEAVES: 10.0}[kind]
	_particles.preprocess = _particles.lifetime
	_particles.visibility_aabb = AABB(-AREA, AREA * 2.0)
	_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_particles.collision_base_size = 0.02
	_particles.layers = 2
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(AREA.x * 0.5, AREA.y * 0.5, AREA.z * 0.5)
	pm.gravity = Vector3.ZERO
	pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	var mesh := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# (D121, D213: nothing falls right on the lens: fades out within a few metres, near enough for a walking view)
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 1.0
	mat.distance_fade_max_distance = 3.0
	match kind:
		Kind.RAIN:  # (D213: thin, faint streaks, as rain looks; a small splash where each drop lands)
			pm.direction = Vector3(0.12, -1, 0)
			pm.spread = 2.0
			pm.initial_velocity_min = 16.0
			pm.initial_velocity_max = 19.0
			pm.color = Color(0.8, 0.84, 0.9, 0.3)
			mesh.size = Vector2(0.022, 0.6)
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
			mat.albedo_texture = _streak_texture()
			pm.sub_emitter_mode = ParticleProcessMaterial.SUB_EMITTER_AT_COLLISION
			pm.sub_emitter_amount_at_collision = 1
			_splashes = _make_splashes(heavy)
		Kind.SNOW:
			pm.direction = Vector3(0, -1, 0)
			pm.spread = 25.0
			pm.initial_velocity_min = 0.9
			pm.initial_velocity_max = 1.4
			pm.turbulence_enabled = true
			pm.turbulence_noise_strength = 0.5
			pm.color = Color(1, 1, 1, 0.8)
			pm.scale_min = 0.6
			pm.scale_max = 1.3
			mesh.size = Vector2(0.06, 0.06)  # (D147, D213: real flakes are small)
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
			else:  # (D212: maple red, orange, gold and a dry brown, each leaf its own)
				ramp.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
				ramp.colors = PackedColorArray([Color(0.78, 0.2, 0.12), Color(0.93, 0.45, 0.14), Color(0.95, 0.72, 0.24), Color(0.6, 0.38, 0.2)])
			var gt := GradientTexture1D.new()
			gt.gradient = ramp
			pm.color_initial_ramp = gt
			mesh.size = Vector2(0.2, 0.2) if kind == Kind.PETALS else Vector2(0.26, 0.26)
			pm.scale_min = 0.7
			pm.scale_max = 1.25
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			mat.albedo_texture = _petal_texture() if kind == Kind.PETALS else _leaf_texture()  # (D212: real shapes, never discs)
	mesh.material = mat
	_particles.process_material = pm
	_particles.draw_pass_1 = mesh
	add_child(_particles)
	if fade > 0.0:  # (D1134: the new weather comes in gently)
		_particles.amount_ratio = 0.0
		_particles.create_tween().tween_property(_particles, "amount_ratio", 1.0, fade)
	if _splashes != null:
		add_child(_splashes)
		_particles.sub_emitter = _particles.get_path_to(_splashes)
	_place_falling()


## D213: a raindrop's splash: a few tiny droplets thrown up and out, gone in a quarter of a second.
func _make_splashes(heavy: bool) -> GPUParticles3D:
	var sp := GPUParticles3D.new()
	sp.name = "Splashes"
	sp.amount = 900 if heavy else 600
	sp.lifetime = 0.25
	sp.visibility_aabb = AABB(-AREA, AREA * 2.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.layers = 2
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 55.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.3
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.0
	var fade := Gradient.new()
	fade.set_color(0, Color(0.88, 0.9, 0.94, 0.45))
	fade.set_color(1, Color(0.88, 0.9, 0.94, 0.0))
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	pm.color_ramp = ft
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.035, 0.035)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = _dot_texture()
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 0.5
	mat.distance_fade_max_distance = 1.5
	mesh.material = mat
	sp.process_material = pm
	sp.draw_pass_1 = mesh
	return sp


## The falling things round the camera's target; their landing field follows in steps of a few metres (each step
## draws it again).
func _place_falling() -> void:
	if camera == null:
		return
	var t: Vector3 = camera.target_position
	if _particles != null:
		_particles.global_position = t + Vector3(0, AREA.y * 0.5, 0)
	if _floor != null:
		var snapped := Vector3(snappedf(t.x, 6.0), snappedf(t.y, 3.0) + 4.0, snappedf(t.z, 6.0))
		if not _floor.global_position.is_equal_approx(snapped):
			_floor.global_position = snapped


## A rain streak: bright in the middle, fading at both ends and at the sides.
static func _streak_texture() -> Texture2D:
	if _streak == null:
		var img := Image.create(8, 64, false, Image.FORMAT_RGBA8)
		for y: int in 64:
			for x: int in 8:
				var along: float = sin(PI * (float(y) + 0.5) / 64.0)
				var across: float = 1.0 - absf((float(x) + 0.5) / 4.0 - 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, clampf(along * along * across * 1.4, 0.0, 1.0)))
		_streak = ImageTexture.create_from_image(img)
	return _streak


static var _streak: Texture2D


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



# --- D212: what the weather leaves on the world (weather_cover.gdshaderinc) ------------------------------------------
## Snow settles over a few minutes and melts more slowly; rain wets things at once and dries over a minute or two;
## leaves gather in autumn while they fall. Captures can force them (forced weather sets them at once).
var cover_snow: float = 0.0
var cover_wet: float = 0.0
var cover_leaves: float = 0.0


func _cover(delta: float) -> void:
	var snowing: bool = _kind == Kind.SNOW
	var raining: bool = _kind == Kind.RAIN
	var autumn_leaves: bool = _kind == Kind.LEAVES
	var rate: float = 1.0 if forced < 0 else 50.0
	cover_snow = move_toward(cover_snow, (0.52 if _heavy else 0.34) if snowing else 0.0, delta * rate * (1.0 / 150.0 if snowing else 1.0 / 400.0))
	cover_wet = move_toward(cover_wet, (0.85 if _heavy else 0.6) if raining else 0.0, delta * rate * (1.0 / 20.0 if raining else 1.0 / 120.0))
	cover_leaves = move_toward(cover_leaves, (0.8 if _heavy else 0.55) if autumn_leaves else 0.0, delta * rate * (1.0 / 200.0 if autumn_leaves else 1.0 / 600.0))
	RenderingServer.global_shader_parameter_set(&"snow_cover", cover_snow)
	RenderingServer.global_shader_parameter_set(&"wetness", cover_wet)
	RenderingServer.global_shader_parameter_set(&"leaf_cover", cover_leaves)



static var _leaf: Texture2D
static var _petal: Texture2D


## D212: a falling leaf: pointed oval on a slant with a darker midrib, side veins and a stalk (white, tinted by the
## particle's colour).
static func _leaf_texture() -> Texture2D:
	if _leaf == null:
		var n: int = 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y: int in n:
			for x: int in n:
				var u: float = (float(x) - 31.5) / 31.5
				var v: float = (float(y) - 31.5) / 31.5
				var a: Vector2 = Vector2(u, v).rotated(-PI / 4.0)  # (along the leaf: a.y from tip -1 to base 1)
				var half: float = 0.42 * sqrt(maxf(0.0, 1.0 - a.y * a.y)) * (1.0 - 0.35 * maxf(0.0, -a.y))
				var inside: float = clampf((half - absf(a.x)) * 30.0, 0.0, 1.0) * clampf((0.92 - absf(a.y)) * 30.0, 0.0, 1.0)
				var stalk: float = clampf((0.03 - absf(a.x)) * 60.0, 0.0, 1.0) * clampf((a.y - 0.85) * 30.0, 0.0, 1.0) * clampf((1.0 - a.y) * 30.0, 0.0, 1.0)
				var rib: float = clampf(1.0 - absf(a.x) / 0.025, 0.0, 1.0)
				var vein: float = clampf(1.0 - absf(fposmod(a.y + absf(a.x) * 0.9, 0.22) - 0.11) / 0.02, 0.0, 1.0) * float(absf(a.x) < half * 0.9)
				var shade: float = 1.0 - 0.22 * rib - 0.12 * vein - 0.12 * float(a.x > 0.0)
				img.set_pixel(x, y, Color(shade, shade, shade, maxf(inside, stalk)))
		_leaf = ImageTexture.create_from_image(img)
	return _leaf


## A sakura petal: rounded, with the notch at its tip, paler towards the base.
static func _petal_texture() -> Texture2D:
	if _petal == null:
		var n: int = 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y: int in n:
			for x: int in n:
				var u: float = (float(x) - 31.5) / 31.5
				var v: float = (float(y) - 31.5) / 31.5
				var r: float = Vector2(u / 0.62, (v + 0.1) / 0.85).length()
				var notch: float = clampf((Vector2(u, v + 0.95).length() - 0.2) * 20.0, 0.0, 1.0)
				var a: float = clampf((1.0 - r) * 14.0, 0.0, 1.0) * notch
				var shade: float = 0.9 + 0.1 * clampf(v, 0.0, 1.0)
				img.set_pixel(x, y, Color(shade, shade, shade, a))
		_petal = ImageTexture.create_from_image(img)
	return _petal
