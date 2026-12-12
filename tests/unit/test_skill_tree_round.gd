extends "res://tests/test_case.gd"
## D408 (the owner 12 Dec): the skill tree is one round tree (every branch a sector round a hub); hovering a skill shows
## what it does; the window keeps the tree (its card, pan and zoom) while only the card changes.


func _view() -> SkillTreeView:
	var view := SkillTreeView.new()
	view.branches = [["farming", "Farming", "sickle"], ["orchard", "Orchard", "sapling"], ["animals", "Animals", "egg"],
		["market", "Market", "shop"], ["crafting", "Crafting", "build"], ["gathering", "Gathering", "pickaxe"]]
	for s: SkillData in MarketRules.skill_tree():
		view.skills.append(s)
	return view


func test_round_layout() -> void:
	var view := _view()
	var seen: Dictionary = {}
	for s: SkillData in view.skills:
		var at: Vector2 = view.centre(s)
		var r: float = at.length()
		assert_near(r, SkillTreeView.RING0 + s.grid.y * SkillTreeView.RING_STEP, 0.5, "%s on its tier's ring" % s.id)
		var key: String = "%d,%d" % [int(round(at.x)), int(round(at.y))]
		assert_false(seen.has(key), "%s has its own place" % s.id)
		seen[key] = true
	view.free()


func test_hover_shows_what_it_does_and_the_window_keeps_it() -> void:
	var view := _view()
	tree.root.add_child(view)
	await tree.process_frame
	var before: String = UiStyle.signature(view)
	var s: SkillData = view.skills[0]
	view._show_card(s)
	assert_true(view._card.visible, "the card shows")
	var words: Array = view._card.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	assert_true(words.has(tr(s.description)), "it tells what the skill does")
	assert_eq(UiStyle.signature(view), before, "the window sees the same tree: it keeps it (card, pan, zoom)")
	view.free()


func test_full_screen_tree_fills_and_closes() -> void:
	var screen := SkillTreeScreen.new()
	screen.title_text = "Skills"
	screen.build = func(view: SkillTreeView) -> void:
		view.branches = [["farming", "Farming", "sickle"]]
		for s: SkillData in MarketRules.skill_tree():
			if String(s.branch) == "farming":
				view.skills.append(s)
	tree.root.add_child(screen)
	await tree.process_frame
	await tree.process_frame
	var view: SkillTreeView = screen.view()
	assert_true(view != null and view.fill, "a tree filling the screen")
	assert_true(view.size.x > tree.root.get_visible_rect().size.x * 0.8, "nearly the screen's width (%.0f)" % view.size.x)
	view.zoom = 1.2
	screen.refresh()
	assert_near(screen.view().zoom, 1.2, 0.001, "rebuilt after a point: as zoomed as it was")
	var closed: Array = [false]
	screen.closed.connect(func() -> void: closed[0] = true)
	screen.close()
	assert_true(closed[0], "✕ closes it")
