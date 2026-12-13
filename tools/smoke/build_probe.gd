extends SceneTree
## Polish-03 #4–11: the shared build mode, played through in each place (a new game in its own save folder):
## - farm: the HUD hides; a bench bought into the cart (nothing paid yet), two set down, Done pays the cart in one request
##   (coins down by exactly the cart), both stay; a placed decoration sold (50%) on Done; Discard undoes a move;
## - market: a lantern post from the cart set down as an unpaid blueprint, Done pays and builds it; "Don't buy" takes a
##   second one away; no grid while building (the footprint is one patch);
## - farmhouse: a piece from the cart placed when Done pays.
## Prints "PROBE <part> ok" or what went wrong. Untyped on purpose (a -s script can't name the game's classes).

var frame: int = 0
var step: int = 0
var pl
var fails: int = 0


func _initialize() -> void:
	var saves = root.get_node("SaveSystem")
	saves.save_dir = "user://test_saves_probe/"
	saves.delete_slot(saves.MAIN_SLOT)
	change_scene_to_file("res://src/features/places/places.tscn")


## The open "Sell it?" / Done confirmation, or null.
func _confirm():
	for n in root.find_children("BuildConfirm", "", true, false):
		if not n.is_queued_for_deletion():
			return n
	return null


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print("PROBE ", "ok   " if ok else "FAIL ", what)


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30:
		if pl.title != null:
			pl.title.queue_free()
		pl.game.tutorial_active = false
		pl.game.coins = 5000
		pl.game.level = 10
		pl.switch_to(&"farm")
	elif frame == 150 and step == 0:
		step = 1
		_farm()
	elif frame == 400 and step == 2:
		step = 3
		pl.switch_to(&"market")
	elif frame == 520 and step == 3:
		step = 4
		_market()
	elif frame == 800 and step == 5:
		step = 6
		pl.switch_to(&"farm")
	elif frame == 900 and step == 6:
		step = 7
		_house()
	elif step == 8:
		print("PROBE done, fails ", fails)
		return true
	return false


