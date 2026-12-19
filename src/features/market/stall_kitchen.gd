class_name StallKitchen
extends RefCounted
## D253 (overnight list 2.2; the owner: "ramen, sushi, takoyaki, gyoza… are cooked at their stalls from the farm's
## ingredients"): a food stall's recipe list and its cooking, as rules (rule 6: requests, validated here).
##   cook {store, recipe, portions}  the ingredients for that many portions leave the storehouse; the stall cooks them
##                                   (one batch at a time, `seconds` a portion, a little faster at higher levels)
##   plate {store}                   a finished batch goes straight onto the stall's shelf (the seller or a tap)
## A stall's recipes are the RecipeData whose `stall` is its town building type.

const COOKING: String = "cook:"   # game.crafting key prefix: "cook:<store slot id>"
const MAX_PORTIONS: int = 20

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"cook", &"plate", &"buy_seat", &"dish_order", &"precook"]:
		backend.register(action, Callable(self, "_" + String(action)))


## D767 (the owner: "restaurants like this should have the numbered list too: what is first, and on sale, sells
## first"): a kitchen's dishes in the player's order (kept in its setup's order, as a shelf's goods are; the dishes not
## placed yet after them), unlocked ones only.
static func dish_order(state: GameState, store: String) -> Array[String]:
	var t: TownBuildingData = state.lot_type(StringName(store))
	var out: Array[String] = []
	if t == null:
		return out
	var known: Array[String] = []
	for r: RecipeData in recipes_for(state, t.id):
		if r.unlock_level <= state.level and not known.has(String(r.output)):
			known.append(String(r.output))
	for id: Variant in (state.setups.get(store, {}) as Dictionary).get("order", []):
		if known.has(String(id)) and not out.has(String(id)):
			out.append(String(id))
	for id: String in known:
		if not out.has(id):
			out.append(id)
	return out


