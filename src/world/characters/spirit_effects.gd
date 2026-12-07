class_name SpiritEffects
extends Node3D
## A spirit's visual effects (docs/vfx.md "Spirits"), added under a MarketCharacter and driven only by data
## (CastCharacterData.effects, float_height_m, glow_color, opacity): adding or changing a spirit's effects needs no code.
##   glow          a soft glow on its body at night, strongest at the silhouette (toon.gdshader spirit_glow x night_glow)
##   translucent   the body a little see-through (opacity), the painted face not: a depth pass, then the see-through
##                 colour pass, so only its front-most surface shows (spirit_depth.gdshader)
##   frost         slow pale-blue snow sparkles drifting around it, and a cool tint on its body
##   foxfire       small blue-white kitsunebi flames circling it slowly (soft painted blobs, never realistic fire)
##   float         hovers float_height_m above the ground with a gentle bob (MarketCharacter.float_height), a soft
##                 trail while it moves
##   lantern_glow  a warm little light from its lantern body, stronger at night
##   hood_glow     a soft light inside its hood (the Lantern Ferryman), stronger at night
## And for every spirit: a short rise of sparkles where it appears or disappears (MarketCharacter.presence_turned).
## Unknown names are ignored (with a warning). It changes only its own character's materials (copies of them).
## Particle budget (vfx.md, ~5,000 in all): under 60 per spirit.

const KNOWN: PackedStringArray = ["glow", "translucent", "frost", "foxfire", "float", "lantern_glow", "hood_glow"]
const DEFAULT_FLOAT_M: float = 0.25
## The palette's spirit colours (vfx.md: cool/teal and lantern orange), used when glow_color's alpha is 0.
const GLOW_TEAL: Color = Color(0.55, 0.85, 0.92)
const FOXFIRE_BLUE: Color = Color(0.72, 0.88, 1.0)
const LANTERN_ORANGE: Color = Color(1.0, 0.68, 0.38)
const FROST_TINT: Color = Color(0.86, 0.93, 1.0)
const FROST_SNOW: Color = Color(0.86, 0.94, 1.0)
const SPARKLE_COLOUR: Color = Color(0.9, 0.95, 1.0)
## Glow strength on the body at full night (the emission added at the silhouette).
const GLOW_STRENGTH: float = 0.28  # (0.55 washed the spirits teal at night, 7 Dec)
const FOXFIRE_COUNT: int = 3
## Seconds per turn of the flames around it.
const FOXFIRE_ORBIT_SECONDS: float = 7.0
const LIGHT_DAY: float = 0.25
const DEPTH_SHADER: Shader = preload("res://src/world/characters/spirit_depth.gdshader")

## The effect names (see above).
@export var effects: PackedStringArray = PackedStringArray()
@export var float_height_m: float = 0.0
## Alpha 0: each effect's own colour.
@export var glow_color: Color = Color(0, 0, 0, 0)
@export var opacity: float = 1.0
## Its height (where its lights and flames sit).
@export var height_m: float = 1.35

## The effects it shows (the known names of `effects`).
var active: PackedStringArray = PackedStringArray()
var character: MarketCharacter
var _foxfire: Node3D
var _trail: CPUParticles3D
var _lights: Array[OmniLight3D] = []
var _last_position: Vector3 = Vector3.INF
var _time: float = 0.0

static var _translucent_shader: Shader
static var _soft_disc: GradientTexture2D


## Its effects from a cast character's data; null when it has none.
static func from_data(data: CastCharacterData) -> SpiritEffects:
	if data.effects.is_empty():
		return null
	var node := SpiritEffects.new()
	node.effects = data.effects
	node.float_height_m = data.float_height_m
	node.glow_color = data.glow_color
	node.opacity = data.opacity
	node.height_m = data.height_m
	return node


func _ready() -> void:
	name = "SpiritEffects"
	character = get_parent() as MarketCharacter
	active.clear()
	for effect: String in effects:
		if effect in KNOWN:
			if not effect in active:
				active.append(effect)
		else:
			push_warning("SpiritEffects: unknown spirit effect '%s' (known: %s)" % [effect, ", ".join(KNOWN)])
	if active.is_empty():
		return
	_style_body()
	if has(&"frost"):
		add_child(_frost())
	if has(&"foxfire"):
		_foxfire = _flames()
		add_child(_foxfire)
	if has(&"float"):
		if character != null:
			character.float_height = float_height_m if float_height_m > 0.0 else DEFAULT_FLOAT_M
		_trail = _make_trail()
		add_child(_trail)
	if has(&"lantern_glow"):
		_lights.append(_light("LanternGlow", Vector3(0, height_m * 0.5, 0.05), 1.4, 0.6))
	if has(&"hood_glow"):
		_lights.append(_light("HoodGlow", Vector3(0, height_m * 0.85, 0.08), 0.6, 0.6))
	if character != null:
		character.presence_turned.connect(_on_presence_turned)


