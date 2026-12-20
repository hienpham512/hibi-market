extends "res://tests/test_case.gd"
## The farm like Hibi Town's (D97): today's tasks (drawn once a day, counted from what happens, claimed once), the
## farm cat and dog (petted every half hour, a gift the day's first time), seasons and weather (the same for an hour).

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
	game.coins = 1000
	game.level = 3
	game.today = DayRecord.fresh(0)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_todays_tasks() -> void:
	_setup()
	var quests: Array = DailyQuests.draw(game).quests
	assert_eq(quests.size(), DailyQuests.count_for(game.level), "15 at the start (polish-02 #11)")
	assert_eq(String(quests[0].kind), "visit", "the visit first")
	assert_eq(DailyQuests.draw(game).quests, quests, "the same all day")
	assert_eq(DailyQuests.claimable(game), 1, "the visit is done at once")
	var coins: int = game.coins
	assert_true(_ask(&"claim_daily", {"index": 0}).accepted and game.coins == coins + DailyQuests.VISIT_COINS, "claimed")
	assert_eq(_ask(&"claim_daily", {"index": 0}).error, &"already_claimed", "once")
	var q: Dictionary = quests[1]
	assert_eq(_ask(&"claim_daily", {"index": 1}).error, &"not_ready", "not done yet")
	game.record(StringName(q.kind), int(q.target))
	assert_true(_ask(&"claim_daily", {"index": 1}).accepted, "done once it happened")
	for t: Variant in quests:  # (polish-02 #10: the rest at once, one request)
		game.record(StringName(t.kind), int(t.target) * 2)
	var ready: int = DailyQuests.claimable(game)
	var r: BackendResult = _ask(&"claim_daily_all", {})
	assert_true(r.accepted and int(r.data.count) == ready and ready > 1, "every finished task claimed together")
	assert_eq(DailyQuests.claimable(game), 0, "nothing left to claim")
	assert_eq(_ask(&"claim_daily_all", {}).error, &"not_ready", "nothing to claim twice")
	clock.time += 86400
	assert_false(bool(DailyQuests.draw(game).quests[0].claimed), "new tasks the next day")
	_teardown()


func test_petting() -> void:
	_setup()
	var r: BackendResult = _ask(&"pet", {"pet": "a04_cat"})
	assert_true(r.accepted and int(r.data.hearts) == 1 and r.data.has("gift"), "a heart and the day's gift")
	assert_eq(_ask(&"pet", {"pet": "a04_cat"}).error, &"too_soon", "resting")
	clock.time += MarketRules.PET_EVERY
	var again: BackendResult = _ask(&"pet", {"pet": "a04_cat"})
	assert_true(again.accepted and not again.data.has("gift"), "petted again, no second gift today")
	assert_eq(_ask(&"pet", {"pet": "c01_hana"}).error, &"bad_request", "only the farm's cat and dog")
	_teardown()


func test_weather() -> void:
	var t: int = 1_800_000_000
	assert_eq(Weather.draw(t), Weather.draw(t + 60), "the same within the hour")
	assert_eq(Weather.season_of(Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 12, "day": 8})), "Winter", "December: winter")
	assert_eq(Weather.season_of(Time.get_unix_time_from_datetime_dict({"year": 2027, "month": 4, "day": 2})), "Spring", "April: spring")
	var kinds: Dictionary = {}
	for h: int in 200:
		kinds[int(Weather.draw(t + h * 3600)[0])] = true
	assert_true(kinds.size() >= 3, "the weather changes from hour to hour")


func test_books_and_the_stall_kitchen() -> void:
	_setup()
	game.level = 12
	game.add_item(&"egg", 6)
	game.lots["sushi_1"] = "sushi"
	assert_eq(_ask(&"cook", {"store": "sushi_1", "recipe": "grilled_ayu", "portions": 1}).error, &"bad_request", "the sushi stall doesn't grill fish")
	assert_true(_ask(&"cook", {"store": "sushi_1", "recipe": "tamagoyaki", "portions": 2}).accepted, "tamagoyaki at the sushi stall (D253)")
	assert_eq(game.count(&"egg"), 0, "two portions' eggs used")
	assert_eq(_ask(&"plate", {"store": "sushi_1"}).error, &"not_ready", "still cooking")
	clock.time += 200
	var before: int = Books.found(game, "recipes")
	assert_true(_ask(&"plate", {"store": "sushi_1"}).accepted, "cooked")
	assert_eq(int((game.stock["sushi_1"] as Dictionary).tamagoyaki), 2, "straight onto the stall's shelf")
	assert_eq(Books.found(game, "recipes"), before + 1, "a new page in the Recipe Book")
	assert_eq(_ask(&"claim_book", {"book": "fish", "step": "half"}).error, &"not_ready", "the Fish Book empty")
	for item: ItemData in Books.entries(game, "fish"):
		game.record(StringName("catch_" + String(item.id)))
	var coins: int = game.coins
	assert_true(_ask(&"claim_book", {"book": "fish", "step": "all"}).accepted and game.coins == coins + Books.ALL_COINS, "the whole Fish Book")
	assert_eq(_ask(&"claim_book", {"book": "fish", "step": "all"}).error, &"already_claimed", "once")
	_teardown()


