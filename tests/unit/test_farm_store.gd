extends "res://tests/test_case.gd"
## The farm store (game-flow v3 section 7) and Hibi Town's workshop queues: seed packets bought and used, fertilizer,
## selling surplus at the base price, jobs queued behind each other and collected together.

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


func test_seed_packets() -> void:
	_setup()
	game.set_tilled("farm:1", true)  # (polish-04 #17: plots start bare; tilled for this test)
	assert_eq(_ask(&"plant", {"field": "farm:1", "crop": "daikon", "paddy": false}).error, &"no_seeds", "no seed, no planting")
	var cost: int = (game.items[&"daikon"] as ItemData).seed_cost * 5
	assert_true(_ask(&"buy_seeds", {"crop": "daikon", "count": 5}).accepted and game.coins == 500 - cost, "five packets bought")
	assert_eq(int(game.today.spending.seeds), cost, "on the day's record")
	game.set_tilled("farm:1", true)  # (polish-04 #17: plots start bare; tilled for this test)
	assert_true(_ask(&"plant", {"field": "farm:1", "crop": "daikon", "paddy": false}).accepted, "planted with a packet")
	assert_eq(int(game.seeds.daikon), 4, "one used")
	game.level = 1
	var locked: ItemData = null
	for item: ItemData in game.items.values():
		if item.kind == ItemData.Kind.CROP and item.unlock_level > 1:
			locked = item
	if locked != null:
		assert_eq(_ask(&"buy_seeds", {"crop": String(locked.id), "count": 5}).error, &"locked", "only crops unlocked")
	_teardown()


func test_fertilizer() -> void:
	_setup()
	game.level = 2
	game.seeds = {"daikon": 1}
	assert_true(_ask(&"buy_farm_item", {"item": "fertilizer", "count": 3}).accepted and int(game.farm_items.fertilizer) == 3, "bought")
	assert_eq(_ask(&"use_farm_item", {"item": "fertilizer", "field": "farm:1"}).error, &"not_growing", "only on a growing crop")
	game.set_tilled("farm:1", true)  # (polish-04 #17: plots start bare; tilled for this test)
	_ask(&"plant", {"field": "farm:1", "crop": "daikon", "paddy": false})
	var before: float = MarketRules.growth(game, "farm:1")
	assert_true(_ask(&"use_farm_item", {"item": "fertilizer", "field": "farm:1"}).accepted, "used")
	assert_near(MarketRules.growth(game, "farm:1"), before + (1.0 - before) * 0.5, 0.02, "half the time left is gone")
	assert_eq(int(game.farm_items.fertilizer), 2, "one used")
	_teardown()


func test_selling_surplus() -> void:
	_setup()
	game.add_item(&"daikon", 4)
	var price: int = (game.items[&"daikon"] as ItemData).price
	var r: BackendResult = _ask(&"sell_goods", {"item": "daikon", "count": 3})
	assert_true(r.accepted and game.coins == 500 + price * 3 and game.count(&"daikon") == 1, "sold at the base price")
	assert_eq(int(game.today.income.farm_sales), price * 3, "on the day's record")
	assert_eq(_ask(&"sell_goods", {"item": "daikon", "count": 3}).error, &"missing_ingredients", "only what is there")
	_teardown()


