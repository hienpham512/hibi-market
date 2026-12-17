extends SceneTree
## D980: the build bar's Place and Done, green. On a COPY of the owner's save: the market's build mode.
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
		pl.play.builder.toggle()
	if frame == 300:
		root.get_texture().get_image().save_png("res://docs/screenshots/d980_market_bar.png")
		pl.play.builder.toggle()
		pl.switch_to(&"farm")
	if frame == 600:
		pl.play.build.start()
	if frame == 700:
		root.get_texture().get_image().save_png("res://docs/screenshots/d980_farm_bar.png")
		print("SHOT done")
		return true
	return false
