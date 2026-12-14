extends SceneTree
## D580: walking started with the camera over water: she appears on the nearest dry ground; put in the water, she can
## step out (a COPY of the owner's save in user://perf_saves/).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		pl.switch_to(&"market")
	var m = pl.places.get(&"market")
	if frame == 200:
		var water := Vector3.INF
		for x in range(-60, 60, 2):
			for z in range(-40, 40, 2):
				if m.walk_height(float(x), float(z)) < -1.0:
					water = Vector3(x, 0, z)
					break
			if water != Vector3.INF:
				break
		m.camera.target_position = water
		pl.play.walk.start()
		var h = pl.play.walk.hero
		print("WATER camera over %s (depth %.2f); she starts at %s, ground %.2f (the water at -0.75)" % [water, m.walk_height(water.x, water.z),
			h.position, m.walk_height(h.position.x, h.position.z)])
		var w = pl.play.walk
		var deep: Vector3 = water
		var toward: Vector3 = (h.position - deep).normalized() * 0.3
		print("WATER from deep water, a step toward the shore allowed: ", w._can_step(deep, deep + toward), "; a step further out: ", w._can_step(deep, deep - toward))
		w.stop()
		return true
	return false
