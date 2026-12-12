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


func test_the_factory_keeper_keeps_the_farms_first_factories_too() -> void:  # (D414)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	var play := GamePlay.new()
	play.game = game
	var farm := FarmBase.new()
	farm.layout = PlaceLayout.new()
	for id: String in ["sweets_kitchen", "tofu_press", "jam_kitchen"]:
		var slot := BuildingSlot.new()
		slot.id = StringName(id)
		farm.layout.buildings.append(slot)
	game.farm_built["jam_kitchen"] = true
	var shops: Array[String] = play._farm_factories(farm)
	assert_true(shops.has("sweets_kitchen") and shops.has("tofu_press"), "the farm's first factories (%s)" % ", ".join(shops))
	assert_true(shops.has("jam_kitchen"), "and the jam kitchen, built")
	game.farm_built.erase("jam_kitchen")
	assert_false(play._farm_factories(farm).has("jam_kitchen") and MarketRules.FARM_BUILD.has("jam_kitchen"), "not before it is built")
	farm.free()
	play.free()
	game.free()
