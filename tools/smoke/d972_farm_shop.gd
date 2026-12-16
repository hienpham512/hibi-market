extends SceneTree
## D972: a farm task's store button in build mode: the Trees tab with the sakura's card, on a COPY of the owner's save.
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
		pl.play._go_store(1, "Sakura")
	if frame == 420:
		root.get_texture().get_image().save_png("res://docs/screenshots/d972_farm_trees.png")
		print("SHOT build mode: ", pl.play.build.active, "  window: ", pl.play._window.title if pl.play._window else "none", "  tab: ", pl.play._window.tab if pl.play._window else -1)
		return true
	return false
