extends SceneTree
## D591: customers holding things in one hand: an umbrella walking, a good standing, a dish sitting
## (docs/screenshots/hold_probe.png; a COPY of the owner's save in user://perf_saves/).
var frame: int = 0
var pl
var cs: Array = []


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
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.finished.emit()
				n.queue_free()
	if frame == 60:
		pl.switch_to(&"market")
	var m = pl.places.get(&"market")
	if frame == 200:
		m.set_hour(12.0)
		var at: Vector3 = m.camera.target_position
		var ids := ["c01_hana", "c05_genzo", "c13_akane"]
		for i in 3:
			var data = load("res://data/characters/%s.tres" % ids[i])
			var c = load("res://src/world/characters/market_character.gd").new()
			c.model_scene = data.model
			c.lighting = m.lighting
			c.pause_seconds = 9999.0
			c.position = at + Vector3(i * 1.4 - 1.4, m.walk_height(at.x, at.z), 0)
			m.add_child(c)
			c.rotation.y = 0.5
			cs.append(c)
			var box := Node3D.new()
			c.add_child(box)
			var thing: Node3D
			match i:
				0:
					thing = m.visitors._held_umbrella(data.height_m)
					box.add_child(thing)
					m.visitors._umbrella_in_hand(c, thing, data.height_m)
					c.walk_in_place = true
				1:
					var sp := Sprite3D.new()
					sp.texture = Icons.get_icon("castella")
					sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
					sp.shaded = false
					sp.pixel_size = 0.38 / 256.0
					sp.position = Vector3(0, 0.1, 0.06)
					box.add_child(sp)
					c.hold_item(box, sp, 1.0)
				2:
					var sp2 := Sprite3D.new()
					sp2.texture = Icons.get_icon("matcha")
					sp2.billboard = BaseMaterial3D.BILLBOARD_ENABLED
					sp2.shaded = false
					sp2.pixel_size = 0.3 / 256.0
					sp2.position = Vector3(0, 0.08, 0.05)
					box.add_child(sp2)
					c.hold_item(box, sp2, 1.0)
					c.play_action(&"sit")
		var cam := Camera3D.new()
		m.add_child(cam)
		var ground: float = m.walk_height(at.x, at.z)
		cam.look_at_from_position(at + Vector3(0.0, ground + 1.4, 4.2), at + Vector3(0, ground + 0.8, 0))
		cam.fov = 45.0
		cam.current = true
	if frame > 200 and frame < 330:
		for n in pl.places.get(&"market").find_children("*", "Node3D", true, false):
			if n.has_method("hold_item") and not cs.has(n):
				n.visible = false
	if frame == 330:
		for c in cs:
			var h = null
			for n in c.find_children("HandHold", "", true, false):
				h = n
			print("HOLD %s hand %s held %s" % [c.model_scene.resource_path.get_file(), h != null, h.held() != null if h != null else false])
		root.get_texture().get_image().save_png("res://docs/screenshots/hold_probe.png")
		return true
	return false
