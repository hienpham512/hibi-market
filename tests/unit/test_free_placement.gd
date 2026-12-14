extends "res://tests/test_case.gd"
## D570 (the owner: "the player puts things anywhere, even on water; 3-5 sizes; on water under or upon it"): free
## placement on the market's map; a piece's size and its water mode, through the rules.

var game: GameState
var backend: LocalBackend
var rules: MarketRules


func _setup() -> void:
	MarketGrid.free_placement = true
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.level = 30
	game.coins = 100000
	backend = LocalBackend.new()
	rules = MarketRules.new(game)
	rules.register(backend)


func test_anything_anywhere_on_the_map() -> void:
	_setup()
	var grid: MarketGrid = rules.market_grid()
	var pot: BuildPieceData = MarketGrid.piece_data(&"decor_andon")
	var house: BuildPieceData = MarketGrid.piece_data(&"vegetable_stall")
	assert_true(pot != null and house != null, "the data has both")
	assert_eq(grid.check(pot, Vector2i(2, 2), 0), &"", "a pot off the owned land, on any ground")
	assert_eq(grid.check(pot, Vector2i(-5, -5), 0), &"outside_map", "never off the map")
	var r: BackendResult = backend.submit(BackendRequest.new(&"place_piece", {"id": "vegetable_stall", "x": 3, "z": 3, "turn": 0}))
	assert_true(r.accepted, "a stall anywhere (a path laid to it when there is a way)")
	game.free()


func test_size_and_water_through_the_rules() -> void:
	_setup()
	backend.submit(BackendRequest.new(&"place_piece", {"id": "decor_andon", "x": 4, "z": 4, "turn": 0}))
	var uid: String = String(game.market_pieces.back().uid)
	assert_true(backend.submit(BackendRequest.new(&"set_piece_look", {"uid": uid, "size": 1.5})).accepted, "a size from the list")
	assert_false(backend.submit(BackendRequest.new(&"set_piece_look", {"uid": uid, "size": 7.0})).accepted, "not any size")
	assert_true(backend.submit(BackendRequest.new(&"set_piece_look", {"uid": uid, "water": "under"})).accepted, "under the water")
	assert_eq(float(game.market_pieces.back().size), 1.5, "kept on the piece")
	assert_eq(String(game.market_pieces.back().water), "under", "kept on the piece")
	assert_true(backend.submit(BackendRequest.new(&"set_piece_look", {"key": "building:cow_barn", "size": 0.8})).accepted, "a farm thing too")
	assert_eq(float(game.place_edits(&"farm").looks["building:cow_barn"].size), 0.8, "in the farm's looks")
	game.free()
