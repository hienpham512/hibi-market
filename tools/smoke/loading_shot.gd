extends SceneTree
## D461: pictures of the loading screen while it loads (docs/screenshots/loading_*.png, local only), on a COPY of the
## owner's save (user://perf_saves/).
var frame: int = 0
var shots: int = 0
var last_ms: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("loaded" in pl):
		return false
	var now: int = Time.get_ticks_msec()
	if not pl.loaded and now - last_ms > 1200 and frame > 5:
		last_ms = now
		var img: Image = root.get_texture().get_image()
		img.save_png("res://docs/screenshots/loading_%d.png" % shots)
		shots += 1
	if pl.loaded:
		return true
	return false
