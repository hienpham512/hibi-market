extends SceneTree
## D692: the settings window, each section (docs/screenshots/settings_<n>.png).
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded or pl.title == null:
		frame = 0
		return false
	if frame == 20:
		pl.title._show_settings(true)
	for k in 5:
		if frame == 40 + k * 20:
			pl.title._tab_buttons[k].pressed.emit()
		if frame == 50 + k * 20:
			root.get_texture().get_image().save_png("res://docs/screenshots/settings_%d.png" % k)
	return frame > 160
