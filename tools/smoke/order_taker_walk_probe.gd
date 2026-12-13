extends SceneTree
## D433: two order takers walk to different customers and take their orders there. A COPY of the owner's save.
var frame: int = 0
var log_at: Dictionary = {}


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	var g = pl.play.game
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		g.level = maxi(g.level, 6)
		g.coins += 2000
		g.order_slots = 10
		for k in 2:
			pl.play.ask(&"hire_staff", {"who": "s01_okane"})
	if frame == 90:
		for who in g.staff:
			if String(who).begins_with("s01_okane") and String(g.staff[who].job) != "take_orders":
				pl.play.ask(&"assign_staff", {"who": who, "job": "take_orders"})
		pl.switch_to(&"market")
		pl.places[&"market"].set_hour(11.0)
	if frame > 120 and frame % 30 == 0:
		for who in pl.play._taker_for:
			var c = pl.play._taker_nodes.get(who)
			var key = "%s>%s" % [who, pl.play._taker_for[who]]
			if not log_at.has(key) and c != null:
				log_at[key] = true
				print("TAKERS going ", key, " at ", c.global_position.snapped(Vector3.ONE * 0.1))
	if frame == 120 + 60 * 90:
		print("TAKERS taken by takers: ", g.taken.filter(func(o): return not String(o.get("taken_by", "")).is_empty()).size())
		var targets = {}
		for k in log_at:
			targets[k] = true
		return true
	return false
