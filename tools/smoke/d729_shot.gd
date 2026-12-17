extends SceneTree
var frame: int = 0
var pl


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
	if frame == 100:
		pl.switch_to(&"market")
	if frame == 250:
		pl.play.open_orders()
	if frame == 320:
		root.get_texture().get_image().save_png("res://docs/screenshots/d729_orders.png")
		pl.play.close_window()
		var m = pl.places[&"market"]
		for slot in m.layout.buildings:
			if m.get_node_or_null("Seats_" + String(slot.id)) != null:
				m.camera.target_position = slot.position + slot.front() * 3.0
				m.camera.target_zoom = 0.09
				print("SEATS at ", slot.id)
				break
		pl.play.hud.visible = false
	if frame == 450:
		root.get_texture().get_image().save_png("res://docs/screenshots/d730_seats.png")
		return true
	return false
