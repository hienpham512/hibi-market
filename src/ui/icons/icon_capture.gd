extends Node
## Writes the full art (level 2, D76): assets/ui/art/items/<id>.png, 256 px, transparent, one per model in
## assets/models/items (tools/blender/item_icons.py), plus the shop's pictures (catalog_<id>, one per catalogue entry:
## a decoration's model, a stall's first level), seen from a little above and to the left in the world's morning
## light with the world's toon materials, so the icons match the art. A dev tool, run from a synced copy, windowed:
##   godot --path <copy> res://src/ui/icons/icon_capture.tscn -- [--icon-out=<folder>]   (tools/capture_icons.sh)

const SOURCE: String = "res://assets/models/items"
const CATALOG: String = "res://data/catalog/catalog.tres"
const OUT: String = "res://assets/ui/art/items"
const SIZE: int = 256
const RENDER_SIZE: int = 768
const FOV: float = 24.0
const YAW_DEG: float = 24.0
const PITCH_DEG: float = 30.0

var _viewport: SubViewport
var _camera: Camera3D
var _lighting: DayLighting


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
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--icon-out="):
			folder = arg.trim_prefix("--icon-out=")
		elif arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",", false)
	DirAccess.make_dir_recursive_absolute(folder)
	_lighting.apply_now()
	var jobs: Array = []  # [model path, picture name]
	for file: String in ResourceLoader.list_directory(SOURCE):
		if file.ends_with(".glb"):
			jobs.append([SOURCE.path_join(file), file.get_basename()])
	var catalog := load(CATALOG) as DecorCatalog
	if catalog != null:
		for e: Dictionary in catalog.entries:
			var path: String = String(e.get("model", "")) if String(e.kind) == "decor" else String((e.get("levels", [""]) as Array)[0])
			if not path.is_empty() and ResourceLoader.exists(path):
				jobs.append([path, "catalog_" + String(e.id)])
	for file: String in ResourceLoader.list_directory("res://data/town"):  # (the build bubble's pictures: town_<id>)
		var t := load("res://data/town".path_join(file)) as TownBuildingData
		if t != null and not t.levels.is_empty() and ResourceLoader.exists(t.levels[0]):
			jobs.append([t.levels[0], "town_" + String(t.id)])
	jobs.append(["res://assets/models/world/town_lot.glb", "town_lot"])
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
		ToonMaterials.apply(model, false)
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
		await RenderingServer.frame_post_draw
		var shot: Image = _viewport.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		shot = _trim(shot)
		var path: String = folder.path_join(String(job[1]) + ".png")
		shot.save_png(path)
		print("ICON ", path)
		_viewport.remove_child(model)
		model.queue_free()
	get_tree().quit()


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
