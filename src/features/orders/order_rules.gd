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


## Polish-02 #40: can the good be made this season? Its own season (a crop, a seasonal fish or fruit) and, for a made
## good, every ingredient of some recipe for it, all the way down. Goods with no season are always in season.
static func in_season(game: GameState, item: ItemData, depth: int = 0) -> bool:
	if item == null:
		return false
	var now_season: String = Weather.season_of(game.now()).to_lower()
	if item.season != &"" and String(item.season) != now_season:
		return false
	if depth > 6:
		return true
	var made_by_recipe: bool = false
	for recipe: RecipeData in game.recipes.values():
		if recipe.output != item.id:
			continue
		made_by_recipe = true
		var ok: bool = true
		for id: Variant in recipe.inputs:
			if not in_season(game, game.items.get(StringName(String(id))) as ItemData, depth + 1):
				ok = false
				break
		if ok:
			return true
	return not made_by_recipe


## #40: may an order, a wish, a task or a ship ask for this good now? Makeable now and in season; or out of season
## but already in the storehouse (then it is marked and pays more: OFF_SEASON_PAY).
const OFF_SEASON_PAY: float = 1.5


static func orderable(game: GameState, item: ItemData) -> bool:
	return farm_makes(game, item) and in_season(game, item)


## D467 (the owner: "an order should not ask for a thing that can't be made on the farm; the same for all other
## orders"): every kind of order (customers', the board's, ships', wishes, tasks, the pharmacy's) asks only for the
## farm's own goods: crops, fruit and fish as can_make says, and products of a farm workshop that is built. Never a
## stall's dish: those are cooked at the market as they are bought and can't be kept or delivered.
static func farm_makes(game: GameState, item: ItemData) -> bool:
	if item == null or not can_make(game, item):
		return false
	if item.kind in [ItemData.Kind.CROP, ItemData.Kind.FRUIT, ItemData.Kind.FISH]:
		return true
	for recipe: RecipeData in game.recipes.values():
		if recipe.output != item.id or recipe.stall != &"" or recipe.unlock_level > game.level or not _fish_in_reach(game, recipe):
			continue
		if MarketRules.FARM_BUILD.has(String(recipe.workshop)) and not game.farm_built.has(String(recipe.workshop)):
			continue
		return true
	return false


## D937 (the owner: "never ask for goods out of season, in any task or order"): in season only, stored or not.
static func orderable_or_stocked(game: GameState, item: ItemData) -> bool:
	return orderable(game, item)


## The goods of an order (its items dictionary) that are out of season now.
static func off_season(game: GameState, items: Dictionary) -> Array:
	var out: Array = []
	for id: Variant in items:
		var item: ItemData = game.items.get(StringName(String(id))) as ItemData
		if item != null and not in_season(game, item):
			out.append(String(id))
	return out


## Whether an open order still makes sense this season (every line orderable, or an out-of-season line covered by
## the storehouse).
static func still_doable(game: GameState, items: Dictionary) -> bool:
	for id: Variant in items:
		var item: ItemData = game.items.get(StringName(String(id))) as ItemData
		if item == null:
			return false
		if not orderable(game, item) and not (not in_season(game, item) and game.count(item.id) >= int(items[id])):
			return false
	return true


## The farm's order board (moved here from GamePlay so it can be tested): 1–3 lines of goods the player can make now,
## in season; a ship's order (once the sea is open) brings two more lines. Out-of-season stock may be asked for, marked
## and paid OFF_SEASON_PAY.
## D1198 (the owner: "the order items will not be more than 3"): at most this many kinds of goods in an order.
const GOODS_MOST: int = 3


