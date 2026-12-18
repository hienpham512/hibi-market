extends SceneTree
## Checks in the owner's town (run with -- --no-save): each shrine's own bell cooldown, a full shrine's wishes sending
## to another, a smashed town hall clicked opening its repair, the countdown with the giant's bar on top.
var frame: int = 0
var pl
var bells: Array = []
var hall: String = ""
var at: Vector2


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/events/d1173_%s.png" % n)


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	var play = pl.play
	var ev = play.get_node(^"GiantEvent")
	var GR = load("res://src/features/events/giant_rules.gd")
	var m = play.places.places.get(&"market")
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 100:
		play.get_node(^"EventTest").release_giant("daidarabotchi", 1)
	if frame == 300:
		for e in GR.placed_defences(play.game):
			if e.def.bell:
				bells.append([String(e.uid), e.at])
		print("BELL PLACES ", bells.map(func(b): return b[0]))
		ev.giant.walk(PackedVector3Array())
		ev.giant.position = Vector3(bells[0][1].x + 4, 0, bells[0][1].y + 4)
	if frame == 340:
		await ev._ring_bell(String(bells[0][0]))
		var again: BackendResult = await root.get_node("Backend").submit(BackendRequest.new(&"giant_bell", {"at": String(bells[0][0])}))
		var other: BackendResult = await root.get_node("Backend").submit(BackendRequest.new(&"giant_bell", {"at": String(bells[1][0])}))
		print("BELLS first again: ", again.error, " | the other: ", other.accepted, " | ", play.game.giant.get("bells"))
	if frame == 420:
		var full: String = String(bells[1][0])
		var made := {}
		made[full] = 3
		play.game.wishes = {"day": load("res://src/features/economy/market_rules.gd").game_day(play.game.now()), "made": made}
		play.open_temple("", false, full)
	if frame == 450:
		play._window.show_tab(3)
	if frame == 500:
		print("WISH window: ", play._window.title)
		_shot("wishes_full")
		play.close_window()
		for p in play.game.market_pieces:
			if String(p.id) == "town_hall":
				hall = String(p.uid)
				at = GR.piece_world(p)
		play.game.damaged[hall] = {"by": "daidarabotchi", "at": play.game.now()}
		ev.giant.position = Vector3(at.x + 40, 0, at.y + 40)  # (away from it: a click by the giant is a tap on the giant)
		m.camera.target_position = Vector3(at.x, m.camera.target_position.y, at.y)
		m.camera.target_zoom = 0.4
	if frame == 760:
		var node = m.world.nodes.get(hall)
		var pos: Vector2 = root.get_viewport().get_camera_3d().unproject_position(node.global_position + Vector3(0, 2.5, 0))
		Input.warp_mouse(pos)
		var mv := InputEventMouseMotion.new()
		mv.position = pos
		root.push_input(mv)
		at = pos
	if frame == 765:
		var hit = play._object_under(m, at)
		print("HIT under mouse: ", hit.get("type", "-"), " ", (hit.piece.get_meta(&"uid", "?") if hit.get("piece") != null else (String(hit.slot.id) if hit.get("slot") != null else "")), " hall=", hall, " gui=", root.get_viewport().gui_get_hovered_control())
	if frame == 767:
		var cam: Camera3D = root.get_viewport().get_camera_3d()
		var th = play.get_node(^"ThiefEvent")
		for who in th.patrol.guards:
			var g = th.patrol.guards[who]
			if is_instance_valid(g):
				print("GUARD ", who, " px ", cam.unproject_position(g.global_position + Vector3(0, 0.6, 0)).distance_to(at))
		for uid in ev._bells:
			var b = ev._bells[uid]
			if is_instance_valid(b) and b.visible:
				print("BELL SIGN ", uid, " px ", cam.unproject_position(b.global_position).distance_to(at))
		print("GIANT px ", cam.unproject_position(ev.giant.global_position + Vector3(0, 3, 0)).distance_to(at), " behind ", cam.is_position_behind(ev.giant.global_position))
	if frame == 768:
		print("MODAL blocking: ", load("res://src/ui/modal_gate.gd").blocking(root.get_viewport()), " held=", play.held, " builder=", play.builder.active if play.builder else null, " photo=", play.photo, " front=", play.front)
	if frame == 770 or frame == 773:  # (press, then release a few frames later, as a hand does)
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = frame == 770
		b.position = at
		b.global_position = at
		root.push_input(b)
	if frame in [769, 771, 774, 776]:
		var c3: Camera3D = root.get_viewport().get_camera_3d()
		print("CAM f", frame, " ", c3.global_position, " cam node ", c3.get_path())
	if frame == 772:
		var pp = play.place()
		var h2 = play._object_under(pp, at)
		var h3 = play._object_under(m, at)
		print("NODE has hall ", m.world.nodes.has(hall), " near-screen: '", play._damaged_near_screen(m, at), "' first-hit uid ", (h2.piece.get_meta(&"uid", "?") if h2.get("piece") != null else "-"))
		print("AT 772: place()==market ", pp == m, " place ", pp.name if pp else null, " via place(): ", h2.get("type", "-"), " via market: ", h3.get("type", "-"))
	if frame == 771:
		print("PRESS seen: press_at ", play._press_at)
	if frame == 776:
		print("AFTER CLICK window: ", play._window.title if play._window != null and is_instance_valid(play._window) else "none", " press_at ", play._press_at)
	if frame == 840:
		var w = play._window
		print("HALL CLICK window: ", w.title if w != null and is_instance_valid(w) else "none")
		_shot("hall_repair")
		play.close_window()
		play.game.damaged.erase(hall)
		ev._target = ""  # (it picks the nearest from where it now stands)
	if frame > 860 and frame % 300 == 0:
		var tgt: Vector3 = Vector3.INF
		for sp in ev._targets(m):
			if String(sp[0]) == ev._target:
				tgt = sp[1]
		print("DBG t=", frame / 60, " phase ", ev.phase, " target ", ev._target, " d=", Vector2(tgt.x, tgt.z).distance_to(Vector2(ev.giant.position.x, ev.giant.position.z)) if tgt != Vector3.INF else -1, " smashing ", ev._smashing, " stunned ", ev._time < ev._stunned_until, " moving ", not ev.giant.waypoints.is_empty(), " meter ", ev._meter)
	if frame > 860 and ev._cd_store != "" and frame % 20 == 0:
		m.camera.target_position = Vector3(ev.giant.global_position.x, m.camera.target_position.y, ev.giant.global_position.z)
		m.camera.target_zoom = 0.35
	if frame > 900 and ev._cd_store != "":
		_shot("countdown")
		print("COUNTDOWN on ", ev._cd_store)
		return true
	if frame == 4800:
		print("NO COUNTDOWN")
		return true
	return false
