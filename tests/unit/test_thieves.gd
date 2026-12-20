extends "res://tests/test_case.gd"
## The market events' thieves, rules side (D1117, docs/events.md Phase 1): the seeded plan, one at a time, the theft
## capped to one stall, the catch meter, the bag granted exactly once, the escape, no offline losses.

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
	var day: int = MarketRules.game_day(game.now())
	clock.time = MarketRules.day_start(day) + 10 * 60  # (10:00, in the day hours)
	game.market_pieces = [{"uid": "f1", "id": "bansho", "x": 27, "z": 33, "turn": 0, "bp": false, "paid": 0}]  # (D1122: the town's guard post)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary = {}) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


## A thief of `kind` due now at "vegetable" with 10 daikon on the shelf.
func _due(kind: String) -> void:
	game.stock["vegetable"] = {"daikon": 10}
	_ask(&"thief_plan")
	game.thief_day.times = [game.now()]
	game.thief_day.kinds = [kind]
	game.thief_day.used = []


func test_the_plan() -> void:
	_setup()
	var r: BackendResult = _ask(&"thief_plan")
	assert_true(r.accepted, "made")
	var cfg: EventsConfig = ThiefRules.config()
	var times: Array = game.thief_day.times
	assert_true(times.size() >= cfg.thieves_per_day.x and times.size() <= cfg.thieves_per_day.y, "3 to 6 a day")
	var start: int = MarketRules.day_start(MarketRules.game_day(game.now()))
	for t: Variant in times:
		var hour: float = float(int(t) - start) / 60.0
		assert_true(hour >= cfg.thief_hours.x and hour < cfg.thief_hours.y, "in the day hours")
	for k: Variant in game.thief_day.kinds:
		assert_true(ThiefRules.kind_of(String(k)) != null, "a real kind")
	var again: Array = (game.thief_day.times as Array).duplicate()
	_ask(&"thief_plan")
	assert_eq(game.thief_day.times, again, "once a day: the same plan")
	_teardown()


func test_not_below_the_level_but_at_night_too() -> void:  # (D1122: thieves come day and night)
	_setup()
	_due("pickpocket")
	game.level = 2
	assert_eq(_ask(&"thief_come", {"store": "vegetable"}).error, &"not_ready", "below Town level 3 (D1182)")
	game.level = 9
	clock.time = MarketRules.day_start(MarketRules.game_day(game.now())) + 22 * 60
	game.thief_day.times = [game.now()]
	assert_true(_ask(&"thief_come", {"store": "vegetable"}).accepted, "at night too")
	_teardown()


## D1183 (the owner: "when the giant is there, no thief comes").
func test_no_thief_while_a_giant_is_here() -> void:
	_setup()
	_due("pickpocket")
	game.giant = {"giant": "daidarabotchi", "since": game.now()}
	assert_eq(_ask(&"thief_come", {"store": "vegetable"}).error, &"giant_here", "not while the giant is in town")
	game.giant = {}
	assert_true(_ask(&"thief_come", {"store": "vegetable"}).accepted, "it comes once the giant has gone")
	_teardown()


## D1230 (the owner: "a thief can't come when the giant is there"): one already in town runs off when a giant comes,
## dropping what it stole.
func test_thief_flees_the_giant() -> void:
	_setup()
	_due("pickpocket")
	assert_true(_ask(&"thief_come", {"store": "vegetable"}).accepted, "a thief comes")
	game.thief["stolen"] = {"daikon": 3}
	var had: int = game.count(&"daikon")
	var r: BackendResult = _ask(&"thief_flee")
	assert_true(r.accepted and int(r.data.returned.daikon) == 3, "it drops what it stole")
	assert_eq(game.count(&"daikon"), had + 3, "back in the storehouse")
	assert_true(game.thief.is_empty(), "gone")
	assert_eq(_ask(&"thief_flee").error, &"bad_request", "none left to run")
	_teardown()