static func make_board_order(game: GameState, rng: RandomNumberGenerator) -> Dictionary:
	var pool: Array[ItemData] = []
	for item: ItemData in game.items.values():
		if orderable_or_stocked(game, item):
			pool.append(item)
	if pool.is_empty():
		return {}
	pool.sort_custom(func(a: ItemData, b: ItemData) -> bool: return String(a.id) < String(b.id))
	var items: Dictionary = {}
	var value: int = 0
	for i: int in rng.randi_range(1, mini(3, 1 + game.level / 2)):
		var item: ItemData = pool[rng.randi() % pool.size()]
		var n: int = rng.randi_range(2, 4 + game.level) if item.kind == ItemData.Kind.CROP else rng.randi_range(1, 2 + game.level / 2)
		if not in_season(game, item):
			n = mini(n, game.count(item.id))  # (out of season: no more than the storehouse holds)
		items[String(item.id)] = int(items.get(String(item.id), 0)) + n
		value += item.price * n
	var ship: bool = game.waters_open.has("sea") and rng.randf() < 0.4  # (the merchant ship's crates, once the sea is open: D92)
	if ship:
		for i: int in 2:
			var extra: ItemData = pool[rng.randi() % pool.size()]
			if not in_season(game, extra) or (items.size() >= GOODS_MOST and not items.has(String(extra.id))):
				continue  # (D1198: never more than GOODS_MOST kinds of goods)
			var k: int = rng.randi_range(2, 4)
			items[String(extra.id)] = int(items.get(String(extra.id), 0)) + k
			value += extra.price * k
	var off: Array = off_season(game, items)
	var pay: float = (2.2 if ship else 1.6) * (OFF_SEASON_PAY if not off.is_empty() else 1.0)
	return {"id": "o%d" % rng.randi(), "items": items, "coins": int(value * pay) + 10, "xp": maxi(5, value / (2 if ship else 4)),
		"fox": rng.randi_range(3, 6) if ship else (rng.randi_range(1, 3) if rng.randf() < 0.35 else 0), "ship": ship,
		"off_season": off}


## Is the good one the player can make at their level (a crop unlocked, or a recipe for it unlocked)?
static func can_make(game: GameState, item: ItemData) -> bool:
	if String(item.store) == "bugs":  # (D918: a creature the player has caught before can be asked for)
		for f: ForestFindData in MarketRules.all_finds():
			if f.item == item.id and game.catches.has(String(f.id)):
				return true
		return game.count(item.id) > 0
	if item.kind == ItemData.Kind.MATERIAL:
		return false
	if item.kind == ItemData.Kind.FISH:  # (D242: the fish pond raises it, once built and its water open)
		if MarketRules.SEA_CATCH.has(String(item.id)):  # (#35: the sea's, from the fishing boats once the sea is open)
			return game.waters_open.has("sea")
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
		if families.has(String(item.store)) and orderable_or_stocked(game, item):  # (#40: in season, or in stock)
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
	var lines: int = clampi(rng.randi_range(tier.order_goods.x, tier.order_goods.y), 1, mini(GOODS_MOST, pool.size()))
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
	for id: Variant in items.keys():  # (#40: an out-of-season good only up to what the storehouse holds)
		var it: ItemData = game.items.get(StringName(String(id))) as ItemData
		if it != null and not in_season(game, it):
			items[id] = mini(int(items[id]), game.count(it.id))
			if int(items[id]) <= 0:
				items.erase(id)
	if items.is_empty():
		return {}
	var order: Dictionary = priced(game, profile, items, rng.randf_range(tier.order_seconds.x, tier.order_seconds.y))
	order["off_season"] = off_season(game, items)
	if not (order.off_season as Array).is_empty():
		order.coins = int(round(int(order.coins) * OFF_SEASON_PAY))
	return order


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
		if game.count(StringName(id)) < still_needed(order, String(id)):
			return false
	return true


## D816 (the owner: "orders need Fill all and a Fill on each item; once filled it leaves the storehouse, so the staff
## can't take it any more"): how many of an item are already in the order (put in with its Fill), and how many more.
static func filled(order: Dictionary, item: String) -> int:
	return int((order.get("filled", {}) as Dictionary).get(item, 0))


static func still_needed(order: Dictionary, item: String) -> int:
	return maxi(0, int(order.items.get(item, 0)) - filled(order, item))


## D816: what an order holds goes back to the storehouse (it was changed, cancelled or ran out).
static func give_back(game: GameState, order: Dictionary) -> void:
	for item: Variant in (order.get("filled", {}) as Dictionary):
		game.add_item(StringName(String(item)), int(order.filled[item]))
	order.erase("filled")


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
