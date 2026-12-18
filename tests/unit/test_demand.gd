extends "res://tests/test_case.gd"
## Game flow v5, phase D (D221): the weather and the season decide what is wanted; wanted goods sell for more, the
## town's weather businesses earn more tips, and the tip tells the next hour.

var clock: FixedUtcClock
var game: GameState
var backend: LocalBackend


func _setup(at: int) -> void:
	clock = FixedUtcClock.new()
	clock.time = at
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.today = DayRecord.fresh(0)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


## The first hour from `from` whose weather is `kind`.
func _hour_of(kind: int, from: int) -> int:
	for h: int in 24 * 120:
		var t: int = from + h * 3600
		if int(Weather.draw(t)[0]) == kind:
			return t
	return -1


func test_rain_wants_hot_soups_and_umbrellas() -> void:
	var t: int = _hour_of(Weather.Kind.RAIN, 1_800_000_000)
	assert_true(t > 0, "some hour rains")
	assert_true(Demand.is_wanted(t, "udon") and Demand.is_wanted(t, "clam_soup"), "hot soups in the rain")
	assert_eq(Demand.bonus(t, "udon"), Demand.WANT_BONUS, "they sell for more")
	assert_eq(Demand.town_bonus(t, "umbrella"), Demand.TOWN_BONUS, "the umbrella shop is busy")
	assert_eq(Demand.town_bonus(t, "goldfish"), 1.0, "not the goldfish stall")


func test_a_wanted_good_sells_for_more() -> void:
	var t: int = _hour_of(Weather.Kind.RAIN, 1_800_000_000)
	_setup(t)
	game.stock["tofu"] = {"udon": 2}
	var r: BackendResult = backend.submit(BackendRequest.new(&"sell", {"store": "tofu", "item": "udon", "night": false, "spend": 1.0}))
	var wanted_paid: int = int(r.data.paid)
	_teardown()
	var dry: int = _hour_of(Weather.Kind.CLEAR, 1_800_000_000)
	while Demand.is_wanted(dry, "udon"):
		dry = _hour_of(Weather.Kind.CLEAR, dry + 3600)
	_setup(dry)
	game.stock["tofu"] = {"udon": 2}
	r = backend.submit(BackendRequest.new(&"sell", {"store": "tofu", "item": "udon", "night": false, "spend": 1.0}))
	assert_true(wanted_paid > int(r.data.paid), "udon fetches more in the rain (%d vs %d)" % [wanted_paid, int(r.data.paid)])
	_teardown()


func test_tips_double_for_a_busy_business() -> void:
	var t: int = _hour_of(Weather.Kind.RAIN, 1_800_000_000)
	_setup(t)
	var busy: BackendResult = backend.submit(BackendRequest.new(&"tip", {"night": false, "spend": 1.0, "level": 1, "town": "umbrella"}))
	var quiet: BackendResult = backend.submit(BackendRequest.new(&"tip", {"night": false, "spend": 1.0, "level": 1, "town": "goldfish"}))
	assert_eq(int(busy.data.paid), int(quiet.data.paid) * 2, "twice the tip at the umbrella shop in the rain")
	_teardown()


func test_the_tip_tells_the_next_hour() -> void:
	# (D1134: the weather changes within the game day; "the next hour" is the next game hour, 60 real seconds)
	var t: int = 1_800_000_000
	for _i: int in 50:
		var nx: Array = Weather.next_change(t)
		if nx.is_empty():
			t += 1440
			continue
		if int(nx[1]) != int(Weather.draw(t)[0]):
			assert_true(Demand.tip(int(nx[0]) - 30, func(id: String) -> String: return id).contains("Next hour"), "a change ahead is told")
			return
		t = int(nx[0])
	assert_true(false, "the weather changes some hour")


## D523 (the owner: "a sold-out good with nothing left to restock leaves the list: keep it at 0 when the place has
## staff"): the last one sold at a staffed place stays on its setup list for its seller to refill; unstaffed, it goes.
func test_sold_out_stays_listed_with_staff() -> void:
	_setup(1_800_000_000)
	game.stock["tofu"] = {"udon": 1}
	game.staff["s01_okane"] = {"job": "store:tofu", "level": 1}
	backend.submit(BackendRequest.new(&"sell", {"store": "tofu", "item": "udon", "night": false, "spend": 1.0}))
	assert_false((game.stock.get("tofu", {}) as Dictionary).has("udon"), "none left on the shelf")
	assert_true(((game.setups.get("tofu", {}) as Dictionary).get("order", []) as Array).has("udon"), "still on its list")
	assert_true(int(((game.setups.get("tofu", {}) as Dictionary).get("qty", {}) as Dictionary).get("udon", 0)) > 0, "to be refilled")
	game.staff.clear()
	game.setups.clear()
	game.stock["tofu"] = {"udon": 1}
	backend.submit(BackendRequest.new(&"sell", {"store": "tofu", "item": "udon", "night": false, "spend": 1.0}))
	assert_false(game.setups.has("tofu"), "no staff: off the list as before")
	_teardown()
