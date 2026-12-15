class_name PriorityRules
extends RefCounted
## D757 (the owner: "in a shop the player picks goods to put first, so customers buy them first, at a sale of at least
## 10%: the more off, the faster it sells; a Toolkit button opens a window of all goods to put on sale for the market,
## and to make with priority on the farm for coins: a quantity and how much faster, the faster the dearer; Instant for
## coins and kokorozuke"). The owner chose: 10–90% off, up to 3 goods on sale per kind of shop; a priority making
## order takes an extra place in its workshop (beside the busy ones), made 25/50/75% faster or at once.
##   set_sale {item, pct}                     pct 10..90 (steps of 5) puts it on sale; 0 takes it off
##   priority_make {item, count, speed, instant}   speed 25/50/75; instant pays coins and kokorozuke, made now

const SALE_MIN: int = 10
const SALE_MAX: int = 90
const SALE_STEP: int = 5
const SALE_PER_SHOP: int = 3
## A shop with a good on sale draws more people: ×(1 + pct/100 × SALE_DRAW) (90% off: ×2.8).
const SALE_DRAW: float = 2.0
const SPEEDS: Array[int] = [25, 50, 75]
## Priority making costs a quarter more than a Rush for the same time saved.
const PREMIUM: float = 1.25
const MAX_COUNT: int = 99

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	backend.register(&"set_sale", Callable(self, "_set_sale"))
	backend.register(&"priority_make", Callable(self, "_priority_make"))


# --- the market: goods on sale ------------------------------------------------------------------------------------------

## A good's sale (% off), 0 when not on sale.
static func sale_pct(state: GameState, item: String) -> int:
	return int(state.on_sale.get(item, 0))


## The goods on sale of the same kind of shop as `item` (its store family), besides it.
static func shop_sales(state: GameState, family: String, besides: String = "") -> Array:
	var out: Array = []
	for k: Variant in state.on_sale:
		var it: ItemData = state.items.get(StringName(String(k))) as ItemData
		if it != null and String(it.store) == family and String(k) != besides:
			out.append(String(k))
	return out


## Whether a good can go on sale: sold in a shop, not a building material.
static func can_sell(state: GameState, item: ItemData) -> bool:
	return item != null and String(item.store) != "" and not MarketRules.is_building_material(state, String(item.id))


func _set_sale(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("item", ""))
	var item: ItemData = game.items.get(StringName(id)) as ItemData
	var pct: int = int(r.payload.get("pct", 0))
	if not can_sell(game, item):
		return BackendResult.refuse("", &"bad_request")
	if pct <= 0:
		game.on_sale.erase(id)
		game.notify()
		return BackendResult.accept("", {"item": id, "pct": 0})
	pct = clampi(int(round(float(pct) / SALE_STEP)) * SALE_STEP, SALE_MIN, SALE_MAX)
	if not game.on_sale.has(id) and shop_sales(game, String(item.store), id).size() >= SALE_PER_SHOP:
		return BackendResult.refuse("", &"sale_full")
	game.on_sale[id] = pct
	game.notify()
	return BackendResult.accept("", {"item": id, "pct": pct})


## What a sale pays after its discount.
static func after_sale(state: GameState, item: String, paid: int) -> int:
	var pct: int = sale_pct(state, item)
	return paid if pct <= 0 else maxi(1, int(round(paid * (100 - pct) / 100.0)))


## The picks a customer chooses from, the goods on sale first (the most off first), the rest as they were.
static func sale_first(state: GameState, picks: Array) -> Array:
	var sale: Array = picks.filter(func(k: Variant) -> bool: return sale_pct(state, String(k)) > 0)
	if sale.is_empty():
		return picks
	sale.sort_custom(func(a: Variant, b: Variant) -> bool: return sale_pct(state, String(a)) > sale_pct(state, String(b)))
	return sale + picks.filter(func(k: Variant) -> bool: return sale_pct(state, String(k)) <= 0)


## How much more a shop draws for what it has on sale (1.0: nothing on sale on its shelf; a food stall: the dishes
## its shelf can make).
static func draw(state: GameState, store: String) -> float:
	var most: int = 0
	for k: Variant in state.stock.get(store, {}):
		most = maxi(most, sale_pct(state, String(k)))
	for d: RecipeData in StallKitchen.servable(state, store):
		most = maxi(most, sale_pct(state, String(d.output)))
	return 1.0 + most / 100.0 * SALE_DRAW


# --- the farm: priority making ------------------------------------------------------------------------------------------

## The farm recipe that makes `item` (null: not made in a farm workshop).
static func recipe_for(state: GameState, item: String) -> RecipeData:
	for rc: RecipeData in state.recipes.values():
		if String(rc.output) == item and String(rc.workshop) != "" and rc.unlock_level <= state.level:
			return rc
	return null


