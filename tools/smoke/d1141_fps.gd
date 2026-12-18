extends SceneTree
## D1141 (the request: "report FPS before and after"): the market's frame times for 20 s without events, then 20 s with
## a giant visiting and a thief running. Nothing saved.
var frame: int = 0
var pl
var times: Array[float] = []
var phase: String = ""
var t0: int = 0


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _report(label: String) -> void:
	times.sort()
	if times.is_empty():
		return
	var med: float = times[times.size() / 2]
	var p99: float = times[int(times.size() * 0.99)]
	print("FPS %s frames %d median %.1f ms (%.0f fps) p99 %.1f ms worst %.1f ms" % [label, times.size(), med, 1000.0 / med, p99, times[-1]])
	times.clear()


func _process(delta: float) -> bool:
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
		play.places.switch_to(&"market")
	if frame == 300:
		phase = "before"
		t0 = Time.get_ticks_msec()
	if phase != "" :
		times.append(delta * 1000.0)
	if phase == "before" and Time.get_ticks_msec() - t0 > 20000:
		_report("without events")
		phase = ""
		var ev = play.get_node(^"GiantEvent")
		ev.test_any_level = true
		play.game.giant = {}
		play.game.giant_night = {"day": load("res://src/features/economy/market_rules.gd").game_day(play.game.now()), "giant": "daidarabotchi",
			"from": play.game.now(), "to": play.game.now() + 900, "strength": 1}
		var th = play.get_node_or_null(^"ThiefEvent")
		if th != null:
			th.call(&"send_now", "pickpocket")
		t0 = Time.get_ticks_msec()
		phase = "warm"
	if phase == "warm" and Time.get_ticks_msec() - t0 > 4000:
		times.clear()
		phase = "after"
		t0 = Time.get_ticks_msec()
	if phase == "after" and Time.get_ticks_msec() - t0 > 20000:
		var ev2 = play.get_node(^"GiantEvent")
		print("GIANT ", ev2.giant != null, " thief ", not play.game.thief.is_empty())
		_report("with a giant and a thief")
		return true
	return false
