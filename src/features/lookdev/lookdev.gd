class_name LookDev
extends Node3D
## Milestone 1 look-dev scene (docs/mvp-roadmap.md): proves the Hibi Town style
## in 3D before any gameplay. One stall, one field, one tree, stone lanterns,
## one stretch of river embankment with the stylized water (docs/world.md),
## two 3D placeholder characters (a customer by day, a kitsune by night that
## walks as a fox and takes its half-human shape at the stall; CC0 chibi bases,
## docs/asset-pipeline.md route A), shader grass, a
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
## D1213 (the owner: "remove the willow trees in the market by default"): the river's two willows (the look-dev's and a
## place's own; off for the market).
var river_willows: bool = true
const RIVER_MATERIAL: String = "res://data/water/river.tres"
const LAKE_MATERIAL: String = "res://data/water/lake.tres"
const LANTERN_REFLECTION_SHADER: Shader = preload("res://src/world/water/lantern_reflection.gdshader")
## Lanterns this close to the near bank (metres, on the land side) light the water.
const REFLECTION_REACH: float = 2.5
const GRASS_TUFT: String = "res://assets/textures/cards/grass_tuft.png"
const CUSTOMER: String = "res://assets/models/char_customer_female.glb"
const CUSTOMER_MALE: String = "res://assets/models/char_customer_male.glb"
const SPIRIT_FOX: String = "res://assets/models/spirit_kitsune.glb"
const SPIRIT_FOX_ANIMAL: String = "res://assets/models/spirit_kitsune_fox_placeholder.glb"
## The round characters are built about 2.4 units tall (on KayKit's rig): about 1.2 m in the world.
const CHIBI_SCALE: float = 0.5
const GROUND_SHADER: Shader = preload("res://src/world/toon/ground.gdshader")
const GRASS_SHADER: Shader = preload("res://src/world/toon/grass.gdshader")
const BLADES_SHADER: Shader = preload("res://src/world/toon/grass_blades.gdshader")
const FLOWER_SHARE: float = 0.025  # (D166/D167: of the grass patches, those with a clump of small wild flowers)
const TALL_SHARE: float = 0.04  # (D167: those with a tall tuft among the short grass)
const LAWN_FLOWERS: String = "res://assets/models/world/lawn_flowers_a.glb"
const LAWN_MUSHROOMS: String = "res://assets/models/world/lawn_mushrooms_a.glb"
const LAWN_REEDS: String = "res://assets/models/world/lawn_reeds_a.glb"
const LAWN_STONE: String = "res://assets/models/world/lawn_stone_a.glb"
const MUSHROOM_SHARE: float = 0.022  # (D167: those with a few little mushrooms)
const LAWN_TEXTURE: String = "res://assets/textures/ground/lawn_a.png"
const REAL_GRASS: bool = true
const CLEAR_WATER_SHADER: Shader = preload("res://src/world/water/clear_water.gdshader")  # (D165: modelled grass blades and wild flowers instead of painted tuft cards)
const SKY_SHADER: Shader = preload("res://src/world/lighting/painted_sky.gdshader")
const GRASS_COUNT: int = 6500
const GRASS_TINT_A: Color = Color(0.98, 1.1, 0.7)  # (D993; was 0.66, 0.74, 0.52)
const GRASS_TINT_B: Color = Color(0.8, 0.96, 0.58)  # (D993; was 0.5, 0.62, 0.42)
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
var customer: MarketCharacter
var customer_male: MarketCharacter
var spirit: MarketCharacter
var fast: bool = false
var _hud: Label
## The ground's material (a scene on the look-dev sets its plaza or street).
var ground_material: ShaderMaterial
## The land and water bed of a big place (null: the look-dev's flat strips and river trough).
var terrain: WorldTerrain


