class_name PriorityRules
extends RefCounted
## D757 (the owner: "in a shop the player picks goods to put first, so customers buy them first, at a sale of at least
## 10%: the more off, the faster it sells; a Toolkit button opens a window of all goods to put on sale for the market,
## and to make with priority on the farm for coins: a quantity and how much faster, the faster the dearer; Instant for
## coins and kokorozuke"). The owner chose: 10–90% off, up to 3 goods on sale per kind of shop; a priority making
## order takes an extra place in its workshop (beside the busy ones), made 25/50/75% faster or at once.
##   set_sale {item, pct}                     pct 10..90 (steps of 5) puts it on sale; 0 takes it off
##   priority_make {item, count, speed, instant}   speed 25/50/75; instant pays coins and kokorozuke, made now
##   priority_grow {item, count, speed, instant}   D762 (the owner: "the farm too: crops, the orchard, the animals'
##       goods"): `count` of the plots, trees or animals under way for that good, the soonest first, their time left
##       shortened by speed % (instant: ready now), priced as priority_make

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
	backend.register(&"priority_grow", Callable(self, "_priority_grow"))
	backend.register(&"set_helpers_first", Callable(self, "_set_helpers_first"))
	backend.register(&"clear_reached_first", Callable(self, "_clear_reached_first"))


## D817 (the owner: "priority can be anything, not just what is on its way, so the helpers know and do it first"):
## set_helpers_first {item, on}: a good marked (or not) for the helpers to do before anything else: the crop keeper
## sows it first, the animal keeper feeds its pens first, the factory keeper makes it first, the orchard keeper picks
## its trees first. Any good the farm can grow or make, growing or not.
const HELPERS_FIRST_MOST: int = 12
const FIRST_LIMIT_MOST: int = 999
## D1080 (the owner: "clicking Helpers first: 5 by default; Until 0 takes it off the list"): a new mark's Until.
const FIRST_LIMIT_DEFAULT: int = 5


## D1003: the marked goods still first: those under their limit (or with none), in the order they were marked.
static func active_first(state: GameState) -> Array:
	return state.helpers_first.filter(func(id: Variant) -> bool:
		var limit: int = int(state.helpers_first_limit.get(String(id), 0))
		return limit <= 0 or made_first(state, String(id)) < limit)


## D1042 (the owner: "until 10 means make 10 from when help-first was switched on, not counting the storehouse"): how
## many of a marked good came in since it was marked.
static func made_first(state: GameState, id: String) -> int:
	return int(state.helpers_first_made.get(id, 0))


## D1007 (the owner: "when it reaches its limit, it leaves the helpers' first list"): every marked good at its limit
## unmarked (its limit forgotten). Answers the goods taken off.
func _clear_reached_first(_r: BackendRequest) -> BackendResult:
	var off: Array = []
	for id: Variant in game.helpers_first.duplicate():
		if first_done(game, String(id)):
			off.append({"item": String(id), "limit": int(game.helpers_first_limit.get(String(id), 0))})
			game.helpers_first.erase(id)
			game.helpers_first_limit.erase(String(id))
			game.helpers_first_made.erase(String(id))
	if not off.is_empty():
		game.notify()
	return BackendResult.accept("", {"off": off})


## D1003: a marked good's limit reached (D1042: that many made since it was marked).
static func first_done(state: GameState, id: String) -> bool:
	var limit: int = int(state.helpers_first_limit.get(id, 0))
	return limit > 0 and made_first(state, id) >= limit


