extends SceneTree
## D537: the Developer settings' weather and time (debug build): presses "Heavy rain" and "21:00" in the in-game
## menu's Settings (a COPY of the owner's save in user://perf_saves/): docs/screenshots/dev_settings.png, dev_rain_night.png.
var frame: int = 0
var pl
var menu


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _press(text: String) -> void:
	for b in menu.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			b.pressed.emit()
			return
	print("DEV no button ", text)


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
	if frame == 60:
		pl.switch_to(&"market")
	if frame == 200:
		pl._open_menu()
		menu = pl._menu
	if frame == 220:
		_press("Settings")
	if frame == 240:
		_press("Heavy rain")
		_press("21:00")
		print("DEV hour ", root.get_node("GameClock").hour(), " weather ", load("res://src/world/weather/weather.gd").draw(0))
	if frame == 260:
		root.get_texture().get_image().save_png("res://docs/screenshots/dev_settings.png")
		menu.queue_free()
	if frame == 400:
		root.get_texture().get_image().save_png("res://docs/screenshots/dev_rain_night.png")
	return frame >= 410