func _ready() -> void:
	_build_environment()
	await BuildBudget.pause()  # (D462: while loading, the screen gets its frames between the steps)
	await _build_ground()
	await BuildBudget.pause()
	@warning_ignore("redundant_await")  # (a place may build over several frames: its override awaits)
	var lanterns: Array[Vector3] = merge_points(await _build_props(), 0.8)
	for at: Vector3 in lanterns:
		lighting.add_lantern(at)
	_build_lantern_reflections(lanterns)
	await BuildBudget.pause()
	await _build_grass()
	await BuildBudget.pause()
	_after_grass()
	_build_characters()
	await BuildBudget.pause()
	camera = MarketCamera.new()
	camera.name = "MarketCamera"
	camera.limits = _camera_limits()
	camera.target_position = _camera_start()
	add_child(camera)
	camera.target_position = _camera_start()
	camera.snap()
	_build_hud()
	var folder: String = LookDevCapture.requested_folder()
	if not folder.is_empty():
		var capture := LookDevCapture.new()
		add_child(capture)
		capture.run.call_deferred(self, folder)


## The models of this scene and the river; returns their glowing parts (the lanterns get lights). A scene built on
## the look-dev (the market) gives its own.
func _build_props() -> Array[Vector3]:
	var glows: Array[Vector3] = []
	glows.append_array(_place(STALL, Vector3(0, 0, 0), 0.0))
	glows.append_array(_place(FIELD, Vector3(-5.5, 0, 1.6), 0.0))
	glows.append_array(_place(TREE, Vector3(0.6, 0, -6.0), 0.4))  # off the corner diagonals: never hides the stall
	glows.append_array(_place(TORO, Vector3(2.4, 0, 3.4), 0.0))
	glows.append_array(_place(TORO, Vector3(-2.4, 0, 3.4), 0.3))
	_build_river()
	glows.append_array(_place(TORO, Vector3(-4.2, 0, RIVER_NEAR_Z - 1.0), 0.2))  # lanterns along the railing
	glows.append_array(_place(TORO, Vector3(4.6, 0, RIVER_NEAR_Z - 1.0), -0.1))
	return glows


## The characters walking about (the look-dev's two customers and the fox spirit).
func _build_characters() -> void:
	# the customer browses the stall and strolls along the river street; the fox
	# spirit visits the same counter at night
	customer = _add_character(CUSTOMER, MarketCharacter.Shown.DAY, [Vector3(0.7, 0, 1.4), Vector3(2.4, 0, 4.6), Vector3(-2.0, 0, 4.4)])
	customer.model_scale = CHIBI_SCALE
	customer.walk_speed = 0.6
	customer_male = _add_character(CUSTOMER_MALE, MarketCharacter.Shown.DAY, [Vector3(-1.6, 0, 2.0), Vector3(-3.6, 0, 3.8), Vector3(1.8, 0, 3.2)])
	customer_male.model_scale = CHIBI_SCALE
	customer_male.walk_speed = 0.5
	spirit = _add_character(SPIRIT_FOX, MarketCharacter.Shown.NIGHT, [Vector3(-0.8, 0, 1.5), Vector3(-2.2, 0, 0.6), Vector3(0.9, 0, 2.2)])
	spirit.model_scale = CHIBI_SCALE
	spirit.animal_scene = load(SPIRIT_FOX_ANIMAL) as PackedScene
	spirit.walk_as_animal = true
	spirit.float_height = 0.08
	spirit.shadow_size = 0.5
	for character: MarketCharacter in [customer, customer_male, spirit]:
		add_child(character)
		character.walk(character.waypoints)


## Where the river street's embankment modules go (x of each 8 m module; the one at 0 has the steps).
func _embankment_xs() -> Array[float]:
	return EMBANKMENT_MODULES


## Where grass tufts grow, and how many.
func _grass_area() -> Rect2:
	return Rect2(-22, -18, 44, 38)


func _grass_count() -> int:
	return int(GRASS_COUNT * (0.7 if ToonMaterials.soft_world else 1.0))


## The ground's strips along Z (from, to): this side of the river and the far bank (the farm has no river).
func _ground_strips() -> Array[Vector2]:
	return [Vector2(-40.0, RIVER_NEAR_Z), Vector2(RIVER_FAR_Z, 40.0)]


## The camera's limits (null: the default, data/camera/market_camera.tres).
func _camera_limits() -> CameraLimits:
	return null


## Where the camera starts looking.
func _camera_start() -> Vector3:
	return Vector3(-0.5, 0, 0.8)