func _farm() -> void:
	var play = pl.play
	var g = pl.game
	var p = pl.places[&"farm"]
	var bm = play.build
	bm.start()
	_check(pl.play.hud.build_mode, "farm: the HUD steps aside in build mode")
	var bench: Dictionary = {}
	for e in bm.shop_sections()[0][2]:
		if String(e.key).ends_with("bench_wood_a.glb"):
			bench = e
	_check(not bench.is_empty(), "farm: the shop has the wooden bench")
	var coins0: int = g.coins
	var owned0: int = int(g.decor_owned.get(String(bench.key).trim_prefix("decor:"), 0))
	# (the owner, 12 Dec: bought at once in Place…'s shop sections, no cart)
	var rb = await play.ask(&"pay_build_cart", {"items": [{"key": String(bench.key), "qty": 2}], "confirmed": true})
	_check(rb.accepted and g.coins == coins0 - 2 * int(bench.price), "farm: two benches paid at once (%d → %d)" % [coins0, g.coins])
	bm._bought(String(bench.key), 2)  # (as Place…'s shop card does after an accepted purchase)
	owned0 = int(g.decor_owned.get(String(bench.key).trim_prefix("decor:"), 0))
	bm.start_placing(bench)
	for k in 2:
		if k == 1:
			_check(not bm.held.is_empty(), "farm: after setting one down the next stays in hand")
		bm.held.node.position = Vector3(6.0 + 3.0 * k, 0.12, 8.0)
		bm._valid = true
		bm._put_down(p)
	_check(bm.session.left(String(bench.key), bm._owned(String(bench.key))) == owned0 - 2, "farm: two fewer left after two")
	await process_frame
	await process_frame
	_check(bm._bar.coins_tag() != null and bm._bar.coins_tag().shown() == g.coins, "farm: the build bar shows the coins (%d, shown %d)" % [g.coins, bm._bar.coins_tag().shown() if bm._bar.coins_tag() != null else -1])
	bm._cancel_hand()
	# a click chooses by the model: the mouse on the bench's body, the ground point far from it
	var cam = p.get_viewport().get_camera_3d()
	var bench_node = null
	for i in p.layout.pieces.size():
		if p.piece_nodes[i] != null and p.piece_nodes[i].position.distance_to(Vector3(9.0, 0.0, 8.0)) < 0.8:
			bench_node = p.piece_nodes[i]
	if bench_node != null:
		play._pick_screen = cam.unproject_position(bench_node.global_position + Vector3(0, 0.45, 0))
		bm.click(Vector3(30.0, 0.0, -30.0))
		_check(not bm.chosen.is_empty() and bm.chosen.get("node") == bench_node, "farm: a click on the bench's model chooses it")
		bm._choose({})
	else:
		_check(false, "farm: the second bench's node")
	await bm.finish(true, false)
	_check(g.coins == coins0 - 2 * int(bench.price), "farm: nothing more paid on Done (%d → %d)" % [coins0, g.coins])
	var placed: int = 0
	for e in g.place_edits(&"farm").added:
		if String(e.model).ends_with("bench_wood_a.glb") and not bool(e.get("removed", false)):
			placed += 1
	_check(placed == 2, "farm: both benches stand (%d)" % placed)
	_check(not pl.play.hud.build_mode, "farm: the HUD is back after Done")
	# sell one of them for half, on Done
	bm.start()
	var idx: int = -1
	for i in p.layout.pieces.size():
		var pc = p.layout.pieces[i]
		if pc.model != null and pc.model.resource_path.ends_with("bench_wood_a.glb") and not pc.removed and pc.has_meta(&"entry"):
			idx = i
	var c1: int = g.coins
	bm._choose({"type": "piece", "index": idx, "node": p.piece_nodes[idx]})
	bm._on_action("sell")
	await process_frame
	var confirm = _confirm()
	_check(confirm != null and g.coins == c1, "farm: Sell asks first ('Sell it?'), nothing paid yet")
	if confirm != null:
		confirm.answer("sell")
		for k in 5:
			await process_frame
	_check(g.coins == c1 + int(bench.price) / 2 and not p.piece_nodes[idx].visible and bm.active,
		"farm: sold for half at once, still building (%d → %d)" % [c1, g.coins])
	await bm.finish(true, false)
	_check(g.coins == c1 + int(bench.price) / 2, "farm: Done pays nothing more for it (%d)" % g.coins)
	# Discard undoes a move
	bm.start()
	var fh: int = -1
	for i in p.layout.pieces.size():
		var pc2 = p.layout.pieces[i]
		if pc2.model != null and pc2.model.resource_path.ends_with("farm_farmhouse.glb"):
			fh = i
	var was: Vector3 = p.layout.pieces[fh].position
	bm._choose({"type": "piece", "index": fh, "node": p.piece_nodes[fh]})
	bm._on_action("move")
	bm.held.node.position = was + Vector3(4, 0.12, 0)
	bm._valid = true
	bm._put_down(p)
	await bm.finish(false, false)
	_check(p.layout.pieces[fh].position.is_equal_approx(was), "farm: Discard put the farmhouse back")
	bm.start()
	bm._choose({"type": "piece", "index": fh, "node": p.piece_nodes[fh]})
	bm._on_action("move")
	bm.held.node.position = was + Vector3(30, 0.12, 0)
	bm._valid = false
	bm.click(Vector3(1, 0, 1))
	_check(not bm.held.is_empty() and p.layout.pieces[fh].position.is_equal_approx(was),
		"farm: where it can't stand is not allowed; the farmhouse stays in hand, its place unchanged")
	bm._cancel_hand()
	await bm.finish(false, false)
	# polish-03 #14: a workshop bought in the store, then placed with build mode
	_check(p.layout.building(&"feed_mill") == null, "farm: no feed mill site before it is bought")
	var r = await play.ask(&"pay_build_cart", {"items": [{"key": "building:feed_mill", "qty": 1}]})
	_check(r.accepted and int(g.decor_owned.get("building:feed_mill", 0)) == 1, "farm: the feed mill bought into the storehouse")
	bm.start()
	var mill: Dictionary = {}
	for e in bm.owned_entries():
		if String(e.key) == "building:feed_mill":
			mill = e
	_check(not mill.is_empty(), "farm: the feed mill is in Place's Owned")
	bm.start_placing(mill)
	bm.held.node.position = Vector3(14.0, 0.12, 14.0)
	bm._valid = true
	bm._put_down(p)
	bm._cancel_hand()
	await bm.finish(true, false)
	var slot = p.layout.building(&"feed_mill")
	_check(g.farm_built.has("feed_mill") and slot != null and Vector2(slot.position.x, slot.position.z).distance_to(Vector2(14, 14)) < 0.6,
		"farm: Done built the feed mill where it was put")
	await _farm4(bench)
	step = 2


