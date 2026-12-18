extends "res://tests/test_case.gd"
## The giant spirits, rules side (D1126, docs/events.md Phase 2): the seeded nightly plan from Town level 8, one visit
## in its window, the batch at its end (only liked goods in season, only what the storehouse has), the reward once,
## the capped loss, nothing lost when the player leaves or the game was closed.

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
	game.level = 9
	game.today = DayRecord.fresh(0)
	clock.time = MarketRules.day_start(MarketRules.game_day(game.now())) + 19 * 60  # (19:00)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary = {}) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


## Tonight's giant here now (its window opened at this moment).
func _arrived() -> GiantData:
	_ask(&"giant_plan")
	game.giant_night.from = game.now()
	game.giant_night.to = game.now() + 90
	assert_true(_ask(&"giant_come").accepted, "it comes in its window")
	return GiantRules.giant_of(String(game.giant.giant))


func test_the_nightly_plan() -> void:
	_setup()
	game.level = 7
	assert_eq(_ask(&"giant_plan").error, &"locked", "from Town level 8")
	game.level = 9
	var r: BackendResult = _ask(&"giant_plan")
	assert_true(r.accepted, "planned")
	var cfg: EventsConfig = ThiefRules.config()
	var start: int = MarketRules.day_start(MarketRules.game_day(game.now()))
	var hour: float = float(int(game.giant_night.from) - start) / 60.0
	var evening: bool = hour >= cfg.giant_start_hours.x and hour <= cfg.giant_start_hours.y
	var small_hours: bool = hour >= cfg.giant_early_hours.x and hour <= cfg.giant_early_hours.y
	assert_true(evening or small_hours, "its window starts at night (%.2f h)" % hour)
	assert_true(GiantRules.giant_of(String(game.giant_night.giant)) != null, "a real giant (the fallback at least)")
	var again: Dictionary = game.giant_night.duplicate()
	_ask(&"giant_plan")
	assert_eq(game.giant_night.from, again.from, "once a night: the same plan")
	assert_eq(_ask(&"giant_come").error, &"not_ready", "not before its window")
	_teardown()


func test_fed_full_once() -> void:
	_setup()
	var g: GiantData = _arrived()
	assert_eq(_ask(&"giant_come").error, &"busy", "one giant at a time")
	var fav: String = String(g.favourites[0])
	var n: int = int(ceil(float(game.giant.need) / GiantRules.fill_of(g, fav)))
	assert_eq(_ask(&"giant_end", {"items": {fav: n}, "how": "full"}).error, &"bad_request", "not what the storehouse lacks")
	game.add_item(StringName(fav), n + 3)
	assert_eq(_ask(&"giant_end", {"items": {"tofu": 1}, "how": "full"}).error, &"bad_request", "only its liked goods")
	assert_eq(_ask(&"giant_end", {"items": {fav: 1}, "how": "full"}).error, &"not_ready", "full only when its meter is")
	var r: BackendResult = _ask(&"giant_end", {"items": {fav: n}, "how": "full"})
	assert_true(r.accepted, "fed full")
	assert_eq(game.count(StringName(fav)), 3, "what it ate taken from the storehouse, once")
	assert_true((r.data.got as Array).size() > 0, "its reward")
	assert_true(game.giant.is_empty(), "gone")
	assert_eq(_ask(&"giant_end", {"items": {}, "how": "full"}).error, &"bad_request", "rewarded once")
	_teardown()


func test_rampage_is_capped_and_never_rare() -> void:
	_setup()
	_arrived()
	game.stock["vegetable"] = {"daikon": 20, "golden_rice": 5}
	assert_eq(_ask(&"giant_end", {"items": {}, "how": "rampage"}).error, &"not_ready", "not before it walked in")
	clock.time += GiantRules.RAMPAGE_AFTER + 1
	var r: BackendResult = _ask(&"giant_end", {"items": {}, "how": "rampage"})
	assert_true(r.accepted, "it knocked the stalls about")
	var lost: int = 0
	for k: Variant in (r.data.lost.get("vegetable", {}) as Dictionary):
		lost += int(r.data.lost.vegetable[k])
	assert_true(lost >= 1 and lost <= 2, "5–10%% of 20 goods (rounded down, at least one): %d" % lost)
	assert_eq(int(game.stock.vegetable.get("golden_rice", 0)), 5, "never a rare good")
	_teardown()


