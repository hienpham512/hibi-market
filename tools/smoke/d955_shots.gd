extends SceneTree
## D955: the merged things up close, on a COPY of the owner's save: the river's lotus and weeds (swaying in the shader),
## the harbour, a customer's umbrella, the farm's fence. docs/screenshots/d955_*.png (local only).
var frame: int = 0
var pl
var steps: Array = ["lotus", "harbour", "umbrella", "fence"]
var at: int = 0
var wait: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/d955_%s.png" % name)
	print("SHOT ", name)


func _look(p, at: Vector3, zoom: float) -> void:
	p.camera.target_position = Vector3(at.x, 0.0, at.z)
	p.camera.target_zoom = zoom


func _do(name: String) -> void:
	match name:
		"lotus":
			var m = pl.places[&"market"]
			var rl = m.find_child("RiverLife", true, false)
			if rl != null and not rl.lotus_spots.is_empty():
				_look(m, rl.lotus_spots[0], 0.12)
		"harbour":
			var m2 = pl.places[&"market"]
			var h = m2.find_child("Harbour", true, false)
			if h != null and h.get_child_count() > 0:
				_look(m2, (h.get_child(h.get_child_count() / 2) as Node3D).global_position, 0.2)
		"umbrella":
			var m3 = pl.places[&"market"]
			for c in m3.find_children("*", "MarketCharacter", true, false):
				if c.find_child("Merged*", true, false) != null and c.is_visible_in_tree():
					_look(m3, c.global_position, 0.08)
					break
		"fence":
			pl.switch_to(&"farm")
			var f = pl.places[&"farm"]
			var b = f.get_node_or_null("Boundary")
			_look(f, Vector3(-30, 0, -20) if b == null else b.global_position + Vector3(-20, 0, -14), 0.2)


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	if frame < 300:
		return false
	if at >= steps.size():
		return true
	if wait == 0:
		_do(String(steps[at]))
	wait += 1
	if wait == 200:
		_shot(String(steps[at]))
		at += 1
		wait = 0
	return false
