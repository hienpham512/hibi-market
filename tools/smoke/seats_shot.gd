extends SceneTree
## D730: a shop's eating seats (tray tables) and its waiting bench (待), the people hidden (docs/screenshots/seats_*.png).
var frame: int = 0
var pl
var slot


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
	var m = pl.places.get(&"market")
	match frame:
		100:
			pl.switch_to(&"market")
			m.set_hour(11.0)
		300:
			for s in m.layout.buildings:
				if m.get_node_or_null("Seats_" + String(s.id)) != null:
					slot = s
					break
			var eat: Vector3 = m.visitors.stall_seat_spot(slot, 0)
			var wait: Vector3 = m.visitors.wait_seat_spot(slot, 0)
			print("EAT ", eat.snapped(Vector3.ONE * 0.1), " WAIT ", wait.snapped(Vector3.ONE * 0.1), " seats ", load("res://src/features/market/stall_kitchen.gd").seats(pl.game, String(slot.id)), " waits ", m.visitors.wait_seats(slot))
			m.camera.target_position = (eat + wait) * 0.5
			m.camera.target_zoom = 0.07
			pl.play.hud.visible = false
		420:
			for c in m.find_children("*", "", true, false):
				if c.get_script() != null and String(c.get_script().resource_path).ends_with("market_character.gd"):
					(c as Node3D).visible = false
		430:
			root.get_texture().get_image().save_png("res://docs/screenshots/seats_1.png")
			m.camera.turn(1) if m.camera.has_method("turn") else null
		560:
			for c in m.find_children("*", "", true, false):
				if c.get_script() != null and String(c.get_script().resource_path).ends_with("market_character.gd"):
					(c as Node3D).visible = false
		570:
			root.get_texture().get_image().save_png("res://docs/screenshots/seats_2.png")
			return true
	return false
