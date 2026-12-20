extends "res://tests/test_case.gd"
## Polish-02 #39: the weather's rules are data (data/weather_rules) and change where and how customers eat.


func _hour_where(cond: Callable) -> int:
	var t: int = 1_800_000_000
	for h: int in 24 * 400:
		if bool(cond.call(t + h * 3600)):
			return t + h * 3600
	return -1


func test_rules_are_data() -> void:
	var rules: Array[WeatherRuleData] = WeatherRules.all()
	assert_true(rules.size() >= 5, "rain, snow, cold, hot, wind at least")
	var ids: Array = rules.map(func(r: WeatherRuleData) -> String: return String(r.id))
	for id: String in ["rain", "snow", "cold", "hot", "wind"]:
		assert_true(ids.has(id), id)
	for r: WeatherRuleData in rules:
		assert_false(r.tips.is_empty(), "%s has tips" % r.id)


func test_rain_closes_open_seats() -> void:
	var t: int = _hour_where(func(u: int) -> bool: return int(Weather.draw(u)[0]) == Weather.Kind.RAIN)
	assert_true(t > 0, "a rainy hour")
	assert_false(WeatherRules.open_seats(t), "no open seats in the rain")
	assert_true(WeatherRules.patience(t) < 1.0, "less patience without shelter")
	assert_true(WeatherRules.shelter_tags(t).has("covered"), "covered places shelter")
	var none: float = WeatherRules.carry_chance(t, func(_id: String) -> bool: return false)
	var shop: float = WeatherRules.carry_chance(t, func(id: String) -> bool: return id == "umbrella")
	assert_true(shop > none, "an umbrella shop: more umbrellas")
	assert_true(Demand.is_wanted(t, "udon"), "hot noodles wanted (from the data)")
	assert_eq(Demand.town_bonus(t, "umbrella"), Demand.TOWN_BONUS, "the umbrella shop is busier")


func test_mild_and_hot_hours() -> void:
	var mild: int = _hour_where(func(u: int) -> bool: return WeatherRules.active(u).is_empty())
	assert_true(mild > 0 and WeatherRules.open_seats(mild) and WeatherRules.patience(mild) == 1.0, "mild: nothing changes")
	var hot := load("res://data/weather_rules/hot.tres") as WeatherRuleData
	assert_true(hot.holds(Weather.Kind.CLEAR, false, 30), "a clear 30 °C hour is hot")
	assert_false(hot.holds(Weather.Kind.CLEAR, false, 20), "20 °C is not")
	assert_false(hot.holds(Weather.Kind.RAIN, false, 30), "not in the rain")
	var wind := load("res://data/weather_rules/wind.tres") as WeatherRuleData
	assert_true(wind.holds(Weather.Kind.CLOUDY, true, 15) and not wind.holds(Weather.Kind.CLOUDY, false, 15), "wind: heavy hours only")
	assert_false(wind.light_seats, "no light seats in the wind")


func test_fishing_boats_while_the_ship_is_away() -> void:  # (polish-02 #36)
	var clock := FixedUtcClock.new()
	UtcClock.set_shared(clock)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.coins = 1000
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	clock.time = 1_800_000_000
	while bool(Ships.phase("cargo", clock.time).docked):
		clock.time += 60
	assert_false(Ships.boats_in(game), "no boats before the sea is open")
	game.waters_open = ["river", "lake", "sea"]
	assert_true(Ships.boats_in(game), "the boats are in while the cargo ship is away")
	var r: BackendResult = backend.submit(BackendRequest.new(&"buy_boat_fish", {"item": "tai", "count": 3}))
	assert_true(r.accepted and game.count(&"tai") == 3, "sea bream bought")
	assert_eq(Ships.boat_left(game, "tai"), Ships.BOAT_CATCH.tai - 3, "fewer left this time")
	assert_eq(backend.submit(BackendRequest.new(&"buy_boat_fish", {"item": "tai", "count": 99})).error, &"sold_out", "only their catch")
	assert_eq(backend.submit(BackendRequest.new(&"buy_boat_fish", {"item": "carp", "count": 1})).error, &"bad_request", "sea fish only")
	assert_false(MarketRules.POND_FISH.has("tai"), "the pond is fresh water (#35)")
	assert_true(OrderRules.can_make(game, game.items[&"tai"]), "sea bream can be asked for once the sea is open")
	while not bool(Ships.phase("cargo", clock.time).docked):
		clock.time += 60
	assert_eq(backend.submit(BackendRequest.new(&"buy_boat_fish", {"item": "nori", "count": 1})).error, &"not_ready", "gone while the ship is in")
	game.free()
	UtcClock.set_shared(null)


