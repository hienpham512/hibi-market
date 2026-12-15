extends SceneTree
## The mountain's drawn progress ring (40%) and a store's Setup "Add from the storehouse" buttons (names, bigger tiles),
## on a COPY of the owner's save. docs/screenshots/d775_*.png (local only).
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
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	var g = pl.game
	var MC = load("res://src/features/mountain/mountain_clear_rules.gd")
	if frame == 60:
		pl.switch_to(&"mountain")
	if frame == 200:
		var c: Vector2 = MC.area_rect(4).get_center()
		var p = pl.places[&"mountain"]
		p.camera.target_position = Vector3(c.x, 0, c.y)
		p.camera.target_zoom = 0.3
		p.camera.snap()
	if frame == 240:
		var mv = pl.play._mountain_view()
		var objs: Array = MC.objects(4)
		var best: int = 0
		for o in objs:
			if (o.pos as Vector2).distance_to(MC.area_rect(4).get_center()) < (objs[best].pos as Vector2).distance_to(MC.area_rect(4).get_center()):
				best = int(o.i)
		mv.show_progress(4, best, 0.4)
	if frame == 270:
		root.get_texture().get_image().save_png("res://docs/screenshots/d775_ring.png")
		print("SHOT ring")
		pl.switch_to(&"market")
	if frame == 400:
		var m = pl.places[&"market"]
		for s in m.layout.buildings:
			var t = g.lot_type(s.id)
			if t != null and String(t.sells) == "fish" and s.in_menu:
				pl.play.open_store(m, s, 0)
				break
	if frame == 430:
		var w = pl.play._window
		print("WINDOW sheet ", w._sheet.size, " pos ", w._sheet.position, " rows min ", w._rows.get_combined_minimum_size())
		for c in w._rows.get_children():
			var ms: Vector2 = c.get_combined_minimum_size()
			if ms.x > 650:
				var parts: Array = []
				var inner = c.get_child(0) if c is PanelContainer and c.get_child_count() > 0 else c
				for k in inner.get_children():
					if k is Control:
						parts.append("%s:%d" % [k.get_class(), int(k.get_combined_minimum_size().x)])
				print("WIDE ", c.get_class(), " ", ms, " ", parts)
	if frame == 460:
		root.get_texture().get_image().save_png("res://docs/screenshots/d775_setup_add.png")
		print("SHOT setup_add")
		return true
	return false