## How many batches make `count` of it.
static func batches(recipe: RecipeData, count: int) -> int:
	return maxi(1, ceili(float(count) / maxf(1.0, recipe.output_count)))


## How long the batches take at the normal speed (seconds).
static func normal_seconds(state: GameState, recipe: RecipeData, count: int) -> int:
	var ws: String = String(recipe.workshop)
	return batches(recipe, count) * MarketRules.craft_seconds_for(state, recipe, MarketRules.factory_step(state, ws))


## What it costs: [coins, kokorozuke] for `speed` % faster (100: instant, which also takes kokorozuke).
static func price(state: GameState, recipe: RecipeData, count: int, speed: int) -> Vector2i:
	var whole: int = normal_seconds(state, recipe, count)
	var saved: float = whole * clampi(speed, 0, 100) / 100.0
	# (the least it costs grows with the speed: 5, 10, 15 coins, Instant 20; a short job still costs more the faster)
	var coins: int = maxi(clampi(speed, 0, 100) / 5, int(ceil(saved / 60.0 * MarketRules.RUSH_COINS_PER_MINUTE * PREMIUM)))
	var kokoro: int = maxi(1, int(ceil(float(whole) / MarketRules.RUSH_SECONDS_PER_KOKOROZUKE))) if speed >= 100 else 0
	return Vector2i(coins, kokoro)


## What the batches take from the storehouse: id -> n.
static func needs(recipe: RecipeData, count: int) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in recipe.inputs:
		out[String(k)] = int(recipe.inputs[k]) * batches(recipe, count)
	return out


## Whether a workshop has a priority order under way.
static func busy(state: GameState, ws: String) -> bool:
	return MarketRules._jobs(state, ws).any(func(j: Variant) -> bool: return bool((j as Dictionary).get("priority", false)))


func _priority_make(r: BackendRequest) -> BackendResult:
	var item := String(r.payload.get("item", ""))
	var count: int = clampi(int(r.payload.get("count", 1)), 1, MAX_COUNT)
	var instant: bool = bool(r.payload.get("instant", false))
	var speed: int = 100 if instant else int(r.payload.get("speed", 25))
	if not instant and not SPEEDS.has(speed):
		return BackendResult.refuse("", &"bad_request")
	var recipe: RecipeData = recipe_for(game, item)
	if recipe == null:
		return BackendResult.refuse("", &"bad_request")
	var ws: String = String(recipe.workshop)
	if MarketRules.FARM_BUILD.has(ws) and not game.farm_built.has(ws):
		return BackendResult.refuse("", &"not_built")
	if not instant and busy(game, ws):
		return BackendResult.refuse("", &"priority_busy")
	var need: Dictionary = needs(recipe, count)
	for k: Variant in need:
		if game.count(StringName(String(k))) < int(need[k]):
			return BackendResult.refuse("", &"missing_ingredients")
	var cost: Vector2i = price(game, recipe, count, speed)
	if game.coins < cost.x:
		return BackendResult.refuse("", &"not_enough_coins")
	if game.kokorozuke < cost.y:
		return BackendResult.refuse("", &"not_enough_fox")
	var made: int = batches(recipe, count) * recipe.output_count
	for k: Variant in need:
		game.add_item(StringName(String(k)), -int(need[k]))
	game.coins -= cost.x
	game.kokorozuke -= cost.y
	game.spend("rush", cost.x)
	if instant:
		_give(recipe, made)
		game.notify()
		return BackendResult.accept("", {"item": item, "count": made, "instant": true, "coins": cost.x, "kokorozuke": cost.y})
	var seconds: int = maxi(5, int(round(normal_seconds(game, recipe, count) * (100 - speed) / 100.0)))
	if game.quick():
		seconds = 8
	var job: Dictionary = {"recipe": String(recipe.id), "start": game.now(), "seconds": seconds,
		"batches": batches(recipe, count), "priority": true}
	var all: Array = MarketRules._jobs(game, ws) + [job]
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.start) + int(a.seconds) < int(b.start) + int(b.seconds))
	game.crafting[ws] = all[0]
	game.queues[ws] = all.slice(1)
	game.notify()
	return BackendResult.accept("", {"item": item, "count": made, "seconds": seconds, "workshop": ws, "coins": cost.x})


func _give(recipe: RecipeData, n: int) -> void:
	if String(recipe.output).begins_with("decor:"):
		var model: String = String(recipe.output).trim_prefix("decor:")
		game.decor_owned[model] = int(game.decor_owned.get(model, 0)) + n
	elif game.farm_item_types.has(recipe.output):
		game.farm_items[String(recipe.output)] = int(game.farm_items.get(String(recipe.output), 0)) + n
	else:
		game.add_item(recipe.output, n)
	game.record(&"collect")
	game.record(StringName("make_" + String(recipe.output)), n)
