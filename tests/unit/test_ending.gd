extends "res://tests/test_case.gd"
## D1309: the story's end has its card: the journey in numbers and a reward, claimed once through the rules.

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
	game.today = DayRecord.fresh(0)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName) -> BackendResult:
	return backend.submit(BackendRequest.new(action, {}))


func _last_chapter() -> int:
	var n: int = 1
	while ResourceLoader.exists("res://data/story/chapter_%d.tres" % (n + 1)):
		n += 1
	return n


func test_the_ending_waits_for_the_last_chapter() -> void:
	_setup()
	assert_false(MarketRules.story_over(game), "a new game is not at the end")
	assert_eq(_ask(&"ending_claim").error, &"not_ready", "no reward before the end")
	game.chapter = _last_chapter()
	assert_false(MarketRules.story_over(game), "the last chapter with goals open is not the end")
	_teardown()


func test_the_ending_reward_is_given_once() -> void:
	_setup()
	game.chapter = _last_chapter()
	for file: String in ResourceLoader.list_directory("res://data/goals"):
		var g := load("res://data/goals".path_join(file)) as GoalData
		if g != null and g.chapter == game.chapter:
			game.goals_done.append(String(g.id))
	assert_true(MarketRules.story_over(game), "every goal of the last chapter done: the end")
	game.record(&"sell", 12)
	var coins: int = game.coins
	var fox: int = game.fox
	var r: BackendResult = _ask(&"ending_claim")
	assert_true(r.accepted, "claimed")
	assert_eq(game.coins - coins, MarketRules.ENDING_COINS, "its coins")
	assert_eq(game.fox - fox, MarketRules.ENDING_KOKORO, "its kokorozuke")
	assert_eq(int(r.data.journey.sold), 12, "the journey's numbers")
	assert_true(game.story_seen.has(-1), "free play from here")
	assert_eq(_ask(&"ending_claim").error, &"already_claimed", "once only")
	assert_eq(game.coins - coins, MarketRules.ENDING_COINS, "nothing more")
	_teardown()
