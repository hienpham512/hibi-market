extends SceneTree
## D1102: the day's gathering challenge, its tip and button for a gathering helper (owner's save, unchanged).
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
		var tasks: Array = pl.play.game.day_orders.get("tasks", [])
		var at: int = -1
		for i in tasks.size():
			if String(tasks[i].kind) == "gather":
				at = i
		print("GATHER TASK at ", at)
		if at < 0:
			return true
		pl.play.open_day_task_guide(at)
	if frame == 300:
		root.get_texture().get_image().save_png("res://docs/screenshots/d1102_gather_tip.png")
		return true
	return false
