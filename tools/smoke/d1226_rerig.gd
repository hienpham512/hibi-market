extends SceneTree
## D1226 (run with -- --no-save): the eight re-rigged event characters, walking and at an action, side by side.
const IDS: Array[String] = ["e01_guard_a", "e02_guard_b", "e03_pickpocket", "e04_cat_burglar", "e05_master_thief",
	"e08_mikoshi_nyudo", "e09_umibozu", "e10_ogama"]
var frame: int = 0
var actors: Array = []


func _initialize() -> void:
	var root3 := Node3D.new()
	root.add_child(root3)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.82, 0.86, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.9, 0.95)
	env.environment.ambient_light_energy = 0.6
	root3.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	root3.add_child(sun)
	var mc: GDScript = load("res://src/world/characters/market_character.gd")
	for i: int in IDS.size():
		var d = load("res://data/characters/%s.tres" % IDS[i])
		var c = mc.new()
		c.model_scene = d.model
		c.colour_texture = d.colour_texture
		c.still_face = d.still_face
		if d.float_height_m > 0.0:
			c.float_height = d.float_height_m
		c.pause_seconds = 9999.0
		root3.add_child(c)
		var big: float = maxf(1.0, d.height_m)
		c.position = Vector3((i % 4) * 3.2 - 4.8, 0, (i / 4) * 4.0 - 2.0)
		actors.append(c)
	var cam := Camera3D.new()
	cam.fov = 40
	root3.add_child(cam)
	cam.position = Vector3(0, 4.5, 13)
	cam.look_at(Vector3(0, 1.4, 0))
	cam.current = true


func _process(_d: float) -> bool:
	frame += 1
	if frame == 20:
		for c in actors:
			c.walk(PackedVector3Array([c.position + Vector3(0.0, 0, 0.6), c.position + Vector3(0.0, 0, 30)]))
	if frame == 75:
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/rerig_walk.png")
		for c in actors:
			c.walk(PackedVector3Array())
			c.play_action(&"wave")
	if frame == 130:
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/rerig_wave.png")
		quit()
	return false
