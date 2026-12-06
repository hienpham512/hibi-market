class_name LookDev
extends Node3D
## Milestone 1 look-dev scene (docs/mvp-roadmap.md): proves the Hibi Town style
## in 3D before any gameplay. One stall, one field, one tree, stone lanterns,
## one stretch of river embankment with the stylized water (docs/world.md),
## two painted NPCs (a villager by day, a spirit fox by night), shader grass, a
## painted sky, the market camera and the full day -> ōmagatoki -> night cycle.
##
## Preview keys: [ and ] move the hour back/forward, P plays a fast day
## (one game hour per 2 real seconds), 0 returns to the live clock.
## Capture: tools/capture_lookdev.sh renders the comparison shots.

const STALL: String = "res://assets/models/stall_sweets_lv1.glb"
const FIELD: String = "res://assets/models/field_plot_a.glb"
const TREE: String = "res://assets/models/tree_keyaki_a.glb"
const TORO: String = "res://assets/models/prop_toro_a.glb"
const EMBANKMENT: String = "res://assets/models/water_embankment_a.glb"
const EMBANKMENT_STEPS: String = "res://assets/models/water_embankment_steps_a.glb"
const FAR_BANK: String = "res://assets/models/water_bank_far_a.glb"
const WILLOW: String = "res://assets/models/nature_willow_a.glb"
## Willows on the river street, leaning out over the water (world.md): (x, z, yaw).
const WILLOWS: Array[Vector3] = [Vector3(-6.4, 5.1, 0.15), Vector3(8.4, 5.2, -0.3)]
const RIVER_MATERIAL: String = "res://data/water/river.tres"
const LANTERN_REFLECTION_SHADER: Shader = preload("res://src/world/water/lantern_reflection.gdshader")
## Lanterns this close to the near bank (metres, on the land side) light the water.
const REFLECTION_REACH: float = 2.5
const GRASS_TUFT: String = "res://assets/textures/cards/grass_tuft.png"
const SPRITES: String = "res://assets/sprites/placeholder/"
const GROUND_SHADER: Shader = preload("res://src/world/toon/ground.gdshader")
const GRASS_SHADER: Shader = preload("res://src/world/toon/grass.gdshader")
const SPRITE_SHADER: Shader = preload("res://src/world/toon/sprite.gdshader")
const SKY_SHADER: Shader = preload("res://src/world/lighting/painted_sky.gdshader")
## Painted characters: about 1.1 m tall chibi (art bible "Characters").
const CHARACTER_HEIGHT: float = 1.15
const GRASS_COUNT: int = 6500
## The river (docs/world.md "River street"): the near bank's top edge, the far
## bank, the water level (metres below the street) and how far it runs along X.
const RIVER_NEAR_Z: float = 6.0
const RIVER_FAR_Z: float = 12.5
const WATER_LEVEL: float = -0.75
const RIVER_HALF_LENGTH: float = 28.0
## Embankment modules (8 m) along the near bank; the one with steps faces the stall.
const EMBANKMENT_MODULES: Array[float] = [-24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0]
## Places with no grass: the plaza, the stall, the field, the tree's foot, the river street and river (x, z, w, d).
const NO_GRASS: Array[Rect2] = [Rect2(-6.0, -2.5, 12.0, 8.0), Rect2(-8.8, -0.6, 6.6, 4.4), Rect2(-0.4, -7.0, 2.0, 2.0),
	Rect2(-30.0, 4.4, 60.0, 8.6)]
## Fast preview: game hours per real second.
const FAST_HOURS_PER_SECOND: float = 0.5

var camera: MarketCamera
var lighting: DayLighting
var sun: DirectionalLight3D
var world_environment: WorldEnvironment
## Hour shown in preview mode (negative: the live clock).
var preview_hour: float = -1.0
var fast: bool = false
var _hud: Label


