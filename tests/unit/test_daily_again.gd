extends "res://tests/test_case.gd"
## D890: today's challenges done and claimed, another list for the same day, paid in coins, materials and a few
## kokorozuke; refused before the list is claimed or without the price; each more costs more.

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
	game.level = 12
	game.story_seen.append(-2)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_a_new_list_for_a_price() -> void:
	_setup()
	assert_true(_ask(&"daily_new", {}).accepted, "today's list")
	assert_eq(_ask(&"daily_again", {}).error, &"not_ready", "not before today's is done and claimed")
	game.day_orders["done"] = true
	game.day_orders["claimed"] = true
	game.coins = 0
	assert_eq(_ask(&"daily_again", {}).error, &"not_enough_coins", "it costs coins")
	var price: Dictionary = DailyOrders.again_price(game)
	game.coins = int(price.coins) + 10
	game.fox = int(price.kokoro) + 1
	for k: Variant in price.items:
		game.add_item(StringName(String(k)), int(price.items[k]))
	var r: BackendResult = _ask(&"daily_again", {})
	assert_true(r.accepted, "a new list")
	assert_eq(game.coins, 10, "the coins paid")
	assert_eq(game.fox, 1, "a few kokorozuke paid")
	assert_false(bool(game.day_orders.claimed) or bool(game.day_orders.done), "a fresh list to do")
	assert_eq(int(game.day_orders.get("again", 0)), 1, "the first more today")
	game.day_orders["claimed"] = true
	assert_true(int(DailyOrders.again_price(game).coins) > int(price.coins), "the next costs more")
	UtcClock.set_shared(null)


## D1085 (the owner: "the cards must be real: the one chosen after the shuffle opens as the right one"): the card the
## player picks is the pack given: a chapter's pack picked as "grand" is the grand one (its land deed in it).
func test_the_picked_card_is_the_pack_given() -> void:
	_setup()
	game.chapter_packs["3"] = "waiting"
	var r: BackendResult = _ask(&"chapter_pack", {"chapter": 3, "pick": "grand"})
	assert_true(r.accepted, "claimed")
	assert_eq(String(r.data.pack), "grand", "the card picked: grand")
	assert_true((r.data.items as Dictionary).has("land_deed"), "with what a grand pack holds")
	assert_eq(int(r.data.skill), 1, "and one more skill point (D1132)")
	assert_eq(game.bonus_skill_points, 1, "kept in the save")
	game.chapter_packs["4"] = "waiting"
	assert_eq(String(_ask(&"chapter_pack", {"chapter": 4, "pick": "normal"}).data.pack), "normal", "the card picked: normal")
	game.free()


## D1237 (the owner: "the challenge's pack collected but not a task's reward: it should stay for the player to
## collect"): a task's reward earned is never lost when the next list comes; still claimable before.
func test_unclaimed_task_reward_kept() -> void:
	_setup()
	assert_true(_ask(&"daily_new", {}).accepted, "today's list")
	var tasks: Array = game.day_orders.tasks
	tasks[0]["reward"] = {"kind": "kokoro", "n": 7}
	tasks[0]["target"] = 0  # (done)
	game.day_orders["done"] = true
	game.day_orders["claimed"] = true  # (the pack opened first)
	var kz: int = game.fox
	assert_false(bool(tasks[0].get("claimed", false)), "its reward still to claim after the pack")
	var price: Dictionary = DailyOrders.again_price(game)
	game.coins = int(price.coins)
	game.fox += int(price.kokoro)
	for k: Variant in price.items:
		game.add_item(StringName(String(k)), int(price.items[k]))
	var r: BackendResult = _ask(&"daily_again", {})
	assert_true(r.accepted and (r.data.given as Array).size() == 1, "the next list: the reward given, not lost")
	assert_eq(game.fox, kz + 7, "its 7 kokorozuke (the again's price paid from the rest)")
	UtcClock.set_shared(null)


func test_claim_all_and_the_most_urgent_marker() -> void:
	# polish-05 §13, D1301: every challenge reward ready claimed in one request; the button shows the most urgent marker
	_setup()
	assert_true(_ask(&"daily_new", {}).accepted, "today's list")
	assert_eq(_ask(&"daily_task_claim_all", {}).error, &"not_ready", "nothing ready yet")
	var tasks: Array = game.day_orders.tasks
	var ready: int = 0
	for t: Variant in tasks:
		if (t as Dictionary).has("reward") and ready < 2:
			(t as Dictionary)["target"] = 0  # (done at once)
			ready += 1
	var xp0: int = game.xp
	var lv0: int = game.level
	var r: BackendResult = _ask(&"daily_task_claim_all", {})
	assert_true(r.accepted and (r.data.rewards as Array).size() == ready, "both claimed at once")
	assert_true(DailyOrders.task_xp(game) >= 20, "D1352: a challenge gives a good share of a level")
	if game.level == lv0:
		assert_eq(game.xp, xp0 + ready * DailyOrders.task_xp(game), "D1352: each claimed challenge's experience")
	assert_eq(_ask(&"daily_task_claim_all", {}).error, &"not_ready", "nothing left")
	var K := StatusMarker.Kind
	assert_eq(StatusMarker.most_urgent([K.NEW, K.URGENT, K.NONE]), K.URGENT, "almost out of time over new")
	assert_eq(StatusMarker.most_urgent([K.NEW, K.CLAIM, K.URGENT]), K.CLAIM, "a reward to claim first")
	assert_eq(StatusMarker.most_urgent([K.NONE]), K.NONE, "ongoing: no marker")