func test_workshop_queue() -> void:
	_setup()
	game.add_item(&"rice", 60)
	for i: int in 5:
		assert_true(_ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "mochi"}).accepted, "queued %d" % i)
	assert_eq(_ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "mochi"}).error, &"queue_full", "five places as built (11 Dec)")
	game.coins = 10000
	game.level = 3
	for m: String in ["plank", "nail", "rope", "wood", "bamboo", "stone", "clay", "iron_ore"]:  # (D447: upgrades take materials)
		game.add_item(StringName(m), 200)
	var up: BackendResult = _ask(&"upgrade_factory", {"workshop": "sweets_kitchen"})
	assert_true(up.accepted and int(up.data.step) == 2, "the first upgrade")
	assert_true(_ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "mochi"}).accepted, "a sixth place")
	var job: Dictionary = game.crafting["sweets_kitchen"]
	for other: Variant in MarketRules.queued(game, "sweets_kitchen"):  # (polish-02 #8: all side by side)
		assert_true(int(other.start) <= game.now(), "every job started at once, in parallel")
	var last_end: int = int(job.start) + int(job.seconds)
	for other: Variant in MarketRules.queued(game, "sweets_kitchen"):
		last_end = maxi(last_end, int(other.start) + int(other.seconds))
	clock.time = last_end + 1
	var r: BackendResult = _ask(&"collect", {"workshop": "sweets_kitchen"})
	assert_true(r.accepted and int(r.data.count) == 6 and game.count(&"mochi") == 6, "all six finished together, collected at once")
	assert_false(game.crafting.has("sweets_kitchen"), "every slot free again")
	_teardown()


func test_factory_upgrades_like_hibi_town() -> void:
	_setup()
	var recipe: RecipeData = game.recipes[&"mochi"]
	assert_eq(MarketRules.queue_size(1), 5, "five places as built (11 Dec)")
	assert_eq(MarketRules.queue_size(8), 12, "twelve fully upgraded")
	assert_true(MarketRules.craft_seconds(recipe, 8) < MarketRules.craft_seconds(recipe, 1), "faster when upgraded")
	game.coins = 0
	game.level = 1
	assert_eq(_ask(&"upgrade_factory", {"workshop": "sweets_kitchen"}).error, &"locked", "a player level first")
	game.level = 20
	assert_eq(_ask(&"upgrade_factory", {"workshop": "sweets_kitchen"}).error, &"not_enough_coins", "then its price")
	game.coins = 1000000
	for m: String in ["plank", "nail", "rope", "wood", "bamboo", "stone", "clay", "iron_ore"]:  # (D447: upgrades take materials)
		game.add_item(StringName(m), 200)
	var looks: Array = []
	for i: int in 7:
		var r: BackendResult = _ask(&"upgrade_factory", {"workshop": "sweets_kitchen"})
		assert_true(r.accepted, "upgrade %d" % (i + 2))
		looks.append(int(r.data.model_level))
	assert_eq(looks, [1, 2, 2, 2, 3, 3, 3], "a new look at steps 3 and 6")
	assert_eq(_ask(&"upgrade_factory", {"workshop": "sweets_kitchen"}).error, &"fully_upgraded", "seven upgrades")
	var old := GameState.new()  # (a save from before D123: the look level becomes a step)
	var d: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	d.erase("factory_steps")
	d.building_levels["farm:tea_roaster"] = 3
	old.from_dict(d)
	assert_eq(MarketRules.factory_step(old, "tea_roaster"), 6, "level 3 became step 6")
	old.free()


func test_rush_finishes_a_timer_now() -> void:  # (polish-01 item 18)
	_setup()
	game.seeds = {"daikon": 1}
	game.set_tilled("farm:1", true)  # (polish-04 #17: plots start bare; tilled for this test)
	_ask(&"plant", {"field": "farm:1", "crop": "daikon", "paddy": false})
	var price: Vector2i = MarketRules.rush_price(game, "field", "farm:1")
	assert_true(price.x > 0 and price.y > 0, "a price in coins and in kokorozuke")
	clock.time += 6  # (D1175: shorter crops: still growing)
	assert_true(MarketRules.rush_price(game, "field", "farm:1").x <= price.x, "less time left, cheaper")
	game.coins = 1000
	var coins: int = game.coins
	var p: Vector2i = MarketRules.rush_price(game, "field", "farm:1")
	assert_true(_ask(&"rush", {"kind": "field", "key": "farm:1", "pay": "coins"}).accepted, "rushed")
	assert_true(game.coins == coins - p.x and MarketRules.growth(game, "farm:1") >= 1.0, "paid, and ripe now")
	assert_eq(_ask(&"rush", {"kind": "field", "key": "farm:1", "pay": "coins"}).error, &"not_ready", "nothing left to rush")
	game.add_item(&"rice", 30)
	_ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "mochi"})
	_ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "mochi"})
	game.kokorozuke = 50
	assert_true(_ask(&"rush", {"kind": "craft", "key": "sweets_kitchen", "pay": "kokorozuke"}).accepted, "a job rushed with kokorozuke")
	assert_true(MarketRules.craft_progress(game, "sweets_kitchen") >= 1.0, "done now")
	var next: Dictionary = MarketRules.queued(game, "sweets_kitchen")[0]
	assert_true(MarketRules.craft_progress(game, "sweets_kitchen") >= 1.0 and int(next.start) <= game.now(), "the other kept running beside it")
	_teardown()


