extends "res://tests/test_case.gd"
## D252: plots and paddies placed anywhere once the fenced land is all bought; free turns kept.

var game: GameState
var backend: LocalBackend


func _setup() -> void:
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func test_extra_plots_after_the_fenced_land() -> void:
	_setup()
	game.coins = 5000
	game.level = 12
	var ask := func(x: float, z: float) -> BackendResult:
		return backend.submit(BackendRequest.new(&"place_extra_plot", {"x": x, "z": z, "r": 30.0, "paddy": false}))
	assert_eq((ask.call(10.0, 10.0) as BackendResult).error, &"locked", "not before every block is bought")
	game.farm_land = MarketRules.LAND_BLOCKS.size()
	var r: BackendResult = ask.call(10.0, 10.0)
	assert_true(r.accepted, "placed on free farm land")
	assert_eq(game.coins, 5000 - FarmLandRules.EXTRA_FIELD[0], "paid its price")
	assert_eq((ask.call(10.5, 10.5) as BackendResult).error, &"no_room", "not on top of another")
	assert_eq((ask.call(-25.0, -4.0) as BackendResult).error, &"no_room", "not inside the fenced field")
	assert_true(MarketRules.plot_open(game, MarketRules.all_plots()), "a placed plot is open")
	assert_eq(FarmLandRules.price(game, false).x, FarmLandRules.EXTRA_FIELD[0] + FarmLandRules.EXTRA_FIELD[1], "the next costs more")
	var copy := GameState.new()
	copy.saving = false
	copy.from_dict(game.to_dict())
	assert_eq(copy.extra_plots.size(), 1, "saved")
	UtcClock.set_shared(null)


func test_free_turns_are_kept() -> void:
	_setup()
	assert_true(backend.submit(BackendRequest.new(&"rotate_piece", {"key": "f12", "degrees": 375.0})).accepted, "turned")
	assert_near(float(game.rotations["f12"]), 15.0, 0.001, "wrapped to 15°")
	UtcClock.set_shared(null)


## D254: seasonal crops only in their season; rare seeds drop and are remembered; rare customers' long orders.
func test_seasons_rare_seeds_and_long_orders() -> void:
	_setup()
	game.level = 10
	game.seeds = {"cucumber": 2, "napa_cabbage": 2}
	var winter: bool = Weather.season_of(game.now()).to_lower() == "winter"
	var out_crop: String = "cucumber" if winter else "napa_cabbage"
	var in_crop: String = "napa_cabbage" if winter else ""
	game.set_tilled("farm:1", true)  # (polish-04 #17: plots start bare; tilled for this test)
	assert_eq(backend.submit(BackendRequest.new(&"plant", {"field": "farm:1", "crop": out_crop, "paddy": false})).error, &"out_of_season", "out of season")
	if not in_crop.is_empty():
		game.set_tilled("farm:2", true)  # (polish-04 #17: plots start bare; tilled for this test)
		assert_true(backend.submit(BackendRequest.new(&"plant", {"field": "farm:2", "crop": in_crop, "paddy": false})).accepted, "in season")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var found: Dictionary = {}
	for i: int in 20:
		var d: Dictionary = RareSeeds.grant(game, rng)
		found[String(d.get("id", ""))] = true
	assert_true(found.size() >= 3, "several rare things drop")
	assert_false(game.rare_seeds.is_empty(), "remembered for the Collections")
	var rare_tier := load("res://data/rarity/legendary.tres") as RarityTier
	assert_true(rare_tier.order_goods.x >= 5, "a Legendary brings a long order")
	UtcClock.set_shared(null)