## Polish-04 #10, #12–14: Save keeps it and stays; the ✕ over a placed thing takes it back; Buy one more; a planted
## tree moved.
func _farm4(bench: Dictionary) -> void:
	var play = pl.play
	var g = pl.game
	var p = pl.places[&"farm"]
	var bm = play.build
	bm.start()
	var coins0: int = g.coins
	bm.start_placing(bench)
	await bm._buy_one_more()
	_check(bm.session.cart.is_empty() and g.coins == coins0 - int(bench.price), "farm4: Buy one more paid at once (%d → %d)" % [coins0, g.coins])
	var before: int = int(g.decor_owned.get(String(bench.key).trim_prefix("decor:"), 0))
	bm.held.node.position = Vector3(4.0, 0.12, 12.0)
	bm._valid = true
	bm._put_down(p)
	var spots: Dictionary = bm._session_spots()
	_check(spots.size() == 1, "farm4: the bench set down has its ✕ (%d)" % spots.size())
	await bm._remove_placed(String(spots.keys()[0]))
	_check(bm._session_spots().is_empty(), "farm4: its ✕ took it back")
	bm.held.node.position = Vector3(5.0, 0.12, 12.5)
	bm._valid = true
	bm._put_down(p)
	await bm.save_now()
	_check(bm.active, "farm4: Save keeps build mode open")
	_check(bm.session.cart.is_empty(), "farm4: nothing waits to be paid after Save")
	var standing: int = 0
	for e in g.place_edits(&"farm").added:
		if String(e.model).ends_with("bench_wood_a.glb") and absf(float(e.x) - 5.0) < 0.6:
			standing += 1
	_check(standing == 1, "farm4: the saved bench stands (%d)" % standing)
	bm._cancel_hand()
	# a tree planted on the grass, moved in build mode
	g.saplings["persimmon"] = 1
	var key: String = "tree:%d:%d" % [roundi(-20.0 * 10.0), roundi(14.0 * 10.0)]
	var r = await play.ask(&"plant_tree", {"plot": key, "tree": "persimmon"})
	_check(r.accepted, "farm4: a persimmon planted on the grass")
	play._show_orchard(p)
	bm.click(Vector3(-20.0, 0, 14.0))
	_check(String(bm.chosen.get("type", "")) == "tree", "farm4: clicking it in build mode chooses it")
	bm._on_action("move")
	_check(String(bm.held.get("type", "")) == "tree", "farm4: Move picks the tree up")
	bm.held.node.position = Vector3(-24.0, 0.12, 14.0)
	bm._valid = true
	await bm._put_down(p)
	var moved: String = "tree:%d:%d" % [roundi(-24.0 * 10.0), roundi(14.0 * 10.0)]
	_check(g.orchard.has(moved) and not g.orchard.has(key), "farm4: the tree stands at its new spot")
	await bm.finish(true, false)


