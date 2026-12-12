extends "res://tests/test_case.gd"
## D411–D412 (the owner 12 Dec): sellers sell faster; the keepers grow the ingredients their factories run short of.


func test_a_seller_sells_faster() -> void:
	assert_near(MarketVisitors.sale_seconds(1, 1, 1.0), 5.0 / 1.8, 0.01, "one seller: a sale in 5 / 1.8 s (was 5 / 1.35)")


func test_ingredients_short_for_the_feed_mill() -> void:
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.level = 30
	var play := GamePlay.new()
	play.game = game
	var need: Dictionary = play._ingredient_needs(["feed_mill"] as Array[String])
	assert_false(need.is_empty(), "an empty store: the feed mill's crops are short")
	for id: Variant in need:
		var it: ItemData = game.items.get(StringName(id)) as ItemData
		assert_true(it.kind in [ItemData.Kind.CROP, ItemData.Kind.FRUIT], "%s is grown on the farm" % id)
		game.add_item(StringName(id), 999)
	assert_true(play._ingredient_needs(["feed_mill"] as Array[String]).is_empty(), "plenty stored: nothing short")
	play.free()
	game.free()
