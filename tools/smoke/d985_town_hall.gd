extends SceneTree
## D985: the town hall over the path tiles: its cells, its model's ground box in cells, and the path pieces it covers.
## On a COPY of the owner's save; then a picture from above.
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	if frame == 560:
		root.get_texture().get_image().save_png("res://docs/screenshots/d985_town_hall.png")
		return true
	if frame != 300 and frame != 420:
		return false
	var m = pl.places[&"market"]
	var w = m.world
	var g = w.grid
	if frame == 300:
		print("TOWN EXTRAS ", pl.game.town_extras)
		if pl.game.town_extras >= 9:  # (a copy saved after the step already ran: run it again, then show the town again)
			w._town_hall_off_paths()
			await w.rebuild_all()
	for uid in g.pieces:
		var e: Dictionary = g.pieces[uid]
		if String(e.data.id) != "town_hall":
			continue
		var cells: Array = g.cells_of(e.data, e.at, e.turn)
		var node: Node3D = w.nodes.get(uid)
		if frame == 420:
			m.camera.target_position = node.global_position
			return false
		print("TOWN HALL uid ", uid, " at ", e.at, " turn ", e.turn, " cells ", cells.size(), " from ", cells.min(), " to ", cells.max())
		var box := AABB()
		var first := true
		for mi in node.find_children("*", "MeshInstance3D", true, false):
			if mi.name.begins_with("NameBanner") or String(node.get_path_to(mi)).contains("NameBanner"):
				continue
			var b: AABB = mi.global_transform * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
		var c0: Vector2i = g.cell_of(box.position)
		var c1: Vector2i = g.cell_of(box.end)
		print("MODEL ground box cells ", c0, " to ", c1, "  size m ", Vector2(box.size.x, box.size.z))
		var over: Array = []
		for uid2 in g.pieces:
			var e2: Dictionary = g.pieces[uid2]
			if not String(e2.data.id).contains("path") and not String(e2.data.id) in ["cobbles", "plaza", "stone_path", "dirt_path"]:
				continue
			for c in g.cells_of(e2.data, e2.at, e2.turn):
				if c.x >= mini(c0.x, c1.x) and c.x <= maxi(c0.x, c1.x) and c.y >= mini(c0.y, c1.y) and c.y <= maxi(c0.y, c1.y):
					over.append([String(e2.data.id), c, uid2])
		print("PATHS under the model: ", over.size(), "  ", over.slice(0, 12))
	return false