## Where no grass grows (the plaza, paths, model footprints).
func _no_grass() -> Array[Rect2]:
	return NO_GRASS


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
	sun.shadow_blur = 1.0
	# a wider normal bias: the characters' rounded low-poly faces shadowed themselves in grainy specks on the cheeks
	# and under the chin (the owner, 7 Dec: "something scratches the face")
	sun.shadow_normal_bias = 2.5
	sun.shadow_bias = 0.04
	# more filter taps: the default soft-shadow filter dithers into visible grain on close-ups
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if GraphicsQuality.current() == GraphicsQuality.Level.LOW
		else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if ToonMaterials.soft_world else RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	sun.directional_shadow_max_distance = 45.0 if ToonMaterials.soft_world else 60.0
	if ToonMaterials.soft_world:  # (two cascades, not four: half the shadow passes, D120)
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.light_angular_distance = 1.0
	add_child(sun)
	lighting = DayLighting.new()
	lighting.name = "DayLighting"
	lighting.sun = sun
	lighting.environment = world_environment
	add_child(lighting)


## A body of water's material, in the soft style when it is on (D117).
static func _water(path: String) -> Material:
	var m := load(path) as ShaderMaterial
	if m != null:
		m.set_shader_parameter(&"soft", ToonMaterials.soft_world)
	if m != null and REAL_GRASS and ToonMaterials.soft_world:  # (D186: clear see-through water, like the fish pond's)
		var clear := ShaderMaterial.new()
		clear.shader = CLEAR_WATER_SHADER
		var speed: Variant = m.get_shader_parameter(&"flow_speed")
		var dir: Variant = m.get_shader_parameter(&"flow_direction")
		clear.set_shader_parameter(&"flow_speed", float(speed) * 0.6 if speed != null else 0.0)
		if dir != null:
			clear.set_shader_parameter(&"flow_direction", dir)
		clear.set_shader_parameter(&"murk", 0.75 if path.contains("lake") else 0.95)
		clear.set_shader_parameter(&"deep_colour", Color(0.08, 0.16, 0.23) if path.contains("lake") else Color(0.08, 0.17, 0.22))  # (D862, the owner: "remove this green thing under water": deep water blue, not green)
		return clear
	return m


func _build_ground() -> void:
	var material := ShaderMaterial.new()
	material.shader = GROUND_SHADER
	ground_material = material
	material.set_shader_parameter(&"soft", ToonMaterials.soft_world)  # (the soft style: D115)
	if REAL_GRASS and ToonMaterials.soft_world:  # (D168: the ground itself a dense lawn under the modelled blades)
		material.set_shader_parameter(&"use_lawn", true)
		material.set_shader_parameter(&"lawn", load(LAWN_TEXTURE))
	terrain = _terrain()
	if terrain != null:
		await _build_terrain(material)
		return
	# the land on this side of the river, and the far bank's land beyond it
	for strip: Vector2 in _ground_strips():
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
	for x: float in _embankment_xs():
		_place(EMBANKMENT_STEPS if is_zero_approx(x) else EMBANKMENT, Vector3(x, 0, RIVER_NEAR_Z), 0.0)
		if terrain == null:  # (polish-02 #37: on real land the far bank is the land itself, dressed by RiverBanks)
			_place(FAR_BANK, Vector3(x, 0, RIVER_FAR_Z), PI)
	for willow: Vector3 in (WILLOWS if river_willows else []):
		_place(WILLOW, Vector3(willow.x, 0, willow.y), willow.z)
	if terrain != null:  # (the terrain is the river's bed, its water is the world's water)
		return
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
	water.material_override = _water(RIVER_MATERIAL)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = Vector3(0, WATER_LEVEL, (RIVER_NEAR_Z + RIVER_FAR_Z) / 2.0)
	add_child(water)


