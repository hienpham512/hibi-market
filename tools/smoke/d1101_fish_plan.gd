extends SceneTree
## D1101: a fishing challenge's plan and buttons in order (Tetsu, the water, the market and the farm), owner's save.
## save (its day's challenges).
var frame: int = 0
var pl


func _initialize() -> void:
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
			tasks[at]["kind"] = "new_fish"
			tasks[at]["target"] = 1
		print("TASK ", tasks[at].kind if not tasks.is_empty() else "none")
		pl.play.open_day_task_guide(at)
	if frame == 300:
		root.get_texture().get_image().save_png("res://docs/screenshots/d1101_fish_plan.png")
		print("SHOT done")
		return true
	return false
