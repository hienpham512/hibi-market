extends SceneTree
## A/B frame costs on a COPY of the owner's save (user://perf_saves/): in one run, each suspect switched off and on
## every 3 s (four times each way), so the Mac warming up weighs on both sides alike; the median frame with it on and
## off. 2560 x 1440 window, uncapped.  Godot --path <copy> -s tools/smoke/ab_fps.gd -- --keep-speed [--farm]

const TESTS: Array[String] = ["ssao_back", "oldscale"]
const PHASE: float = 3.0

var frame: int = 0
var ti: int = 0
var phase: int = 0
var t: float = 0.0
var on_d: Array = []
var off_d: Array = []
var saved: Dictionary = {}
var t0: Vector3


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _median(a: Array) -> float:
	var s: Array = a.duplicate()
	s.sort()
	return s[s.size() / 2] if not s.is_empty() else 0.0


func _toggle(test: String, on: bool) -> void:
	if test == "oldscale":  # (on: the old 75% of the window; off: D399's budget)
		root.get_viewport().scaling_3d_scale = 0.75 if on else 0.625
		return
	if test == "ssao_back":  # (on: SSAO as before D400; off: D400's Medium without it)
		for n: Node in root.find_children("*", "WorldEnvironment", true, false):
			if (n as WorldEnvironment).environment != null:
				(n as WorldEnvironment).environment.ssao_enabled = on
		return
	if test == "softmedium":  # (on: the old soft-shadow filter on Medium; off: SOFT_LOW)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if on else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
		return
	for n: Node in root.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		var file: String = sc.resource_path.get_file() if sc != null else ""
		match test:
			"pondlife":
				if file == "pond_life.gd":
					n.set_process(on)
			"lotus":
				if n is Node3D and n.scene_file_path.contains("lotus_cluster"):
					(n as Node3D).visible = on
			"grass":
				if n is MultiMeshInstance3D:
					(n as MultiMeshInstance3D).visible = on
			"shadows":
				if n is DirectionalLight3D:
					(n as DirectionalLight3D).shadow_enabled = on if on == false else saved.get(n, true)
			"animals":
				if n is Node3D and n.scene_file_path.contains("/animals/"):
					(n as Node3D).visible = on
			"people":
				if file == "market_character.gd":
					(n as Node3D).visible = on
		if n is WorldEnvironment and (n as WorldEnvironment).environment != null:
			var env: Environment = (n as WorldEnvironment).environment
			var key: String = test + str(n.get_instance_id())
			if not saved.has(key):
				saved[key] = {"ssao": env.ssao_enabled, "ssil": env.ssil_enabled, "glow": env.glow_enabled, "fog": env.fog_enabled}.get(test, false)
			var was: bool = saved[key]
			match test:
				"ssao":
					env.ssao_enabled = was and on
				"ssil":
					env.ssil_enabled = was and on
				"glow":
					env.glow_enabled = was and on
				"fog":
					env.fog_enabled = was and on


func _process(delta: float) -> bool:
	frame += 1
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if frame == 5:
		DisplayServer.window_set_size(Vector2i(2560, 1440))
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 200 and Array(OS.get_cmdline_user_args()).has("--farm"):
		pl.switch_to(&"farm")
	if frame < 420:
		return false
	var place = pl.places[pl.current]
	if frame == 420:
		t0 = place.camera.target_position
		print("AB in %s, 3D scale %.3f" % [pl.current, root.get_viewport().scaling_3d_scale])
		_toggle(TESTS[0], true)
	t += delta
	place.camera.target_position = t0 + Vector3(cos(frame * 0.004), 0, sin(frame * 0.004)) * 3.0
	var on: bool = phase % 2 == 0
	if t > 0.5:  # (half a second to settle after each switch)
		(on_d if on else off_d).append(delta * 1000.0)
	if t >= PHASE:
		t = 0.0
		phase += 1
		if phase >= 8:
			var a: float = _median(on_d)
			var b: float = _median(off_d)
			print("AB %-9s on %5.1f ms   off %5.1f ms   saves %5.1f ms" % [TESTS[ti], a, b, a - b])
			_toggle(TESTS[ti], true)
			on_d = []
			off_d = []
			phase = 0
			ti += 1
			if ti >= TESTS.size():
				return true
			_toggle(TESTS[ti], true)
		else:
			_toggle(TESTS[ti], phase % 2 == 0)
	return false
