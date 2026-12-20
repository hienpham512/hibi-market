extends "res://tests/test_case.gd"
## The owner (11 Dec: "build an economy check test"): the numbers hold together, checked over all the game's data, so a
## new crop, recipe or price can't quietly break the economy.
##   - every recipe's goods exist, and making something never loses money: a finished good sells for at least 20%
##     more than its ingredients; an ingredient for something else at least covers its own (animal feed is exempt:
##     it is fed, not sold);
##   - every crop pays: a harvest is worth at least twice its seed;
##   - everything a recipe needs can be got somewhere (grown, made, from animals, fished, gathered, picked, bought);
##   - upgrades cost more each step and ask for a higher level; price settings go low < suggested < high;
##   - a new game can afford to sow every open plot; a rare crop sells for more than any common crop as quick to grow.

const FINISHED_MARGIN: float = 1.2
const INGREDIENT_MARGIN: float = 1.0
const CROP_MARGIN: float = 2.0

var game: GameState


func _setup() -> void:
	game = GameState.new()
	game.saving = false
	game.load_data()


func _cost(recipe: RecipeData) -> int:
	var c: int = 0
	for id: Variant in recipe.inputs:
		var it: ItemData = game.items.get(StringName(String(id))) as ItemData
		c += (it.price if it != null else 0) * int(recipe.inputs[id])
	return c


func _ingredients() -> Dictionary:
	var used: Dictionary = {}
	for r: RecipeData in game.recipes.values():
		for id: Variant in r.inputs:
			used[String(id)] = true
	return used


func _feeds() -> Dictionary:
	var out: Dictionary = {}
	for a: Variant in MarketRules.ANIMALS.values():
		out[String((a as Dictionary).feed)] = true
	return out


func test_recipes_add_value() -> void:
	_setup()
	var used: Dictionary = _ingredients()
	var feeds: Dictionary = _feeds()
	var bad: PackedStringArray = []
	for r: RecipeData in game.recipes.values():
		var out: ItemData = game.items.get(r.output) as ItemData
		var kept: bool = String(r.output).begins_with("decor:") or game.farm_item_types.has(r.output)  # (polish-03 #21)
		assert_true(out != null or kept, "%s makes an item, a tool or a decoration that exists (%s)" % [r.id, r.output])
		if kept:
			assert_true(game.farm_item_types.has(r.output) or ResourceLoader.exists(String(r.output).trim_prefix("decor:")),
				"%s: the craft table's tool or decoration is real" % r.id)
		for id: Variant in r.inputs:
			assert_true(game.items.has(StringName(String(id))), "%s needs %s, which exists" % [r.id, id])
		if out == null or feeds.has(String(out.id)):
			continue
		var worth: int = out.price * r.output_count
		var margin: float = INGREDIENT_MARGIN if used.has(String(out.id)) else FINISHED_MARGIN
		if float(worth) < float(_cost(r)) * margin:
			bad.append("%s (%d for %d of ingredients)" % [r.id, worth, _cost(r)])
	assert_true(bad.is_empty(), "making never loses money: " + ", ".join(bad))


func test_crops_pay() -> void:
	_setup()
	for it: ItemData in game.items.values():
		if it.kind != ItemData.Kind.CROP:
			continue
		assert_true((it.seed_cost >= 1 or it.rare) and it.grow_seconds > 0 and it.harvest >= 1,
			"%s has a seed price (rare seeds are only given), a time and a harvest" % it.id)
		assert_true(float(it.price * it.harvest) >= float(it.seed_cost) * CROP_MARGIN,
			"%s: a harvest (%d) is worth at least twice its seed (%d)" % [it.id, it.price * it.harvest, it.seed_cost])


func test_every_ingredient_can_be_got() -> void:
	_setup()
	var sources: Dictionary = {}
	for it: ItemData in game.items.values():
		if it.kind == ItemData.Kind.CROP or not String(it.water).is_empty():
			sources[String(it.id)] = true
	for r: RecipeData in game.recipes.values():
		sources[String(r.output)] = true
	for a: Variant in MarketRules.ANIMALS.values():
		sources[String((a as Dictionary).product)] = true
	for m: String in MarketRules.GATHER_MATERIALS:
		sources[m] = true
	for t: Variant in game.tree_types.values():
		sources[String((t as TreeData).fruit)] = true
	for f: ForestFindData in MarketRules.forest_finds():  # (polish-03 #16: what the forest gives)
		sources[String(f.item)] = true
	for water: Variant in TownServices.CATCH:  # (the fishermen's catch, the sea's)
		for f: Variant in TownServices.CATCH[water]:
			sources[String(f)] = true
	for partner: TradePartnerData in SeaTrade.partners():  # (D1320: the sea partners' imports, bought at the port)
		for g: String in partner.sells:
			sources[g] = true
	for place: IslandPlaceData in IslandRules.places():  # (D1320: what the island's restored places yield)
		if not place.yield_item.is_empty():
			sources[place.yield_item] = true
	var missing: PackedStringArray = []
	for id: String in _ingredients():
		if not sources.has(id):
			missing.append(id)
	assert_true(missing.is_empty(), "every ingredient has a source: missing " + ", ".join(missing))


