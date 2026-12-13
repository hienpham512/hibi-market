extends SceneTree
## Where the frame goes on the owner's game (a COPY of the save, user://perf_saves/): per script, the process time saved
## when its nodes stop processing for a moment; and what is drawn (meshes, lights, shadows, particles, labels).
##   Godot --path <copy> --resolution 1600x900 -s tools/smoke/perf_breakdown.gd -- --keep-speed [--place=farm]

var frame: int = 0
var pl
var groups: Array = []  # [file, nodes]
var gi: int = -1
var base: float = 0.0
var acc: Array = []
var phase: int = 0
var place: StringName = &"market"


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--place="):
			place = StringName(a.trim_prefix("--place="))


var _last_us: int = 0


func _proc_ms() -> float:  # (the real frame time: scripts and drawing)
	var now: int = Time.get_ticks_usec()
	var d: float = (now - _last_us) / 1000.0
	_last_us = now
	return d


func _census() -> void:
	var by: Dictionary = {}
	var kinds: Dictionary = {}
	for n in root.find_children("*", "", true, false):
		var cls: String = n.get_class()
		kinds[cls] = int(kinds.get(cls, 0)) + 1
		var sc: Script = n.get_script()
		if sc != null and (n.is_processing() or n.is_physics_processing()):
			var f: String = sc.resource_path.get_file()
			if not by.has(f):
				by[f] = []
			by[f].append(n)
	for f in by:
		groups.append([f, by[f]])
	groups.sort_custom(func(a, b): return a[1].size() > b[1].size())
	groups = groups.slice(0, 8)
	var vis: Dictionary = {"[hide] pond models": [], "[hide] omni lights": [], "[hide] label3d": [], "[hide] particles": [],
		"[hide] characters": [], "[hide] multimesh": [], "[hide] decorations": []}
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null and n.get_script().resource_path.get_file() == "pond_life.gd":
			vis["[hide] pond models"].append(n.get_parent())
		if n is OmniLight3D:
			vis["[hide] omni lights"].append(n)
		if n is Label3D:
			vis["[hide] label3d"].append(n)
		if n is GPUParticles3D or n is CPUParticles3D:
			vis["[hide] particles"].append(n)
		if n is MarketCharacter:
			vis["[hide] characters"].append(n)
		if n is MultiMeshInstance3D:
			vis["[hide] multimesh"].append(n)
	var world = pl.places[place].get("world")
	if world != null and "nodes" in world:
		for uid in world.nodes:
			var nd = world.nodes[uid]
			if is_instance_valid(nd):
				vis["[hide] decorations"].append(nd)
	for k in vis:
		groups.append([k, vis[k]])
	var shadow_lights: int = 0
	var lights: int = 0
	for n in root.find_children("*", "Light3D", true, false):
		if (n as Light3D).is_visible_in_tree():
			lights += 1
			shadow_lights += 1 if (n as Light3D).shadow_enabled else 0
	print("PERF %s nodes %d  lights %d (shadowed %d)" % [place, root.find_children("*", "", true, false).size(), lights, shadow_lights])
	for k in ["MeshInstance3D", "MultiMeshInstance3D", "Label3D", "Sprite3D", "GPUParticles3D", "CPUParticles3D", "OmniLight3D", "SpotLight3D", "AnimationPlayer", "Skeleton3D", "AnimationTree"]:
		print("PERF count %-20s %d" % [k, int(kinds.get(k, 0))])
	print("PERF processing scripts:")
	for g in groups.slice(0, 25):
		print("PERF   %-32s %d" % [g[0], g[1].size()])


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
	if frame == 400:
		_census()
		acc = []
	if frame > 400 and frame <= 520:
		acc.append(_proc_ms())
	if frame == 520:
		acc.sort()
		base = acc[acc.size() / 2]
		print("PERF base frame median %.2f ms  fps %d" % [base, Engine.get_frames_per_second()])
		gi = 0
		phase = 0
	if gi >= 0 and gi < groups.size() and frame > 520:
		var g = groups[gi]
		if phase == 0:
			for n in g[1]:
				if is_instance_valid(n):
					if String(g[0]).begins_with("[hide]"):
						n.visible = false
					else:
						n.set_process(false)
						n.set_physics_process(false)
			acc = []
			phase = 1
		elif phase < 30:
			phase += 1
		elif phase < 90:
			acc.append(_proc_ms())
			phase += 1
		else:
			acc.sort()
			var m: float = acc[acc.size() / 2]
			print("PERF off %-32s x%-4d saves %.2f ms" % [g[0], g[1].size(), base - m])
			for n in g[1]:
				if is_instance_valid(n):
					if String(g[0]).begins_with("[hide]"):
						n.visible = true
					else:
						n.set_process(true)
						n.set_physics_process(true)
			gi += 1
			phase = 0
	if gi >= groups.size():
		return true
	return false
