extends SceneTree
## D953: what parts of a place cost the GPU, on a COPY of the owner's save: the viewport's measured GPU and CPU render
## time with everything, and with each part hidden, the two taken in turn (on, off, on, off…) so a slow drift cancels.
##   -- --place=farm  --keep-speed
var frame: int = 0
var pl
var place: StringName = &"market"
var parts: Array = ["scale50", "shadow", "glow", "ssao", "ssil", "volumetric", "fog", "lights", "particles", "labels",
	"characters", "RiverLife", "Building_p", "MarketWorld", "Ground", "Terrain", "Water"]
var at: int = 0
var on_gpu: Array = []
var off_gpu: Array = []
var on_cpu: Array = []
var off_cpu: Array = []
var hidden: Array = []
var undo: Callable
var _frame_ms: float = 0.0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--place="):
			place = StringName(a.trim_prefix("--place="))
		if a.begins_with("--only="):
			parts = Array(a.trim_prefix("--only=").split(","))
	change_scene_to_file("res://src/features/places/places.tscn")


func _env() -> Environment:
	var we: WorldEnvironment = null
	for n in root.find_children("*", "WorldEnvironment", true, false):
		we = n
	return we.environment if we != null else null


## Turns a part off; returns how to turn it back on.
func _off(name: String) -> Callable:
	var p = pl.places[place]
	var env: Environment = _env()
	match name:
		"shadow":
			var lights: Array = []
			for l in p.find_children("*", "DirectionalLight3D", true, false):
				if l.shadow_enabled:
					l.shadow_enabled = false
					lights.append(l)
			return func(): for l in lights: l.shadow_enabled = true
		"scale50":
			var vp: Viewport = root.get_viewport()
			var was_s: float = vp.scaling_3d_scale
			vp.scaling_3d_scale = was_s * 0.5
			return func(): vp.scaling_3d_scale = was_s
		"glow", "ssao", "ssil", "sdfgi", "ssr", "volumetric", "fog":
			if env == null:
				return func(): pass
			var prop: String = {"glow": "glow_enabled", "ssao": "ssao_enabled", "sdfgi": "sdfgi_enabled", "ssr": "ssr_enabled",
				"volumetric": "volumetric_fog_enabled", "ssil": "ssil_enabled", "fog": "fog_enabled"}[name]
			var was: bool = env.get(prop)
			env.set(prop, false)
			return func(): env.set(prop, was)
	var nodes: Array = []
	match name:
		"characters":
			nodes = p.find_children("*", "MarketCharacter", true, false)
		"labels":
			nodes = p.find_children("*", "Label3D", true, false) + p.find_children("*", "Sprite3D", true, false)
		"lights":
			nodes = p.find_children("*", "OmniLight3D", true, false)
		"particles":
			nodes = p.find_children("*", "GPUParticles3D", true, false) + p.find_children("*", "CPUParticles3D", true, false)
		_:
			nodes = p.find_children(name + "*", "", true, false)
	var off: Array = []
	for n in nodes:
		if n is Node3D and n.visible:
			n.visible = false
			off.append(n)
	return func():
		for n in off:
			if is_instance_valid(n):
				n.visible = true


func _med(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var b: Array = a.duplicate()
	b.sort()
	return b[b.size() / 2]


func _process(_d: float) -> bool:
	_frame_ms = _d * 1000.0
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
	# each part: 8 rounds of 30 frames on, 30 frames off (the first 10 of each dropped)
	var k: int = frame - 400
	var per: int = 8 * 60
	var step: int = k / per
	if step >= parts.size():
		return true
	var in_step: int = k % per
	var round_k: int = in_step % 60
	var is_off: bool = round_k >= 30
	if in_step == 0:
		on_gpu.clear(); off_gpu.clear(); on_cpu.clear(); off_cpu.clear()
	if round_k == 0 and undo.is_valid():
		undo.call()
		undo = Callable()
	if round_k == 30:
		undo = _off(String(parts[step]))
	if (round_k % 30) >= 10:
		var vp: RID = root.get_viewport_rid()
		var g: float = _frame_ms
		var c: float = RenderingServer.viewport_get_measured_render_time_cpu(vp)
		(off_gpu if is_off else on_gpu).append(g)
		(off_cpu if is_off else on_cpu).append(c)
	if in_step == per - 1:
		if undo.is_valid():
			undo.call()
			undo = Callable()
		print("COST %-12s frame %.2f -> %.2f ms (saves %.2f)   CPU render %.2f -> %.2f ms (saves %.2f)" % [parts[step],
			_med(on_gpu), _med(off_gpu), _med(on_gpu) - _med(off_gpu), _med(on_cpu), _med(off_cpu), _med(on_cpu) - _med(off_cpu)])
	return false
