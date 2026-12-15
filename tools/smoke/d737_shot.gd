extends SceneTree
var frame: int = 0
var pl
var target: Node3D


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _hide_people(m) -> void:
	for c in m.find_children("*", "", true, false):
		if c.get_script() != null and String(c.get_script().resource_path).ends_with("market_character.gd"):
			(c as Node3D).visible = false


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
			if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd") or String(n.get_script().resource_path).ends_with("catalog_window.gd")):
				n.queue_free()
	var m = pl.places.get(&"market")
	if frame == 100:
		pl.switch_to(&"market")
		m.set_hour(12.0)
	if frame == 250:
		for n in m.get_children():
			if String(n.name).begins_with("Seats_") and n.get_child_count() > 0:
				var slot = m.layout.building(StringName(String(n.name).trim_prefix("Seats_")))
				if slot != null:
					target = n
					print("SEATS of ", slot.id, " children ", n.get_child_count())
					break
		if target != null:
			var mid := Vector3.ZERO
			for ch in target.get_children():
				mid += (ch as Node3D).global_position
			m.camera.target_position = mid / target.get_child_count()
			m.camera.target_zoom = 0.06
		pl.play.hud.visible = false
	if frame >= 380 and frame <= 382:
		_hide_people(m)
	if frame == 382:
		root.get_texture().get_image().save_png("res://docs/screenshots/d737_seats.png")
		return true
	return false
