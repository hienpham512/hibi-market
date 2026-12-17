extends SceneTree
## D986: the "fill orders" goal's guide: the order keeper's step and "Hire an order keeper" (opening Staff's Farm
## helpers). On a COPY of the owner's save (chapter 12: Fill 6 orders).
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
	if frame == 190:
		for g in pl.play.goals:  # (the copy is past it: its Fill orders goal open again, in the copy)
			if g.chapter == pl.game.chapter and String(g.kind) == "order":
				pl.game.goals_done.erase(String(g.id))
	if frame == 200:
		var at: int = 0
		var k: int = 0
		for g in pl.play.goals:
			if g.chapter == pl.game.chapter and not pl.game.goals_done.has(String(g.id)):
				if String(g.kind) == "order":
					at = k
				k += 1
		print("CHAPTER ", pl.game.chapter, " open ", k, " order at ", at)
		pl.play.open_goal_guide(at)
	if frame == 230:
		print("WINDOW ", pl.play._window)
	if frame == 260:
		pl.play._window._scroll.scroll_vertical = 10000
	if frame == 300:
		root.get_texture().get_image().save_png("res://docs/screenshots/d986_guide.png")
		var hire = null
		for b in pl.play._window.find_children("*", "Button", true, false):
			if String(b.text).contains("Hire an order keeper") or b.find_children("*", "Label", true, false).any(func(l): return String(l.text).contains("Hire an order keeper")):
				hire = b
		print("HIRE button: ", hire != null)
		if hire != null:
			hire.pressed.emit()
	if frame == 380:
		print("SHOT window: ", pl.play._window.title if pl.play._window else "none", "  tab ", pl.play._window.tab if pl.play._window else -1)
		return true
	return false