func test_steal_caught_once() -> void:
	_setup()
	_due("pickpocket")
	assert_true(_ask(&"thief_come", {"store": "vegetable"}).accepted, "it comes")
	assert_eq(_ask(&"thief_come", {"store": "vegetable"}).error, &"busy", "one thief at a time")
	assert_true(_ask(&"thief_steal").accepted, "it steals")
	var kind: ThiefData = ThiefRules.kind_of("pickpocket")
	var taken: int = 10 - int(game.stock.vegetable.get("daikon", 0))
	assert_eq(taken, kind.steal_max, "capped at its steal_max, from that stall")
	assert_eq(_ask(&"thief_caught").error, &"bad_request", "not before the meter is full")
	var before: int = game.count(&"daikon")
	for i: int in kind.clicks:
		var c: BackendResult = _ask(&"thief_click")
		if not c.accepted:  # (clicks closer than CLICK_GAP_MS count once)
			OS.delay_msec(ThiefRules.CLICK_GAP_MS + 5)
			_ask(&"thief_click")
		else:
			OS.delay_msec(ThiefRules.CLICK_GAP_MS + 5)
	assert_eq(int(game.thief.clicks), kind.clicks, "the meter full")
	var r: BackendResult = _ask(&"thief_caught")
	assert_true(r.accepted, "caught")
	assert_true(int(r.data.get("xp", 0)) >= 20, "D1355: caught: experience")
	assert_true(game.thief.is_empty(), "gone")
	assert_eq(_ask(&"thief_caught").error, &"bad_request", "caught once")
	assert_eq(game.count(&"daikon"), before, "nothing given before the bag is opened (D1124)")
	var bag: Dictionary = r.data.bag
	assert_true(bool(bag.manual), "the player's catch")
	assert_eq(String(bag.post), "f1", "kept at the town's post until opened")
	var o: BackendResult = _ask(&"thief_bag_open", {"id": String(bag.id)})
	assert_true(o.accepted, "opened")
	assert_true(game.count(&"daikon") >= before + taken, "the stolen goods back in the storehouse")
	assert_true((o.data.got as Array).size() >= 2, "the goods and its loot")
	assert_eq(_ask(&"thief_bag_open", {"id": String(bag.id)}).error, &"bad_request", "opened exactly once")
	assert_true(game.thief_bags.is_empty(), "no bag left")
	_teardown()


func test_escape_and_no_offline_loss() -> void:
	_setup()
	_due("cat_burglar")
	_ask(&"thief_come", {"store": "vegetable"})
	_ask(&"thief_steal")
	assert_eq(_ask(&"thief_escaped").error, &"not_ready", "not before its time is up")
	clock.time += ThiefRules.kind_of("cat_burglar").time_limit + 1
	var r: BackendResult = _ask(&"thief_escaped")
	assert_true(r.accepted, "it got away")
	assert_true(not (r.data.stolen as Dictionary).is_empty(), "with what it took")
	# closed mid-chase: the goods come back
	clock.time = MarketRules.day_start(MarketRules.game_day(game.now())) + 11 * 60
	_due("pickpocket")
	_ask(&"thief_come", {"store": "vegetable"})
	_ask(&"thief_steal")
	var before: int = game.count(&"daikon")
	assert_true(_ask(&"thief_tidy").accepted, "tidied at start")
	assert_eq(game.count(&"daikon"), before + ThiefRules.kind_of("pickpocket").steal_max, "no offline loss")
	_teardown()


func test_loot_pools() -> void:
	_setup()
	for pool: String in ["material", "product", "fish"]:
		for tier: String in ["common", "good", "rare"]:
			for it: ItemData in ThiefRules.pool_of(game, pool, tier):
				assert_false(it.rare, "no rare crops in the item pools")
	_teardown()


