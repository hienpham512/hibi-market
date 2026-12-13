extends SceneTree
## D541: the owner's ambience files are picked up (put stand-ins in the TEST COPY only: a farm day and night bed, a
## farm day_ one-shot, weather/rain.ogg; see assets/audio/ambience/README.md).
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
	if frame == 60:
		pl.switch_to(&"farm")
		root.get_node("GameClock").set_dev_hour(10.0)
		load("res://src/world/weather/weather.gd").set_dev(self, 0, false)
	if frame == 400:
		var ga = pl.find_children("*", "Node", true, false).filter(func(n): return n.get_script() != null and String(n.get_script().resource_path).ends_with("game_audio.gd"))
		print("AMB day ambient=", root.get_node("Audio").current_ambient, " shots=", ga[0]._one_shots("farm", "day") if not ga.is_empty() else "no GameAudio")
		load("res://src/world/weather/weather.gd").set_dev(self, 2, true)
		root.get_node("GameClock").set_dev_hour(21.0)
	if frame == 700:
		var ga = pl.find_children("*", "Node", true, false).filter(func(n): return n.get_script() != null and String(n.get_script().resource_path).ends_with("game_audio.gd"))
		print("AMB night ambient=", root.get_node("Audio").current_ambient, " weather=", ga[0]._weather_path if not ga.is_empty() else "")
		pl.switch_to(&"market")
	if frame == 900:
		print("AMB market (no bed) ambient=", root.get_node("Audio").current_ambient)
	return frame >= 905
