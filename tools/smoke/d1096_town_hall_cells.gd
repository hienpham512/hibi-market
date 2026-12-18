extends SceneTree
## D1096: the town hall's cells and the floor tiles round it, on the owner's save (a map in text).
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 400:
		var m = pl.places[&"market"]
		var grid = m.world.grid if "world" in m else null
		if grid == null:
			for n in m.find_children("*", "", true, false):
				if "grid" in n and n.grid != null:
					grid = n.grid
					break
		var uid: String = ""
		for p in pl.play.game.market_pieces:
			if String(p.id) == "town_hall":
				uid = String(p.uid)
				print("HALL ", p)
		var e: Dictionary = grid.pieces[uid]
		var hall: Dictionary = {}
		for c in grid.cells_of(e.data, e.at, int(e.turn)):
			hall[c] = true
		var floor: Dictionary = {}
		var other: Dictionary = {}
		for k in grid.pieces:
			var oe: Dictionary = grid.pieces[k]
			if String(k) == uid:
				continue
			for c in grid.cells_of(oe.data, oe.at, int(oe.turn)):
				if oe.data.ground:
					floor[c] = String(oe.data.id)
				else:
					other[c] = String(oe.data.id)
		var a: Vector2i = e.at
		for y in range(a.y - 4, a.y + 9):
			var row: String = "%3d " % y
			for x in range(a.x - 6, a.x + 12):
				var c := Vector2i(x, y)
				row += ("X" if floor.has(c) else "H") if hall.has(c) else ("=" if floor.has(c) else ("#" if other.has(c) else "."))
			print(row)
		print("x from ", a.x - 6, "  turn=", e.turn, " size=", e.data.size)
		for c in hall:
			if floor.has(c):
				print("UNDER ", c, " ", floor[c])
		var hall_node = null
		for n in m.find_children("*", "", true, false):
			if "nodes" in n and n.nodes is Dictionary and n.nodes.has(uid):
				hall_node = n.nodes[uid]
		print("NODE ", hall_node, " at ", hall_node.global_position if hall_node != null else null)
		m.focus_upgrade(hall_node)
		set_meta("shot", frame + 150)
	if has_meta("shot") and frame == int(get_meta("shot")):
		root.get_texture().get_image().save_png("res://docs/screenshots/d1096_town_hall.png")
		return true
	return false
