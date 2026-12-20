extends "res://tests/test_case.gd"
## Polish-04 rules: plots start bare (#17), 15 open plots and 50 to a group (#18), every making place can be rushed
## (#19), slower levelling (#39), a planted tree moves (#12).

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
	game.coins = 500
	game.today = DayRecord.fresh(0)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_plots_start_bare_and_fifteen_are_open() -> void:
	_setup()
	assert_true(game.is_untilled("farm:1"), "a new game's plot is bare soil")
	assert_eq(MarketRules.OPEN_PLOTS, 15, "15 plots open at the start")
	assert_eq(MarketRules.all_plots(), 50, "the field's group holds 50")
	assert_true(MarketRules.plot_open(game, 14) and not MarketRules.plot_open(game, 15), "the 15th is open, the 16th to buy")
	assert_eq(FarmLandRules.MAX_EXTRA, 50, "at most 50 placed anywhere")
	var last: int = 0
	for b: Array in MarketRules.LAND_BLOCKS:
		assert_true(int(b[0]) > last, "each plot a little dearer")
		last = int(b[0])
	game.seeds = {"daikon": 2, "rice": 1}
	assert_eq(_ask(&"plant", {"field": "farm:1", "crop": "daikon", "paddy": false}).error, &"not_tilled", "the hoe first")
	assert_true(_ask(&"till", {"field": "farm:1"}).accepted, "tilled")
	assert_true(_ask(&"plant", {"field": "farm:1", "crop": "daikon", "paddy": false}).accepted, "planted")
	var rice: int = int(game.lifetime.get("plant_rice", 0))
	assert_true(_ask(&"plant", {"field": "farm:60", "crop": "rice", "paddy": true}).accepted, "a paddy needs no hoe")
	assert_eq(int(game.lifetime.get("plant_rice", 0)), rice + 1, "planting rice counts for the chapter")
	_teardown()


func test_levelling_is_slower() -> void:
	_setup()
	# (polish-05 §12.3, D1261: the table the balance bot set for the pacing targets)
	assert_eq(GameState.xp_for(1), 210, "level 2 takes 210 XP (D1279: halved)")
	assert_eq(GameState.xp_for(3), 890, "level 3 to 4 (D1278: shorter)")
	assert_eq(GameState.xp_for(9), 6810, "level 9 to 10 (D1278)")
	assert_eq(GameState.xp_for(7), 1190, "level 7 to 8: a third (D1337)")
	for lv: int in range(1, 20):
		if lv == 6 or lv == 7:
			continue  # (D1337: level 7 to 8 cut to a third on purpose, below 6 to 7)
		assert_true(GameState.xp_for(lv + 1) > GameState.xp_for(lv), "each level takes longer than the last (%d)" % lv)
	# fifteen plots of daikon, tilled, planted and harvested: far from level 2
	game.seeds = {"daikon": 15}
	for i: int in 15:
		game.set_tilled("farm:%d" % i, true)
		_ask(&"plant", {"field": "farm:%d" % i, "crop": "daikon", "paddy": false})
	clock.time += 600
	for i: int in 15:
		_ask(&"harvest", {"field": "farm:%d" % i})
	assert_eq(game.level, 1, "a full field's harvest alone is not level 2 (XP %d)" % game.xp)
	assert_true(game.xp < GameState.xp_for(1) / 2, "half the way at most (D1279)")
	_teardown()


func test_every_making_place_can_be_rushed() -> void:
	_setup()
	game.add_item(&"rice", 30)
	for k: int in 3:
		assert_true(_ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "mochi"}).accepted, "job %d starts" % k)
	game.coins = 2000
	for j: int in 3:
		assert_true(MarketRules.rush_price(game, "job", "sweets_kitchen#%d" % j).x > 0, "place %d has a rush price" % j)
	var jobs: Array = MarketRules._jobs(game, "sweets_kitchen")
	var last_end: int = int(jobs[2].start) + int(jobs[2].seconds)
	assert_true(_ask(&"rush", {"kind": "job", "key": "sweets_kitchen#2", "pay": "coins"}).accepted, "the third place rushed")
	var ready: int = 0
	for job: Variant in MarketRules._jobs(game, "sweets_kitchen"):
		if int(job.start) + int(job.seconds) <= game.now():
			ready += 1
	assert_eq(ready, 1, "only that one is done now")
	assert_true(last_end > game.now(), "it had time left")
	assert_eq(_ask(&"rush", {"kind": "job", "key": "sweets_kitchen#9", "pay": "coins"}).error, &"not_ready", "no such place")
	var b: Button = UiStyle.rush_button(42)
	assert_eq(b.custom_minimum_size, UiStyle.RUSH_SIZE, "the Rush button has one fixed size")
	b.free()
	_teardown()


func test_a_planted_tree_moves() -> void:
	_setup()
	game.saplings["persimmon"] = 1
	assert_true(_ask(&"plant_tree", {"plot": "tree:0:0", "tree": "persimmon"}).accepted, "planted")
	var planted: int = int(game.orchard["tree:0:0"].planted_at)
	assert_true(_ask(&"move_tree", {"from": "tree:0:0", "to": "tree:50:0"}).accepted, "moved 5 m")
	assert_true(game.orchard.has("tree:50:0") and not game.orchard.has("tree:0:0"), "it stands at the new spot")
	assert_eq(int(game.orchard["tree:50:0"].planted_at), planted, "same tree: its age kept")
	assert_eq(_ask(&"move_tree", {"from": "tree:50:0", "to": "tree:9000:0"}).error, &"outside_land", "D630: anywhere on the player's land, not off it")
	_teardown()
