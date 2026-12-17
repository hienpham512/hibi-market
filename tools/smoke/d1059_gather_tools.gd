extends SceneTree
## D1059: each gathering tool in a helper's hand at a forest spot, close up (staged: one helper, each tool in turn).
var frame: int = 0
var pl
var c
var forest
var spot: Node3D
var out_dir: String = ""
const KINDS: Array = ["tool_saw", "tool_pickaxe", "tool_shovel", "tool_sickle", "tool_basket"]


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://load_probe/"
	out_dir = OS.get_environment("SHOT_DIR")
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
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd") or String(s.resource_path).ends_with("need_card.gd") or String(s.resource_path).ends_with("pack_pick.gd") or String(s.resource_path).ends_with("level_up_card.gd")):
			n.queue_free()
	if frame == 200:
		pl.switch_to(&"forest")
	if frame == 300:
		forest = pl.places[&"forest"]
		for i in forest.layout.pieces.size():  # (a tree spot near the middle)
			if forest.piece_nodes[i] != null and forest.layout.pieces[i].kind == 10 and forest.piece_nodes[i].position.length() < 30.0:
				spot = forest.piece_nodes[i]
				break
		if spot == null:
			spot = forest.piece_nodes[0]
		var data = load("res://data/characters/f01_hiro.tres")
		c = load("res://src/world/characters/market_character.gd").new()
		c.model_scene = data.model
		c.lighting = forest.lighting
		c.walk_speed = data.walk_speed_m_s
		var right: Vector3 = forest.get_viewport().get_camera_3d().global_transform.basis.x
		right.y = 0.0
		c.position = spot.position + right.normalized() * 1.2  # (as the game places him: across the view, side-on)
		forest.add_child(c)
		c.face_point = spot.position
		var cam = forest.camera
		cam.target_position = Vector3(c.position.x, cam.target_position.y, c.position.z)
		cam.target_zoom = 0.12
	for k in KINDS.size():
		var at: int = 400 + k * 150
		if frame == at:
			pl.play.GATHER_WORK.start(c, KINDS[k], spot, forest, 30.0)
		if frame == at + 60 or frame == at + 90:
			var name: String = "d1059_tool_%s_%d.png" % [KINDS[k].trim_prefix("tool_"), 1 if frame == at + 60 else 2]
			get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join(name))
			print("SHOT ", name, " action=", c.action)
	if frame == 400 + KINDS.size() * 150:
		print("DONE")
		return true
	return false
