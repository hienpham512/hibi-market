class_name OrderRules
extends RefCounted
## Customers' orders (game-flow.md v3 section 3): what a customer may ask for and what it pays. A customer walking up
## with an order offers it (GameState.offers); the player takes it (GameState.taken, its patience ring running on UTC
## timestamps, rule 5) or says "not today"; a taken order is delivered from the storehouse or runs out. The grants
## and penalties are requests in MarketRules (take_order, decline_order, deliver_order, expire_orders). Balance per
## tier lives in data/rarity (RarityTier.order_*), never here.

## Order slots at the start (upgrades to 8 come later).
const SLOTS: int = 3
## An order pays about 50% more than selling its goods, plus a small bonus (Hibi Town's balance).
const PAY_FACTOR: float = 1.5
const PAY_BONUS: int = 10
## Delivered with more than this share of its time left: a speed tip of TIP_SHARE of the coins.
const TIP_WHEN_LEFT: float = 0.5
const TIP_SHARE: float = 0.15
## A run-out order: that customer comes less for three game days (24 real minutes each); a rare one lowers rare
## visits for a game day.
const AWAY_SECONDS: int = 3 * 1440
const RARE_DIP_SECONDS: int = 1440
const AWAY_FACTOR: float = 0.3
const RARE_DIP_FACTOR: float = 0.5
## How a customer's coming is weighed while away.
## The chance that a customer walking in carries an order (when a slot could take it).
const OFFER_CHANCE: float = 0.45
## A good worth this much in coins is asked for in about one (cheaper goods in bigger numbers).
const VALUE_PER_ORDER_LINE: float = 30.0
## Relaxed mode (a device setting): every time limit doubled.
const SECTION: String = "gameplay"
const KEY: String = "relaxed_orders"
static var settings_path: String = DeviceSettings.DEFAULT_PATH
static var _relaxed: int = -1


static func relaxed() -> bool:
	if _relaxed < 0:
		_relaxed = 1 if bool(DeviceSettings.get_value(settings_path, SECTION, KEY, false)) else 0
	return _relaxed == 1


static func set_relaxed(on: bool) -> void:
	_relaxed = 1 if on else 0
	DeviceSettings.set_value(settings_path, SECTION, KEY, on)


## The goods families of the stalls and stores built in the market (what customers may come for).
static func families_built(game: GameState) -> Array[String]:
	var out: Array[String] = []
	for slot_id: Variant in game.lots:
		var t: TownBuildingData = game.lot_type(StringName(slot_id))
		if t != null and t.kind == TownBuildingData.Kind.SHOP and not out.has(String(t.sells)):
			out.append(String(t.sells))
	return out


## Is the good one the player can make at their level (a crop unlocked, or a recipe for it unlocked)?
static func can_make(game: GameState, item: ItemData) -> bool:
	if item.kind == ItemData.Kind.MATERIAL:
		return false
	if item.kind == ItemData.Kind.FISH:  # (D242: the fish pond raises it, once built and its water open)
		return game.farm_built.has("fish_pond") and MarketRules.pond_can_raise(game, String(item.id))
	if item.kind == ItemData.Kind.CROP:
		return item.unlock_level <= game.level
	if item.kind == ItemData.Kind.FRUIT:  # (only once a tree of it grows in the orchard)
		for o: Variant in game.orchard.values():
			var t: TreeData = game.tree_types.get(StringName((o as Dictionary).tree)) as TreeData
			if t != null and t.fruit == item.id:
				return true
		return false
	for recipe: RecipeData in game.recipes.values():
		if recipe.output == item.id and recipe.unlock_level <= game.level and _fish_in_reach(game, recipe) \
				and (recipe.stall == &"" or _stall_built(game, recipe.stall)):
			return true
	return false


## Is the good cooked at a stall (D253)?
static func _stall_dish(game: GameState, item: ItemData) -> bool:
	for r: RecipeData in game.recipes.values():
		if r.output == item.id and r.stall != &"":
			return true
	return false


## D253: a stall dish can be asked for once a stall that cooks it stands in the town.
static func _stall_built(game: GameState, town_type: StringName) -> bool:
	for slot_id: Variant in game.lots:
		if String(game.lots[slot_id]) == String(town_type):
			return true
	return false


## D242: a recipe's fish can be raised by the pond (onigiri waits for nori, from the sea).
static func _fish_in_reach(game: GameState, recipe: RecipeData) -> bool:
	for id: Variant in recipe.inputs:
		var input: ItemData = game.items.get(StringName(String(id))) as ItemData
		if input != null and input.kind == ItemData.Kind.FISH and not can_make(game, input):
			return false
	return true


