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
	assert_eq(_ask(&"plant", {"field": "farm:1", "crop": "daikon", "paddy": false}).error, &"no_seeds", "no seed, no planting")
	var cost: int = (game.items[&"daikon"] as ItemData).seed_cost * 5
	assert_true(_ask(&"buy_seeds", {"crop": "daikon", "count": 5}).accepted and game.coins == 500 - cost, "five packets bought")
	assert_eq(int(game.today.spending.seeds), cost, "on the day's record")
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
	game.coins = 1000
	game.level = 3
	var up: BackendResult = _ask(&"upgrade_factory", {"workshop": "sweets_kitchen"})
	assert_true(up.accepted and int(up.data.step) == 2, "the first upgrade")
	assert_true(_ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "mochi"}).accepted, "a sixth place")
	var job: Dictionary = game.crafting["sweets_kitchen"]
	var second: Dictionary = MarketRules.queued(game, "sweets_kitchen")[0]
	assert_eq(int(second.start), int(job.start) + int(job.seconds), "the next starts when the one before ends")
	clock.time += int(job.seconds) + int(second.seconds) + 1
	var r: BackendResult = _ask(&"collect", {"workshop": "sweets_kitchen"})
	assert_true(r.accepted and int(r.data.count) == 2 and game.count(&"mochi") == 2, "both finished jobs collected at once")
	assert_eq(MarketRules.queued(game, "sweets_kitchen").size(), 3, "four still to do: one working, three waiting")
	assert_true(game.crafting.has("sweets_kitchen"), "still working on it")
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
	game.coins = 100000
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


func test_reorder_the_queue() -> void:  # (the owner, 11 Dec: "the player can adjust the order of making goods")
	_setup()
	game.add_item(&"rice", 60)
	game.add_item(&"azuki", 20)
	game.level = 20
	var recipes: Array = ["mochi", "mochi", "mochi"]
	for id: String in recipes:
		_ask(&"craft", {"workshop": "sweets_kitchen", "recipe": id})
	var q: Array = MarketRules.queued(game, "sweets_kitchen")
	q[1]["recipe"] = "dango"  # (tell the two waiting jobs apart)
	var start_a: int = int(q[0].start)
	assert_true(_ask(&"reorder_queue", {"workshop": "sweets_kitchen", "from": 1, "to": 0}).accepted, "moved earlier")
	q = MarketRules.queued(game, "sweets_kitchen")
	assert_eq(String(q[0].recipe), "dango", "now first in line")
	assert_eq(int(q[0].start), start_a, "it starts when the working job ends")
	assert_eq(int(q[1].start), int(q[0].start) + int(q[0].seconds), "the other right after it")
	assert_eq(_ask(&"reorder_queue", {"workshop": "sweets_kitchen", "from": 0, "to": 5}).error, &"bad_request", "only within the queue")
	clock.time = int(q[0].start) + 1  # (the first waiting one has started)
	assert_eq(_ask(&"reorder_queue", {"workshop": "sweets_kitchen", "from": 1, "to": 0}).error, &"not_ready", "a started job stays")
	_teardown()


func test_rush_finishes_a_timer_now() -> void:  # (polish-01 item 18)
	_setup()
	game.seeds = {"daikon": 1}
	_ask(&"plant", {"field": "farm:1", "crop": "daikon", "paddy": false})
	var price: Vector2i = MarketRules.rush_price(game, "field", "farm:1")
	assert_true(price.x > 0 and price.y > 0, "a price in coins and in kokorozuke")
	clock.time += 30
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
	assert_true(int(next.start) <= game.now(), "the next one starts at once")
	_teardown()


func test_queue_places_take_drops() -> void:  # (polish-01 item 36: drag a waiting job onto another waiting place)
	var a := QueueSlot.new()
	a.queue_index = 0
	var b := QueueSlot.new()
	b.queue_index = 2
	var working := QueueSlot.new()  # (the job being made: queue_index -1)
	var got: Array = []
	b.moved.connect(func(from: int, to: int) -> void: got.append([from, to]))
	assert_true(b._can_drop_data(Vector2.ZERO, {"queue_slot": 0}), "a waiting place takes another waiting job")
	assert_false(working._can_drop_data(Vector2.ZERO, {"queue_slot": 0}), "the job being made takes no drop")
	assert_false(b._can_drop_data(Vector2.ZERO, {"queue_slot": 2}), "not onto itself")
	b._drop_data(Vector2.ZERO, {"queue_slot": 0})
	assert_eq(got, [[0, 2]], "moved from 0 to 2")
	for n: Node in [a, b, working]:
		n.free()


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


func test_forest_finds_and_the_net() -> void:  # (polish-01 items 26–28)
	_setup()
	assert_eq(_ask(&"gather", {"spot": "gather:forest:3", "material": "kabutomushi"}).error, &"needs_net", "beetles need the net")
	assert_eq(_ask(&"gather", {"spot": "gather:3", "material": "yomogi"}).error, &"bad_request", "herbs only in the forest")
	var herbs: BackendResult = _ask(&"gather", {"spot": "gather:forest:4", "material": "yomogi"})
	assert_true(herbs.accepted and int(herbs.data.count) == 2, "a bunch of herbs")
	assert_eq(_ask(&"gather", {"spot": "gather:forest:4", "material": "yomogi"}).error, &"not_ready", "it grows back first")
	game.coins = 1000
	assert_true(_ask(&"buy_farm_item", {"item": "net", "count": 1, "confirmed": true}).accepted, "the net bought")
	assert_eq(_ask(&"buy_farm_item", {"item": "net", "count": 1, "confirmed": true}).error, &"already_owned", "a tool once")
	var beetle: BackendResult = _ask(&"gather", {"spot": "gather:forest:5", "material": "kabutomushi"})
	assert_true(beetle.accepted and int(beetle.data.count) == 1, "a beetle with the net")
	assert_eq(int(game.farm_items.net), 1, "the net is kept")
	var axes: int = game.count(&"axe")
	assert_true(_ask(&"buy_tool", {"item": "axe", "confirmed": true}).accepted and game.count(&"axe") == axes + 1, "an axe from the tool shop")
	assert_eq(_ask(&"buy_tool", {"item": "wood", "confirmed": true}).error, &"bad_request", "only its tools")
	_teardown()


func test_forest_layout_spots() -> void:  # (every spot gives something the rules accept)
	var layout := load(ForestBase.LAYOUT) as PlaceLayout
	var kinds: Dictionary = {}
	for piece: PlacePiece in layout.pieces:
		if piece.kind == PlacePiece.Kind.GATHER:
			var m: String = GamePlay.gather_material(piece)
			assert_true(MarketRules.GATHER_MATERIALS.has(m) or MarketRules.FOREST_FINDS.has(m), "a known find: " + m)
			kinds[m] = true
	assert_eq(kinds.size(), 6, "wood, stone, bamboo, herbs, mushrooms and beetles")
