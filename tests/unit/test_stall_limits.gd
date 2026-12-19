extends "res://tests/test_case.gd"
## D436: each stall its own most of each good by level (vegetables high, crafts low); a seller leaves the orders' and
## the neighbours' goods in the storehouse.


func test_limits_and_held_goods() -> void:
	var veg := load("res://data/town/vegetable_store.tres") as TownBuildingData
	var goods := load("res://data/town/goods_store.tres") as TownBuildingData
	assert_true(veg.stock_each[0] > goods.stock_each[0] and veg.stock_each[3] > goods.stock_each[3], "vegetables high, crafts low")
	assert_eq(veg.stock_each[3], 20, "vegetables: 20 at most (D442)")
	for i: int in 3:
		assert_true(veg.stock_each[i + 1] > veg.stock_each[i], "more at each level")
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.today = DayRecord.fresh(0)
	game.level = 20
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	var lot: String = "lot_test"
	game.lots[lot] = "vegetable_store"  # (a vegetable stall built)
	assert_eq(MarketRules.room(game, lot, 1).y, veg.stock_each[0], "the stall's own limit")
	game.stock[lot] = {}
	game.add_item(&"daikon", 100)
	game.taken = [{"id": "o1", "who": "c01_hana", "items": {"daikon": 95}, "ends": game.now() + 600}]
	# (D1223: what an order needs is set aside by filling it; a good not filled is free for the shops)
	assert_true(backend.submit(BackendRequest.new(&"fill_order_item", {"list": "taken", "id": "o1", "item": "daikon"})).accepted, "filled")
	assert_eq(game.count(&"daikon"), 5, "the filled daikon left the storehouse")
	var r: BackendResult = backend.submit(BackendRequest.new(&"stock", {"store": lot, "item": "daikon", "count": 100, "level": 1, "by": "s01_okane"}))
	assert_true(r.accepted, "some stocked")
	assert_eq(int(game.stock[lot].daikon), 5, "only what the order doesn't hold")
	assert_eq(game.count(&"daikon"), 0, "the order's daikon is in the order")
	assert_eq(int(game.taken[0].filled.daikon), 95, "still in it")
	game.free()


func test_restock_keeps_the_list_order() -> void:  # (D453)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.today = DayRecord.fresh(0)
	game.level = 20
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	game.lots["lot_test"] = "vegetable_store"
	game.add_item(&"daikon", 20)
	game.add_item(&"cabbage", 20)
	backend.submit(BackendRequest.new(&"setup_stall", {"store": "lot_test", "level": 1, "goods": [["daikon", 3], ["cabbage", 3]]}))
	game.stock["lot_test"] = {"cabbage": 3}  # (the daikon sold out: gone from the shelf)
	backend.submit(BackendRequest.new(&"stock", {"store": "lot_test", "item": "daikon", "count": 3, "level": 1, "by": "s01_okane"}))
	assert_eq((game.stock["lot_test"] as Dictionary).keys(), ["daikon", "cabbage"], "back in the list's order, not at the end")
	game.free()
