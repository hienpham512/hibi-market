extends SceneTree
## D479: the old bridge on its road by the ruin gate, and the arched bridge by the temple gate (a COPY of the owner's
## save in user://perf_saves/): docs/screenshots/bridge_<uid>.png (local only).
var frame: int = 0
var pl
var shots: Array = ["f1", "s80"]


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
	for n in pl.find_children("*", "CanvasLayer", true, false):  # (only the world: no story scene, no HUD)
		if n != pl and not String(n.get_class()) == "CanvasLayer" or String(n.name).contains("Story"):
			n.visible = false
	if pl.hud != null:
		pl.hud.visible = false
	var i: int = (frame - 200) / 120
	if frame >= 200 and i < shots.size() and (frame - 200) % 120 == 0:
		var m = pl.places[&"market"]
		var node: Node3D = m.world.nodes.get(shots[i]) if m.world != null else null
		if node != null:
			m.set_hour(15.0)
			m.camera.target_position = node.global_position
			m.camera.target_zoom = 0.1
	if frame >= 200 and i < shots.size() and (frame - 200) % 120 == 110:
		root.get_texture().get_image().save_png("res://docs/screenshots/bridge_%s.png" % shots[i])
	return frame >= 200 + 120 * shots.size()
