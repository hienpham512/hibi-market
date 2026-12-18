extends SceneTree
## D1125: a guard in the market, clicked as a player would: its card opens. Screenshot in docs/screenshots/events/.
var frame: int = 0
var pl
var target
var at: Vector2


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 120:
		pl.play.places.switch_to(&"market")
	if frame == 300:
		var TR0 = load("res://src/features/events/thief_rules.gd")
		if TR0.guards(pl.play.game).is_empty():  # (a free test guard, as the F8 panel adds)
			root.get_node("Backend").submit(BackendRequest.new(&"thief_debug_guard", {"who": "e01_guard_a"}))
	if frame == 400:
		var ev = pl.play.get_node_or_null(^"ThiefEvent")
		var crew: Dictionary = ev.patrol.guards
		var TR = load("res://src/features/events/thief_rules.gd")
		print("GUARDS SHOWN ", crew.keys(), " hired=", TR.guards(pl.play.game), " posts=", TR.posts(pl.play.game).map(func(p): return p.uid), " post_at=", ev.patrol.post_at.keys(), " place=", pl.play.places.current, " busy=", ev._busy, " phase=", ev.phase)
		if crew.is_empty():
			return true
		target = crew[crew.keys()[0]]
		var m = pl.play.places.places[&"market"]
		m.camera.target_position = Vector3(target.global_position.x, m.camera.target_position.y, target.global_position.z)
		m.camera.target_zoom = 0.15
	if frame == 470:
		target.walk(PackedVector3Array())  # (standing still for the click, on an open street)
		var mk = pl.play.places.places[&"market"]
		var best: Vector2 = Vector2.ZERO
		var far: float = 0.0
		for w in mk.layout.walk_points:
			var d: float = w.distance_to(Vector2(target.position.x, target.position.z))
			if d > 12.0 and d < 25.0 and d > far:
				far = d
				best = w
		target.position = Vector3(best.x, target.position.y, best.y)
		var m2 = pl.play.places.places[&"market"]
		m2.camera.target_position = Vector3(target.global_position.x, m2.camera.target_position.y, target.global_position.z)
	if frame == 500:
		var cam: Camera3D = root.get_viewport().get_camera_3d()
		at = cam.unproject_position(target.global_position + Vector3(0, 0.6, 0))
		Input.warp_mouse(at)  # (the real cursor: the game picks characters by it)
		var mv := InputEventMouseMotion.new()
		mv.position = at
		root.push_input(mv)
	if frame == 510:
		for pressed in [true, false]:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.pressed = pressed
			b.position = at
			root.push_input(b)
	if frame == 560:
		var w = pl.play._window
		print("WINDOW ", w.title if w != null and is_instance_valid(w) else "none")
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1125_guard_card.png")
		return true
	return false
