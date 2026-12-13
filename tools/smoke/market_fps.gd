extends SceneTree
## Polish-03 #25: the market's own frame times (the market ×3 asks for FPS before and after): a new game, the market
## at a close street zoom panning round the town, then zoomed far out over the whole market panning wide, at noon and
## at night (lanterns lit). Untyped on purpose: a -s script can't name the game's classes.
##   Godot --path <copy> --resolution 1600x900 -s tools/smoke/market_fps.gd

const STAGE_SECONDS: float = 12.0
const STAGES: Array = [["close, noon", 0.15, 12.0, 18.0], ["far, noon", 1.0, 12.0, 60.0], ["far, night", 1.0, 21.0, 60.0],
	["close, night", 0.15, 21.0, 18.0],
	# polish-04: the harbour with the luxury ship, the farm's pens (live animals), the World Map open
	["harbour, noon", 0.7, 12.0, 6.0, &"market", Vector3(76, 0, 42)], ["farm pens", 0.2, 12.0, 4.0, &"farm", Vector3(22, 0, -6)],
	["world map", 0.6, 12.0, 0.0, &"map", Vector3.ZERO]]

var frame: int = 0
var t: float = 0.0
var stage: int = -1
var t0: Vector3
var deltas: Array = []
var prims: float = 0.0
var calls: float = 0.0


func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.get_node("SaveSystem").save_dir = "user://test_saves_smoke/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(delta: float) -> bool:
	frame += 1
	if frame == 2:  # (uncapped: the frame times show the real cost, not the screen's 60)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30:
		if pl.title != null:
			pl.title.queue_free()
		pl.game.tutorial_active = false
		pl.switch_to(&"market")
	if frame < 300:
		return false
	if stage < 0:
		stage = 0
		t0 = pl.places[&"market"].camera.target_position
		_start(pl)
	var spec: Array = STAGES[stage]
	var where: StringName = spec[4] if spec.size() > 4 else &"market"
	var m = pl.places.get(&"farm" if where == &"farm" else &"market")
	t += delta
	var a: float = t * 0.5
	var centre: Vector3 = spec[5] if spec.size() > 5 else t0
	if where != &"map":
		m.camera.target_position = centre + Vector3(cos(a), 0, sin(a)) * float(spec[3])
	if t > 2.0:  # (the first two seconds settle the zoom and the light)
		deltas.append(delta * 1000.0)
		prims = maxf(prims, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		calls = maxf(calls, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if t >= STAGE_SECONDS:
		_report(String(spec[0]), deltas)
		stage += 1
		if stage >= STAGES.size():
			print("FPS done")
			return true
		_start(pl)
	return false


func _start(pl) -> void:
	t = 0.0
	deltas = []
	prims = 0.0
	calls = 0.0
	var spec: Array = STAGES[stage]
	var where: StringName = spec[4] if spec.size() > 4 else &"market"
	if where == &"farm":
		for id in ["chicken_coop", "cow_barn", "duck_house", "goat_shed", "sheep_fold", "rabbit_hutch"]:
			pl.game.farm_built[id] = true
		pl.switch_to(&"farm")
		var fb = pl.places[&"farm"]
		if "life" in fb and fb.life != null:
			fb.life.refresh_animals()
	elif where == &"map":
		pl.switch_to(&"market")
		if pl.has_method("open_world_map"):
			pl.open_world_map()
		return
	var m = pl.places[&"farm" if where == &"farm" else &"market"]
	m.camera.target_zoom = float(spec[1])
	m.set_hour(float(spec[2]))


func _report(label: String, values: Array) -> void:
	var s: Array = values.duplicate()
	s.sort()
	if s.is_empty():
		return
	print("FPS market %-13s frames %d  median %.1f ms (%d fps)  p99 %.1f ms  worst %.1f ms" % [label, s.size(), s[s.size() / 2],
		int(1000.0 / maxf(0.1, s[s.size() / 2])), s[int(s.size() * 0.99)], s[-1]])
	print("     triangles %.0fk  draw calls %.0f" % [prims / 1000.0, calls])
