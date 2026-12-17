extends SceneTree
## D1069: the town hall's Mountain permits tab with its area map (a copy of the owner's save).
var frame: int = 0
var pl
var out_dir: String = ""


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://load_probe/"
	out_dir = OS.get_environment("SHOT_DIR")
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
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd") or String(s.resource_path).ends_with("need_card.gd") or String(s.resource_path).ends_with("pack_pick.gd") or String(s.resource_path).ends_with("level_up_card.gd")):
			n.queue_free()
	if frame == 100:
		pl.switch_to(&"mountain")  # (D1075: the visit takes the map's photo)
	if frame == 400:
		pl.switch_to(&"market")
	if frame == 600:
		pl.play.open_town_hall(1)
	if frame == 700:
		get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1069_mountain_map.png"))
		print("DONE")
		return true
	return false
