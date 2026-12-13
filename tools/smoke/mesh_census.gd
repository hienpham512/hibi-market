extends SceneTree
## D456: the market's meshes by what holds them (a COPY of the owner's save).
var frame: int = 0
func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")
func _process(_d: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl != null and "places" in pl and not pl.loaded:
		frame = 0
	if pl != null and "places" in pl and frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		pl.switch_to(&"market")
	if frame == 300:
		var place: Node = pl.places[&"market"]
		var by: Dictionary = {}
		for n in place.find_children("*", "MeshInstance3D", true, false):
			var top: Node = n
			while top.get_parent() != place and top.get_parent() != null:
				top = top.get_parent()
			var key: String = String(top.name).rstrip("0123456789_")
			if key in ["MarketWorld", "RiverLife", "WaterLife"]:
				var sub: Node = n
				while sub.get_parent() != top: sub = sub.get_parent()
				key += "/" + String(sub.name).rstrip("0123456789_").get_slice("_", 0)
			by[key] = int(by.get(key, 0)) + 1
		var arr: Array = []
		for k in by: arr.append([by[k], k])
		arr.sort_custom(func(a, b): return a[0] > b[0])
		for a in arr.slice(0, 10): print("MESH ", a[0], "  ", a[1])
		for c in place.get_children():
			if String(c.name).begins_with("Building_p"):
				var parents: Dictionary = {}
				for m in c.find_children("*", "MeshInstance3D", true, false):
					var k: String = String(m.get_parent().name) + " (" + m.get_parent().get_class() + ")"
					parents[k] = int(parents.get(k, 0)) + 1
				print("MESHB ", c.name, " ", parents)
				var mats: Dictionary = {}
				var kids: int = 0
				var multi: int = 0
				var margin: int = 0
				var names: Array = []
				for m in c.get_children():
					if m is MeshInstance3D:
						mats[(m as MeshInstance3D).get_active_material(0)] = true
						kids += 1 if m.get_child_count() > 0 else 0
						multi += 1 if (m as MeshInstance3D).mesh.get_surface_count() > 1 else 0
						margin += 1 if (m as MeshInstance3D).extra_cull_margin > 0.0 else 0
						if names.size() < 12: names.append(String(m.name))
				print("MESHB materials ", mats.size(), " with children ", kids, " multi-surface ", multi, " cull margin ", margin, " names ", names)
				break
		return true
	return false
