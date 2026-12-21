extends SceneTree
## Lag hunt (windowed, -- --no-save): the market's cost with the festival's decorations shown and hidden, by day and by
## night: process time, draw calls, objects drawn, nodes.
var frame: int = 0
var pl
var acc: Dictionary = {}
var label: String = ""


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _sample() -> void:
	for k in ["proc", "draws", "objs", "prims", "fps"]:
		if not acc.has(k):
			acc[k] = 0.0
	acc.proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	acc.draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	acc.objs += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	acc.prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	acc.fps += Engine.get_frames_per_second()
	acc["n"] = acc.get("n", 0) + 1


func _report() -> void:
	var n: float = float(acc.get("n", 1))
	var mk = pl.play.places.places[&"market"]
	var v = mk.get_node_or_null(^"MarketTouches")
	print("COST ", label, ": process ", snappedf(acc.proc / n, 0.01), " ms, draw calls ", int(acc.draws / n), ", objects ", int(acc.objs / n),
		", triangles ", int(acc.prims / n / 1000.0), "k, fps ", int(acc.fps / n), ", festival nodes ", v.find_children("*", "", true, false).size() if v != null else 0,
		", movers ", v._movers.size() if v != null else 0)
	acc.clear()


func _process(_d: float) -> bool:
	frame += 1
	if frame % 100 == 0:
		print("F ", frame)
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	pl.play.game.saving = false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if frame % 30 == 0 and s != null and String(s.resource_path).get_file() in ["story_scene.gd", "day_over_card.gd", "level_up_card.gd", "info_card.gd", "guide_card.gd"]:
			n.queue_free()
	var mt = load("res://src/features/market/market_touches.gd")
	if frame == 150:
		var mk = pl.play.places.places[&"market"]
		mk.camera.target_zoom = 1.0  # (the whole market)
		label = "festival on, " + ("night" if mk.is_night() else "day")
	if frame > 250 and frame <= 450:
		_sample()
	if frame == 450:
		_report()
		mt.set_shown(false)
		label = "festival off"
	if frame > 550 and frame <= 750:
		_sample()
	if frame == 750:
		_report()
		mt.set_shown(true)
		return true
	return false
