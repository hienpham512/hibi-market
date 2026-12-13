extends SceneTree
## D544: the market's daytime chatter: which lines are said, by whom, and never two voices at once (a COPY of the
## owner's save in user://perf_saves/).
var frame: int = 0
var pl
var heard: Array = []
var last: Object = null
var overlap: int = 0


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
	if frame == 60:
		pl.switch_to(&"market")
		root.get_node("GameClock").set_dev_hour(12.0)
		load("res://src/world/weather/weather.gd").set_dev(self, 0, false)
	if frame > 200:
		var voices: int = 0
		for p in root.find_children("*", "AudioStreamPlayer3D", true, false):
			var path: String = p.stream.resource_path if p.stream != null else ""
			if p.playing and path.contains("/voice/"):
				voices += 1
				if p != last:
					last = p
					heard.append(path.get_base_dir().get_file() + "/" + path.get_file().get_basename())
		if voices > 1:
			overlap += 1
	if frame == 5000:
		print("CHAT lines ", heard.size(), " overlapping frames ", overlap)
		print("CHAT ", heard)
	return frame >= 5000