func _set_helpers_first(r: BackendRequest) -> BackendResult:
	var item := String(r.payload.get("item", ""))
	if not game.items.has(StringName(item)):
		return BackendResult.refuse("", &"bad_request")
	var on: bool = bool(r.payload.get("on", true))
	if on and not game.helpers_first.has(item):
		if game.helpers_first.size() >= HELPERS_FIRST_MOST:
			return BackendResult.refuse("", &"too_many")
		game.helpers_first.append(item)
		game.helpers_first_made[item] = 0  # (D1042: counted from now)
		if not r.payload.has("limit"):  # (D1080: until 5 made, unless a number was given)
			game.helpers_first_limit[item] = FIRST_LIMIT_DEFAULT
	elif not on:
		game.helpers_first.erase(item)
		game.helpers_first_limit.erase(item)
		game.helpers_first_made.erase(item)
	# D1003 (the owner: "a limit for a priority good would be nice"): {limit}: first until that many are made (D1042)
	# (0: no limit)
	if on and r.payload.has("limit"):
		var limit: int = clampi(int(r.payload.limit), 0, FIRST_LIMIT_MOST)
		if limit <= 0:  # (D1080: Until 0: off the list, its count gone)
			game.helpers_first.erase(item)
			game.helpers_first_limit.erase(item)
			game.helpers_first_made.erase(item)
			game.notify()
			return BackendResult.accept("", {"on": false, "off": true, "limit": 0, "list": game.helpers_first.duplicate()})
		game.helpers_first_limit[item] = limit
		# D1054 (the owner: "made more than required: it should leave the priority list and reset to 0"): a limit set at
		# or under what it has made already is reached now: off the list, its count back to 0
		if limit > 0 and made_first(game, item) >= limit:
			game.helpers_first.erase(item)
			game.helpers_first_limit.erase(item)
			game.helpers_first_made.erase(item)
			game.notify()
			return BackendResult.accept("", {"on": false, "off": true, "limit": limit, "list": game.helpers_first.duplicate()})
	game.notify()
	return BackendResult.accept("", {"on": on, "list": game.helpers_first.duplicate()})


# --- the market: goods on sale ------------------------------------------------------------------------------------------

## A good's sale (% off), 0 when not on sale.
static func sale_pct(state: GameState, item: String) -> int:
	return int(state.on_sale.get(item, 0))


## D999: a good's place among those on sale, the newest sale first (0); -1 when not on sale. (on_sale keeps the order
## the sales were set in; a sale's discount changed keeps its place.)
static func sale_rank(state: GameState, item: String) -> int:
	var keys: Array = state.on_sale.keys()
	var i: int = keys.find(item)
	return -1 if i < 0 else keys.size() - 1 - i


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
	# D1233 (the owner: "a food stall's dishes can be made now, in the Priority window's market sections"): a dish
	# cooked at one of the player's food stalls
	for rc: RecipeData in state.recipes.values():
		if String(rc.output) == item and String(rc.stall) != "" and rc.unlock_level <= state.level \
				and state.lots.values().has(String(rc.stall)):
			return rc
	return null


## How many batches make `count` of it.
static func batches(recipe: RecipeData, count: int) -> int:
	return maxi(1, ceili(float(count) / maxf(1.0, recipe.output_count)))


## How long the batches take at the normal speed (seconds).
static func normal_seconds(state: GameState, recipe: RecipeData, count: int) -> int:
	var ws: String = String(recipe.workshop)
	if ws.is_empty():  # (D1233: a stall's dish: its own cooking time a portion)
		return batches(recipe, count) * maxi(5, recipe.seconds)
	return batches(recipe, count) * MarketRules.craft_seconds_for(state, recipe, MarketRules.factory_step(state, ws))


## D1206 (the owner: "priority can be for anything: it counts the money of buying, rushing… ×1.25, and the night coins
## for instant; remove the faster ones, keep only Instant; make its night coins expensive"): Instant for any good the
## farm can give (crop, fruit, animal good, workshop good; a workshop good takes what the storehouse has): coins = (the
## rush of the whole time + the seeds to buy) × PREMIUM; kokorozuke = the rush's kokorozuke × INSTANT_KOKORO_X, at least
## INSTANT_KOKORO_MIN. (-1, -1): it can't be got on the farm (a fish, a forest find).
const INSTANT_KOKORO_X: float = 3.0
const INSTANT_KOKORO_MIN: int = 5
## D1232 (the owner: "the Make now price is too low: make it ×3"), D1236 ("if the storehouse has the ingredients to
## make it, price ×2; if not, ×3"): the whole price (coins and kokorozuke) times INSTANT_HAVE_X when every ingredient
## is in the storehouse, else (or a good grown, not made) INSTANT_SHORT_X.
const INSTANT_HAVE_X: int = 2
const INSTANT_SHORT_X: int = 3


