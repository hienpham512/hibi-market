extends SceneTree
## D983: the order keeper's rush limit used up: the bell's note and the pop-up card (its button opens his card). On a
## COPY of the owner's save.
var frame: int = 0
var pl
var who: String = ""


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
		for id in pl.game.staff:
			if String(pl.game.staff[id].get("job", "")) == "orders":
				who = String(id)
		if who.is_empty() and not pl.game.staff.is_empty():  # (none hired: one of them made the order keeper, in the copy)
			who = String(pl.game.staff.keys()[0])
			pl.game.staff[who]["job"] = "orders"
		print("KEEPER ", who)
		if who.is_empty():
			return true
		pl.play._rush_cap_reached(who, &"rush_cap")
		pl.play._rush_cap_reached(who, &"rush_cap")  # (a second time at once: not told again)
	if frame == 300:
		root.get_texture().get_image().save_png("res://docs/screenshots/d983_card.png")
		print("NOTES ", pl.play.notes.list.filter(func(x): return String(x.type) == "keeper_rush").size() if "list" in pl.play.notes else "?")
		for c in root.find_children("*", "", true, false):
			if c.get_script() != null and String(c.get_script().resource_path).ends_with("need_card.gd"):
				c.on_go.call()
				c.queue_free()
	if frame == 380:
		root.get_texture().get_image().save_png("res://docs/screenshots/d983_open.png")
		print("SHOT window: ", pl.play._window.title if pl.play._window != null and is_instance_valid(pl.play._window) else "none")
		return true
	return false
