extends SceneTree
## The pause on Continue (a COPY of the owner's save in user://perf_saves/): each frame's time from the title through
## the first seconds of play, how long Continue's own call took, and how long the start took (D461's loading screen,
## until the world is built).
var frame: int = 0
var pl
var last: int = 0
var log_frames: Array = []
var start_frame: int = -1


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


var boot_ms: int = -1


func _process(_delta: float) -> bool:
	frame += 1
	if boot_ms < 0 and current_scene != null and "loaded" in current_scene and current_scene.loaded:
		boot_ms = Time.get_ticks_msec()
		print("CONTINUE start took %.1f s" % (boot_ms / 1000.0))
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var now: int = Time.get_ticks_usec()
	var d: float = (now - last) / 1000.0
	last = now
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if start_frame >= 0 and frame - start_frame <= 240:
		log_frames.append("%d:%.0f" % [frame - start_frame, d])
	if frame == 120 and pl.title != null:
		print("CONTINUE first place: ", pl.current)
		start_frame = frame
		var t0: int = Time.get_ticks_usec()
		pl.title.continue_pressed.emit()
		print("CONTINUE call took %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	if start_frame >= 0 and frame - start_frame > 240:
		print("CONTINUE frames (ms) ", log_frames.filter(func(s: String) -> bool: return float(s.split(":")[1]) > 20.0))
		return true
	return false
