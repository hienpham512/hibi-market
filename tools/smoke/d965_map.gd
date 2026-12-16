extends SceneTree
## D965: chapter 2 at the farm: the coach's pointer on the Map, then (the map open) on the market's pin.
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://coach_probe/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/d965_%s.png" % name)
	var c = pl.play.get_node_or_null("Coach")
	var ptr = c._pointer if c != null else null
	print("SHOT ", name, " pointer on: ", ptr.target.name if ptr != null and is_instance_valid(ptr) and ptr.target != null else "none")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 20 and pl.title != null:
		pl._starter_game()
		pl._start()
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and String(s.resource_path).ends_with("story_scene.gd") and not n.has_meta(&"skipped"):
			n.set_meta(&"skipped", true)
			n.finished.emit()
			n.queue_free()
	var g = pl.game
	if frame == 60:
		if not g.guides_seen.has("camera_lesson"):
			g.guides_seen.append("camera_lesson")
		for goal in pl.play.goals:
			if goal.chapter == 1 and not g.goals_done.has(String(goal.id)):
				g.goals_done.append(String(goal.id))
		g.chapter = 2
		g.story_seen.append(2)
		pl.play._show_goals()
		pl.switch_to(&"farm")
	if frame == 260:
		_shot("map_button")
		pl.open_world_map()
	if frame == 330:
		_shot("market_pin")
		return true
	return false
