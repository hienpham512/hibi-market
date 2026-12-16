extends SceneTree
## D960: how long a COPY of the owner's save takes from start to play (the loading screen gone): ms.
var t0: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	t0 = Time.get_ticks_msec()
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	var pl = current_scene
	if pl != null and "places" in pl and pl.loaded:
		print("LOADTIME %d ms" % (Time.get_ticks_msec() - t0))
		return true
	return false
