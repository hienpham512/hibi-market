extends SceneTree
## D1160: the snow on roofs (an even cap, then melting evenly) and where a giant comes in (just past the bridge).
## Nothing saved.
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _weather(kind: int) -> void:
	for w in root.find_children("*", "", true, false):
		if w.get_script() != null and (w.get_script() as Script).get_global_name() == "Weather":
			w.set(&"forced", kind)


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
		play.places.switch_to(&"market")
	if frame == 200:
		_weather(3)
	if frame == 420:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1160_snow_full.png")
		_weather(0)
	if frame == 445:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1160_snow_melting.png")
		_weather(-1)
	if frame == 500:
		play.get_node(^"EventTest").release_giant("daidarabotchi", 0)
	if frame == 560:
		var ev = play.get_node(^"GiantEvent")
		var m = play.places.places[&"market"]
		print("ENTERS at ", ev.giant.position if ev.giant else null, " gate ", m.layout.gate_point, " defended ", ev._defended)
		m.camera.target_position = Vector3(ev.giant.position.x, m.camera.target_position.y, ev.giant.position.z)
		m.camera.target_zoom = 0.45
	if frame == 640:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1160_entry.png")
	if frame == 1500:
		var ev2 = play.get_node(^"GiantEvent")
		print("15 s later: still here ", ev2.giant != null, " phase ", ev2.phase)
		return true
	return false
