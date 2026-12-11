extends "res://tests/test_case.gd"
## D269: each sale takes about 5 s at a level-1 place; upgrades and sellers make it quicker.


func test_sale_time() -> void:
	assert_near(MarketVisitors.sale_seconds(1, 0, 0.0), 5.0, 0.01, "about 5 s a customer at level 1")
	assert_true(MarketVisitors.sale_seconds(3, 0, 0.0) < MarketVisitors.sale_seconds(2, 0, 0.0), "each level quicker")
	assert_near(MarketVisitors.sale_seconds(20, 0, 0.0), 2.0, 0.01, "never under 40%")
	assert_true(MarketVisitors.sale_seconds(1, 1, 1.0) < MarketVisitors.sale_seconds(1, 0, 0.0), "a seller speeds it up")
