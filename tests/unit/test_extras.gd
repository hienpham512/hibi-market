extends "res://tests/test_case.gd"
## Phase 8 (D93): today's special sells for double, the fair every 7th day and its prize, rush hours, a Mythic
## spirit's blessing (faster crops, sooner fish), achievements counted from what was done.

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
	game.today = DayRecord.fresh(6)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_special_doubles_and_fair() -> void:
	_setup()
	game.lots = {"p1": "vegetable_store"}
	game.stock["p1"] = {"daikon": 4}
	game.today["special"] = "daikon"
	var r: BackendResult = _ask(&"sell", {"store": "p1", "item": "daikon", "night": false, "spend": 1.0})
	assert_eq(int(r.data.paid), (game.items[&"daikon"] as ItemData).price * (3 if Demand.is_wanted(game.now(), "daikon") else 2),
		"today's special: ×2, ×3 when the weather wants it too (polish-01 item 17)")
	assert_true(Extras.is_fair(6) and not Extras.is_fair(5), "every 7th day is a fair")
	assert_eq(_ask(&"fair_prize", {}).error, &"not_ready", "30 sales first")
	game.today["sold"] = {"daikon": 30}
	assert_true(_ask(&"fair_prize", {}).accepted and int(game.build_inventory.get(Extras.FAIR_PRIZE, 0)) == 1, "the fair's prize")
	assert_eq(_ask(&"fair_prize", {}).error, &"bad_request", "once a fair")
	assert_true(Extras.rush(12.0) and not Extras.rush(9.0), "lunch is a rush hour")
	_teardown()


func test_blessing_and_achievements() -> void:
	_setup()
	game.seeds = {"daikon": 1}
	game.set_tilled("farm:1", true)  # (polish-04 #17: plots start bare; tilled for this test)
	_ask(&"plant", {"field": "farm:1", "crop": "daikon", "paddy": false})
	clock.time += 6  # (D1175: a daikon grows in 20 s now: still growing)
	var g: float = MarketRules.growth(game, "farm:1")
	game.blessing_until = game.now() + 100
	assert_true(MarketRules.growth(game, "farm:1") > g * 1.4, "blessed: crops grow faster")
	var r: BackendResult = _ask(&"customer_extras", {"who": "c24_yoshi"})
	assert_true(r.accepted, "a Mythic customer's extras")
	assert_eq(_ask(&"earn_achievement", {"id": "first_harvest"}).error, &"not_ready", "not before a harvest")
	clock.time += 100
	_ask(&"harvest", {"field": "farm:1"})
	assert_true(_ask(&"earn_achievement", {"id": "first_harvest"}).accepted and game.achievements.has("first_harvest"), "earned")
	game.waters_open = ["river", "lake", "sea"]
	_ask(&"earn_achievement", {"id": "waters"})
	assert_eq(Extras.title(game), "Seaside", "its title for the gate")
	_teardown()


## D261: the achievements book: about sixty, each on one of its pages, every id once.
func test_achievements_book() -> void:
	assert_true(Extras.ACHIEVEMENTS.size() >= 55, "about sixty achievements (%d)" % Extras.ACHIEVEMENTS.size())
	var ids: Dictionary = {}
	for a: Array in Extras.ACHIEVEMENTS:
		assert_false(ids.has(String(a[0])), "%s once" % a[0])
		ids[String(a[0])] = true
		assert_true(Extras.PAGES.has(Extras.page_of(a)), "%s on a page" % a[0])
	var g := GameState.new()
	g.saving = false
	g.load_data()
	for a: Array in Extras.ACHIEVEMENTS:
		var p: Vector2i = Extras.progress(g, a)
		assert_true(p.y > 0 and p.x <= p.y, "%s has a progress" % a[0])
