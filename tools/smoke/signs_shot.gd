extends SceneTree
## D697: each building's sign up close, by day and at night (docs/screenshots/sign_<type>.png), on a COPY of the save.
var frame: int = 0
var pl
var todo: Array = []
var at: int = 0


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
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
				n.queue_free()
	if frame == 150:
		pl.switch_to(&"market")
	if frame == 300:
		var m = pl.places[&"market"]
		pl.play.hud.visible = false
		var seen: Dictionary = {}
		for slot in m.layout.buildings:
			var t = pl.game.lot_type(slot.id)
			if t != null and m.building_nodes.has(slot.id) and not seen.has(t.id):
				seen[t.id] = true
				todo.append([String(t.id), m.building_nodes[slot.id]])
		print("TYPES ", seen.keys())
		todo = todo.slice(0, 8)
		var night: Array = []
		for e in todo.slice(0, 3):
			night.append([String(e[0]) + "_night", e[1]])
		todo += night
	if frame >= 320 and at < todo.size():
		var k: int = (frame - 320) % 90
		var e: Array = todo[at]
		var m2 = pl.places[&"market"]
		if k == 0:
			if String(e[0]).ends_with("_night"):
				m2.set_hour(21.5)
			m2.camera.target_position = (e[1] as Node3D).global_position
			m2.camera.target_zoom = 0.09
		if k == 85:
			root.get_texture().get_image().save_png("res://docs/screenshots/sign_%s.png" % e[0])
			at += 1
	return at >= todo.size() and frame > 330
