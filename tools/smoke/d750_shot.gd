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
	if frame > 60:
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
				n.queue_free()
	if frame == 120:
		pl.switch_to(&"market")
	if frame == 260:
		var m = pl.places[&"market"]
		for s in m.layout.buildings:
			var t = pl.game.lot_type(s.id)
			if t != null and String(t.id) == "goldfish":
				print("OPEN ", s.id)
				pl.play.open_store(m, s, 0)
				break
	if frame == 330:
		root.get_texture().get_image().save_png("res://docs/screenshots/d750_goldfish.png")
		return true
	return false
