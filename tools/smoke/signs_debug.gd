extends SceneTree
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
	if frame == 150:
		pl.switch_to(&"market")
	if frame == 300:
		var m = pl.places[&"market"]
		for slot in m.layout.buildings:
			var t = pl.game.lot_type(slot.id)
			if t == null or not m.building_nodes.has(slot.id):
				continue
			var node: Node3D = m.building_nodes[slot.id]
			var b = node.find_child("NameBanner", true, false)
			var icons: Array = node.find_children("RoofIcon*", "", true, false)
			print("B ", t.id, " node ", node.global_position.snapped(Vector3.ONE * 0.1), " scale ", node.scale.x,
				" banner ", (b.global_position.snapped(Vector3.ONE * 0.1) if b != null else null), " bscale ", (b.global_basis.get_scale().x if b != null else 0.0),
				" shape ", (b.shape if b != null else ""), " roofprops ", icons.size(), " vis ", (b.is_visible_in_tree() if b != null else false))
			if String(t.id) in ["vegetable_store", "dango_cafe"]:
				var inv: Transform3D = node.global_transform.affine_inverse()
				for n in node.find_children("*", "MeshInstance3D", true, false):
					if b != null and b.is_ancestor_of(n):
						continue
					var bb: AABB = inv * n.global_transform * n.get_aabb()
					print("   M ", n.get_path().get_concatenated_names().right(60), " top ", snappedf(bb.end.y, 0.1), " size ", bb.size.snapped(Vector3.ONE * 0.1))
		return true
	return false
