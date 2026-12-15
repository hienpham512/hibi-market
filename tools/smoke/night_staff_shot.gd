extends SceneTree
## D527: a stall's day seller by day and its night spirit by night (a COPY of the owner's save in user://perf_saves/):
## Tōrō hired into the first stall that has a seller; docs/screenshots/shift_{day,night}.png (local only).
var frame: int = 0
var pl
var store: String = ""
const REQ: String = "res://src/core/backend/backend_request.gd"


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _hire() -> void:
	var b = root.get_node("Backend")
	pl.game.coins += 5000
	var r = await b.submit(load(REQ).new(&"hire_staff", {"who": "h05_lantern"}))
	print("SHIFT hired ", r.accepted, " ", r.error, " ", r.data)
	var a = await b.submit(load(REQ).new(&"assign_staff", {"who": String(r.data.who), "job": "store:" + store}))
	print("SHIFT assigned ", a.accepted, " ", a.error)
	pl.play._show_sellers(pl.places[&"market"])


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
		pl.switch_to(&"market")
	var m = pl.places.get(&"market")
	if frame == 150:
		for who in pl.game.staff:
			var job: String = String(pl.game.staff[who].get("job", ""))
			if job.begins_with("store:"):
				store = job.trim_prefix("store:")
				break
		print("SHIFT store ", store)
		_hire()
	for spec in [[230, 12.0, "day"], [400, 22.0, "night"]]:
		if frame == int(spec[0]):
			m.set_hour(float(spec[1]))
			var node = m.building_nodes.get(StringName(store))
			if node != null:
				m.camera.target_position = node.global_position
			m.camera.target_zoom = 0.1
		if frame == int(spec[0]) + 140:
			root.get_texture().get_image().save_png("res://docs/screenshots/shift_%s.png" % String(spec[2]))
	return frame >= 560