static func instant_price(state: GameState, item: String, n: int) -> Vector2i:
	var sec: int = 0
	var buy: int = 0
	var x: int = INSTANT_SHORT_X
	var rc: RecipeData = recipe_for(state, item)
	if rc != null:
		sec = normal_seconds(state, rc, n)
		var short: Dictionary = short_of(state, rc, n)
		if short.is_empty():
			x = INSTANT_HAVE_X
		for k: Variant in short:
			var ks: int = source_seconds(state, String(k), int(short[k]))
			if ks < 0:
				return Vector2i(-1, -1)
			sec += ks
			buy += buy_cost(state, String(k), int(short[k]))
	else:
		sec = source_seconds(state, item, n)
		if sec < 0:
			return Vector2i(-1, -1)
		buy = buy_cost(state, item, n)
	var coins: int = int(ceil((sec / 60.0 * MarketRules.RUSH_COINS_PER_MINUTE + buy) * PREMIUM))
	var kokoro: int = maxi(INSTANT_KOKORO_MIN, int(ceil(float(sec) / MarketRules.RUSH_SECONDS_PER_KOKOROZUKE * INSTANT_KOKORO_X)))
	return Vector2i(maxi(1, coins) * x, kokoro * x)


## D1236 (the owner: "Make now's Max must not depend on the ingredients only, also on the coins and the night coins"):
## the most of `item` the player can make now (in steps of `step`, up to MAX_COUNT): what the storehouse lacks is made
## too, so the limit is what the price allows; 0 when not even one.
static func most_affordable(state: GameState, item: String, step: int = 1) -> int:
	var best: int = 0
	var c: int = maxi(1, step)
	while c <= MAX_COUNT:
		var p: Vector2i = instant_price(state, item, c)
		if p.x < 0 or state.coins < p.x or state.kokorozuke < p.y:
			break
		best = c
		c += maxi(1, step)
	return best


## D1206: the coins of what would be bought to get `n` of a good from nothing: a crop's seeds, a workshop good's own
## (three steps down at most).
static func buy_cost(state: GameState, item: String, n: int, depth: int = 0) -> int:
	if n <= 0 or depth > 3:
		return 0
	var it: ItemData = state.items.get(StringName(item)) as ItemData
	if it != null and it.kind == ItemData.Kind.CROP:
		return it.seed_cost * ceili(float(n) / maxf(1.0, it.harvest))
	var rc: RecipeData = recipe_for(state, item)
	if rc == null:
		return 0
	var total: int = 0
	for k: Variant in rc.inputs:
		total += buy_cost(state, String(k), int(rc.inputs[k]) * batches(rc, n), depth + 1)
	return total


## What it costs: [coins, kokorozuke] for `speed` % faster (100: instant, which also takes kokorozuke).
static func price(state: GameState, recipe: RecipeData, count: int, speed: int) -> Vector2i:
	if speed >= 100:
		return instant_price(state, String(recipe.output), count)  # (D1206)
	var whole: int = normal_seconds(state, recipe, count)
	var saved: float = whole * clampi(speed, 0, 100) / 100.0
	# (the least it costs grows with the speed: 5, 10, 15 coins, Instant 20; a short job still costs more the faster)
	var coins: int = maxi(clampi(speed, 0, 100) / 5, int(ceil(saved / 60.0 * MarketRules.RUSH_COINS_PER_MINUTE * PREMIUM)))
	var kokoro: int = maxi(1, int(ceil(float(whole) / MarketRules.RUSH_SECONDS_PER_KOKOROZUKE))) if speed >= 100 else 0
	if speed >= 100:  # (D1039: Instant also rushes what the storehouse is short of, at the same rate)
		var short: int = maxi(0, short_seconds(state, recipe, count))
		if short > 0:
			coins += int(ceil(short / 60.0 * MarketRules.RUSH_COINS_PER_MINUTE * PREMIUM))
			kokoro += int(ceil(float(short) / MarketRules.RUSH_SECONDS_PER_KOKOROZUKE))
	return Vector2i(coins, kokoro)


## What the batches take from the storehouse: id -> n.
static func needs(recipe: RecipeData, count: int) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in recipe.inputs:
		out[String(k)] = int(recipe.inputs[k]) * batches(recipe, count)
	return out


## D1039 (the owner: "this can be instant, counting the rush for the ingredients as well"): what the storehouse is
## short of for `count`: id -> n.
static func short_of(state: GameState, recipe: RecipeData, count: int) -> Dictionary:
	var out: Dictionary = {}
	var need: Dictionary = needs(recipe, count)
	for k: Variant in need:
		var lack: int = int(need[k]) - state.count(StringName(String(k)))
		if lack > 0:
			out[String(k)] = lack
	return out


