extends "res://tests/test_case.gd"
## Polish-03 #38–39: the World Map's places (Farm, Market, Woods, Mountain, the Island later) and the Mountain's first
## floor: gathered like the Woods, opened at its Town level, a serow calmed with goat feed (used up), never fought.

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
	game.coins = 5000
	game.level = 1
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


## D772: the whole mountain cleared (its gathering spots come out only where an area is cleared).
func _clear_all() -> void:
	var cleared: Dictionary = {}
	for a: int in 9:
		for o: Dictionary in MountainClear.objects(a):
			cleared["%d:%d" % [a, int(o.i)]] = true
	game.mountain = {"open": [0, 1, 2, 3, 4, 5, 6, 7, 8], "hits": {}, "cleared": cleared, "chest": {}, "caught": {}}


func _spot(group: String) -> String:
	var layout := load(MountainBase.MOUNTAIN_LAYOUT) as PlaceLayout
	for i: int in layout.pieces.size():
		if layout.pieces[i].kind == PlacePiece.Kind.GATHER and MarketRules.group_of(layout.pieces[i]) == group:
			return "gather:mountain:%d" % i
	return ""


func test_the_place_list() -> void:  # (the owner, 12 Dec: a list of places, no map)
	for id: StringName in [&"farm", &"market", &"forest", &"mountain", &"island"]:
		assert_true(PlaceList.PLACES.has(id), "%s in the list" % id)
	assert_true(PlaceList.is_open_place(&"farm", 1) and PlaceList.is_open_place(&"forest", 1), "the farm and the woods from the start")
	assert_false(PlaceList.is_open_place(&"mountain", MarketRules.MOUNTAIN_LEVEL - 1), "the mountain not before its level")
	assert_true(PlaceList.is_open_place(&"mountain", MarketRules.MOUNTAIN_LEVEL), "then open")
	assert_false(PlaceList.is_open_place(&"island", 99), "the island: later")
	assert_eq(PlaceList.line_for(&"farm", &"farm", 1), "You are here")
	assert_eq(PlaceList.line_for(&"market", &"farm", 1), "Travel")
	PlaceList.island_ship = false  # (D832: the island opens with its ship, chartered at the ticket office)
	assert_eq(PlaceList.line_for(&"island", &"farm", 99), "Charter the ship at the market's ticket office")
	assert_false(PlaceList.is_open_place(&"island", 99), "not without the ship")
	PlaceList.island_ship = true
	assert_true(PlaceList.is_open_place(&"island", 10), "the ship chartered: open from level 10")
	PlaceList.island_ship = false
	assert_eq(PlaceList.line_for(&"mountain", &"farm", 1), "Opens at Town level %d" % MarketRules.MOUNTAIN_LEVEL)


func test_the_mountain_is_gathered_like_the_woods() -> void:
	_setup()
	var rock: String = _spot("rock")
	assert_false(rock.is_empty(), "rocks on the mountain")
	game.farm_items["tool_pickaxe"] = 1
	assert_eq(backend.submit(BackendRequest.new(&"gather", {"spot": rock})).error, &"locked", "not before its Town level")
	game.level = MarketRules.MOUNTAIN_LEVEL
	if MountainClear.area_at(Vector2((load(MountainBase.MOUNTAIN_LAYOUT) as PlaceLayout).pieces[int(rock.get_slice(":", 2))].position.x,
			(load(MountainBase.MOUNTAIN_LAYOUT) as PlaceLayout).pieces[int(rock.get_slice(":", 2))].position.z)) >= 0:
		assert_eq(backend.submit(BackendRequest.new(&"gather", {"spot": rock})).error, &"area_uncleared", "its area cleared first (D772)")
	_clear_all()
	var r: BackendResult = backend.submit(BackendRequest.new(&"gather", {"spot": rock}))
	assert_true(r.accepted, "a rock broken with the pickaxe")
	assert_true(String(r.data.item) in ["stone", "iron_ore", "clay"], "it gives stone (%s)" % r.data.item)
	assert_true(MarketRules.gather_left(game, rock) > 0, "it grows back in a while")
	for group: String in ["ore", "herb", "forage", "serow"]:
		assert_false(_spot(group).is_empty(), "%s spots on the mountain" % group)
	_teardown()


func test_a_serow_is_caught_with_a_trap() -> void:
	# D1347 (the owner: "to catch it needs tools, no feed"): a serow is chased and caught with a trap, as the others
	_setup()
	game.level = MarketRules.MOUNTAIN_LEVEL
	_clear_all()
	game.mountain["open"] = [0, 1, 2, 3, 4, 5, 6, 7, 8]
	var serow: String = _spot("serow")
	game.farm_items.erase("tool_trap")
	assert_eq(backend.submit(BackendRequest.new(&"chase", {"spot": serow})).error, &"needs_tool_trap", "it needs a trap")
	game.farm_items["tool_trap"] = 50
	var r: BackendResult = null
	for k: int in 40:
		r = backend.submit(BackendRequest.new(&"chase", {"spot": serow}))
		if r.accepted and r.data.has("caught"):
			break
	assert_true(r.accepted and r.data.has("caught"), "caught")
	assert_eq(String(r.data.item), "wool", "it leaves wool")
	assert_true(Books.pages(game, "animals").any(func(p: Dictionary) -> bool: return String(p.id) == "serow" and int(p.n) > 0), "a page in the Animals book")
	_teardown()
