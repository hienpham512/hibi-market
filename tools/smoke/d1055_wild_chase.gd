extends SceneTree
## D1055: a COPY of the owner's save in the forest: do the wild animals wander and keep apart; a chase (runs, caught or
## away); a bug chased (flies to another tree).
var frame: int = 0
var pl
var forest
var out_dir: String = ""
var start_pos: Dictionary = {}
var animal_i: int = -1
var bug_i: int = -1
var busy: bool = false
var tries: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://load_probe/"
	out_dir = OS.get_environment("SHOT_DIR")
	change_scene_to_file("res://src/features/places/places.tscn")


func _motions() -> Array:
	var out: Array = []
	for n in forest.find_children("AnimalMotion", "", true, false):
		if n.roam > 0.0 and n.model != null and n.model.is_visible_in_tree():
			out.append(n)
	return out


func _chase(i: int) -> void:
	busy = true
	await pl.play._chase(forest, i)
	busy = false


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
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd") or String(s.resource_path).ends_with("need_card.gd") or String(s.resource_path).ends_with("pack_pick.gd") or String(s.resource_path).ends_with("level_up_card.gd") or String(s.resource_path).ends_with("catch_card.gd")):
			n.queue_free()
	if frame == 100:
		pl.play.game.farm_items["tool_trap"] = 50
		pl.play.game.farm_items["net"] = 50
		pl.switch_to(&"forest")
	if frame == 300:
		forest = pl.places[&"forest"]
		var ms: Array = _motions()
		print("WILD wandering animals: ", ms.size())
		for m in ms:
			start_pos[m] = m.model.global_position
		if not ms.is_empty():  # (the camera on the first one: is one on screen wandering?)
			var cam0 = forest.camera
			var at0: Vector3 = ms[0].model.global_position
			cam0.target_position = Vector3(at0.x, cam0.target_position.y, at0.z)
			cam0.target_zoom = 0.3
		for i in forest.layout.pieces.size():
			var key: String = pl.play.gather_key(i, &"forest")
			if forest.layout.pieces[i].kind != 10 or MarketRules_left(key) > 0:
				continue
			var g: String = load("res://src/features/economy/market_rules.gd").forest_group(i, "forest")
			if g == "animal" and animal_i < 0 and forest.piece_nodes[i].visible:
				animal_i = i
			if g == "critter" and bug_i < 0:
				bug_i = i
		print("ANIMAL spot ", animal_i, "  BUG spot ", bug_i)
	if frame == 900 or frame == 1200:
		get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1055_wander_%d.png" % frame))
	if frame == 1500:  # (20 s later: who moved, and the closest two)
		var ms: Array = _motions()
		var moved: int = 0
		for m in ms:
			if start_pos.has(m) and start_pos[m].distance_to(m.model.global_position) > 0.3:
				moved += 1
		var closest: float = INF
		for a in ms:
			for b in ms:
				if a != b:
					closest = minf(closest, Vector2(a.model.global_position.x - b.model.global_position.x, a.model.global_position.z - b.model.global_position.z).length())
		print("MOVED in 20 s: ", moved, "/", ms.size(), "  closest two: ", snappedf(closest, 0.01), " m")
		for m in ms:
			print("  seen=", m._seen, " state=", m._state, " anim=", m._player.current_animation if m._player != null else "-", " left=", snappedf(m._left, 0.1), " roam=", m.roam, " moved=", snappedf(start_pos[m].distance_to(m.model.global_position), 0.01) if start_pos.has(m) else -1.0)
		if animal_i >= 0:
			var node = forest.piece_nodes[animal_i]
			var cam = forest.camera
			cam.target_position = Vector3(node.global_position.x, cam.target_position.y, node.global_position.z)
			cam.target_zoom = 0.2
	if frame >= 1600 and frame < 4000 and not busy and animal_i >= 0 and frame % 30 == 0 and tries < 8:
		var key2: String = pl.play.gather_key(animal_i, &"forest")
		if MarketRules_left(key2) > 0:
			if tries < 100:
				print("ANIMAL done after ", tries, " tries (gone: caught or away)")
				tries = 100
		else:
			tries += 1
			var mo = pl.play._motion_of(forest.piece_nodes[animal_i])
			var before: Vector3 = mo.model.global_position if mo != null else Vector3.ZERO
			print("TRY ", tries, " at ", Vector2(before.x, before.z).round())
			_chase(animal_i)
			if tries == 1:
				get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1055_chase_1.png"))
	if frame == 1640:
		get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1055_chase_run.png"))
	if frame == 4000 and bug_i >= 0:
		pl.play.hud._toast.text = ""
		var mo2 = pl.play._motion_of(forest.piece_nodes[bug_i])
		print("BUG before ", mo2.model.global_position.round() if mo2 != null else "none", " bug=", mo2.bug if mo2 != null else false)
		_chase(bug_i)
	if frame in [4010, 4060, 4120] and bug_i >= 0:
		var mo4 = pl.play._motion_of(forest.piece_nodes[bug_i])
		print("BUG f", frame, " toast='", pl.play.hud._toast.text, "' at ", mo4.model.global_position.round() if mo4 != null else "none")
		if frame == 4060:
			get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1055_bug_fly.png"))
	if frame == 3990 and bug_i >= 0:
		var nb = forest.piece_nodes[bug_i]
		var cam = forest.camera
		cam.target_position = Vector3(nb.global_position.x, cam.target_position.y, nb.global_position.z)
	if frame == 4200 and bug_i >= 0:
		var mo3 = pl.play._motion_of(forest.piece_nodes[bug_i])
		print("BUG after ", mo3.model.global_position.round() if mo3 != null else "gone (caught: its tree stays? ", forest.piece_nodes[bug_i].visible, ")")
	if frame == 4300:
		print("DONE")
		return true
	return false


func MarketRules_left(key: String) -> int:
	return load("res://src/features/economy/market_rules.gd").gather_left(pl.play.game, key)
