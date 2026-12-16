extends SceneTree
## D989: a fishing challenge's details: how to fish, step by step. On a COPY of the owner's
## save (its day's challenges).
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
		var tasks: Array = pl.game.day_orders.get("tasks", [])
		var at: int = 0
		for i in tasks.size():
			if String(tasks[i].kind).begins_with("catch"):
				at = i
				break
		if not String(tasks[at].kind).begins_with("catch"):  # (none today: the first made one, in the copy)
			tasks[at]["kind"] = "catch_rare"
			tasks[at]["target"] = 1
		print("TASK ", tasks[at].kind if not tasks.is_empty() else "none")
		pl.play.open_day_task_guide(at)
	if frame == 300:
		root.get_texture().get_image().save_png("res://docs/screenshots/d989_fish_steps.png")
		print("SHOT done")
		return true
	return false