func test_leaving_and_closing_lose_nothing() -> void:
	_setup()
	_arrived()
	game.stock["vegetable"] = {"daikon": 20}
	assert_true(_ask(&"giant_end", {"items": {}, "how": "left"}).accepted, "the player left: it goes")
	assert_eq(int(game.stock.vegetable.daikon), 20, "nothing lost")
	game.giant = {"giant": "daidarabotchi", "since": 1, "strength": 1, "need": 10.0}
	assert_true(_ask(&"giant_tidy").accepted, "a visit from a closed game ends")
	assert_true(game.giant.is_empty(), "nothing left over")
	_teardown()


func test_liked_goods_are_farm_goods_in_season() -> void:
	_setup()
	for k: Variant in GiantRules.giants():
		var g: GiantData = GiantRules.giants()[k]
		for id: Variant in g.liked:
			var it: ItemData = game.items.get(StringName(String(id))) as ItemData
			assert_true(it != null, "%s likes a real good: %s" % [k, id])
			if it != null:
				assert_true(it.kind in [ItemData.Kind.CROP, ItemData.Kind.PRODUCT, ItemData.Kind.FRUIT, ItemData.Kind.FISH],
					"%s: a farm crop, a factory good or fish (%s)" % [k, id])
		for id: Variant in GiantRules.liked_now(game, g):
			assert_true(OrderRules.in_season(game, game.items[StringName(String(id))]), "asked only in season")
	_teardown()


## D1128: the five other giants' rules: Umibōzu takes from fish stalls first, Ōgama only from its stall, Bakekujira
## never takes anything, Yuki-nyūdō's frozen stalls thaw.
func _visit(id: String) -> GiantData:
	var g: GiantData = GiantRules.giant_of(id)
	game.giant = {"giant": id, "since": game.now(), "strength": 1, "need": g.hunger}
	clock.time += GiantRules.RAMPAGE_AFTER + 1
	return g


func test_each_giants_loss() -> void:
	_setup()
	assert_eq(GiantRules.giants().size(), 6, "the six giants")
	game.stock["vegetable"] = {"daikon": 40}
	game.stock["fish"] = {"saba": 10}
	var fam: String = game.family_of("fish")
	_visit("umibozu")
	var r: BackendResult = _ask(&"giant_end", {"items": {}, "how": "rampage"})
	assert_true(r.accepted, "Umibōzu knocked the stalls about")
	if fam == "fish":
		assert_true((r.data.lost as Dictionary).has("fish"), "the fish stall first")
	_visit("ogama")
	r = _ask(&"giant_end", {"items": {}, "how": "rampage", "store": "vegetable"})
	assert_true(r.accepted and (r.data.lost as Dictionary).keys() == ["vegetable"], "Ōgama: only the stall it sat on")
	_visit("bakekujira")
	assert_eq(_ask(&"giant_end", {"items": {}, "how": "rampage"}).error, &"not_ready", "Bakekujira never takes")
	assert_true(_ask(&"giant_end", {"items": {}, "how": "left"}).accepted, "it drifts away")
	_teardown()


func test_frozen_stalls_thaw() -> void:
	_setup()
	game.stock["vegetable"] = {"daikon": 5}
	var g: GiantData = _visit("yuki_nyudo")
	assert_true(_ask(&"giant_freeze", {"store": "vegetable"}).accepted, "frozen as it passes")
	assert_true(GiantRules.frozen_now(game, "vegetable"), "frozen now")
	clock.time += g.freeze_seconds + 1
	assert_false(GiantRules.frozen_now(game, "vegetable"), "thawed")
	_visit("daidarabotchi")
	assert_eq(_ask(&"giant_freeze", {"store": "vegetable"}).error, &"bad_request", "only Yuki-nyūdō freezes")
	_teardown()


## D1131: the defences. A stall in a shrine's circle is safe from a rampage; one by a brazier never freezes; a calm
## night in a town defended enough ends by itself; the temple bell pushes, with a cooldown, never Bakekujira.
func _piece(uid: String, id: String, x: int, z: int) -> void:
	game.market_pieces.append({"uid": uid, "id": id, "x": x, "z": z, "turn": 0, "bp": false, "paid": 0})


