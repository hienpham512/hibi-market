extends "res://tests/test_case.gd"
## D1281: a ✕ held shut for its countdown, the seconds shown, then open.

func test_close_waits_for_its_countdown() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var b := Button.new()
	tree.root.add_child(b)
	var c: CloseCountdown = CloseCountdown.lock(b, 5.0)
	await tree.process_frame
	assert_true(not b.disabled and not CloseCountdown.open(b), "the ✕ clicks any time; Esc waits (D1283)")
	assert_eq((b.get_node("Seconds") as Label).text, "Esc 5", "5 seconds shown")
	c._process(2.2)
	assert_eq((b.get_node("Seconds") as Label).text, "Esc 3", "counting down")
	c._process(3.0)
	assert_true(CloseCountdown.open(b), "Esc too once it is over")
	assert_true(CloseCountdown.open(Button.new()), "a ✕ with no countdown is open")
	b.queue_free()


func test_level_up_card_counts_three_seconds() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var card := LevelUpCard.new()
	card.level = 4
	tree.root.add_child(card)
	await tree.process_frame
	var x: Button = card._x
	assert_true(x != null and not CloseCountdown.open(x), "the level-up card's ✕ waits")
	assert_eq((x.get_node("CloseCountdown") as CloseCountdown).left > 2.0, true, "about 3 seconds")
	card.queue_free()


func test_day_report_counts_and_reward_card_does_not() -> void:
	# D1295: the day's report waits 3 s for Esc (its ✕ any time); the reward card's countdown is gone
	var tree := Engine.get_main_loop() as SceneTree
	var card := DayOverCard.new()
	tree.root.add_child(card)
	await tree.process_frame
	assert_true(card._x != null and not CloseCountdown.open(card._x), "the day report's Esc waits")
	card.queue_free()
	var src: String = FileAccess.get_file_as_string("res://src/ui/game/pack_pick.gd")
	assert_false(src.contains("CloseCountdown.lock"), "no countdown on the reward card")
