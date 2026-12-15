extends SceneTree
## D757–D759: the Priority window (both tabs), the sale slider, the priority-order picker, a shop's Setup with its
## Sale buttons, the Goods stall in the market shop, a dye's info card and the day's challenges, on a COPY of the
## owner's save (user://perf_saves/). docs/screenshots/d757_*.png (local only).
var frame: int = 0
var pl
const SHOTS: Array = ["sale_tab", "make_tab", "slider", "picker", "setup", "goods_stall", "info", "challenges"]
var step: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _close_all() -> void:
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("sale_picker.gd") or String(s.resource_path).ends_with("make_picker.gd")):
			n.queue_free()
	pl.play.close_window()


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
	if frame == 100:
		pl.switch_to(&"market")
	var at: int = frame - 240
	if at < 0 or at % 80 != 0:
		if at >= 0 and at % 80 == 60 and step < SHOTS.size():
			root.get_texture().get_image().save_png("res://docs/screenshots/d757_%s.png" % SHOTS[step])
			print("SHOT ", SHOTS[step])
			step += 1
			_close_all()
		return step >= SHOTS.size()
	var g = pl.game
	match step:
		0:
			pl.play.open_priority()
		1:
			pl.play.open_priority()
			pl.play._window.tab = 1
			pl.play._refresh_window()
		2:
			var it = g.items.get(&"aji")
			load("res://src/ui/game/sale_picker.gd").open(pl.play.hud, it, 40, 0, func(_v: int) -> void: pass)
		3:
			var rc = null
			for r in g.recipes.values():
				if String(r.output) == "green_tea" and String(r.workshop) != "":
					rc = r
			if rc == null:
				rc = load("res://src/features/economy/priority_rules.gd").recipe_for(g, "cow_feed")
			load("res://src/ui/game/make_picker.gd").open(pl.play.hud, g, rc, func(_n: int, _s: int) -> void: pass)
		4:
			var m = pl.places[&"market"]
			for s in m.layout.buildings:
				var t = g.lot_type(s.id)
				if t != null and String(t.sells) == "fish" and s.in_menu:
					pl.play.open_store(m, s, 0)
					break
		5:
			pl.play.builder.open_shop_direct(3, "Goods stall")
		6:
			pl.play.open_info("dye")
		7:
			pl.play._show_day_orders()
	return false