func _market() -> void:
	var play = pl.play
	var g = pl.game
	var mb = play.builder
	await _market_place_window(play, g, mb)
	mb.toggle()
	play.close_window()
	var d = load("res://src/features/market_build/market_grid.gd").piece_data(&"decor_lantern_post")
	var key: String = "piece:decor_lantern_post"
	var coins0: int = g.coins
	g.build_inventory.erase("decor_lantern_post")
	mb.session.add_to_cart(key, "Lantern post", "build", d.cost, 2)
	mb._select(d)
	var grid = pl.places[&"market"].world.grid
	var spots: Array = []
	for y in range(30, 60):
		for x in range(10, 50):
			if spots.size() < 2 and grid.place_check(d, Vector2i(x, y), 0, "", 0).why == &"" and grid.owned_cell(Vector2i(x, y)):
				var far: bool = true
				for s in spots:
					far = far and absi(s.x - x) + absi(s.y - y) > 3
				if far:
					spots.append(Vector2i(x, y))
	_check(spots.size() == 2, "market: two free spots found")
	for s in spots:
		var r = await play.ask(&"place_piece", {"id": "decor_lantern_post", "x": s.x, "z": s.y, "turn": 0, "blueprint": true, "cart": true, "q": 0})
		if r.accepted:
			mb.session.take(key, 0)
			mb._cart_uids.append(String(r.data.uid))
	_check(mb._cart_uids.size() == 2 and g.coins == coins0, "market: two set down from the cart, nothing paid yet")
	_check(mb._ghost_cells == null or mb._ghost_cells.mesh is PlaneMesh, "market: the footprint is one soft patch, no grid")
	await mb.finish(true, true)
	var built: int = 0
	for p in g.market_pieces:
		if String(p.id) == "decor_lantern_post" and not bool(p.get("bp", false)) and spots.has(Vector2i(int(p.x), int(p.z))):
			built += 1
	_check(built == 2 and g.coins == coins0 - 2 * d.cost, "market: Done paid the cart and built both (%d built, coins %d → %d)" % [built, coins0, g.coins])
	# Don't buy: a cart piece goes away
	mb.toggle()
	play.close_window()
	var c1: int = g.coins
	mb.session.add_to_cart(key, "Lantern post", "build", d.cost, 1)
	var free: Vector2i = Vector2i(-1, -1)
	for y in range(30, 60):
		for x in range(10, 50):
			if free.x < 0 and grid.place_check(d, Vector2i(x, y), 0, "", 0).why == &"" and grid.owned_cell(Vector2i(x, y)):
				free = Vector2i(x, y)
	var r2 = await play.ask(&"place_piece", {"id": "decor_lantern_post", "x": free.x, "z": free.y, "turn": 0, "blueprint": true, "cart": true, "q": 0})
	mb.session.take(key, 0)
	mb._cart_uids.append(String(r2.data.uid))
	await mb.finish(true, false)
	var left: int = 0
	for p in g.market_pieces:
		left += 1 if String(p.uid) == String(r2.data.uid) else 0
	_check(left == 0 and g.coins == c1, "market: Don't buy took the cart's piece away, nothing paid")
	# polish-04 #10, #13: the ✕ over a piece set down this session; Save keeps it and stays in build mode
	mb.toggle()
	play.close_window()
	g.build_inventory["decor_lantern_post"] = 2
	mb._select(d)
	var spot2: Vector2i = Vector2i(-1, -1)
	for y in range(30, 60):
		for x in range(10, 50):
			if spot2.x < 0 and grid.place_check(d, Vector2i(x, y), 0, "", 0).why == &"" and grid.owned_cell(Vector2i(x, y)):
				spot2 = Vector2i(x, y)
	var r3 = await play.ask(&"place_piece", {"id": "decor_lantern_post", "x": spot2.x, "z": spot2.y, "turn": 0, "owned_only": true, "q": 0, "confirmed": true})
	mb._record({"do": "place", "uid": String(r3.data.uid), "id": "decor_lantern_post", "x": spot2.x, "z": spot2.y, "turn": 0, "bp": false, "q": 0, "replaced": {}, "cart": false})
	mb._after_change()
	_check(mb._session_spots().has(String(r3.data.uid)), "market: the piece set down has its ✕")
	await mb._remove_placed(String(r3.data.uid))
	_check(int(g.build_inventory.get("decor_lantern_post", 0)) == 2, "market: its ✕ put it back in the inventory")
	await mb.save_now()
	_check(mb.active, "market: Save keeps build mode open")
	await mb.finish(true, false)
	step = 5


