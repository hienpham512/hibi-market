extends SceneTree
## D1062: the mouse on a gatherer in the forest: is he what the game finds under it (hover and click)?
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
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd") or String(s.resource_path).ends_with("need_card.gd") or String(s.resource_path).ends_with("pack_pick.gd") or String(s.resource_path).ends_with("level_up_card.gd")):
			n.queue_free()
	if frame == 100:
		pl.switch_to(&"forest")
	if frame == 300:
		for c in pl.play._forest_crew.values():
			c.shown = 0
		var c0 = pl.play._forest_crew.values()[0]
		var cam = pl.places[&"forest"].camera
		cam.target_position = Vector3(c0.global_position.x, cam.target_position.y, c0.global_position.z)
	if frame == 420:
		var c1 = pl.play._forest_crew.values()[0]
		var at: Vector2 = get_root().get_viewport().get_camera_3d().unproject_position(c1.global_position + Vector3(0, 0.9, 0))
		get_root().warp_mouse(at)
		pl.play._pick_screen = at
	if frame == 430:
		var c9 = pl.play._forest_crew.values()[0]
		pl.play._pick_screen = get_root().get_viewport().get_camera_3d().unproject_position(c9.global_position + Vector3(0, 0.9, 0))
		var near: Dictionary = pl.play._farm_nearest(pl.places[&"forest"])
		print("UNDER THE MOUSE: ", near.get("kind", "-"), " ", near.get("id", "-"))
		var c2 = pl.play._forest_crew.values()[0]
		print("  held='", pl.play.held, "' visible=", c2.is_visible_in_tree(), " hit=", pl.play._body_hit(c2), " pick=", pl.play._pick_screen, " crew=", pl.play._forest_crew.size(), " place_id=", pl.places[&"forest"].place_id)
		print("STATUS ", load("res://src/features/forest/gather_helper_rules.gd").status(pl.play.game, String(near.get("id", ""))))
		print("DONE")
		return true
	return false
