extends SceneTree
## D457: the world's meshes drawn with the toon shader, by the place's child that holds them (a COPY of the save).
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
		pl.switch_to(&"farm")
	if frame == 300:
		var place: Node = pl.places[&"farm"]
		var by: Dictionary = {}
		for n in place.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null or mi.mesh.get_surface_count() == 0 or not mi.is_visible_in_tree():
				continue
			var m: Material = mi.get_active_material(0)
			if not (m is ShaderMaterial and (m as ShaderMaterial).shader != null and (m as ShaderMaterial).shader.resource_path.ends_with("toon.gdshader")):
				continue
			var top: Node = mi
			while top.get_parent() != place: top = top.get_parent()
			if String(mi.get_path()).contains("Plants3D") or String(mi.get_path()).contains("FreeTrees") or String(mi.get_path()).contains("RiverLife"):
				continue
			var k: String = String(top.name).rstrip("0123456789_@") + " | " + String(mi.name).rstrip("0123456789_")
			if false:
				var sub: Node = mi
				while sub.get_parent() != top: sub = sub.get_parent()
				k = "@ " + String(top.get_class()) + " script=" + (top.get_script().resource_path.get_file() if top.get_script() else "-") + " child=" + String(sub.name).rstrip("0123456789_@") + " scene=" + sub.scene_file_path.get_file()
			by[k] = int(by.get(k, 0)) + 1
		var arr: Array = []
		for k in by: arr.append([by[k], k])
		arr.sort_custom(func(a, b): return a[0] > b[0])
		for a in arr.slice(0, 20): print("TOON ", a[0], "  ", a[1])
		for n in place.find_children("HydrangeaBlue*", "MeshInstance3D", true, false).slice(0, 2):
			print("TOONPATH ", n.get_path())
		return true
	return false
