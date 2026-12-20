extends "res://tests/test_case.gd"
## D499: trees can be rushed; the order keeper rushes only when allowed, with coins, up to his day's limit.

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
	game.coins = 100000
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _tree() -> String:
	var t: TreeData = game.tree_types.values()[0]
	game.orchard["orchard:0"] = {"tree": String(t.id), "planted_at": game.now(), "picked_at": 0}
	return "orchard:0"


func test_a_tree_can_be_rushed() -> void:
	_setup()
	var key: String = _tree()
	assert_true(MarketRules.rush_left(game, "tree", key) > 0, "a young tree has time left")
	var r: BackendResult = backend.submit(BackendRequest.new(&"rush", {"kind": "tree", "key": key, "pay": "coins"}))
	assert_true(r.accepted, "rushed")
	assert_true(MarketRules.fruit_progress(game, key) >= 1.0, "its fruit ripe now")
	_teardown()


func test_keeper_rushes_only_when_allowed_and_within_the_limit() -> void:
	_setup()
	game.staff["h_keeper"] = {"job": "orders", "level": 1, "xp": 0, "hired": clock.time}
	var key: String = _tree()
	var ask := func() -> BackendResult:
		return backend.submit(BackendRequest.new(&"rush", {"kind": "tree", "key": key, "pay": "coins", "by": "h_keeper"}))
	backend.submit(BackendRequest.new(&"set_keeper_rush", {"who": "h_keeper", "on": false, "cap": 1}))  # (D817: on by default)
	assert_eq((ask.call() as BackendResult).error, &"not_allowed", "not allowed when turned off")
	assert_true(backend.submit(BackendRequest.new(&"set_keeper_rush", {"who": "h_keeper", "on": true, "cap": 1})).accepted, "allowed")
	# (D1187, the owner: "no limit, as long as the player has coins and night coins; with neither they wait")
	game.coins = 0
	game.kokorozuke = 0
	assert_eq((ask.call() as BackendResult).error, &"not_enough_coins", "no coins, no kokorozuke: he waits")
	game.kokorozuke = 100
	var kz: int = MarketRules.rush_price(game, "tree", key).y
	assert_true((ask.call() as BackendResult).accepted, "no coins: rushed with kokorozuke (no cap)")
	assert_eq(game.kokorozuke, 100 - kz, "its kokorozuke price")
	_tree()
	game.coins = 100000
	assert_true((ask.call() as BackendResult).accepted, "with coins: rushed with coins, no daily limit")
	assert_eq(game.kokorozuke, 100 - kz, "kokorozuke kept while coins last")
	_teardown()


## D1323: the keeper looks for what to rush down the whole chain: an order's good cooking at the back of a factory,
## and the ingredient growing for it, even though both are "on their way".
func test_keeper_rushes_down_the_chain() -> void:
	_setup()
	var cake: RecipeData = null  # (a workshop recipe made from a crop)
	for rc: RecipeData in game.recipes.values():
		if rc.workshop == &"" or rc.inputs.size() != 1:
			continue
		var input: ItemData = game.items.get(StringName(String(rc.inputs.keys()[0]))) as ItemData
		if input != null and input.kind == ItemData.Kind.CROP:
			cake = rc
			break
	assert_true(cake != null, "a recipe made from a crop")
	var crop: String = String(cake.inputs.keys()[0])
	var good: String = String(cake.output)
	game.taken.append({"id": "o1", "items": {good: 4 * cake.output_count}, "ends": game.now() + 3600})
	var ws: String = String(cake.workshop)
	game.crafting[ws] = {"recipe": "other", "start": game.now(), "seconds": 300}
	game.queues[ws] = [{"recipe": String(cake.id), "start": game.now(), "seconds": 600}]  # (the needed batch, at the back)
	game.fields["field:0"] = {"crop": crop, "planted_at": game.now()}  # (its ingredient, growing)
	var play := GamePlay.new()
	play.game = game
	var found: Array = play.keeper_rush_tries()
	assert_false(found.is_empty(), "something to rush")
	var kinds: Dictionary = {}
	for t: Array in found[1]:
		kinds[String(t[0]) + ":" + String(t[2])] = String(t[1])
	assert_true(kinds.has("job:" + good), "the needed batch, though it is behind another")
	assert_eq(kinds.get("job:" + good, ""), ws + "#1", "that very batch, not the one in front")
	assert_true(kinds.has("field:" + crop), "the ingredient growing for the batches still to make")
	game.taken[0]["items"] = {good: cake.output_count}  # (only the batch already cooking is wanted)
	var found2: Array = play.keeper_rush_tries()
	var only: Array = (found2[1] as Array).filter(func(t: Array) -> bool: return String(t[0]) == "field")
	assert_true(only.is_empty(), "no ingredient hurried for a batch that already has its own")
	play.free()
	_teardown()
