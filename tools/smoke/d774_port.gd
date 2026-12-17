extends SceneTree
## The Port's tabs with the fishing boats in (the clock moved on in the copy until the cargo ship is away), and the
## Import shop's asker walking up. docs/screenshots/d774_*.png (local only).
var frame: int = 0
var pl
var step: int = 0
const SHOTS: Array = ["import", "export", "requests", "asker"]


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	var Ships = load("res://src/features/waters/ships.gd")
	var now: int = int(Time.get_unix_time_from_system())
	var t: int = now
	for i in 400:
		if not bool(Ships.phase("cargo", t).docked):
			break
		t += 30
	var clock = load("res://src/core/utils/fixed_utc_clock.gd").new() if ResourceLoader.exists("res://src/core/utils/fixed_utc_clock.gd") else null
	if clock != null:
		clock.time = t + 60
		load("res://src/core/utils/utc_clock.gd").set_shared(clock)
	print("CLOCK moved ", t + 60 - now, " s")
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	var g = pl.game
	if frame == 60:
		pl.switch_to(&"market")
		g.lifetime["make_tofu"] = int(g.lifetime.get("make_tofu", 0)) + 1
	var at: int = frame - 200
	if at < 0 or step >= SHOTS.size():
		return step >= SHOTS.size()
	if at % 120 == 100 or (step == 3 and at % 120 == 119):
		root.get_texture().get_image().save_png("res://docs/screenshots/d774_%s.png" % SHOTS[step])
		print("SHOT ", SHOTS[step], " boats in ", load("res://src/features/waters/ships.gd").boats_in(g), " ask ", g.shop_ask,
			" shop ", load("res://src/features/market/shop_asks.gd").import_shop(g))
		if not g.shop_ask.is_empty():
			var who = String(g.shop_ask.who)
			print("ASKER walking ", pl.places[&"market"].present_ids.has(StringName(who)))
		step += 1
		pl.play.close_window()
		return false
	if at % 120 != 0:
		return false
	match step:
		0:
			pl.play.open_port(0)
		1:
			pl.play.open_port(1)
		2:
			pl.play.open_port(2)
		3:
			g.shop_ask = {}
			g.shop_ask_next = 0
			pl.play._shop_ask_tick()
			var mk = pl.places[&"market"]
			var sl = mk.layout.building(StringName(load("res://src/features/market/shop_asks.gd").import_shop(g)))
			mk.camera.target_position = sl.position
			mk.camera.target_zoom = 0.35
			mk.camera.snap()
	return false
