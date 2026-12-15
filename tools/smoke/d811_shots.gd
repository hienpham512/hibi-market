extends SceneTree
## D802–D811 on a COPY of the owner's save: achievements (crest card words inside, its card blinking), the Books
## (claim banner on top, washi pages), the Menu's dot, the chapter guide (clickable steps), a gatherer's card
## (allowance), the need-a-tool card, a good's details card, and a forest find pointed at.
## docs/screenshots/d811_*.png (local only).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/d811_%s.png" % name)
	print("SHOT ", name)


func _close() -> void:
	if pl.play._window != null and is_instance_valid(pl.play._window):
		pl.play.close_window()
	for n in root.find_children("*", "CanvasLayer", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("need_card.gd") or String(s.resource_path).ends_with("info_card.gd")):
			n.queue_free()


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
	var play = pl.play
	var g = pl.game
	if frame == 80:
		play.open_achievements("Town", tr("Ten residents"))
	if frame == 120:
		_shot("achievements")
		_close()
	if frame == 140:
		play.open_books()
	if frame == 180:
		_shot("books")
		_close()
	if frame == 200:
		play.hud.set_menu_waiting(play._menu_waiting())
		play.hud._burger_card.visible = true
	if frame == 230:
		_shot("menu")
		play.hud._burger_card.visible = false
		play.open_goal_guide()
	if frame == 270:
		_shot("guide")
		_close()
	if frame == 290:
		var who: String = ""
		for k in g.staff:
			var d = g.staff_type(String(k))
			if d != null and int(d.role) == 1 and d.fixed_job.is_empty():
				who = String(k)
				break
		print("HELPER ", who)
		if not who.is_empty():
			g.staff[who]["job"] = "gather"
			load("res://src/features/forest/gather_helper_rules.gd").start_contract(g, who)
			play.open_helper_info(who)
	if frame == 330:
		_shot("gatherer")
		_close()
	if frame == 350:
		play._overlay_busy = false  # (the opening story was freed above without closing: the queue let go)
		play._need_tool("tool_shovel")
	if frame == 390:
		_shot("need_tool")
		_close()
	if frame == 410:
		play.open_info("stone")
	if frame == 450:
		_shot("stone_info")
		_close()
	if frame == 470:
		play._go_find(&"forest", "rocks")
	if frame == 620:
		_shot("forest_rocks")
		return true
	return false
