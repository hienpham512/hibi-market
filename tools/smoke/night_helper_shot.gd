extends SceneTree
## D531: a night tsukumo farm helper (Jōro on the fields), floating and 2.5x, at night (a COPY of the owner's save in
## user://perf_saves/): docs/screenshots/night_helper.png (local only).
var frame: int = 0
var pl
const REQ: String = "res://src/core/backend/backend_request.gd"


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _hire() -> void:
	var b = root.get_node("Backend")
	pl.game.coins += 5000
	var r = await b.submit(load(REQ).new(&"hire_staff", {"who": "h07_wateringcan"}))
	var a = await b.submit(load(REQ).new(&"assign_staff", {"who": String(r.data.who), "job": "fields"}))
	print("NIGHT hired ", r.accepted, " assigned ", a.accepted, " ", a.error)
	pl.places[&"farm"].life.refresh_staff()


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	for n in root.find_children("*", "", true, false):  # (the day's card and the story: out of the picture)
		if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame > 60:
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.finished.emit()
				n.queue_free()
	if frame == 60:
		pl.switch_to(&"farm")
	var f = pl.places.get(&"farm")
	if frame == 150:
		_hire()
	if frame == 220:
		f.set_hour(22.0)
	if frame == 300:
		for who in f.life.helpers:
			if String(who).begins_with("h07"):
				f.camera.target_position = (f.life.helpers[who] as Node3D).global_position
				print("NIGHT at ", (f.life.helpers[who] as Node3D).global_position)
		f.camera.target_zoom = 0.1
	if frame == 400:
		root.get_texture().get_image().save_png("res://docs/screenshots/night_helper.png")
	return frame >= 410
