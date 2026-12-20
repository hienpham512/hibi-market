extends "res://tests/test_case.gd"
## D1319: build mode on Hoshimi-jima once the keeper's house is repaired: decorations only, sold back like the farm's.

var clock: FixedUtcClock
var game: GameState
var backend: LocalBackend
var rules: BuildRules


func before_each() -> void:
	clock = FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	backend = LocalBackend.new()
	rules = BuildRules.new(game)
	rules.register(backend)


func after_each() -> void:
	game.free()
	UtcClock.set_shared(null)


func _a_decoration() -> Dictionary:
	var cat := load(BuildRules.CATALOG) as DecorCatalog
	for e: Dictionary in cat.entries:
		if String(e.kind) == "decor":
			return e
	return {}


func test_the_island_opens_with_the_keeper_house() -> void:
	assert_false(BuildMode.island_allowed(game), "not before the keeper's house")
	IslandRules._i(game).restored.append("keeper_house")
	assert_true(BuildMode.island_allowed(game), "the keeper's house repaired: build mode")


func test_only_decorations_go_on_the_island() -> void:
	assert_true(BuildMode.island_entry({"kind": "decor"}), "a decoration")
	assert_false(BuildMode.island_entry({"kind": "stall"}), "no stalls")
	assert_false(BuildMode.island_entry({}), "nothing else")


func test_an_island_decoration_sells_back() -> void:
	var e: Dictionary = _a_decoration()
	assert_false(e.is_empty(), "the catalogue has a decoration")
	var model: String = String(e.model)
	(game.place_edits(&"island").added as Array).append({"model": model, "kind": 0, "x": 1.0, "z": 2.0, "yaw": 0.0, "atmosphere": -1})
	var before: int = game.coins
	var r: BackendResult = backend.submit(BackendRequest.new(&"sell_decor", {"model": model, "added": 0, "place": "island"}))
	assert_true(r.accepted, "sold")
	assert_eq(game.coins, before + int(e.cost) / 2, "half its price back")
	assert_true(bool((game.place_edits(&"island").added[0] as Dictionary).get("removed", false)), "gone from the island")
	var again: BackendResult = backend.submit(BackendRequest.new(&"sell_decor", {"model": model, "added": 0, "place": "island"}))
	assert_false(again.accepted, "not twice")


func test_the_island_own_pieces_cannot_be_sold() -> void:
	var e: Dictionary = _a_decoration()
	var r: BackendResult = backend.submit(BackendRequest.new(&"sell_decor", {"model": String(e.model), "index": 0, "place": "island"}))
	assert_false(r.accepted, "only what the player set down there")
	var r2: BackendResult = backend.submit(BackendRequest.new(&"sell_decor", {"model": String(e.model), "added": 0, "place": "market"}))
	assert_false(r2.accepted, "no other places")
