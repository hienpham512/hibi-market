extends "res://tests/test_case.gd"
## D1316: the level-10 card shows the worn mothership turning in a small 3D window above its "Show me".


func test_the_level_ten_card_shows_the_ship_turning() -> void:
	var card := LevelUpCard.new()
	card.level = 10
	card.show_me_text = "Grandmother's ship waits at the port."
	(Engine.get_main_loop() as SceneTree).root.add_child(card)
	var views: Array = card.find_children("*", "SubViewport", true, false)
	assert_eq(views.size(), 1, "one 3D window in the card")
	var view := views[0] as SubViewport
	assert_true(view.own_world_3d, "its own little world, apart from the market")
	assert_true(view.find_children("*", "MeshInstance3D", true, false).size() > 1, "the ship's model and its water are in it")
	var before: float = card._ship_pivot.rotation.y
	card._process(1.0)
	assert_true(card._ship_pivot.rotation.y > before, "she turns slowly")
	card.queue_free()


func test_other_levels_have_no_ship_window() -> void:
	var card := LevelUpCard.new()
	card.level = 4
	(Engine.get_main_loop() as SceneTree).root.add_child(card)
	assert_eq(card.find_children("*", "SubViewport", true, false).size(), 0, "no 3D window without the ship")
	card.queue_free()


func test_the_level_seven_card_tells_of_the_lantern_festival() -> void:  # (D1328)
	var card := LevelUpCard.new()
	card.level = 7
	var t: Dictionary = MarketTouches.of("goldfish")
	card.news.append([String(t.icon), "The market celebrates: " + String(t.name), String(t.text)])
	(Engine.get_main_loop() as SceneTree).root.add_child(card)
	var texts: Array = card.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(texts.has("The market celebrates: Little lantern festival"), "its title on the card")
	assert_true(texts.any(func(s: String) -> bool: return s.contains("kites") and s.contains("goldfish lanterns")), "kites by day, lanterns by night")
	card.queue_free()
