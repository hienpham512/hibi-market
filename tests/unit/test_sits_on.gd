extends "res://tests/test_case.gd"
## Polish-01 item 39: some pieces sit on other pieces' surfaces (a lantern on a bridge's deck); everything else still
## refuses overlap. Every piece says what it sits on; every host its surfaces.

var clock: FixedUtcClock
var game: GameState
var rules: MarketRules
var backend: LocalBackend


func _setup() -> void:
	clock = FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.coins = 50000
	game.level = 20
	rules = MarketRules.new(game)
	backend = LocalBackend.new()
	rules.register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_every_piece_says_what_it_sits_on() -> void:
	for f: String in ResourceLoader.list_directory("res://data/build"):
		var d := load("res://data/build/" + f.trim_suffix(".remap")) as BuildPieceData
		if d == null:
			continue
		assert_false(d.sits_on.is_empty(), "%s says what it sits on" % d.id)
	for host: String in ["arched_bridge", "stone_bridge", "pier_platform", "decor_koi_pond_a", "rest_pavilion", "tea_stall",
			"decor_fence_stone_wall_a", "vegetable_stall"]:
		var hd: BuildPieceData = MarketGrid.piece_data(StringName(host))
		assert_true(hd != null and not hd.surfaces.is_empty(), "%s is a host with surfaces" % host)


func test_a_lantern_sits_on_a_bridge_deck() -> void:  # (the grid's rule, with a bridge placed on it directly)
	var grid := MarketGrid.new(null)
	var bridge: BuildPieceData = MarketGrid.piece_data(&"stone_bridge")
	grid.add("b1", bridge, Vector2i(10, 10), 0)
	var cell: Vector2i = bridge.footprint(Vector2i(10, 10), 0)[2]
	var lamp: Dictionary = grid.attach_check(MarketGrid.piece_data(&"decor_lantern_post"), cell, 0)
	assert_true(lamp.why == &"" and lamp.host == "b1" and lamp.surface == "deck", "a lantern post on the bridge's deck")
	assert_eq(grid.attach_check(MarketGrid.piece_data(&"decor_jizo_statue_a"), cell, 0).why, &"cant_sit_there", "a jizo never on a deck")
	grid.add("l1", MarketGrid.piece_data(&"decor_lantern_post"), cell, 0, false, "b1", "deck")
	assert_eq(grid.attach_check(MarketGrid.piece_data(&"decor_lantern_post"), cell, 0).why, &"occupied", "two on one spot: refused")


## A free spot of owned land, w x d cells.
func _free_land(grid: MarketGrid, w: int, d: int) -> Vector2i:
	for y: int in range(10, MarketGrid.SIZE.y - d - 1):
		for x: int in range(10, MarketGrid.SIZE.x - w - 1):
			var ok: bool = true
			for dy: int in d + 1:
				for dx: int in w:
					if grid.kind(Vector2i(x + dx, y + dy)) != "land" or not grid.owned_cell(Vector2i(x + dx, y + dy)) \
							or grid.object_at.has(Vector2i(x + dx, y + dy)) or grid.ground_at.has(Vector2i(x + dx, y + dy)):
						ok = false
			if ok:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func test_riders_move_and_store_with_their_host() -> void:
	_setup()
	var at: Vector2i = _free_land(rules.market_grid(), 4, 3)
	var pond: BackendResult = _ask(&"place_piece", {"id": "decor_koi_pond_a", "x": at.x, "z": at.y, "turn": 0})
	assert_true(pond.accepted, "a koi pond")
	var lamp: BackendResult = _ask(&"place_piece", {"id": "decor_lantern_post", "x": at.x, "z": at.y, "turn": 0})
	assert_true(lamp.accepted, "a lantern post at its rim")
	var entry: Dictionary = {}
	for p: Variant in game.market_pieces:
		if String(p.uid) == String(lamp.data.uid):
			entry = p
	assert_eq(String(entry.get("surface", "")), "rim", "on the rim")
	var g: MarketGrid = rules.market_grid()  # (polish-02 #1: the pond takes its own half-cells; a jizo can't sit on them)
	var pond_hc: Vector2i = g.pieces[String(pond.data.uid)].hc
	var jq: Array = MarketGrid.at_q(pond_hc + Vector2i(1, 0))
	assert_eq(g.place_check(MarketGrid.piece_data(&"decor_jizo_statue_a"), jq[0], 0, "", jq[1]).why, &"cant_sit_there", "no jizo on a pond")
	assert_true(_ask(&"move_piece", {"uid": pond.data.uid, "x": at.x + 1, "z": at.y, "turn": 0}).accepted, "the pond moved")
	assert_eq(Vector2i(int(entry.x), int(entry.z)), at + Vector2i(1, 0), "its lantern moved with it")
	assert_true(_ask(&"store_piece", {"uid": pond.data.uid}).accepted, "the pond stored")
	assert_eq(int(game.build_inventory.get("decor_lantern_post", 0)), 1, "its lantern went to storage first")
	assert_false(game.market_pieces.has(entry), "and off the map")
	game.free()


