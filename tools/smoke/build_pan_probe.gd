extends SceneTree
## Build mode: a left-button drag on empty ground pans the camera (market, then farm); with nothing chosen and with a
## thing chosen (a COPY of the owner's save in user://perf_saves/).
var frame: int = 0
var pl
var before: Vector3


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _mouse(pos: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = pos
	e.global_position = pos
	Input.parse_input_event(e)


func _move(pos: Vector2, rel: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.relative = rel
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(e)


func _drag(base: int) -> void:
	if frame == base:
		_mouse(Vector2(200, 600), true)
	if frame > base and frame < base + 20:
		_move(Vector2(200 + (frame - base) * 10, 600), Vector2(10, 0))
	if frame == base + 20:
		_mouse(Vector2(400, 600), false)


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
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
	if frame == 200:
		pl.play.builder.toggle()
		before = m.camera.target_position
	_drag(220)
	if frame == 260:
		print("PAN market build, nothing chosen: moved %.2f m (input %s)" % [m.camera.target_position.distance_to(before), m.camera.input_enabled])
		pl.play.builder.toggle()
		pl.switch_to(&"farm")
	var f = pl.places.get(&"farm")
	if frame == 380:
		pl.play.build.start()
		before = f.camera.target_position
	_drag(400)
	if frame == 440:
		print("PAN farm build, nothing chosen: moved %.2f m (input %s)" % [f.camera.target_position.distance_to(before), f.camera.input_enabled])
		for k in pl.game.orchard:
			if String(k).begins_with("tree:"):
				var holder = pl.play._free_tree_node(f, String(k))
				pl.play.build._choose({"type": "tree", "key": String(k), "node": holder})
				break
		before = f.camera.target_position
	_drag(460)
	if frame == 500:
		print("PAN farm build, a tree chosen: moved %.2f m (input %s), held %s" % [f.camera.target_position.distance_to(before), f.camera.input_enabled, not pl.play.build.held.is_empty()])
		return true
	return false
