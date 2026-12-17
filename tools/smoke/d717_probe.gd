extends SceneTree
## D717/D718: Settings → Back (docs/screenshots/d717_menu_back.png); a level-3 Tetsu with a full bag walks round.
var frame: int = 0
var pl
var menu
var part: String = ""


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _is(n: Node, file: String) -> bool:
	return n.get_script() != null and String(n.get_script().resource_path).ends_with(file)


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame > 60:
		for n in root.find_children("*", "", true, false):
			if _is(n, "story_scene.gd") or _is(n, "day_over_card.gd"):
				n.queue_free()
	var play = pl.play if frame > 40 else null
	match frame:
		100:
			menu = load("res://src/ui/title/title_overlay.gd").new()
			menu.in_game = true
			root.add_child(menu)
		120:
			menu._show_settings(true)
		160:
			menu._show_settings(false)
		200:
			root.get_texture().get_image().save_png("res://docs/screenshots/d717_menu_back.png")
			menu.queue_free()
			pl.switch_to(&"market")
		400:
			var g = pl.game
			print("TETSU parts ", g.tetsu.keys())
			if g.tetsu.is_empty():
				return true
			part = String(g.tetsu.keys()[0])
			var t: Dictionary = g.tetsu[part]
			t["level"] = 3
			t["until"] = g.now() + 99999
			var fish: Array = []
			for it in g.items.values():
				if it.kind == 4 and it.catch_kind == &"fish" and play._tetsu_places(pl.places[&"market"], [String(it.id)]).size() > 0:
					fish.append(String(it.id))
			print("FISH that places take ", fish.slice(0, 5), " places ", play._tetsu_places(pl.places[&"market"], fish).map(func(s): return String(s.id)))
			t["basket"] = {fish[0]: 6, fish[min(1, fish.size() - 1)]: 6} if not fish.is_empty() else {"ugui": 12}
			g.tetsu[part] = t
			var e: Dictionary = play._tetsu.get(part, {})
			print("E busy ", e.get("busy"), " state ", e.get("state"))
			e.next_round = 0
		1300:
			var t2: Dictionary = pl.game.tetsu[part]
			print("AFTER basket ", t2.basket, " busy ", play._tetsu[part].busy)
			return true
	return false
