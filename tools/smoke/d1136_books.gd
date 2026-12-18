extends SceneTree
## D1136: the Wanted posters and Giant spirits pages (nothing saved). Screenshots in docs/screenshots/events/.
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
	pl.play.game.saving = false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 150:
		pl.play.open_books(0)
	if frame == 170:
		var w = pl.play._window
		w.show_tab(w.tabs.size() - 2)
	if frame == 220:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1136_wanted.png")
		pl.play._window.show_tab(pl.play._window.tabs.size() - 1)
	if frame == 270:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1136_giants.png")
		return true
	return false
