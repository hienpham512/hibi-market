extends SceneTree
## D1149: the frost sign over a working (not smashed) stall, made directly (Yuki-nyūdō smashes what it freezes when
## hungry). Run with -- --no-save.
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
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 100:
		play.places.switch_to(&"market")
	if frame == 260:
		var m = play.places.places[&"market"]
		var ev = play.get_node(^"GiantEvent")
		for b in m.layout.buildings:
			if b.in_menu and not play.game.damaged.has(String(b.id)):
				play.game.frozen[String(b.id)] = play.game.now() + 165
				ev._frost_sign(m, String(b.id), b.position)
				m.camera.target_position = Vector3(b.position.x, m.camera.target_position.y, b.position.z)
				m.camera.target_zoom = 0.25
				print("SIGN over ", b.id)
				break
	if frame == 360:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1149_frost_only.png")
		return true
	return false
