extends SceneTree
## D812 on a COPY of the owner's save: Tama's store Land section (the farm's map), the farm's Waters (only the stream),
## the farm's fence before and after a meadow is bought, and the mountain's fences after an area opens.
## docs/screenshots/d812_*.png (local only).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/d812_%s.png" % name)
	print("SHOT ", name)


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	var play = pl.play
	var g = pl.game
	if frame == 60:
		play._overlay_busy = false
		pl.switch_to(&"farm")
	if frame == 260:
		play.open_farm_store(8)
	if frame == 330:
		_shot("store_land")
		play.close_window()
		play.open_waters()
	if frame == 400:
		_shot("waters")
		play.close_window()
		var farm = pl.places[&"farm"]
		farm.camera.target_position = Vector3(14, 0, -2)
		farm.camera.target_zoom = 0.9
		farm.camera.snap()
	if frame == 440:
		_shot("fence_before")
		g.farm_areas.append("east_meadow")
		pl.places[&"farm"].refresh_boundary()
	if frame == 480:
		_shot("fence_after")
		pl.switch_to(&"mountain")
	if frame == 680:
		var open: Array = g.mountain.get("open", [4])
		var MC = load("res://src/features/mountain/mountain_clear_rules.gd")
		for n in MC.neighbours(4):
			if not open.has(n):
				open.append(n)
				break
		g.mountain["open"] = open
		play._mountain_view()
		var p = pl.places[&"mountain"]
		p.camera.target_position = Vector3(0, 0, 0)
		p.camera.target_zoom = 1.0
		p.camera.snap()
	if frame == 740:
		_shot("mountain_fences")
		return true
	return false
