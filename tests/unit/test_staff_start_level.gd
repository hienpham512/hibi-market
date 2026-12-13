extends "res://tests/test_case.gd"
## D539 (the owner: "every helper starts at level 1: the special skill is enough for the price difference"; D500 had
## dearer ones start higher): whatever the price, a new hire is level 1.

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


func test_every_hire_starts_at_level_one() -> void:
	_setup()
	for d: Variant in game.staff_types.values():
		assert_eq((d as StaffData).start_level, 1, "%s starts at level 1" % (d as StaffData).id)
	var dear: StaffData = game.staff_types.get(&"s12_ishida") as StaffData
	assert_true(dear != null, "the data has the dear one")
	backend.submit(BackendRequest.new(&"hire_staff", {"who": "s12_ishida"}))
	assert_eq(int(game.staff["s12_ishida"].level), 1, "hired at level 1")
	game.free()
