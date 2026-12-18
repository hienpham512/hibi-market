extends SceneTree
## D1163: the temple window's Protection tab (every shrine and the temple: level, circle, upgrade). Nothing saved.
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	var play = pl.play
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 100:
		play.places.switch_to(&"market")
	if frame == 200:
		play.open_temple()
	if frame == 230:
		play._window.show_tab(2)
	if frame == 280:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1163_protection.png")
		return true
	return false
