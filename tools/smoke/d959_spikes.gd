extends SceneTree
## D959: the market's remaining hitches, on a COPY of the owner's save: every frame's time, its script (process) time,
## the render's CPU time, draw calls and how many nodes came or went; the frames over 25 ms printed with the frames
## around them, so what they share shows. -- --place=farm
var frame: int = 0
var pl
var place: StringName = &"market"
var rows: Array = []
var last_nodes: int = 0
var t: float = 0.0
var added: Dictionary = {}  # frame -> names of nodes added


func _on_added(n: Node) -> void:
	var f: int = frame
	var key: String = n.get_class() + ("(" + String(n.get_script().resource_path).get_file() + ")" if n.get_script() != null else "") + ":" + String(n.name).rstrip("0123456789@").left(20)
	if not added.has(f):
		added[f] = {}
	added[f][key] = int((added[f] as Dictionary).get(key, 0)) + 1


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--place="):
			place = StringName(a.trim_prefix("--place="))
	change_scene_to_file("res://src/features/places/places.tscn")
	node_added.connect(_on_added)


func _process(d: float) -> bool:
	frame += 1
	Engine.max_fps = 0
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60 and pl.current != place:
		pl.switch_to(place)
	if frame == 100:
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	if frame < 400:
		return false
	t += d
	var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	rows.append([frame, d * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), nodes - last_nodes,
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])
	last_nodes = nodes
	if t < 60.0:
		return false
	for r0 in rows:
		if int(r0[5]) > 20 and added.has(r0[0]):
			var top: Array = []
			for kk in added[r0[0]]:
				top.append([int(added[r0[0]][kk]), kk])
			top.sort_custom(func(a, b): return a[0] > b[0])
			print("BURST f%d %.1f ms nodes %+d  %s" % [r0[0], r0[1], r0[5], str(top.slice(0, 8))])
	var spikes: int = 0
	for i in rows.size():
		if rows[i][1] > 25.0 and spikes < 25:
			spikes += 1
			for k in range(maxi(0, i - 1), mini(rows.size(), i + 2)):
				var r: Array = rows[k]
				if added.has(r[0]):
					print("ADDED f%d %s" % [r[0], str(added[r[0]])])
				print("SPIKE%s f%d  %.1f ms  script %.1f  render cpu %.1f  draws %d  nodes %+d  vram %d MB" % ["*" if k == i else " ",
					r[0], r[1], r[2], r[3], r[4], r[5], r[6]])
			print("SPIKE --")
	return true
