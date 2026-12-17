extends SceneTree
## D961: travelling between places on a COPY of the owner's save: each trip (market → farm → forest → mountain →
## island → market → farm), the longest frame while the curtain is across and just after, and the time it takes.
var frame: int = 0
var pl
var trips: Array = [&"farm", &"forest", &"mountain", &"island", &"market", &"farm", &"market"]
var at: int = -1
var started: int = 0
var worst: float = 0.0
var seen: float = 0.0  # (the longest frame once the curtain is open again: what the player sees)
var since: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(d: float) -> bool:
	frame += 1
	Engine.max_fps = 0
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	if frame < 400:
		return false
	if at >= 0:
		worst = maxf(worst, d * 1000.0)
		if not pl._switching:
			seen = maxf(seen, d * 1000.0)
		since += 1
		if since > 90 and not pl._switching:
			print("TRAVEL to %-9s longest frame %.0f ms (after the curtain %.0f ms)  trip %d ms" % [trips[at], worst, seen, Time.get_ticks_msec() - started])
			seen = 0.0
			at += 1
			if at >= trips.size():
				return true
			worst = 0.0
			since = 0
			started = Time.get_ticks_msec()
			pl.switch_to(trips[at])
		return false
	at = 0
	started = Time.get_ticks_msec()
	pl.switch_to(trips[0])
	return false