func test_guards_catch() -> void:  # (D1118)
	_setup()
	_due("pickpocket")
	_ask(&"thief_come", {"store": "vegetable"})
	_ask(&"thief_steal")
	assert_eq(_ask(&"thief_caught", {"by": ["e02_guard_b"]}).error, &"bad_request", "only a hired guard")
	game.coins = 5000
	game.level = 9
	assert_true(_ask(&"hire_staff", {"who": "e02_guard_b"}).accepted, "a guard hired")
	assert_eq(String(game.staff["e02_guard_b"].job), "guard", "on the guard job from the start")
	var r: BackendResult = _ask(&"thief_caught", {"by": ["e02_guard_b"]})
	assert_true(r.accepted, "caught by the guard without clicks")
	assert_eq((r.data.by as Array).size(), 1, "in the guard's name")
	assert_true(game.thief.is_empty(), "caught once")
	assert_eq(ThiefRules.bags_at(game, "f1").size(), 1, "its bag waits at the guard's post (D1124)")
	assert_false(bool((r.data.bag as Dictionary).manual), "no manual bonus")
	_teardown()


func test_master_thief_needs_two_guards_and_the_limit() -> void:  # (D1118, D1122)
	_setup()
	game.coins = 50000
	_ask(&"hire_staff", {"who": "e02_guard_b"})
	_due("master_thief")
	_ask(&"thief_come", {"store": "vegetable"})
	_ask(&"thief_steal")
	assert_eq(_ask(&"thief_caught", {"by": ["e02_guard_b"]}).error, &"bad_request", "one guard is not enough")
	assert_eq(_ask(&"thief_caught", {"by": ["e02_guard_b", "e02_guard_b"]}).error, &"bad_request", "not the same one twice")
	_ask(&"hire_staff", {"who": "e01_guard_a"})
	assert_true(_ask(&"thief_caught", {"by": ["e02_guard_b", "e01_guard_a"]}).accepted, "two guards together")
	var per: int = ThiefRules.config().guards_per_post
	for i: int in per:
		_ask(&"hire_staff", {"who": "e02_guard_b"})
	assert_eq(ThiefRules.guards_at(game, "f1").size(), per, "the bansho holds guards_per_post")
	assert_eq(_ask(&"hire_staff", {"who": "e02_guard_b"}).error, &"too_many_guards", "every post full: refused")
	_teardown()


func test_guard_posts() -> void:  # (D1122)
	_setup()
	game.coins = 50000
	assert_eq(String(game.staff.get("e02_guard_b", {}).get("job", "-")), "-", "nobody yet")
	_ask(&"hire_staff", {"who": "e02_guard_b"})
	assert_eq(String(game.staff["e02_guard_b"].job), "guard", "a new guard starts at the town's post")
	game.market_pieces.append({"uid": "p9", "id": "guard_post", "x": 10, "z": 10, "turn": 0, "bp": false, "paid": 800})
	assert_eq(ThiefRules.posts(game).size(), 2, "the bansho and the one built")
	assert_eq(String(ThiefRules.posts(game)[0].id), "bansho", "the town's first")
	assert_true(_ask(&"assign_staff", {"who": "e02_guard_b", "job": "guard:p9"}).accepted, "moved to the built post")
	assert_eq(ThiefRules.guards_at(game, "p9"), ["e02_guard_b"] as Array[String], "now there")
	assert_eq(_ask(&"assign_staff", {"who": "e02_guard_b", "job": "guard:p404"}).error, &"bad_request", "no such post")
	for i: int in ThiefRules.config().guards_per_post - 1:
		_ask(&"hire_staff", {"who": "e02_guard_b"})
		var k: String = ThiefRules.guards_at(game, "f1")[-1]
		_ask(&"assign_staff", {"who": k, "job": "guard:p9"})
	assert_eq(ThiefRules.guards_at(game, "p9").size(), ThiefRules.config().guards_per_post, "the built post full")
	_ask(&"hire_staff", {"who": "e01_guard_a"})
	assert_eq(_ask(&"assign_staff", {"who": "e01_guard_a", "job": "guard:p9"}).error, &"post_full", "no fifth guard there")
	game.market_pieces.remove_at(1)  # (the post sold: its guards back at the bansho)
	assert_eq(ThiefRules.post_of(game, "guard:p9"), "f1", "a post that is gone: the bansho")
	_teardown()


