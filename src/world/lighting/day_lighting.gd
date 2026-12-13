class_name DayLighting
extends Node
## Drives the light of the day (docs/lighting.md) from the game clock: blends
## the lighting presets (data/lighting/*.tres) around the current hour and
## applies them to the sun/moon, the painted sky, ambient light, fog, colour
## grading, the lantern lights and the shader globals (night glow, shadow fill).
## One WorldEnvironment whose values change; scenes are never swapped.

const PRESET_DIR: String = "res://data/lighting/"
## Lanterns: few real lights (max ~8 visible, docs/lighting.md "Performance").
const MAX_LANTERN_LIGHTS: int = 8
## How often the light is updated (real seconds; a game minute is a real second).
const UPDATE_SECONDS: float = 0.1
## lantern_boost at 1: the lantern lights' extra energy (x) and the night glow's extra amount.
const LANTERN_BOOST_LIGHT: float = 0.9
const LANTERN_BOOST_GLOW: float = 0.3

@export var sun: DirectionalLight3D
@export var environment: WorldEnvironment
## A fixed hour for previews and captures (negative: follow GameClock).
@export var fixed_hour: float = -1.0
## Keep the key light at the top left of the screen in every camera corner
## (docs/lighting.md: "warm key from the top left"): the sun turns with the
## camera. Off: the sun stays fixed in the world.
@export var follow_camera: bool = true
## The camera's yaw now (radians), set by whoever owns the camera.
## The big places use depth fog (Environment.FOG_MODE_DEPTH: clear near the play area, misty far mountains); its
## strength is then the presets' density scaled up (DEPTH_FOG_SCALE), at most 0.85.
const DEPTH_FOG_SCALE: float = 320.0
var depth_fog: bool = false
## D516: a place's own air: its haze times this (the woods' morning mist, the mountain's clear air) and tinted toward
## `fog_tint` by its alpha.
var fog_scale: float = 1.0
var fog_tint: Color = Color(1, 1, 1, 0)
## D516: a place's own colour and light, on top of the weather's mood.
var place_saturation: float = 1.0
var place_brightness: float = 1.0
var camera_yaw: float = MarketCamera.DEFAULT_YAW

var presets: Array[LightingPreset] = []
## The look applied last.
var current: LightingPreset
## Lanterns brightened for a moment (a Legendary arrival, docs/rarity.md): 0 = as the hour says .. 1 = brightest.
## Lantern lights grow by up to LANTERN_BOOST_LIGHT and the night glow (lantern paper, windows) by up to
## LANTERN_BOOST_GLOW; whoever raises it brings it back to 0.
var lantern_boost: float = 0.0:
	set(value):
		lantern_boost = clampf(value, 0.0, 1.0)
		if current != null:
			apply(current)
## The season's tint (sun and ambient light) and the weather's mood (Weather, D97): applied over the presets.
var season_tint: Color = Color.WHITE
var mood_brightness: float = 1.0
## D227 (the owner: "more light on the farm: it is too dark at night"): the moonlight and the fill light are this many
## times stronger at night (1: as the presets say). The farm, with few lanterns, uses NIGHT_LIFT_FARM.
var night_lift: float = 1.0
const NIGHT_LIFT_FARM: float = 2.6
var mood_saturation: float = 1.0
## The lighting upgrade's night grade (RichLight, D111): warm lantern light against deep teal shadows, a softer bloom.
var rich: bool = false
## The night grade's shadow colour and how much of it at full night.
const RICH_NIGHT_AMBIENT: Color = Color(0.14, 0.30, 0.30)
const RICH_NIGHT_AMBIENT_MIX: float = 0.85
const RICH_NIGHT_AMBIENT_ENERGY: float = 0.5
const RICH_NIGHT_MOON: float = 0.4
const RICH_NIGHT_MOON_COLOUR: Color = Color(0.52, 0.74, 0.70)  # (a green-teal moon, not violet)
const RICH_LANTERN_LIGHT: float = 1.8
var _lanterns: Array[OmniLight3D] = []
var _update_left: float = 0.0


func _ready() -> void:
	if presets.is_empty():
		presets = load_presets()
	apply_now()


func _process(delta: float) -> void:
	_update_left -= delta
	if _update_left > 0.0:
		return
	_update_left = UPDATE_SECONDS
	apply_now()


## Every preset in data/lighting/.
static func load_presets() -> Array[LightingPreset]:
	var found: Array[LightingPreset] = []
	for file: String in DirAccess.get_files_at(PRESET_DIR):
		var path: String = PRESET_DIR + file.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var preset := load(path) as LightingPreset
			if preset != null:
				found.append(preset)
	return found


func hour() -> float:
	if fixed_hour >= 0.0:
		return fixed_hour
	# (D240: through the main loop, so a place off the tree, the market while the farm shows, still has the hour)
	var tree := Engine.get_main_loop() as SceneTree
	var clock: Node = tree.root.get_node_or_null(^"GameClock") if tree != null else null
	return clock.hour() if clock != null else 12.0


## Adds a lantern light at a glowing part (up to MAX_LANTERN_LIGHTS).
## Polish-02 #5: the lamps (each made at a glowing part when the place was built).
func lantern_lights() -> Array[OmniLight3D]:
	return _lanterns


