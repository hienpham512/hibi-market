extends SceneTree
## D1088: the gatherers stop while the game is closed. PHASE=save: play ~20 s at night, note the clearings, save, quit.
## PHASE=load: the clearings the moment the save is loaded (before any helper round): the same.
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	var g = pl.play.game
	if frame == 1:
		print("LOADED gathered=", int(g.lifetime.get("gather", 0)), " closed_total=", g.closed_total, " game_now=", g.now())
		if OS.get_environment("PHASE") == "load":
			print("DONE")
			return true
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		var clock = root.get_node("GameClock")
		clock.dev_offset_minutes += fposmod(22.0 - clock.hour(), 24.0) * 60.0
	if frame == 1300:
		print("BEFORE QUIT gathered=", int(g.lifetime.get("gather", 0)), " game_now=", g.now())
		g.save_game()
		print("DONE")
		return true
	return false
