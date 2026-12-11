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


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print("PROBE ", "ok   " if ok else "FAIL ", what)


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl):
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
	bm.session.add_to_cart(String(bench.key), String(bench.name), String(bench.icon), int(bench.price), 2)
	_check(g.coins == coins0, "farm: adding to the cart pays nothing yet")
	bm.start_placing(bench)
	for k in 2:
		bm.held.node.position = Vector3(6.0 + 3.0 * k, 0.12, 8.0)
		bm._valid = true
		bm._put_down(p)
	_check(not bm.held.is_empty(), "farm: the next one stays in hand")
	_check(bm.session.left(String(bench.key), owned0) == 0, "farm: none left after two (the cart's two)")
	bm._cancel_hand()
	await bm.finish(true, true)
	_check(g.coins == coins0 - 2 * int(bench.price), "farm: Done paid exactly the cart (%d → %d)" % [coins0, g.coins])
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
	_check(g.coins == c1, "farm: selling waits for Done")
	await bm.finish(true, false)
	_check(g.coins == c1 + int(bench.price) / 2, "farm: sold for half on Done (%d → %d)" % [c1, g.coins])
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
	step = 2


func _market() -> void:
	var play = pl.play
	var g = pl.game
	var mb = play.builder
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
	step = 5


func _house() -> void:
	var play = pl.play
	var g = pl.game
	play.open_farmhouse(pl.places[&"farm"])
	await create_timer(1.0).timeout
	var h = play._interior
	var coins0: int = g.coins
	h.session.add_to_cart("furniture:tea_set", "Tea set", "home", 60, 1)
	h._take("tea_set", "")
	h._mouse = h._camera.unproject_position(h._root.global_position + Vector3(-1.0, 0, -3.0))
	h._follow()
	_check(String(h._held.get("why", "x")) == "", "house: the tea set fits (%s)" % String(h._held.get("why", "")))
	await h._set_down()
	_check(h._carts.size() == 1, "house: set down from the cart")
	await h.finish(true, true)
	var n: int = 0
	for it in load("res://src/features/farm/house_rules.gd").items(g):
		n += 1 if String(it.piece) == "tea_set" else 0
	_check(n >= 1 and g.coins == coins0 - 60, "house: Done paid and placed it (coins %d → %d)" % [coins0, g.coins])
	step = 8
