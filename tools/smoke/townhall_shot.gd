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
	if frame == 100:
		pl.switch_to(&"market")
	if frame == 250:
		var m = pl.places[&"market"]
		var th = null
		for n in m.find_children("NameBanner", "", true, false):
			if String(n.get("_title")) == "Town hall":
				th = n
		if th != null:
			m.camera.target_position = th.global_position
			m.camera.target_zoom = 0.12
		print("TOWNHALL sign ", th != null)
		pl.play.hud.visible = false
	if frame == 380:
		root.get_texture().get_image().save_png("res://docs/screenshots/d728_townhall.png")
		return true
	return false
