extends "res://tests/test_case.gd"
## UtcClock: real timers are start + duration in UTC seconds.


func test_real_clock_is_close_to_system_time() -> void:
	assert_near(UtcClock.shared().now(), Time.get_unix_time_from_system(), 2.0)


func test_timer_from_start_and_duration() -> void:
	var clock := FixedUtcClock.new(1000)
	assert_eq(clock.seconds_left(1000, 300), 300)
	assert_false(clock.is_done(1000, 300))
	clock.advance(299)
	assert_eq(clock.seconds_left(1000, 300), 1)
	clock.advance(1)
	assert_true(clock.is_done(1000, 300))
	clock.advance(10000)  # long offline: never negative
	assert_eq(clock.seconds_left(1000, 300), 0)


func test_shared_clock_can_be_replaced_and_restored() -> void:
	UtcClock.set_shared(FixedUtcClock.new(42))
	assert_eq(UtcClock.shared().now(), 42)
	UtcClock.set_shared(null)
	assert_true(UtcClock.shared().now() > 1700000000)
