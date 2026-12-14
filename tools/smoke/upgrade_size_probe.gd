extends SceneTree
## D566: a stall upgraded live (the spring-up effect plays), then measured against its footprint (a COPY of the owner's
## save in user://perf_saves/).
var frame: int = 0
var pl
var slot_id: StringName
var foot: float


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
	if frame == 60:
		pl.switch_to(&"market")
	var m = pl.places.get(&"market")
	if frame == 200 or frame == 260:
		if frame == 260:
			if slot_id != &"":
				m.set_building_level(slot_id, 99)
			return false
		for slot in m.layout.buildings:
			if slot.has_meta(&"piece") and slot.levels.size() > 2 and slot.get_meta(&"piece").size.x == 2:
				m.set_building_level(slot.id, 1)
				slot_id = slot.id
				var d = slot.get_meta(&"piece")
				foot = float(mini(d.size.x, d.size.y)) * 2.0
				print("UPG ", d.id, " from level ", slot.level, " of ", slot.levels.size(), " footprint ", foot, " m")
				break
	if frame == 500:
		var node: Node3D = m.building_nodes.get(slot_id)
		var box := AABB()
		var first := true
		var parts: Dictionary = {}
		for mi in node.find_children("*", "MeshInstance3D", true, false):
			var top: Node = mi
			while top.get_parent() != node and top.get_parent() != null:
				top = top.get_parent()
			if String(top.name).begins_with("Contact") or String(top.name).begins_with("Emblem"):
				continue
			var b: AABB = node.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
			var w: float = maxf(b.size.x, b.size.z)
			if w > 1.5:
				parts[String(top.name)] = w
		var size: Vector3 = box.size * node.scale
		print("UPG big parts (own units): ", parts)
		print("UPG after: scale %.2f  widest %.2f m  footprint %.1f m  -> %s" % [node.scale.x, maxf(size.x, size.z), foot,
			"inside" if maxf(size.x, size.z) <= foot + 0.05 else "TOO BIG"])
		return true
	return false
