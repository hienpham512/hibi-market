extends SceneTree
## D984: the sellers at their shops' fronts, close up (two of them, those on shift). On a COPY of the owner's save.
var frame: int = 0
var pl
var shot: int = 0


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
	if frame < 300:
		return false
	var f: int = frame - 300
	if f % 120 == 0:
		var m = pl.places[&"market"]
		var shown: Array = m.find_children("Seller_*", "", false, false).filter(func(c): return c.is_visible_in_tree())
		if shot >= mini(2, shown.size()):
			print("SHOT done, sellers shown: ", shown.size())
			return true
		var c = shown[shot * 3 % shown.size()]
		print("SELLER ", c.name, " at ", c.get_meta(&"store"))
		m.camera.target_position = c.global_position
		m.camera.target_zoom = 0.15
	if f % 120 == 100:
		root.get_texture().get_image().save_png("res://docs/screenshots/d984_seller_%d.png" % shot)
		shot += 1
	return false
