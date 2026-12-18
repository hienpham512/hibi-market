extends SceneTree
## D1137: a giant's whole visit, as a player would: it comes, goods thrown (its catch), fed full (its happy clips),
## and it goes its own way. Nothing saved (game.saving off). Screenshots in docs/screenshots/events/.
##   godot --path <copy> --resolution 1280x720 -s tools/smoke/d1137_giant_visit.gd -- --giant=ogama
var frame: int = 0
var pl
var which: String = "daidarabotchi"
var shots: String = "res://docs/screenshots/events/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--giant="):
			which = a.trim_prefix("--giant=")
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	var ev = pl.play.get_node(^"GiantEvent")
	print("SHOT ", n, " phase=", ev.phase, " state=", ev.giant.state if ev.giant != null else "-", " action=", ev.giant.action if ev.giant != null else "-")
	root.get_texture().get_image().save_png(shots + "d1137_%s_%s.png" % [which, n])


func _follow() -> void:
	var ev = pl.play.get_node(^"GiantEvent")
	if ev.giant != null and is_instance_valid(ev.giant):
		var m = pl.play.places.places[&"market"]
		m.camera.target_position = Vector3(ev.giant.global_position.x, m.camera.target_position.y, ev.giant.global_position.z)
		m.camera.target_zoom = 0.3


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	var play = pl.play
	play.game.saving = false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		var GR = load("res://src/features/events/giant_rules.gd")
		var g = GR.giant_of(which)
		for id in g.liked:
			play.game.add_item(StringName(String(id)), 40)
		play.places.switch_to(&"market")
	if frame == 200:
		play.close_window()
		var ev = play.get_node(^"GiantEvent")
		ev.test_any_level = true
		play.game.giant = {}
		play.game.giant_night = {"day": load("res://src/features/economy/market_rules.gd").game_day(play.game.now()), "giant": which,
			"from": play.game.now(), "to": play.game.now() + 900, "strength": 1}
	if frame > 260:
		_follow()
	if frame == 420:
		_shot("a_arrive")
	if frame == 520:
		var ev = play.get_node(^"GiantEvent")
		var GR = load("res://src/features/events/giant_rules.gd")
		var liked: Array = GR.liked_now(play.game, ev.data).keys()
		print("LIKED ", liked)
		if not liked.is_empty():
			ev._throw(String(liked[0]))
	if frame == 545:
		_shot("b_catch")
	if frame == 640:
		var ev = play.get_node(^"GiantEvent")
		var GR = load("res://src/features/events/giant_rules.gd")
		var liked: Array = GR.liked_now(play.game, ev.data).keys()
		var need: float = float(play.game.giant.get("need", 0))
		var n: int = 0
		while ev._meter < need and n < 60 and not liked.is_empty():
			ev._thrown[String(liked[0])] = int(ev._thrown.get(String(liked[0]), 0)) + 1
			ev._meter += GR.fill_of(ev.data, String(liked[0]))
			n += 1
		ev._end("full")
	if frame == 700:
		_shot("c_happy1")
	if frame == 800:
		_shot("d_happy2")
	if frame == 860:
		_shot("e_leave")
	if frame == 920:
		_shot("e_leave2")
	if frame == 1100:
		_shot("f_gone")
		return true
	return false