## The terrain (land and water beds) and the water over it: the river's flowing water along the river street, calm
## lake water everywhere else (the land rises out of it).
func _build_terrain(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"terrain", true)
	material.set_shader_parameter(&"water_level", WATER_LEVEL)
	var land := MeshInstance3D.new()
	land.name = "Terrain"
	land.mesh = await terrain.build_mesh()
	land.material_override = material
	add_child(land)
	var lake_material := _water(LAKE_MATERIAL)
	var x0: float = terrain.centre.x - terrain.size.x / 2.0
	var x1: float = terrain.centre.x + terrain.size.x / 2.0
	var z0: float = terrain.centre.y - terrain.size.y / 2.0
	var z1: float = terrain.centre.y + terrain.size.y / 2.0
	# the water reaches the horizon beyond the land (a ring of big planes around the terrain's own)
	for far: Rect2 in [Rect2(x0 - 2000.0, z0 - 2000.0, 4000.0 + x1 - x0, 2000.0), Rect2(x0 - 2000.0, z1, 4000.0 + x1 - x0, 2000.0),
			Rect2(x0 - 2000.0, z0, 2000.0, z1 - z0), Rect2(x1, z0, 2000.0, z1 - z0)]:
		var sea := MeshInstance3D.new()
		sea.name = "FarWater"
		var plane := PlaneMesh.new()
		plane.size = far.size
		sea.mesh = plane
		sea.material_override = lake_material
		sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sea.position = Vector3(far.get_center().x, WATER_LEVEL, far.get_center().y)
		add_child(sea)
	var river := _river_rect()
	var pieces: Array[Array] = [[Rect2(x0, z0, x1 - x0, river.position.y - z0), lake_material],
		[Rect2(x0, river.end.y, x1 - x0, z1 - river.end.y), lake_material],
		[Rect2(x0, river.position.y, river.position.x - x0, river.size.y), lake_material],
		[Rect2(river.end.x, river.position.y, x1 - river.end.x, river.size.y), lake_material]]
	if river.has_area():
		pieces.append([river, _water(RIVER_MATERIAL)])
	for piece: Array in pieces:
		var r: Rect2 = piece[0]
		if not r.has_area():
			continue
		var water := MeshInstance3D.new()
		water.name = "Water"
		var plane := PlaneMesh.new()
		plane.size = r.size
		plane.subdivide_width = clampi(int(r.size.x / 4.0), 1, 80)
		plane.subdivide_depth = clampi(int(r.size.y / 4.0), 1, 80)
		water.mesh = plane
		water.material_override = piece[1]
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		water.position = Vector3(r.get_center().x, WATER_LEVEL, r.get_center().y)
		add_child(water)
	if not terrain.rivers.is_empty():  # (polish-02 #37: natural banks: pebbles, stones, reeds, grass along the shore)
		var banks := RiverBanks.new()
		banks.name = "RiverBanks"
		banks.terrain = terrain
		banks.water_level = WATER_LEVEL
		banks.keep_clear = _bank_clear()
		add_child(banks)
		await banks.build()
	if REAL_GRASS and ToonMaterials.soft_world:  # (D186: fish, lotus, weeds and ducks in the rivers and lakes)
		var life := RiverLife.new()
		life.name = "RiverLife"
		life.terrain = terrain
		life.water_level = WATER_LEVEL
		add_child(life)


## Where the river's banks are left bare (a stone quay, a waterfall's foot): world rects.
func _bank_clear() -> Array[Rect2]:
	return []


## Where the river's flowing water is (x, z rectangle); none for a place without the river street.
func _river_rect() -> Rect2:
	return Rect2()


## The land of a big place (null: the look-dev's flat ground).
func _terrain() -> WorldTerrain:
	return null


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


## After the grass and its extras are scattered (polish-03 #25: the market splits them into tiles culled by distance).
func _after_grass() -> void:
	pass


