extends SceneTree
## D686: the owner's two crashes, on a COPY of their save (user://perf_saves/): the "?" of the day's challenges, and
## Place in the farmhouse's build mode. Prints each step, so the last one printed is where it stops.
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
	if frame > 60:
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.finished.emit()
				n.queue_free()
	if frame == 200:
		print("PROBE story over: ", pl.game.story_seen.has(-1), " day orders: ", pl.game.day_orders.get("tasks", []).size())
		print("PROBE hint")
		pl.hud.hint_pressed.emit()
		print("PROBE hint done")
	if frame == 260:
		print("PROBE farmhouse")
		pl.switch_to(&"farm")
	if frame == 360:
		pl.play.open_farmhouse(pl.places[&"farm"])
		print("PROBE farmhouse open")
	if frame == 420:
		var it = pl.play._interior
		print("PROBE interior ", it != null)
		if it != null:
			it.start_build()
			print("PROBE build started")
			it.open_place()
			print("PROBE place opened")
	if frame == 470:
		var it2 = pl.play._interior
		if it2 != null:
			var pieces = load("res://src/features/farm/house_rules.gd").FURNITURE.keys()
			print("PROBE take ", pieces[0])
			pl.play.close_window()
			it2._take(String(pieces[0]), "")
			print("PROBE taken")
			it2._click_held()
			print("PROBE set down")
	if frame == 540:
		print("PROBE done")
		return true
	return false
