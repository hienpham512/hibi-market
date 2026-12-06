extends "res://tests/test_case.gd"
## GameClock: 1 real second = 1 game minute, periods, server sync and easing.

var clock: Node


func before_each() -> void:
	clock = tree.root.get_node(^"GameClock")


## Puts the device clock at `seconds` after the epoch (before any sync).
func _at(seconds: float) -> void:
	clock.fake_device_ms = (clock.epoch + seconds) * 1000.0


func test_day_one_starts_at_six_at_dawn() -> void:
	_at(0.0)
	assert_eq(clock.day(), 1)
	assert_near(clock.hour(), 6.0, 0.001)
	assert_eq(clock.period(), &"dawn")


func test_one_real_second_is_one_game_minute() -> void:
	_at(1.0)
	assert_near(clock.minute_of_day(), 361.0, 0.001, "06:01")
	_at(60.0)
	assert_near(clock.minute_of_day(), 420.0, 0.001, "one real minute = one game hour: 07:00")
	_at(24.0 * 60.0)  # 24 real minutes later: the next day, same time
	assert_eq(clock.day(), 2)
	assert_near(clock.hour(), 6.0, 0.001)


func test_periods_follow_the_lighting_doc() -> void:
	var expected: Dictionary = {0.0: &"night", 4.99: &"night", 5.0: &"dawn", 7.0: &"morning", 11.0: &"afternoon",
		16.0: &"golden_hour", 18.0: &"omagatoki", 18.99: &"omagatoki", 19.0: &"night", 23.9: &"night"}
	for at_hour: float in expected:
		assert_eq(clock.period_at(at_hour), expected[at_hour], "at %s" % at_hour)


func test_every_period_has_a_name() -> void:
	for entry: Array in clock.PERIODS:
		assert_true(clock.PERIOD_NAMES.has(entry[1]), "name for %s" % entry[1])


func test_spirits_shop_at_night_and_humans_by_day() -> void:
	assert_true(clock.is_spirit_time(22.0))
	assert_true(clock.is_spirit_time(2.0))
	assert_false(clock.is_spirit_time(12.0))
	assert_false(clock.is_spirit_time(18.5), "ōmagatoki is the change, not yet night")


func test_first_sync_jumps_to_the_server_time() -> void:
	_at(0.0)
	clock.fake_ticks_ms = 1000.0
	clock.sync({"server_ms": (clock.epoch + 10.0) * 1000.0})
	assert_true(clock.is_synced())
	assert_near(clock.minute_of_day(), 370.0, 0.001, "06:10")


func test_after_sync_time_counts_with_ticks_not_the_device_clock() -> void:
	clock.fake_ticks_ms = 0.0
	clock.sync({"server_ms": clock.epoch * 1000.0})
	clock.fake_device_ms = 0.0  # someone changes the computer's clock: ignored
	clock.fake_ticks_ms = 2000.0  # two real seconds pass
	assert_near(clock.minute_of_day(), 362.0, 0.001)


func test_small_correction_is_eased_in() -> void:
	clock.fake_ticks_ms = 0.0
	clock.sync({"server_ms": clock.epoch * 1000.0})
	clock.server_ms()
	clock.fake_ticks_ms = 10000.0
	var shown_before: float = clock.server_ms()
	# The server says we are 2 s ahead: shown time must not jump back.
	clock.sync({"server_ms": clock.epoch * 1000.0 + 8000.0})
	assert_near(clock.server_ms(), shown_before, 1.0, "no jump at the re-sync")
	clock.fake_ticks_ms = 15000.0  # 5 s later: 5 * 400 ms = all 2 s eased away
	assert_near(clock.server_ms(), clock.epoch * 1000.0 + 13000.0, 1.0)


func test_large_correction_snaps() -> void:
	clock.fake_ticks_ms = 0.0
	clock.sync({"server_ms": clock.epoch * 1000.0})
	clock.sync({"server_ms": clock.epoch * 1000.0 + 600000.0})  # 10 minutes off
	assert_near(clock.server_ms(), clock.epoch * 1000.0 + 600000.0, 1.0)


func test_period_changed_is_emitted_once_per_change() -> void:
	var seen: Array[StringName] = []
	var listener: Callable = func(p: StringName) -> void: seen.append(p)
	clock.period_changed.connect(listener)
	_at(0.0)
	clock.check_period()  # (reset already read 'morning' from the real clock or this one)
	seen.clear()
	_at(300.0)  # 5 real minutes = 5 game hours -> 11:00, afternoon
	clock.check_period()
	clock.check_period()
	clock.period_changed.disconnect(listener)
	assert_eq(seen, [&"afternoon"] as Array[StringName])


func test_clock_text_by_language() -> void:
	assert_eq(clock.clock_text(14.0 * 60.0 + 5.0, "en"), "2:05 PM")
	assert_eq(clock.clock_text(0.0, "en"), "12:00 AM")
	assert_eq(clock.clock_text(14.0 * 60.0 + 5.0, "ja"), "14:05")