## D1039: how long `n` of a good take to get from nothing (its crop, tree, animal or workshop, a workshop's own short
## goods too, up to three steps down); -1 when it has no way on the farm to be rushed (a fish, a forest find).
static func source_seconds(state: GameState, item: String, n: int, depth: int = 0) -> int:
	if n <= 0:
		return 0
	if depth > 3:
		return -1
	var it: ItemData = state.items.get(StringName(item)) as ItemData
	if it != null and it.kind == ItemData.Kind.CROP:
		return it.grow_seconds * ceili(float(n) / maxf(1.0, it.harvest))
	for t: TreeData in state.tree_types.values():
		if String(t.fruit) == item:
			return t.regrow_seconds * ceili(float(n) / maxf(1.0, t.fruit_count))
		if String(t.also) == item and t.also_count > 0:
			return t.regrow_seconds * ceili(float(n) / float(t.also_count))
	for id: Variant in MarketRules.ANIMALS:
		if String(MarketRules.ANIMALS[id].product) == item:
			return int(MarketRules.ANIMALS[id].seconds) * n
	var rc: RecipeData = recipe_for(state, item)
	if rc != null:
		var total: int = batches(rc, n) * MarketRules.craft_seconds(rc, 1)
		for k: Variant in rc.inputs:  # (its own goods count as if none were kept: the whole chain, worked out once)
			var deeper: int = source_seconds(state, String(k), int(rc.inputs[k]) * batches(rc, n), depth + 1)
			if deeper < 0:
				return -1
			total += deeper
		return total
	return -1


## D1039: the time to rush for what is short (-1: something short can't be rushed).
static func short_seconds(state: GameState, recipe: RecipeData, count: int) -> int:
	var total: int = 0
	var short: Dictionary = short_of(state, recipe, count)
	for k: Variant in short:
		var sec: int = source_seconds(state, String(k), int(short[k]))
		if sec < 0:
			return -1
		total += sec
	return total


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
	var short: Dictionary = short_of(game, recipe, count)
	if not short.is_empty() and (not instant or short_seconds(game, recipe, count) < 0):  # (D1039: Instant rushes them)
		return BackendResult.refuse("", &"missing_ingredients")
	var cost: Vector2i = price(game, recipe, count, speed)
	if game.coins < cost.x:
		return BackendResult.refuse("", &"not_enough_coins")
	if game.kokorozuke < cost.y:
		return BackendResult.refuse("", &"not_enough_fox")
	var made: int = batches(recipe, count) * recipe.output_count
	for k: Variant in need:  # (D1039: what is short was rushed: only what the storehouse has is taken)
		game.add_item(StringName(String(k)), -(int(need[k]) - int(short.get(String(k), 0))))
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


# --- the farm: priority growing (D762) ----------------------------------------------------------------------------------

## What gives `item` on the farm: "crop", "fruit", "animal" or "" (made in a workshop, or nowhere).
static func grow_kind(state: GameState, item: String) -> String:
	var it: ItemData = state.items.get(StringName(item)) as ItemData
	if it != null and it.kind == ItemData.Kind.CROP:
		return "crop"
	for t: TreeData in state.tree_types.values():
		if String(t.fruit) == item:
			return "fruit"
	for id: Variant in MarketRules.ANIMALS:
		if String(MarketRules.ANIMALS[id].product) == item:
			return "animal"
	return ""


## The timers under way for `item`: [[rush kind, key, seconds left]], the soonest first.
static func grow_keys(state: GameState, item: String) -> Array:
	var out: Array = []
	for key: Variant in state.fields:
		if String((state.fields[key] as Dictionary).get("crop", "")) == item:
			var left: int = MarketRules.rush_left(state, "field", String(key))
			if left > 0:
				out.append(["field", String(key), left])
	for key: Variant in state.orchard:
		var t: TreeData = state.tree_types.get(StringName(String((state.orchard[key] as Dictionary).get("tree", "")))) as TreeData
		if t != null and String(t.fruit) == item:
			var left: int = MarketRules.rush_left(state, "tree", String(key))
			if left > 0:
				out.append(["tree", String(key), left])
	for id: Variant in MarketRules.ANIMALS:
		if String(MarketRules.ANIMALS[id].product) != item or not state.farm_built.has(String(id)):
			continue
		var list: Array = MarketRules.pen(state, String(id))
		for i: int in list.size():
			var left: int = MarketRules.rush_left(state, "animal", "%s:%d" % [id, i])
			if left > 0:
				out.append(["animal", "%s:%d" % [id, i], left])
	out.sort_custom(func(a: Array, b: Array) -> bool: return int(a[2]) < int(b[2]))
	return out


