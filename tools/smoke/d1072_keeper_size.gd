extends SceneTree
## D1072: the land office's keeper's size against a customer's (a copy of the owner's save).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://load_probe/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _size(c) -> String:
	var form_model = c.get_node_or_null("Model")
	var h: float = 0.0
	if form_model != null:
		var box := AABB()
		var first: bool = true
		for m in form_model.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = m.global_transform * m.get_aabb()
			box = b if first else box.merge(b)
			first = false
		h = box.size.y
	return "scale=%s model.scale=%s height=%.2f m" % [c.scale, form_model.scale if form_model != null else "-", h]


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 100:
		pl.switch_to(&"market")
	if frame == 400:
		var m = pl.places[&"market"]
		var k = m.present_ids.get(&"s12_ishida")
		print("ISHIDA ", _size(k) if k != null else "missing", " world_scale=", k.world_scale if k != null else 0)
		var n: int = 0
		for c in m.find_children("*", "Node3D", true, false):
			if c.has_method("sit_drop") and c != k and c.get_node_or_null("Model") != null and c.is_visible_in_tree():
				print("OTHER ", c.name, " ", _size(c))
				n += 1
				if n >= 3:
					break
		print("DONE")
		return true
	return false