## D507 (the owner: "a lantern can be put on the tiles"): a lantern on a path tile (it may stand on a path: a side
## of the cell).
func test_a_lantern_stands_on_a_path_tile() -> void:
	_setup()
	var at: Vector2i = _free_land(rules.market_grid(), 1, 1)
	assert_true(_ask(&"place_piece", {"id": "cobbles", "x": at.x, "z": at.y, "turn": 0}).accepted, "a cobble tile")
	var r: BackendResult = _ask(&"place_piece", {"id": "decor_stone_lantern_small_a", "x": at.x, "z": at.y, "turn": 0, "q": 0})
	assert_true(r.accepted, "a small stone lantern on it (%s)" % r.error)
	game.free()


## D507 (the owner: "can't place the bridge across the river or on the lake to decorate"): a bridge stands on open
## water too, its ends in the water.
func test_a_bridge_stands_on_a_lake() -> void:
	var grid := MarketGrid.new(null)
	grid.owned = MarketGrid.PLOTS.keys()
	var deep: int = MarketGrid.KIND_NAMES.find("deep")
	var bridge: BuildPieceData = MarketGrid.piece_data(&"arched_bridge")
	var at := Vector2i(MarketGrid.MIN.x + 30, MarketGrid.MIN.y + 30)
	for y: int in range(at.y - 3, at.y + 9):  # (a lake: 8 x 12 cells of deep water round the bridge)
		for x: int in range(at.x - 3, at.x + 5):
			grid.kinds[(y - MarketGrid.MIN.y) * MarketGrid.SIZE.x + (x - MarketGrid.MIN.x)] = deep
	assert_eq(grid.check(bridge, at, 0), &"", "a bridge standing on the lake, its ends in the water")
	var dry := Vector2i(MarketGrid.MIN.x + 60, MarketGrid.MIN.y + 30)
	assert_eq(grid.check(bridge, dry, 0), &"bridge_ends", "never across dry land only")


## D520 (the owner: "I put a shrine and it doesn't count"): a shrine (or any attraction) placed counts toward "Build 3
## attractions", and so does one already standing.
func test_a_shrine_counts_as_an_attraction() -> void:
	_setup()
	var g: GoalData = GoalData.new()
	g.id = &"t_attr"
	g.kind = &"build_attraction"
	g.target = 3
	var before: int = game.goal_have(g)
	var at: Vector2i = _free_land(rules.market_grid(), 1, 1)
	assert_true(_ask(&"place_piece", {"id": "decor_shrine_mini_a", "x": at.x, "z": at.y, "turn": 0}).accepted, "a small shrine")
	assert_eq(game.goal_have(g), before + 1, "it counts as an attraction")
	assert_true(MarketRules.is_attraction(game, MarketGrid.piece_data(&"decor_shrine_mini_a")), "and says so")
	game.free()


## D526: a new home welcomes as many newcomers as it holds, at once (once); put back, its people move out.
func test_home_welcome_and_move_out() -> void:
	_setup()
	game.residents.clear()
	var at: Vector2i = _free_land(rules.market_grid(), 4, 5)
	var placed: BackendResult = _ask(&"place_piece", {"id": "townhouse", "x": at.x, "z": at.y, "turn": 0})
	assert_true(placed.accepted, "a home (%s)" % placed.error)
	var uid: String = String(placed.data.uid)
	var holds: int = game.housing()
	assert_true(holds >= 1, "it holds someone")
	var r: BackendResult = _ask(&"welcome_home", {"home": uid, "profiles": ["c01_hana", "c02_kenta", "c03_mio", "c04_fumi", "c05_genzo"]})
	assert_true(r.accepted and (r.data.came as Array).size() == mini(holds, 5), "as many as it holds move in at once")
	assert_eq(_ask(&"welcome_home", {"home": uid, "profiles": ["c06_yui"]}).error, &"bad_request", "once per home")
	assert_true(_ask(&"store_piece", {"uid": uid}).accepted, "the home put back")
	assert_eq(game.residents.size(), 0, "its people moved out")
	assert_eq(game.moved_out.size(), (r.data.came as Array).size(), "and the player is told")
	game.free()
