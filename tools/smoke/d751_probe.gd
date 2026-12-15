extends SceneTree
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	var g = pl.game if frame > 40 else null
	var MR = load("res://src/features/economy/market_rules.gd")
	if frame == 120:
		pl.switch_to(&"farm")
		for id in MR.ANIMALS.keys():
			if g.farm_built.has(id):
				var feed: String = String(MR.ANIMALS[id].feed)
				var ws: String = ""
				for rc in g.recipes.values():
					if String(rc.output) == feed:
						ws = String(rc.workshop)
				print("PEN ", id, " feed ", feed, " x", g.count(StringName(feed)), " made at ", ws, " hungry ", pl.play._pen_has(id, "hungry"))
		var keeper: String = ""
		for w in g.staff:
			if String(g.staff[w].get("job", "")) == "animals":
				keeper = String(w)
		if keeper.is_empty():
			for w in g.staff:
				var d = g.staff_type(String(w))
				if d != null and d.role == 1 and d.fixed_job.is_empty():
					g.staff[w]["job"] = "animals"
					keeper = String(w)
					break
		print("KEEPER ", keeper)
		var mats: Array = []
		for st in g.stock:
			for k in g.stock[st]:
				if MR.is_building_material(g, String(k)):
					mats.append("%s:%s" % [st, k])
		print("MATERIALS ON SHELVES ", mats, " rope stored ", g.count(&"rope"))
		print("FEED MILL before ", g.crafting.get("feed_mill"), " queue ", g.queues.get("feed_mill", []).size())
	if frame == 3600:
		print("FEED MILL after ", g.crafting.get("feed_mill"), " queue ", g.queues.get("feed_mill", []).size())
		for id in MR.ANIMALS.keys():
			if g.farm_built.has(id):
				print("PEN ", id, " feed x", g.count(StringName(String(MR.ANIMALS[id].feed))), " hungry ", pl.play._pen_has(id, "hungry"))
		return true
	return false
