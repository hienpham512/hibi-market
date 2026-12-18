extends SceneTree
## D1081: Ishida (the land office's keeper) close up, beside an Okane placed next to him, on a COPY of the owner's save.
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
		pl.switch_to(&"market")
	if frame == 300:
		var m = pl.places[&"market"]
		var at: Vector3 = Vector3(m.layout.gate_point.x, 0, m.layout.gate_point.z - 6.0)
		var n: int = 0
		for id in ["s12_ishida", "s01_okane", "c01_hana"]:
			var data = load("res://data/characters/%s.tres" % id)
			var c = load("res://src/world/characters/market_character.gd").new()
			c.model_scene = data.model
			c.lighting = m.lighting
			c.shown = 0
			c.name = "Look_" + id
			m.add_child(c)
			c.position = at + Vector3(n * 1.3 - 1.3, 0, 0)
			c.position.y = m.walk_height(c.position.x, c.position.z)
			c.face_point = c.position + Vector3(0, 0, 5)
			n += 1
		var cam = m.camera
		cam.target_position = Vector3(at.x, cam.target_position.y, at.z)
		cam.target_zoom = 0.02
	if frame == 470:
		var m2 = pl.places[&"market"]
		for id in ["s12_ishida", "s01_okane", "c01_hana"]:
			var c2 = m2.get_node("Look_" + id)
			print("HEAD ", id, " head y above feet = ", snappedf(c2.head_position().y - c2.global_position.y, 0.01), "  model scale ", c2.get_node("Model").scale.x)
	if frame == 480:
		get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1081_ishida.png"))
		print("DONE")
		return true
	return false
