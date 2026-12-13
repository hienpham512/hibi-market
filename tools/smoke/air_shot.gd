extends SceneTree
## D516: the woods' and the mountain's own air (a COPY of the owner's save in user://perf_saves/): the woods at 7 (mist)
## and 13, the mountain at 13: docs/screenshots/air_{forest_7,forest_13,mountain_13}.png (local only).
var frame: int = 0
var pl
const SHOTS: Array = [[&"forest", 7.0], [&"forest", 13.0], [&"mountain", 13.0]]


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
	var i: int = (frame - 100) / 200
	if frame >= 100 and i < SHOTS.size():
		var step: int = (frame - 100) % 200
		var place: StringName = SHOTS[i][0]
		if step == 0:
			pl.switch_to(place)
		if step == 120:
			var p = pl.places[place]
			p.set_hour(float(SHOTS[i][1]))
			if place == &"forest":
				p._air_check = 0.0
				p._process(0.0)
			p.camera.target_zoom = 0.45
		if step == 195:
			root.get_texture().get_image().save_png("res://docs/screenshots/air_%s_%d.png" % [place, int(SHOTS[i][1])])
	return frame >= 100 + 200 * SHOTS.size()