func _ready() -> void:
	_build_environment()
	_build_ground()
	var glows: Array[Vector3] = []
	glows.append_array(_place(STALL, Vector3(0, 0, 0), 0.0))
	glows.append_array(_place(FIELD, Vector3(-5.5, 0, 1.6), 0.0))
	glows.append_array(_place(TREE, Vector3(0.6, 0, -6.0), 0.4))  # off the corner diagonals: never hides the stall
	glows.append_array(_place(TORO, Vector3(2.4, 0, 3.4), 0.0))
	glows.append_array(_place(TORO, Vector3(-2.4, 0, 3.4), 0.3))
	_build_river()
	glows.append_array(_place(TORO, Vector3(-4.2, 0, RIVER_NEAR_Z - 1.0), 0.2))  # lanterns along the railing
	glows.append_array(_place(TORO, Vector3(4.6, 0, RIVER_NEAR_Z - 1.0), -0.1))
	var lanterns: Array[Vector3] = merge_points(glows, 0.8)
	for at: Vector3 in lanterns:
		lighting.add_lantern(at)
	_build_lantern_reflections(lanterns)
	_build_grass()
	_add_character("villager_monk", Vector3(0.7, 0, 1.4), false, 1)
	_add_character("villager_farmer", Vector3(-4.2, 0, 3.4), false, 1)
	_add_character("spirit_kitsune", Vector3(-0.9, 0, 1.7), true, 2)
	camera = MarketCamera.new()
	camera.name = "MarketCamera"
	camera.target_position = Vector3(-0.5, 0, 0.8)
	add_child(camera)
	camera.target_position = Vector3(-0.5, 0, 0.8)
	camera.snap()
	_build_hud()
	var folder: String = LookDevCapture.requested_folder()
	if not folder.is_empty():
		var capture := LookDevCapture.new()
		add_child(capture)
		capture.run.call_deferred(self, folder)


func _process(delta: float) -> void:
	if fast:
		preview_hour = fposmod((preview_hour if preview_hour >= 0.0 else GameClock.hour()) + delta * FAST_HOURS_PER_SECOND, 24.0)
	lighting.fixed_hour = preview_hour
	lighting.camera_yaw = camera.yaw()
	if _hud != null:
		var shown: float = lighting.hour()
		_hud.text = "%s · %s%s" % [tr(GameClock.PERIOD_NAMES[GameClock.period_at(shown)]),
			GameClock.clock_text(shown * 60.0, GameLanguage.current()), "" if preview_hour < 0.0 else "  [preview]"]


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match (event as InputEventKey).keycode:
		KEY_BRACKETRIGHT:
			preview_hour = fposmod(lighting.hour() + 0.5, 24.0)
		KEY_BRACKETLEFT:
			preview_hour = fposmod(lighting.hour() - 0.5, 24.0)
		KEY_P:
			fast = not fast
		KEY_0:
			preview_hour = -1.0
			fast = false


## Points closer than `radius` merged into their average (one light per lantern,
## not one per paper window).
static func merge_points(points: Array[Vector3], radius: float) -> Array[Vector3]:
	var groups: Array[Array] = []
	for p: Vector3 in points:
		var placed: bool = false
		for group: Array in groups:
			if (group[0] as Vector3).distance_to(p) <= radius:
				group.append(p)
				placed = true
				break
		if not placed:
			groups.append([p])
	var merged: Array[Vector3] = []
	for group: Array in groups:
		var sum := Vector3.ZERO
		for p: Vector3 in group:
			sum += p
		merged.append(sum / group.size())
	return merged


## Shows the scene at a fixed hour (captures and tests).
func set_hour(at_hour: float) -> void:
	preview_hour = at_hour
	lighting.fixed_hour = at_hour
	lighting.apply_now()


func _build_environment() -> void:
	world_environment = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = SKY_SHADER
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.95
	env.ssao_enabled = true  # soft ambient occlusion in corners (art bible "Shading")
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.2
	env.ssao_light_affect = 0.0
	env.adjustment_enabled = true
	world_environment.environment = env
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 60.0
	sun.light_angular_distance = 1.0
	add_child(sun)
	lighting = DayLighting.new()
	lighting.name = "DayLighting"
	lighting.sun = sun
	lighting.environment = world_environment
	add_child(lighting)