func test_away_theft_waits_for_the_player() -> void:  # (D1123)
	_setup()
	_due("pickpocket")
	_ask(&"thief_come", {"store": "vegetable"})
	assert_true(_ask(&"thief_steal", {"away": true}).accepted, "stolen while the player is elsewhere")
	var kind: ThiefData = ThiefRules.kind_of("pickpocket")
	assert_eq(int(game.thief.until) - game.now(), kind.time_limit + ThiefRules.AWAY_WAIT, "it waits for the player")
	clock.time += 50
	assert_true(_ask(&"thief_arrive").accepted, "the player arrives")
	assert_eq(int(game.thief.until) - game.now(), kind.time_limit, "the chase's own time from now")
	assert_eq(_ask(&"thief_arrive").error, &"bad_request", "once")
	_teardown()


func test_away_guards_cover_the_stall() -> void:  # (D1123)
	_setup()
	game.coins = 50000
	game.market_pieces.append({"uid": "vegetable", "id": "vegetable_stall", "x": 30, "z": 33, "turn": 0, "bp": false, "paid": 0})
	game.market_pieces.append({"uid": "fish", "id": "fishmonger", "x": 90, "z": 90, "turn": 0, "bp": false, "paid": 0})
	_ask(&"hire_staff", {"who": "e02_guard_b"})
	assert_eq(ThiefRules.covering_guards(game, "vegetable"), ["e02_guard_b"] as Array[String], "the bansho's guard covers a stall near it")
	assert_true(ThiefRules.covering_guards(game, "fish").is_empty(), "not one far off")
	_due("pickpocket")
	game.stock["fish"] = {"daikon": 5}
	_ask(&"thief_come", {"store": "fish"})
	_ask(&"thief_steal", {"away": true})
	assert_eq(_ask(&"thief_caught", {"by": ["e02_guard_b"], "away": true}).error, &"bad_request", "no guard covers that stall")
	_teardown()


func test_a_post_holds_four_by_day_and_four_by_night() -> void:  # (D1325)
	_setup()
	game.coins = 500000
	game.level = 40
	var per: int = ThiefRules.config().guards_per_post
	assert_eq(per, 4, "four of each watch")
	for i: int in per:
		assert_true(_ask(&"hire_staff", {"who": "e02_guard_b"}).accepted, "day guard %d" % (i + 1))
	for i: int in per:
		assert_true(_ask(&"hire_staff", {"who": "y12_komainu"}).accepted, "night guard %d" % (i + 1))
	assert_eq(ThiefRules.assigned_at(game, "f1").size(), 2 * per, "eight at the bansho")
	assert_eq(ThiefRules.watch_count(game, "f1", "day"), per, "four by day")
	assert_eq(ThiefRules.watch_count(game, "f1", "night"), per, "four by night")
	assert_eq(_ask(&"hire_staff", {"who": "e01_guard_a"}).error, &"too_many_guards", "no fifth day guard")
	assert_eq(_ask(&"hire_staff", {"who": "y07_tengu"}).error, &"too_many_guards", "no fifth night guard")
	game.market_pieces.append({"uid": "p9", "id": "guard_post", "x": 10, "z": 10, "turn": 0, "bp": false, "paid": 800})
	assert_true(_ask(&"hire_staff", {"who": "y07_tengu"}).accepted, "a new post takes him")
	assert_eq(ThiefRules.post_of(game, String(game.staff["y07_tengu"].job)), "p9", "at the new post")
	assert_eq(_ask(&"assign_staff", {"who": "y07_tengu", "job": "guard"}).error, &"post_full", "the bansho's night watch is full")
	_teardown()
