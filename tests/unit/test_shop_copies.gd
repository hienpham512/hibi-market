extends "res://tests/test_case.gd"
## D778: a second market shop of a kind only once the first stands at its top level (and none waits in storage).

var game: GameState
var backend: LocalBackend


func _setup() -> void:
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.level = 30
	game.coins = 100000
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _buy(piece: String, qty: int = 1) -> BackendResult:
	return backend.submit(BackendRequest.new(&"pay_build_cart", {"items": [{"key": "piece:" + piece, "qty": qty}], "confirmed": true}))


func test_second_shop() -> void:
	_setup()
	var piece: String = "vegetable_stall"
	var d: BuildPieceData = MarketGrid.piece_data(StringName(piece))
	assert_true(d != null and d.town != &"", "the vegetable stall builds a shop")
	assert_true(_buy(piece).accepted, "the first, freely")
	assert_eq(_buy(piece).error, &"shop_waiting", "not while one waits in storage")
	game.build_inventory.erase(piece)
	game.lots["p_veg"] = String(d.town)
	game.building_levels["market:p_veg"] = 1
	assert_eq(_buy(piece).error, &"shop_upgrade", "not while the one standing is below its top level")
	var top: int = (game.town_types.get(d.town) as TownBuildingData).levels.size()
	game.building_levels["market:p_veg"] = top
	assert_eq(_buy(piece, 2).error, &"bad_request", "one at a time")
	assert_true(_buy(piece).accepted, "a second once the first is fully upgraded")
	game.free()