## D257–D258: rented land and its midnight rent; lost and found; the pharmacy; the fishermen.
func test_rent_lost_and_found_pharmacy_fishermen() -> void:
	_setup()
	game.level = 9
	game.coins = 1000
	var r: BackendResult = backend.submit(BackendRequest.new(&"rent_plot", {"plot": "east_town"}))
	assert_false(r.accepted, "polish-04 #28: land is only bought, never rented")
	assert_true(LandRent.charge(game)[0] == 0, "no rent to pay")
	var drop: BackendResult = backend.submit(BackendRequest.new(&"drop_lost", {"owner": "c01_hana", "item": "fan", "x": 1.0, "z": 2.0}))
	assert_true(drop.accepted, "a belonging dropped")
	assert_eq(backend.submit(BackendRequest.new(&"drop_lost", {"owner": "c02_kenta", "item": "comb", "x": 1.0, "z": 2.0})).error, &"not_ready", "not two at once")
	assert_true(backend.submit(BackendRequest.new(&"pick_lost", {"id": String(drop.data.entry.id)})).accepted, "picked up")
	var hearts: int = int(game.hearts.get("c01_hana", 0))
	assert_true(backend.submit(BackendRequest.new(&"return_lost", {"id": String(drop.data.entry.id)})).accepted, "returned at the guard post, by its own Return")
	assert_eq(int(game.hearts.get("c01_hana", 0)), hearts + 1, "a heart with its owner")
	assert_eq(String(game.lost_returned[0].item), "fan", "polish-04 #31: kept in the desk's list of returns")
	assert_true(backend.submit(BackendRequest.new(&"herbal_new", {})).accepted, "a herbal request")
	game.add_item(StringName(String(game.herbal.item)), int(game.herbal.count))
	assert_true(backend.submit(BackendRequest.new(&"deliver_herbal", {})).accepted, "delivered to the pharmacy")
	var catch: Dictionary = TownServices.catch_of(game, "fisher_river")
	var coins: int = game.coins
	assert_true(backend.submit(BackendRequest.new(&"buy_fish", {"who": "fisher_river", "count": 2})).accepted, "bought from the fisherman")
	assert_eq(game.coins, coins - int(catch.price) * 2, "cheaply")
	UtcClock.set_shared(null)


## D260: ponds placed on the farm, new land areas, the farmhouse's furniture.
func test_ponds_areas_and_furniture() -> void:
	_setup()
	game.coins = 9000
	game.level = 10
	var pond := func(x: float, z: float) -> BackendResult:
		return backend.submit(BackendRequest.new(&"place_extra_plot", {"x": x, "z": z, "r": 0.0, "kind": "pond"}))
	assert_true((pond.call(-35.0, 15.0) as BackendResult).accepted, "a pond on the farm's own land")
	assert_eq((pond.call(30.0, -20.0) as BackendResult).error, &"no_room", "not on the east meadow before it is bought")
	assert_true(backend.submit(BackendRequest.new(&"buy_farm_area", {"area": "east_meadow"})).accepted, "the east meadow")
	assert_true((pond.call(30.0, -20.0) as BackendResult).accepted, "now it can go there")
	var coins: int = game.coins
	var ask := func(action: StringName, payload: Dictionary) -> BackendResult:
		return backend.submit(BackendRequest.new(action, payload))
	var r: BackendResult = ask.call(&"place_furniture", {"piece": "kotatsu", "x": -1.5, "z": -2.5, "turn": 0})
	assert_true(r.accepted, "a kotatsu, where the player puts it (polish-02 #2)")
	assert_eq(game.coins, coins - int(HouseRules.FURNITURE.kotatsu[1]), "bought")
	assert_eq((ask.call(&"place_furniture", {"piece": "futon", "x": -7.5, "z": -4.0, "turn": 0}) as BackendResult).error, &"wrong_room", "no futon in the kitchen")
	assert_eq((ask.call(&"place_furniture", {"piece": "chabudai", "x": -1.5, "z": -2.25, "turn": 0}) as BackendResult).error, &"occupied", "not on the kotatsu")
	assert_eq((ask.call(&"place_furniture", {"piece": "chabudai", "x": -2.0, "z": -4.0, "turn": 0}) as BackendResult).error, &"occupied", "not on the hearth")
	assert_eq((ask.call(&"place_furniture", {"piece": "chabudai", "x": -5.0, "z": -4.0, "turn": 0}) as BackendResult).error, &"out_of_house", "not across a partition")
	assert_true((ask.call(&"place_furniture", {"piece": "chabudai", "x": -0.5, "z": -2.5, "turn": 0}) as BackendResult).accepted, "a low table right beside it")
	var id: String = String(r.data.id)
	assert_true((ask.call(&"move_furniture", {"id": id, "x": -1.5, "z": -5.5, "turn": 1}) as BackendResult).accepted, "moved and turned")
	assert_true((ask.call(&"clear_furniture", {"id": id}) as BackendResult).accepted, "put away")
	coins = game.coins
	assert_true((ask.call(&"place_furniture", {"piece": "kotatsu", "x": -1.5, "z": -5.5, "turn": 0}) as BackendResult).accepted, "placed again")
	assert_eq(game.coins, coins, "from the box: free")
	game.house_rooms = {"living": {"0": "kakejiku"}, "kitchen": {"4": "chabudai"}}  # (a save from before #2)
	var old: Array = HouseRules.items(game)
	assert_eq(old.size(), 2, "its pieces kept, now each with a place")
	assert_eq(HouseRules.room_at(float(old[0].x), float(old[0].z)), "kitchen" if String(old[0].piece) == "chabudai" else "living", "in their rooms")
	UtcClock.set_shared(null)


