extends SceneTree
## D1358 (windowed, -- --no-save): a forest animal tried once dashes for the nearest cave, under the trees, jinking at
## missed tries, and is gone the moment it is in.
var frame: int = 0
var pl
var fo
var spot_i: int = -1
var t0: int = 0
var path_len: float = 0.0
var last := Vector3.INF
var cave := Vector3.INF
var clicks: int = 0


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	pl.play.game.saving = false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	var mr = load("res://src/features/economy/market_rules.gd")
	if frame == 100:
		pl.play.game.farm_items["tool_trap"] = 40
		pl.play.places.switch_to(&"forest")
	if frame == 400:
		fo = pl.play.places.places[&"forest"]
		for i in fo.layout.pieces.size():
			var key: String = pl.play.gather_key(i, &"forest")
			if mr.forest_group(i, "forest") == "animal" and mr.gather_left(pl.play.game, key) <= 0 and fo.piece_nodes[i] != null \
					and fo.piece_nodes[i].is_visible_in_tree() and pl.play._motion_of(fo.piece_nodes[i]) != null:
				spot_i = i
				break
		var at: Vector3 = pl.play._motion_of(fo.piece_nodes[spot_i]).model.global_position
		cave = pl.play._cave_near(fo, at, 1.0e9)
		print("START cave ", snappedf(Vector2(cave.x - at.x, cave.z - at.z).length(), 0.1), " m away (the nearest)")
		fo.camera.target_position = Vector3(at.x, fo.camera.target_position.y, at.z)
		fo.camera.target_zoom = 0.4
	if frame == 500:
		t0 = Time.get_ticks_msec()
		pl.play._chase(fo, spot_i)
	if frame > 500 and spot_i >= 0 and not has_meta(&"done"):
		var key2: String = pl.play.gather_key(spot_i, &"forest")
		var mo = pl.play._motion_of(fo.piece_nodes[spot_i])
		var secs: float = (Time.get_ticks_msec() - t0) / 1000.0
		if mo != null and mo.model != null and mo.model.visible and mr.gather_left(pl.play.game, key2) <= 0:
			var at2: Vector3 = mo.model.global_position
			if last != Vector3.INF:
				path_len += Vector2(at2.x - last.x, at2.z - last.z).length()
			last = at2
			if mo.running() and clicks < 2 and secs > 0.6 * (clicks + 1) and not pl.play._chasing.has(spot_i):
				clicks += 1
				pl.play._chase(fo, spot_i)
		elif secs > 0.3:
			set_meta(&"done", true)
			print("GONE after ", snappedf(secs, 0.1), " s, ran ", snappedf(path_len, 0.1), " m (", snappedf(path_len / maxf(secs, 0.1), 0.1), " m/s), ", clicks, " more tries; caught ", pl.play.game.catches.size() > 0 and not has_meta(&"x"), "; in cave mouth ", snappedf(Vector2(cave.x - last.x, cave.z - last.z).length(), 0.1), " m")
			return true
	if frame > 3000:
		print("NOT GONE")
		return true
	return false
