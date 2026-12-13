extends SceneTree
## Which scripts cost the frame, on a COPY of the owner's save (user://perf_saves/): continue; then for each script
## with nodes processing every frame, those nodes held for a moment and the frame's script time measured; the drop
## is that script's cost. The market, then the farm.  Godot --path <copy> -s tools/smoke/script_cost.gd -- --keep-speed

var frame: int = 0
var stage: int = 0
var classes: Array = []
var ci: int = -1
var samples: Array = []
var base: float = 0.0
var held: Array = []
var results: Array = []


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _median(a: Array) -> float:
	var s: Array = a.duplicate()
	s.sort()
	return s[s.size() / 2] if not s.is_empty() else 0.0


func _key(n: Node) -> String:
	var sc: Script = n.get_script()
	return sc.resource_path.get_file() if sc != null else n.get_class()


func _collect() -> void:
	var counts: Dictionary = {}
	for n: Node in root.find_children("*", "", true, false):
		if n.is_processing() or n.is_physics_processing():
			var k: String = _key(n)
			counts[k] = int(counts.get(k, 0)) + 1
	classes = counts.keys()
	classes.sort_custom(func(a, b) -> bool: return counts[a] > counts[b])
	print("COST %s: %d scripts processing: %s" % [current_scene.current, classes.size(), ", ".join(classes.slice(0, 40).map(func(k) -> String: return "%s x%d" % [k, counts[k]]))])


func _process(_delta: float) -> bool:
	frame += 1
	Engine.max_fps = 0
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 400:
		return false
	samples.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	if samples.size() < 90:
		return false
	var m: float = _median(samples)
	samples = []
	if ci < 0:
		base = m
		_collect()
		print("COST %s: scripts %.1f ms a frame (median)" % [pl.current, base])
	else:
		results.append([classes[ci], base - m])
		for n in held:
			if is_instance_valid(n):
				n.set_process(true)
	held = []
	ci += 1
	if ci < classes.size():
		for n: Node in root.find_children("*", "", true, false):
			if n.is_processing() and _key(n) == classes[ci] and n != current_scene:
				n.set_process(false)
				held.append(n)
		return false
	results.sort_custom(func(a, b) -> bool: return a[1] > b[1])
	for r in results.slice(0, 15):
		print("COST %s   %-40s %5.2f ms" % [pl.current, r[0], r[1]])
	stage += 1
	if stage >= 2:
		return true
	pl.switch_to(&"farm" if pl.current == &"market" else &"market")
	frame = 300
	ci = -1
	results = []
	return false
