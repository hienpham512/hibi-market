extends SceneTree
## D1342–D1345 (run windowed with -- --no-save): in the forest, a chased animal has no meter and runs toward a cave;
## the hover shows the tool and its uses left; on the mountain, one press is one swing, and the hover picks the object
## under the mouse by its shape.
var frame: int = 0
var pl
var fo
var mt
var spot_i: int = -1
var gather_i: int = -1
var busy: bool = false
var before_cave: float = -1.0
const OUT := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1342/"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	print("SHOT ", n, " ", root.get_viewport().get_texture().get_image().save_png(OUT + n))


func _cave_d(p, at: Vector3) -> float:
	var c: Vector3 = pl.play._cave_near(p, at)
	return -1.0 if c == Vector3.INF else Vector2(c.x - at.x, c.z - at.z).length()


func _chase() -> void:
	busy = true
	var mo = pl.play._motion_of(fo.piece_nodes[spot_i])
	var at: Vector3 = mo.model.global_position if mo != null and mo.model != null else fo.piece_nodes[spot_i].global_position
	before_cave = _cave_d(fo, at)
	await pl.play._chase(fo, spot_i)
	busy = false
	mo = pl.play._motion_of(fo.piece_nodes[spot_i])
	var meter: bool = false
	if mo != null and mo.model != null and is_instance_valid(mo.model):
		meter = mo.model.get_node_or_null("CatchMeter") != null
		print("FOREST chase: meter shown ", meter, " cave was ", snappedf(before_cave, 0.1), " m, now ", snappedf(_cave_d(fo, mo.model.global_position), 0.1), " m")
	else:
		print("FOREST chase: caught or away; meter shown ", meter)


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
		if s != null and String(s.resource_path).get_file() in ["story_scene.gd", "day_over_card.gd", "need_card.gd", "pack_pick.gd", "level_up_card.gd", "catch_card.gd", "info_card.gd", "guide_card.gd"]:
			n.queue_free()
	var mr = load("res://src/features/economy/market_rules.gd")
	if frame == 100:
		pl.play.game.farm_items["tool_trap"] = 40
		pl.play.places.switch_to(&"forest")
	if frame == 400:
		fo = pl.play.places.places[&"forest"]
		for i in fo.layout.pieces.size():
			var key: String = pl.play.gather_key(i, &"forest")
			if mr.gather_left(pl.play.game, key) > 0 or fo.piece_nodes[i] == null or not fo.piece_nodes[i].is_visible_in_tree():
				continue
			var g: String = mr.forest_group(i, "forest")
			if g == "animal" and spot_i < 0 and pl.play._motion_of(fo.piece_nodes[i]) != null:
				spot_i = i
			elif g in ["tree", "rock", "wood", "stone"] and gather_i < 0:
				gather_i = i
		print("FOREST animal spot ", spot_i, " gather spot ", gather_i, " (", mr.forest_group(gather_i, "forest") if gather_i >= 0 else "-", ")")
		var at: Vector3 = fo.piece_nodes[gather_i if gather_i >= 0 else spot_i].global_position
		fo.camera.target_position = Vector3(at.x, fo.camera.target_position.y, at.z)
		fo.camera.target_zoom = 0.2
	if frame == 520 and gather_i >= 0:
		pl.play._tool_hint(fo, fo.piece_nodes[gather_i], true)
		var b = fo.piece_nodes[gather_i].find_child("UsesLeft", true, false)
		print("HOVER badge ", b.text if b != null else "none")
	if frame == 560:
		_shot("1_forest_hover_tool_and_uses.png")
		pl.play._tool_hint(fo, fo.piece_nodes[gather_i], false)
		if spot_i >= 0:
			var at2: Vector3 = fo.piece_nodes[spot_i].global_position
			fo.camera.target_position = Vector3(at2.x, fo.camera.target_position.y, at2.z)
	if spot_i >= 0 and frame in [680, 800, 920] and not busy:
		_chase()
	if frame == 700:
		_shot("2_forest_chase_no_meter.png")
	if frame == 1000:
		pl.play.places.switch_to(&"mountain")
	if frame == 1300:
		mt = pl.play.places.places[&"mountain"]
		var mv = mt.get_node_or_null(^"MountainClear")
		var cam: Camera3D = mt.get_viewport().get_camera_3d()
		var key0: String = ""
		for k in mv._nodes:
			if String(k).begins_with("o:4:"):
				key0 = String(k)
				break
		print("MOUNTAIN object ", key0)
		if key0 != "":
			var n0: Node3D = mv._nodes[key0]
			mt.camera.target_position = Vector3(n0.global_position.x, mt.camera.target_position.y, n0.global_position.z)
			mt.camera.target_zoom = 0.3
	if frame == 1450:
		mt = pl.play.places.places[&"mountain"]
		var mv2 = mt.get_node_or_null(^"MountainClear")
		var cam2: Camera3D = mt.get_viewport().get_camera_3d()
		var mc = load("res://src/features/mountain/mountain_clear_rules.gd")
		# the exact pick: each object's top on screen picks that object?
		var right: int = 0
		var tried: int = 0
		for k in mv2._nodes:
			if not String(k).begins_with("o:"):
				continue
			var n1: Node3D = mv2._nodes[k]
			var top: Vector3 = n1.global_position + Vector3(0, pl.play._top_of(n1) * n1.scale.y * 0.8, 0)
			if cam2.is_position_behind(top):
				continue
			var sp: Vector2 = cam2.unproject_position(top)
			if sp.x < 0 or sp.y < 0 or sp.x > mt.get_viewport().get_visible_rect().size.x or sp.y > mt.get_viewport().get_visible_rect().size.y:
				continue
			tried += 1
			var old: Array = mv2.hit(mt.ground_point(sp))
			var old_key: String = mv2.last_key
			var got: Array = pl.play._view_pick(mt, mv2, sp, mt.ground_point(sp))
			if not got.is_empty() and mv2.last_key == String(k):
				right += 1
			else:
				var d_own: float = RayPick.distance(n1, cam2.project_ray_origin(sp), cam2.project_ray_normal(sp))
				print("  miss ", k, " got ", mv2.last_key if not got.is_empty() else "nothing", " own ray d ", snappedf(d_own, 0.1), " old ground pick ", old_key)
			if old_key == String(k):
				set_meta(&"old_right", int(get_meta(&"old_right", 0)) + 1)
		print("HOVER exact: tops picked as themselves ", right, " / ", tried, " (old ground pick: ", get_meta(&"old_right", 0), ")")
		# one press, one swing
		for k2 in mv2._nodes:
			if String(k2).begins_with("o:4:"):
				var area: int = int(String(k2).get_slice(":", 1))
				var idx: int = int(String(k2).get_slice(":", 2))
				var tool: String = String(mc.KINDS[String(mc.objects(area)[idx].kind)].tool)
				pl.play.game.farm_items[tool] = maxi(int(pl.play.game.farm_items.get(tool, 0)), 5)
				var h0: int = mc.hits(pl.play.game, area, idx)
				var n2: Node3D = mv2._nodes[k2]
				var sp2: Vector2 = cam2.unproject_position(n2.global_position + Vector3(0, 0.6, 0))
				print("PRESS ok ", pl.play._mountain_press(sp2), " on ", k2, " need ", mc.swings_of(area, idx), " hits before ", h0)
				set_meta(&"press", [area, idx, h0])
				break
	if frame == 1560 and has_meta(&"press"):
		var mc2 = load("res://src/features/mountain/mountain_clear_rules.gd")
		var pr: Array = get_meta(&"press")
		print("PRESS one swing: hits now ", mc2.hits(pl.play.game, pr[0], pr[1]), " (was ", pr[2], ") cleared ", mc2.is_cleared(pl.play.game, pr[0], pr[1]))
		_shot("3_mountain_after_one_press.png")
		quit()
	return false