## D1050 (the owner: "for the upgrades' needs, never anything made at a shop: Tetsu's night fishing asked for paper
## lanterns, which can't be stored"): a good made only at a shop as it is bought (a stall recipe, no workshop one) is
## never asked for by a recipe, Tetsu's night fishing or an island place's restoration.
func test_nothing_asks_for_a_shop_made_good() -> void:
	_setup()
	var shop_only: Dictionary = {}
	var workshop_made: Dictionary = {}
	for r: RecipeData in game.recipes.values():
		if r.stall != &"":
			shop_only[String(r.output)] = true
		if r.workshop != &"":
			workshop_made[String(r.output)] = true
	for id: Variant in workshop_made:
		shop_only.erase(id)
	var bad: PackedStringArray = []
	for r: RecipeData in game.recipes.values():
		for id: Variant in r.inputs:
			if shop_only.has(String(id)):
				bad.append("recipe %s: %s" % [r.id, id])
	for id: Variant in TownServices.TETSU_NIGHT_ITEMS:
		if shop_only.has(String(id)):
			bad.append("Tetsu's night fishing: %s" % id)
	for f: String in DirAccess.get_files_at("res://data/island/places"):
		var place := load("res://data/island/places/" + f.trim_suffix(".remap")) as IslandPlaceData
		if place == null:
			continue
		for id: Variant in place.items:
			if shop_only.has(String(id)):
				bad.append("island %s: %s" % [f, id])
	assert_true(bad.is_empty(), "nothing asks for a shop-made good: " + ", ".join(bad))


func test_upgrades_climb() -> void:
	var last: int = 0
	for lv: int in range(1, 8):
		var c: int = int(GameState.upgrade_cost(lv).coins)
		assert_true(c > last, "a place's upgrade %d costs more than the one before (%d > %d)" % [lv, c, last])
		last = c
	for i: int in range(1, MarketRules.FACTORY_STEPS.size()):
		var a: Array = MarketRules.FACTORY_STEPS[i - 1]
		var b: Array = MarketRules.FACTORY_STEPS[i]
		assert_true(int(b[0]) > int(a[0]) and int(b[2]) > int(a[2]) and int(b[3]) > int(a[3]),
			"factory step %d: more places, dearer, a higher level" % (i + 1))
	for i: int in range(1, MarketRules.LAND_BLOCKS.size()):
		assert_true(int(MarketRules.LAND_BLOCKS[i][0]) > int(MarketRules.LAND_BLOCKS[i - 1][0]), "each land block costs more")
	assert_true(MarketRules.PRICE_FACTOR[0] < 1.0 and is_equal_approx(MarketRules.PRICE_FACTOR[1], 1.0) and MarketRules.PRICE_FACTOR[2] > 1.0,
		"price settings: low < suggested < high")


func test_a_new_game_can_sow_its_plots() -> void:
	_setup()
	var cheapest: int = 1 << 30
	for it: ItemData in game.items.values():
		if it.kind == ItemData.Kind.CROP and it.unlock_level <= 1 and not it.paddy:
			cheapest = mini(cheapest, it.seed_cost)
	var plots: int = MarketRules.open_plots(game)
	assert_true(game.coins >= cheapest * plots, "the starting coins (%d) sow every open plot (%d x %d)" % [game.coins, plots, cheapest])


func test_rare_crops_are_worth_more() -> void:  # (more than any common crop that grows as fast or faster)
	_setup()
	for rare: ItemData in game.items.values():
		if rare.kind != ItemData.Kind.CROP or not rare.rare:
			continue
		for it: ItemData in game.items.values():
			if it.kind == ItemData.Kind.CROP and not it.rare and it.grow_seconds <= rare.grow_seconds:
				assert_true(rare.price > it.price, "rare %s (%d) is worth more than %s (%d)" % [rare.id, rare.price, it.id, it.price])
