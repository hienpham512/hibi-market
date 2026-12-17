extends SceneTree
## D973: a bought thing flying from its card into Owned (the market's Place…, Shops), on a COPY of the owner's save.
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	if frame == 200:
		pl.play._open_build_shop(3)
	if frame == 400:
		var w = pl.play._window
		var card = null
		for b in w.find_children("*", "Button", true, false):
			for l in b.find_children("*", "Label", true, false):
				if l.text == "Vegetable stall":
					card = b
		print("CARD ", card)
		if card != null:
			load("res://src/ui/game/build_shop.gd").fly_to_owned(w, card.get_global_rect(), "town_vegetable_store")
	if frame == 418:
		root.get_texture().get_image().save_png("res://docs/screenshots/d973_flying.png")
	if frame == 445:
		root.get_texture().get_image().save_png("res://docs/screenshots/d973_landed.png")
		print("SHOT done")
		return true
	return false
