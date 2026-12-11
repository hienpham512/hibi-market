extends SceneTree
## Polish-03 #25: the market's own frame times (the market ×3 asks for FPS before and after): a new game, the market
## at a close street zoom panning round the town, then zoomed far out over the whole market panning wide, at noon and
## at night (lanterns lit). Untyped on purpose: a -s script can't name the game's classes.
##   Godot --path <copy> --resolution 1600x900 -s tools/smoke/market_fps.gd

const STAGE_SECONDS: float = 12.0
const STAGES: Array = [["close, noon", 0.15, 12.0, 18.0], ["far, noon", 1.0, 12.0, 60.0], ["far, night", 1.0, 21.0, 60.0],
	["close, night", 0.15, 21.0, 18.0]]

var frame: int = 0
var t: float = 0.0
var stage: int = -1
var t0: Vector3
var deltas: Array = []


func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.get_node("SaveSystem").save_dir = "user://test_saves_smoke/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(delta: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl):
		return false
	if frame == 30:
		if pl.title != null:
			pl.title.queue_free()
		pl.game.tutorial_active = false
		pl.switch_to(&"market")
	if frame < 300:
		return false
	var m = pl.places[&"market"]
	if stage < 0:
		stage = 0
		t0 = m.camera.target_position
		_start(m)
	t += delta
	var spec: Array = STAGES[stage]
	var a: float = t * 0.5
	m.camera.target_position = t0 + Vector3(cos(a), 0, sin(a)) * float(spec[3])
	if t > 2.0:  # (the first two seconds settle the zoom and the light)
		deltas.append(delta * 1000.0)
	if t >= STAGE_SECONDS:
		_report(String(spec[0]), deltas)
		stage += 1
		if stage >= STAGES.size():
			print("FPS done")
			return true
		_start(m)
	return false


func _start(m) -> void:
	t = 0.0
	deltas = []
	var spec: Array = STAGES[stage]
	m.camera.target_zoom = float(spec[1])
	m.set_hour(float(spec[2]))


func _report(label: String, values: Array) -> void:
	var s: Array = values.duplicate()
	s.sort()
	if s.is_empty():
		return
	print("FPS market %-13s frames %d  median %.1f ms (%d fps)  p99 %.1f ms  worst %.1f ms" % [label, s.size(), s[s.size() / 2],
		int(1000.0 / maxf(0.1, s[s.size() / 2])), s[int(s.size() * 0.99)], s[-1]])
