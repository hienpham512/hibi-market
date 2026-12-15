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
	if frame == 60:
		for t in pl.game.day_orders.get("tasks", []):
			if String(t.kind) in ["build_town", "sell_item"]:
				print("BEFORE ", t.item)
	if frame == 300:
		for t in pl.game.day_orders.get("tasks", []):
			if String(t.kind) in ["build_town", "sell_item"]:
				print("AFTER ", t.item, " -> ", pl.play.day_task_text(t))
		return true
	return false
