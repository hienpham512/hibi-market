extends SceneTree
## D1195 (run with -- --no-save): a giant brought in now at the market: where it is, how big, visible, every second.
var frame: int = 0
var pl
var ge


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("HOME") + "/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/" + n)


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
	if frame == 200:
		ge = pl.play.get_node(^"GiantEvent")
		if pl.play.places.current != &"market":
			pl.play.places.switch_to(&"market")
	if frame == 400:
		var g = pl.play.game
		g.giant = {}
		var day: int = load("res://src/features/economy/market_rules.gd").game_day(g.now())
		g.giant_night = {"day": day, "giant": OS.get_environment("GIANT") if OS.get_environment("GIANT") != "" else "mikoshi_nyudo", "from": g.now() + 2, "to": g.now() + 90, "strength": 1}
		print("PLANNED ", g.giant_night)
	if frame > 400 and frame % 60 == 0 and frame < 400 + 60 * 40:
		var gn = ge.giant
		var info: String = "none"
		if gn != null and is_instance_valid(gn):
			var cam: Camera3D = root.get_viewport().get_camera_3d()
			info = "pos=%s vis=%s scale=%s model=%s mscale=%s float=%.1f screen=%s" % [gn.global_position.round(), gn.is_visible_in_tree(), gn.scale, gn.model != null, gn.model.scale if gn.model != null else Vector3.ZERO, gn.float_height, cam.unproject_position(gn.global_position + Vector3(0, 3, 0)).round()]
		print("T%d phase=%d rec=%s %s" % [frame / 60, ge.phase, not pl.play.game.giant.is_empty(), info])
		if frame == 400 + 60 * 8:
			_shot("giant_8s.png")
		if frame == 400 + 60 * 20:
			_shot("giant_20s.png")
	if frame == 400 + 60 * 12:
		var img: Image = root.get_viewport().get_texture().get_image()
		print("SAVE ", img.save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/giant_12s.png"))
	if frame == 400 + 60 * 13:
		quit()
	return false