func _build_grass() -> void:
	var mesh: ArrayMesh
	var material := ShaderMaterial.new()
	if REAL_GRASS:  # (D165: modelled blades, no painted card)
		material.shader = BLADES_SHADER
		# (D993, the owner: "the grass is too dark": fresher, lighter blades, still each its own green)
		material.set_shader_parameter(&"tint_a", GRASS_TINT_A)
		material.set_shader_parameter(&"tint_b", GRASS_TINT_B)
		mesh = _blade_tuft()
	else:
		var tuft := load(GRASS_TUFT.replace(".png", "_soft.png") if ToonMaterials.soft_world else GRASS_TUFT) as Texture2D  # (fine blades: D117)
		material.shader = GRASS_SHADER
		material.set_shader_parameter(&"tuft", tuft)
		if ToonMaterials.soft_world:  # (deeper tufts to sit in the soft ground: D115)
			material.set_shader_parameter(&"tint_a", Color(0.78, 0.8, 0.68))
			material.set_shader_parameter(&"tint_b", Color(0.58, 0.64, 0.52))
		mesh = _crossed_quads(Vector2(0.42, 0.3))
	mesh.surface_set_material(0, material)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var transforms: Array[Transform3D] = []
	var no_grass: Array[Rect2] = _no_grass()
	var area: Rect2 = _grass_area()
	var wanted: int = int(_grass_count() * GraphicsQuality.grass_share())  # (D201: fewer on Medium and Low)
	var tries: int = 0
	while transforms.size() < wanted and tries < wanted * 6:
		tries += 1
		if tries % 256 == 0:
			await BuildBudget.pause()
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if no_grass.any(func(r: Rect2) -> bool: return r.has_point(p)):
			continue
		var s: float = rng.randf_range(0.7, 1.3)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.2), s))
		var y: float = 0.0
		if terrain != null:
			y = terrain.height(p.x, p.y)
			if y < WATER_LEVEL + 0.45 or terrain.slope(p.x, p.y) > 0.45:
				continue
		transforms.append(Transform3D(basis, Vector3(p.x, y, p.y)))
	multimesh.instance_count = transforms.size()
	for i: int in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
	var grass := MultiMeshInstance3D.new()
	grass.name = "Grass"
	grass.multimesh = multimesh
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass)
	if REAL_GRASS:
		await BuildBudget.pause()
		_build_extras(transforms, material)
	if ToonMaterials.soft_world and terrain != null:
		await BuildBudget.pause()
		await _build_shore(area, no_grass)


## The soft style's banks (D117): tall reeds in clumps where the land meets the water, and mossy stones half in it.
func _build_shore(area: Rect2, no_grass: Array[Rect2]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var reeds: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	var tries: int = 0
	while (reeds.size() < 500 or stones.size() < 150) and tries < 200000:
		tries += 1
		if tries % 512 == 0:
			await BuildBudget.pause()
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		var y: float = terrain.height(p.x, p.y)
		if y < WATER_LEVEL - 0.12 or y > WATER_LEVEL + 0.4 or no_grass.any(func(r: Rect2) -> bool: return r.has_point(p)):
			continue
		if rng.randf() < 0.3 and reeds.size() < 500:
			for k: int in rng.randi_range(2, 4):  # (a clump, with gaps between clumps)
				var q: Vector2 = p + Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.35, 0.35))
				var sc: float = rng.randf_range(0.8, 1.4)
				var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(1.6, 2.6), sc))
				reeds.append(Transform3D(basis, Vector3(q.x, maxf(terrain.height(q.x, q.y), WATER_LEVEL - 0.05), q.y)))
		elif stones.size() < 150:
			var sc: float = rng.randf_range(0.18, 0.45)
			var basis := Basis(Vector3(rng.randf(), 1.0, rng.randf()).normalized(), rng.randf() * TAU).scaled(Vector3(sc * 1.4, sc * 0.6, sc))
			stones.append(Transform3D(basis, Vector3(p.x, y - sc * 0.15, p.y)))
	var reed_mat := ShaderMaterial.new()
	reed_mat.shader = GRASS_SHADER
	reed_mat.set_shader_parameter(&"tuft", load(GRASS_TUFT.replace(".png", "_soft.png")))
	reed_mat.set_shader_parameter(&"tint_a", Color(0.66, 0.66, 0.5))
	reed_mat.set_shader_parameter(&"tint_b", Color(0.48, 0.55, 0.4))
	var reed_mesh: Mesh = scene_mesh(LAWN_REEDS)  # (D206: realistic reeds, not crossed cards)
	if reed_mesh == null:
		reed_mesh = _crossed_quads(Vector2(0.5, 0.55))
		reed_mesh.surface_set_material(0, reed_mat)
	_multimesh("Reeds", reed_mesh, reeds, false)
	var stone_mesh: Mesh = scene_mesh(LAWN_STONE)  # (D206: faceted natural stones, not spheres)
	if stone_mesh == null:
		stone_mesh = SphereMesh.new()
		stone_mesh.material = ToonMaterials.material_for(ToonMaterials.parse("StoneBank"), _plain_source(Color(0.46, 0.46, 0.40)))
	_multimesh("BankStones", stone_mesh, stones, true)


