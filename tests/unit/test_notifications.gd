extends "res://tests/test_case.gd"
## D250–D251: kokorozuke tips (kitsunebi saves convert 1:1; tips come at random, more from rarer tiers) and the
## notifications (merging, types on or off, Do-not-disturb, settings saved with the game).


func _game() -> GameState:
	var g := GameState.new()
	g.saving = false
	return g


func test_kitsunebi_saves_become_kokorozuke() -> void:
	var g := _game()
	g.from_dict({"coins": 50, "fox": 17})
	assert_eq(g.kokorozuke, 17, "17 kitsunebi read as 17 kokorozuke")
	g.kokorozuke += 3
	assert_eq(int(g.to_dict().fox), 20, "saved under the same key")
	assert_true(g.to_dict().has("prefs"), "the newer state is saved")


func test_rarer_customers_tip_more_often() -> void:
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	var g := _game()
	g.load_data()
	var rules := MarketRules.new(g)
	var common: int = 0
	var legendary: int = 0
	for i: int in 400:
		clock.time += 1
		common += 1 if rules._roll_kokorozuke(0, false, "c%d" % i) > 0 else 0
		legendary += 1 if rules._roll_kokorozuke(5, false, "l%d" % i) > 0 else 0
	assert_true(common < 40, "Common rarely tips (%d of 400)" % common)
	assert_true(legendary > common * 3, "Legendary tips far more often (%d vs %d)" % [legendary, common])
	UtcClock.set_shared(null)


func test_notifications_merge_and_obey_settings() -> void:
	var g := _game()
	var n := Notifications.new(g)
	var shown: Array = []
	n.posted.connect(func(note: Dictionary) -> void: shown.append(note.text))
	n.post("tip", "Hana left you 1", null, "", "%d tips", 100)
	n.post("tip", "Sota left you 2", null, "", "%d tips", 105)
	assert_eq(n.list.size(), 1, "two tips close together merge")
	assert_eq(String(n.list[0].text), "2 tips", "merged words")
	n.post("tip", "Later", null, "", "%d tips", 200)
	assert_eq(n.list.size(), 2, "far apart: a new note")
	n.set_on("ship", false)
	assert_true(n.post("ship", "The trader ship is back", null, "", "", 210).is_empty(), "a type turned off says nothing")
	n.set_dnd(true)
	var before: int = shown.size()
	n.post("resident", "Hana moved in", null, "", "", 220)
	assert_eq(shown.size(), before, "Do-not-disturb shows nothing")
	assert_eq(n.unread(), 3, "but it is kept in the bell's list")
	n.mark_all_read()
	assert_eq(n.unread(), 0, "read")
	assert_false(bool(g.to_dict().prefs.notify.ship), "settings are saved with the game")


func test_only_what_matters_and_it_clears_itself() -> void:  # (polish-01 items 9–11)
	var g := _game()
	var n := Notifications.new(g)
	assert_false(Notifications.TYPES.has("ready"), "crops or goods ready are no notification (the Farm button counts them)")
	assert_false(Notifications.TYPES.has("rare_customer"), "polish-03 #28: no rare customer notification")
	assert_true(Notifications.TYPES.has("out_of_stock") and Notifications.TYPES.has("rare_find"), "a stall out of stock and a rare find are")
	n.post("tip", "a", null, "", "", 1000)
	n.post("rare_find", "b", null, "", "", 1500)
	n.prune(1000 + Notifications.LIFETIME - 1)
	assert_eq(n.list.size(), 2, "both kept within a game day")
	n.prune(1000 + Notifications.LIFETIME + 1)
	assert_eq(n.list.size(), 1, "the older one is gone after 24 real minutes")
	n.delete_all()
	assert_eq(n.list.size(), 0, "Delete all")
