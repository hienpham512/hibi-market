extends SceneTree
## Lag hunt (windowed, -- --no-save): the load's time, the frame time at the market, the forest and the mountain, and
## the time of the suspects (the festival's sync, the hover pick, the animals' motions).
var frame: int = 0
var pl
var t_start: int = 0
var t_cont: int = 0
var ft: Array = []
var stage: String = ""


func _initialize() -> void:
	t_start = Time.get_ticks_msec()
	change_scene_to_file("res://src/features/places/places.tscn")


func _us(c: Callable, n: int = 5) -> float:
	var t: int = Time.get_ticks_usec()
	for i in n:
		c.call()
	return (Time.get_ticks_usec() - t) / 1000.0 / n


func _report() -> void:
	if ft.is_empty():
		return
	ft.sort()
	var avg: float = 0.0
	for x in ft:
		avg += x
	print("FRAMES ", stage, ": avg ", snappedf(avg / ft.size(), 0.1), " ms, median ", snappedf(ft[ft.size() / 2], 0.1), " ms, worst ", snappedf(ft[-1], 0.1), " ms, fps ", Engine.get_frames_per_second())
	ft.clear()


func _process(d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 1:
		print("LOADED in ", (Time.get_ticks_msec() - t_start) / 1000.0, " s")
	pl.play.game.saving = false
	if frame == 30 and pl.title != null:
		t_cont = Time.get_ticks_msec()
		pl.title.continue_pressed.emit()
	if frame == 31:
		print("CONTINUE took ", (Time.get_ticks_msec() - t_cont) / 1000.0, " s")
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if frame % 30 == 0 and s != null and String(s.resource_path).get_file() in ["story_scene.gd", "day_over_card.gd", "level_up_card.gd", "info_card.gd", "guide_card.gd"]:
			n.queue_free()
	if frame >= 200 and frame < 500:
		stage = "market"
		ft.append(d * 1000.0)
	if frame == 500:
		_report()
		var mk = pl.play.places.places[&"market"]
		var v = mk.get_node_or_null(^"MarketTouches")
		print("SUSPECT touches_tick ", snappedf(_us(func(): pl.play._touches_tick()), 0.01), " ms",
			"; land_key ", snappedf(_us(func(): v._land_key()) if v != null else -1.0, 0.01), " ms",
			"; land_places ", snappedf(_us(func(): v._land_places(), 1) if v != null else -1.0, 0.01), " ms",
			"; street_runs ", snappedf(_us(func(): v._street_runs(), 1) if v != null else -1.0, 0.01), " ms",
			"; hover ", snappedf(_us(func(): pl.play._hover_farm()), 0.01), " ms",
			"; nodes ", root.get_child_count(), " total ", root.find_children("*", "", true, false).size())
		pl.play.places.switch_to(&"forest")
	if frame >= 700 and frame < 1000:
		stage = "forest"
		ft.append(d * 1000.0)
	if frame == 1000:
		_report()
		var moving: int = 0
		for m in root.find_children("*", "AnimalMotion", true, false):
			moving += 1
		print("MOTIONS ", moving)
		pl.play.places.switch_to(&"mountain")
	if frame >= 1200 and frame < 1500:
		stage = "mountain"
		ft.append(d * 1000.0)
	if frame == 1500:
		_report()
		print("SUSPECT ring_tick ", snappedf(_us(func(): pl.play._mountain_ring_tick()), 0.01), " ms")
		return true
	return false
