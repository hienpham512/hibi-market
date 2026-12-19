extends SceneTree
## D1228 (run with -- --no-save): Old Tetsu's swim, frame by frame (two strokes), three-quarter view, a water plane at
## his chest: for a little clip (docs/screenshots/d1195/swim_clip/).
var frame: int = 0
var c
var cam: Camera3D
var shot: int = 0
const OUT := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/swim_clip/"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Engine.max_fps = 30
	var root3 := Node3D.new()
	root.add_child(root3)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.78, 0.86, 0.92)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.9, 0.95)
	env.environment.ambient_light_energy = 0.7
	root3.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	root3.add_child(sun)
	var d = load("res://data/characters/c08_tetsu.tres")
	c = load("res://src/world/characters/market_character.gd").new()
	c.model_scene = d.model
	c.colour_texture = d.colour_texture
	c.pause_seconds = 9999.0
	root3.add_child(c)
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	water.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.48, 0.68, 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.material_override = mat
	water.position.y = 0.55
	root3.add_child(water)
	cam = Camera3D.new()
	cam.fov = 32
	root3.add_child(cam)
	cam.current = true


func _process(_d: float) -> bool:
	frame += 1
	if frame < 100:
		cam.position = Vector3(3.2, 1.3, 2.2)
		cam.look_at(Vector3(0, 0.55, 0.2))
	if frame >= 5:
		c._in_water = true
	if frame >= 40 and frame < 100:
		root.get_viewport().get_texture().get_image().save_png(OUT + "f%03d.png" % shot)
		shot += 1
	if frame >= 100:  # (as the game's camera sees him: high above, at a slant)
		cam.position = Vector3(4.0, 6.0, 4.0)
		cam.look_at(Vector3(0, 0.5, 0))
	if frame == 110:
		root.get_viewport().get_texture().get_image().save_png(OUT + "above.png")
		quit()
	return false