func _build_ground() -> void:
	var material := ShaderMaterial.new()
	material.shader = GROUND_SHADER
	# the land on this side of the river, and the far bank's land beyond it
	for strip: Vector2 in [Vector2(-40.0, RIVER_NEAR_Z), Vector2(RIVER_FAR_Z, 40.0)]:
		var plane := PlaneMesh.new()
		plane.size = Vector2(80, strip.y - strip.x)
		plane.subdivide_width = 8
		plane.subdivide_depth = 8
		var ground := MeshInstance3D.new()
		ground.name = "Ground" if strip.x < 0.0 else "GroundFarBank"
		ground.mesh = plane
		ground.material_override = material
		ground.position = Vector3(0, 0, (strip.x + strip.y) / 2.0)
		add_child(ground)


## One stretch of river (docs/world.md, asset-pipeline section 20): stone
## embankment modules on the near bank (steps down to the water in front of the
## stall), a grassy far bank, a riverbed that deepens toward the middle (so the
## water shows its colour bands) and the stylized water surface.
func _build_river() -> void:
	for x: float in EMBANKMENT_MODULES:
		_place(EMBANKMENT_STEPS if is_zero_approx(x) else EMBANKMENT, Vector3(x, 0, RIVER_NEAR_Z), 0.0)
		_place(FAR_BANK, Vector3(x, 0, RIVER_FAR_Z), PI)
	for willow: Vector3 in WILLOWS:
		_place(WILLOW, Vector3(willow.x, 0, willow.y), willow.z)
	var bed := MeshInstance3D.new()
	bed.name = "RiverBed"
	bed.mesh = river_bed_mesh(RIVER_NEAR_Z, RIVER_FAR_Z, RIVER_HALF_LENGTH)
	var bed_material := ShaderMaterial.new()
	bed_material.shader = ToonMaterials.TOON_SHADER
	bed_material.set_shader_parameter(&"albedo", Color(0.42, 0.46, 0.36))
	bed_material.set_shader_parameter(&"shadow_tint", ToonMaterials.PLANT_SHADOW)
	bed.material_override = bed_material
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bed)
	var water := MeshInstance3D.new()
	water.name = "River"
	var surface := PlaneMesh.new()
	surface.size = Vector2(RIVER_HALF_LENGTH * 2.0, RIVER_FAR_Z - RIVER_NEAR_Z + 1.0)
	surface.subdivide_width = 56
	surface.subdivide_depth = 8
	water.mesh = surface
	water.material_override = load(RIVER_MATERIAL) as Material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = Vector3(0, WATER_LEVEL, (RIVER_NEAR_Z + RIVER_FAR_Z) / 2.0)
	add_child(water)


## Painted light streaks on the water below the lanterns near the bank.
func _build_lantern_reflections(lanterns: Array[Vector3]) -> void:
	var count: int = 0
	for at: Vector3 in lanterns:
		if at.z > RIVER_NEAR_Z or at.z < RIVER_NEAR_Z - REFLECTION_REACH:
			continue
		count += 1
		var card := MeshInstance3D.new()
		card.name = "LanternReflection%d" % count
		var plane := PlaneMesh.new()
		plane.size = Vector2(0.8, 2.6)  # x across the streak, z out over the water (UV y grows with z)
		card.mesh = plane
		var material := ShaderMaterial.new()
		material.shader = LANTERN_REFLECTION_SHADER
		card.material_override = material
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		card.position = Vector3(at.x, WATER_LEVEL + 0.02, RIVER_NEAR_Z + 0.25 + plane.size.y / 2.0)
		add_child(card)


