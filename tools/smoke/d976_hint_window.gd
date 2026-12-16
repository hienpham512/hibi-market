extends SceneTree
## D976: from chapter 3, ? opens the task's window only (no pointer); a challenge's too. On a COPY of the owner's save.
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _report(what: String) -> void:
	var coach = pl.play.get_node_or_null("Coach")
	var ptr = coach._pointer if coach != null else null
	print("SHOT %s  chapter %d  window: %s  pointer: %s  world arrow: %s" % [what, pl.game.chapter,
		pl.play._window.title if pl.play._window != null and is_instance_valid(pl.play._window) else "none",
		"yes" if ptr != null and is_instance_valid(ptr) else "none", coach._world_at != null])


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
		pl.play.show_chapter_hint()
	if frame == 300:
		_report("chapter ?")
		pl.play.close_window()
		pl.play._hint_task(0)
	if frame == 400:
		_report("challenge ?")
		return true
	return false
