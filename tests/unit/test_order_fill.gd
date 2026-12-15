extends "res://tests/test_case.gd"
## D816: an order's items filled one by one (out of the storehouse, so nobody else takes them), the rest with Fill all;
## what is in an order comes back when it is changed.

var clock: FixedUtcClock
var game: GameState
var backend: LocalBackend


func _setup() -> void:
	clock = FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.level = 10
	game.coins = 10000
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_fill_items_then_all() -> void:
	_setup()
	game.orders = [{"id": "o1", "items": {"daikon": 4, "cabbage": 2}, "coins": 100, "fox": 0, "xp": 5}]
	game.storehouse = {"daikon": 3}
	var r: BackendResult = _ask(&"fill_order_item", {"list": "orders", "id": "o1", "item": "daikon"})
	assert_true(r.accepted and int(r.data.count) == 3, "the 3 in the storehouse go in")
	assert_eq(game.count(&"daikon"), 0, "out of the storehouse: nobody else takes them")
	assert_eq(OrderRules.still_needed(game.orders[0], "daikon"), 1, "one more needed")
	assert_eq(_ask(&"fill_order_item", {"list": "orders", "id": "o1", "item": "cabbage"}).error, &"missing_ingredients", "none to put in")
	assert_false(_ask(&"fill_order", {"order": "o1"}).accepted, "Fill all waits for the rest")
	game.add_item(&"daikon", 1)
	game.add_item(&"cabbage", 2)
	var coins: int = game.coins
	assert_true(_ask(&"fill_order", {"order": "o1"}).accepted, "Fill all takes only what is still needed")
	assert_eq(game.count(&"daikon"), 0, "the last daikon used")
	assert_true(game.coins > coins, "paid")
	game.orders = [{"id": "o2", "items": {"daikon": 2}, "coins": 50, "fox": 0, "xp": 5}]
	game.add_item(&"daikon", 2)
	_ask(&"fill_order_item", {"list": "orders", "id": "o2", "item": "daikon"})
	assert_true(_ask(&"change_order", {"list": "orders", "id": "o2", "pay": "coins"}).accepted, "changed")
	assert_eq(game.count(&"daikon"), 2, "what was put in comes back")
	game.free()
	UtcClock.set_shared(null)
