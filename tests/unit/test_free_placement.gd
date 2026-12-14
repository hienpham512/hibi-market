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


## An owned cell of the market and one off its land (D582).
func _cells(grid: MarketGrid) -> Array[Vector2i]:
	var mine := Vector2i(-1, -1)
	var not_mine := Vector2i(-1, -1)
	for y: int in MarketGrid.SIZE.y:
		for x: int in MarketGrid.SIZE.x:
			var c := Vector2i(x, y)
			if mine.x < 0 and grid.owned_cell(c) and grid.kind(c) not in ["shallow", "deep"] and grid.object_at.get(c) == null:
				mine = c
			if not_mine.x < 0 and not grid.owned_cell(c) and grid.kind(c) not in ["shallow", "deep"]:
				not_mine = c
	return [mine, not_mine]


func test_anywhere_on_land_you_own() -> void:
	_setup()
	var grid: MarketGrid = rules.market_grid()
	var pot: BuildPieceData = MarketGrid.piece_data(&"decor_andon")
	assert_true(pot != null, "the data has it")
	var cells: Array[Vector2i] = _cells(grid)
	assert_true(cells[0].x >= 0 and cells[1].x >= 0, "the map has owned and unowned land")
	assert_eq(grid.check(pot, cells[0], 0), &"", "a pot anywhere on the owned land")
	assert_eq(grid.check(pot, cells[1], 0), &"outside_land", "D582: not on land not bought")
	assert_eq(grid.check(pot, Vector2i(-5, -5), 0), &"outside_map", "never off the map")
	var r: BackendResult = backend.submit(BackendRequest.new(&"place_piece", {"id": "decor_andon", "x": cells[1].x, "z": cells[1].y, "turn": 0}))
	assert_false(r.accepted, "the rules refuse it off the land too")
	game.free()


func test_farm_only_on_farm_land() -> void:
	_setup()
	game.decor_owned["building:cow_barn"] = 2
	var off: BackendResult = backend.submit(BackendRequest.new(&"place_farm_building", {"id": "cow_barn", "x": 500.0, "z": 500.0}))
	assert_eq(String(off.error), "outside_land", "D582: not off the farm's land")
	game.free()


func test_size_and_water_through_the_rules() -> void:
	_setup()
	var at: Vector2i = _cells(rules.market_grid())[0]
	backend.submit(BackendRequest.new(&"place_piece", {"id": "decor_andon", "x": at.x, "z": at.y, "turn": 0}))
	var uid: String = String(game.market_pieces.back().uid)
	assert_true(backend.submit(BackendRequest.new(&"set_piece_look", {"uid": uid, "size": 1.5})).accepted, "a size from the list")
	assert_false(backend.submit(BackendRequest.new(&"set_piece_look", {"uid": uid, "size": 7.0})).accepted, "not any size")
	assert_true(backend.submit(BackendRequest.new(&"set_piece_look", {"uid": uid, "water": "under"})).accepted, "under the water")
	assert_eq(float(game.market_pieces.back().size), 1.5, "kept on the piece")
	assert_eq(String(game.market_pieces.back().water), "under", "kept on the piece")
	assert_true(backend.submit(BackendRequest.new(&"set_piece_look", {"key": "building:cow_barn", "size": 0.8})).accepted, "a farm thing too")
	assert_eq(float(game.place_edits(&"farm").looks["building:cow_barn"].size), 0.8, "in the farm's looks")
	game.free()