## A riverbed trough across Z (shallow at both banks, deepest in the middle),
## running along X.
static func river_bed_mesh(near_z: float, far_z: float, half_length: float) -> ArrayMesh:
	var width: float = far_z - near_z
	var profile: Array[Vector2] = [Vector2(near_z - 0.3, WATER_LEVEL - 0.6), Vector2(near_z + width * 0.18, WATER_LEVEL - 0.75),
		Vector2(near_z + width * 0.5, WATER_LEVEL - 1.5), Vector2(far_z - width * 0.2, WATER_LEVEL - 0.9), Vector2(far_z + 0.6, WATER_LEVEL - 0.25)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in profile.size() - 1:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		var quad: Array[Vector3] = [Vector3(-half_length, a.y, a.x), Vector3(half_length, a.y, a.x), Vector3(half_length, b.y, b.x), Vector3(-half_length, b.y, b.x)]
		for index: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(quad[index])
	st.generate_normals()
	return st.commit()


## Places a model and gives it the toon look. Returns its glowing parts.
func _place(path: String, at: Vector3, yaw: float) -> Array[Vector3]:
	var scene := load(path) as PackedScene
	if scene == null:
		push_warning("LookDev: missing model %s" % path)
		return []
	var model: Node3D = scene.instantiate()
	add_child(model)
	model.position = at
	model.rotation.y = yaw
	return ToonMaterials.apply(model)


func _build_grass() -> void:
	var tuft := load(GRASS_TUFT) as Texture2D
	var material := ShaderMaterial.new()
	material.shader = GRASS_SHADER
	material.set_shader_parameter(&"tuft", tuft)
	var mesh := _crossed_quads(Vector2(0.42, 0.3))
	mesh.surface_set_material(0, material)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var transforms: Array[Transform3D] = []
	while transforms.size() < GRASS_COUNT:
		var p := Vector2(rng.randf_range(-22, 22), rng.randf_range(-18, 20))
		if NO_GRASS.any(func(r: Rect2) -> bool: return r.has_point(p)):
			continue
		var s: float = rng.randf_range(0.7, 1.3)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.2), s))
		transforms.append(Transform3D(basis, Vector3(p.x, 0, p.y)))
	multimesh.instance_count = transforms.size()
	for i: int in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
	var grass := MultiMeshInstance3D.new()
	grass.name = "Grass"
	grass.multimesh = multimesh
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass)


## Two quads crossed at 90°, standing on the ground (UV y = 0 at the top).
static func _crossed_quads(size: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for angle: float in [0.0, PI / 2.0]:
		var side := Vector3(cos(angle), 0, sin(angle)) * size.x / 2.0
		var corners: Array[Vector3] = [-side, side, side + Vector3.UP * size.y, -side + Vector3.UP * size.y]
		var uvs: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for index: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uvs[index])
			st.add_vertex(corners[index])
	return st.commit()


## A painted character standing at `at` (feet on the ground).
func _add_character(sprite: String, at: Vector3, is_spirit: bool, shown_when: int) -> MeshInstance3D:
	var texture := load(SPRITES + sprite + ".png") as Texture2D
	if texture == null:
		return null
	var height: float = CHARACTER_HEIGHT * (0.75 if is_spirit else 1.0)
	var aspect: float = float(texture.get_width()) / float(texture.get_height())
	var quad := QuadMesh.new()
	quad.size = Vector2(height * aspect, height)
	quad.center_offset = Vector3(0, height / 2.0, 0)
	var material := ShaderMaterial.new()
	material.shader = SPRITE_SHADER
	material.set_shader_parameter(&"picture", texture)
	material.set_shader_parameter(&"spirit", is_spirit)
	material.set_shader_parameter(&"shown_when", shown_when)
	material.set_shader_parameter(&"float_height", 0.25 if is_spirit else 0.0)
	var node := MeshInstance3D.new()
	node.name = sprite
	node.mesh = quad
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.position = at
	# a soft painted blob shadow under the feet (animation.md: "soft painted blob")
	var blob := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2(height * 0.55, height * 0.32)
	blob.mesh = disc
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var gradient := GradientTexture2D.new()
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(0.5, 0.5)
	gradient.fill_to = Vector2(0.5, 0.0)
	var colours := Gradient.new()
	colours.set_color(0, Color(0.30, 0.18, 0.24, 0.45))
	colours.set_color(1, Color(0.30, 0.18, 0.24, 0.0))
	gradient.gradient = colours
	shade.albedo_texture = gradient
	blob.material_override = shade
	blob.position = Vector3(0, 0.02, 0)
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(blob)
	return node


func _build_hud() -> void:
	UiStyle.install_theme()
	var layer := CanvasLayer.new()
	add_child(layer)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override(&"panel", UiStyle.world_pill())
	pill.position = Vector2(12, 10)
	layer.add_child(pill)
	_hud = UiStyle.label("", 11, UiStyle.WORLD_TEXT)
	_hud.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pill.add_child(_hud)
