extends SceneTree
## D1160: where the gate is, the bridges near it, and the street point just past the bridge (town side).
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
	if frame == 250:
		var m = play.places.places[&"market"]
		var gate: Vector3 = m.layout.gate_point
		print("GATE ", gate)
		var GR = load("res://src/features/events/giant_rules.gd")
		for p in play.game.market_pieces:
			var d = load("res://src/features/market_build/market_grid.gd").piece_data(StringName(String(p.id)))
			if d != null and d.category == 2:
				var at: Vector2 = GR.piece_world(p)
				print("BRIDGE ", p.id, " ", p.uid, " at ", at, " d=", at.distance_to(Vector2(gate.x, gate.z)), " size ", d.size, " turn ", p.get("turn", 0))
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1160_gate.png")
		m.camera.target_position = Vector3(gate.x, m.camera.target_position.y, gate.z)
		m.camera.target_zoom = 0.5
	if frame == 330:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1160_gate.png")
		return true
	return false