## D206: a realistic model (a .glb from tools/blender/real_props.py) as one mesh for a MultiMesh: its parts joined,
## one surface per material, the world's materials on them (ToonMaterials), levels of detail made so the far copies
## draw light. Shared: the same model is made once.
static var _scene_meshes: Dictionary = {}


static func scene_mesh(path: String) -> ArrayMesh:
	if _scene_meshes.has(path):
		return _scene_meshes[path]
	var scene := load(path) as PackedScene if ResourceLoader.exists(path) else null
	if scene == null:
		_scene_meshes[path] = null
		return null
	var root: Node3D = scene.instantiate()
	ToonMaterials.apply(root, true)
	var by_mat: Dictionary = {}  # material -> SurfaceTool
	var mats: Dictionary = {}
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var t: Transform3D = Transform3D()
		var p: Node = mi
		while p != null and p != root:
			if p is Node3D:
				t = (p as Node3D).transform * t
			p = p.get_parent()
		for sidx: int in mi.mesh.get_surface_count():
			var mat: Material = mi.get_active_material(sidx)
			var key: int = mat.get_instance_id() if mat != null else 0
			if not by_mat.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				by_mat[key] = st
				mats[key] = mat
			(by_mat[key] as SurfaceTool).append_from(mi.mesh, sidx, t)
	var im := ImporterMesh.new()
	for key: int in by_mat:
		var st: SurfaceTool = by_mat[key]
		st.index()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, mats[key])
	im.generate_lods(25.0, 60.0, [])
	var mesh: ArrayMesh = im.get_mesh()
	root.free()
	_scene_meshes[path] = mesh
	return mesh


