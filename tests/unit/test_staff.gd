extends "res://tests/test_case.gd"
## Phase 5 (D90): hiring, jobs, sellers' orders (Common and Uncommon only, outside the player's slots), daily wages,
## staff learning with work, the tsukumogami's bonuses.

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
	game.coins = 3000
	game.level = 8
	game.today = DayRecord.fresh(0)
	game.lots = {"p1": "vegetable_store"}
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_hire_assign_and_wages() -> void:
	_setup()
	game.level = 4
	assert_eq(_ask(&"hire_staff", {"who": "s01_okane"}).error, &"locked", "sellers from level 5")
	game.level = 8
	var d: StaffData = game.staff_types[&"s01_okane"]
	assert_true(_ask(&"hire_staff", {"who": "s01_okane"}).accepted and game.coins == 3000 - d.hire_cost, "hired")
	assert_true(_ask(&"assign_staff", {"who": "s01_okane", "job": "store:p1"}).accepted, "at the vegetable stall")
	assert_eq(game.sellers_at("p1"), ["s01_okane"] as Array[String], "she sells there")
	_ask(&"hire_staff", {"who": "s02_momo"})
	# (D530: one seller by day, one by night: another by day replaces the one there; a night one is added)
	assert_true(_ask(&"assign_staff", {"who": "s02_momo", "job": "store:p1"}).accepted, "Momo takes the day")
	assert_eq(game.sellers_at("p1", true), ["s02_momo"] as Array[String], "Okane-san replaced")
	assert_eq(String(game.staff["s01_okane"].job), "", "and free for another job")
	_ask(&"hire_staff", {"who": "h05_lantern"})
	assert_true(_ask(&"assign_staff", {"who": "h05_lantern", "job": "store:p1"}).accepted, "Tōrō by night")
	assert_eq(game.sellers_at("p1", true).size(), 2, "one by day, one by night")
	# (D845, the owner: "Take off in a store's Staff doesn't work": a seller's job "" was refused)
	assert_true(_ask(&"assign_staff", {"who": "h05_lantern", "job": ""}).accepted, "Take off is accepted")
	assert_eq(game.sellers_at("p1", true), ["s02_momo"] as Array[String], "Tōrō off the stall")
	assert_eq(String(game.staff["h05_lantern"].job), "", "and free")
	_ask(&"assign_staff", {"who": "h05_lantern", "job": "store:p1"})
	_ask(&"assign_staff", {"who": "s01_okane", "job": "store:p1"})
	var coins: int = game.coins
	var r: BackendResult = _ask(&"pay_wages", {})
	assert_eq(int(r.data.paid), game.wages(), "the day's wages")
	assert_eq(game.coins, coins - game.wages(), "paid from the purse")
	assert_true(int(game.today.spending.wages) > 0, "on the day's record")
	game.coins = 3
	r = _ask(&"pay_wages", {})
	assert_true(int(r.data.paid) == 3 and game.coins == 0, "never into debt")
	_teardown()


func test_sellers_take_common_orders() -> void:
	_setup()
	_ask(&"hire_staff", {"who": "s01_okane"})
	_ask(&"assign_staff", {"who": "s01_okane", "job": "store:p1"})
	var fumi: CustomerProfile = load("res://data/customers/c04_fumi.tres")
	game.offers["c04_fumi"] = OrderRules.priced(game, fumi, {"daikon": 2}, 300)
	game.order_slots = 0  # (the player's slots full: the seller's order is her own)
	assert_true(_ask(&"take_order", {"who": "c04_fumi", "by": "s01_okane"}).accepted, "the seller takes it")
	assert_eq(String(game.taken[0].staff), "s01_okane", "hers")
	assert_eq((game.rules as MarketRules).player_orders(), 0, "not in the player's slots")
	game.add_item(&"daikon", 2)
	var r: BackendResult = _ask(&"deliver_order", {"id": String(game.taken[0].id), "by": "s01_okane"})
	assert_true(r.accepted and int(r.data.tip) == 0, "delivered by her, without a speed tip")
	var rare: CustomerProfile = null
	for f: String in ResourceLoader.list_directory("res://data/customers"):
		var pr := load("res://data/customers/" + f) as CustomerProfile
		if pr != null and int(pr.tier.tier) >= RarityTier.Tier.RARE:
			rare = pr
	game.offers[String(rare.id)] = OrderRules.priced(game, rare, {"daikon": 1}, 300)
	assert_eq(_ask(&"take_order", {"who": String(rare.id), "by": "s01_okane"}).error, &"too_rare_for_staff", "rare customers come to the player")
	_teardown()


func test_staff_learn_and_bonuses() -> void:
	_setup()
	_ask(&"hire_staff", {"who": "h03_basket"})
	for i: int in 8:
		clock.time += MarketRules.GATHER_SECONDS
		_ask(&"gather", {"spot": "gather:1", "material": "wood", "by": "h03_basket"})
	assert_eq(int(game.staff["h03_basket"].level), 1, "D447: work alone doesn't raise their level")
	var cost: Dictionary = MarketRules.staff_upgrade_cost(game, "h03_basket")
	assert_true(int(cost.coins) > 0 and int(cost.fox) > 0 and (cost.items as Dictionary).size() > Materials.upgrade_items(1).size(), "coins, night tips, a good, materials")
	assert_eq(_ask(&"upgrade_staff", {"who": "h03_basket"}).error, &"not_enough", "the player pays")
	game.coins += int(cost.coins)
	game.fox += int(cost.fox)
	for id: Variant in cost.items:
		game.add_item(StringName(String(id)), int(cost.items[id]))
	assert_true(_ask(&"upgrade_staff", {"who": "h03_basket"}).accepted and int(game.staff["h03_basket"].level) == 2, "level 2, by the player")
	# (D530: the tsukumo are the night's sellers and farm helpers now: no storehouse or atmosphere jobs)
	_ask(&"hire_staff", {"who": "h01_broom"})
	assert_true(_ask(&"let_go", {"who": "h01_broom"}).accepted and not game.staff.has("h01_broom"), "let go")
	_teardown()


func test_helper_card_log_and_contract() -> void:  # (polish-02 #30)
	_setup()
	assert_true(_ask(&"hire_staff", {"who": "h03_basket"}).accepted, "hired")
	assert_eq(int(game.staff["h03_basket"].hired), game.now(), "the day they were hired")
	var left: int = MarketRules.contract_left(game)
	assert_true(left > 0 and left <= MarketRules.MARKET_SECONDS, "paid at the next midnight")
	for tool: String in ["tool_saw", "tool_pickaxe", "tool_sickle", "tool_basket", "tool_shovel", "tool_trap", "net"]:
		game.farm_items[tool] = 1  # (polish-03 #15: the forest's things take the player's tools)
	var gr: BackendResult = _ask(&"gather", {"spot": "gather:forest:1", "by": "h03_basket"})
	assert_true(gr.accepted, "work done")
	var log: Array = MarketRules.work_log(game, "h03_basket")
	assert_eq(log.size(), 1, "one entry")
	assert_eq(String(log[0][1]), "gather", "what")
	assert_eq(String(log[0][2]), String(gr.data.item), "of which good")
	assert_true(int(log[0][3]) >= 1, "how many")
	clock.time += MarketRules.WORK_LOG_SECONDS + 1
	assert_true(MarketRules.work_log(game, "h03_basket").is_empty(), "only the last 24 minutes")
	_teardown()