func has(effect: StringName) -> bool:
	return String(effect) in active


func _process(delta: float) -> void:
	if active.is_empty():
		return
	_time += delta
	if character != null and character.model != null:
		position.y = character.model.position.y  # follows the float, the bob and the rise
	if _foxfire != null:
		_foxfire.rotation.y = _time * TAU / FOXFIRE_ORBIT_SECONDS
		for i: int in _foxfire.get_child_count():
			var flame := _foxfire.get_child(i) as Node3D
			var phase: float = _time * 1.7 + i * 2.1
			flame.position.y = height_m * (0.45 + 0.12 * i) + sin(phase) * 0.05
			flame.scale = Vector3.ONE * (0.9 + 0.15 * sin(phase * 2.3))  # a gentle flicker
	if not _lights.is_empty():
		var night: float = _night()
		for light: OmniLight3D in _lights:
			light.light_energy = float(light.get_meta(&"full_energy")) * lerpf(LIGHT_DAY, 1.0, night)
	if _trail != null and character != null:
		var at: Vector3 = character.global_position
		_trail.emitting = _last_position != Vector3.INF and at.distance_to(_last_position) > 0.0005 and character.visible
		_last_position = at


## The effect's colour: glow_color, or its own when glow_color's alpha is 0.
func colour_for(fallback: Color) -> Color:
	return Color(glow_color, 1.0) if glow_color.a > 0.0 else fallback


## 0 by day .. 1 at night, from its character's lighting (0.5 without one).
func _night() -> float:
	if character == null or character.lighting == null or character.lighting.current == null:
		return 0.5
	return clampf(character.lighting.current.lantern_glow, 0.0, 1.0)


## Glow, frost's tint and translucency: on copies of its own toon materials (other characters share the originals).
## Faces are left as they are.
func _style_body() -> void:
	var glow: bool = has(&"glow")
	var frost: bool = has(&"frost")
	var translucent: bool = has(&"translucent") and opacity < 1.0
	if (not glow and not frost and not translucent) or character == null:
		return
	for node: Node in character.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null or is_ancestor_of(mesh_instance):
			continue
		for surface: int in mesh_instance.mesh.get_surface_count():
			var source := mesh_instance.get_active_material(surface) as ShaderMaterial
			if source == null or source.shader != ToonMaterials.TOON_SHADER:
				continue
			var material := source.duplicate() as ShaderMaterial
			if translucent:
				material.shader = translucent_shader()
			if glow:
				var tint: Color = colour_for(GLOW_TEAL)
				material.set_shader_parameter(&"spirit_glow", Color(tint.r * GLOW_STRENGTH, tint.g * GLOW_STRENGTH, tint.b * GLOW_STRENGTH))
			if frost:
				material.set_shader_parameter(&"spirit_tint", FROST_TINT)
			if translucent:
				material.set_shader_parameter(&"opacity", clampf(opacity, 0.05, 1.0))
				var depth := ShaderMaterial.new()
				depth.resource_name = "SpiritDepth"
				depth.shader = DEPTH_SHADER
				depth.render_priority = -1  # every depth pass of the spirit before its colour passes
				depth.next_pass = material
				mesh_instance.set_surface_override_material(surface, depth)
			else:
				mesh_instance.set_surface_override_material(surface, material)


## toon.gdshader with SPIRIT_TRANSLUCENT (it writes ALPHA): one shader, made once from the toon shader's own code.
static func translucent_shader() -> Shader:
	if _translucent_shader == null:
		var code: String = ToonMaterials.TOON_SHADER.code
		var mode: String = "render_mode diffuse_lambert, specular_disabled;"
		assert(code.contains(mode), "toon.gdshader's render_mode line changed: update SpiritEffects.translucent_shader")
		_translucent_shader = Shader.new()
		_translucent_shader.code = code.replace(mode, "render_mode diffuse_lambert, specular_disabled, blend_mix;\n#define SPIRIT_TRANSLUCENT")
	return _translucent_shader


