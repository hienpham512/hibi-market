extends SceneTree
## D1034, D1038, D1041 on a COPY of the owner's save: the town gate (the street under it, no lantern there), someone
## sitting on a bench, a home.
var frame: int = 0
var pl
var m
var out_dir: String = ""
var sitter_found: bool = false


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://load_probe/"
	out_dir = OS.get_environment("SHOT_DIR")
	change_scene_to_file("res://src/features/places/places.tscn")


func _look(at: Vector3, zoom: float) -> void:
	var cam = m.camera
	cam.target_position = Vector3(at.x, cam.target_position.y, at.z)
	cam.target_zoom = zoom


func _piece_at(ids: Array) -> Vector3:
	for e in pl.play.game.market_pieces:
		if String(e.id) in ids and m.world.nodes.has(String(e.uid)):
			return m.world.nodes[String(e.uid)].global_position
	return Vector3.INF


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
		m = pl.places[&"market"]
		var gate: Vector3 = _piece_at(["ruin_gate"])
		print("GATE at ", gate)
		if gate != Vector3.INF:
			_look(gate, 0.15)
	if frame == 420:
		get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1061_gate.png"))
		var home: Vector3 = _piece_at(["townhouse", "shop_house", "garden_house", "corner_house"])
		print("HOME at ", home)
		if home != Vector3.INF:
			_look(home, 0.25)
	if frame == 540:
		get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1061_home.png"))
	if frame > 560 and frame % 30 == 0 and not sitter_found and frame < 4000:
		for c in m.find_children("*", "Node3D", true, false):
			if c.has_method("sit_drop") and c.action == &"sit" and c.is_visible_in_tree():
				sitter_found = true
				print("SITTER ", c.name, " drop=", snappedf(c.sit_drop(), 0.001), " y=", snappedf(c.position.y, 0.01))
				_look(c.global_position, 0.05)
				break
	if sitter_found and not has_meta("shot"):
		set_meta("shot", frame)
	if has_meta("shot") and frame == int(get_meta("shot")) + 120:
		get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1061_sitter.png"))
		print("DONE")
		return true
	if frame == 4000:
		print("DONE (no sitter seen)")
		return true
	return false