func test_clearing_a_tree_needs_the_tool() -> void:  # (polish-01 item 23)
	_setup()
	var cat := load("res://data/catalog/catalog.tres") as DecorCatalog
	var tree: Dictionary = {}
	for e: Dictionary in cat.entries:
		if int(e.get("piece_kind", 0)) == PlacePiece.Kind.TREE and int(e.get("cost", 0)) > 0:
			tree = e
			break
	assert_false(tree.is_empty(), "a tree in the shop")
	assert_eq(_ask(&"remove_tree", {"model": String(tree.model)}).error, &"no_cleaning_tool", "the cleaning tool first")
	game.farm_items["cleaning_tool"] = 1
	var coins: int = game.coins
	var r: BackendResult = _ask(&"remove_tree", {"model": String(tree.model)})
	assert_true(r.accepted and game.coins == coins + int(floor(int(tree.cost) * MarketRules.CLEAR_TREE_SHARE)), "half its price back")
	assert_eq(int(game.farm_items.cleaning_tool), 1, "the tool is kept")
	_teardown()


func _forest_spot(group: String) -> String:
	var layout := load(ForestBase.LAYOUT) as PlaceLayout
	for i: int in layout.pieces.size():
		if layout.pieces[i].kind == PlacePiece.Kind.GATHER and MarketRules.group_of(layout.pieces[i]) == group:
			return "gather:forest:%d" % i
	return ""


## Polish-03 #15–16: each thing in the forest takes its own tool (the net for insects, the pickaxe for rocks); tools come
## in stacks and wear out after their uses.
func test_forest_finds_need_their_tools() -> void:
	_setup()
	game.level = 5
	var tree: String = _forest_spot("critter")
	var rock: String = _forest_spot("rock")
	assert_eq(_ask(&"gather", {"spot": tree}).error, &"needs_net", "insects need the bug net")
	assert_eq(_ask(&"gather", {"spot": rock}).error, &"needs_tool_pickaxe", "rocks need the pickaxe")
	game.coins = 5000
	assert_true(_ask(&"buy_farm_item", {"item": "net", "count": 1, "confirmed": true}).accepted, "the net bought")
	assert_true(_ask(&"buy_farm_item", {"item": "tool_pickaxe", "count": 2, "confirmed": true}).accepted, "two pickaxes: a stack")
	assert_eq(MarketRules.tool_uses(game, "tool_pickaxe"), 20, "two pickaxes of 10 uses")
	var find: ForestFindData = MarketRules.forest_find(game, tree)
	var caught: BackendResult = _ask(&"gather", {"spot": tree})
	assert_true(caught.accepted and String(caught.data.find) == String(find.id), "what stood there, caught: " + String(find.id))
	assert_eq(game.count(find.item), 1, "into the storehouse")
	assert_eq(_ask(&"gather", {"spot": tree}).error, &"not_ready", "it comes back later")
	clock.time += find.respawn_seconds + 1
	assert_true(_ask(&"gather", {"spot": tree}).accepted, "back on its own UTC time")
	var r: BackendResult = _ask(&"gather", {"spot": rock})
	assert_true(r.accepted and int(r.data.count) >= 1, "the rock broken")
	assert_eq(MarketRules.tool_uses(game, "tool_pickaxe"), 19, "one use gone")
	assert_eq(MarketRules.tool_uses(game, "net"), 10, "the net used twice of 12")
	for k: int in 10:  # (the first pickaxe wears out: the second takes over)
		MarketRules.use_tool(game, "tool_pickaxe")
	assert_eq(int(game.farm_items.get("tool_pickaxe", 0)), 1, "one pickaxe left in the stack")
	for k: int in 9:
		MarketRules.use_tool(game, "tool_pickaxe")
	assert_false(game.farm_items.has("tool_pickaxe"), "all worn out")
	assert_false(MarketRules.use_tool(game, "tool_pickaxe"), "none left")
	_teardown()


