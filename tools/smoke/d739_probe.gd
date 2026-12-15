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
	if frame == 100:
		pl.switch_to(&"market")
	if frame == 250:
		var m = pl.places[&"market"]
		for part in pl.game.tetsu:
			var t: Dictionary = pl.game.tetsu[part]
			var fish_places: Dictionary = {}
			for f in (t.get("basket", {}) as Dictionary):
				var it = pl.game.items.get(StringName(String(f)))
				fish_places[String(f)] = [String(it.store) if it != null else "?", pl.play._tetsu_places(m, [String(f)]).map(func(s): return String(s.id))]
			var e: Dictionary = pl.play._tetsu.get(part, {})
			print("TETSU ", part, " lvl ", t.get("level"), " hired ", load("res://src/features/market/town_services.gd").tetsu_hired(pl.game, t), " bag ", t.get("basket"), " busy ", e.get("busy"), " next_round ", int(e.get("next_round", 0)) - pl.game.now())
			print("   takes: ", fish_places, " delivers ", pl.play._tetsu_delivers(m, String(part)))
		return true
	return false
