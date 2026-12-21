extends "res://tests/test_case.gd"
## D501: the sellers' and farm helpers' special skills, in the rules.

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
	game.level = 30
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _item_of(store_family: String) -> ItemData:
	for it: ItemData in game.items.values():
		if String(it.store) == store_family:
			return it
	return null


func _sale_at(store: String, item: ItemData) -> int:
	game.stock[store] = {String(item.id): 1}
	return int(backend.submit(BackendRequest.new(&"sell", {"store": store, "item": String(item.id)})).data.get("paid", 0))


func test_counts_twice_and_sweet_tooth() -> void:
	_setup()
	var item: ItemData = _item_of("sweets")
	assert_true(item != null, "a sweet")
	var plain: int = _sale_at("sweets_stall", item)
	game.staff["s12_ishida"] = {"job": "store:sweets_stall", "level": 1, "xp": 0, "hired": clock.time}
	var counted: int = _sale_at("sweets_stall", item)
	assert_true(counted > plain or plain < 10, "Ishida: 10%% more coins (%d → %d)" % [plain, counted])
	game.staff.erase("s12_ishida")
	game.staff["s02_momo"] = {"job": "store:sweets_stall", "level": 1, "xp": 0, "hired": clock.time}
	var sweet: int = _sale_at("sweets_stall", item)
	assert_true(sweet > plain or plain < 10, "Momo: sweets 10%% dearer (%d → %d)" % [plain, sweet])
	_teardown()


func test_gentle_giant_gathers_one_more() -> void:
	_setup()
	game.staff["f06_iwao"] = {"job": "gather", "level": 1, "xp": 0, "hired": clock.time}
	var plain: BackendResult = backend.submit(BackendRequest.new(&"gather", {"spot": "gather:0", "material": "wood"}))
	clock.time += 100000
	var big: BackendResult = backend.submit(BackendRequest.new(&"gather", {"spot": "gather:1", "material": "wood", "by": "f06_iwao"}))
	assert_true(plain.accepted and big.accepted, "both gathered")
	assert_true(int(big.data.count) >= 3, "Iwao: one more (2-3 plus 1)")
	_teardown()


func test_tree_talker_brings_fruit_sooner() -> void:
	_setup()
	var t: TreeData = game.tree_types.values()[0]
	game.orchard["orchard:0"] = {"tree": String(t.id), "planted_at": clock.time - 60, "picked_at": 0}
	var before: float = MarketRules.fruit_progress(game, "orchard:0")
	game.staff["f03_kazu"] = {"job": "orchard", "level": 1, "xp": 0, "hired": clock.time}
	assert_true(MarketRules.fruit_progress(game, "orchard:0") > before, "Kazu: the tree further on")
	_teardown()


func test_every_seller_and_helper_has_a_skill() -> void:
	_setup()
	for d: StaffData in game.staff_types.values():
		if d.role != StaffData.Role.TSUKUMOGAMI and d.role != StaffData.Role.GUARD:  # (D1118: the guards have none)
			assert_true(StaffSkills.SKILLS.has(d.special), "%s has a skill" % d.id)
	_teardown()


## D527 (the owner: "the human staff work only by day; at night the spirit helpers, farm and market"): the spirits work
## by night with their own skills; a place holds its sellers per shift (a day seller and a night spirit together).
func test_night_spirits_and_shifts() -> void:
	var g := GameState.new()
	g.saving = false
	g.load_data()
	var spirits: int = 0
	for d: StaffData in g.staff_types.values():
		if d.shift == "night" and d.role == StaffData.Role.GUARD:
			continue  # (D1290: the night guards, no skill: as the day guards)
		if d.shift == "night":
			spirits += 1
			assert_false(StaffSkills.words(d.special)[0].is_empty(), "%s has a skill" % d.id)
			assert_true(d.role != StaffData.Role.TSUKUMOGAMI, "a seller or a farm helper")
		else:
			assert_eq(d.shift, "day", "%s works by day" % d.id)
	assert_eq(spirits, 9, "nine night tsukumo")
	assert_true(GameState.is_day_hour(12.0) and not GameState.is_day_hour(22.0) and not GameState.is_day_hour(3.0), "day is 5 to 19")
	GameState.shifts_on = true
	g.staff["s01_okane"] = {"job": "store:x", "level": 1}
	g.staff["h05_lantern"] = {"job": "store:x", "level": 1}
	var day: bool = GameState.is_day_hour(GameClock.hour())
	assert_eq(g.on_shift("s01_okane"), day, "the day seller works by day only")
	assert_eq(g.on_shift("h05_lantern"), not day, "the night tsukumo by night only")
	assert_eq(g.sellers_at("x", true).size(), 2, "both put there")
	assert_eq(g.sellers_at("x").size(), 1, "one at work now")
	GameState.shifts_on = false
	g.free()


func test_night_guards_keep_the_night_watch() -> void:
	# D1290: guards by night too: Komainu and Tengu on the guards' night side; each guard on duty only on its watch
	var g := GameState.new()
	g.saving = false
	g.load_data()
	var night_guards: Array = g.staff_types.values().filter(func(d: StaffData) -> bool:
		return d.role == StaffData.Role.GUARD and d.shift == "night")
	assert_eq(night_guards.size(), 2, "two night guards")
	g.staff["e02_guard_b"] = {"job": "guard"}
	g.staff["y12_komainu"] = {"job": "guard"}
	var day: bool = GameState.is_day_hour(MarketRules.hour_of(g.now()))
	var on: Array[String] = ThiefRules.guards(g)
	assert_eq(on.has("e02_guard_b"), day, "the day guard by day")
	assert_eq(on.has("y12_komainu"), not day, "the night guard by night")
	g.free()

