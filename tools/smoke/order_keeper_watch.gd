extends SceneTree
## D429: what the order keeper does on a COPY of the owner's save (user://perf_saves/): orders, needs, work log.
var frame: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _report(pl) -> void:
	var MarketRules = load("res://src/features/economy/market_rules.gd")
	var OrderRules = load("res://src/features/orders/order_rules.gd")
	var g = pl.play.game
	for o in g.taken:
		print("WATCH order ", o.get("who"), " ", o.get("items"), " ready=", OrderRules.ready_to_deliver(g, o))
	print("WATCH needs ", MarketRules.keeper_needs(g), " queue=", MarketRules.keeper_queue(g).size())
	for who in g.staff:
		if String(g.staff[who].job) in ["orders", "errands"]:
			print("WATCH keeper ", who, " busy=", pl.play._helper_busy.has(String(who)), " log=", MarketRules.work_log(g, String(who)).slice(-12))
	for ws in g.crafting:
		print("WATCH crafting ", ws, " ", g.crafting[ws].get("recipe", ""), " queued=", MarketRules.queued(g, String(ws)).size())


func _process(_delta: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 90:
		_report(pl)
		Engine.time_scale = 4.0
	if frame == 90 + 60 * 30:
		Engine.time_scale = 1.0
		print("WATCH ---- after 2 min")
		_report(pl)
		return true
	return false
