extends SceneTree
## D959: a customer's first frames, on a COPY of the owner's save: a customer spawned every 90 frames, the next three
## frames' times; then the same with the new one kept hidden (is it the drawing or the work?), then with its
## animation tree held (is it the first animation pass?).
var frame: int = 0
var pl
var mode: int = 0  # 0 drawn, 1 hidden, 2 animation off
var log: Array = []
var c: Node3D
var k: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(d: float) -> bool:
	frame += 1
	Engine.max_fps = 0
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 400:
		return false
	var m = pl.places[&"market"]
	var f: int = (frame - 400) % 90
	if f == 0:
		if k >= 18:
			for mm in 3:
				var rowz: Array = log.filter(func(r): return r[0] == mm)
				var s1: Array = rowz.map(func(r): return r[1])
				var s2: Array = rowz.map(func(r): return r[2])
				s1.sort()
				s2.sort()
				print("FIRST %s  next frame median %.1f ms (worst %.1f)   the one after %.1f" % [["drawn", "hidden", "no animation"][mm],
					s1[s1.size() / 2], s1.back(), s2[s2.size() / 2]])
			return true
		mode = k / 6
		var prof = m.visitors.profiles[(k * 7) % m.visitors.profiles.size()]
		c = m.visitors.spawn(prof)
		if c != null and mode == 1:
			c.visible = false
		if c != null and mode == 2:
			for at in c.find_children("*", "AnimationTree", true, false):
				at.active = false
		log.append([mode, 0.0, 0.0])
		k += 1
	elif f == 1:
		log[-1][1] = d * 1000.0
	elif f == 2:
		log[-1][2] = d * 1000.0
	return false