func test_forest_finds_follow_rarity() -> void:  # (polish-02 #31: rarer finds less often)
	_setup()
	var tree: String = _forest_spot("critter")
	var seen: Dictionary = {}
	for k: int in 400:
		game.gathered[tree] = 1_800_000_000 + k * 997
		var f: ForestFindData = MarketRules.forest_find(game, tree)
		seen[f.tier] = int(seen.get(f.tier, 0)) + 1
	assert_true(int(seen.get(RarityTier.Tier.COMMON, 0)) > int(seen.get(RarityTier.Tier.RARE, 0)), "common more than rare")
	assert_true(int(seen.get(RarityTier.Tier.RARE, 0)) > int(seen.get(RarityTier.Tier.LEGENDARY, 0)), "rare more than legendary")
	_teardown()


func test_forest_layout_spots() -> void:  # (every spot holds a find of its group; bigger, with every group)
	var layout := load(ForestBase.LAYOUT) as PlaceLayout
	var groups: Dictionary = {}
	for i: int in layout.pieces.size():
		if layout.pieces[i].kind == PlacePiece.Kind.GATHER:
			groups[MarketRules.forest_group(i)] = int(groups.get(MarketRules.forest_group(i), 0)) + 1
	# (polish-03 #16: trees, bamboo, rocks, herbs, forage, shoots, insect trees, hares; D515: + 4 wild fruit trees, 2
	# berry bushes, 2 flowers, wild bees)
	assert_eq(groups.size(), 17, "every kind of spot")
	for g: Variant in groups:  # (D515: every spot's group has its finds)
		var has: bool = false
		for f: ForestFindData in MarketRules.forest_finds():
			has = has or String(f.group) == String(g)
		assert_true(has, "finds for " + String(g))
	var n: int = 0
	for g: Variant in groups:
		n += int(groups[g])
	assert_true(n >= 50, "many more spots (%d)" % n)
	var tiers: Dictionary = {}
	for f: ForestFindData in MarketRules.forest_finds():
		assert_true(f.item != &"" and (load("res://data/items/%s.tres" % f.item) != null), "a real good: " + String(f.item))
		tiers[f.tier] = true
	assert_eq(tiers.size(), 6, "finds of every rarity, Common to Legendary")



## D511 (the owner: "sometimes a bonus, sometimes nothing, by the skill tree"): about 1 in 5 gives nothing and 1 in 10 a
## double haul with no Gathering skills; the spot grows back either way.
func test_gathering_sometimes_nothing_sometimes_double() -> void:
	_setup()
	game.level = 5
	var rock: String = _forest_spot("rock")
	game.farm_items["tool_pickaxe"] = 400
	var nothing: int = 0
	var bonus: int = 0
	var runs: int = 300
	for k: int in runs:
		clock.time += 3600 + 61
		var r: BackendResult = _ask(&"gather", {"spot": rock})
		assert_true(r.accepted, "gathered (%s)" % r.error)
		nothing += 1 if bool(r.data.nothing) else 0
		bonus += 1 if bool(r.data.bonus) else 0
		assert_true(MarketRules.gather_left(game, rock) > 0, "it grows back either way")
	assert_true(nothing > runs * 0.1 and nothing < runs * 0.32, "about 1 in 5 gives nothing (%d)" % nothing)
	assert_true(bonus > runs * 0.03 and bonus < runs * 0.2, "about 1 in 10 is a double haul (%d)" % bonus)
	_teardown()
