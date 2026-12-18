extends SceneTree
## D1147: the giant's tray small, then folded (nothing saved). Screenshots in docs/screenshots/events/.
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
	play.game.saving = false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 100:
		play.get_node(^"EventTest").release_giant("ogama", 2)
	if frame == 300:
		play.get_node(^"EventTest").giant_goods()
	if frame == 380:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1147_tray_open.png")
		var ev = play.get_node(^"GiantEvent")
		ev.bar._fold.pressed.emit()
	if frame == 420:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1147_tray_folded.png")
		var ev2 = play.get_node(^"GiantEvent")
		ev2.bar._fold.pressed.emit()
		return true
	return false
