extends SceneTree
## D1053: a real quit and reload on a COPY of the owner's save: a growing crop's time left, the clock's closed total.
## PHASE=save: load, note, save, quit. PHASE=load (after a wait): load, note again.
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://load_probe/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 60:
		var g = pl.play.game
		var MR = load("res://src/features/economy/market_rules.gd")
		var shown: int = 0
		for key in g.fields.keys():
			var left: int = MR.rush_left(g, "field", String(key))
			if left > 0:
				print("FIELD ", key, " left=", left)
				shown += 1
				if shown >= 2:
					break
		print("CLOCK game_now=", g.now(), " real=", int(Time.get_unix_time_from_system()), " closed_total=", g.closed_total)
		if OS.get_environment("PHASE") == "save":
			g.save_game()
			print("SAVED")
		print("DONE")
		return true
	return false
