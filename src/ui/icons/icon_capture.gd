extends Node
## Writes the full art (level 2, D76): assets/ui/art/items/<id>.png, 256 px, transparent, one per model in
## assets/models/items (tools/blender/item_icons.py), plus the shop's pictures (catalog_<id>, one per catalogue entry:
## a decoration's model, a stall's first level), seen from a little above and to the left in the world's morning
## light with the world's toon materials, so the icons match the art. A dev tool, run from a synced copy, windowed:
##   godot --path <copy> res://src/ui/icons/icon_capture.tscn -- [--icon-out=<folder>]   (tools/capture_icons.sh)

const SOURCE: String = "res://assets/models/items_src"  # (D302: built in the test copy only: tools/capture_icons.sh)
const CATALOG: String = "res://data/catalog/catalog.tres"
const OUT: String = "res://assets/ui/art/items"
## Polish-01 item 29 (D301): pictures that are the world's own models (no separate goods model).
const WORLD_ICONS: Dictionary = {"storehouse": "res://assets/models/world/farm_kura_storehouse.glb",
	"fishing_rod": "res://assets/models/world/fishing_rod_a.glb",  # (D869: the rod's own picture, not its line icon)
	"shop": "res://assets/models/world/store_vegetable_lv1.glb", "home": "res://assets/models/world/town_machiya_a.glb",
	# (D505, the owner: "factory cards show the building, not its goods": the farm's own workshops)
	"fac_sweets_kitchen": "res://assets/models/world/ws_sweets_kitchen_lv2.glb",
	"fac_tea_roaster": "res://assets/models/world/ws_tea_roaster_lv2.glb",
	"fac_tofu_press": "res://assets/models/world/ws_tofu_press_lv2.glb",
	"fac_grill": "res://assets/models/world/ws_grill_lv2.glb",
	"fac_noodle_stall": "res://assets/models/world/ws_noodle_stall_lv2.glb",
	"fac_sushi_bench": "res://assets/models/world/ws_sushi_bench_lv2.glb"}
## D301: the goods' models are made the world's way (tools/blender/item_icons_real.py) and drawn in the world's look;
## the glossy toy look (D145) is kept only for an old model run with --glossy.
static var glossy_goods: bool = false
const SIZE: int = 256
const RENDER_SIZE: int = 768
const FOV: float = 24.0
const YAW_DEG: float = 24.0
const PITCH_DEG: float = 30.0

var _viewport: SubViewport
var _camera: Camera3D
var _lighting: DayLighting
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _sun_energy: float = 1.0


func _ready() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(RENDER_SIZE, RENDER_SIZE)
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.adjustment_enabled = true
	world.environment = env
	_viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = false
	_viewport.add_child(sun)
	_sun = sun
	_fill = DirectionalLight3D.new()  # (the goods' cool fill from the other side, D145)
	_fill.light_color = Color(0.78, 0.86, 1.0)
	_fill.light_energy = 0.45
	_fill.rotation = Vector3(deg_to_rad(-25.0), deg_to_rad(YAW_DEG + 150.0), 0.0)
	_fill.visible = false
	_viewport.add_child(_fill)
	_lighting = DayLighting.new()
	_lighting.sun = sun
	_lighting.environment = world
	_lighting.fixed_hour = 11.0
	_lighting.camera_yaw = deg_to_rad(YAW_DEG) + MarketCamera.DEFAULT_YAW
	_viewport.add_child(_lighting)
	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.current = true
	_viewport.add_child(_camera)
	_run.call_deferred()