func _on_presence_turned(appearing: bool) -> void:
	# In the character's parent: a disappearing spirit hides itself (and its children) before the sparkles end.
	var parent: Node = character.get_parent() if character != null else null
	if parent == null:
		return
	var burst := sparkle_burst(colour_for(SPARKLE_COLOUR), height_m)
	burst.name = "AppearSparkles" if appearing else "DisappearSparkles"
	parent.add_child(burst)
	burst.global_position = character.global_position + Vector3(0, position.y, 0)
	burst.emitting = true


## A short rise of soft sparkles (appear / disappear); it frees itself when done.
static func sparkle_burst(colour: Color, height: float) -> CPUParticles3D:
	var p := _particles(16, 1.2, 0.07, colour)
	p.one_shot = true
	p.explosiveness = 0.6
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.22, height * 0.45, 0.22)
	p.position = Vector3(0, height * 0.45, 0)
	p.direction = Vector3.UP
	p.spread = 20.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.6
	p.gravity = Vector3(0, 0.3, 0)
	p.damping_min = 0.4
	p.damping_max = 0.8
	p.finished.connect(p.queue_free)
	return p


func _frost() -> CPUParticles3D:
	var p := _particles(20, 4.0, 0.075, colour_for(FROST_SNOW))
	p.name = "Frost"
	p.emitting = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.45, height_m * 0.4, 0.45)
	p.position = Vector3(0, height_m * 0.7, 0)
	p.direction = Vector3(0.3, -1.0, 0.1)
	p.spread = 35.0
	p.initial_velocity_min = 0.03
	p.initial_velocity_max = 0.08
	p.gravity = Vector3(0, -0.04, 0)
	p.preprocess = 4.0  # already drifting when it appears
	return p


func _flames() -> Node3D:
	var orbit := Node3D.new()
	orbit.name = "Foxfire"
	var colour: Color = colour_for(FOXFIRE_BLUE)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.3)  # a little taller than wide: a soft flame blob
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	shade.albedo_color = colour
	shade.albedo_texture = soft_disc()
	shade.disable_receive_shadows = true
	quad.material = shade
	var radius: float = 0.35 + height_m * 0.1
	for i: int in FOXFIRE_COUNT:
		var flame := MeshInstance3D.new()
		flame.name = "Flame%d" % i
		flame.mesh = quad
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle: float = TAU * i / FOXFIRE_COUNT
		flame.position = Vector3(cos(angle) * radius, height_m * (0.45 + 0.12 * i), sin(angle) * radius)
		orbit.add_child(flame)
	return orbit


func _make_trail() -> CPUParticles3D:
	var p := _particles(14, 0.9, 0.08, colour_for(GLOW_TEAL))
	p.name = "FloatTrail"
	p.emitting = false
	p.local_coords = false  # stays behind as it moves
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.08
	p.position = Vector3(0, 0.05, 0)  # under its hem
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.05
	p.gravity = Vector3(0, 0.05, 0)
	return p


func _light(light_name: String, at: Vector3, reach: float, energy: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = light_name
	light.position = at
	light.light_color = colour_for(LANTERN_ORANGE)
	light.omni_range = reach
	light.omni_attenuation = 1.5  # soft falloff
	light.shadow_enabled = false
	light.light_specular = 0.0
	light.set_meta(&"full_energy", energy)
	light.light_energy = energy * LIGHT_DAY
	add_child(light)
	return light


## Soft round particles that fade in and out (vfx.md: soft, painterly; no hard sprites).
static func _particles(amount: int, lifetime: float, size: float, colour: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(0.3, 1.0))
	grow.add_point(Vector2(1, 0.3))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(colour, 0.0))
	fade.set_color(1, Color(colour, 0.0))
	fade.add_point(0.2, colour)
	fade.add_point(0.7, Color(colour, 0.8))
	p.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	shade.vertex_color_use_as_albedo = true
	shade.albedo_texture = soft_disc()
	quad.material = shade
	p.mesh = quad
	return p


## A soft round blob, bright in the middle and fading to nothing (shared by every spirit effect).
static func soft_disc() -> GradientTexture2D:
	if _soft_disc == null:
		_soft_disc = GradientTexture2D.new()
		_soft_disc.width = 64
		_soft_disc.height = 64
		_soft_disc.fill = GradientTexture2D.FILL_RADIAL
		_soft_disc.fill_from = Vector2(0.5, 0.5)
		_soft_disc.fill_to = Vector2(0.5, 0.0)
		var soft := Gradient.new()
		soft.set_color(0, Color(1, 1, 1, 1))
		soft.set_color(1, Color(1, 1, 1, 0))
		soft.add_point(0.35, Color(1, 1, 1, 0.75))
		_soft_disc.gradient = soft
	return _soft_disc