func add_lantern(at: Vector3, colour: Color = Color(1.0, 0.64, 0.36), energy: float = 0.9, range_m: float = 2.6) -> OmniLight3D:
	if _lanterns.size() >= MAX_LANTERN_LIGHTS:
		return null
	var light := OmniLight3D.new()
	light.light_color = colour
	light.omni_range = range_m
	light.shadow_enabled = false
	light.omni_attenuation = 1.6  # (a soft, short pool)
	light.set_meta(&"full_energy", energy)
	light.light_energy = 0.0
	add_child(light)
	light.global_position = at
	_lanterns.append(light)
	return light


## D138: by day in the rich look the sun is a little stronger and the shade's fill light weaker (deeper shadows).
const RICH_DAY_SUN: float = 1.12
const RICH_DAY_AMBIENT: float = 0.78


func apply_now() -> void:
	current = LightingPreset.at(presets, hour())
	apply(current)


func apply(look: LightingPreset) -> void:
	var night: float = clampf(look.lantern_glow, 0.0, 1.0) if rich else 0.0
	if sun != null:
		sun.light_color = (look.sun_color * season_tint).lerp(RICH_NIGHT_MOON_COLOUR, night)
		sun.light_energy = look.sun_energy * lerpf(1.0, mood_brightness, 0.8) * lerpf(1.0, RICH_NIGHT_MOON, night)
		if rich:  # (D138, the owner: "more shade and shadow": a stronger sun by day, so shadows read deeper)
			sun.light_energy *= lerpf(RICH_DAY_SUN, 1.0, night)
			sun.shadow_opacity = 1.0
		sun.light_energy *= lerpf(1.0, night_lift, clampf(look.lantern_glow, 0.0, 1.0))  # (D227: a brighter moon)
		var turn: float = camera_yaw - MarketCamera.DEFAULT_YAW if follow_camera else 0.0
		sun.rotation = Vector3(-deg_to_rad(maxf(look.sun_elevation, 2.0)), deg_to_rad(look.sun_azimuth) + turn, 0.0)
	if environment != null and environment.environment != null:
		var env: Environment = environment.environment
		env.ambient_light_color = (look.ambient_color * season_tint).lerp(RICH_NIGHT_AMBIENT, RICH_NIGHT_AMBIENT_MIX * night)
		env.ambient_light_energy = look.ambient_energy * lerpf(1.0, RICH_NIGHT_AMBIENT_ENERGY, night)
		if rich:  # (and less fill light in the shade by day: more contrast, a more real light)
			env.ambient_light_energy *= lerpf(RICH_DAY_AMBIENT, 1.0, night)
		env.ambient_light_energy *= lerpf(1.0, night_lift, clampf(look.lantern_glow, 0.0, 1.0))  # (D227: more fill at night)
		if rich:  # (bloom: lanterns and shoji glow softly at dusk and night)
			env.glow_intensity = lerpf(0.5, 0.8, night)
			env.glow_bloom = lerpf(0.02, 0.05, night)
			env.glow_hdr_threshold = lerpf(1.0, 0.9, night)
		else:
			env.glow_intensity = 0.6
			env.glow_bloom = 0.05
			env.glow_hdr_threshold = 0.95
		env.fog_light_color = look.fog_color.lerp(Color(fog_tint, 1.0), fog_tint.a)
		env.fog_density = (clampf(look.fog_density * DEPTH_FOG_SCALE, 0.0, 0.85) if depth_fog else look.fog_density) * fog_scale
		env.adjustment_saturation = look.saturation * mood_saturation * place_saturation * (1.12 if rich and ToonMaterials.soft_world else 1.0)
		env.adjustment_brightness = look.brightness * mood_brightness * place_brightness
		env.adjustment_contrast = look.contrast
		if env.sky != null and env.sky.sky_material is ShaderMaterial:
			var sky := env.sky.sky_material as ShaderMaterial
			sky.set_shader_parameter(&"sky_top", look.sky_top)
			sky.set_shader_parameter(&"sky_horizon", look.sky_horizon)
			sky.set_shader_parameter(&"cloud_color", look.cloud_color)
			sky.set_shader_parameter(&"star_amount", look.lantern_glow * 0.9)
	# (a little over 1 at night while boosted: brighter lantern paper; the boost never lights lanterns by day on its own)
	var glow: float = look.lantern_glow * (1.0 + lantern_boost * LANTERN_BOOST_GLOW)
	RenderingServer.global_shader_parameter_set(&"night_glow", glow)
	RenderingServer.global_shader_parameter_set(&"shadow_fill", look.shadow_fill)
	RenderingServer.global_shader_parameter_set(&"sky_horizon_colour", look.sky_horizon)  # the water's grazing colour
	RenderingServer.global_shader_parameter_set(&"water_tint", look.water_tint)
	for i: int in range(_lanterns.size() - 1, -1, -1):  # (polish-02 #5: a lamp goes with its lantern when that is stored)
		if not is_instance_valid(_lanterns[i]):
			_lanterns.remove_at(i)
	for light: OmniLight3D in _lanterns:
		light.light_energy = float(light.get_meta(&"full_energy", 1.0)) * look.lantern_glow * (1.0 + lantern_boost * LANTERN_BOOST_LIGHT) \
			* (RICH_LANTERN_LIGHT * (1.6 if ToonMaterials.soft_world else 1.0) if rich else 1.0)
		light.visible = look.lantern_glow > 0.01
