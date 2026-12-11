extends "res://tests/test_case.gd"
## The market built from scratch (D75, game-flow.md section 9): the grid's fixed cells, the placement rules and their
## reasons, paths and connection, free moving and storing, blueprints, undo, land plots, the save.

var clock: FixedUtcClock
var game: GameState
var backend: LocalBackend
var rules: MarketRules


func _setup() -> void:
	clock = FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.coins = 5000
	game.level = 10
	MarketWorld.seed_new_game(game)
	backend = LocalBackend.new()
	rules = MarketRules.new(game)
	rules.register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


## A land cell in the starting plot, with a free row of land south of it (found from the grid, not hard-coded).
func _free_land(grid: MarketGrid, w: int, d: int) -> Vector2i:
	for y: int in range(10, MarketGrid.SIZE.y - d - 1):
		for x: int in range(10, MarketGrid.SIZE.x - w - 1):
			var ok: bool = true
			for yy: int in d + 1:
				for xx: int in w:
					var c := Vector2i(x + xx, y + yy)
					ok = ok and grid.kind(c) == "land" and grid.owned_cell(c) and not grid.taken(c)
			if ok:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func test_the_fixed_map_and_the_ruins() -> void:
	_setup()
	var grid: MarketGrid = rules.market_grid()
	var kinds: Dictionary = {}
	for i: int in grid.kinds.size():
		kinds[grid.kinds[i]] = true
	assert_true(kinds.has(0) and kinds.has(2) and kinds.has(3), "the map has land, shallow and deep water")
	assert_true(grid.walkable(MarketGrid.ROAD_START), "the old road starts at the map's edge")
	assert_true(grid.connected().size() > 10, "the road, the old bridge and the gate are one walk")
	assert_eq(_ask(&"store_piece", {"uid": "f1"}).error, &"fixed", "the ruins stay")
	game.free()


func test_placed_freely_a_path_is_laid() -> void:
	_setup()
	var grid: MarketGrid = rules.market_grid()
	var near: Vector2i = Vector2i(-1, -1)
	var net: Dictionary = grid.connected()
	var d: BuildPieceData = MarketGrid.piece_data(&"sweets_stall")
	for c: Vector2i in net:  # (a spot 3 cells off the road: placed there, its path is laid)
		for at: Vector2i in [c + Vector2i(0, -5), c + Vector2i(3, -2)]:
			if near.x < 0 and grid.check(d, at, 0) == &"no_path" and not grid.route_to_road(d, at, 0).is_empty():
				near = at
	assert_true(near.x >= 0, "a free spot off the paths")
	var r: BackendResult = _ask(&"place_piece", {"id": "sweets_stall", "x": near.x, "z": near.y, "turn": 0})
	assert_true(r.accepted, "placed without a path (the owner, 8 Dec)")
	assert_true((r.data.path as Array).size() > 0, "a dirt path laid to it")
	var g2: MarketGrid = rules.market_grid()
	assert_true(g2.reaches_road(String(r.data.uid), g2.connected()), "its front joins the road")
	var count: int = game.market_pieces.size()
	assert_true(_ask(&"undo_place", {"uid": r.data.uid}).accepted, "undone")
	assert_eq(game.market_pieces.size(), count - 1 - (r.data.path as Array).size(), "its path went with it")
	game.free()


func test_placing_needs_land() -> void:
	_setup()
	var grid: MarketGrid = rules.market_grid()
	var at: Vector2i = _free_land(grid, 2, 2)
	assert_true(at.x >= 0, "free land in the starting plot")
	for x: int in 2:
		assert_true(_ask(&"place_piece", {"id": "dirt_path", "x": at.x + x, "z": at.y + 2, "turn": 0}).accepted, "a path tile")
	var coins: int = game.coins
	assert_true(_ask(&"place_piece", {"id": "sweets_stall", "x": at.x, "z": at.y, "turn": 0}).accepted, "the stall by the path")
	assert_eq(game.coins, coins - MarketGrid.piece_data(&"sweets_stall").cost, "paid")
	assert_eq(_ask(&"place_piece", {"id": "dirt_path", "x": at.x, "z": at.y, "turn": 0}).error, &"occupied", "no path under a stall")
	assert_true(game.lots.values().has("sweets_store"), "a shop of the town: it sells sweets")
	game.free()