## The owner, 12 Dec: Build opens nothing (like the farm); Place… is Owned first, then the shop's sections, bought at
## once into Owned; the hand lets go after setting a piece down (no copy over it); a click on a model chooses it.
func _market_place_window(play, g, mb) -> void:
	play.close_window()
	# the owner, 12 Dec: every piece drawn once (the market's own layout loop built the world's pieces a second time)
	var m0 = pl.places[&"market"]
	var models: Dictionary = {}
	for p in g.market_pieces:
		var pd = load("res://src/features/market_build/market_grid.gd").piece_data(StringName(p.id))
		if pd != null and not pd.models.is_empty():
			models[pd.models[0]] = true
	var copies: int = 0
	for c in m0.get_children():
		if c is Node3D and models.has(c.scene_file_path):
			copies += 1
	var drawn_lanterns: int = 0
	for c in m0.world.get_children():
		if c is Node3D and c.scene_file_path.ends_with("town_lantern_post.glb") and c.visible:
			drawn_lanterns += 1
	var saved_lanterns: int = 0
	for p in g.market_pieces:
		saved_lanterns += 1 if String(p.id) == "decor_lantern_post" else 0
	_check(copies == 0, "market: no second copy of a piece outside the market's world (%d)" % copies)
	_check(drawn_lanterns == saved_lanterns, "market: lanterns drawn = saved (%d / %d)" % [drawn_lanterns, saved_lanterns])
	var seen_before: Dictionary = {}
	for c in pl.places[&"market"].get_children():
		if c.get_script() != null and String(c.get_script().resource_path).ends_with("market_character.gd"):
			seen_before[c] = c.visible
	mb.toggle()
	await process_frame
	_check(mb.active and not mb.catalogue_open(), "market: Build turns build mode on and opens no window")
	var people: Array = pl.places[&"market"].get_children().filter(func(c): return c.get_script() != null and String(c.get_script().resource_path).ends_with("market_character.gd"))
	_check(not people.is_empty() and people.all(func(c): return not c.visible), "market: no NPC shown while building (%d hidden)" % people.size())
	mb.ask_done()
	await process_frame
	var cf = _confirm()
	if cf != null:
		cf.answer("keep")
	for k in 5:
		await process_frame
	_check(not mb.active and people.all(func(c): return not is_instance_valid(c) or (c.visible == bool(seen_before.get(c, true)) and c.process_mode == Node.PROCESS_MODE_INHERIT)),
		"market: after Done every NPC is back as it was, and moving")
	mb.toggle()
	await process_frame
	g.build_inventory.erase("decor_lantern_post")
	mb.open_catalogue()
	await process_frame
	var w = play._window
	_check(w != null and w.tabs.size() > 1 and String(w.tabs[0][1]) == pl.play.tr("Owned"), "market: Place… has Owned first, then the shop's sections")
	var wc = w.find_children("Coins", "", true, false) if w != null else []
	_check(not wc.is_empty() and wc[0].shown() == g.coins, "market: Place… shows the coins in its title row")
	var d = load("res://src/features/market_build/market_grid.gd").piece_data(&"decor_lantern_post")
	var section: int = -1
	var shop: Array = mb.shop_sections()
	for i in shop.size():
		for e in shop[i][2]:
			if String(e.key) == "piece:decor_lantern_post":
				section = i
	w.show_tab(section + 1)
	await process_frame
	var card = null
	for b in w.find_children("*", "Button", true, false):
		if b.text.contains(pl.play.tr(d.display_name)) or (b.get_child_count() > 0 and b.find_children("*", "Label", true, false).any(func(l): return l.text == pl.play.tr(d.display_name))):
			card = b
	_check(card != null, "market: the lantern post's card is in its shop section")
	var coins0: int = g.coins
	if card != null:
		card.pressed.emit()
		await process_frame
		var pop = null
		for n in root.find_children("*", "BuyPopup", true, false):
			pop = n
		if pop == null:
			for n in root.find_children("*", "", true, false):
				if n.get_script() != null and String(n.get_script().resource_path).ends_with("buy_popup.gd"):
					pop = n
		_check(pop != null, "market: a card asks how many")
		if pop != null:
			pop.answer(2)
			for k in 10:
				await process_frame
	_check(int(g.build_inventory.get("decor_lantern_post", 0)) == 2 and g.coins == coins0 - 2 * d.cost and mb.session.cart.is_empty(),
		"market: bought 2 at once into Owned (coins %d → %d, owned %d, cart empty)" % [coins0, g.coins, int(g.build_inventory.get("decor_lantern_post", 0))])
	play.close_window()
	await process_frame
	# set one down with a real click: the hand lets go
	mb._select(d)
	var grid = pl.places[&"market"].world.grid
	var m = pl.places[&"market"]
	var cam = m.get_viewport().get_camera_3d()
	var spot := Vector2i(-1, -1)
	var screen := Vector2.ZERO
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	for y in range(30, 60):
		for x in range(10, 50):
			if spot.x >= 0:
				continue
			var c = grid.center(Vector2i(x, y))
			var sp: Vector2 = cam.unproject_position(Vector3(c.x, 0.0, c.y))
			if grid.place_check(d, Vector2i(x, y), 0, "", -1).why == &"" and grid.owned_cell(Vector2i(x, y)) \
					and Rect2(Vector2(200, 150), vs - Vector2(400, 300)).has_point(sp) and grid.cell_of(m.ground_point(sp)) == Vector2i(x, y):
				spot = Vector2i(x, y)
				screen = sp
	_check(spot.x >= 0, "market: a free spot on the screen")
	mb._mouse = screen
	for k in 3:
		await process_frame
	await mb._try_place(true)
	await process_frame
	_check(mb.selected == d and mb._ghost != null, "market: after setting it down it stays in hand to place more")
	_check(mb._bar.current_shown(), "market: beside Place… the piece in hand and Buy one more")
	var bm_btn = mb._bar.find_child("BuyMore", true, false)
	_check(bm_btn != null and bm_btn.text.ends_with(str(d.cost)), "market: Buy one more shows its price (%s)" % (bm_btn.text if bm_btn != null else "none"))
	var placed: String = ""
	for p in g.market_pieces:
		if String(p.id) == "decor_lantern_post" and Vector2i(int(p.x), int(p.z)) == spot:
			placed = String(p.uid)
	var n3 = m.world.nodes.get(placed)
	var top: Vector2 = cam.unproject_position(n3.global_position + Vector3(0, 1.6, 0)) if n3 != null else Vector2.ZERO
	_check(mb._uid_under(top) == placed, "market: a click on its model (above its footprint) chooses it")
	var beside: Vector2 = cam.unproject_position(n3.global_position + Vector3(0.0, 0.05, 0.0)) + Vector2(160, 0) if n3 != null else Vector2.ZERO
	_check(mb._uid_under(beside) != placed, "market: a click on the empty ground beside it does not")
	# none left: red, with the reason; Buy one more pays at once and it is green again
	g.build_inventory["decor_lantern_post"] = 0
	mb._mouse = cam.unproject_position(n3.global_position) + Vector2(-180, 60)
	for k in 3:
		await process_frame
	_check(mb._reason_box.visible and mb._reason.text == pl.play.tr("None left: Buy one more (bottom left)"),
		"market: none left: red, 'Buy one more' (%s)" % mb._reason.text)
	var c2: int = g.coins
	await mb._buy_one_more()
	for k in 3:
		await process_frame
	_check(g.coins == c2 - d.cost and int(g.build_inventory.get("decor_lantern_post", 0)) == 1 and mb.selected == d,
		"market: Buy one more pays at once, still in hand")
	_check(mb._reason.text != pl.play.tr("None left: Buy one more (bottom left)") or not mb._reason_box.visible, "market: then it is no longer red for want of stock")
	_check(mb._bar.coins_tag() != null and mb._bar.coins_tag().shown() == g.coins, "market: the build bar shows the coins (%d)" % g.coins)
	mb._cancel()
	# the owner, 12 Dec: a level 2 stall moved shows its own level; a green spot with no path yet takes it (the rules
	# lay the path); set down again on its own spot it is still shown
	var vstall = load("res://src/features/market_build/market_grid.gd").piece_data(&"vegetable_stall")
	g.build_inventory["vegetable_stall"] = 1
	var vspot := Vector2i(-1, -1)
	for y in range(28, 64):
		for x in range(6, 56):
			if vspot.x < 0 and grid.place_check(vstall, Vector2i(x, y), 0, "", -1).why == &"" and grid.owned_cell(Vector2i(x, y)):
				vspot = Vector2i(x, y)
	var rv = await play.ask(&"place_piece", {"id": "vegetable_stall", "x": vspot.x, "z": vspot.y, "turn": 0, "owned_only": true, "q": -1, "confirmed": true})
	_check(rv.accepted, "market: a vegetable stall set down")
	var vuid: String = String(rv.data.uid) if rv.accepted else ""
	mb._after_change()
	pl.places[&"market"].set_building_level(StringName(vuid), 2)
	await process_frame
	mb._choose(vuid)
	mb._on_action("move")
	_check(mb._ghost != null and mb._ghost.scene_file_path == vstall.models[1], "market: moving the level 2 stall shows level 2 (%s)" % (mb._ghost.scene_file_path if mb._ghost != null else "none"))
	var np := Vector2i(-1, -1)
	for y in range(20, 70):
		for x in range(0, 60):
			var c := Vector2i(x, y)
			if np.x < 0 and grid.owned_cell(c) and grid.place_check(vstall, c, 0, vuid, -1).why == &"no_path" \
					and not grid.route_to_road(vstall, c, 0, 24, vuid, -1).is_empty():
				np = c
	_check(np.x >= 0, "market: a spot with no path yet (green: a path will be laid)")
	mb._cell = np
	mb.turn = 0
	mb._q = -1
	await mb._drop()
	var vat := Vector2i(-1, -1)
	for p in g.market_pieces:
		if String(p.uid) == vuid:
			vat = Vector2i(int(p.x), int(p.z))
	_check(vat == np and mb.moving == "", "market: the click there set it down (at %s)" % str(vat))
	await process_frame
	mb._choose(vuid)
	mb._on_action("move")
	mb._cell = np
	await mb._drop()
	await process_frame
	var vn = m.world.nodes.get(vuid)
	_check(vn != null and is_instance_valid(vn) and vn.is_visible_in_tree(), "market: set down on its own spot, it is still shown")
	_check(vn != null and is_instance_valid(vn) and vn.scene_file_path == vstall.models[1], "market: and still level 2")
	# the owner, 12 Dec: Sell at once after "Sell it?"
	var sell_uid: String = ""
	for p in g.market_pieces:
		if String(p.id) == "decor_lantern_post" and String(p.uid) != placed and sell_uid.is_empty():
			sell_uid = String(p.uid)
	var c3: int = g.coins
	mb._choose(sell_uid)
	mb._on_action("sell")
	await process_frame
	var mc = _confirm()
	_check(mc != null and g.coins == c3, "market: Sell asks first, nothing paid yet")
	if mc != null:
		mc.answer("sell")
		for k in 5:
			await process_frame
	var still: bool = false
	for p in g.market_pieces:
		still = still or String(p.uid) == sell_uid
	_check(not still and g.coins == c3 + int(floor(d.cost * 0.5)) and not m.world.nodes.has(sell_uid),
		"market: sold at once (coins %d → %d), gone from the market" % [c3, g.coins])
	# the owner, 12 Dec: a piece moved where it can't stand goes back to its last place (it was left hidden)
	var hall: String = ""
	for p in g.market_pieces:
		if String(p.id) == "town_hall":
			hall = String(p.uid)
	var was_at := Vector2i(-1, -1)
	for p in g.market_pieces:
		if String(p.uid) == placed:
			was_at = Vector2i(int(p.x), int(p.z))
	mb._choose(placed)
	mb._on_action("move")
	mb._mouse = cam.unproject_position(m.world.nodes.get(hall).global_position)
	for k in 3:
		await process_frame
	mb._click()
	for k in 5:
		await process_frame
	var back = m.world.nodes.get(placed)
	var now_at := Vector2i(-2, -2)
	for p in g.market_pieces:
		if String(p.uid) == placed:
			now_at = Vector2i(int(p.x), int(p.z))
	_check(now_at == was_at and mb.moving == placed and mb._ghost != null and back != null and is_instance_valid(back),
		"market: onto the town hall is not allowed; the lantern stays in hand, its place unchanged")
	mb._cancel()
	_check(back.is_visible_in_tree(), "market: Esc then shows it at its place")
	await mb.finish(true, false)


