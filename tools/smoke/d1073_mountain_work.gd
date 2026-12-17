extends SceneTree
## D1070, D1073: on a COPY of the owner's save, the mountain: hover (ring, no shake), quick clicks on a bush (the tool's
## stroke, bits as it gives way), the ring kept 2 s after the last click.
var frame: int = 0
var pl
var mv
var target: Array = []
var screen: Vector2
var out_dir: String = ""
var start_count: int = 0
var main: String = ""


func _initialize() -> void:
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
	if frame == 100:
		pl.switch_to(&"mountain")
	if frame == 300:
		var MC = load("res://src/features/mountain/mountain_clear_rules.gd")
		mv = pl.play._mountain_view()
		var g = pl.play.game
		for a in g.mountain.get("open", []):
			for o in MC.objects(int(a)):
				if String(o.kind) == "bush" and not MC.is_cleared(g, int(a), int(o.i)) and MC.hits(g, int(a), int(o.i)) == 0:
					target = [int(a), int(o.i)]
					break
			if not target.is_empty():
				break
		print("TARGET bush ", target)
		var node = mv._nodes["o:%d:%d" % target]
		var cam = pl.places[&"mountain"].camera
		cam.target_position = Vector3(node.global_position.x, cam.target_position.y, node.global_position.z)
		cam.target_zoom = 0.15
		main = String(MC.KINDS["bush"].finds[0][0])
		start_count = g.count(StringName(main))
	if frame == 420:  # (hover: the ring, the bush still)
		var node2 = mv._nodes["o:%d:%d" % target]
		screen = get_root().get_viewport().get_camera_3d().unproject_position(node2.global_position)
		get_root().warp_mouse(screen)
	if frame == 440:
		print("HOVER ring visible=", mv._ring_sprite != null and mv._ring_sprite.visible, " shaking='", mv._shake_key, "'")
	if frame >= 460 and frame < 760 and frame % 6 == 0:  # (10 clicks a second, 5 s)
		pl.play._mountain_press(screen)
		if frame == 520:
			get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1073_strike.png"))
	if frame == 470:
		var tw: int = 0
		for c in mv.get_children():
			if c is Sprite3D and c != mv._ring_sprite:
				tw += 1
		print("CLICK: tool pictures over the object right after the first click: ", tw, " working=", mv._nodes["o:%d:%d" % target].has_meta(&"tool_working"))
	if frame == 700:
		var strikes: int = 0
		for c in mv.get_children():
			if c is Sprite3D and c != mv._ring_sprite:
				strikes += 1
		print("STRIKE sprites now: ", strikes)
	if frame == 760:
		var MC2 = load("res://src/features/mountain/mountain_clear_rules.gd")
		print("HITS ", MC2.hits(pl.play.game, target[0], target[1]), "/", MC2.swings_of(target[0], target[1]), " cleared=", MC2.is_cleared(pl.play.game, target[0], target[1]))
		print("GOT ", main, " +", pl.play.game.count(StringName(main)) - start_count)
		get_root().warp_mouse(Vector2(5, 5))
	if frame == 820:
		print("1 s after: ring visible=", mv._ring_sprite.visible)
	if frame == 960:
		print("3 s after: ring visible=", mv._ring_sprite.visible, " mouse=", get_root().get_mouse_position(), " hold=", pl.play._hold, " under=", mv.hit(pl.places[&"mountain"].ground_point(get_root().get_mouse_position())), " ring_at=", mv._ring_sprite.position.round())
		print("DONE")
		return true
	return false
