extends SceneTree
## D1058: a COPY of the owner's save, in the forest: are the gatherers drawn, and do they walk to their work?
var frame: int = 0
var pl
var shots: int = 0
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
	if frame == 200:
		pl.switch_to(&"forest")
	if frame in [500, 560, 1100, 1160, 1700, 1760]:
		var crew: Dictionary = pl.play._forest_crew
		print("CREW frame ", frame, ": ", crew.size())
		for who in crew:
			var c = crew[who]
			print("  ", who, " valid=", is_instance_valid(c), " parent=", c.get_parent().name if is_instance_valid(c) else "-", " pos=", c.position if is_instance_valid(c) else "-", " state=", c.state if is_instance_valid(c) else "-", " visible=", c.is_visible_in_tree() if is_instance_valid(c) else "-")
		for who in pl.play.game.staff:
			var st = pl.play.game.staff[who]
			if String(st.get("job", "")) == "gather":
				print("  status ", who, " = '", load("res://src/features/forest/gather_helper_rules.gd").status(pl.play.game, String(who)), "'")
		if not crew.is_empty():  # (the camera on one that shows now)
			var c0 = crew.values()[0]
			for cc in crew.values():
				if is_instance_valid(cc) and cc.is_visible_in_tree():
					c0 = cc
			if is_instance_valid(c0):
				var cam = pl.places[&"forest"].camera
				if cam != null:
					cam.target_position = Vector3(c0.global_position.x, cam.target_position.y, c0.global_position.z)
					cam.target_zoom = 0.1
		shots += 1
		get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1058_forest_%d.png" % shots))
	if frame == 1800:
		print("DONE")
		return true
	return false
