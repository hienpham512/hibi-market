extends SceneTree
## Hitches on the owner's game (a COPY of the save): 30 s in a place, the frames over 25 ms and 50 ms, the worst, and
## what the game was doing then (timed with Time.get_ticks_usec around the frame). --place=farm|market
var frame: int = 0
var pl
var place: StringName = &"market"
var last: int = 0
var times: Array = []
var big: Array = []


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--place="):
			place = StringName(a.trim_prefix("--place="))


func _process(_delta: float) -> bool:
	frame += 1
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60 and place != pl.current:
		pl.switch_to(place)
	if frame == 300 and OS.get_cmdline_user_args().has("--store"):
		pl.play.open_farm_store(0)  # (a big window open: its refresh every half second)
	var now: int = Time.get_ticks_usec()
	if frame > 400:
		var d: float = (now - last) / 1000.0
		times.append(d)
		if d > 25.0:
			big.append([frame, d])
	last = now
	if frame > 400 and times.size() >= 2400:
		var s: Array = times.duplicate()
		s.sort()
		var over25: int = s.filter(func(x): return x > 25.0).size()
		var over50: int = s.filter(func(x): return x > 50.0).size()
		print("SPIKES %s frames %d median %.1f p95 %.1f p99 %.1f worst %.1f  >25ms %d  >50ms %d" % [place, s.size(), s[s.size() / 2],
			s[int(s.size() * 0.95)], s[int(s.size() * 0.99)], s[-1], over25, over50])
		var gaps: Array = []
		for i in range(1, big.size()):
			gaps.append(big[i][0] - big[i - 1][0])
		print("SPIKES at frames ", big.slice(0, 30).map(func(b): return "%d:%.0f" % [b[0], b[1]]))
		return true
	return false