## dish_order {store, item}: that dish first in the kitchen's list.
func _dish_order(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	var item := String(r.payload.get("item", ""))
	var order: Array[String] = dish_order(game, store)
	if not order.has(item):
		return BackendResult.refuse("", &"bad_request")
	order.erase(item)
	order.push_front(item)
	var setup: Dictionary = game.setups.get(store, {"order": [], "qty": {}})
	setup["order"] = order
	game.setups[store] = setup
	game.notify()
	return BackendResult.accept("", {"order": order})


## The recipes a stall of this town type cooks, unlocked first then by level.
static func recipes_for(state: GameState, town_type: StringName) -> Array[RecipeData]:
	var out: Array[RecipeData] = []
	if town_type == &"":
		return out
	for r: RecipeData in state.recipes.values():
		if r.stall == town_type:
			out.append(r)
	out.sort_custom(func(a: RecipeData, b: RecipeData) -> bool: return a.unlock_level < b.unlock_level or (a.unlock_level == b.unlock_level and String(a.id) < String(b.id)))
	return out


## Seconds for a batch: each portion `recipe.seconds`, 15% faster a stall level past the first.
static func batch_seconds(recipe: RecipeData, portions: int, stall_level: int) -> int:
	return maxi(5, int(round(recipe.seconds * portions * pow(0.85, maxi(0, stall_level - 1)))))


## The job cooking at a stall now ({} if none): {recipe, portions, start, seconds}.
static func job(state: GameState, store: String) -> Dictionary:
	return state.crafting.get(COOKING + store, {})


static func is_done(state: GameState, store: String) -> bool:
	var j: Dictionary = job(state, store)
	return not j.is_empty() and int(j.start) + int(j.seconds) <= state.now()


func _cook(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	var recipe: RecipeData = game.recipes.get(StringName(String(r.payload.get("recipe", "")))) as RecipeData
	var portions: int = clampi(int(r.payload.get("portions", 1)), 1, MAX_PORTIONS)
	var t: TownBuildingData = game.lot_type(StringName(store))
	if recipe == null or t == null or recipe.stall != t.id:
		return BackendResult.refuse("", &"bad_request")
	if recipe.unlock_level > game.level:
		return BackendResult.refuse("", &"locked")
	if not job(game, store).is_empty():
		return BackendResult.refuse("", &"queue_full")
	for item: Variant in recipe.inputs:
		if game.count(StringName(item)) < int(recipe.inputs[item]) * portions:
			return BackendResult.refuse("", &"missing_ingredients")
	for item: Variant in recipe.inputs:
		game.add_item(StringName(item), -int(recipe.inputs[item]) * portions)
	var level: int = int(r.payload.get("level", 1))
	game.crafting[COOKING + store] = {"recipe": String(recipe.id), "portions": portions, "start": game.now(),
		"seconds": 6 if game.quick() else batch_seconds(recipe, portions, level)}
	game.notify()
	return BackendResult.accept("", {"seconds": int(game.crafting[COOKING + store].seconds)})


func _plate(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	if not is_done(game, store):
		return BackendResult.refuse("", &"not_ready")
	var j: Dictionary = job(game, store)
	var recipe: RecipeData = game.recipes.get(StringName(String(j.recipe))) as RecipeData
	game.crafting.erase(COOKING + store)
	if recipe == null:
		return BackendResult.refuse("", &"bad_request")
	var n: int = int(j.portions) * recipe.output_count
	var shelf: Dictionary = game.stock.get(store, {})
	shelf[String(recipe.output)] = int(shelf.get(String(recipe.output), 0)) + n
	game.stock[store] = shelf
	game.add_xp(maxi(1, n / 2))
	game.record(&"stock", n)
	game.record(&"collect")
	game.record(StringName("make_" + String(recipe.output)))  # (the Recipe Book's page)
	game.notify()
	return BackendResult.accept("", {"item": String(recipe.output), "count": n})


# --- D416 (the owner 12 Dec: "the restaurants, cafés and drink places that need recipes: no cooking, remove it; just
# load the ingredients needed, the store's staff or the player do it; the player puts as much as wanted, the staff
# only what is needed for the customers"): a food stall's shelf holds its recipes' ingredients; a customer's dish is
# made from them when it is bought (the ingredients leave the shelf, the dish's price is paid). Cooking and plating are
# gone from the stall; a save's batch still cooking goes onto its shelf as dishes (finish_cooking).

## How many portions of each dish a seller keeps ingredients for (the staff's limit; the player has none).
const SELLER_PORTIONS: int = 3


## Whether a store of this town type is a food stall (its shelf holds ingredients).
static func is_kitchen(state: GameState, town_type: StringName) -> bool:
	return not recipes_for(state, town_type).is_empty()


## A food stall's ingredients, from its unlocked recipes: id -> the most one portion of any dish takes.
static func ingredients(state: GameState, town_type: StringName) -> Dictionary:
	var out: Dictionary = {}
	for r: RecipeData in recipes_for(state, town_type):
		if r.unlock_level > state.level:
			continue
		for item: Variant in r.inputs:
			out[String(item)] = maxi(int(out.get(String(item), 0)), int(r.inputs[item]))
	return out


## How many portions of `recipe` the shelf's ingredients make now.
static func portions(shelf: Dictionary, recipe: RecipeData) -> int:
	var n: int = 1 << 30
	for item: Variant in recipe.inputs:
		n = mini(n, int(shelf.get(String(item), 0)) / maxi(1, int(recipe.inputs[item])))
	return n if not recipe.inputs.is_empty() else 0


## The dishes a food stall can serve now (unlocked; cooked and ready on its shelf, or their ingredients there), the
## dearest first.
static func servable(state: GameState, store: String) -> Array[RecipeData]:
	var t: TownBuildingData = state.lot_type(StringName(store))
	var out: Array[RecipeData] = []
	if t == null:
		return out
	var shelf: Dictionary = state.stock.get(store, {})
	for r: RecipeData in recipes_for(state, t.id):
		if r.unlock_level <= state.level and (portions(shelf, r) > 0 or int(shelf.get(String(r.output), 0)) > 0):
			out.append(r)
	out.sort_custom(func(a: RecipeData, b: RecipeData) -> bool:
		var ia: ItemData = state.items.get(a.output) as ItemData
		var ib: ItemData = state.items.get(b.output) as ItemData
		return (ia.price if ia != null else 0) > (ib.price if ib != null else 0))
	return out


## D1233 (the owner: "a shop with ingredients pre-cooks: say its most is 5: once loaded it cooks them all onto the
## shelf, and under that they can load more"): each of a food stall's dishes kept cooked and ready on its shelf up to
## the stall's most for its level (MarketRules.FOOD_PORTIONS), made from the ingredients there, in the stall's dish
## order; the ingredients' own room stays below, for loading more. Cooked dishes sell as they are. Returns how many
## were cooked now.
static func ready_most(state: GameState, store: String) -> int:
	var lv: int = state.building_level(&"market", StringName(store), 1)
	return MarketRules.FOOD_PORTIONS[clampi(lv, 1, MarketRules.FOOD_PORTIONS.size()) - 1]


static func precook(state: GameState, store: String) -> int:
	var t: TownBuildingData = state.lot_type(StringName(store))
	if t == null or not is_kitchen(state, t.id):
		return 0
	var most: int = ready_most(state, store)
	var shelf: Dictionary = state.stock.get(store, {})
	var cooked: int = 0
	var by_output: Dictionary = {}
	for r: RecipeData in recipes_for(state, t.id):
		if r.unlock_level <= state.level and not by_output.has(String(r.output)):
			by_output[String(r.output)] = r
	for dish: String in dish_order(state, store):
		var r: RecipeData = by_output.get(dish) as RecipeData
		if r == null:
			continue
		while int(shelf.get(dish, 0)) < most and portions(shelf, r) > 0:
			for input: Variant in r.inputs:
				shelf[String(input)] = int(shelf[String(input)]) - int(r.inputs[input])
				if int(shelf[String(input)]) <= 0:
					shelf.erase(String(input))
			shelf[dish] = int(shelf.get(dish, 0)) + maxi(1, r.output_count)
			cooked += maxi(1, r.output_count)
	if cooked > 0:
		state.stock[store] = shelf
	return cooked


## D1233: precook {store}: what its ingredients make, cooked onto the shelf now (each restock round: a shelf loaded
## before pre-cooking, or after a level up). {cooked}.
func _precook(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	if not game.lots.has(store):
		return BackendResult.refuse("", &"bad_request")
	var n: int = precook(game, store)
	if n > 0:
		game.notify()
	return BackendResult.accept("", {"cooked": n})


## D1233: whether `item` is one of this food stall's dishes (unlocked).
static func is_dish_of(state: GameState, store: String, item: String) -> bool:
	return dish_order(state, store).has(item)


## A save's batches still cooking at food stalls: onto their shelves as dishes (nothing lost).
static func finish_cooking(state: GameState) -> void:
	for key: Variant in state.crafting.keys():
		if not String(key).begins_with(COOKING):
			continue
		var j: Dictionary = state.crafting[key]
		var recipe: RecipeData = state.recipes.get(StringName(String(j.get("recipe", "")))) as RecipeData
		var store: String = String(key).trim_prefix(COOKING)
		if recipe != null:
			var shelf: Dictionary = state.stock.get(store, {})
			shelf[String(recipe.output)] = int(shelf.get(String(recipe.output), 0)) + int(j.get("portions", 1)) * recipe.output_count
			state.stock[store] = shelf
		state.crafting.erase(key)


## D253: the factories that cooked counter food are gone from the farm; a save's jobs there are finished into the
## storehouse (generous: nothing is lost), and their dishes stay sellable.
const RETIRED_WORKSHOPS: Array[String] = ["grill", "sushi_bench", "noodle_stall"]


static func retire_workshops(state: GameState) -> void:
	for ws: String in RETIRED_WORKSHOPS:
		var jobs: Array = []
		if state.crafting.has(ws):
			jobs.append(state.crafting[ws])
		jobs.append_array(state.queues.get(ws, []))
		for j: Variant in jobs:
			var recipe: RecipeData = state.recipes.get(StringName(String((j as Dictionary).get("recipe", "")))) as RecipeData
			if recipe != null:
				state.add_item(recipe.output, recipe.output_count)
		state.crafting.erase(ws)
		state.queues.erase(ws)
		state.farm_built.erase(ws)


## Polish-01 item 13 (the owner: "stalls can buy seats; seats make customers wait longer before leaving"): seats beside
## a stall, bought one at a time (SEAT_PRICES), at most SEAT_PRICES.size(). Each adds MarketVisitors.SEAT_PATIENCE to
## the patience of everyone in its line, and people who buy food there sit down to eat (item 14).
const SEAT_PRICES: Array[int] = [80, 160, 300, 500]


static func seats(state: GameState, store: String) -> int:
	return int(state.stall_seats.get(store, 0))


static func seat_price(state: GameState, store: String) -> int:
	var n: int = seats(state, store)
	return SEAT_PRICES[n] if n < SEAT_PRICES.size() else -1


## payload: {store}
func _buy_seat(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	if not game.lots.has(store):
		return BackendResult.refuse("", &"bad_request")
	var cost: int = seat_price(game, store)
	if cost < 0:
		return BackendResult.refuse("", &"fully_upgraded")
	if game.coins < cost:
		return BackendResult.refuse("", &"not_enough_coins")
	game.coins -= cost
	game.spend("seats", cost)
	game.stall_seats[store] = seats(game, store) + 1
	var out := BackendResult.new()
	out.accepted = true
	out.data = {"seats": int(game.stall_seats[store])}
	return out
