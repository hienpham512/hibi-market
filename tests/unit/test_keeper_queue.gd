extends "res://tests/test_case.gd"
## D431: the order keeper works for every kind of order, the order takers' first; goods an earlier order still needs are
## kept for it.


func test_queue_order_and_holding() -> void:
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.taken = [{"id": "t1", "who": "c01_hana", "items": {"daikon": 3}, "ends": 900},
		{"id": "t2", "who": "c02_kenta", "items": {"egg": 1}, "ends": 2000, "taken_by": "s01_okane"}]
	game.requests = {"c03_mio": {"item": "egg", "count": 2, "coins": 40}}
	game.orders = [{"id": "b1", "items": {"daikon": 2}, "coins": 30, "xp": 2, "fox": 0}]
	var q: Array = MarketRules.keeper_queue(game)
	assert_eq(q.map(func(e: Dictionary) -> String: return "%s:%s" % [e.kind, e.id]),
		["taken:t2", "taken:t1", "request:c03_mio", "board:b1"], "the takers' orders, the taken, the neighbours', the board")
	game.add_item(&"daikon", 2)
	assert_true(MarketRules.keeper_ready(game).is_empty(), "the board's 2 daikon are held for the taken order before it")
	var need: Dictionary = MarketRules.keeper_needs(game)
	# (D821: while a taken order still lacks something, only the taken orders' needs are worked on)
	assert_eq(int(need.get("egg", 0)), 1, "the taker's order's egg first (the neighbour's later)")
	assert_eq(int(need.get("daikon", 0)), 1, "daikon: 1 more for the taken order (the board's later)")
	game.add_item(&"egg", 1)
	game.add_item(&"daikon", 1)
	need = MarketRules.keeper_needs(game)
	assert_eq(int(need.get("egg", 0)), 2, "the taken orders covered: the neighbour's eggs")
	assert_eq(int(need.get("daikon", 0)), 2, "and the board's daikon")
	assert_eq(need.keys()[0], "egg", "the first order's goods first")
	game.add_item(&"egg", 1)
	assert_eq(String(MarketRules.keeper_ready(game).get("id", "")), "t2", "the taker's order is ready first")
	game.free()


func test_what_is_cooking_counts() -> void:  # (D440)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.taken = [{"id": "t1", "who": "c01_hana", "items": {"mochi": 2}, "ends": 900}]
	assert_eq(int(MarketRules.keeper_needs(game).get("mochi", 0)), 2, "two mochi short")
	game.queues["sweets_kitchen"] = [{"recipe": "mochi"}]
	game.crafting["sweets_kitchen"] = {"recipe": "mochi", "start": 0, "end": 99}
	assert_true(MarketRules.keeper_needs(game).is_empty(), "two cooking: nothing more to make, on to the next order")
	game.free()

