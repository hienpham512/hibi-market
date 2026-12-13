extends SceneTree
## D419: the order keeper makes and delivers a taken order. On a COPY of the owner's save (user://perf_saves/): an
## order for goods made at a factory (mochi) and a crop (daikon) put in the taken list; the farm's helper on "orders";
## 180 s; was it delivered?

var frame: int = 0
var t: float = 0.0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(delta: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	var g = pl.game
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 200:
		var keeper: String = ""
		for who in g.staff:
			if String(g.staff[who].job) in ["errands", "orders"]:
				keeper = String(who)
		print("ORDERKEEP keeper ", keeper, "  mochi ", g.count(&"mochi"), " daikon ", g.count(&"daikon"), " rice ", g.count(&"rice"))
		g.taken.append({"id": "probe1", "who": "c01_hana", "items": {"mochi": g.count(&"mochi") + 4, "daikon": g.count(&"daikon") + 6},
			"coins": 200, "fox": 0, "xp": 5, "ends": g.now() + 7200, "started": g.now()})
	if frame > 200:
		t += delta
		var still: bool = g.taken.any(func(o) -> bool: return String(o.id) == "probe1")
		if not still or t > 180.0:
			print("ORDERKEEP after %d s: %s  mochi %d daikon %d" % [int(t), "delivered" if not still else "still open", g.count(&"mochi"), g.count(&"daikon")])
			print("ORDERKEEP ", "PASS" if not still else "FAIL", " the order keeper made and delivered it")
			return true
	return false