func _run() -> void:
	var folder: String = ProjectSettings.globalize_path(OUT)
	var only: PackedStringArray = []  # (--only=a,b: just those pictures)
	var models: String = ""  # (D299, the icon redraw's test: --models=res://folder renders those, in the world's look)
	var extra: Array = []  # (--extra=name=res://path.glb,...: world models as icons too)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--icon-out="):
			folder = arg.trim_prefix("--icon-out=")
		elif arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",", false)
		elif arg == "--glossy":
			glossy_goods = true
		elif arg.begins_with("--models="):
			models = arg.trim_prefix("--models=")
		elif arg.begins_with("--extra="):
			for pair: String in arg.trim_prefix("--extra=").split(",", false):
				var kv: PackedStringArray = pair.split("=", false, 1)
				if kv.size() == 2:
					extra.append([kv[1], kv[0]])
	DirAccess.make_dir_recursive_absolute(folder)
	_lighting.apply_now()
	_sun_energy = _sun.light_energy
	var jobs: Array = []  # [model path, picture name]
	if not models.is_empty():
		for file: String in ResourceLoader.list_directory(models):
			if file.ends_with(".glb"):
				jobs.append([models.path_join(file), file.get_basename()])
		jobs.append_array(extra)
	for file: String in (ResourceLoader.list_directory(SOURCE) if models.is_empty() else PackedStringArray()):
		if file.ends_with(".glb"):
			jobs.append([SOURCE.path_join(file), file.get_basename()])
	if models.is_empty():
		for id: String in WORLD_ICONS:
			jobs.append([String(WORLD_ICONS[id]), id])
	var catalog := load(CATALOG) as DecorCatalog if models.is_empty() else null
	if catalog != null:
		for e: Dictionary in catalog.entries:
			var path: String = String(e.get("model", "")) if String(e.kind) == "decor" else String((e.get("levels", [""]) as Array)[0])
			if not path.is_empty() and ResourceLoader.exists(path):
				jobs.append([path, "catalog_" + String(e.id)])
	for file: String in (ResourceLoader.list_directory("res://data/town") if models.is_empty() else PackedStringArray()):  # (town_<id>)
		var t := load("res://data/town".path_join(file)) as TownBuildingData
		if t != null and not t.levels.is_empty() and ResourceLoader.exists(t.levels[0]):
			jobs.append([t.levels[0], "town_" + String(t.id)])
	if models.is_empty():
		# polish-04 #21 (the owner: "new factory icons that match the new art (filled icons)"): every farm building's
		# picture from its own model (fac_<id>); polish-04 #22: every animal's from its model (animal_<id>)
		for f: String in ResourceLoader.list_directory("res://data/farm_buildings"):
			var fd := load("res://data/farm_buildings".path_join(f.trim_suffix(".remap"))) as FarmBuildingData
			if fd != null and not fd.models.is_empty() and ResourceLoader.exists(fd.models[0]):
				jobs.append([fd.models[mini(1, fd.models.size() - 1)], "fac_" + String(fd.id)])
		# D505 (the owner: "a tree's details should show the tree, not the fruit"): each orchard tree from its model
		for f: String in ResourceLoader.list_directory("res://data/orchard"):
			var td := load("res://data/orchard".path_join(f.trim_suffix(".remap"))) as TreeData
			if td != null and not td.model.is_empty() and ResourceLoader.exists(td.model):
				jobs.append([td.model, "tree_" + String(td.id)])
		for f: String in ResourceLoader.list_directory("res://assets/models/animals"):
			if f.ends_with(".glb"):
				jobs.append(["res://assets/models/animals".path_join(f), "animal_" + f.get_basename().trim_suffix("_a")])
		jobs.append(["res://assets/models/world/hare_a.glb", "animal_hare"])
		jobs.append(["res://assets/models/world/serow_a.glb", "animal_serow"])
		jobs.append(["res://assets/models/world/town_lot.glb", "town_lot"])
		for f: String in ResourceLoader.list_directory("res://assets/models/furniture"):  # (polish-03 #29: furniture_<id>)
			if f.ends_with(".glb"):
				jobs.append(["res://assets/models/furniture".path_join(f), "furniture_" + f.get_basename()])
		# polish-02 #28: every market build piece its own picture from its own model (catalog_<id>), not a shared one
		for f: String in ResourceLoader.list_directory("res://data/build"):
			var d := load("res://data/build".path_join(f)) as BuildPieceData
			if d != null and not d.models.is_empty() and ResourceLoader.exists(d.models[0]):  # (D831: the town's own too)
				var key: String = "catalog_" + String(d.id).trim_prefix("decor_")
				if not jobs.any(func(j: Array) -> bool: return String(j[1]) == key):
					jobs.append([d.models[0], key])
	for job: Array in jobs:
		if not only.is_empty() and not only.has(String(job[1])):
			continue
		if not ResourceLoader.exists(String(job[0])):
			continue
		var scene := load(String(job[0])) as PackedScene
		if scene == null:
			continue
		var model: Node3D = scene.instantiate()
		_viewport.add_child(model)
		var goods: bool = glossy_goods and String(job[0]).get_base_dir() == SOURCE  # (D301: off: the world's look)
		if goods:  # (D145, the owner's goods reference: smooth glossy toy-like food, a warm key and a cool fill)
			_glossy(model)
		else:
			ToonMaterials.apply(model, false)
		_fill.visible = goods
		_sun.light_energy = _sun_energy * (1.15 if goods else 1.0)
		var box: AABB = _bounds(model)
		var centre: Vector3 = box.get_center()
		var radius: float = box.size.length() * 0.5
		var distance: float = radius / tan(deg_to_rad(FOV / 2.0)) * 1.08
		var yaw: float = deg_to_rad(YAW_DEG)
		var pitch: float = deg_to_rad(PITCH_DEG)
		_camera.position = centre + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
		_camera.look_at(centre, Vector3.UP)
		for i: int in 4:
			await get_tree().process_frame
		RenderingServer.force_draw(false)  # (D301: drawn now: a window in the background may never get its next frame)
		var shot: Image = _viewport.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		shot = _trim(shot)
		var path: String = folder.path_join(String(job[1]) + ".png")
		shot.save_png(path)
		print("ICON ", path)
		_viewport.remove_child(model)
		model.queue_free()
	get_tree().quit()


## D145: the goods as smooth glossy toys (the owner's reference): each surface's own colour, soft shine, a gentle
## rim of light round its edge, a little warm bounce in the shadows.
static func _glossy(root: Node3D) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for i: int in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as BaseMaterial3D
			var m := StandardMaterial3D.new()
			m.albedo_color = src.albedo_color if src != null else Color.WHITE
			if src != null and src.albedo_texture != null:
				m.albedo_texture = src.albedo_texture
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.vertex_color_use_as_albedo = src != null and src.vertex_color_use_as_albedo
			m.roughness = 0.32
			m.metallic_specular = 0.65
			m.rim_enabled = true
			m.rim = 0.35
			m.rim_tint = 0.6
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
			mi.set_surface_override_material(i, m)


static func _bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first: bool = true
	for m: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var b: AABB = mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## The opaque part, centred in a square with a small margin, SIZE px.
static func _trim(shot: Image) -> Image:
	var used: Rect2i = shot.get_used_rect()
	if used.size == Vector2i.ZERO:
		return shot
	var side: int = int(maxi(used.size.x, used.size.y) * 1.1)
	var square := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	square.fill(Color(0, 0, 0, 0))
	square.blit_rect(shot, used, Vector2i((side - used.size.x) / 2, (side - used.size.y) / 2))
	square.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	return square
