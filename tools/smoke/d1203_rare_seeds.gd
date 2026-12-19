extends SceneTree
## D1203 (run with -- --no-save): no coins, no seeds, kokorozuke: the crop keeper buys seeds (rare ones for kokorozuke) and sows.
var frame: int = 0
var pl
var last_log: int = 0
var last_at: Vector3 = Vector3.INF
var walked: Array = []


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
	if frame < 200:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 190:
		pl.play.game.coins += 100000
		pl.play.ask(&"shift_time", {"to_hour": 9.0, "forward": true})
	if frame == 230:
		var g0 = pl.play.game
		g0.coins = 0
		g0.kokorozuke = 500
		g0.seeds = {}
		for k in g0.fields.keys():
			g0.fields.erase(k)
		print("START coins 0, kokorozuke 500, no seeds, every plot bare")
	if frame == 200 and pl.play.places.current != &"farm":
		pl.play.places.switch_to(&"farm")
	if frame > 300 and frame % 20 == 0:
		var g = pl.play.game
		var log: Array = (g.staff.get("f02_ume", {}) as Dictionary).get("log", [])
		if not log.is_empty() and int(log[-1][0]) != last_log:
			last_log = int(log[-1][0])
			var c = pl.play.places.places.farm.life.helpers.get("f02_ume")
			var at: Vector3 = c.position if c != null else Vector3.ZERO
			var d: float = 0.0 if last_at == Vector3.INF else last_at.distance_to(at)
			if last_at != Vector3.INF:
				walked.append(d)
			last_at = at
			print("JOB %s %s  coins=%d kokorozuke=%d seeds=%s" % [log[-1][1], log[-1][2], g.coins, g.kokorozuke, g.seeds])
	if frame == 300 + 60 * 60:
		var tot: float = 0.0
		for w in walked:
			tot += w
		print("JOBS %d  mean walk %.1f m" % [walked.size() + 1, tot / maxf(1, walked.size())])
		quit()
	return false
