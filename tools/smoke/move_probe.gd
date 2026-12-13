extends SceneTree
## Polish-03 #1 (the owner: "moving a default object duplicates it"): a new game; on the farm a pre-placed decoration
## is picked up in build mode and moved 3 m, Done; in the market a pre-placed piece is moved the same way; the game
## saves, the scene is loaded again from that save, and each model is counted at its new and old spot. Prints
## "PROBE farm ok"/"PROBE market ok" or what went wrong. Uses its own save folder (never the player's).
## Untyped on purpose (a -s script can't name the game's classes).

var frame: int = 0
var stage: int = 0
var pl
var farm_model: String = ""
var farm_to: Vector3
var farm_from: Vector3
var market_uid: String = ""
var market_id: String = ""
var market_to: Vector2i
var count_before: int = 0
var deco_at: Vector3
var deco_model: String = ""
var plot_from: Vector3
var plot_to: Vector3


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://test_saves_probe/"
	root.get_node("SaveSystem").delete_slot(root.get_node("SaveSystem").MAIN_SLOT) if root.get_node("SaveSystem").has_method("delete_slot") else null
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if stage == 0 and frame == 30:
		if pl.title != null:
			pl.title.queue_free()
		pl.game.tutorial_active = false
		pl.switch_to(&"farm")
	elif stage == 0 and frame == 150:
		stage = 1
		_move_farm()
	elif stage == 2 and frame == 260:
		stage = 3
		pl.switch_to(&"market")
	elif stage == 3 and frame == 380:
		stage = 4
		_move_market()
	elif stage == 5 and frame == 480:
		stage = 6
		pl.game.save_game()
		for d in pl.game.market_pieces:
			if String(d.uid) == market_uid:
				print("PROBE market uid before save at ", d.x, ",", d.z)
		print("PROBE saved, reloading")
		frame = 0
		change_scene_to_file("res://src/features/places/places.tscn")
	elif stage == 6 and frame == 30:
		if pl.title != null:
			pl.title.queue_free()
		pl.switch_to(&"farm")
	elif stage == 6 and frame == 150:
		_check_farm()
		pl.switch_to(&"market")
	elif stage == 6 and frame == 280:
		_check_market()
		print("PROBE done")
		return true
	return false


func _move_farm() -> void:
	var p = pl.places[&"farm"]
	var bm = pl.play.build
	for i in p.layout.pieces.size():
		var piece = p.layout.pieces[i]
		if piece.removed or i >= p.piece_nodes.size() or p.piece_nodes[i] == null or piece.model == null:
			continue
		if piece.kind != 0:  # (a plain decoration)
			continue
		farm_model = piece.model.resource_path
		farm_from = p.piece_nodes[i].position
		break
	print("PROBE farm moving ", farm_model, " from ", farm_from, " pieces ", p.layout.pieces.size(), " nodes ", _count(p, farm_model))
	count_before = _count(p, farm_model)
	bm.toggle()
	bm.click(farm_from)
	if bm.held.is_empty():
		print("PROBE farm FAIL nothing picked")
		stage = 2
		return
	farm_to = farm_from + Vector3(3, 0, 0)
	bm.held.node.position = farm_to + Vector3(0, 0.12, 0)
	bm._valid = true
	bm._put_down(p)
	await bm.finish(true)
	print("PROBE farm moved; nodes now ", _count(p, farm_model))
	# a decoration placed by the player, then an extra plot with a crop on it, then the plot moved
	var g = pl.game
	var deco: Dictionary = {}
	for e in pl.play.catalog.entries:
		if String(e.kind) == "decor":
			deco = e
			break
	g.decor_owned[pl.play.entry_key(deco)] = 3
	bm.toggle()
	bm.start_placing(deco)
	deco_at = farm_from + Vector3(0, 0, 4)
	bm.held.node.position = deco_at + Vector3(0, 0.12, 0)
	bm._valid = true
	bm._put_down(p)
	await bm.finish(true)
	deco_model = String(deco.model)
	var entry := {"x": farm_from.x + 6.0, "z": farm_from.z, "r": 0.0, "paddy": false, "kind": "plot"}
	g.extra_plots.append(entry)
	pl.play._spawn_extra_plot(p, entry)
	var idx: int = -1
	for i in p.layout.pieces.size():
		if p.layout.pieces[i].has_meta(&"extra") and is_equal_approx(p.layout.pieces[i].position.x, entry.x):
			idx = i
	g.fields[pl.play.field_key(idx)] = {"crop": "daikon", "planted_at": g.now()}
	plot_from = Vector3(entry.x, 0, entry.z)
	bm.toggle()
	bm.click(plot_from)
	if bm.held.is_empty() or bm.held.type != "piece" or int(bm.held.index) != idx:
		print("PROBE farm FAIL plot not picked ", bm.held.get("index", -1), " want ", idx)
	else:
		plot_to = plot_from + Vector3(0, 0, -3)
		bm.held.node.position = plot_to + Vector3(0, 0.12, 0)
		bm._valid = true
		bm._put_down(p)
	await bm.finish(true)
	stage = 2


