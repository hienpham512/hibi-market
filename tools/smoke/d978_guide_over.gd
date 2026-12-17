extends SceneTree
## D978: a first-time card over the window it came with (the pharmacy's), the window kept behind a darker shade; and
## from chapter 3 no coach tip. On a COPY of the owner's save.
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
		pl.game.guides_seen.erase("pharmacy")
		pl.game.tutorial_active = false
		pl.play.open_pharmacy()
	if frame == 300:
		root.get_texture().get_image().save_png("res://docs/screenshots/d978_guide_over.png")
		var coach = pl.play.get_node_or_null("Coach")
		print("SHOT window: ", pl.play._window.title if pl.play._window != null and is_instance_valid(pl.play._window) else "none",
			"  visible: ", pl.play._window.visible if pl.play._window != null and is_instance_valid(pl.play._window) else false,
			"  coach bubble: ", coach._bubble.visible)
		return true
	return false