func test_old_saves_keep_their_plots() -> void:  # (polish-01 item 19: blocks became single plots)
	var g := GameState.new()
	g.saving = false
	g.from_dict({"farm_land": 2})  # (an old save: two blocks of 6 = 25 open)
	assert_eq(MarketRules.open_plots(g), 25, "13 + 6 + 6 old plots open → all 25 now")
	var h := GameState.new()
	h.saving = false
	h.from_dict({"farm_land": 0})
	assert_eq(MarketRules.open_plots(h), 15, "an old save with none bought keeps its 13 (15 open now: polish-04 #18)")
	var n := GameState.new()
	n.saving = false
	n.from_dict({"farm_land": 3, "land_v2": true})
	assert_eq(MarketRules.open_plots(n), 15, "a save with 12 + 3 bought: the 15 open now")
	for x: GameState in [g, h, n]:
		x.free()


func test_buying_one_plot_opens_exactly_that_plot() -> void:  # (polish-02 #14)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.coins = 100000
	game.level = 20
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	var before: Array = []
	for k: int in MarketRules.FIELD_PLOTS:
		before.append(MarketRules.plot_open(game, k))
	var r: BackendResult = backend.submit(BackendRequest.new(&"buy_land", {"plot": 20}))  # (a plot far from the open ones)
	assert_true(r.accepted, "the clicked plot is bought")
	var changed: Array = []
	for k: int in MarketRules.FIELD_PLOTS:
		if MarketRules.plot_open(game, k) != before[k]:
			changed.append(k)
	assert_eq(changed, [20], "exactly that plot opened, no other")
	assert_eq(backend.submit(BackendRequest.new(&"buy_land", {"plot": 20})).error, &"bad_request", "not twice")
	var paddies_before: Array = []
	for k: int in 12:
		paddies_before.append(MarketRules.paddy_open(game, k))
	assert_true(backend.submit(BackendRequest.new(&"buy_paddy", {"paddy": 9})).accepted, "a paddy")
	var pchanged: Array = []
	for k: int in 12:
		if MarketRules.paddy_open(game, k) != paddies_before[k]:
			pchanged.append(k)
	assert_eq(pchanged, [9], "exactly that paddy (they were sold two at a time)")
	var g2 := GameState.new()  # (an old save: two paddy blocks = the same four paddies open as before)
	g2.from_dict({"paddy_land": 2, "farm_land": 3, "land_v2": true})
	assert_true(MarketRules.paddy_open(g2, 7) and not MarketRules.paddy_open(g2, 8), "old paddies kept")
	assert_true(MarketRules.plot_open(g2, 14) and not MarketRules.plot_open(g2, 15), "old plots kept")
	g2.free()
	game.free()
