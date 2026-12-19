extends SceneTree
## D1228 (run with -- --no-save): Old Tetsu's swim clip: in the water (still), from the side and the front, through a
## stroke; a water plane at his chest.
var frame: int = 0
var c
var cam: Camera3D
const SHOTS := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/"


func _initialize() -> void:
	var root3 := Node3D.new()
	root.add_child(root3)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.82, 0.86, 0.9)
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
	pm.size = Vector2(6, 6)
	water.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.5, 0.7, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.material_override = mat
	water.position.y = 0.55
	root3.add_child(water)
	cam = Camera3D.new()
	cam.fov = 30
	root3.add_child(cam)
	cam.current = true


func _process(_d: float) -> bool:
	frame += 1
	if frame >= 10:
		c._in_water = true
	var side: bool = frame < 100
	cam.position = Vector3(5.0, 1.4, 0.0) if side else Vector3(0.0, 1.5, 5.0)
	cam.look_at(Vector3(0, 0.75, 0))
	for k in [40, 52, 64, 76]:
		if frame == k:
			root.get_viewport().get_texture().get_image().save_png(SHOTS + "swim_side_%d.png" % k)
	for k in [130, 142]:
		if frame == k:
			root.get_viewport().get_texture().get_image().save_png(SHOTS + "swim_front_%d.png" % k)
	if frame == 150:
		print("STATE ", c.state)
		quit()
	return false
