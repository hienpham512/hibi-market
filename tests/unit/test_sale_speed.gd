extends "res://tests/test_case.gd"
## D269: each sale takes about 5 s at a level-1 place; upgrades and sellers make it quicker.


func test_sale_time() -> void:
	assert_near(MarketVisitors.sale_seconds(1, 0, 0.0), 5.0, 0.01, "about 5 s a customer at level 1")
	assert_true(MarketVisitors.sale_seconds(3, 0, 0.0) < MarketVisitors.sale_seconds(2, 0, 0.0), "each level quicker")
	assert_near(MarketVisitors.sale_seconds(20, 0, 0.0), 2.0, 0.01, "never under 40%")
	assert_true(MarketVisitors.sale_seconds(1, 1, 1.0) < MarketVisitors.sale_seconds(1, 0, 0.0), "a seller speeds it up")


func test_seats_are_bought_and_keep_lines_waiting() -> void:  # (polish-01 item 13)
	var g := GameState.new()
	g.saving = false
	g.load_data()
	g.coins = 5000
	g.lots = {"p1": "yakitori"}
	var kitchen := StallKitchen.new(g)
	var backend := LocalBackend.new()
	kitchen.register(backend)
	assert_eq(StallKitchen.seats(g, "p1"), 0, "none to start")
	var r: BackendResult = backend.submit(BackendRequest.new(&"buy_seat", {"store": "p1"}))
	assert_true(r.accepted and StallKitchen.seats(g, "p1") == 1 and g.coins == 5000 - StallKitchen.SEAT_PRICES[0], "one seat bought")
	for i: int in 3:
		backend.submit(BackendRequest.new(&"buy_seat", {"store": "p1"}))
	assert_eq(backend.submit(BackendRequest.new(&"buy_seat", {"store": "p1"})).error, &"fully_upgraded", "at most four")
	assert_true(MarketVisitors.SEAT_PATIENCE > 0.0 and is_equal_approx(MarketVisitors.EAT_ON_SEAT.x, 7.5) and is_equal_approx(MarketVisitors.EAT_RESTING.y, 15.0),
		"seats add patience; D730: ×1.25: 7.5–10 s on a seat, 12.5–15 s resting")
	g.free()
