extends SceneTree
## Moves the fish pond 6 m in build mode on a copy of the owner's save, then pictures it: its water, fish and edge
## should all come along. Untyped (a -s script can't name game classes).
var frame: int = 0
var pl
var from: Vector3


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String, at: Vector3) -> void:
	var cam = pl.camera if "camera" in pl else null
	if cam != null and cam.has_method("focus_on"):
		cam.focus_on(at)
	print("SHOT ", name)


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame > 60:
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
				n.queue_free()
	if frame == 80:
		pl.switch_to(&"farm")
	var p = pl.places.get(&"farm")
	if frame == 220:
		var node = p.building_nodes.get(&"fish_pond")
		from = node.global_position
		print("POND at ", from)
		p.camera.target_position = from + Vector3(-2.5, 0, 1)
		p.camera.target_zoom = 0.15
		p.camera.snap()
	if frame == 225:
		root.get_texture().get_image().save_png("res://docs/screenshots/d753_pond_before.png")
	if frame == 240:
		var bm = pl.play.build
		bm.toggle()
		var slot = p.layout.building(&"fish_pond")
		bm.chosen = {"type": "building", "slot": slot, "node": p.building_nodes[&"fish_pond"]}
		bm._on_action("move")
		print("HELD ", not bm.held.is_empty())
		if bm.held.is_empty():
			return true
		bm.held.node.position = from + Vector3(-5, 0.12, 2)
		bm._valid = true
		bm._put_down(p)
		bm.finish(true, false)
	if frame == 360:
		var node = p.building_nodes.get(&"fish_pond")
		print("POND now ", node.global_position)
		var waters: Array = []
		for n in p.find_children("*", "MeshInstance3D", true, false):
			if String(n.name).to_lower().contains("water") and n.global_position.distance_to(from) < 4.0:
				waters.append("%s@%s" % [n.name, n.global_position])
		print("WATER LEFT AT OLD SPOT ", waters)
		root.get_texture().get_image().save_png("res://docs/screenshots/d753_pond_after.png")
		return true
	return false
