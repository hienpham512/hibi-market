extends SceneTree
## D575: frame times in the market's build mode: idle, a stall chosen, a stall being moved (a COPY of the owner's save
## in user://perf_saves/).
var frame: int = 0
var pl
var uid: String
var stage: String = ""
var times: Dictionary = {}
var last: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	var now: int = Time.get_ticks_usec()
	if stage != "" and last > 0:
		(times.get_or_add(stage, []) as Array).append((now - last) / 1000.0)
	last = now
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		pl.switch_to(&"market")
	var m = pl.places.get(&"market")
	if frame == 220:
		for p in pl.game.market_pieces:
			var d = load("res://src/features/market_build/market_grid.gd").piece_data(StringName(String(p.id)))
			if d != null and int(d.category) == 3:
				uid = String(p.uid)
				break
		var n: Node3D = m.world.nodes.get(uid)
		if n != null:
			m.camera.target_position = n.global_position
		m.camera.target_zoom = 0.3
	if frame == 300:
		stage = "playing"
	if frame == 420:
		pl.play.builder.toggle()
		stage = "build idle"
	if frame == 540:
		pl.play.builder._choose(uid)
		stage = "chosen"
	if frame == 660:
		pl.play.builder._start_move(uid)
		stage = "moving"
	if frame == 780:
		stage = ""
		for k in ["playing", "build idle", "chosen", "moving"]:
			var a: Array = times.get(k, [])
			a.sort()
			if not a.is_empty():
				print("LAG %-10s median %.1f ms  p90 %.1f ms" % [k, a[a.size() / 2], a[int(a.size() * 0.9)]])
		return true
	return false
