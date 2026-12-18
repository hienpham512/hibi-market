extends SceneTree
## D1139: the giant's meter filling as it eats, its time running out half fed (it smashes buildings, the normal pack),
## a smashed building's look and its repair card. Nothing saved. Screenshots in docs/screenshots/events/.
var frame: int = 0
var pl
var which: String = "daidarabotchi"
var shots: String = "res://docs/screenshots/events/"
var wreck_lot: String = ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--giant="):
			which = a.trim_prefix("--giant=")
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	root.get_texture().get_image().save_png(shots + "d1139_%s.png" % n)
	print("SHOT ", n)


func _look_at(p: Vector3, zoom: float = 0.3) -> void:
	var m = pl.play.places.places[&"market"]
	m.camera.target_position = Vector3(p.x, m.camera.target_position.y, p.z)
	m.camera.target_zoom = zoom


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	var play = pl.play
	play.game.saving = false
	var ev = play.get_node(^"GiantEvent")
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		var GR = load("res://src/features/events/giant_rules.gd")
		for id in GR.giant_of(which).liked:
			play.game.add_item(StringName(String(id)), 40)
		play.places.switch_to(&"market")
	if frame == 200:
		play.close_window()
		ev.test_any_level = true
		play.game.giant = {}
		play.game.giant_night = {"day": load("res://src/features/economy/market_rules.gd").game_day(play.game.now()), "giant": which,
			"from": play.game.now(), "to": play.game.now() + 900, "strength": 2}
	if frame > 260 and frame < 2900 and ev.giant != null and is_instance_valid(ev.giant):
		_look_at(ev.giant.global_position)
	if frame in [420, 440, 460, 480, 500]:
		var GR2 = load("res://src/features/events/giant_rules.gd")
		var liked: Array = GR2.liked_now(play.game, ev.data).keys()
		if not liked.is_empty():
			ev._throw(String(liked[0]))
	if frame == 560:
		print("METER ", ev._meter, " / ", play.game.giant.get("need"), " queue=", ev._queue.size())
		_shot("meter")
	if frame == 2600:
		var mk = play.places.places[&"market"]
		var GR3 = load("res://src/features/events/giant_rules.gd")
		var near: Array = []
		for b in mk.layout.buildings:
			var d: float = Vector2(b.position.x, b.position.z).distance_to(Vector2(ev.giant.position.x, ev.giant.position.z))
			near.append([d, String(b.id), play.game.lots.has(String(b.id)), GR3.safe(play.game, String(b.id))])
		near.sort_custom(func(a, b): return a[0] < b[0])
		print("NEAR ", near.slice(0, 6), " lots=", play.game.lots.keys().slice(0, 5))
	if frame == 2620:
		play.game.giant["until"] = play.game.now()  # (its time is up now)
	if frame == 2760:
		print("DAMAGED ", play.game.damaged.keys(), " giant=", play.game.giant)
		if not play.game.damaged.is_empty():
			wreck_lot = String(play.game.damaged.keys()[0])
	if frame == 2900:
		_shot("timeout")
	if frame == 2950:
		for pressed in [true, false]:  # (the reward card closed: Esc)
			var k := InputEventKey.new()
			k.keycode = KEY_ESCAPE
			k.pressed = pressed
			root.push_input(k)
	if frame == 2960 and not wreck_lot.is_empty():
		var sl = play.places.places[&"market"].layout.building(StringName(wreck_lot))
		if sl != null:
			_look_at(sl.position, 0.35)
	if frame == 3040:
		_shot("wreck")
		if not wreck_lot.is_empty():
			play.open_repair(wreck_lot)
	if frame == 3100:
		_shot("repair_card")
		return true
	return false