func test_shrine_keeps_stalls_safe_and_brazier_warm() -> void:
	_setup()
	game.market_pieces = []
	_piece("s1", "vegetable_stall", 10, 10)
	_piece("s2", "vegetable_stall", 40, 40)
	_piece("sh", "decor_shrine_mini_a", 12, 10)
	_piece("br", "defence_brazier", 41, 40)
	game.stock["s1"] = {"daikon": 50}
	game.stock["s2"] = {"daikon": 10}
	assert_true(GiantRules.safe(game, "s1"), "inside the shrine's circle")
	assert_false(GiantRules.safe(game, "s2"), "far from it")
	_visit("daidarabotchi")
	var r: BackendResult = _ask(&"giant_end", {"items": {}, "how": "rampage"})
	assert_true(r.accepted, "a rampage")
	assert_false((r.data.lost as Dictionary).has("s1"), "never the safe stall, though fullest")
	assert_eq(int(game.stock.s1.daikon), 50, "untouched")
	_visit("yuki_nyudo")
	assert_eq(_ask(&"giant_freeze", {"store": "s2"}).error, &"warm", "a brazier's warmth: no frost")
	_teardown()


func test_defended_calm_night_and_bell() -> void:
	_setup()
	game.market_pieces = []
	_piece("t1", "ruin_temple", 0, 0)
	_piece("sh1", "decor_shrine_mini_a", 20, 0)
	_visit("daidarabotchi")
	game.giant["strength"] = 0
	assert_eq(_ask(&"giant_end", {"items": {}, "how": "defended"}).error, &"not_ready", "two defences: not enough")
	_piece("sh2", "inari_shrine", 30, 0)
	game.giant["strength"] = 1
	assert_eq(_ask(&"giant_end", {"items": {}, "how": "defended"}).error, &"not_ready", "calm nights only")
	game.giant["strength"] = 0
	assert_true(_ask(&"giant_bell").accepted, "a temple: the bell rings")
	assert_eq(_ask(&"giant_bell").error, &"cooldown", "then waits")
	clock.time += ThiefRules.config().bell_cooldown
	assert_true(_ask(&"giant_bell").accepted, "rings again after its cooldown")
	var r: BackendResult = _ask(&"giant_end", {"items": {}, "how": "defended"})
	assert_true(r.accepted and (r.data.got as Array).size() >= 1, "defended: it bows and goes, a small bag")
	_visit("bakekujira")
	assert_eq(_ask(&"giant_bell").error, &"not_ready", "Bakekujira is never pushed")
	game.market_pieces = []
	_visit("daidarabotchi")
	assert_eq(_ask(&"giant_bell").error, &"bad_request", "no temple: no bell")
	_teardown()


## D1136: the collection page's counts: a rampage counted as one (never a defended night as a rampage), the strongest
## night, the goods given.
func test_collection_counts() -> void:
	_setup()
	game.stock["vegetable"] = {"daikon": 20}
	_visit("daidarabotchi")
	game.giant["strength"] = 2
	assert_true(_ask(&"giant_end", {"items": {}, "how": "rampage"}).accepted, "a rampage")
	assert_eq(int(game.lifetime.get("giant_rampage_daidarabotchi", 0)), 1, "counted")
	assert_eq(int(game.lifetime.get("giant_strongest_daidarabotchi", -1)), 2, "its strongest night")
	game.market_pieces = []
	for i: int in 3:
		_piece("sh%d" % i, "decor_shrine_mini_a", i * 20, 0)
	_visit("daidarabotchi")
	game.giant["strength"] = 0
	game.add_item(&"rice", 2)
	assert_true(_ask(&"giant_end", {"items": {"rice": 2}, "how": "defended"}).accepted, "defended")
	assert_eq(int(game.lifetime.get("giant_rampage_daidarabotchi", 0)), 1, "a defended night is no rampage")
	assert_eq(int(game.lifetime.get("giant_defended_daidarabotchi", 0)), 1, "turned away once")
	assert_eq(int(game.lifetime.get("giant_given_daidarabotchi_rice", 0)), 2, "the rice it was given")
	_teardown()


## D1138: a giant every night, at a random time over the whole night (evening or small hours), never by day.
func test_every_night_at_a_random_time() -> void:
	_setup()
	var cfg: EventsConfig = ThiefRules.config()
	var hours: Dictionary = {}
	var early: int = 0
	for day: int in range(500, 560):
		var plan: Dictionary = GiantRules.plan_for(game, day)
		assert_false(plan.is_empty(), "day %d: a giant" % day)
		var h: float = float(int(plan.from) - MarketRules.day_start(day)) / 60.0
		assert_true((h >= cfg.giant_start_hours.x and h <= cfg.giant_start_hours.y) or h <= cfg.giant_early_hours.y, "at night: %.2f" % h)
		hours[int(h)] = true
		if h < 12.0:
			early += 1
	assert_true(hours.size() >= 6, "at many different hours")
	assert_true(early > 0 and early < 60, "some after midnight, some in the evening")
	_teardown()
