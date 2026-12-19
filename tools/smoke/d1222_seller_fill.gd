extends SceneTree
## D1222 (run with -- --no-save): the owner's sweets stall (p92): staff, empty places, imo yōkan in the storehouse:
## does the seller put it on the list?
var frame: int = 0
var pl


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
	var g = pl.play.game
	if frame == 300:
		var k := "p92"
		print("SETUP ", g.setups.get(k), " fixed ", g.seller_fixed.has(k), " sellers ", g.sellers_at(k), " open ", g.market_open_at)
		print("imo ", g.count(&"imo_yokan"), " held ", load("res://src/features/economy/market_rules.gd").held_for_orders(g, "imo_yokan"))
		var mk = pl.play.places.places.get(&"market")
		for s in mk.layout.buildings:
			if String(s.id) == k:
				print("slot in_menu ", s.in_menu, " level ", s.level, " room ", load("res://src/features/economy/market_rules.gd").room(g, k, s.level))
		var r = load("res://src/features/backend/backend_request.gd") if false else null
	if frame == 320:
		pl.play._helpers_restock()
	if frame == 500:
		print("AFTER ", pl.play.game.setups.get("p92"), " stock ", pl.play.game.stock.get("p92"))
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/talk_small.png")
		pl.play.game.setups["p92"] = {"order": ["purin"], "qty": {"purin": 3}}
		var mk = pl.play.places.places.get(&"market")
		for s2 in mk.layout.buildings:
			if String(s2.id) == "p92":
				pl.play.open_store(mk, s2, 0)
	if frame == 580:
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/setup_kept.png")
		quit()
	return false