static func _plain_source(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


func _multimesh(node_name: String, mesh: Mesh, at: Array[Transform3D], shadows: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i: int in at.size():
		mm.set_instance_transform(i, at[i])
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Two quads crossed at 90°, standing on the ground (UV y = 0 at the top).
## D165/D167: among the short grass, a few tall tufts, clumps of small wild flowers (white, yellow, pink or violet:
## the instance's custom colour tints the petals) and little mushrooms.
func _build_extras(spots: Array[Transform3D], material: ShaderMaterial) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var colours: Array[Color] = [Color(0.97, 0.96, 0.92), Color(0.97, 0.96, 0.92), Color(1.0, 0.86, 0.32),
		Color(0.98, 0.66, 0.78), Color(0.72, 0.6, 0.92)]
	# D206: the wild flowers and mushrooms are realistic models (real_props.py lawn_*), their own materials
	var sets: Array = [["LongGrass", _blade_tuft(true), TALL_SHARE],
		["WildFlowers", scene_mesh(LAWN_FLOWERS), FLOWER_SHARE * 1.6],
		["Mushrooms", scene_mesh(LAWN_MUSHROOMS), MUSHROOM_SHARE * 0.45]]
	for entry: Array in sets:
		var mesh: ArrayMesh = entry[1]
		if mesh == null:
			continue
		if entry[0] == "LongGrass":
			mesh.surface_set_material(0, material)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		var picked: Array[Transform3D] = []
		for t: Transform3D in spots:
			if rng.randf() < float(entry[2]):
				var s: float = rng.randf_range(0.8, 1.2)
				picked.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), t.origin + Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15))))
		mm.instance_count = picked.size()
		for i: int in picked.size():
			mm.set_instance_transform(i, picked[i])
			mm.set_instance_custom_data(i, colours[rng.randi() % colours.size()])
		var node := MultiMeshInstance3D.new()
		node.name = String(entry[0])
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## D167: a clump of two or three little mushrooms: a pale stem and a domed cap (brown, or now and then red with white
## spots), still (UV.y 1: no sway).
static func _mushroom_clump() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for f: int in 3:
		var a: float = f * TAU / 3.0 + rng.randf_range(-0.5, 0.5)
		var at := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.0, 0.06)
		var h: float = rng.randf_range(0.05, 0.09)
		var cr: float = rng.randf_range(0.04, 0.065)
		var red: bool = f == 0 and rng.randf() < 0.4
		var cap: Color = Color(0.85, 0.22, 0.16) if red else [Color(0.62, 0.42, 0.26), Color(0.74, 0.56, 0.36)][rng.randi() % 2]
		var seg: int = 8
		for k: int in seg:  # (the stem: a short tube)
			var a0: float = k * TAU / seg
			var a1: float = (k + 1) * TAU / seg
			var sr: float = cr * 0.32
			var q: Array[Vector3] = [at + Vector3(cos(a0), 0, sin(a0)) * sr, at + Vector3(cos(a1), 0, sin(a1)) * sr,
				at + Vector3(cos(a1) * sr, h, sin(a1) * sr), at + Vector3(cos(a0) * sr, h, sin(a0) * sr)]
			for index: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color(0.9, 0.86, 0.76, 0.0) * (0.8 if index < 2 else 1.0))
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0.5, 1.0))
				st.add_vertex(q[index])
		var top := at + Vector3(0, h + cr * 0.7, 0)
		for k: int in seg:  # (the cap: a low dome over a dark gill ring)
			var a0: float = k * TAU / seg
			var a1: float = (k + 1) * TAU / seg
			var r0 := at + Vector3(cos(a0) * cr, h, sin(a0) * cr)
			var r1 := at + Vector3(cos(a1) * cr, h, sin(a1) * cr)
			var m0 := at + Vector3(cos(a0) * cr * 0.7, h + cr * 0.5, sin(a0) * cr * 0.7)
			var m1 := at + Vector3(cos(a1) * cr * 0.7, h + cr * 0.5, sin(a1) * cr * 0.7)
			for tri: Array in [[r0, r1, m1, 0.9], [r0, m1, m0, 0.9], [m0, m1, top, 1.05]]:
				for v: int in 3:
					var c: Color = cap * float(tri[3])
					if red and v == 2 and rng.randf() < 0.3:
						c = Color(0.98, 0.96, 0.9)  # (white spots)
					c.a = 0.0
					st.set_color(c)
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2(0.5, 1.0))
					st.add_vertex(tri[v])
			var under: Array[Vector3] = [r1, r0, at + Vector3(0, h, 0)]
			for v: Vector3 in under:
				st.set_color(Color(0.5, 0.4, 0.32, 0.0))
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0.5, 1.0))
				st.add_vertex(v)
	return st.commit()