func _house() -> void:
	var play = pl.play
	var g = pl.game
	play.open_farmhouse(pl.places[&"farm"])
	await create_timer(1.0).timeout
	var h = play._interior
	_check(not h.building and h._view_bar.visible, "house: the room first, with Build and Lights (polish-04 #24)")
	h.start_build()
	_check(h.building and h._room_panel.visible, "house: Build opens the interior build mode with the Rooms panel")
	var looks_before: String = load("res://src/features/farm/house_rules.gd").room_look(g, "living", "floor")
	await h._set_look("living", "floor", "wood_honey")
	_check(load("res://src/features/farm/house_rules.gd").room_look(g, "living", "floor") == "wood_honey" and looks_before != "wood_honey",
		"house: the living room's floor changed to honey boards")
	h = play._interior
	var coins0: int = g.coins
	var rt = await play.ask(&"pay_build_cart", {"items": [{"key": "furniture:tea_set", "qty": 1}], "confirmed": true})
	_check(rt.accepted and g.coins == coins0 - 60, "house: the tea set paid at once into the box")
	h._take("tea_set", "")
	h._mouse = h._camera.unproject_position(h._root.global_position + Vector3(-1.0, 0, -3.0))
	h._follow()
	_check(String(h._held.get("why", "x")) == "", "house: the tea set fits (%s)" % String(h._held.get("why", "")))
	await h._set_down()
	_check(not h._held.is_empty() and String(h._held.piece) == "tea_set", "house: the next tea set stays in hand")
	h._drop()
	await process_frame
	var tid: String = ""
	for it in load("res://src/features/farm/house_rules.gd").items(g):
		if String(it.piece) == "tea_set":
			tid = String(it.id)
	var tn = h._pieces.get(tid)
	if tn != null:
		var aabb_top: Vector3 = tn.global_position + Vector3(0, 0.12, 0)
		h._mouse = h._camera.unproject_position(aabb_top)
		_check(h._piece_under() == tid, "house: a click on the tea set's model chooses it")
		h._mouse = h._camera.unproject_position(tn.global_position) + Vector2(0, -260)
		_check(h._piece_under() != tid, "house: a click well away from it does not")
		h._take("tea_set", tid)
		h._mouse = Vector2(5, 5)  # (the screen's corner: off the floor)
		h._click_held()
		await process_frame
		var back_n = h._pieces.get(tid)
		_check(not h._held.is_empty() and String(h._held.id) == tid, "house: off the floor is not allowed; the tea set stays in hand")
		h._drop()
		await process_frame
		back_n = h._pieces.get(tid)
		_check(back_n != null and is_instance_valid(back_n) and back_n.is_visible_in_tree(), "house: Esc shows it at its place")
		var c4: int = g.coins
		h._chosen = tid
		h._on_action("sell")
		await process_frame
		var hc = _confirm()
		_check(hc != null and g.coins == c4, "house: Sell asks first")
		if hc != null:
			hc.answer("sell")
			for k in 5:
				await process_frame
		var left_t: bool = false
		for it in load("res://src/features/farm/house_rules.gd").items(g):
			left_t = left_t or String(it.id) == tid
		_check(not left_t and g.coins == c4 + 30, "house: the tea set sold at once for half (%d → %d)" % [c4, g.coins])
	else:
		_check(false, "house: the tea set's node")
	await h.finish(true, false)
	var n: int = 0
	for it in load("res://src/features/farm/house_rules.gd").items(g):
		n += 1 if String(it.piece) == "tea_set" else 0
	_check(g.coins == coins0 - 60 + 30, "house: Done paid nothing more (coins %d → %d)" % [coins0, g.coins])
	_check(not h.building and is_instance_valid(h) and h._view_bar.visible, "house: Done goes back to the room, still inside")
	step = 8
