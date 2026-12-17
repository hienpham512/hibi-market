extends SceneTree
## D1041: Mother Nekomata and Hana seated on a market bench by the game's rule (the seat's top less sit_drop), close up.
var frame: int = 0
var pl
var m
var out_dir: String = ""
var sat: Array = []


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://load_probe/"
	out_dir = OS.get_environment("SHOT_DIR")
	change_scene_to_file("res://src/features/places/places.tscn")


func _seat(id: String, top: Vector3, face: Vector3) -> void:
	var data = load("res://data/characters/%s.tres" % id)
	var c = load("res://src/world/characters/market_character.gd").new()
	c.model_scene = data.model
	c.lighting = m.lighting
	c.name = "Probe_" + id
	c.shown = 0  # (ALWAYS: a night spirit shown by day too, for the look)
	m.add_child(c)
	await process_frame
	var drop: float = c.sit_drop()
	c.position = Vector3(top.x, top.y - drop, top.z)
	c.face_point = face
	c.rotation.y = atan2(face.x - top.x, face.z - top.z)
	c.play_action(&"sit")
	print("SEAT ", id, " drop=", snappedf(drop, 0.001), " top=", snappedf(top.y, 0.01))
	sat.append(c)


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
		var benches: Array = m.layout.pieces_of(1).filter(func(b) -> bool: return not b.has_meta(&"seats"))
		if benches.size() < 2:
			print("NO open benches")
			quit()
			return true
		var a_top: Vector3 = m.visitors._bench_seats(benches[0])[0]
		var b_top: Vector3 = m.visitors._bench_seats(benches[1])[0]
		var fa: Vector3 = benches[0].transform().basis * Vector3.BACK
		var fb: Vector3 = benches[1].transform().basis * Vector3.BACK
		_seat("y05_nekomata", a_top, a_top + fa)
		_seat("c01_hana", b_top, b_top + fb)
		var seats2: Array = [a_top, a_top]
		var cam = m.camera
		var mid: Vector3 = (seats2[0] + seats2[1]) * 0.5
		cam.target_position = Vector3(mid.x, cam.target_position.y, mid.z)
		cam.target_zoom = 0.1
	if frame == 520:
		get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1041_bench.png"))
		print("DONE")
		return true
	return false
