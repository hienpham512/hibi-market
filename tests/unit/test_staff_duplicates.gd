extends "res://tests/test_case.gd"
## D406 (the owner 12 Dec): the same helper or staff can be hired more than once: "<id>", then "<id>#2", "<id>#3";
## each paid for, named with its number, given its own job.


func test_hire_the_same_helper_twice() -> void:
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.today = DayRecord.fresh(0)
	game.level = 20
	game.coins = 5000
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	var base: String = ""
	for d: StaffData in game.staff_types.values():
		if d.role == StaffData.Role.HELPER and d.fixed_job.is_empty():
			base = String(d.id)
			break
	assert_true(base != "", "a farm helper type to hire")
	var cost: int = game.staff_type(base).hire_cost
	var r1: BackendResult = backend.submit(BackendRequest.new(&"hire_staff", {"who": base}))
	var r2: BackendResult = backend.submit(BackendRequest.new(&"hire_staff", {"who": base}))
	assert_true(r1.accepted and r2.accepted, "hired twice")
	assert_eq(String(r2.data.who), base + "#2", "the second one is '%s#2'" % base)
	assert_true(game.staff.has(base) and game.staff.has(base + "#2"), "both on the staff")
	assert_eq(game.coins, 5000 - 2 * cost, "each paid for")
	assert_true(game.staff_type(base + "#2") == game.staff_type(base), "the same type")
	assert_true(game.staff_name(base + "#2").ends_with(" 2"), "named with its number")
	var a: BackendResult = backend.submit(BackendRequest.new(&"assign_staff", {"who": base + "#2", "job": "orchard"}))
	assert_true(a.accepted, "the second one gets its own job")
	assert_eq(String(game.staff[base + "#2"].job), "orchard", "its job")
	game.free()
	UtcClock.set_shared(null)
