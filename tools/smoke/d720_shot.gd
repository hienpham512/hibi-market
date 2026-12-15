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
		var jobs: Array[String] = ["", "take_orders"]
		for who in pl.game.staff:
			var j: String = String(pl.game.staff[who].get("job", ""))
			if j.begins_with("store:") and not jobs.has(j):
				jobs.append(j)
		var p = load("res://src/ui/game/card_picker.gd").new()
		p.title_text = "Job"
		p.options = pl.play._job_cards(jobs)
		p.current = 0
		p.on_pick = func(_i: int) -> void: pass
		root.add_child(p)
	if frame == 220:
		root.get_texture().get_image().save_png("res://docs/screenshots/d720_jobs.png")
		return true
	return false
