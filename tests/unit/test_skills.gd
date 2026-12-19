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


func test_the_tree() -> void:  # (polish-04 #40: 3× the nodes, linked, ranked)
	var branches: Dictionary = {}
	var spots: Dictionary = {}
	for s: SkillData in MarketRules.skill_tree():
		branches[String(s.branch)] = int(branches.get(String(s.branch), 0)) + 1
		assert_true(s.amount > 0.0 and not String(s.effect).is_empty(), "%s does something" % s.id)
		assert_true(s.max_rank >= 1, "%s has ranks" % s.id)
		for q: StringName in s.requires_any:
			assert_true(MarketRules.skill(String(q)) != null and MarketRules.skill(String(q)).grid.y < s.grid.y, "%s hangs from %s above it" % [s.id, q])
		assert_true(s.grid.y == 0 or not s.requires_any.is_empty(), "%s is linked into the tree" % s.id)
		var key: String = "%s %s" % [s.branch, s.grid]
		assert_false(spots.has(key), "%s has its own place" % s.id)
		spots[key] = true
	assert_eq(MarketRules.skill_tree().size(), 54, "3× the 18 nodes")
	for b: String in ["farming", "orchard", "animals", "market", "crafting", "gathering"]:
		assert_eq(int(branches.get(b, 0)), 9, "%s: nine nodes" % b)


func test_points_and_order() -> void:
	_setup()
	game.level = 1
	assert_eq(game.skill_points(), 0, "none at level 1")
	assert_eq(_ask(&"learn_skill", {"id": "farming_1"}).error, &"no_skill_points", "a point first")
	game.level = 2
	assert_eq(game.skill_points(), 3, "three a level from level 2 (D1132: two; D1182: five; D1193: three)")
	game.bonus_skill_points = 1
	assert_eq(game.skill_points(), 4, "one more from a grand reward pack")
	game.bonus_skill_points = 0
	assert_eq(_ask(&"learn_skill", {"id": "farming_2"}).error, &"needs_skill", "the node before it first")
	assert_true(_ask(&"learn_skill", {"id": "farming_1"}).accepted, "learned")
	assert_eq(MarketRules.skill_rank(game, "farming_1"), 1, "rank 1")
	assert_eq(_ask(&"learn_skill", {"id": "farming_2"}).error, &"needs_points", "two points in the branch first")
	assert_true(_ask(&"learn_skill", {"id": "farming_1"}).accepted and MarketRules.skill_rank(game, "farming_1") == 2, "rank 2")
	assert_true(_ask(&"learn_skill", {"id": "farming_2"}).accepted and game.skill_points() == 0, "then the next node; no points left")
	game.level = 10
	game.skills = ["farming_1", "farming_1", "farming_1"]
	assert_eq(_ask(&"learn_skill", {"id": "farming_1"}).error, &"maxed", "three ranks at most")
	game.free()


func test_new_effects() -> void:  # (polish-04 #40: selling, orders, rush, tips and XP by skill)
	_setup()
	game.level = 20
	var item: ItemData = game.items[&"daikon"]
	var price: int = MarketRules.sell_price(game, item)
	game.skills = ["market_1", "market_1", "market_b", "market_b", "market_b"]
	assert_true(MarketRules.sell_price(game, item) >= price, "Good haggler: goods sell for more")
	assert_true(is_equal_approx(MarketRules.skill_bonus(game, "sell_bonus"), 0.06), "three ranks of 2%")
	var xp0: int = game.xp
	game.skills = ["farming_1", "farming_1", "farming_b", "farming_b", "farming_d", "farming_d", "farming_d"]
	game.add_xp(100)
	assert_eq(game.xp - xp0, 106, "Harvest songs: 6% more XP")
	game.free()


func test_effects_are_the_rules() -> void:
	_setup()
	game.level = 14
	game.seeds = {"daikon": 5}
	var crop: ItemData = game.items[&"daikon"]
	game.set_tilled("farm:1", true)  # (polish-04 #17: plots start bare; tilled for this test)
	_ask(&"plant", {"field": "farm:1", "crop": "daikon", "paddy": false, "ordinal": 0})
	clock.time += int(crop.grow_seconds * 0.9)
	assert_true(MarketRules.growth(game, "farm:1") < 1.0, "not grown yet")
	game.skills = ["farming_1", "farming_1", "farming_1"]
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
	_ask(&"learn_skill", {"id": "gathering_1"})
	_ask(&"learn_skill", {"id": "gathering_2"})
	_ask(&"learn_skill", {"id": "gathering_2"})
	var used: int = 0
	for k: int in 8:
		MarketRules.use_tool(game, "tool_pickaxe")
	used = 10 - MarketRules.tool_uses(game, "tool_pickaxe")
	assert_true(used < 8, "Careful hands: some uses spared (%d of 8 used)" % used)
	game.free()
