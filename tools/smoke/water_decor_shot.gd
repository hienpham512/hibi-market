extends SceneTree
## D509: floating lanterns, a flower raft, a water torii and an arched bridge set on the market's lake (a COPY of the
## owner's save in user://perf_saves/), at night and by day: docs/screenshots/water_decor_<hour>.png (local only).
var frame: int = 0
var pl
var spot := Vector2i(-999, -999)


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _place(id: String, at: Vector2i) -> void:
	var r = await root.get_node("Backend").submit(load("res://src/core/backend/backend_request.gd").new(&"place_piece", {"id": id, "x": at.x, "z": at.y, "turn": 0}))
	print("WATER DECOR ", id, " ", at, " ", r.accepted, " ", r.error)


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
	if frame > 60:
		for n in root.find_children("*", "CanvasLayer", true, false):  # (the story's scenes closed)
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.finished.emit()
				n.queue_free()
	if frame == 150:  # (the patch of deep water 7 x 7 cells nearest the camera's start)
		var grid = pl.game.rules.market_grid()
		var from: Vector3 = pl.places[&"market"].camera.target_position
		var best_d: float = INF
		for y: int in grid.SIZE.y:
			for x: int in grid.SIZE.x:
				var at: Vector2i = Vector2i(x, y) + grid.MIN
				var c0: Vector2 = grid.center(at + Vector2i(3, 3))
				var dist: float = Vector2(c0.x - from.x, c0.y - from.z).length()
				if dist >= best_d:
					continue
				var ok: bool = true
				for dy: int in 7:
					for dx: int in 7:
						ok = ok and grid.inside(at + Vector2i(dx, dy)) and grid.kind(at + Vector2i(dx, dy)) in ["deep", "shallow"]
				if ok:
					spot = at
					best_d = dist
		print("WATER DECOR lake at ", spot)
		_place("arched_bridge", spot + Vector2i(5, 2))
		_place("decor_floating_lanterns_a", spot + Vector2i(3, 1))
		_place("decor_floating_lanterns_a", spot + Vector2i(4, 3))
		_place("decor_flower_raft_a", spot + Vector2i(5, 1))
		_place("decor_water_torii_a", spot + Vector2i(3, 5))
	if frame == 220:
		pl.places[&"market"].world.sync()  # (as build mode does after a change)
	var hours: Array = [21.0, 14.0]
	var i: int = (frame - 260) / 150
	if frame >= 260 and i < hours.size() and (frame - 260) % 150 == 0:
		var m = pl.places[&"market"]
		m.set_hour(hours[i])
		var c: Vector2 = pl.game.rules.market_grid().center(spot + Vector2i(3, 3))
		m.camera.target_position = Vector3(c.x, 0, c.y)
		m.camera.target_zoom = 0.12
	if frame >= 260 and i < hours.size() and (frame - 260) % 150 == 140:
		root.get_texture().get_image().save_png("res://docs/screenshots/water_decor_%d.png" % int(hours[i]))
	return frame >= 260 + 150 * hours.size()
