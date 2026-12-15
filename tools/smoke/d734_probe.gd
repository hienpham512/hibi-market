extends SceneTree
var frame: int = 0
var pl
var slot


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
	if frame > 60:
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
				n.queue_free()
	var m = pl.places.get(&"market")
	if frame == 100:
		pl.switch_to(&"market")
		m.set_hour(12.0)
	if frame == 250:
		for s in m.layout.buildings:
			var t = pl.game.lot_type(s.id)
			if t != null and String(t.id) == "yakitori":
				slot = s
		var node = m.building_nodes.get(slot.id) if slot != null else null
		print("YAKITORI own seats ", (node.get_meta(&"own_seats") as Array).size() if node != null and node.has_meta(&"own_seats") else 0,
			" food stall ", m.visitors.is_food_stall(slot) if slot != null else false)
		var n2 := 0
		for s in m.layout.buildings:
			var nd = m.building_nodes.get(s.id)
			if nd != null and nd.has_meta(&"own_seats"):
				n2 += 1
		print("BUILDINGS with own seats ", n2)
	if frame > 300 and frame % 300 == 0:
		var sitting: Array = []
		for key in m.visitors._seats.keys():
			if String(key).begins_with("own:"):
				sitting.append(key)
		print("T", frame, " own seats taken: ", sitting)
	if frame == 1800 and slot != null:
		m.camera.target_position = slot.position
		m.camera.target_zoom = 0.07
		pl.play.hud.visible = false
	if frame == 1900:
		root.get_texture().get_image().save_png("res://docs/screenshots/d734_yakitori.png")
		return true
	return false
