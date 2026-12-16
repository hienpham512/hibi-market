extends SceneTree
## D962: the coach on a NEW game (its own save folder): the camera lesson, chapter 1's first goal, then chapter 2's
## steps (Build, Place…, the shop's section, the card, Buy, Owned, the card, placing, Done, the stall, Fill shelf),
## each as the player would see it. docs/screenshots/d962_*.png (local only).
var frame: int = 0
var pl
var shots: int = 0
var step: int = 0
var wait: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://coach_probe/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	shots += 1
	root.get_texture().get_image().save_png("res://docs/screenshots/d962_%02d_%s.png" % [shots, name])
	var coach = pl.play.get_node_or_null("Coach")
	var ptr = coach._pointer if coach != null else null
	if ptr != null and is_instance_valid(ptr):
		print("  PTR parent=", ptr.get_parent().name, " target=", ptr.target.name if ptr.target else "null", " rect=", ptr.target.get_global_rect() if ptr.target else "", " vis=", ptr.is_visible_in_tree(), " selfvis=", ptr.visible, " parentvis=", ptr.get_parent().visible, " layer=", ptr.get_parent().layer, " a=", ptr.modulate.a, " t=", ptr._t, " own=", ptr.get_global_rect())
	else:
		print("  PTR none")
	print("SHOT ", name, "  lesson done: ", pl.game.guides_seen.has("camera_lesson"), "  story busy: ", pl.play._story_busy, "  overlay: ", pl.play._overlay_busy, "  coach: ", coach._line.text if coach != null and coach._bubble.visible else "(none)")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 20:
		if pl.title != null:
			pl._starter_game()
			pl.game.town_name = "Probe"
			pl._start()
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and String(s.resource_path).ends_with("story_scene.gd") and not n.has_meta(&"skipped"):
			n.set_meta(&"skipped", true)
			n.finished.emit()  # (the story's scenes skipped, as if read)
			n.queue_free()
	if frame < 120:
		return false
	wait += 1
	if wait < 50:
		return false
	wait = 0
	var p = pl.play
	var g = pl.game
	var cam = p.place().camera
	match step:
		0:
			_shot("lesson_move")
			cam.target_position += Vector3(8, 0, 0)
		1:
			_shot("lesson_zoom")
			cam.target_zoom = clampf(cam.target_zoom + 0.2, 0.0, 1.0)
		2:
			_shot("lesson_turn")
			cam.yaw_offset += 0.5
		3:
			_shot("chapter1_tip_on_hint")
			p.show_chapter_hint()
		4:
			_shot("chapter1_after_hint")
			# to chapter 2, chapter 1 done
			for goal in p.goals:
				if goal.chapter == 1 and not g.goals_done.has(String(goal.id)):
					g.goals_done.append(String(goal.id))
			g.chapter = 2
			g.story_seen.append(2)
			p._show_goals()
			pl.switch_to(&"market")
			for goal in p.goals:
				if String(goal.id) == "c2_stall":
					p._hint_goal(goal)
		5:
			_shot("ch2_build_button")
			p.builder.toggle()
		6:
			_shot("ch2_place_button")
			p.builder.open_catalogue()
		7:
			_shot("ch2_shop_tab")
			var w = p._window
			var sections: Array = p.builder.shop_sections()
			for i in sections.size():
				for e in sections[i][2]:
					if String(e.key) == "piece:vegetable_stall":
						w.show_tab(i + 1)
		8:
			_shot("ch2_card")
			var r = p.ask(&"pay_build_cart", {"items": [{"key": "piece:vegetable_stall", "qty": 1}], "confirmed": true})
			p._window.show_tab(p._window.tab)
		9:
			_shot("ch2_owned_tab")
			p._window.show_tab(0)
		10:
			_shot("ch2_owned_card")
			p.close_window()
			p.builder._select(load("res://src/features/market_build/market_grid.gd").piece_data(&"vegetable_stall"))
		11:
			_shot("ch2_holding")
			p.builder.session.used["piece:vegetable_stall"] = 1
		12:
			_shot("ch2_placed_holding")
			p.builder._cancel()
		13:
			_shot("ch2_done")
			return true
	step += 1
	return false
