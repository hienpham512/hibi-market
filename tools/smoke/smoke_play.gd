extends SceneTree
## D240: a short real-time play in a window (run by tools/smoke_play.sh): a new game, the market with the camera
## panning, then the farm. The shell script fails on any error the game logs on the way. It also prints the frame
## times. Untyped on purpose: a -s script can't name the game's classes.

const SECONDS_PER_PLACE: float = 20.0

var frame: int = 0
var t: float = 0.0
var t0: Vector3
var deltas: Array = []
var stage: int = 0


func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.get_node("SaveSystem").save_dir = "user://test_saves_smoke/"  # (polish-03: never the player's own save)
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(delta: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30:
		if pl.title != null:
			pl.title.queue_free()
		pl.game.tutorial_active = false
		pl.switch_to(&"market")
		print("SMOKE market")
	if frame < 300:
		return false
	t += delta
	var p = pl.places[pl.current]
	if stage == 0:
		stage = 1
		t0 = p.camera.target_position
	var a: float = t * 0.7
	p.camera.target_position = t0 + Vector3(cos(a), 0, sin(a)) * 22.0
	if stage == 1 and t >= SECONDS_PER_PLACE:
		stage = 2
		pl.switch_to(&"farm")
		print("SMOKE farm")
	elif stage == 2 and t >= SECONDS_PER_PLACE + 3.0:
		stage = 3
		t0 = pl.places[&"farm"].camera.target_position
	elif stage == 3 and t >= SECONDS_PER_PLACE * 2.0 + 3.0:
		stage = 4  # (polish-01 item 26: the forest too, its own frame times)
		_report("", deltas)
		pl.switch_to(&"forest")
		print("SMOKE forest")
	elif stage == 4 and t >= SECONDS_PER_PLACE * 2.0 + 6.0:
		stage = 5
		t0 = pl.places[&"forest"].camera.target_position
	if stage == 1 or stage == 3:
		deltas.append(delta * 1000.0)
	elif stage == 5:
		forest_deltas.append(delta * 1000.0)
	if t >= SECONDS_PER_PLACE * 3.0 + 6.0:
		_report("(forest) ", forest_deltas)
		print("SMOKE done")
		return true
	return false


var forest_deltas: Array = []


func _report(label: String, values: Array) -> void:
	var s: Array = values.duplicate()
	s.sort()
	if s.is_empty():
		return
	print("SMOKE frames %s%d  median %.1f ms  p99 %.1f ms  worst %.1f ms  over 40 ms: %d" % [label, s.size(), s[s.size() / 2],
		s[int(s.size() * 0.99)], s[-1], values.filter(func(d: float) -> bool: return d > 40.0).size()])
