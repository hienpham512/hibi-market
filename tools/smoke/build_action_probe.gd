extends SceneTree
## D575: how long each build-mode action takes in the market (pick up, set down, resize, choose), in ms (a COPY of the
## owner's save in user://perf_saves/; run with -- --keep-speed).
var frame: int = 0
var pl
var uid: String


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _ms(t0: int) -> float:
	return (Time.get_ticks_usec() - t0) / 1000.0


func _run() -> void:
	var m = pl.places.get(&"market")
	var b = pl.play.builder
	for p in pl.game.market_pieces:
		var d = load("res://src/features/market_build/market_grid.gd").piece_data(StringName(String(p.id)))
		if d != null and int(d.category) == 3:
			uid = String(p.uid)
			break
	b.toggle()
	await process_frame
	var t: int = Time.get_ticks_usec()
	b._choose(uid)
	print("ACT choose %.1f ms" % _ms(t))
	t = Time.get_ticks_usec()
	b._start_move(uid)
	print("ACT pick up %.1f ms" % _ms(t))
	await process_frame
	var n: Node3D = m.world.nodes.get(uid)
	b._mouse = root.get_camera_3d().unproject_position(n.global_position + Vector3(3, 0, 0)) if n != null else Vector2(640, 360)
	await process_frame
	var piece: Dictionary = m.world.grid.pieces.get(uid, {})
	var rules = pl.game.rules
	t = Time.get_ticks_usec()
	var g = rules.market_grid()
	print("ACT rule parts: market_grid %.1f ms (%d pieces)" % [_ms(t), pl.game.market_pieces.size()])
	var dd = piece.data
	t = Time.get_ticks_usec()
	var sp = g.place_check(dd, Vector2i(int(piece.at.x) + 2, int(piece.at.y)), int(piece.turn), uid, -1)
	print("ACT rule parts: place_check %.1f ms -> %s" % [_ms(t), sp.why])
	t = Time.get_ticks_usec()
	var rt = g.route_to_road(dd, Vector2i(int(piece.at.x) + 2, int(piece.at.y)), int(piece.turn), 24, uid, -1)
	print("ACT rule parts: route_to_road %.1f ms (%d cells)" % [_ms(t), rt.size()])
	t = Time.get_ticks_usec()
	var rr = await root.get_node("Backend").submit(load("res://src/core/backend/backend_request.gd").new(&"move_piece", {"uid": uid,
		"x": int(piece.at.x) + 2, "z": int(piece.at.y), "turn": int(piece.turn), "q": -1}))
	print("ACT set down: rule %.1f ms (%s)" % [_ms(t), rr.accepted])
	t = Time.get_ticks_usec()
	m.world.sync()
	print("ACT set down: world.sync %.1f ms" % _ms(t))
	t = Time.get_ticks_usec()
	b._after_change()
	print("ACT set down: after_change %.1f ms" % _ms(t))
	b._cancel()
	t = Time.get_ticks_usec()
	await b._drop()
	print("ACT set down %.1f ms" % _ms(t))
	t = Time.get_ticks_usec()
	var r = await root.get_node("Backend").submit(load("res://src/core/backend/backend_request.gd").new(&"set_piece_look", {"uid": uid, "size": 0.8}))
	var t2: int = Time.get_ticks_usec()
	m.world.sync()
	print("ACT resize: rule %.1f ms, rebuild %.1f ms" % [(t2 - t) / 1000.0, _ms(t2)])
	t = Time.get_ticks_usec()
	m.world.refresh_network()
	print("ACT walk network alone %.1f ms" % _ms(t))
	t = Time.get_ticks_usec()
	m.decks_changed()
	m._build_decks()
	print("ACT decks alone %.1f ms" % _ms(t))
	t = Time.get_ticks_usec()
	var all: Array = m.find_children("*", "MeshInstance3D", true, false)
	print("ACT find_children %.1f ms, %d meshes" % [_ms(t), all.size()])
	t = Time.get_ticks_usec()
	var decks: Array = []
	for mi in all:
		if mi.mesh != null and mi.is_visible_in_tree() and m._is_deck(mi):
			decks.append(mi)
	print("ACT deck filter %.1f ms, %d decks" % [_ms(t), decks.size()])
	t = Time.get_ticks_usec()
	var faces: int = 0
	for mi in decks:
		faces += m._faces_of(mi.mesh).size() / 3
	print("ACT faces read %.1f ms, %d triangles" % [_ms(t), faces])
	var names: Dictionary = {}
	for mi in decks:
		var top: Node = mi
		while top.get_parent() != m:
			top = top.get_parent()
		names[String(top.name)] = int(names.get(String(top.name), 0)) + m._faces_of(mi.mesh).size() / 3
	var arr: Array = names.keys()
	arr.sort_custom(func(x, y): return names[x] > names[y])
	print("ACT biggest decks: ", arr.slice(0, 8).map(func(k): return "%s %d" % [k, names[k]]))
	t = Time.get_ticks_usec()
	b._after_change()
	print("ACT after_change %.1f ms" % _ms(t))
	quit()


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		pl.switch_to(&"market")
	if frame == 240:
		_run()
	return false