func test_fish_traps_and_sushi() -> void:
	_setup()
	game.level = 12
	game.coins += 20000  # (D856: the waters cost five times more)
	assert_true(_ask(&"open_water", {"water": "river"}).accepted, "the river")
	assert_eq(_ask(&"set_trap", {"spot": "fishing:1", "water": "river"}).error, &"no_trap", "a trap is bought first")
	assert_true(_ask(&"buy_farm_item", {"item": "fish_trap", "count": 3}).accepted, "three traps")
	assert_true(_ask(&"set_trap", {"spot": "fishing:1", "water": "river"}).accepted, "set")
	assert_eq(_ask(&"set_trap", {"spot": "fishing:1", "water": "river"}).error, &"trap_set", "one a spot")
	assert_eq(_ask(&"empty_trap", {"spot": "fishing:1"}).error, &"not_ready", "filling")
	clock.time += 20 * 60
	var r: BackendResult = _ask(&"empty_trap", {"spot": "fishing:1"})
	var trapped: ItemData = game.items.get(StringName(String(r.data.item))) as ItemData if r.accepted else null
	assert_true(trapped != null and trapped.water == &"river" and int(r.data.count) == MarketRules.TRAP_CATCH,
		"D1370: the river's catch: 12 fish")
	game.add_item(&"ayu", 3 - game.count(&"ayu"))  # (the sushi below is made of ayu)
	assert_false(game.traps.has("fishing:1"), "the trap is used up")
	assert_eq(_ask(&"build_farm", {"id": "sushi_bench"}).error, &"bad_request", "no sushi bench on the farm now (D253)")
	game.add_item(&"rice", 2)
	game.lots["sushi_1"] = "sushi"
	assert_true(_ask(&"cook", {"store": "sushi_1", "recipe": "ayu_zushi", "portions": 1}).accepted, "ayu sushi at the sushi stall")
	_teardown()


func test_noodle_stall_and_smokehouse() -> void:
	_setup()
	game.level = 9
	game.coins = 5000
	assert_true(_ask(&"build_farm", {"id": "smokehouse"}).accepted, "the smokehouse")
	game.add_item(&"wheat", 2)
	game.add_item(&"egg", 5)
	assert_true(_ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "noodle_dough", "level": 1}).accepted, "noodle dough at the farm (D253)")
	assert_true(_ask(&"craft", {"workshop": "smokehouse", "recipe": "kunsei_tamago", "level": 1}).accepted, "smoked eggs")
	clock.time += 300
	assert_true(_ask(&"collect", {"workshop": "sweets_kitchen"}).accepted and game.count(&"noodle_dough") == 1, "the dough")
	game.lots["noodle_1"] = "noodle"
	assert_true(_ask(&"cook", {"store": "noodle_1", "recipe": "tsukimi_udon", "portions": 1}).accepted, "tsukimi udon at the noodle shop")
	assert_true(_ask(&"collect", {"workshop": "smokehouse"}).accepted and game.count(&"kunsei_tamago") == 1, "the eggs")
	assert_true(Books.entries(game, "recipes").any(func(i: ItemData) -> bool: return i.id == &"smoked_carp"), "in the Recipe Book")
	_teardown()


func test_the_timing_catch() -> void:
	_setup()
	game.level = 12
	game.coins += 20000  # (D856)
	_ask(&"open_water", {"water": "river"})
	var miss: BackendResult = _ask(&"fish", {"spot": "fishing:1", "water": "river", "timing": "miss"})
	assert_true(miss.accepted and int(miss.data.count) == 1, "a miss: still a small catch")
	clock.time += 3600
	var perfect: BackendResult = _ask(&"fish", {"spot": "fishing:1", "water": "river", "timing": "perfect"})
	assert_true(perfect.accepted and int(perfect.data.count) >= 1, "a perfect strike lands it (D662: better odds, one more of a common)")
	_teardown()


