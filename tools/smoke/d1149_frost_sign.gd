extends SceneTree
## D1149: Yuki-nyūdō freezes a stall: its sign (a snowflake on a pale-blue disc, "Frozen m:ss"). Nothing saved.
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
	var play = pl.play
	play.game.saving = false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 160 and OS.get_cmdline_user_args().has("--stock"):  # (a new town's stalls may be empty: goods, in memory only)
		for b in play.places.places[&"market"].layout.buildings:
			if b.in_menu:
				play.game.stock[String(b.id)] = {"daikon": 10}
	if frame == 100:
		play.get_node(^"EventTest").release_giant("yuki_nyudo", 0)
	var now_frozen: Array = play.game.frozen.keys().filter(func(k): return int(play.game.frozen[k]) > play.game.now())
	if frame > 200 and frame % 120 == 0 and not now_frozen.is_empty():
		var store: String = String(now_frozen[0])
		var m = play.places.places[&"market"]
		var sl = m.layout.building(StringName(store))
		if sl != null:
			m.camera.target_position = Vector3(sl.position.x, m.camera.target_position.y, sl.position.z)
			m.camera.target_zoom = 0.25
		if frame > 400:
			root.get_texture().get_image().save_png("res://docs/screenshots/events/d1149_frost.png")
			print("FROZEN ", play.game.frozen)
			return true
	if frame % 300 == 0 and frame > 300:
		var ev = play.get_node(^"GiantEvent")
		var m = play.places.places[&"market"]
		var best: float = INF
		for b in m.layout.buildings:
			if b.in_menu and ev.giant != null:
				best = minf(best, Vector2(b.position.x, b.position.z).distance_to(Vector2(ev.giant.position.x, ev.giant.position.z)))
		print("DBG phase ", ev.phase, " nearest stall ", best, " damaged ", play.game.damaged.size(), " stock ", play.game.stock.size(), " busy ", ev._busy, " data ", ev.data.id if ev.data else "-")
	if frame == 3600:
		print("NONE FROZEN")
		return true
	return false
