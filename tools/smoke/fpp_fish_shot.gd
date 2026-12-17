extends SceneTree
## D694: first-person fishing (docs/screenshots/fpp_wait.png, fpp_catch.png), on a COPY of the owner's save.
var frame: int = 0
var pl
var cast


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
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.finished.emit()
				n.queue_free()
	if frame == 120:
		pl.switch_to(&"farm")
	if frame == 260:
		var farm = pl.places[&"farm"]
		var parts: Dictionary = load("res://src/features/economy/market_rules.gd").farm_water_plots(farm.terrain)
		var part: String = String(parts.keys()[0])
		var shore: Vector3 = pl.play._part_shore(farm, part)
		var c2: Vector2 = parts[part].centre
		var out := Vector3(c2.x - shore.x, 0, c2.y - shore.z)
		cast = load("res://src/features/waters/fishing_cast.gd").new()
		cast.stand = Vector3(shore.x, farm.terrain.height(shore.x, shore.z), shore.z)
		cast.into = cast.stand + out.normalized() * minf(out.length(), 4.0)
		cast.shadow_size = "large"
		farm.add_child(cast)
		print("FPP cast at ", shore)
	if frame == 420:
		root.get_texture().get_image().save_png("res://docs/screenshots/fpp_wait.png")
		cast._bite()
		cast._strike()
		cast.show_catch(load("res://src/ui/icons/icons.gd").best("maguro"))
	if frame == 470:
		root.get_texture().get_image().save_png("res://docs/screenshots/fpp_catch.png")
		return true
	return false
