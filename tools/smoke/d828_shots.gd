extends SceneTree
## Tonight's visible changes on a COPY of the owner's save: a tooltip in a window (D824: it shows, as a paper note),
## the world's hover label and the skill tree's card in the same note, a card over a window giving it back (D825), the
## order taker's coloured cards (D821), the level-up card of a reward level (D820), the milestone card (D819).
## docs/screenshots/d828_*.png (local only).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/d828_%s.png" % name)
	print("SHOT ", name)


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
	if frame == 60:
		play._overlay_busy = false
		play.open_storehouse(1)
	if frame == 120:  # (the mouse onto the first card, then still: its tooltip should come)
		var cards: Array = play._window._grid.get_children()
		if not cards.is_empty():
			var c: Control = cards[0]
			var at: Vector2 = c.get_global_rect().get_center()
			root.warp_mouse(at)
			var mm := InputEventMouseMotion.new()
			mm.position = at
			mm.global_position = at
			root.push_input(mm)
			print("HOVER ", c.tooltip_text.replace("\n", " | "))
	if frame == 260:
		_shot("tooltip_window")
		var ctl = root.gui_get_hovered_control()
		print("HOVERED ", ctl, " tip ", (ctl.tooltip_text if ctl != null else ""))
		play.close_window()
		play.hud.world_tip("Lantern boat stall · Sushi stall")
	if frame == 290:
		_shot("world_tip")
		play.hud.world_tip("")
		play.open_skill_tree()
	if frame == 350:
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("skill_tree_view.gd"):
				n._show_card(n.skills[0])
				break
	if frame == 380:
		_shot("skill_card")
		play.close_window()
		play.open_staff(1)
	if frame == 420:
		var card = load("res://src/ui/game/milestone_card.gd").new()
		card.picture = load("res://src/ui/icons/icons.gd").best("land_deed")
		card.name_text = "Every plot of the market"
		card.title_text = "Lord of the land"
		card.reward_text = "Reward: +1000 coins +6 kokorozuke"
		card.on_claim = func() -> void: pass
		play._show_overlay(card, card.closed)
	if frame == 480:
		_shot("milestone_over_window")
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("milestone_card.gd"):
				n.close()
	if frame == 520:
		print("WINDOW BACK ", play._window != null and is_instance_valid(play._window) and play._window.visible)
		_shot("window_back")
		play.close_window()
		var taker: String = ""
		for k in g.staff:
			if String((g.staff[k] as Dictionary).get("job", "")) == "take_orders":
				taker = String(k)
		if taker.is_empty() and not g.staff.is_empty():
			taker = String(g.staff.keys()[0])
		var ids: Array = []
		for it in play._sorted_items(-1):
			if load("res://src/features/orders/order_rules.gd").orderable(g, it):
				ids.append(String(it.id))
		g.staff[taker]["taking"] = {"max": 6, "prefer": ids.slice(0, 2), "exclude": ids.slice(2, 4)}
		play.open_taker_settings(taker)
	if frame == 570:
		_shot("taker_cards")
		play.close_window()
		g.level = 14
		play._level_card(14)
	if frame == 640:
		_shot("level_reward")
		return true
	return false
