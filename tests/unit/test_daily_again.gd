extends "res://tests/test_case.gd"
## D890: today's challenges done and claimed, another list for the same day, paid in coins, materials and a few
## kokorozuke; refused before the list is claimed or without the price; each more costs more.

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
	game.level = 12
	game.story_seen.append(-2)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_a_new_list_for_a_price() -> void:
	_setup()
	assert_true(_ask(&"daily_new", {}).accepted, "today's list")
	assert_eq(_ask(&"daily_again", {}).error, &"not_ready", "not before today's is done and claimed")
	game.day_orders["done"] = true
	game.day_orders["claimed"] = true
	game.coins = 0
	assert_eq(_ask(&"daily_again", {}).error, &"not_enough_coins", "it costs coins")
	var price: Dictionary = DailyOrders.again_price(game)
	game.coins = int(price.coins) + 10
	game.fox = int(price.kokoro) + 1
	for k: Variant in price.items:
		game.add_item(StringName(String(k)), int(price.items[k]))
	var r: BackendResult = _ask(&"daily_again", {})
	assert_true(r.accepted, "a new list")
	assert_eq(game.coins, 10, "the coins paid")
	assert_eq(game.fox, 1, "a few kokorozuke paid")
	assert_false(bool(game.day_orders.claimed) or bool(game.day_orders.done), "a fresh list to do")
	assert_eq(int(game.day_orders.get("again", 0)), 1, "the first more today")
	game.day_orders["claimed"] = true
	assert_true(int(DailyOrders.again_price(game).coins) > int(price.coins), "the next costs more")
	UtcClock.set_shared(null)