func test_sea_trade_imports() -> void:  # (polish-02 #34)
	var clock := FixedUtcClock.new()
	UtcClock.set_shared(clock)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.coins = 5000
	game.waters_open = ["river", "lake", "sea"]
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	clock.time = 1_800_000_000
	while not bool(Ships.phase("trader", clock.time).docked) or String(SeaTrade.partner_now(game).id) != "kohaku":
		clock.time += 600  # (polish-05: silk comes with Port Kohaku's ship)
	var stock: Array = Ships.trader_stock(game)
	var at: int = -1
	for i: int in stock.size():
		if String(stock[i].kind) == "import" and String(stock[i].id) == "silk":
			at = i
	assert_true(at >= 0, "the trader brings silk from other lands")
	var r: BackendResult = backend.submit(BackendRequest.new(&"buy_trader", {"index": at, "count": 2}))
	assert_true(r.accepted and game.count(&"silk") == 2, "bought for coins, into the storehouse")
	var silk: ItemData = game.items[&"silk"]
	assert_eq(String(silk.store), "imported", "sold in the Imported goods store")
	assert_true(game.town_types.has(&"imported_goods"), "the store exists to build")
	assert_false(OrderRules.can_make(game, silk), "never asked for in orders: it can't be made")
	game.free()
	UtcClock.set_shared(null)


func test_old_tetsu() -> void:  # (D656, D659: Old Tetsu at a market water part)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.coins = 5000
	var was: bool = GameState.shifts_on
	GameState.shifts_on = false  # (at work whatever the hour)
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	var parts: Dictionary = MarketRules.water_plots(load(MarketRules.MARKET_TERRAIN) as WorldTerrain)
	var part: String = String(parts.keys()[0])
	assert_eq(backend.submit(BackendRequest.new(&"hire_tetsu", {"part": part})).error, &"water_closed", "the water part bought first")
	game.water_plots.append(part)
	assert_true(backend.submit(BackendRequest.new(&"hire_tetsu", {"part": part})).accepted, "hired at his part")
	var until: int = int(game.tetsu[part].until)
	assert_eq(until - game.now(), TownServices.TETSU_DAYS * MarketRules.MARKET_SECONDS, "for 30 game days")
	assert_true(backend.submit(BackendRequest.new(&"hire_tetsu", {"part": part})).accepted, "hired again any time")
	assert_eq(int(game.tetsu[part].until) - until, TownServices.TETSU_DAYS * MarketRules.MARKET_SECONDS, "the days added on")
	assert_eq(backend.submit(BackendRequest.new(&"tetsu_catch", {"part": part})).error, &"not_ready", "a minute a catch at level 1 (D732)")
	game.tetsu[part]["next"] = 0
	var c: BackendResult = backend.submit(BackendRequest.new(&"tetsu_catch", {"part": part}))
	assert_true(c.accepted and TownServices.basket_count(game.tetsu[part]) >= 1, "into his bag")
	# (D801: nothing chosen to catch: one fish at a time, half as slow again, and it counts for "Catch 10 fish")
	assert_eq(int(c.data.count), 1, "his own catch: one fish")
	assert_eq(int(game.tetsu[part].next) - game.now(), 90, "about 1.5 minutes a fish at level 1")
	assert_true(int(game.lifetime.get("fish", 0)) >= 1, "counted as a catch")
	assert_true(backend.submit(BackendRequest.new(&"tetsu_collect", {"part": part})).accepted, "collected by the player")
	var guard: int = 0  # (D701: he stops with 12 in his bag)
	while TownServices.tetsu_fishing(game.tetsu[part]) and guard < 40:
		game.tetsu[part]["next"] = 0
		backend.submit(BackendRequest.new(&"tetsu_catch", {"part": part}))
		guard += 1
	assert_eq(TownServices.basket_count(game.tetsu[part]), TownServices.TETSU_BASKET, "stops with 12 in his bag")
	game.tetsu[part]["next"] = 0
	assert_eq(backend.submit(BackendRequest.new(&"tetsu_catch", {"part": part})).error, &"off_shift", "not fishing while full")
	var some: String = String((game.tetsu[part].basket as Dictionary).keys()[0])
	assert_true(backend.submit(BackendRequest.new(&"tetsu_hand", {"part": part, "fish": some, "count": 1})).accepted, "hands one over to shelve")
	game.tetsu[part]["next"] = 0
	assert_true(backend.submit(BackendRequest.new(&"tetsu_catch", {"part": part})).accepted, "room in his bag: fishing again, no fee")
	game.tetsu[part]["until"] = game.now() - 1
	game.tetsu[part]["next"] = 0
	backend.submit(BackendRequest.new(&"tetsu_collect", {"part": part}))
	assert_eq(backend.submit(BackendRequest.new(&"tetsu_catch", {"part": part})).error, &"off_shift", "his hire ran out")
	assert_true(backend.submit(BackendRequest.new(&"tetsu_level", {"part": part})).accepted, "level 2")
	assert_eq(backend.submit(BackendRequest.new(&"tetsu_night", {"part": part})).error, &"not_enough_fox", "night fishing has its price")
	GameState.shifts_on = was
	game.free()