## The goods an order may ask for now: made at this level and sold by a stall that is built.
static func goods_pool(game: GameState) -> Array[ItemData]:
	var families: Array[String] = families_built(game)
	var out: Array[ItemData] = []
	for item: ItemData in game.items.values():
		if families.has(String(item.store)) and can_make(game, item):
			out.append(item)
	out.sort_custom(func(a: ItemData, b: ItemData) -> bool: return String(a.id) < String(b.id))
	return out


## How many of a good one order line asks for: cheap crops in bigger numbers.
static func amount_for(item: ItemData, rng: RandomNumberGenerator) -> int:
	var base: int = clampi(roundi(VALUE_PER_ORDER_LINE / maxf(1.0, float(item.price))), 1, 6)
	return clampi(base + rng.randi_range(-1, 1), 1, 8)


## An order a customer of this profile would offer now ({} when nothing can be asked for). Rarer customers ask for
## more goods (products first), allow more time and pay more (coins; kokorozuke tips at random, D250).
static func make(game: GameState, profile: CustomerProfile, rng: RandomNumberGenerator) -> Dictionary:
	var pool: Array[ItemData] = goods_pool(game)
	if pool.is_empty() or profile == null or profile.tier == null:
		return {}
	var tier: RarityTier = profile.tier
	var lines: int = clampi(rng.randi_range(tier.order_goods.x, tier.order_goods.y), 1, pool.size())
	var choices: Array[ItemData] = pool.duplicate()
	if int(tier.tier) >= RarityTier.Tier.RARE:  # (rarer customers favour made goods: dishes, sweets)
		choices.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.price > b.price)
		choices = choices.slice(0, maxi(lines, ceili(choices.size() / 2.0)))
	var items: Dictionary = {}
	if int(tier.tier) == RarityTier.Tier.LEGENDARY:  # (D254: a Legendary order needs goods from several places)
		for group: Callable in [func(i: ItemData) -> bool: return i.kind == ItemData.Kind.CROP or i.kind == ItemData.Kind.FRUIT,
				func(i: ItemData) -> bool: return i.kind == ItemData.Kind.FISH,
				func(i: ItemData) -> bool: return _stall_dish(game, i)]:
			var some: Array = pool.filter(group)
			if not some.is_empty() and items.size() < lines:
				var pick: ItemData = some[rng.randi() % some.size()]
				items[String(pick.id)] = amount_for(pick, rng)
				choices.erase(pick)
	while items.size() < lines and not choices.is_empty():
		var item: ItemData = choices.pop_at(rng.randi() % choices.size())
		items[String(item.id)] = amount_for(item, rng)
	return priced(game, profile, items, rng.randf_range(tier.order_seconds.x, tier.order_seconds.y))


## An order's reward for these goods and time (the tutorial uses it for its fixed orders).
static func priced(game: GameState, profile: CustomerProfile, items: Dictionary, seconds: float) -> Dictionary:
	var value: int = 0
	var xp: int = 4
	for id: Variant in items:
		var item: ItemData = game.items.get(StringName(id)) as ItemData
		if item != null:
			value += item.price * int(items[id])
			xp += item.xp * int(items[id])
	var pay: float = profile.tier.order_pay if profile != null and profile.tier != null else 1.0
	var coins: int = int(round(value * PAY_FACTOR * pay)) + PAY_BONUS
	var fox: int = 0  # (D250: kokorozuke otherwise only as a tip)
	if profile != null and profile.tier != null:  # (D254: a Rare or rarer customer's long order pays kokorozuke too)
		fox = [0, 0, 2, 3, 5, 8][clampi(int(profile.tier.tier), 0, 5)]
	return {"who": String(profile.id) if profile != null else "", "items": items, "coins": coins, "xp": xp, "fox": fox,
		"seconds": int(round(seconds)), "tier": int(profile.tier.tier) if profile != null and profile.tier != null else 0}


## How much of a taken order's time is left (1 just taken, 0 run out).
static func time_left(order: Dictionary, now: int) -> float:
	var total: float = maxf(1.0, float(int(order.ends) - int(order.started)))
	return clampf((int(order.ends) - now) / total, 0.0, 1.0)


## Has the storehouse everything the order wants?
static func ready_to_deliver(game: GameState, order: Dictionary) -> bool:
	for id: Variant in order.items:
		if game.count(StringName(id)) < int(order.items[id]):
			return false
	return true


## How a customer's chance to come is weighed now: less while away after a run-out order; rare ones less during a
## rare dip.
static func visit_weight(game: GameState, profile: CustomerProfile) -> float:
	var w: float = 1.0
	var now: int = game.now()
	if int(game.away_until.get(String(profile.id), 0)) > now:
		w *= AWAY_FACTOR
	if game.rare_dip_until > now and profile.tier != null and int(profile.tier.tier) >= RarityTier.Tier.RARE:
		w *= RARE_DIP_FACTOR
	return w
