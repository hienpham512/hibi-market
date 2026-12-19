extends SceneTree
## D1186 (run with -- --no-save): hovering each shrine, Jizō and the temple shows its ring.
var frame: int = 0
var pl
var list: Array = []
var at: int = -1
var px: Vector2


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 200:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 200 and pl.play.places.current != &"market":
		pl.play.places.switch_to(&"market")
	var mk = pl.play.places.places.get(&"market")
	if frame == 300:
		for e in load("res://src/features/events/giant_rules.gd").placed_defences(pl.play.game):
			if e.def.guardian:
				list.append(e)
	if frame >= 300 and (frame - 300) % 120 == 0 and frame < 300 + 120 * list.size():
		at += 1
		var e = list[at]
		mk.camera.target_position = Vector3(e.at.x, mk.camera.target_position.y, e.at.y)
		mk.camera.target_zoom = 0.3
	if frame >= 300 and (frame - 300) % 120 == 80 and at >= 0 and at < list.size():
		var node: Node3D = mk.world.nodes.get(String(list[at].uid))
		var cam: Camera3D = root.get_viewport().get_camera_3d()
		px = cam.unproject_position(node.global_position + Vector3(0, 0.5, 0))
	if frame >= 300 and (frame - 300) % 120 > 80 and at >= 0:
		pl.play._mouse = px
	if frame >= 300 and (frame - 300) % 120 == 115 and at >= 0 and at < list.size():
		print("GUARD ", list[at].uid, " ", list[at].def.id, " hover=", pl.play.get_node(^"GiantEvent").hover_uid, " rings=", pl.play.get_node(^"GiantEvent")._rings.keys())
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("HOME") + "/Documents/GitHub/games/hibi-market/docs/screenshots/d1186/hover_%s.png" % list[at].def.id)
	if list.size() > 0 and frame == 300 + 120 * list.size() + 5:
		quit()
	return false