## D165: a grass tuft of single blades: ten thin tapering blades curving out from the root, each its own green
## (now and then a dry one), dark at the root and light at the tip (UV.y: 1 root .. 0 tip, for the sway).
static func _blade_tuft(tall: bool = false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 if not tall else 6
	var blades: int = 16 if tall else 20  # (D167: short lawn patches, dense; now and then a tall tuft)
	var spread: float = 0.08 if tall else 0.26
	var hmin: float = 0.22 if tall else 0.05
	var hmax: float = 0.44 if tall else 0.11
	var greens: Array[Color] = [Color(0.22, 0.46, 0.10), Color(0.30, 0.54, 0.12), Color(0.40, 0.62, 0.16), Color(0.18, 0.40, 0.14)]
	for b: int in blades:
		var a: float = rng.randf() * TAU
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x).rotated(Vector3.UP, rng.randf_range(-0.5, 0.5))
		var root := dir * rng.randf_range(0.0, spread)  # (D166: a patch half a metre wide, for full ground cover)
		var h: float = rng.randf_range(hmin, hmax)
		var lean: float = rng.randf_range(0.04, 0.15) * (1.0 if tall else 0.5)
		var w: float = rng.randf_range(0.02, 0.032)
		var base: Color = Color(0.6, 0.58, 0.32) if rng.randf() < 0.08 else greens[rng.randi() % greens.size()]
		var rows: Array[float] = [0.0, 0.55, 1.0]  # (D166: one quad and the tip: 3 triangles a blade)
		var pts: Array[Vector3] = []
		for t: float in rows:
			pts.append(root + dir * lean * t * t + Vector3.UP * h * t)
		for r: int in 2:
			var t0: float = rows[r]
			var t1: float = rows[r + 1]
			var w0: float = w * pow(1.0 - t0, 0.7)
			var w1: float = w * pow(1.0 - t1, 0.7)
			var quad: Array[Vector3] = [pts[r] - side * w0, pts[r] + side * w0, pts[r + 1] + side * w1, pts[r + 1] - side * w1]
			var ts: Array[float] = [t0, t0, t1, t1]
			var order: Array[int] = [0, 1, 2, 0, 2, 3]
			if r == 1:
				order = [0, 1, 2]  # (the tip: one triangle)
			for index: int in order:
				var t: float = ts[index]
				var c: Color = base * lerpf(0.42, 1.08, t) * (1.1 if index == 0 or index == 3 else 0.86)  # (D168: one half lit, one in shade, like a leaf's fold)
				c.a = 0.0
				st.set_color(c)
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0.5, 1.0 - t))
				st.add_vertex(quad[index])
	return st.commit()


## D165: a clump of three small flowers: a thin stem each and a head of five petals round a yellow eye; petals carry
## vertex alpha 1 (tinted per flower).
static func _flower_clump() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for f: int in 3:
		var a: float = f * TAU / 3.0 + rng.randf_range(-0.4, 0.4)
		var root := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.02, 0.07)
		var h: float = rng.randf_range(0.12, 0.22)
		var head := root + Vector3(cos(a) * 0.03, h, sin(a) * 0.03)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.006
		var stem: Array[Vector3] = [root - side, root + side, head + side, head - side]
		var sts: Array[float] = [0.0, 0.0, 1.0, 1.0]
		for index: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color(0.3, 0.48, 0.18, 0.0) * lerpf(0.6, 1.0, sts[index]))
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5, 1.0 - sts[index]))
			st.add_vertex(stem[index])
		var pr: float = rng.randf_range(0.024, 0.036)
		var rot: float = rng.randf() * TAU
		for k: int in 5:
			var pa: float = rot + k * TAU / 5.0
			var d := Vector3(cos(pa), 0.25, sin(pa)).normalized()
			var s := Vector3(-sin(pa), 0, cos(pa)) * pr * 0.42
			var tip := head + d * pr * 1.6
			var mid := head + d * pr * 0.9
			var petal: Array[Vector3] = [head, mid + s, tip, mid - s]
			for index: int in [0, 1, 2, 0, 2, 3]:
				var c := Color(1, 1, 1, 1.0) * (0.86 if index == 0 else 1.0)
				c.a = 1.0
				st.set_color(c)
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0.5, 0.0))
				st.add_vertex(petal[index])
		var e: float = pr * 0.45
		var eye: Array[Vector3] = [head + Vector3(-e, 0.004, -e), head + Vector3(e, 0.004, -e), head + Vector3(e, 0.004, e), head + Vector3(-e, 0.004, e)]
		for index: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color(0.95, 0.72, 0.18, 0.0))
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5, 0.0))
			st.add_vertex(eye[index])
	return st.commit()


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


## A 3D character on a looping path; it starts waiting at the first point,
## turned toward the stall. Added to the scene by the caller (after settings).
func _add_character(path: String, shown: MarketCharacter.Shown, points: Array[Vector3]) -> MarketCharacter:
	var character := MarketCharacter.new()
	character.name = path.get_file().get_basename()
	character.model_scene = load(path) as PackedScene
	character.shown = shown
	character.lighting = lighting
	character.face_point = Vector3(0, 0, 0)
	character.position = points[0]
	character.waypoints = PackedVector3Array(points)
	character.rotation.y = atan2(-points[0].x, -points[0].z)
	return character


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
