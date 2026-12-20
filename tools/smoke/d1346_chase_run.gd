extends SceneTree
## D1346–D1349 (windowed, -- --no-save): a forest animal, tried once, runs non-stop through the trees to its cave and is
## gone there (no net: a cage); one chop at a time; on the mountain only open areas' animals are out, and a held press
## strikes on (a swing and a tool use each) until it is let go.
var frame: int = 0
var pl
var fo
var mt
var spot_i: int = -1
var trees: Array = []
var samples: Array = []
var stops: int = 0
var last_pos := Vector3.INF
const OUT := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1346/"


func _shot(n: String) -> void:
	print("SHOT ", n, " ", root.get_viewport().get_texture().get_image().save_png(OUT + n))


func _initialize() -> void:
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
		if s != null and String(s.resource_path).get_file() in ["story_scene.gd", "day_over_card.gd", "need_card.gd", "pack_pick.gd", "level_up_card.gd", "catch_card.gd", "info_card.gd", "guide_card.gd"]:
			n.queue_free()
	var mr = load("res://src/features/economy/market_rules.gd")
	var game = pl.play.game
	if frame == 100 and OS.get_cmdline_user_args().has("--mountain"):
		frame = 1890
		return false
	if frame == 100:
		game.farm_items["tool_trap"] = 40
		game.farm_items["tool_saw"] = 40
		pl.play.places.switch_to(&"forest")
	if frame == 400:
		fo = pl.play.places.places[&"forest"]
		for i in fo.layout.pieces.size():
			var key: String = pl.play.gather_key(i, &"forest")
			if mr.gather_left(game, key) > 0 or fo.piece_nodes[i] == null or not fo.piece_nodes[i].is_visible_in_tree():
				continue
			var g: String = mr.forest_group(i, "forest")
			if g == "animal" and spot_i < 0 and pl.play._motion_of(fo.piece_nodes[i]) != null:
				spot_i = i
			elif g == "tree" and trees.size() < 2:
				trees.append(i)
		# one chop at a time
		var k0: String = pl.play.gather_key(trees[0], &"forest")
		var k1: String = pl.play.gather_key(trees[1], &"forest")
		pl.play._gather(fo, trees[0])
		pl.play._gather(fo, trees[1])
		set_meta(&"keys", [k0, k1])
		var at: Vector3 = fo.piece_nodes[spot_i].global_position
		fo.camera.target_position = Vector3(at.x, fo.camera.target_position.y, at.z)
		fo.camera.target_zoom = 0.45
	if frame == 460:
		var ks: Array = get_meta(&"keys")
		print("ONE AT A TIME: first tree taken ", mr.gather_left(game, ks[0]) > 0, ", second clicked during it taken ", mr.gather_left(game, ks[1]) > 0)
	if frame == 700:
		pl.play._chase(fo, spot_i)
		set_meta(&"t0", Time.get_ticks_msec())
	if frame == 702:
		var cages: int = 0
		for n in root.find_children("*", "Sprite3D", true, false):
			if n.texture != null and String(n.texture.resource_path).contains("trap"):
				cages += 1
		print("CAGE pictures on the animal's try: ", cages)
		_shot("0_forest_cage_coming_down.png")
		if OS.get_cmdline_user_args().has("--cage"):
			quit()
	if frame == 712:
		var nets: int = 0
		for n in root.find_children("*", "Sprite3D", true, false):
			if n.texture != null and String(n.texture.resource_path).contains("net"):
				nets += 1
		print("NET pictures on the animal's try: ", nets)
		_shot("1_forest_cage_on_try.png")
	if frame > 712 and frame < 1900 and frame % 15 == 0 and spot_i >= 0:
		var mo = pl.play._motion_of(fo.piece_nodes[spot_i])
		var key: String = pl.play.gather_key(spot_i, &"forest")
		if mo != null and mo.model != null and is_instance_valid(mo.model) and mr.gather_left(game, key) <= 0:
			var at2: Vector3 = mo.model.global_position
			if last_pos != Vector3.INF and mo.running() and at2.distance_to(last_pos) < 0.05:
				stops += 1
			samples.append(snappedf(at2.distance_to(fo.piece_nodes[spot_i].global_position), 0.1))
			last_pos = at2
			fo.camera.target_position = Vector3(at2.x, fo.camera.target_position.y, at2.z)
		elif not has_meta(&"gone"):
			set_meta(&"gone", frame)
			print("SECONDS to gone ", (Time.get_ticks_msec() - int(get_meta(&"t0"))) / 1000.0)
			print("FOREST run: metres from its spot, every 15 frames ", samples, " stalls while running ", stops, "; gone ", mr.gather_left(game, key) > 0, " at frame ", frame)
	if frame == 850:
		_shot("2_forest_running_to_cave.png")
	if frame == 1900:
		if not has_meta(&"gone") and fo != null:
			print("FOREST run not over: ", samples)
		pl.play.places.switch_to(&"mountain")
	if frame == 2200:
		mt = pl.play.places.places[&"mountain"]
		var mc = load("res://src/features/mountain/mountain_clear_rules.gd")
		var shown := {}
		var hidden: int = 0
		for i in mt.layout.pieces.size():
			if mr.forest_group(i, "mountain") in ["animal", "serow"] and mt.piece_nodes[i] != null:
				var area: int = mc.animal_area(i, mt.layout.pieces[i].position)
				if mt.piece_nodes[i].visible:
					var now_a: int = mc.area_at(Vector2(mt.piece_nodes[i].position.x, mt.piece_nodes[i].position.z))
					shown[area] = shown.get(area, []) + [now_a]
				else:
					hidden += 1
		print("MOUNTAIN animals shown by area ", shown, " hidden ", hidden, " open ", game.mountain.get("open"))
		var mv = mt.get_node_or_null(^"MountainClear")
		for k in mv._nodes:
			if String(k).begins_with("o:4:"):
				var n0: Node3D = mv._nodes[k]
				var area2: int = int(String(k).get_slice(":", 1))
				var idx: int = int(String(k).get_slice(":", 2))
				if mc.is_cleared(game, area2, idx) or mc.swings_of(area2, idx) < 12:
					continue
				mt.camera.target_position = Vector3(n0.global_position.x, mt.camera.target_position.y, n0.global_position.z)
				mt.camera.target_zoom = 0.3
				set_meta(&"obj", [area2, idx, k])
				break
	if frame == 2350 and has_meta(&"obj"):
		var mc2 = load("res://src/features/mountain/mountain_clear_rules.gd")
		var o: Array = get_meta(&"obj")
		var mv2 = mt.get_node_or_null(^"MountainClear")
		var cam: Camera3D = mt.get_viewport().get_camera_3d()
		var n1: Node3D = mv2._nodes[o[2]]
		var sp: Vector2 = cam.unproject_position(n1.global_position + Vector3(0, pl.play._top_of(n1) * n1.scale.y * 0.45, 0))
		var hit: Array = pl.play._view_pick(mt, mv2, sp, mt.ground_point(sp))
		print("PICK under the press ", hit, " key ", mv2.last_key, " wanted ", o[2])
		var tool: String = String(mc2.KINDS[String(mc2.objects(o[0])[o[1]].kind)].tool)
		game.farm_items[tool] = maxi(int(game.farm_items.get(tool, 0)), 3)
		set_meta(&"before", [mc2.hits(game, o[0], o[1]), mr.tool_uses(game, tool), tool, mc2.swings_of(o[0], o[1])])
		var k: Vector2 = Vector2(DisplayServer.window_get_size()) / root.get_viewport().get_visible_rect().size
		Input.warp_mouse(sp * k)
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = sp * k
		ev.global_position = sp * k
		Input.parse_input_event(ev)
		print("PRESS sent")
		set_meta(&"pressed_ms", Time.get_ticks_msec())
	if frame == 2360 and has_meta(&"obj"):
		print("HOLD started ", not pl.play._hold.is_empty(), " ", pl.play._hold)
	if frame == 2390:
		_shot("3_mountain_held_strike.png")
	if has_meta(&"pressed_ms") and not has_meta(&"released") and Time.get_ticks_msec() - int(get_meta(&"pressed_ms")) >= 2000:
		set_meta(&"released", Time.get_ticks_msec())
		var ev2 := InputEventMouseButton.new()
		ev2.button_index = MOUSE_BUTTON_LEFT
		ev2.pressed = false
		ev2.position = root.get_viewport().get_mouse_position() * Vector2(DisplayServer.window_get_size()) / root.get_viewport().get_visible_rect().size
		Input.parse_input_event(ev2)
	if has_meta(&"released") and Time.get_ticks_msec() - int(get_meta(&"released")) >= 2500 and has_meta(&"obj"):
		var mc3 = load("res://src/features/mountain/mountain_clear_rules.gd")
		var o2: Array = get_meta(&"obj")
		var b: Array = get_meta(&"before")
		print("HOLD 2 s, then 2.5 s let go: hits ", b[0], " -> ", mc3.hits(game, o2[0], o2[1]), " (cleared ", mc3.is_cleared(game, o2[0], o2[1]), ", needs ", b[3], "); ", b[2], " uses ", b[1], " -> ", mr.tool_uses(game, b[2]))
		quit()
	return false
