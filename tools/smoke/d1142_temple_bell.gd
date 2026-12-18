extends SceneTree
## D1142: a giant visiting, the temple clicked (as the player would, on the temple in the world): its bell rings.
var frame: int = 0
var pl
var at: Vector2


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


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
	if frame == 60:
		play.places.switch_to(&"market")
	if frame == 200:
		play.close_window()
		var ev = play.get_node(^"GiantEvent")
		ev.test_any_level = true
		play.game.giant = {}
		play.game.giant_night = {"day": load("res://src/features/economy/market_rules.gd").game_day(play.game.now()), "giant": "daidarabotchi",
			"from": play.game.now(), "to": play.game.now() + 900, "strength": 1}
	if frame == 500:
		var GR = load("res://src/features/events/giant_rules.gd")
		var m = play.places.places[&"market"]
		for e in GR.placed_defences(play.game):
			if e.def.bell:
				var p: Vector2 = e.at
				m.camera.target_position = Vector3(p.x, m.camera.target_position.y, p.y)
				m.camera.target_zoom = 0.3
				print("TEMPLE at ", p)
	if frame == 600:
		var GR2 = load("res://src/features/events/giant_rules.gd")
		for e in GR2.placed_defences(play.game):
			if e.def.bell:
				var node = play.places.places[&"market"].world.nodes.get(String(e.uid))
				at = root.get_viewport().get_camera_3d().unproject_position(node.global_position + Vector3(0, 2.0, 0))
		Input.warp_mouse(at)
		var mv := InputEventMouseMotion.new()
		mv.position = at
		root.push_input(mv)
	if frame == 610:
		for pressed in [true, false]:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.pressed = pressed
			b.position = at
			root.push_input(b)
	if frame == 680:
		var w = play._window
		print("BELL_AT ", play.game.giant.get("bell_at", -1), " window=", w.title if w != null and is_instance_valid(w) else "none")
		return true
	return false
