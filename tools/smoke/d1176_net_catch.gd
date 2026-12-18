extends SceneTree
## D1176 (run with -- --no-save): in the forest, the wild animals keep moving (how long each stood still over 15 s);
## the net swung at a bug (shots mid-swing), tries until it is caught or away, each try one use of the net.
var frame: int = 0
var pl
var forest
var out_dir: String = ""
var still: Dictionary = {}
var last: Dictionary = {}
var bug_i: int = -1
var busy: bool = false
var tries: int = 0
var shot_at: int = -1


func _initialize() -> void:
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


func _process(d: float) -> bool:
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
	if frame > 1300 and pl.play._window != null and is_instance_valid(pl.play._window):  # (a weather tip in the way)
		pl.play._window.queue_free()
		pl.play._window = null
	if frame == 100:
		pl.play.game.farm_items["net"] = 3
		pl.switch_to(&"forest")
	if frame == 300:
		forest = pl.places[&"forest"]
		var mr = load("res://src/features/economy/market_rules.gd")
		for i in forest.layout.pieces.size():
			var key: String = pl.play.gather_key(i, &"forest")
			if mr.gather_left(pl.play.game, key) > 0:
				continue
			if mr.forest_group(i, "forest") == "critter" and bug_i < 0 and forest.piece_nodes[i].get_node_or_null("Bug") != null:
				bug_i = i
		print("BUG spot ", bug_i, " wandering animals ", _motions().size(), " restless ", _motions().filter(func(m): return m.restless).size())
		var ms: Array = _motions()
		if not ms.is_empty():  # (the camera on the nearest wandering one: off screen they rest, by design)
			var cam0 = forest.camera
			var at0: Vector3 = ms[0].model.global_position
			cam0.target_position = Vector3(at0.x, cam0.target_position.y, at0.z)
			cam0.target_zoom = 0.35
	if frame == 420:
		for m in _motions():
			last[m] = m.model.global_position
			still[m] = 0.0
	if frame > 420 and frame < 1320 and forest != null:  # (15 s: how long each stood)
		for m in _motions():
			if last.has(m):
				if m.model.global_position.distance_to(last[m]) < 0.002:
					still[m] += d
				last[m] = m.model.global_position
	if frame == 1320:
		var worst: float = 0.0
		for m in still:
			worst = maxf(worst, still[m])
		for m in still:
			print("  seen ", m._seen, " state ", m._state, " left ", snappedf(m._left, 0.1), " player ", m._player != null, " dist ", snappedf(forest.camera.get_node("Camera3D").global_position.distance_to(m.model.global_position) if forest.camera.has_node("Camera3D") else -1.0, 0.1))
		print("STOOD STILL over 15 s: most ", snappedf(worst, 0.1), " s; each ", still.values().map(func(v): return snappedf(v, 0.1)))
		if bug_i >= 0:
			var node = forest.piece_nodes[bug_i]
			var cam = forest.camera
			cam.target_position = Vector3(node.global_position.x, cam.target_position.y, node.global_position.z)
			cam.target_zoom = 0.25
	if frame >= 1400 and frame < 3200 and bug_i >= 0 and not busy and frame % 40 == 0 and tries < 6:
		var key2: String = pl.play.gather_key(bug_i, &"forest")
		if load("res://src/features/economy/market_rules.gd").gather_left(pl.play.game, key2) > 0:
			print("BUG done after ", tries, " tries; nets left ", load("res://src/features/economy/market_rules.gd").tool_uses(pl.play.game, "net"))
			tries = 99
		else:
			tries += 1
			var before: int = load("res://src/features/economy/market_rules.gd").tool_uses(pl.play.game, "net")
			_chase(bug_i)
			print("TRY ", tries, " net uses ", before, " -> ", load("res://src/features/economy/market_rules.gd").tool_uses(pl.play.game, "net"), " toast '", pl.play.hud._toast.text, "'")
			shot_at = frame
	if shot_at > 0 and frame == shot_at + 150 and bug_i >= 0:
		var nb = forest.piece_nodes[bug_i]
		var host = nb.get_meta(&"bug_host") if nb.has_meta(&"bug_host") else null
		var mk = pl.play._labels.get(nb)
		print("  after: host ", (host.name if host != null and is_instance_valid(host) else "own"), " first tree's picture shown ", mk != null and is_instance_valid(mk) and mk.visible, " trail ", nb.find_children("Trail", "", true, false).size())
	if shot_at > 0 and frame in [shot_at + 6, shot_at + 12, shot_at + 18, shot_at + 40] and tries <= 2:
		get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1176_net_%d_%d.png" % [tries, frame - shot_at]))
	if frame == 3300:
		quit()
	return false


func MarketRules_left(_k: String) -> int:
	return 0
