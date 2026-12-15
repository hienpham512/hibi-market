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
	if frame > 60:
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
				n.queue_free()
	if frame == 150:
		var tasks: Array = pl.game.day_orders.get("tasks", [])
		var at := 0
		for i in tasks.size():
			if String(tasks[i].kind) == "upgrade_town" or String(tasks[i].kind) == "build_town":
				at = i
				break
		print("TASK ", tasks[at] if not tasks.is_empty() else "none")
		pl.play.open_day_task_guide(at)
	if frame == 230:
		root.get_texture().get_image().save_png("res://docs/screenshots/d743_guide.png")
		return true
	return false