func test_water_land_and_bridges() -> void:
	_setup()
	var grid: MarketGrid = rules.market_grid()
	var deep := Vector2i(-1, -1)
	for i: int in grid.kinds.size():
		var c := Vector2i(i % MarketGrid.SIZE.x, i / MarketGrid.SIZE.x) + MarketGrid.MIN
		if grid.kinds[i] == 3 and grid.owned_cell(c):
			deep = c
			break
	assert_true(deep != Vector2i(-1, -1), "deep water in the starting plot (the lake)")
	assert_eq(_ask(&"place_piece", {"id": "townhouse", "x": deep.x, "z": deep.y, "turn": 0}).error, &"deep_water", "no house on deep water")
	assert_eq(_ask(&"place_piece", {"id": "dirt_path", "x": 66, "z": 2, "turn": 0}).error, &"outside_land", "not on land not owned")
	var at: Vector2i = _free_land(grid, 2, 4)
	assert_eq(_ask(&"place_piece", {"id": "stone_bridge", "x": at.x, "z": at.y, "turn": 0}).error, &"bridge_ends", "a bridge must cross water")
	game.free()


## Polish-03 #3 (the owner: "the bridge must cross the river fully, bank to bank"): each town crossing has a spot where
## a bridge stands with both ends on the banks; on the edge of the eastern river's pool (on dry land, the water only
## under one side), as an older save had one, it does not stand; every bridge spot found crosses running water.
func test_bridges_cross_bank_to_bank() -> void:
	_setup()
	var grid: MarketGrid = rules.market_grid()
	for entry: Array in MarketWorld.TOWN_BRIDGES:
		var d: BuildPieceData = MarketGrid.piece_data(StringName(entry[0]))
		var found: bool = false
		for dy: int in range(-4, 5):
			for dx: int in range(-4, 5):
				for t: int in 2:
					found = found or grid.crossing(d, entry[1] + Vector2i(dx, dy), t) == &""
		assert_true(found, "%s crosses near %s" % [entry[0], entry[1]])
	var stone: BuildPieceData = MarketGrid.piece_data(&"stone_bridge")
	assert_eq(grid.crossing(stone, Vector2i(48, 50), 0), &"bridge_ends", "not beside the eastern river's pool")
	var spots: int = 0
	for y: int in MarketGrid.SIZE.y:
		for x: int in MarketGrid.SIZE.x:
			for t: int in 2:
				var at: Vector2i = Vector2i(x, y) + MarketGrid.MIN
				if grid.crossing(stone, at, t) != &"":
					continue
				spots += 1
				var s: Vector2i = stone.turned_size(t)
				var first: Vector2i = at
				var last: Vector2i = Vector2i(at.x, at.y + s.y - 1) if t == 0 else Vector2i(at.x + s.x - 1, at.y)
				assert_true(grid.kind(first) in ["land", "shore", "slope"] and grid.kind(last) in ["land", "shore", "slope"], "both ends on the banks")
	assert_true(spots > 0, "somewhere to put a stone bridge")
	game.free()


