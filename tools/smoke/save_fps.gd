extends SceneTree
## Frame times on the owner's own game (a COPY of the save in user://perf_saves/, never the real one): continue, then
## 10 s where the camera was left, 10 s in the other place, panning a little; with triangles and draw calls.
##   cp "<user dir>/saves/main.json" "<user dir>/perf_saves/";  Godot --path <copy> -s tools/smoke/save_fps.gd -- --keep-speed

var frame: int = 0
var t: float = 0.0
var stage: int = 0
var deltas: Array = []
var proc: Array = []
var prims: float = 0.0
var calls: float = 0.0
var t0: Vector3


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(delta: float) -> bool:
	frame += 1
	Engine.max_fps = 0  # (the game sets its cap again on continue: off for the measure)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for a: String in OS.get_cmdline_user_args():  # (--scale=0.25: the 3D drawn at a quarter: is it the GPU?)
		if a.begins_with("--lod=") and frame > 100:
			root.get_viewport().mesh_lod_threshold = float(a.trim_prefix("--lod="))
		if a.begins_with("--scale="):
			root.get_viewport().scaling_3d_scale = float(a.trim_prefix("--scale="))
		if a.begins_with("--window="):
			var wh: PackedStringArray = a.trim_prefix("--window=").split("x")
			if frame == 5:
				DisplayServer.window_set_size(Vector2i(int(wh[0]), int(wh[1])))
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 400:
		return false
	var place = pl.places[pl.current] if "current" in pl else null
	if frame == 395:  # (experiments: --off=pondlife,lotus,grass,shadows,ssao,ssil,glow,fog,sdfgi,volumetric)
		for a: String in OS.get_cmdline_user_args():
			if a.begins_with("--off="):
				_switch_off(a.trim_prefix("--off=").split(","))
	if frame == 400:
		print("SAVEFPS in ", pl.current, "  window ", root.get_viewport().get_visible_rect().size, "  render scale ", root.get_viewport().scaling_3d_scale)
		t0 = place.camera.target_position
	t += delta
	place.camera.target_position = t0 + Vector3(cos(t * 0.4), 0, sin(t * 0.4)) * 3.0
	if t > 2.0:
		deltas.append(delta * 1000.0)
		proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		prims = maxf(prims, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		calls = maxf(calls, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if t >= 12.0:
		var s: Array = deltas.duplicate()
		s.sort()
		print("SAVEFPS %-8s median %.1f ms (%d fps)  p99 %.1f ms  worst %.1f  triangles %.0fk  draw calls %.0f  objects %.0f  nodes %d" % [
			pl.current, s[s.size() / 2], int(1000.0 / s[s.size() / 2]), s[int(s.size() * 0.99)], s[-1], prims / 1000.0, calls,
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		proc.sort()
		print("SAVEFPS scripts (process) median %.1f ms  p99 %.1f ms" % [proc[proc.size() / 2], proc[int(proc.size() * 0.99)]])
		proc = []
		print("SAVEFPS last process %.1f ms  physics %.1f ms  video mem %.0f MB" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6])
		stage += 1
		if stage >= 2:
			return true
		pl.switch_to(&"farm" if pl.current == &"market" else &"market")
		frame = 300
		t = 0.0
		deltas = []
		prims = 0.0
		calls = 0.0
	return false


func _switch_off(what: PackedStringArray) -> void:
	for n: Node in root.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		var file: String = sc.resource_path.get_file() if sc != null else ""
		if what.has("pondlife") and file == "pond_life.gd":
			n.set_process(false)
		if what.has("lotus") and n is Node3D and n.scene_file_path.contains("lotus_cluster"):
			(n as Node3D).visible = false
		if what.has("grass") and n is MultiMeshInstance3D:
			(n as MultiMeshInstance3D).visible = false
		if what.has("shadows") and n is DirectionalLight3D:
			(n as DirectionalLight3D).shadow_enabled = false
		if n is WorldEnvironment and (n as WorldEnvironment).environment != null:
			var env: Environment = (n as WorldEnvironment).environment
			if what.has("ssao"):
				env.ssao_enabled = false
			if what.has("ssil"):
				env.ssil_enabled = false
			if what.has("glow"):
				env.glow_enabled = false
			if what.has("fog"):
				env.fog_enabled = false
			if what.has("volumetric"):
				env.volumetric_fog_enabled = false
			if what.has("sdfgi"):
				env.sdfgi_enabled = false
	print("SAVEFPS off: ", ",".join(what))
