extends SceneTree
## D832 on a COPY of the owner's save: the ticket office window, the ship chartered, the Lighthouse Island seen from
## above, the village up close, a place's restoration card, the place list. docs/screenshots/d841_*.png (local only).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/d841_%s.png" % name)
	print("SHOT ", name)


func _process(_d: float) -> bool:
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
	var m = pl.places[&"market"]
	if frame == 60:
		g.island["ship"] = true
		g.island["restored"] = ["landing", "salt_house", "drying_racks", "islet_shrine", "pearl_beds", "kitchen", "keeper_house"]
		var picked := {}
		for i in 400:
			var p = m.visitors.pick_profile(false)
			if p != null and String(p.id).begins_with("i"):
				picked[String(p.id)] = int(picked.get(String(p.id), 0)) + 1
		print("PICKED ISLANDERS ", picked)
		for p in m.visitors.profiles:
			if String(p.id) == "i01_isamu" or String(p.id) == "i04_umi":
				var c = m.visitors.spawn(p)
				print("SPAWNED ", p.id, " ", c)
	if frame == 1500:
		var here := []
		for id in m.present_ids:
			if String(id).begins_with("i"):
				here.append(String(id))
		print("PRESENT ISLANDERS ", here)
		for id in here:
			m.camera.target_position = (m.present_ids[StringName(id)] as Node3D).position
			m.camera.target_zoom = 0.3
			break
	if frame == 1580:
		_shot("market")
		return true
	return false
