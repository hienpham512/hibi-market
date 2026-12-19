extends SceneTree
## D1183 (run with -- --no-save): the owner: "it shows 15 customers, why do I see only a few in the market?": after a
## while at the market, each counted customer: visible or not, on screen, leaving, what it is doing.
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
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 200:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 200 and pl.play.places.current != &"market":
		pl.play.places.switch_to(&"market")
	if frame in [1500, 2100]:
		var mk = pl.play.places.places.get(&"market")
		var vis = mk.visitors
		var cam: Camera3D = root.get_viewport().get_camera_3d()
		var rect: Rect2 = root.get_viewport().get_visible_rect()
		var counts := {"total": vis.walking.size(), "hidden": 0, "leaving": 0, "on_screen": 0, "off_screen": 0}
		var doing := {}
		for c in vis.walking.keys():
			if not is_instance_valid(c):
				continue
			var v: Dictionary = vis.walking[c]
			if c.leaving:
				counts.leaving += 1
			if not c.is_visible_in_tree():
				counts.hidden += 1
			var at: Vector3 = c.global_position + Vector3(0, 0.8, 0)
			if not cam.is_position_behind(at) and rect.has_point(cam.unproject_position(at)):
				counts.on_screen += 1
			else:
				counts.off_screen += 1
			var plan: Array = v.get("plan", [])
			var st: int = int(v.get("step", 0))
			var what: String = "done" if st >= plan.size() else ",".join((plan[st] as Dictionary).keys())
			what += " paying" if v.has("paying") else ""
			doing[what] = int(doing.get(what, 0)) + 1
		print("FRAME ", frame, " ", counts, " max ", vis.max_visitors(), " drawn ", vis.customers_drawn(), " zoom ", mk.camera.zoom())
		print("  doing ", doing)
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("HOME") + "/Documents/GitHub/games/hibi-market/docs/screenshots/d1183/customers_%d.png" % frame)
		for c in vis.walking.keys():
			if is_instance_valid(c):
				print("  ", c.name, " ", cam.unproject_position(c.global_position + Vector3(0, 0.8, 0)).round(), " occluded ", _blocked(cam, c.global_position + Vector3(0, 0.8, 0)))
		if frame == 2100:
			quit()
	return false


func _blocked(cam: Camera3D, at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, at)
	return not root.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