## Polish-02 #11/#12: at every level the day has 15–30 tasks (more as the level rises), and each asks only for what the
## player can do now: its crop unlocked and in season, its good made by a workshop they have from goods they can get,
## its building or water there.
func test_tasks_at_every_level_are_doable() -> void:
	_setup()
	var last: int = 0
	for level: int in range(1, 26):
		game.level = level
		if level == 4:
			game.farm_built["chicken_coop"] = true
		if level == 8:
			game.farm_built["feed_mill"] = true
		game.daily = {}
		var quests: Array = DailyQuests.draw(game).quests
		assert_true(quests.size() >= 15 and quests.size() <= 30, "15–30 tasks at level %d (%d)" % [level, quests.size()])
		assert_true(quests.size() >= last, "never fewer as the level rises")
		last = quests.size()
		for q: Variant in quests:
			var kind := String(q.kind)
			var ok: bool = true
			if kind.begins_with("grow_"):
				var crop: ItemData = game.items.get(StringName(kind.trim_prefix("grow_"))) as ItemData
				ok = crop != null and crop.unlock_level <= level and OrderRules.in_season(game, crop)
			elif kind.begins_with("make_"):
				var good: ItemData = game.items.get(StringName(kind.trim_prefix("make_"))) as ItemData
				ok = false
				for recipe: RecipeData in game.recipes.values():
					if recipe.output == good.id and recipe.unlock_level <= level and recipe.stall == &"" \
							and (not MarketRules.FARM_BUILD.has(String(recipe.workshop)) or game.farm_built.has(String(recipe.workshop))):
						ok = true
			elif kind == "feed":
				ok = game.farm_built.has("chicken_coop") or game.farm_built.has("cow_barn")
			elif kind == "fish":
				ok = not game.waters_open.is_empty()
			elif kind == "sell":
				ok = not OrderRules.families_built(game).is_empty()
			elif kind in ["order", "gather", "place_decor"]:
				ok = level >= 2
			assert_true(ok, "level %d: %s can be done now" % [level, kind])
	assert_eq(last, 30, "30 at the top")
	_teardown()


## D1370 (the owner: "a fish trap on a bought water part; 12 fish in 20 minutes; at most 12 on the farm"):
func test_traps_on_water_parts_and_the_most() -> void:
	_setup()
	game.level = 12
	game.coins += 20000
	assert_true(_ask(&"open_water", {"water": "river"}).accepted, "the river")
	game.farm_items["fish_trap"] = 20
	assert_eq(_ask(&"set_trap", {"part": "farm_river_0_0", "water": "river", "x": 1.0, "z": 1.0}).error, &"bad_request",
		"only a part the player owns")
	game.water_plots.append("farm_river_0_0")
	var r: BackendResult = _ask(&"set_trap", {"part": "farm_river_0_0", "water": "river", "x": 1.0, "z": 1.0})
	assert_true(r.accepted, "set where it was clicked")
	assert_eq(MarketRules.trap_at(game, String(r.data.spot)), Vector3(1.0, 0.0, 1.0), "its place kept")
	assert_eq(_ask(&"set_trap", {"part": "farm_river_0_0", "water": "river", "x": 1.5, "z": 1.0}).error, &"trap_set", "not on top of another")
	for i: int in MarketRules.TRAP_MOST - 1:
		assert_true(_ask(&"set_trap", {"part": "farm_river_0_0", "water": "river", "x": 5.0 + i * 2.0, "z": 1.0}).accepted, "trap %d" % (i + 2))
	assert_eq(MarketRules.traps_out(game), MarketRules.TRAP_MOST, "12 out")
	assert_eq(_ask(&"set_trap", {"part": "farm_river_0_0", "water": "river", "x": 60.0, "z": 1.0}).error, &"traps_most", "no 13th")
	clock.time += 20 * 60
	var e: BackendResult = _ask(&"empty_trap", {"spot": String(r.data.spot), "by": "f02_ume"})
	assert_true(e.accepted and int(e.data.count) == MarketRules.TRAP_CATCH, "12 fish, emptied by the fisher too")
	assert_eq(MarketRules.traps_out(game), MarketRules.TRAP_MOST - 1, "a place free again")
	_teardown()
