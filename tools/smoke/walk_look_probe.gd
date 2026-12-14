extends SceneTree
## Walking in the market, the camera turned all round: four pictures (docs/screenshots/walk_look_0..3.png), and every
## character near Hana whose skeleton is still in its rest pose (a T-pose) listed (a COPY of the owner's save in
## user://perf_saves/).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _rest_posed(ch: Node3D) -> bool:
	for s in ch.find_children("*", "Skeleton3D", true, false):
		var sk: Skeleton3D = s
		var arm: int = sk.find_bone("upperarm.l")
		if arm < 0:
			return false
		return sk.get_bone_pose_rotation(arm).is_equal_approx(sk.get_bone_rest(arm).basis.get_rotation_quaternion())
	return false


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame > 60:
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.finished.emit()
				n.queue_free()
	if frame == 60:
		pl.switch_to(&"market")
	var m = pl.places.get(&"market")
	if frame == 200:
		m.set_hour(11.0)
		pl.play.walk.start()
	for k in 4:
		if frame == 260 + k * 60:
			pl.play.walk.yaw = k * PI / 2.0
		if frame == 300 + k * 60:
			root.get_texture().get_image().save_png("res://docs/screenshots/walk_look_%d.png" % k)
	if frame == 520:
		var h: Node3D = pl.play.walk.hero
		var rest: Array = []
		var n_all: int = 0
		for n in root.get_tree().get_nodes_in_group(&"market_character"):
			var ch := n as Node3D
			if ch == null or not ch.is_visible_in_tree():
				continue
			n_all += 1
			if _rest_posed(ch):
				rest.append("%s (%s, %.0f m)" % [ch.name, String(ch.model_scene.resource_path).get_file() if ch.model_scene != null else "?",
					ch.global_position.distance_to(h.global_position)])
		print("TPOSE %d visible characters, rest-posed: %s" % [n_all, rest])
		return true
	return false
