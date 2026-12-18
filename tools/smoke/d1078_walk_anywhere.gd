extends SceneTree
## D1078: the market's walk network on a COPY of the owner's save: its size, a rebuild's time, a path's time, grass used.
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://load_probe/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 100:
		pl.switch_to(&"market")
	if frame == 300:
		var m = pl.places[&"market"]
		var t0: int = Time.get_ticks_usec()
		m.world.refresh_network()
		var t1: int = Time.get_ticks_usec()
		var lay = m.layout
		var grass: int = 0
		for w in lay.walk_weights:
			if w > 1.0:
				grass += 1
		print("NETWORK points=", lay.walk_points.size(), " links=", lay.walk_links.size() / 2, " grass=", grass, " rebuild=", (t1 - t0) / 1000.0, " ms")
		var a: Vector2 = Vector2(lay.gate_point.x, lay.gate_point.z)
		var far: Vector2 = lay.walk_points[lay.walk_points.size() - 1]
		var t2: int = Time.get_ticks_usec()
		var p1: PackedVector2Array = lay.path(a, far)
		var t3: int = Time.get_ticks_usec()
		var p2: PackedVector2Array = lay.path(a, lay.walk_points[lay.walk_points.size() / 2])
		var t4: int = Time.get_ticks_usec()
		print("PATH first (builds A*)=", (t3 - t2) / 1000.0, " ms, ", p1.size(), " points; next=", (t4 - t3) / 1000.0, " ms, ", p2.size(), " points")
		var on_grass: int = 0
		for q in p1:
			var i: int = lay.nearest_point(q)
			if i < lay.walk_weights.size() and lay.walk_weights[i] > 1.0:
				on_grass += 1
		print("PATH points on grass: ", on_grass, "/", p1.size())
		print("DONE")
		return true
	return false
