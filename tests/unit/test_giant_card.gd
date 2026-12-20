extends "res://tests/test_case.gd"
## D1321: the giant's name, time, bar and goods in one card over it. D1322: a giant standing still mid-walk is sent on.


func test_the_card_holds_time_bar_and_goods() -> void:
	var bar := GiantBar.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(bar)
	bar.set_giant("Yuki-nyūdō", "Normal night", null, 1)
	bar.set_time_left(71)
	assert_eq(bar._time.text, "1:11", "its time left")
	bar.set_time_left(9)
	assert_eq(bar._time.get_theme_color(&"font_color"), Color(1.0, 0.45, 0.4), "red at the end")
	bar.set_value(3.0, 10.0)
	assert_near(bar._target, 0.3, 0.001, "the bar's share")
	bar.set_items([["daikon", 2, true], ["mikan", 0, false]])
	await (Engine.get_main_loop() as SceneTree).process_frame
	assert_eq(bar._items.get_child_count(), 2, "the goods to feed it, in the same card")
	assert_true(bar._items.is_ancestor_of(bar._items.get_child(0)) and bar._card.is_ancestor_of(bar._items), "goods inside the card")
	assert_true(bar._card.is_ancestor_of(bar._meter) and bar._card.is_ancestor_of(bar._time), "bar and time inside the card too")
	GiantBar.folded = true
	bar._apply_fold()
	assert_false(bar._items.visible, "folded: the goods fold away")
	assert_true(bar._meter.visible, "folded: the bar stays")
	GiantBar.folded = false
	bar.queue_free()


func test_a_giant_standing_still_mid_walk_is_sent_on_or_lets_go() -> void:
	var ev := GiantEvent.new()
	ev.giant = MarketCharacter.new()
	ev.phase = GiantEvent.Phase.WALK
	ev._centre = Vector3(20, 0, 0)
	ev._target = "sweets_stall"
	assert_false(ev._unstick(), "one second still: it may just be turning")
	assert_eq(ev._still, 1, "counted")
	ev._time = 0.0
	ev._stunned_until = 5.0
	assert_false(ev._unstick(), "stunned: it stands as it should")
	assert_eq(ev._still, 0, "not counted while stunned")
	ev._stunned_until = -1.0
	ev._still = GiantEvent.STUCK_GIVE_UP - 1
	assert_false(ev._unstick(), "too long still: it lets that target go")
	assert_eq(ev._target, "", "a new target next")
	ev.giant.free()
	ev.free()
