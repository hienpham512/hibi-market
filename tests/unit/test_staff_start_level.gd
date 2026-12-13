extends "res://tests/test_case.gd"
## D500: a dearer seller or farm helper is hired at a higher level (each 15% faster); the cheapest at level 1.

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


func test_dearer_ones_start_higher() -> void:
	_setup()
	var cheap: StaffData = game.staff_types.get(&"s01_okane") as StaffData
	var dear: StaffData = game.staff_types.get(&"s12_ishida") as StaffData
	assert_true(cheap != null and dear != null, "the data has both")
	assert_true(dear.hire_cost > cheap.hire_cost and dear.start_level > cheap.start_level, "the dearer one starts higher")
	backend.submit(BackendRequest.new(&"hire_staff", {"who": "s12_ishida"}))
	assert_eq(int(game.staff["s12_ishida"].level), dear.start_level, "hired at its starting level")
	assert_true(MarketRules.staff_speed(game, "s12_ishida") > 1.0, "and so faster from the first day")
	game.free()
