extends SceneTree
## D953: does the game grow while it runs? On a COPY of the owner's save, the market for a few minutes: every 10 s the
## frame (vsync off), nodes, objects, draw calls, and the node types that grew the most since the last line.
var frame: int = 0
var pl
var times: Array = []
var last: Dictionary = {}
var t: float = 0.0
var mark: float = 10.0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _census() -> Dictionary:
	var out: Dictionary = {}
	for n in root.find_children("*", "", true, false):
		var key: String = n.get_class()
		var s = n.get_script()
		if s != null:
			key = String(s.resource_path).get_file()
		out[key] = int(out.get(key, 0)) + 1
	return out


func _process(d: float) -> bool:
	frame += 1
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 200:
		return false
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	t += d
	times.append(d * 1000.0)
	if t >= mark:
		mark += 10.0
		times.sort()
		var c: Dictionary = _census()
		var grew: Array = []
		for k in c:
			var dn: int = int(c[k]) - int(last.get(k, 0))
			if dn > 5 and not last.is_empty():
				grew.append([dn, k])
		grew.sort_custom(func(a, b): return a[0] > b[0])
		print("GROW t=%3ds median %.2f ms p95 %.2f  nodes %d objects %d draws %d  grew %s" % [int(t), times[times.size() / 2],
			times[int(times.size() * 0.95)], Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), str(grew.slice(0, 6))])
		last = c
		times.clear()
	return t > 180.0
