extends SceneTree
## D1131–D1134: the forecast, a sell challenge's guide (Tetsu for a fish), a giant with its bar; nothing saved
## (game.saving off). Screenshots in docs/screenshots/events/.
var frame: int = 0
var pl
var shots: String = "res://docs/screenshots/events/"
var which: String = "ogama"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--giant="):
			which = a.trim_prefix("--giant=")
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(shots + name + ".png")
	print("SHOT ", name)


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	var play = pl.play
	if frame == 2:
		play.game.saving = false  # (the owner's save stays as it is)
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		play.game.saving = false
		play.game.level = maxi(play.game.level, 9)
		for id in ["rice", "sweet_potato", "kabocha", "honey", "strawberry", "tai", "candle", "daikon"]:
			play.game.add_item(StringName(id), 12)
	if frame == 120:
		play.places.switch_to(&"market")
	if frame == 240:
		play.open_forecast(0)
	if frame == 300:
		_shot("d1134_forecast")
		play.close_window()
		var sold: int = int(play.game.lifetime.get("sold_item_sawagani", 0))
		play.game.day_orders["tasks"] = [{"kind": "sell_item", "key": "sold_item_sawagani", "item": "sawagani", "target": 8, "from": sold}]
		play.open_day_task_guide(0)
	if frame == 360:
		_shot("d1133_sell_crab_guide")
		play.close_window()
		var GR = load("res://src/features/events/giant_rules.gd")
		print("DEFENCES ", GR.placed_defences(play.game).map(func(e): return [e.uid, e.def.kind]), " bell=", GR.has_bell(play.game))
		var ev = play.get_node(^"GiantEvent")
		ev.test_any_level = true
		var day: int = load("res://src/features/economy/market_rules.gd").game_day(play.game.now())
		play.game.giant = {}
		play.game.giant_night = {"day": day, "giant": which, "from": play.game.now(), "to": play.game.now() + 900, "strength": 1}
	if frame in [560, 1060, 1500]:
		_esc()
		var evc = play.get_node(^"GiantEvent")
		if evc.giant != null:
			var m = play.places.places[&"market"]
			m.camera.target_position = Vector3(evc.giant.global_position.x, m.camera.target_position.y, evc.giant.global_position.z)
			m.camera.target_zoom = 0.35
			print("AT ", frame, " pos=", evc.giant.position, " phase=", evc.phase, " landed=", evc._landed, " hopping=", evc._hopping)
	if frame == 600:
		var ev2 = play.get_node(^"GiantEvent")
		print("GIANT ", ev2.giant, " phase=", ev2.phase, " state=", play.game.giant)
		_shot("d1134_giant_%s_a" % which)
	if frame == 1100:
		var ev3 = play.get_node(^"GiantEvent")
		print("GIANT later phase=", ev3.phase, " pos=", ev3.giant.position if ev3.giant != null else null)
		_shot("d1134_giant_%s_b" % which)
	if frame == 1540:
		_shot("d1134_giant_%s_c" % which)
		return true
	return false


func _esc() -> void:
	for pressed in [true, false]:
		var k := InputEventKey.new()
		k.keycode = KEY_ESCAPE
		k.pressed = pressed
		root.push_input(k)
