extends SceneTree
## D578: walking as the hero: Walk on in the market, W held ~2 s, the view turned (a COPY of the owner's save in
## user://perf_saves/): docs/screenshots/walk_start.png, walk_moved.png (local only).
var frame: int = 0
var pl
var from: Vector3


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _key(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)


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
		m.set_hour(11.0)
		pl.play.walk.start()
		print("WALK active ", pl.play.walk.active, " hero ", pl.play.walk.hero != null)
		from = pl.play.walk.hero.position if pl.play.walk.hero != null else Vector3.ZERO
	if frame == 260:
		root.get_texture().get_image().save_png("res://docs/screenshots/walk_start.png")
		_key(KEY_W, true)
	if frame == 380:
		_key(KEY_W, false)
		var h = pl.play.walk.hero
		print("WALK moved %.2f m, standing at y %.2f" % [Vector2(h.position.x - from.x, h.position.z - from.z).length(), h.position.y])
		pl.play.walk.yaw += 1.2
	if frame == 400:
		print("WALK hero is ", pl.play.walk.hero.model_scene.resource_path.get_file(), "; camera room %.2f m of %.2f" % [pl.play.walk._clear_dist, pl.play.walk.dist])
		_key(KEY_E, true)
		_key(KEY_E, false)
	if frame == 420:
		var w = pl.play._window
		print("WALK after E: window ", (w.title if w != null and is_instance_valid(w) else "none"), ", panel ", pl.hud.panel.visible)
	if frame == 430:
		root.get_texture().get_image().save_png("res://docs/screenshots/walk_moved.png")
		pl.play.walk.stop()
		print("WALK stopped ", not pl.play.walk.active)
		return true
	return false
