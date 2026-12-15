extends SceneTree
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
	if frame == 100:
		pl.switch_to(&"market")
	if frame == 250:
		var m = pl.places[&"market"]
		for s in m.layout.buildings:
			var t = pl.game.lot_type(s.id)
			if t == null or t.kind != 0:
				continue
			var node = m.building_nodes.get(s.id)
			print("SHOP %-16s food/drink=%s eating seats=%d waiting seats=%d own stools=%d" % [String(t.id), str(m.visitors.consumes(s)),
				m.visitors.eat_seats(s), m.visitors.wait_seats(s), (node.get_meta(&"own_seats") as Array).size() if node != null and node.has_meta(&"own_seats") else 0])
		return true
	return false
