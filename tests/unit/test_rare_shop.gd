extends "res://tests/test_case.gd"
## D417 (the owner 12 Dec): rare seeds and trees at Tama's store, paid with kokorozuke (night tips), medium dear.


func test_buy_rare_with_kokorozuke() -> void:
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.today = DayRecord.fresh(0)
	var crops: Array[ItemData] = RareSeeds.rare_crops(game)
	assert_false(crops.is_empty(), "rare crops to sell")
	var seed: ItemData = crops[0]
	var price: int = RareSeeds.seed_price(seed)
	assert_true(price >= 4 and price <= 12, "a packet 4-12 kokorozuke (%d)" % price)
	game.kokorozuke = price - 1
	assert_eq(RareSeeds.buy(game, "seed", String(seed.id)).error, &"not_enough_fox", "short of kokorozuke: refused")
	game.kokorozuke = price + RareSeeds.TREE_PRICE
	var coins: int = game.coins
	var r: BackendResult = RareSeeds.buy(game, "seed", String(seed.id))
	assert_true(r.accepted and int(game.seeds.get(String(seed.id), 0)) == RareSeeds.PACK, "a packet of rare seeds")
	assert_eq(game.coins, coins, "no coins spent: kokorozuke only")
	var t: BackendResult = RareSeeds.buy(game, "tree", RareSeeds.TREES[0])
	assert_true(t.accepted and int(game.build_inventory.get(RareSeeds.TREES[0], 0)) == 1, "a rare tree to place")
	assert_eq(game.kokorozuke, 0, "all spent")
	assert_eq(RareSeeds.buy(game, "seed", "rice").error, &"bad_request", "only rare crops")
	game.free()
