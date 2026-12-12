extends "res://tests/test_case.gd"
## Polish-03 #24: the skill tree: a point a Town level, tiers in order, and the effects applied by the rules.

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
	game.coins = 1000
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_the_tree() -> void:
	var branches: Dictionary = {}
	for s: SkillData in MarketRules.skill_tree():
		branches[String(s.branch)] = int(branches.get(String(s.branch), 0)) + 1
		assert_true(s.amount > 0.0 and not String(s.effect).is_empty(), "%s does something" % s.id)
		assert_true(s.tier == 1 or MarketRules.skill(String(s.requires)) != null, "%s's tier before it exists" % s.id)
	for b: String in ["farming", "orchard", "animals", "market", "crafting", "gathering"]:
		assert_eq(int(branches.get(b, 0)), 3, "%s: three tiers" % b)


func test_points_and_order() -> void:
	_setup()
	game.level = 1
	assert_eq(game.skill_points(), 0, "none at level 1")
	assert_eq(_ask(&"learn_skill", {"id": "farming_1"}).error, &"no_skill_points", "a point first")
	game.level = 3
	assert_eq(game.skill_points(), 2, "one a level from level 2")
	assert_eq(_ask(&"learn_skill", {"id": "farming_2"}).error, &"needs_skill", "tier 1 first")
	assert_true(_ask(&"learn_skill", {"id": "farming_1"}).accepted, "learned")
	assert_eq(_ask(&"learn_skill", {"id": "farming_1"}).error, &"bad_request", "once")
	assert_true(_ask(&"learn_skill", {"id": "farming_2"}).accepted and game.skill_points() == 0, "then tier 2; no points left")
	game.free()


func test_effects_are_the_rules() -> void:
	_setup()
	game.level = 10
	game.seeds = {"daikon": 5}
	var crop: ItemData = game.items[&"daikon"]
	game.set_tilled("farm:1", true)  # (polish-04 #17: plots start bare; tilled for this test)
	_ask(&"plant", {"field": "farm:1", "crop": "daikon", "paddy": false, "ordinal": 0})
	clock.time += int(crop.grow_seconds * 0.9)
	assert_true(MarketRules.growth(game, "farm:1") < 1.0, "not grown yet")
	_ask(&"learn_skill", {"id": "farming_1"})
	_ask(&"learn_skill", {"id": "farming_2"})
	assert_eq(MarketRules.growth(game, "farm:1"), 1.0, "Farming skills: crops grow faster")
	var mochi: RecipeData = game.recipes[&"mochi"]
	var before: int = MarketRules.craft_seconds_for(game, mochi, 1)
	_ask(&"learn_skill", {"id": "crafting_1"})
	assert_true(MarketRules.craft_seconds_for(game, mochi, 1) < before, "Crafting skills: faster jobs")
	assert_eq(MarketRules.skill_bonus(game, "patience"), 0.0, "nothing learned for patience yet")
	_ask(&"learn_skill", {"id": "market_1"})
	assert_true(MarketRules.skill_bonus(game, "patience") > 0.0, "Market skills: customers wait longer")
	game.farm_items["tool_pickaxe"] = 1
	_ask(&"learn_skill", {"id": "gathering_1"})
	_ask(&"learn_skill", {"id": "gathering_2"})
	var used: int = 0
	for k: int in 8:
		MarketRules.use_tool(game, "tool_pickaxe")
	used = 10 - MarketRules.tool_uses(game, "tool_pickaxe")
	assert_true(used < 8, "Careful hands: some uses spared (%d of 8 used)" % used)
	game.free()
