extends SceneTree
## D456: the renderer's own CPU and GPU time per frame in each place, and the whole frame (a COPY of the save).
var frame: int = 0
var pl
var cpu: Array = []
var gpu: Array = []
var whole: Array = []
var last: int = 0
var place_i: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _med(a: Array) -> float:
	var s: Array = a.duplicate()
	s.sort()
	return s[s.size() / 2] if not s.is_empty() else 0.0


func _process(_d: float) -> bool:
	frame += 1
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	var vp: RID = root.get_viewport_rid()
	if frame == 10:
		RenderingServer.viewport_set_measure_render_time(vp, true)
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		pl.switch_to(&"market")
	var now: int = Time.get_ticks_usec()
	if frame > 300 and frame < 900 or frame > 1200 and frame < 1800:
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		whole.append((now - last) / 1000.0)
	last = now
	if frame == 900 or frame == 1800:
		print("RENDER %s frame %.1f ms  render cpu %.1f ms  gpu %.1f ms  scripts+rest ≈ %.1f ms" % [pl.current, _med(whole), _med(cpu), _med(gpu),
			_med(whole) - _med(cpu)])
		cpu = []
		gpu = []
		whole = []
		if frame == 900:
			pl.switch_to(&"farm")
		else:
			return true
	return false