func test_moving_storing_undo_blueprints() -> void:
	_setup()
	var grid: MarketGrid = rules.market_grid()
	var at: Vector2i = _free_land(grid, 1, 1)
	var r: BackendResult = _ask(&"place_piece", {"id": "decor_bench_wood", "x": at.x, "z": at.y, "turn": 0})
	assert_true(r.accepted, "a bench")
	var coins: int = game.coins
	assert_true(_ask(&"move_piece", {"uid": r.data.uid, "x": at.x + 1, "z": at.y, "turn": 1}).accepted and game.coins == coins, "moving is free")
	assert_true(_ask(&"store_piece", {"uid": r.data.uid}).accepted and int(game.build_inventory.get("decor_bench_wood", 0)) == 1, "stored, free")
	var again: BackendResult = _ask(&"place_piece", {"id": "decor_bench_wood", "x": at.x, "z": at.y, "turn": 0})
	assert_true(again.accepted and game.coins == coins and not game.build_inventory.has("decor_bench_wood"), "placed again from the inventory")
	var bought: BackendResult = _ask(&"place_piece", {"id": "decor_toro", "x": at.x + 1, "z": at.y, "turn": 0})
	assert_true(_ask(&"undo_place", {"uid": bought.data.uid}).accepted and game.coins == coins, "undo gives the money back")
	var spot: Vector2i = _free_land(rules.market_grid(), 2, 2)
	var plan: BackendResult = _ask(&"place_piece", {"id": "tea_stall", "x": spot.x, "z": spot.y, "turn": 0, "blueprint": true})
	assert_true(plan.accepted and game.coins == coins, "a blueprint costs nothing (even without its path yet)")
	for x: int in 2:
		_ask(&"place_piece", {"id": "dirt_path", "x": spot.x + x, "z": spot.y + 2, "turn": 0})
	coins = game.coins
	assert_true(_ask(&"build_blueprint", {"uid": plan.data.uid}).accepted and game.coins == coins - MarketGrid.piece_data(&"tea_stall").cost, "built, paid")
	game.free()


func test_land_and_the_walk_network() -> void:
	_setup()
	game.add_item(&"land_deed", 1)  # (D223: land takes a deed)
	assert_true(_ask(&"buy_plot", {"plot": "east_town"}).accepted and game.land_plots.has("east_town"), "more land")
	var grid: MarketGrid = rules.market_grid()
	var net: Array = grid.walk_network()
	var before: int = (net[0] as PackedVector2Array).size()
	var island: Vector2i = _free_land(grid, 1, 1)
	_ask(&"place_piece", {"id": "dirt_path", "x": island.x, "z": island.y, "turn": 0})
	assert_eq((rules.market_grid().walk_network()[0] as PackedVector2Array).size(), before, "a path not joined to the road: nobody walks there")
	var back := GameState.new()
	back.from_dict(JSON.parse_string(JSON.stringify(game.to_dict())))
	assert_eq(back.market_pieces.size(), game.market_pieces.size(), "the market is saved")
	back.free()
	game.free()


func test_selling_a_piece_back_for_half() -> void:  # (polish-01 item 16)
	_setup()
	var grid: MarketGrid = rules.market_grid()
	var at: Vector2i = _free_land(grid, 1, 1)
	var r: BackendResult = _ask(&"place_piece", {"id": "decor_toro", "x": at.x, "z": at.y, "turn": 0})
	assert_true(r.accepted, "a lantern placed")
	var d: BuildPieceData = MarketGrid.piece_data(&"decor_toro")
	var coins: int = game.coins
	var uid: String = String(r.data.uid)
	game.stock[uid] = {"daikon": 3}  # (as a stall's shelf would be)
	var sold: BackendResult = _ask(&"sell_piece", {"uid": uid})
	assert_true(sold.accepted and game.coins == coins + int(floor(d.cost * MarketRules.RESELL_SHARE)), "half its price back")
	assert_eq(game.count(&"daikon"), 3, "its goods back in the storehouse")
	assert_false(game.build_inventory.has("decor_toro"), "sold, not stored")
	var spot: Vector2i = _free_land(rules.market_grid(), 2, 2)
	var plan: BackendResult = _ask(&"place_piece", {"id": "tea_stall", "x": spot.x, "z": spot.y, "turn": 0, "blueprint": true})
	coins = game.coins
	assert_true(_ask(&"sell_piece", {"uid": plan.data.uid}).accepted and game.coins == coins, "a blueprint, never paid, gives nothing")
	game.free()
