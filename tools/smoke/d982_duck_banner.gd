extends SceneTree
## D982: the duck house's and the chicken coop's banners on the farm, close up, with what fit_over chose. On a COPY of
## the owner's save. -- --look=<model name part>
var frame: int = 0
var pl
var looks: Array = ["duck", "chicken"]
var i: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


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
	if frame == 60:
		pl.switch_to(&"farm")
	if frame < 400:
		return false
	var f: int = frame - 400
	if f % 120 == 0:
		if i >= looks.size():
			return true
		var farm = pl.places[&"farm"]
		for b in farm.find_children("NameBanner*", "", true, false):
			var model = b.get_parent()
			if String(model.name).to_lower().contains(looks[i]):
				print("MODEL ", model.name, "  banner scale ", snappedf(b.basis.get_scale().x, 0.01), "  pos ", b.position, "  lifted: ",
					model.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.has_meta(&"lifted")).map(func(m): return m.name))
				var cam = farm.camera
				cam.target_position = model.global_position
				cam.target_zoom = 0.45
				break
	if f % 120 == 100:
		root.get_texture().get_image().save_png("res://docs/screenshots/d982_%s.png" % looks[i])
		i += 1
	return false
