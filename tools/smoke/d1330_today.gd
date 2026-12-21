extends SceneTree
## D1321–D1330 (run windowed with -- --no-save): today's changes on screen: the pharmacy by the school, the giant's
## card at the bottom right, a notification's goods, the guard post's day and night watches, the level-7 card's news,
## a market touch's card, and level 7's kites by day and goldfish lanterns by night.
var frame: int = 0
var pl
var mk
const OUT := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1330/"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	print("SHOT ", n, " ", root.get_viewport().get_texture().get_image().save_png(OUT + n))


func _clear() -> void:
	pl.play.close_all_modals()
	pl.play.close_window()
	for n in root.find_children("*", "", true, false):  # (the level card waits for its countdown: freed here)
		var sc = n.get_script()
		if sc != null and String(sc.resource_path).get_file() == "level_up_card.gd":
			n._close()
		elif sc != null and String(sc.resource_path).get_file() == "need_card.gd":
			n.close()


func _fold() -> void:
	for n in root.find_children("*", "", true, false):
		var sc = n.get_script()
		if sc != null and String(sc.resource_path).get_file() == "giant_bar.gd":
			n._fold.pressed.emit()
			print("FOLD toggled")


func _look(at: Vector3, zoom: float) -> void:
	mk.camera.target_position = at
	mk.camera.target_zoom = zoom


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 260:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 200 and pl.play.places.current != &"market":
		pl.play.places.switch_to(&"market")
	var g = pl.play.game
	mk = pl.play.places.places.get(&"market")
	# 1. the pharmacy by the school
	if frame == 300:
		g.coins = maxi(g.coins, 200000)
		for p in g.market_pieces:
			if String(p.id) == "pharmacy":
				var d = load("res://src/features/market_build/market_grid.gd").piece_data(&"pharmacy")
				var c: Vector3 = mk.world.grid.piece_center(d, Vector2i(int(p.x), int(p.z)), int(p.turn))
				print("PHARMACY ", p.x, " ", p.z, " ", p.turn, " at ", c)
				_look(c + Vector3(2, 0, -3), 0.42)
	if frame == 480:
		_shot("1_pharmacy_by_school.png")
	if OS.get_environment("ONLY") == "night" and frame > 300 and frame < 2100:
		if frame == 301:
			var v0 = load("res://src/features/market/market_touches_view.gd").new()
			v0.name = "MarketTouches"
			v0.market = mk
			mk.add_child(v0)
			root.get_node(^"/root/Backend").submit(BackendRequest.new(&"shift_time", {"to_hour": 21.0, "forward": true}))
		return false
	if OS.get_environment("ONLY") == "rest" and frame > 480 and frame < 1530:
		if frame == 481:
			print("SKIP to 5")
		return false
	# 2. the giant's card at the bottom right
	if frame == 500:
		var day: int = load("res://src/features/economy/market_rules.gd").game_day(g.now())
		g.giant = {}
		g.giant_night = {"day": day, "giant": "mikoshi_nyudo", "from": g.now() + 2, "to": g.now() + 300, "strength": 1}
	if frame == 1100:
		_shot("2_giant_card_bottom_right.png")
		_fold()
	if frame == 1160:
		_shot("2b_giant_card_folded.png")
		_fold()
	# 3. a notification with goods
	if frame == 1200:
		pl.play.notify("giant", "Mikoshi-nyūdō may come tonight. It loves: Tea leaves, Persimmons, Mulberries, Yuzu.", null, "", "", "", ["tea_leaves", "persimmon", "kuwa", "yuzu"])
		pl.play.open_notifications()
	if frame == 1280:
		_shot("3_notification_goods.png")
		# a click on the first good: its card
		for t in root.find_children("*", "Control", true, false):
			if t.tooltip_text.begins_with(load("res://src/ui/icons/icons.gd").name_of("tea_leaves")) and t.mouse_filter == Control.MOUSE_FILTER_STOP:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = true
				t.gui_input.emit(e)
				print("CLICKED tea tile")
				break
	if frame == 1360:
		_shot("3b_notification_good_clicked.png")
		_clear()
	# 4. the guard post: four by day, four by night
	if frame == 1400:
		g.level = maxi(g.level, 12)
		for i in 2:
			root.get_node(^"/root/Backend").submit(BackendRequest.new(&"hire_staff", {"who": "e02_guard_b"}))
		root.get_node(^"/root/Backend").submit(BackendRequest.new(&"hire_staff", {"who": "y12_komainu"}))
		pl.play.open_bansho()
	if frame == 1440:
		var w = pl.play._window
		if w != null and is_instance_valid(w) and "tabs" in w:
			for i in w.tabs.size():
				if String(w.tabs[i][1]) == tr("Guards") and w.has_method("show_tab"):
					w.show_tab(i)
	if frame == 1500:
		_shot("4_guard_post_day_and_night.png")
		_clear()
	# 5. the level-7 card's news
	if frame == 1540:
		pl.play._show_level_card(7, pl.play.unlocks_at(7))
	if frame == 1600:
		_shot("5_level7_card_lantern_news.png")
		for sc2 in root.find_children("*", "ScrollContainer", true, false):
			if sc2.is_visible_in_tree():
				sc2.scroll_vertical = 100000
	if frame == 1625:
		_shot("5b_level7_card_scrolled.png")
		_clear()
	# 6. a market touch's card
	if frame == 1660:
		pl.play._touch_card(load("res://src/features/market/market_touches.gd").of("kites"))
	if frame == 1720:
		_shot("6_touch_card.png")
		_clear()
	# 7. level 7: kites by day, goldfish lanterns by night
	if frame == 1730:
		_clear()
		root.get_node(^"/root/Backend").submit(BackendRequest.new(&"shift_time", {"to_hour": 12.0, "forward": true}))
	if frame == 1760:
		var view = mk.get_node_or_null(^"MarketTouches")
		if view == null:
			view = load("res://src/features/market/market_touches_view.gd").new()
			view.name = "MarketTouches"
			view.market = mk
			mk.add_child(view)
		var only: Array[String] = ["goldfish"]
		view._key = ""
		view.sync(only, false)
		_look(view._centre + Vector3(0, 0, -6), 0.6)
	if frame == 1900:
		_shot("7_kites_by_day.png")
		root.get_node(^"/root/Backend").submit(BackendRequest.new(&"shift_time", {"to_hour": 21.0, "forward": true}))
	if frame == 2150:
		var view2 = mk.get_node_or_null(^"MarketTouches")
		_look(view2._centre + Vector3(0, 0, -4), 0.35)
		var only2: Array[String] = ["goldfish"]
		view2._key = ""
		view2.sync(only2, true)
	if frame == 2300:
		_shot("8_goldfish_lanterns_by_night.png")
		quit()
	return false
