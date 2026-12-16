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
	if frame > 200 and frame < 420 and frame % 10 == 0 and pl.play._window != null and is_instance_valid(pl.play._window):
		var w0 = pl.play._window
		print("T%d tab %d hl '%s' blinks %d scroll %d" % [frame, w0.tab, w0.highlight, w0.find_children("Blink", "", true, false).size(), w0._scroll.scroll_vertical])
	if frame == 200:
		pl.play._go_store(1, "Sakura")
	if frame == 420:
		var w = pl.play._window
		var blinks = w.find_children("Blink", "", true, false)
		print("DBG highlight '", w.highlight, "'  blinks: ", blinks.size(), "  in grid: ", blinks.filter(func(x): return w._grid.is_ancestor_of(x)).size(), "  max scroll: ", w._scroll.get_v_scroll_bar().max_value, "  page: ", w._scroll.get_v_scroll_bar().page)
		for c in w._grid.get_children():
			for l in c.find_children("*", "Label", true, false):
				if "akura" in l.text:
					print("DBG card '", l.text, "' y ", c.position.y, " blink ", c.get_node_or_null("Blink") != null)
		root.get_texture().get_image().save_png("res://docs/screenshots/d972_farm_trees.png")
		print("SHOT scroll: ", pl.play._window._scroll.scroll_vertical, " shown: ", pl.play._window._highlight_shown, " build mode: ", pl.play.build.active, "  window: ", pl.play._window.title if pl.play._window else "none", "  tab: ", pl.play._window.tab if pl.play._window else -1)
		return true
	return false
