extends SceneTree
## D1087: the owner's save, the player in the market at night: does the night gatherer (the geta) work?
var frame: int = 0
var pl
var last_next: Dictionary = {}
var turns: Dictionary = {}


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		pl.switch_to(&"market")
		var clock = root.get_node("GameClock")
		clock.dev_offset_minutes += fposmod(22.0 - clock.hour(), 24.0) * 60.0  # (to 10 pm: the night shift)
	if frame > 120 and frame % 30 == 0:
		var g = pl.play.game
		for who in g.staff:
			if String(g.staff[who].get("job", "")) != "gather":
				continue
			var nx: int = int(g.staff[who].get("clear_next", 0))
			if nx != int(last_next.get(who, -1)):
				if last_next.has(who):
					turns[who] = int(turns.get(who, 0)) + 1
				last_next[who] = nx
	if frame == 3720:
		var g2 = pl.play.game
		var GH2 = load("res://src/features/forest/gather_helper_rules.gd")
		print("HOUR ", snappedf(root.get_node("GameClock").hour(), 0.1), " place ", pl.current)
		for who in g2.staff:
			if String(g2.staff[who].get("job", "")) == "gather":
				print("GATHERER ", who, " shift_on=", g2.on_shift(String(who)), " status='", GH2.status(g2, String(who)), "' resting_left=", load("res://src/features/economy/market_rules.gd").resting_left(g2, String(who)), " clearings in ~1 min: ", turns.get(who, 0))
		print("DONE")
		return true
	return false