## What speeding `count` of them by `speed` % costs: [coins, kokorozuke] (speed 100: instant).
static func grow_price(state: GameState, item: String, count: int, speed: int) -> Vector2i:
	if speed >= 100:
		return instant_price(state, item, count)  # (D1206: `count` goods now, growing or not)
	var keys: Array = grow_keys(state, item).slice(0, maxi(0, count))
	var whole: int = 0
	for k: Array in keys:
		whole += int(k[2])
	var saved: float = whole * clampi(speed, 0, 100) / 100.0
	var coins: int = maxi(clampi(speed, 0, 100) / 5, int(ceil(saved / 60.0 * MarketRules.RUSH_COINS_PER_MINUTE * PREMIUM)))
	var kokoro: int = maxi(1, int(ceil(float(whole) / MarketRules.RUSH_SECONDS_PER_KOKOROZUKE))) if speed >= 100 else 0
	return Vector2i(coins, kokoro)


func _priority_grow(r: BackendRequest) -> BackendResult:
	var item := String(r.payload.get("item", ""))
	var instant: bool = bool(r.payload.get("instant", false))
	var speed: int = 100 if instant else int(r.payload.get("speed", 25))
	if not instant and not SPEEDS.has(speed):
		return BackendResult.refuse("", &"bad_request")
	var keys: Array = grow_keys(game, item)
	if instant:  # (D1206: `count` of the good now, whether it grows or not: its whole time's rush and its seeds)
		var n: int = clampi(int(r.payload.get("count", 1)), 1, MAX_COUNT)
		var c2: Vector2i = instant_price(game, item, n)
		if c2.x < 0:
			return BackendResult.refuse("", &"bad_request")
		if game.coins < c2.x:
			return BackendResult.refuse("", &"not_enough_coins")
		if game.kokorozuke < c2.y:
			return BackendResult.refuse("", &"not_enough_fox")
		game.coins -= c2.x
		game.kokorozuke -= c2.y
		game.spend("rush", c2.x, c2.y)
		game.add_item(StringName(item), n)
		game.record(&"rush")
		game.record(StringName("grow_" + item), n)
		game.notify()
		return BackendResult.accept("", {"item": item, "count": n, "coins": c2.x, "kokorozuke": c2.y, "instant": true})
	var count: int = clampi(int(r.payload.get("count", 1)), 1, maxi(1, keys.size()))
	if keys.is_empty():
		return BackendResult.refuse("", &"nothing_growing")
	var cost: Vector2i = grow_price(game, item, count, speed)
	if game.coins < cost.x:
		return BackendResult.refuse("", &"not_enough_coins")
	if game.fox < cost.y:
		return BackendResult.refuse("", &"not_enough_fox")
	game.coins -= cost.x
	game.fox -= cost.y
	game.spend("rush", cost.x)
	for k: Array in keys.slice(0, count):
		var left: int = int(k[2])
		var saved: int = left + 1 if instant else int(round(left * speed / 100.0))
		match String(k[0]):
			"field":
				game.fields[k[1]]["planted_at"] = int(game.fields[k[1]].planted_at) - saved
			"tree":
				var o: Dictionary = game.orchard[k[1]]
				if int(o.get("picked_at", 0)) > 0:
					o["picked_at"] = int(o.picked_at) - saved
				else:
					o["planted_at"] = int(o.planted_at) - saved
			"animal":
				var list: Array = MarketRules.pen(game, String(k[1]).get_slice(":", 0))
				var i: int = int(String(k[1]).get_slice(":", 1))
				list[i] = int(list[i]) - saved
	game.record(&"rush")
	game.notify()
	return BackendResult.accept("", {"item": item, "count": count, "coins": cost.x, "kokorozuke": cost.y, "instant": instant})
