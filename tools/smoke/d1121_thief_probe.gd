extends SceneTree
## D1121: a thief event end to end on the owner's save: to the market, a guard hired if none, a pickpocket sent as the
## F8 panel does; prints the thief's phase, place and the guards every second, screenshots on the way.
var frame: int = 0
var pl
var t0: int = 0
var ev
var shots: int = 0
var TR
var MR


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
	if frame == 120:
		pl.play.places.switch_to(&"market")
	if frame == 400 and t0 == 0:  # (once: a reload resets `frame`)
		TR = load("res://src/features/events/thief_rules.gd")
		MR = load("res://src/features/economy/market_rules.gd")
		var g = pl.play.game
		print("LEVEL ", g.level, " hour ", MR.hour_of(g.now()), " coins ", g.coins, " guards ", TR.guards(g))
		while TR.guards(g).size() < 2:
			root.get_node("Backend").submit(BackendRequest.new(&"thief_debug_guard", {"who": "e02_guard_b"}))
		print("GUARDS ", TR.guards(g))
		var stocked: int = 0
		for s in g.stock:
			if not (g.stock[s] as Dictionary).is_empty():
				stocked += 1
		print("STOCKED STALLS ", stocked, " current ", pl.play.places.current, " thief ", g.thief)
		ev = pl.play.get_node_or_null(^"ThiefEvent")
		ev.set_process_unhandled_input(false)  # (no stray mouse clicks: only the guards catch)
		print("EVENT NODE ", ev)
		ev.send_now(OS.get_environment("THIEF_KIND") if OS.get_environment("THIEF_KIND") != "" else "pickpocket")
		t0 = frame
	if t0 > 0 and frame > t0 and (frame - t0) % 60 == 0 and (frame - t0) <= 60 * 45:
		var g = pl.play.game
		var th = ev.thief
		if OS.get_environment("PROBE_CLICK") == "1" and ev.phase == 3 and not ev._busy:
			ev._click()  # (as a click on it does)
		var gp = ev.patrol
		var gs: Array = []
		for w in gp.guards:
			var c = gp.guards[w]
			gs.append("%s@%s home%s%s" % [w, Vector3i(c.position.round()), Vector3i(gp.homes[w].round()), " CHASE" if gp.chasing.has(w) else ""])
		print("T+%ds phase=%s thief=%s pos=%s state=%s g.thief=%s guards=%s" % [(frame - t0) / 60, ev.phase,
			th != null, Vector3i(th.position.round()) if th != null else "-", th.state if th != null else "-",
			{"clicks": g.thief.get("clicks"), "until": int(g.thief.get("until", 0)) - g.now(), "found": g.thief.get("found")} if not g.thief.is_empty() else {}, gs])
		if th != null:  # (the camera follows the thief, close)
			var m = pl.play.places.places[&"market"]
			m.camera.target_position = Vector3(th.global_position.x, m.camera.target_position.y, th.global_position.z)
			m.camera.target_zoom = 0.12
		var sec: int = (frame - t0) / 60
		if sec % 2 == 0 and sec >= 8 and sec <= 34 and DisplayServer.get_name() != "headless":
			root.get_texture().get_image().save_png("res://docs/screenshots/events/d1121_t%02d.png" % sec)
	if t0 > 0 and frame - t0 > 60 * 46:
		return true
	return false
