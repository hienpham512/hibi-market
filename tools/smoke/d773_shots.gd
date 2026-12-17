extends SceneTree
## Pictures of what was not seen yet, on a COPY of the owner's save: the Priority window's search (typed), a
## restaurant's numbered dishes, a store's Setup add buttons with names, the Import shop's asker card, the mountain's
## chest, rare animal and closed-area sign (the middle area cleared in the copy). docs/screenshots/d773_*.png.
var frame: int = 0
var pl
var step: int = 0
const SHOTS: Array = ["search", "dishes", "setup_add", "shop_ask", "mountain_done"]
var only: Array = ["search", "dishes", "mountain_done"]


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	var g = pl.game
	if frame == 60:
		pl.switch_to(&"market")
	var at: int = frame - 200
	if at < 0 or step >= SHOTS.size():
		return step >= SHOTS.size()
	if at % 100 == 70:
		root.get_texture().get_image().save_png("res://docs/screenshots/d773_%s.png" % SHOTS[step])
		print("SHOT ", SHOTS[step])
		step += 1
		pl.play.close_window()
		if pl.play.hud.bubble.is_open():
			pl.play.hud.bubble.close()
		return false
	if at % 100 == 30:
		_later(g, pl.places[&"market"])
		return false
	if at % 100 != 0:
		return false
	var m = pl.places[&"market"]
	match step:
		0:
			pl.play.open_priority()
			pl.play._window.tab = 1
			pl.play._refresh_window()
		1:
			for s in m.layout.buildings:
				var t = g.lot_type(s.id)
				if t != null and String(t.sells) == "noodle":
					pl.play.open_store(m, s, 0)
					break
		2:
			for s in m.layout.buildings:
				var t2 = g.lot_type(s.id)
				if t2 != null and String(t2.sells) == "vegetable" and s.in_menu:
					pl.play.open_store(m, s, 0)
					pl.play._window._scroll.scroll_vertical = 10000
					break
		3:
			g.shop_ask = {"who": "c01_hana", "item": "daikon", "count": 3, "coins": 120, "kokoro": 1, "until": g.now() + 600,
				"store": load("res://src/features/market/shop_asks.gd").import_shop(g)}
			pl.play.open_shop_ask()
		4:
			var MC = load("res://src/features/mountain/mountain_clear_rules.gd")
			var cleared: Dictionary = {}
			for o in MC.objects(4):
				cleared["4:%d" % int(o.i)] = true
			g.mountain = {"open": [4], "hits": {}, "cleared": cleared, "chest": {}, "caught": {}}
			pl.switch_to(&"mountain")
	return false


func _later(g, m) -> void:
	match step:
		0:
			var fields: Array = pl.play._window.find_children("*", "LineEdit", true, false)
			var f = fields[0] if not fields.is_empty() else null
			print("SEARCH found ", f != null)
			if f != null:
				f.grab_focus()
				f.text = "tofu"
				f.text_changed.emit("tofu")
				var shown: int = 0
				for c in pl.play._window._rows.get_children():
					if c.visible and not (c is Label):
						shown += 1
				print("SEARCH focus ", f.has_focus(), " typing ", pl.play._window._typing(), " rows shown ", shown, " of ", pl.play._window._rows.get_child_count())
		4:
			var MC = load("res://src/features/mountain/mountain_clear_rules.gd")
			var c: Vector2 = MC.area_rect(4).get_center()
			var p = pl.places[&"mountain"]
			p.camera.target_position = Vector3(c.x, 0, c.y)
			p.camera.target_zoom = 0.7
			p.camera.snap()
			pl.play._mountain_view()
			print("MOUNTAIN nodes ", pl.play._mountain_view()._nodes.keys().filter(func(k): return not String(k).begins_with("o:")))
