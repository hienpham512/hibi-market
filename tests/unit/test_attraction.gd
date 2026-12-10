extends "res://tests/test_case.gd"
## Phase 6 (D91): decorations' tags draw the customers who like them, sets complete with their pieces and draw their
## customers ×3, districts get atmosphere stars, rare customers tip and give gifts, visit limits.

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
	game.level = 6
	game.today = DayRecord.fresh(0)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _piece(id: String, x: int = 20, z: int = 30) -> void:
	game.market_pieces.append({"uid": "t%d" % game.market_pieces.size(), "id": id, "x": x, "z": z, "turn": 0, "bp": false, "paid": 0})


func test_tags_draw_who_likes_them() -> void:
	_setup()
	var lady: CustomerProfile = load("res://data/customers/y01_kitsune_lady.tres")
	var kenta: CustomerProfile = load("res://data/customers/c02_kenta.tres")
	assert_true(lady.likes.has("fox"), "the kitsune lady likes foxes")
	var before: float = Attraction.draw(lady, Attraction.tag_counts(game), [])
	for i: int in 3:
		_piece("decor_stone_lantern_small_a", 20 + i, 30)
	_piece("inari_shrine", 24, 30)
	var tags: Dictionary = Attraction.tag_counts(game)
	assert_true(int(tags.get("fox", 0)) >= 1 and int(tags.get("shrine", 0)) >= 4, "the pieces' tags counted")
	assert_true(Attraction.draw(lady, tags, []) > before, "she is drawn more")
	assert_eq(Attraction.draw(kenta, tags, []), 1.0, "Kenta (festive, sweets) not at all")
	_teardown()


func test_a_set_completes_and_draws() -> void:
	_setup()
	var fox: DecorSetData = null
	for s: DecorSetData in Attraction.all_sets():
		if s.id == &"fox_shrine":
			fox = s
	assert_false(Attraction.set_done(fox, Attraction.piece_counts(game)), "not yet")
	for id: Variant in fox.pieces:
		for i: int in int(fox.pieces[id]):
			_piece(String(id))
	assert_true(Attraction.set_done(fox, Attraction.piece_counts(game)), "complete")
	assert_eq(Attraction.set_bonus(game), fox.atmosphere_bonus, "its atmosphere")
	var lady: CustomerProfile = load("res://data/customers/y01_kitsune_lady.tres")
	var tags: Dictionary = Attraction.tag_counts(game)
	assert_true(Attraction.draw(lady, tags, Attraction.completed_sets(game)) >= Attraction.draw(lady, tags, []) * 2.9, "×3 for its customers")
	_teardown()


func test_district_stars() -> void:
	_setup()
	assert_eq(Attraction.stars(0), 0, "no atmosphere, no stars")
	assert_eq(Attraction.stars(100), 5, "top")
	_piece("inari_shrine", 20, 30)
	var d: Dictionary = Attraction.district_atmosphere(game)
	assert_true(int(d.get("west_town", 0)) >= 6, "the shrine counts in its district")
	_teardown()


func test_rare_customers_tip_and_gift() -> void:
	_setup()
	var tips: int = game.kokorozuke
	var r: BackendResult = backend.submit(BackendRequest.new(&"customer_extras", {"who": "c24_yoshi"}))
	assert_true(r.accepted and int(r.data.tip) > 0 and game.kokorozuke > tips, "a Mythic customer always tips (kokorozuke, D250)")
	assert_eq(backend.submit(BackendRequest.new(&"customer_extras", {"who": "c24_yoshi"})).error, &"not_ready", "once a while")
	game.met["y24_nurarihyon"] = 1
	r = backend.submit(BackendRequest.new(&"customer_extras", {"who": "y24_nurarihyon"}))
	assert_true(r.accepted and not String(r.data.gift).is_empty(), "a Legendary's first visit leaves a unique gift")
	assert_true(int(game.build_inventory.get(String(r.data.gift), 0)) == 1, "stored for build mode")
	_teardown()
