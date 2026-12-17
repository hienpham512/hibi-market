extends SceneTree
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 100:
		pl.switch_to(&"market")
	if frame == 250:
		var m = pl.places[&"market"]
		for b in m.layout.pieces:
			if b.has_meta(&"seats_local"):
				var before: Array = m.visitors._bench_seats(b)
				var node: Node3D = b.get_meta(&"seats_model")
				node.global_position += Vector3(3, 0, 0)
				var after: Array = m.visitors._bench_seats(b)
				print("SEAT moved by ", ((after[0] as Vector3) - (before[0] as Vector3)).snapped(Vector3.ONE * 0.01))
				break
		return true
	return false
