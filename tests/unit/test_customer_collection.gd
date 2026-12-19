extends "res://tests/test_case.gd"
## D1184 (the owner: "a customer counts in the collection once the player has talked to them, delivered their request
## and filled their hearts"; "add the normal customers too").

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
	var rules := MarketRules.new(game)
	backend = LocalBackend.new()
	rules.register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_three_steps() -> void:
	_setup()
	assert_eq(Books.customer_steps(game, "c01_hana"), [false, false, false] as Array[bool], "nothing yet")
	assert_eq(_ask(&"talk_customer", {"who": "nobody_here"}).error, &"bad_request", "only a customer")
	var r: BackendResult = _ask(&"talk_customer", {"who": "c01_hana"})
	assert_true(r.accepted and bool(r.data.first), "a first talk")
	assert_false(bool(_ask(&"talk_customer", {"who": "c01_hana"}).data.first), "the second is not the first")
	game.requests["c01_hana"] = {"item": "daikon", "count": 1, "coins": 10}
	game.add_item(&"daikon", 1)
	assert_true(_ask(&"give_request", {"resident": "c01_hana"}).accepted, "her request delivered")
	assert_eq(Books.customer_steps(game, "c01_hana"), [true, true, false] as Array[bool], "talked, delivered, hearts not full")
	game.lifetime["hearts_full_c01_hana"] = 1
	assert_false(Books.customer_steps(game, "c01_hana").has(false), "all three: collected")
	game.free()


func test_the_book_has_every_customer() -> void:
	_setup()
	var pages: Array[Dictionary] = Books.pages(game, "rare")
	var commons: int = pages.filter(func(p: Dictionary) -> bool: return int(p.tier) == RarityTier.Tier.COMMON).size()
	assert_true(commons > 0, "the normal customers are in the book too (%d)" % commons)
	assert_eq(Books.found(game, "rare"), 0, "none collected yet")
	game.free()


## D1194 (the owner: "a customer only shows their order once they have been talked to"): a talk tells it.
func test_a_talk_tells_their_order() -> void:
	_setup()
	game.offers["c01_hana"] = {"who": "c01_hana", "items": {"daikon": 1}, "coins": 10, "told": false}
	game.requests["c02_kenta"] = {"item": "daikon", "count": 1, "coins": 10, "told": false}
	var r: BackendResult = _ask(&"talk_customer", {"who": "c01_hana"})
	assert_true(r.accepted and bool(r.data.told), "her order told")
	assert_true(bool(game.offers.c01_hana.told), "shown now")
	assert_false(bool(game.requests.c02_kenta.told), "his wish still to be told")
	assert_true(bool(_ask(&"talk_customer", {"who": "c02_kenta"}).data.told) and bool(game.requests.c02_kenta.told), "his too, once talked to")
	game.free()