func _count(p, model: String) -> int:
	var n: int = 0
	for i in p.layout.pieces.size():
		var piece = p.layout.pieces[i]
		if not piece.removed and piece.model != null and piece.model.resource_path == model:
			n += 1
	return n


func _near(p, model: String, at: Vector3) -> int:
	var n: int = 0
	for i in p.layout.pieces.size():
		var piece = p.layout.pieces[i]
		if piece.removed or piece.model == null or piece.model.resource_path != model:
			continue
		if Vector2(piece.position.x, piece.position.z).distance_to(Vector2(at.x, at.z)) < 0.6:
			n += 1
	return n


func _move_market() -> void:
	var g = pl.game
	for d in g.market_pieces:
		if String(d.id).begins_with("decor_lantern_post") or String(d.id) == "decor_well":
			market_uid = String(d.uid)
			market_id = String(d.id)
			break
	var before: int = 0
	for d in g.market_pieces:
		before += 1 if String(d.id) == market_id else 0
	var d0: Dictionary = {}
	for d in g.market_pieces:
		if String(d.uid) == market_uid:
			d0 = d.duplicate()
	print("PROBE market moving ", market_uid, " ", market_id, " at ", d0.x, ",", d0.z, " count ", before)
	var mb = pl.play.builder
	mb.toggle()
	var ok: bool = false
	for dx in [2, -2, 3, -3, 4]:
		for dz in [0, 2, -2]:
			var r = await pl.play.ask(&"move_piece", {"uid": market_uid, "x": int(d0.x) + dx, "z": int(d0.z) + dz, "turn": int(d0.turn), "q": int(d0.get("q", -1))})
			if r.accepted:
				market_to = Vector2i(int(d0.x) + dx, int(d0.z) + dz)
				ok = true
				break
		if ok:
			break
	mb._after_change() if mb.has_method("_after_change") else null
	var after: int = 0
	for d in g.market_pieces:
		after += 1 if String(d.id) == market_id else 0
	print("PROBE market moved ", ok, " to ", market_to, " count ", after, " world nodes ", pl.places[&"market"].world.nodes.size() if "world" in pl.places[&"market"] else -1)
	if mb.active:
		mb.toggle()
	stage = 5


func _check_farm() -> void:
	var p = pl.places[&"farm"]
	var total: int = _count(p, farm_model)
	var at_new: int = _near(p, farm_model, farm_to)
	var at_old: int = _near(p, farm_model, farm_from)
	print("PROBE farm after reload: total ", total, " (before ", count_before, ") at new ", at_new, " at old ", at_old)
	print("PROBE farm ", "ok" if total == count_before and at_new == 1 and at_old == 0 else "FAIL")
	var deco_n: int = _near(p, deco_model, deco_at)
	print("PROBE deco after reload: at its place ", deco_n, " total ", _count(p, deco_model))
	var plot_new: int = 0
	var plot_old: int = 0
	var crop_ok: bool = false
	for i in p.layout.pieces.size():
		var piece = p.layout.pieces[i]
		if not piece.has_meta(&"extra"):
			continue
		if Vector2(piece.position.x, piece.position.z).distance_to(Vector2(plot_to.x, plot_to.z)) < 0.3:
			plot_new += 1
			crop_ok = pl.game.fields.has(pl.play.field_key(i))
		if Vector2(piece.position.x, piece.position.z).distance_to(Vector2(plot_from.x, plot_from.z)) < 0.3:
			plot_old += 1
	print("PROBE plot after reload: at new ", plot_new, " at old ", plot_old, " crop kept ", crop_ok)
	print("PROBE plot ", "ok" if plot_new == 1 and plot_old == 0 and crop_ok and deco_n == 1 else "FAIL")


func _check_market() -> void:
	var g = pl.game
	var n: int = 0
	var at_new: int = 0
	for d in g.market_pieces:
		if String(d.id) == market_id:
			n += 1
			if Vector2i(int(d.x), int(d.z)) == market_to:
				at_new += 1
	var m = pl.places[&"market"]
	var nodes: int = 0
	for i in m.layout.pieces.size():
		var piece = m.layout.pieces[i]
		if not piece.removed and piece.model != null and i < m.piece_nodes.size() and m.piece_nodes[i] != null \
				and Vector2(piece.position.x, piece.position.z).distance_to(Vector2(m.piece_nodes[i].position.x, m.piece_nodes[i].position.z)) < 0.01:
			pass
	for d in g.market_pieces:
		if String(d.uid) == market_uid:
			print("PROBE market uid after reload at ", d.x, ",", d.z)
	print("PROBE market after reload: ", market_id, " count ", n, " at new ", at_new)
	print("PROBE market ", "ok" if at_new == 1 else "FAIL")
