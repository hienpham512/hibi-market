class_name MarketRules
extends RefCounted
## The core loop's rules (first playable), registered on the local Backend (rule 6: every grant or spend is a
## request with a request id, validated here, answered accepted or refused; the UI plays its success only after an
## accepted answer, rule 7). One place to read what the game allows:
##   plant {field, crop, paddy}       seed cost from coins; the field empty; rice only in paddies
##   harvest {field}                  once grown (UTC timestamps): the crop into the storehouse, XP
##   craft {workshop, recipe, level}  the workshop free; ingredients from the storehouse; faster at higher levels
##   collect {workshop}               once done: the product into the storehouse, XP
##   stock {store, item, count}       storehouse to a market store's shelf (its kind of goods, its space)
##   sell {store, item, night, spend} a customer buys one: coins by day, kitsunebi at night, XP
##   set_price {item, setting}        a good's price: lower, suggested, higher (D102)
##   tip {spend, night}               a customer at one of the town's other businesses: a small sum
##   upgrade {key, level, max}        coins (and kitsunebi from level 2) for the next level
##   buy_decor {model, cost}          a decoration or stall into the player's inventory
##   use_decor {model} / store_decor {model}   placed from / back into the inventory
##   buy_seeds {crop, count}          seed packets at the farm store (unlocked crops); planting uses one
##   buy_farm_item {item, count}      fertilizer and other farming items
##   use_farm_item {item, field}      fertilizer on a growing crop: part of its remaining time gone
##   sell_goods {item, count}         surplus from the storehouse at its base price (orders always pay more)
##   buy_sapling {tree}               a fruit tree's sapling (unlocked trees) to plant
##   plant_tree {plot, tree}          on an empty orchard plot; first fruit after its time, then again and again
##   pick_fruit {plot}                once it bears: its fruit into the storehouse, XP
##   gather {spot, material}          wood, bamboo or stone from a gathering spot; it grows back
##   upgrade_storehouse {}            more room, for coins and materials
##   take_order {who}                 a customer's offered order into a free slot; its patience ring starts
##   decline_order {who}              "not today": the offer goes, nothing lost
##   deliver_order {id}               in time, the goods in the storehouse: coins, EXP, kitsunebi, a heart, a speed tip
##   expire_orders {}                 run-out orders: the customer loses a heart and comes less for a while
##   open_market {}                   the market day starts: customers come for MARKET_SECONDS at most (D102)

## What a price setting does to what customers pay (cheap, normal, dear; economy.md "Demand modifiers").
const PRICE_FACTOR: Array[float] = [0.8, 1.0, 1.3]
## The farm's buildings that are built first (id -> [coins, market level]).
## Polish-03 #14, #19–20: the farm's buildings are data (data/farm_buildings, FarmBuildingData): what each costs and
## the level it opens at, id -> [coins, level] (FARM_BUILD); and its animals (D97, like Hibi Town's ranch: each eats
## one `feed` and gives one `product` after `seconds`; a pen starts with `caps[0]` animals and grows to caps[1],
## caps[2] (`expand`: [coins, level] each); more animals cost `price`, each one after 25% more; `xp` a collect), id ->
## {feed, product, seconds, caps, expand, price, xp} (ANIMALS).
const FARM_BUILDINGS_DIR: String = "res://data/farm_buildings"
static var FARM_BUILD: Dictionary = _farm_table(false)
static var ANIMALS: Dictionary = _farm_table(true)


static func farm_buildings() -> Array[FarmBuildingData]:
	var out: Array[FarmBuildingData] = []
	for f: String in ResourceLoader.list_directory(FARM_BUILDINGS_DIR):
		var d := load(FARM_BUILDINGS_DIR.path_join(f.trim_suffix(".remap"))) as FarmBuildingData if f.contains(".tres") else null
		if d != null:
			out.append(d)
	out.sort_custom(func(a: FarmBuildingData, b: FarmBuildingData) -> bool:
		return a.unlock_level < b.unlock_level or (a.unlock_level == b.unlock_level and a.cost < b.cost))
	return out


static func farm_building(id: String) -> FarmBuildingData:
	id = base_of(id)
	for d: FarmBuildingData in farm_buildings():
		if String(d.id) == id:
			return d
	return null


# --- D510 (the owner: "the player can have several of the same factory or animal pen, the next one dearer"); D510b
# (the owner: "like Hibi Town: as many as they want, the same name; a new one only when the ones they have are fully
# upgraded"): a copy's id is "<base>@<n>" (smokehouse@2); it shares its base's recipes, animals, name and picture
# (registered under its own id in the tables) and has its own queue, level, animals and place.
const COPY_PRICE: Array[float] = [1.0, 1.5, 2.0, 3.0]  # (then ×4, ×5…)
## D531: where a farm's craft table stands from the start (x, z, yaw), by the row of workshops.
const CRAFT_TABLE_AT: Array = [-31.0, 24.0, 0.0]


## The kind a building is ("smokehouse@2" -> "smokehouse").
static func base_of(id: String) -> String:
	return id.get_slice("@", 0)


## The building's number among its copies (1 for the first).
static func copy_number(id: String) -> int:
	return int(id.get_slice("@", 1)) if id.contains("@") else 1


## How many of `base` stand on the farm.
static func copies_built(state: GameState, base: String) -> int:
	var n: int = 0
	for id: Variant in state.farm_built:
		if base_of(String(id)) == base:
			n += 1
	return n


## The id the next copy of `base` takes: the base itself first, then base@2, base@3…
static func next_copy_id(state: GameState, base: String) -> String:
	if not state.farm_built.has(base):
		return base
	var n: int = 2
	while state.farm_built.has("%s@%d" % [base, n]):
		n += 1
	return "%s@%d" % [base, n]


## What the next one of `base` costs: its price, ×1.5 for the second, ×2 the third, ×3 the fourth, then ×4, ×5…
## (rounded to 10).
static func copy_price(state: GameState, base: String) -> int:
	var d: FarmBuildingData = farm_building(base)
	if d == null:
		return -1
	var have: int = copies_built(state, base) + int(state.decor_owned.get("building:" + base, 0))
	var times: float = COPY_PRICE[have] if have < COPY_PRICE.size() else float(have)
	return int(round(float(d.cost) * times / 10.0)) * 10


## D510b: whether a farm building has every upgrade it can have: a pen all its "bigger" steps, a factory all its
## upgrade steps, a workshop with no upgrades always.
static func fully_upgraded(state: GameState, id: String) -> bool:
	var base: String = base_of(id)
	if ANIMALS.has(base):
		return next_pen_step(state, id).is_empty()
	if FACTORY_PRICE.has(base):
		return next_factory_step(state, id).is_empty()
	return true


## D510b: why another `base` can't be bought now: &"" (it can), &"waiting" (one waits in the storehouse to be placed),
## &"upgrade" (one standing is not fully upgraded yet).
static func copy_block(state: GameState, base: String) -> StringName:
	if int(state.decor_owned.get("building:" + base, 0)) > 0:
		return &"waiting"
	for id: Variant in state.farm_built:
		if base_of(String(id)) == base and not fully_upgraded(state, String(id)):
			return &"upgrade"
	return &""


## D778 (the owner: "as on the farm, the player can't open a 2nd same shop until the first is fully upgraded"): why
## another of a market shop piece can't be bought now: &"" (it can, or it is no shop), &"waiting" (one is in storage to
## be placed), &"upgrade" (one standing is below its top level).
static func shop_copy_block(state: GameState, piece_id: String) -> StringName:
	var d: BuildPieceData = MarketGrid.piece_data(StringName(piece_id))
	if d == null or d.town == &"":
		return &""
	var t: TownBuildingData = state.town_types.get(d.town) as TownBuildingData
	if t == null or t.kind != TownBuildingData.Kind.SHOP:
		return &""
	if int(state.build_inventory.get(piece_id, 0)) > 0:
		return &"waiting"
	var top: int = maxi(1, t.levels.size())
	for slot: Variant in state.lots:
		var lt: TownBuildingData = state.lot_type(StringName(String(slot)))
		if lt != null and lt.id == t.id and state.building_level(&"market", StringName(String(slot)), 1) < top:
			return &"upgrade"
	return &""


## A copy's entries in the tables under its own id (on load and when it is placed).
static func register_copy(id: String) -> void:
	var base: String = base_of(id)
	if id == base:
		return
	if FARM_BUILD.has(base):
		FARM_BUILD[id] = FARM_BUILD[base]
	if ANIMALS.has(base):
		ANIMALS[id] = ANIMALS[base]
	for table: Dictionary in [GamePlay.FARM_NAMES, GamePlay.FARM_ICONS, GamePlay.ANIMAL_NAMES, GamePlay.BIGGER]:
		if table.has(base):
			table[id] = table[base]


static func register_copies(state: GameState) -> void:
	for id: Variant in state.farm_built:
		register_copy(String(id))


static func _farm_table(animals: bool) -> Dictionary:
	var out: Dictionary = {}
	for d: FarmBuildingData in farm_buildings():
		if not animals:
			out[String(d.id)] = [d.cost, d.unlock_level]
		elif d.kind == "pen":
			var expand: Array = []
			for e: Vector2i in d.expand:
				expand.append([e.x, e.y])
			out[String(d.id)] = {"feed": String(d.feed), "product": String(d.product), "seconds": d.seconds, "caps": Array(d.caps),
				"expand": expand, "price": d.animal_price, "xp": d.xp}
	return out


## D242 (the owner: "the pond raises them"): what the fish pond can raise, all fed soybeans: fish -> [the water to
## open first ("" none), seconds]. The player chooses (set_pond_fish); each fish fed raises the choice of that moment.
const POND_FISH: Dictionary = {"ayu": ["", 600], "carp": ["lake", 900], "shijimi": ["lake", 900]}
## Polish-02 #35 (the owner: "the right water for the right life"): the pond is fresh water: its own fish only. The sea's
## (nori, sea bream) come from the sea once it is open: the fishing boats sell them (#36).
const SEA_CATCH: Array[String] = ["nori", "tai"]
## D135, Hibi Town's field: plots open at the start, then land in pieces: [coins, level, plots].
const OPEN_PLOTS: int = 15
## Polish-04 #18 (the owner: "start with 15 plots; a plot group holds at most 50"; replaces polish-01 #19, keeping
## Hibi Town's buying flow from polish-03 #30): 15 open, then one plot at a time, each a little dearer and some a level
## later, up to the field's 50; then plots are placed anywhere (at most 50 of them). [coins, level, plots] per step.
# D620 (the owner: "plots ×2"): each field plot and paddy twice the price.
const LAND_BLOCKS: Array = [[120, 1, 1], [160, 1, 1], [204, 1, 1], [248, 1, 1], [296, 2, 1], [344, 2, 1], [396, 2, 1],
	[448, 2, 1], [504, 3, 1], [560, 3, 1], [620, 3, 1], [680, 3, 1], [744, 4, 1], [808, 4, 1], [876, 4, 1], [944, 4, 1],
	[1016, 5, 1], [1088, 5, 1], [1164, 5, 1], [1240, 5, 1], [1320, 6, 1], [1400, 6, 1], [1484, 6, 1], [1568, 6, 1], [1656, 7, 1],
	[1744, 7, 1], [1836, 7, 1], [1928, 7, 1], [2024, 8, 1], [2120, 8, 1], [2220, 8, 1], [2320, 8, 1], [2424, 9, 1],
	[2528, 9, 1], [2636, 9, 1]]
## The field's own plots (fixed places: 10 × 5).
const FIELD_PLOTS: int = 50
## D228 (the owner: "more plots to buy for rice too"): the first PADDIES_OPEN paddies are open; each block [coins,
## level, paddies] opens more.
const PADDIES_OPEN: int = 4
## Polish-02 #14: paddies are bought one at a time (the clicked one), like plots: [cost, level, 1] for each of the 8.
const PADDY_BLOCKS: Array = [[300, 3, 1], [360, 3, 1], [800, 6, 1], [900, 6, 1], [1500, 8, 1], [1600, 8, 1], [2400, 10, 1], [2600, 10, 1]]
## A market day (D102, the owner 8 Dec): opened by the player, customers come for 24 real minutes at most, then it
## closes with its record; the player may close it earlier.
const MARKET_SECONDS: int = 1440
## And to whether a customer buys at all.
const PRICE_BUY_CHANCE: Array[float] = [1.0, 0.92, 0.7]
## A place's room by level (game-flow 3.1, D111): [how many goods, how many of each] for stalls and stores, and
## [dishes, portions of each] for restaurants. Tunable.
## Polish-01 item 15 (the owner: "more sell slots by default; upgrades cost more to match"): [goods on the shelf, up
## to how many each] by level. (Was [3, 10], [4, 20], [5, 30], [6, 40] and a menu of [2, 8]…[5, 30].)
## D442 (the owner 13 Dec: "the limit is too high: vegetables 20 at most, the other stalls and stores less"): of
## each, 6-15 on a shelf, 4-10 on a menu, for a place without its own (TownBuildingData.stock_each).
const SHELF_ROOM: Array = [[5, 6], [6, 9], [8, 12], [10, 15]]
const MENU_ROOM: Array = [[4, 4], [5, 6], [6, 8], [8, 10]]
## The places where customers sit to eat (the town's building types).
const RESTAURANTS: Array[String] = ["dango_cafe", "sushi", "tea_store"]
## A place's sales a minute when no sale has been seen yet today (the setup card's "lasts about"): a guess, tunable.
const EXPECTED_SALES_A_MINUTE: float = 2.5

var game: GameState


func _init(state: GameState) -> void:
	game = state


## D252 onward: the overnight list's own rules, each in its feature folder, registered with these.
var feature_rules: Array = []


func register(backend: LocalBackend) -> void:
	game.rules = self  # (kept alive by the game: a backend's handlers don't hold their object)
	register_copies(game)  # (D510)
	if not game.farm_built.has("craft_table"):  # (D531, the owner: "the craft table on the farm by default")
		game.farm_built["craft_table"] = true
		var e: Dictionary = game.place_edits(&"farm")
		if not (e.get("buildings", {}) as Dictionary).has("craft_table"):
			e["buildings"] = e.get("buildings", {})
			e.buildings["craft_table"] = CRAFT_TABLE_AT
	for who: Variant in game.staff.keys():  # (D530: staff whose kind is gone, the night spirits of D527: they leave)
		if game.staff_type(String(who)) == null:
			game.staff.erase(who)
	StallKitchen.retire_workshops(game)  # (D253)
	StallKitchen.finish_cooking(game)  # (D416: no cooking at the stalls: a batch under way goes onto its shelf)
	for store: Variant in game.setups.keys():  # (D775: a list longer than its shelf: the sold-out goods past it go)
		var st: Dictionary = game.setups[store]
		var order: Array = st.get("order", [])
		var places: int = room(game, String(store), game.building_level(&"market", StringName(String(store)), 1)).x
		var kt: TownBuildingData = game.lot_type(StringName(String(store)))
		if kt != null and StallKitchen.is_kitchen(game, kt.id):
			continue  # (a kitchen's list is its dishes' order: D767)
		var shelf: Dictionary = game.stock.get(store, {})
		var i: int = order.size() - 1
		while order.size() > places and i >= 0:
			if not shelf.has(String(order[i])):
				(st.get("qty", {}) as Dictionary).erase(String(order[i]))
				order.remove_at(i)
			i -= 1
	for store: Variant in game.stock.keys():  # (D750: materials on a shelf go back to the storehouse)
		var shelf: Dictionary = game.stock[store]
		for k: Variant in shelf.keys():
			if is_building_material(game, String(k)):
				game.add_item(StringName(String(k)), int(shelf[k]))
				shelf.erase(k)
	backend.register(&"cancel_order", Callable(self, "_cancel_order"))  # (D420)
	backend.register(&"set_taking", Callable(self, "_set_taking"))  # (D421)
	backend.register(&"rename_staff", Callable(self, "_rename_staff"))  # (D423)
	backend.register(&"fit_shelves", Callable(self, "_fit_shelves"))  # (D468)
	backend.register(&"rename_place", Callable(self, "_rename_place"))  # (D468)
	backend.register(&"staff_rest", Callable(self, "_staff_rest"))  # (D476)
	backend.register(&"unlearn_skill", Callable(self, "_unlearn_skill"))  # (D484)
	backend.register(&"set_keeper_rush", Callable(self, "_set_keeper_rush"))  # (D499)
	backend.register(&"pause_factory", Callable(self, "_pause_factory"))  # (D1363)
	backend.register(&"chapter_gift", Callable(self, "_chapter_gift_request"))  # (D1022)
	backend.register(&"welcome_home", Callable(self, "_welcome_home"))  # (D526)
	backend.register(&"upgrade_staff", Callable(self, "_upgrade_staff"))  # (D447)
	backend.register(&"buy_rare", func(r: BackendRequest) -> BackendResult:  # (D417: Tama's rare corner, for kokorozuke)
		return RareSeeds.buy(game, String(r.payload.get("kind", "seed")), String(r.payload.get("id", "")), int(r.payload.get("qty", 1))))
	retire_plots(game)  # (polish-04 #25, #28)
	retire_removed(game)  # (D1375)
	for extra: Variant in [FarmLandRules.new(game), ExchangeRules.new(game), CatchRules.new(game), WildTrapRules.new(game), WishRules.new(game), StallKitchen.new(game), LandRent.new(game), TownServices.new(game), Ships.new(game), HouseRules.new(game), BuildRules.new(game), DailyOrders.new(game), WildsRules.new(game), PriorityRules.new(game), ShopAsks.new(game), MountainClear.new(game), GatherHelper.new(game), LevelTrack.new(game), IslandRules.new(game), IslandTown.new(game), TempleRules.new(game), ThiefRules.new(game), GiantRules.new(game), MarketMood.new(game), SeaTrade.new(game), Voyages.new(game), StoryTalks.new(game), MilestoneStages.new(game), MarketTouches.new(game)]:
		feature_rules.append(extra)
		extra.register(backend)
	for action: StringName in [&"hire_staff", &"assign_staff", &"let_go", &"pay_wages", &"customer_extras", &"open_water",
			&"fair_prize", &"earn_achievement", &"claim_achievement", &"fill_order_item", &"open_market", &"close_market", &"end_day", &"buy_rented", &"sell_piece", &"rush", &"remove_tree", &"destroy_piece", &"place_farm_building", &"care_plant", &"learn_skill", &"claim_daily_all", &"change_order", &"setup_stall", &"upgrade_factory", &"set_pond_fish", &"move_tree", &"set_piece_look", &"shift_time", &"buy_water_plot", &"rush_pen", &"sell_farm_building", &"rush_factory", &"chapter_done", &"pause_takers", &"ending_claim"]:
		backend.register(action, Callable(self, "_" + String(action)))
	for action: StringName in [&"plant", &"till", &"harvest", &"craft", &"collect", &"stock", &"sell", &"tip", &"upgrade",
			&"buy_decor", &"use_decor", &"store_decor", &"claim_goal", &"fill_order", &"set_price", &"away_sales", &"build_lot", &"move_in", &"buy_land", &"buy_paddy", &"build_farm", &"next_chapter", &"give_request", &"talk_customer", &"place_piece", &"move_piece", &"store_piece", &"build_blueprint",
			&"undo_place", &"buy_plot", &"take_order", &"decline_order", &"deliver_order", &"expire_orders",
			&"buy_seeds", &"buy_farm_item", &"use_farm_item", &"sell_goods", &"buy_sapling", &"plant_tree", &"pick_fruit",
			&"gather", &"upgrade_storehouse", &"fish", &"feed_animal", &"collect_animal", &"buy_animal", &"expand_pen", &"claim_daily", &"pet", &"feed_pet", &"claim_book", &"set_trap", &"empty_trap", &"cast_line", &"set_seller_swap", &"seller_swap", &"set_shop_paused"]:
		var handler := Callable(self, "_" + String(action))
		backend.register(action, func(r: BackendRequest) -> BackendResult:  # (work done by staff teaches them: D90)
			game.xp_off = r.payload.has("by")  # (D404: staff work gives the player no XP)
			var out: BackendResult = handler.call(r)
			game.xp_off = false
			if out.accepted and r.payload.has("by"):
				_credit(String(r.payload.by), String(action), out, r)
			return out)


func _ok() -> BackendResult:
	game.notify()
	return BackendResult.accept("", {})


func _no(reason: StringName) -> BackendResult:
	return BackendResult.refuse("", reason)


## D640 (the owner: "the river, the lake and the sea are divided into several parts, each bought like the land"): the
## market's water cut into parts: each water (WorldTerrain.water_body) within a WATER_TILE square is one part
## ("<water>_<i>_<j>", the square counted from WATER_ORIGIN). A part costs its water's price (WATERS) and opens at its
## level; buying the first part of a water also opens its fishing (waters_open).
const WATER_TILE: float = 40.0
const WATER_ORIGIN: Vector2 = Vector2(-110.0, -106.0)
static var _water_plot_cache: Dictionary = {}


## The part of the water at (x, z), "" on land.
static func water_plot_at(terrain: WorldTerrain, x: float, z: float) -> String:
	if terrain == null or terrain.height(x, z) >= LookDev.WATER_LEVEL:
		return ""
	var body: String = terrain.water_body(x, z)
	if body.is_empty():
		return ""
	return "%s_%d_%d" % [body, int(floor((x - WATER_ORIGIN.x) / WATER_TILE)), int(floor((z - WATER_ORIGIN.y) / WATER_TILE))]


## Every part of the market's water: id -> {water, rect (its cells' bounds), centre (a cell nearest its middle), cells}.
static func water_plots(terrain: WorldTerrain) -> Dictionary:
	if not _water_plot_cache.is_empty() or terrain == null:
		return _water_plot_cache
	var bounds := Rect2()
	var first := true
	for id: String in MarketGrid.PLOTS:
		bounds = MarketGrid.PLOTS[id][0] if first else bounds.merge(MarketGrid.PLOTS[id][0])
		first = false
	bounds = bounds.grow(6.0)
	var cells: Dictionary = {}  # id -> Array[Vector2]
	var x: float = bounds.position.x + 1.0
	while x < bounds.end.x:
		var z: float = bounds.position.y + 1.0
		while z < bounds.end.y:
			var id: String = water_plot_at(terrain, x, z)
			if not id.is_empty():
				if not cells.has(id):
					cells[id] = []
				(cells[id] as Array).append(Vector2(x, z))
			z += 2.0
		x += 2.0
	for id: String in cells:
		var pts: Array = cells[id]
		if pts.size() < 6:
			continue  # (a sliver of water at a square's edge: not a part of its own)
		var r := Rect2(pts[0], Vector2.ZERO)
		var sum := Vector2.ZERO
		for p: Vector2 in pts:
			r = r.expand(p)
			sum += p
		var mid: Vector2 = sum / pts.size()
		var best: Vector2 = pts[0]
		for p: Vector2 in pts:
			if p.distance_squared_to(mid) < best.distance_squared_to(mid):
				best = p
		_water_plot_cache[id] = {"water": id.get_slice("_", 0), "rect": r.grow(1.0), "centre": best, "cells": pts.size()}
	return _water_plot_cache


## D641 (the owner: "continue for the farm"): the farm's water in parts too, its waters as its fishing knows them
## (GamePlay.farm_water_at: the stream the river, the lake west, the sea cove east): "farm_<water>_<i>_<j>".
const FARM_WATER_ORIGIN: Vector2 = Vector2(-240.0, -240.0)
static var _farm_water_cache: Dictionary = {}


static func farm_water_plot_at(terrain: WorldTerrain, x: float, z: float) -> String:
	if terrain == null or terrain.height(x, z) >= LookDev.WATER_LEVEL:
		return ""
	return "farm_%s_%d_%d" % [GamePlay.farm_water_at(x, z), int(floor((x - FARM_WATER_ORIGIN.x) / WATER_TILE)),
		int(floor((z - FARM_WATER_ORIGIN.y) / WATER_TILE))]


## Every part of the farm's water (as water_plots: id -> {water, rect, centre, cells}).
static func farm_water_plots(terrain: WorldTerrain) -> Dictionary:
	if not _farm_water_cache.is_empty() or terrain == null:
		return _farm_water_cache
	var cells: Dictionary = {}
	var half: Vector2 = terrain.size * 0.5
	var x: float = terrain.centre.x - half.x + 1.0
	while x < terrain.centre.x + half.x:
		var z: float = terrain.centre.y - half.y + 1.0
		while z < terrain.centre.y + half.y:
			var id: String = farm_water_plot_at(terrain, x, z)
			if not id.is_empty():
				if not cells.has(id):
					cells[id] = []
				(cells[id] as Array).append(Vector2(x, z))
			z += 2.0
		x += 2.0
	for id: String in cells:
		var pts: Array = cells[id]
		if pts.size() < 6:
			continue
		if not (id.begins_with("farm_river_") or id.begins_with("farm_lake_")):
			continue  # (D812: the sea cove beyond the farm is scenery; D892, the owner: "add the lake for the farm: water
			# the player can buy": the stream's parts and the lake's are sold)
		var r := Rect2(pts[0], Vector2.ZERO)
		var sum := Vector2.ZERO
		for p: Vector2 in pts:
			r = r.expand(p)
			sum += p
		var mid: Vector2 = sum / pts.size()
		var best: Vector2 = pts[0]
		for p: Vector2 in pts:
			if p.distance_squared_to(mid) < best.distance_squared_to(mid):
				best = p
		_farm_water_cache[id] = {"water": id.get_slice("_", 1), "rect": r.grow(1.0), "centre": best, "cells": pts.size()}
	return _farm_water_cache


func _buy_water_plot(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("plot", ""))
	var plots: Dictionary = farm_water_plots(load(FarmBase.TERRAIN) as WorldTerrain) if id.begins_with("farm_") \
		else water_plots(market_grid().terrain)
	if not plots.has(id) or game.water_plots.has(id):
		return _no(&"bad_request")
	var water: String = String(plots[id].water)
	var spec: Array = WATERS[water]
	if game.level < int(spec[0]):
		return _no(&"locked")
	if game.coins < int(spec[1]):
		return _no(&"not_enough_coins")
	game.coins -= int(spec[1])
	game.spend("land", int(spec[1]))
	game.water_plots.append(id)
	if not game.waters_open.has(water):
		game.waters_open.append(water)  # (its fishing opens with its first part)
	game.add_xp(15)
	var out := _ok()
	out.data = {"plot": id, "water": water}
	return out


## D627 (the owner: "the player can move the time forward or back by clicking the time card, but pays coins"):
##   shift_time {to_hour (0..24), forward: bool}  forward: to that hour's next coming (past midnight is a new day,
##   which ends the market day as time would); back: only to an earlier hour of today (a day is never opened again).
## Coins for every game hour moved (SHIFT_HOUR_COINS + SHIFT_LEVEL_COINS a level). Only looks, the light, the music
## and which customers come follow the clock: growing and making run on real time (rule 5).
const SHIFT_HOUR_COINS: int = 15
const SHIFT_LEVEL_COINS: int = 5


static func shift_price(state: GameState, minutes: float) -> int:
	return ceili(absf(minutes) / 60.0) * (SHIFT_HOUR_COINS + SHIFT_LEVEL_COINS * state.level)


## The minutes from now to `to_hour` (forward: its next coming; back: earlier today, negative), 0 if none.
static func shift_minutes(now_minute: float, to_hour: float, forward: bool) -> float:
	var target: float = clampf(to_hour, 0.0, 24.0) * 60.0
	if forward:
		var ahead: float = fposmod(target - now_minute, 1440.0)
		return ahead if ahead >= 1.0 else 0.0
	return target - now_minute if target < now_minute - 1.0 else 0.0


func _shift_time(r: BackendRequest) -> BackendResult:
	var forward: bool = bool(r.payload.get("forward", true))
	var minutes: float = shift_minutes(GameClock.minute_of_day(), float(r.payload.get("to_hour", -1.0)), forward)
	if minutes == 0.0 or float(r.payload.get("to_hour", -1.0)) < 0.0:
		return _no(&"bad_request")
	var cost: int = shift_price(game, minutes)
	if game.coins < cost:
		return _no(&"not_enough_coins")
	game.coins -= cost
	game.spend("time", cost)
	game.time_shift += int(round(minutes))
	game.apply_time_shift()
	var out := _ok()
	out.data = {"minutes": int(round(minutes)), "paid": cost}
	return out


func _plant(r: BackendRequest) -> BackendResult:
	var field := String(r.payload.get("field", ""))
	var crop: ItemData = game.items.get(StringName(r.payload.get("crop", ""))) as ItemData
	if field.is_empty() or crop == null or crop.kind != ItemData.Kind.CROP:
		return _no(&"bad_request")
	if game.fields.has(field):
		return _no(&"field_busy")
	if crop.paddy != bool(r.payload.get("paddy", false)):
		return _no(&"wrong_plot")
	if crop.unlock_level > game.level:
		return _no(&"locked")
	if crop.season != &"" and Weather.season_of(game.now()).to_lower() != String(crop.season):  # (D254: only in its season)
		return _no(&"out_of_season")
	if r.payload.has("ordinal") and not plot_open(game, int(r.payload.ordinal)):
		return _no(&"land_not_bought")
	if r.payload.has("paddy_ordinal") and not paddy_open(game, int(r.payload.paddy_ordinal)):
		return _no(&"land_not_bought")  # (D228)
	if not crop.paddy and game.is_untilled(field):  # (bare soil: the hoe first, like Hibi Town: D136, polish-04 #17)
		return _no(&"not_tilled")
	if int(game.seeds.get(String(crop.id), 0)) <= 0:  # (a seed packet from the farm store, game-flow v3 section 7)
		return _no(&"no_seeds")
	game.seeds[String(crop.id)] = int(game.seeds[String(crop.id)]) - 1
	game.fields[field] = {"crop": String(crop.id), "planted_at": game.now()}
	game.record(&"plant")
	if not crop.paddy:
		game.record(StringName("plant_" + String(crop.id)))  # (D624: "Plant tea leaves": which crop was sown)
	if crop.paddy:
		game.record(&"plant_rice")  # (polish-04 #17: the chapter's "Plant rice in a paddy")
	return _ok()


## The hoe on bare soil (D136, Hibi Town's farming: till, plant, grow, harvest, then bare soil again).
## payload: {field, ordinal}
func _till(r: BackendRequest) -> BackendResult:
	var field := String(r.payload.get("field", ""))
	if not field.begins_with("farm:"):
		return _no(&"bad_request")
	if r.payload.has("ordinal") and not plot_open(game, int(r.payload.ordinal)):
		return _no(&"land_not_bought")
	if game.fields.has(field):
		return _no(&"field_busy")
	if not game.is_untilled(field):
		return _no(&"already_tilled")
	game.set_tilled(field, true)
	game.add_xp(1)
	game.record(&"till")
	return _ok()


## How far a field's crop has grown (0..1), -1 when empty.
static func growth(state: GameState, field: String) -> float:
	if not state.fields.has(field):
		return -1.0
	var f: Dictionary = state.fields[field]
	var crop: ItemData = state.items.get(StringName(f.crop)) as ItemData
	if crop == null:
		return 1.0
	var seconds: float = 8.0 if state.quick() else float(crop.grow_seconds) / (1.0 + skill_bonus(state, "crop_speed"))  # (#35, #24)
	if StaffSkills.working(state, "loves_water", ["fields"]):  # (D527: Kappa tends them by night)
		seconds /= StaffSkills.WATER_SOONER
	if Extras.blessed(state):  # (a Mythic spirit's favour: D93)
		seconds /= Extras.BLESSING_GROWTH
	return clampf(float(state.now() - int(f.planted_at)) / seconds, 0.0, 1.0)


func _harvest(r: BackendRequest) -> BackendResult:
	var field := String(r.payload.get("field", ""))
	if growth(game, field) < 1.0:
		return _no(&"not_ready")
	var crop: ItemData = game.items.get(StringName(game.fields[field].crop)) as ItemData
	if not has_room(crop.harvest):
		return _no(&"storehouse_full")
	game.field_last[field] = String(crop.id)  # (field hands replant what grew here: D90)
	game.fields.erase(field)
	if not crop.paddy and not game.quick():  # (the plot is bare soil again: hoe it before the next seed, D136)
		game.set_tilled(field, false)
	var got: int = crop.harvest
	if crop.paddy and StaffSkills.of(game, String(r.payload.get("by", ""))) == "perfect_rows":  # (D501: Ume's rows)
		got += 1
	game.add_item(crop.id, got)
	game.add_xp(crop.xp)  # (polish-04 #39: a field's harvest gives its crop's XP once, not per piece)
	game.record(&"harvest")
	game.record(StringName("grow_" + String(crop.id)), crop.harvest)  # (the Harvest Book: D98)
	game.tally("harvests", crop.harvest)
	_pass_rush_goal(&"rush_field", "grow_" + String(crop.id))
	var out := _ok()
	out.data = {"item": String(crop.id), "count": got}
	_drop(out, "harvest", r)
	return out


## A recipe's time at a workshop level (each level a quarter faster).
## A factory's upgrades, like Hibi Town's feed mill and bakery (D123, the owner: "the upgrade and function of all
## factories like Hibi Town"): step 1 as built, then seven upgrades, each [queue places, % faster, coins, player level].
## The coins are scaled by FACTORY_PRICE per factory. Tunable.
## The owner (11 Dec: "the slots to make goods at the farm are too few: 5 by default each"): 5 places as built, 12 at
## the last step.
const FACTORY_STEPS: Array = [[5, 0, 0, 1], [6, 10, 400, 3], [7, 20, 900, 5], [8, 30, 1800, 7], [9, 35, 3200, 9],
	[10, 40, 5000, 11], [11, 45, 7500, 13], [12, 50, 11000, 15]]
## D568 (the owner: "a lot of the farm's buildings can't be upgraded"): every workshop of the farm upgrades, not only the
## first eight: the newer ones (candles, charcoal, dye, honey, jam, loom, pickles, soap, the craft table) at 1.0.
static var FACTORY_PRICE: Dictionary = _factory_prices()


static func _factory_prices() -> Dictionary:
	var out: Dictionary = {"sweets_kitchen": 1.0, "tea_roaster": 1.0, "tofu_press": 1.1, "feed_mill": 1.0,
		"grill": 1.4, "sushi_bench": 1.6, "noodle_stall": 1.5, "smokehouse": 1.7}
	for d: FarmBuildingData in farm_buildings():
		if d.kind == "workshop" and not out.has(String(d.id)):
			out[String(d.id)] = 1.0
	return out


## D570 (the owner: "each object has 3-5 size options, the player chooses; on water, under or upon it; farm and market
## both"): the sizes a placed thing may be drawn at (its own size times this), and where it sits on water.
const PIECE_SIZES: Array[float] = [0.6, 0.8, 1.0, 1.25, 1.5]
const WATER_MODES: Array[String] = ["top", "under"]


## set_piece_look {uid (a market piece) | place, key (a farm thing), size?, water?}: how it is drawn.
func _set_piece_look(r: BackendRequest) -> BackendResult:
	var look: Dictionary = {}
	if r.payload.has("size"):
		var s: float = float(r.payload.size)
		if not PIECE_SIZES.has(s):
			return _no(&"bad_request")
		look["size"] = s
	if r.payload.has("water"):
		var w := String(r.payload.water)
		if not WATER_MODES.has(w):
			return _no(&"bad_request")
		look["water"] = w
	if look.is_empty():
		return _no(&"bad_request")
	if r.payload.has("uid"):  # (a market piece: its own entry)
		var p: Dictionary = _find_piece(String(r.payload.uid))
		if p.is_empty():
			return _no(&"bad_request")
		p.merge(look, true)
	else:  # (a farm thing: by its key in the farm's looks)
		var key := String(r.payload.get("key", ""))
		if key.is_empty():
			return _no(&"bad_request")
		var looks: Dictionary = game.place_edits(&"farm").get_or_add("looks", {})
		looks[key] = (looks.get(key, {}) as Dictionary).merged(look, true)
	return _ok()


## D576 (the owner: "moving still counts the footprint: free, following the mouse"): a piece keeps its cell (for the
## paths and the walkers) and how far from that cell's middle it was set down, metres (ox, oz), at most OFFSET_MOST.
const OFFSET_MOST: float = 3.0


static func _keep_offset(entry: Dictionary, payload: Dictionary) -> void:
	var ox: float = clampf(float(payload.get("ox", 0.0)), -OFFSET_MOST, OFFSET_MOST)
	var oz: float = clampf(float(payload.get("oz", 0.0)), -OFFSET_MOST, OFFSET_MOST)
	if absf(ox) < 0.01 and absf(oz) < 0.01:
		entry.erase("ox")
		entry.erase("oz")
	else:
		entry["ox"] = snappedf(ox, 0.01)
		entry["oz"] = snappedf(oz, 0.01)


## A factory's upgrade step (1 as built .. FACTORY_STEPS.size()).
static func factory_step(state: GameState, ws: String) -> int:
	return clampi(int(state.factory_steps.get(ws, 1)), 1, FACTORY_STEPS.size())


## The building's look for a step: level 1 for steps 1-2, 2 for 3-5, 3 from 6.
static func step_model_level(step: int) -> int:
	return 1 + int(step >= 3) + int(step >= 6)


## The next upgrade of a factory: {queue, faster, coins, level}, or {} when fully upgraded.
static func next_factory_step(state: GameState, ws: String) -> Dictionary:
	var step: int = factory_step(state, ws)
	if step >= FACTORY_STEPS.size():
		return {}
	var n: Array = FACTORY_STEPS[step]
	return {"queue": int(n[0]), "faster": int(n[1]),
		"coins": int(round(UPGRADE_PRICE * float(n[2]) * float(FACTORY_PRICE.get(base_of(ws), 1.0)) / 10.0)) * 10,
		"level": int(n[3]), "items": Materials.upgrade_items(step)}


## D447 (the owner 13 Dec: "the upgrade prices ×3; every upgrade needs materials"): factories, pens, the storehouse
## and the helpers cost three times their first prices.
const UPGRADE_PRICE: float = 3.0


## D447: a pen's next expansion: {coins, level, items}, or {} at its biggest.
static func next_pen_step(state: GameState, id: String) -> Dictionary:
	var step: int = int(state.pen_size.get(id, 0))
	var expand: Array = ANIMALS[id].expand if ANIMALS.has(id) else []
	if step >= expand.size():
		return {}
	return {"coins": int(round(UPGRADE_PRICE * int(expand[step][0]) / 10.0)) * 10, "level": int(expand[step][1]),
		"items": Materials.upgrade_items(step + 1)}


## How long a recipe takes at a factory's step (its speed-up taken off).
static func craft_seconds(recipe: RecipeData, step: int) -> int:
	var faster: int = int(FACTORY_STEPS[clampi(step, 1, FACTORY_STEPS.size()) - 1][1])
	return maxi(5, int(round(recipe.seconds * (100 - faster) / 100.0)))


## Polish-03 #24: a recipe's time with the Crafting skills too.
static func craft_seconds_for(state: GameState, recipe: RecipeData, step: int) -> int:
	return maxi(5, int(round(float(craft_seconds(recipe, step)) / (1.0 + skill_bonus(state, "craft_speed")))))


## One upgrade of a factory: a longer queue and faster recipes (those started after it), for coins at a player level.
## payload: {workshop}
func _upgrade_factory(r: BackendRequest) -> BackendResult:
	var ws := String(r.payload.get("workshop", ""))
	if not FACTORY_PRICE.has(base_of(ws)):  # (D510: a copy upgrades as its base)
		return _no(&"bad_request")
	if FARM_BUILD.has(ws) and not game.farm_built.has(ws):
		return _no(&"not_built")
	var next: Dictionary = next_factory_step(game, ws)
	if next.is_empty():
		return _no(&"fully_upgraded")
	if game.level < int(next.level):
		return _no(&"locked")
	if game.coins < int(next.coins):
		return _no(&"not_enough_coins")
	if not Materials.has_all(game, next.items):
		return _no(&"not_enough_materials")
	Materials.take(game, next.items)
	game.coins -= int(next.coins)
	game.spend("upgrades", int(next.coins))
	var step: int = factory_step(game, ws) + 1
	game.factory_steps[ws] = step
	var was: int = game.building_level(&"farm", StringName(ws), 1)
	game.building_levels["farm:" + ws] = step_model_level(step)
	game.add_xp(10 * step)
	game.record(&"upgrade")
	var out := _ok()
	out.data = {"step": step, "model_level": step_model_level(step), "new_look": step_model_level(step) > was}
	return out


func _craft(r: BackendRequest) -> BackendResult:
	var ws := String(r.payload.get("workshop", ""))
	var recipe: RecipeData = game.recipes.get(StringName(r.payload.get("recipe", ""))) as RecipeData
	if recipe == null or String(recipe.workshop) != base_of(ws):  # (D510: a copy makes its base's recipes)
		return _no(&"bad_request")
	if FARM_BUILD.has(ws) and not game.farm_built.has(ws):  # (the feed mill, the grill: built first)
		return _no(&"not_built")
	if not String(r.payload.get("by", "")).is_empty() and factory_paused(game, ws):
		return _no(&"paused")  # (D1363: paused for the helpers)
	var at_level: int = factory_step(game, ws)  # (the factory's own upgrade step: D123)
	if slots_used(game, ws) >= queue_size(at_level):
		return _no(&"queue_full")  # (polish-02 #8: every slot is making something)
	if recipe.unlock_level > game.level:
		return _no(&"locked")
	# (D722, the owner: "the goods put aside for an order are reserved: other staff can't use them": a helper (not the
	# order keeper, who makes them for the orders) uses only what the orders don't hold)
	var by := String(r.payload.get("by", ""))
	var keeper: bool = not by.is_empty() and game.staff.has(by) and String(game.staff[by].job) in ["orders", "errands"]
	for item: Variant in recipe.inputs:
		var free: int = game.count(StringName(item)) - (held_for_orders(game, String(item)) if not by.is_empty() and not keeper else 0)
		if free < int(recipe.inputs[item]):
			return _no(&"missing_ingredients" if game.count(StringName(item)) < int(recipe.inputs[item]) else &"held_for_orders")
	for item: Variant in recipe.inputs:
		game.add_item(StringName(item), -int(recipe.inputs[item]))
	var job: Dictionary = {"recipe": String(recipe.id), "start": game.now(),
		"seconds": 8 if game.quick() else craft_seconds_for(game, recipe, at_level)}
	# polish-02 #8 (the owner: "factories: no queue order; each Make starts its own timer at once and runs in parallel;
	# the number of parallel jobs = the factory's slots"): it starts now, beside the others; the soonest to end is kept
	# in front (the factory's "ready" is its front job)
	_set_jobs(ws, _jobs(game, ws) + [job])
	return _ok()


## A factory's places in use, a priority order (D757: its own extra place) not counted.
static func slots_used(state: GameState, ws: String) -> int:
	return _jobs(state, ws).filter(func(j: Variant) -> bool: return not bool((j as Dictionary).get("priority", false))).size()


## Polish-02 #8: a factory's jobs, all running side by side: the front one (crafting) and the others (queues).
static func _jobs(state: GameState, ws: String) -> Array:
	var all: Array = []
	if state.crafting.has(ws):
		all.append(state.crafting[ws])
	all.append_array(state.queues.get(ws, []))
	return all


## Keeps a factory's jobs soonest-ending first (the front one is the next to be ready).
func _set_jobs(ws: String, all: Array) -> void:
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.start) + int(a.seconds) < int(b.start) + int(b.seconds))
	if all.is_empty():
		game.crafting.erase(ws)
		game.queues.erase(ws)
		return
	game.crafting[ws] = all[0]
	game.queues[ws] = all.slice(1)


## How many jobs a factory holds at once (the one working and those waiting) at an upgrade step (D123).
static func queue_size(step: int) -> int:
	return int(FACTORY_STEPS[clampi(step, 1, FACTORY_STEPS.size()) - 1][0])


## Jobs waiting behind the front one.
static func queued(state: GameState, ws: String) -> Array:
	return state.queues.get(ws, [])


## How far a workshop's work has got (0..1), -1 when idle.
static func craft_progress(state: GameState, ws: String) -> float:
	if not state.crafting.has(ws):
		return -1.0
	var c: Dictionary = state.crafting[ws]
	return clampf(float(state.now() - int(c.start)) / maxf(float(c.seconds), 1.0), 0.0, 1.0)


func _collect(r: BackendRequest) -> BackendResult:
	var ws := String(r.payload.get("workshop", ""))
	if not String(r.payload.get("by", "")).is_empty() and factory_paused(game, ws):
		return _no(&"paused")  # (D1363)
	if craft_progress(game, ws) < 1.0:
		return _no(&"not_ready")
	var first: RecipeData = game.recipes.get(StringName(game.crafting[ws].recipe)) as RecipeData
	if first != null and not has_room(first.output_count):
		return _no(&"storehouse_full")
	var recipe: RecipeData = null
	var made: int = 0
	var still: Array = []
	for job: Variant in _jobs(game, ws):  # (#8: every finished job, whichever slot; the others keep going)
		if game.now() < int(job.start) + int(job.seconds):
			still.append(job)
			continue
		recipe = game.recipes.get(StringName(job.recipe)) as RecipeData
		var out_n: int = recipe.output_count * maxi(1, int(job.get("batches", 1)))  # (D757: a priority order's batches)
		if String(recipe.output).begins_with("decor:"):  # (polish-03 #21: the craft table's decorations and tools)
			var model: String = String(recipe.output).trim_prefix("decor:")
			game.decor_owned[model] = int(game.decor_owned.get(model, 0)) + out_n
		elif game.farm_item_types.has(recipe.output):
			game.farm_items[String(recipe.output)] = int(game.farm_items.get(String(recipe.output), 0)) + out_n
		else:
			game.add_item(recipe.output, out_n)
		made += out_n
		var product: ItemData = game.items.get(recipe.output) as ItemData
		game.add_xp(product.xp * 2 if product != null else 2)
		game.record(&"collect")
		game.record(StringName("make_" + String(recipe.output)))
		game.record(StringName("made_at_" + ws.get_slice("#", 0)))  # (D854: "Craft something at the craft table")
		_pass_rush_goal(&"rush_make", "make_" + String(recipe.output))
	_set_jobs(ws, still)
	var out := _ok()
	out.data = {"item": String(recipe.output), "count": made}
	_drop(out, "collect", r)
	return out


## D416: an ingredient put on a food stall's shelf: the player as much as they like; a seller ("by") only up to
## StallKitchen.SELLER_PORTIONS portions of the dish that takes the most of it.
## D442 (the owner 13 Dec: "lower limits, not just the stalls: the restaurants and stores too"): a food stall's
## ingredients, by level, up to this many portions of the dish that takes the most (the player; a seller 3).
const FOOD_PORTIONS: Array[int] = [4, 6, 8, 10]


func _stock_ingredient(r: BackendRequest, store: String, item: ItemData, n: int, t: TownBuildingData) -> BackendResult:
	var need: Dictionary = StallKitchen.ingredients(game, t.id)
	if StallKitchen.is_dish_of(game, store, String(item.id)):
		# (D1233, the owner: "these dishes can be got as rewards and made now; in the storehouse they load into the shop"):
		# a cooked dish from the storehouse goes on the shelf as it is, up to the stall's most
		var shelf_d: Dictionary = game.stock.get(store, {})
		var room_d: int = StallKitchen.ready_most(game, store) - int(shelf_d.get(String(item.id), 0))
		var nd: int = mini(mini(n, game.count(item.id)), room_d)
		if nd <= 0:
			return _no(&"no_space_or_goods")
		game.add_item(item.id, -nd)
		shelf_d[String(item.id)] = int(shelf_d.get(String(item.id), 0)) + nd
		game.stock[store] = shelf_d
		game.record(&"stock", nd)
		var outd := _ok()
		outd.data = {"item": String(item.id), "count": nd}
		return outd
	if not need.has(String(item.id)):
		return _no(&"wrong_store")
	var shelf: Dictionary = game.stock.get(store, {})
	n = mini(n, game.count(item.id))
	var portions: int = FOOD_PORTIONS[clampi(int(r.payload.get("level", 1)), 1, FOOD_PORTIONS.size()) - 1]
	if r.payload.has("by"):
		portions = mini(portions, StallKitchen.SELLER_PORTIONS)
	n = mini(n, portions * int(need[String(item.id)]) - int(shelf.get(String(item.id), 0)))
	if n <= 0:
		return _no(&"no_space_or_goods")
	game.add_item(item.id, -n)
	shelf[String(item.id)] = int(shelf.get(String(item.id), 0)) + n
	game.stock[store] = shelf
	game.record(&"stock", n)
	StallKitchen.precook(game, store)  # (D1233: cooked onto the shelf at once; the ingredients' room below for more)
	var out := _ok()
	out.data = {"item": String(item.id), "count": n}
	return out


## D750 (the owner: "materials used for upgrades and the craft table can't be listed or sold"): wood, bamboo,
## stone, clay, iron ore, moss, planks, nails and rope are kept for building: never on a shelf, never sold.
const BUILDING_MATERIALS: Array[String] = ["wood", "bamboo", "stone", "clay", "iron_ore", "koke", "plank", "nail", "rope"]


static func is_building_material(state: GameState, id: String) -> bool:
	var it: ItemData = state.items.get(StringName(id)) as ItemData
	return it != null and it.kind == ItemData.Kind.MATERIAL and (BUILDING_MATERIALS.has(id) or id == "mountain_permit")  # (D772: kept too)


func _stock(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	var item: ItemData = game.items.get(StringName(r.payload.get("item", ""))) as ItemData
	var n: int = int(r.payload.get("count", 1))
	if r.payload.has("by") and game.shop_paused.has(store):
		return _no(&"paused")  # (D1108: a paused shop's seller puts nothing out)
	if item != null and is_building_material(game, String(item.id)):
		return _no(&"wrong_store")  # (D750)
	var store_level: int = int(r.payload.get("level", 1))
	var kitchen_type: TownBuildingData = game.lot_type(StringName(store))
	if item != null and n > 0 and kitchen_type != null and StallKitchen.is_kitchen(game, kitchen_type.id):
		return _stock_ingredient(r, store, item, n, kitchen_type)  # (D416: a food stall's ingredients)
	if item == null or String(item.store) != game.family_of(store) or n <= 0:
		return _no(&"wrong_store")
	n = mini(n, game.count(item.id))
	if r.payload.has("by"):  # (D436: a seller never takes what the orders are waiting for)
		n = mini(n, game.count(item.id) - held_for_orders(game, String(item.id)))
		if n <= 0:
			return _no(&"held_for_orders")
	var space: Vector2i = room(game, store, store_level)
	var shelf_now: Dictionary = game.stock.get(store, {})
	if not shelf_now.has(String(item.id)) and shelf_now.size() >= space.x:
		return _no(&"no_space_or_goods")  # (every good's place on the shelf is taken)
	var cap: int = space.y
	var planned: Dictionary = (game.setups.get(store, {}) as Dictionary).get("qty", {})
	if int(planned.get(String(item.id), 0)) > 0 and r.payload.has("by"):  # (sellers restock only up to the setup: D111)
		cap = mini(cap, int(planned[String(item.id)]))
	n = mini(n, cap - int(shelf_now.get(String(item.id), 0)))
	if n <= 0:
		return _no(&"no_space_or_goods")
	game.add_item(item.id, -n)
	var shelf: Dictionary = game.stock.get(store, {})
	shelf[String(item.id)] = int(shelf.get(String(item.id), 0)) + n
	game.stock[store] = _in_setup_order(store, shelf)  # (D453: a restock never moves a good to the end)
	game.record(&"stock", n)
	return _ok()


## D453: a shelf in the setup card's order (the goods off it after, as they were).
func _in_setup_order(store: String, shelf: Dictionary) -> Dictionary:
	var order: Array = (game.setups.get(store, {}) as Dictionary).get("order", [])
	if order.is_empty():
		return shelf
	var out: Dictionary = {}
	for id: Variant in order:
		if shelf.has(String(id)):
			out[String(id)] = shelf[String(id)]
	for id: Variant in shelf:
		if not out.has(String(id)):
			out[String(id)] = shelf[id]
	return out


## D523 (the owner: "keep a sold-out good on the list, at 0, when the place has staff"): the good stays on the place's
## setup list (at the room a good has there, if it wasn't listed), so the list shows it at 0 and its seller refills it
## as soon as the storehouse has some.
func _keep_on_list(store: String, key: String) -> void:
	if game.sellers_at(store, true).is_empty():
		return
	var setup: Dictionary = game.setups.get(store, {"order": [], "qty": {}})
	var order: Array = setup.get("order", [])
	var qty: Dictionary = setup.get("qty", {})
	if not order.has(key):
		if order.size() >= room(game, store, game.building_level(&"market", StringName(store), 1)).x:
			return  # (D775: never more on the list than the shelf has places: "Shelf 5/4" seen)
		order.append(key)
	if int(qty.get(key, 0)) <= 0:
		qty[key] = room(game, store, game.building_level(&"market", StringName(store), 1)).y
	setup["order"] = order
	setup["qty"] = qty
	game.setups[store] = setup


func _sell(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	if game.damaged.has(store):
		return _no(&"damaged")  # (D1139: smashed by a giant: closed until repaired)
	if GiantRules.frozen_now(game, store) and randf() < 0.5:
		return _no(&"frozen")  # (D1128: a stall Yuki-nyūdō froze sells slowly until it thaws)
	if game.shop_paused.has(store):
		return _no(&"paused")  # (D1108)
	var shelf: Dictionary = game.stock.get(store, {})
	if shelf.is_empty():
		return _no(&"sold_out")
	var key := String(r.payload.get("item", ""))
	var dish: RecipeData = _dish_for(store, key)  # (D416: a food stall makes the dish now, from its shelf)
	if dish != null:
		for input: Variant in dish.inputs:
			shelf[String(input)] = int(shelf[String(input)]) - int(dish.inputs[input])
			if int(shelf[String(input)]) <= 0:
				shelf.erase(String(input))
		key = String(dish.output)
		game.record(StringName("make_" + key))  # (the Recipe Book's page)
	else:
		var kt: TownBuildingData = game.lot_type(StringName(store))
		if kt != null and StallKitchen.is_kitchen(game, kt.id):  # (no dish can be made: ingredients aren't sold raw)
			var made: Array = shelf.keys().filter(func(k: Variant) -> bool: return not StallKitchen.ingredients(game, kt.id).has(String(k)))
			if made.is_empty():
				return _no(&"sold_out")
			if not made.has(key):
				key = String(made[0])
		if not shelf.has(key):
			key = String(shelf.keys()[0])
		shelf[key] = int(shelf[key]) - 1
		if int(shelf[key]) <= 0:
			_keep_on_list(store, key)  # (D523)
			shelf.erase(key)
	var extra: int = 0  # (D501, Okane-san's Generous: 1 in 5 buyers takes one more, while there is one)
	if dish == null and shelf.has(key) and StaffSkills.at_store(game, store, "generous") \
			and absi(hash(String(r.payload.get("who", "")) + key + str(game.now()))) % 5 == 0:
		shelf[key] = int(shelf[key]) - 1
		if int(shelf[key]) <= 0:
			shelf.erase(key)
		extra = 1
	var item: ItemData = game.items.get(StringName(key)) as ItemData
	game.stock[store] = shelf
	StallKitchen.precook(game, store)  # (D1233: a food stall cooks the next one from its ingredients)
	shelf = game.stock.get(store, {})
	if shelf.is_empty() and game.market_open_at > 0:  # (the report: when each place sold out, game-flow 6)
		var out_at: Dictionary = game.today.get("sold_out_at", {})
		if not out_at.has(store):
			out_at[store] = game.now() - game.market_open_at
			game.today["sold_out_at"] = out_at
	var night: bool = bool(r.payload.get("night", false))
	# Polish-01 item 17 (the owner: "fixed sell prices; they change only during specials, ×2, ×3, set by the weather and
	# the day"): a good sells for its price times its special now (D250: every sale pays coins; tips come apart).
	var paid: int = sell_price(game, item) * (1 + extra)
	if item != null and String(item.store) == "sweets" and StaffSkills.at_store(game, store, "sweet_tooth"):  # (D501: Momo)
		paid = int(round(paid * StaffSkills.SWEETS_PRICE))
	if StaffSkills.at_store(game, store, "shrewd_trader"):  # (D527: Tanuki, by night)
		paid = int(round(paid * StaffSkills.SHREWD_PRICE))
	if StaffSkills.at_store(game, store, "counts_twice"):  # (D501: Ishida)
		paid = int(round(paid * StaffSkills.COUNTS_TWICE_PRICE))
	if item != null:  # (D757: a good on sale pays its discount)
		paid = PriorityRules.after_sale(game, String(item.id), paid)
	game.coins += paid
	game.earn("sales", paid)
	game.earned_today += paid
	var tipped: int = _roll_kokorozuke(int(r.payload.get("tier", 0)), night, String(r.payload.get("who", "")) + key)
	game.add_xp(1)
	game.sold_today += 1
	game.tally_in("sold", key)
	_log_sale(store, String(r.payload.get("who", "")), int(r.payload.get("tier", 0)), key, paid, night, tipped)
	game.record(&"sell")
	# (D671: what the orders of the day count: each good sold, each kind of goods, the coins they brought)
	game.record(StringName("sold_item_" + key))
	game.record(StringName("sold_in_" + game.family_of(store)))
	game.record(&"sales_coins", paid)
	if night:
		game.record(&"sell_night")
	var out := _ok()
	out.data = {"item": key, "paid": paid, "night": night, "kokorozuke": tipped, "extra": extra}
	_drop(out, "serve", r)
	return out


## D416: at a food stall, the dish to serve: the one asked for if its ingredients are there, else the dearest that can
## be made; null for a store that is not a food stall, or a dish already on the shelf (a save's plated batch) asked for.
func _dish_for(store: String, asked: String) -> RecipeData:
	var t: TownBuildingData = game.lot_type(StringName(store))
	if t == null or not StallKitchen.is_kitchen(game, t.id):
		return null
	if (game.stock.get(store, {}) as Dictionary).has(asked) and game.items.has(StringName(asked)) \
			and not StallKitchen.ingredients(game, t.id).has(asked):
		return null  # (a dish plated before D416: sold as it is)
	# (D1233: only a dish its ingredients make now is made here; one cooked and ready is sold as it is)
	var shelf_now: Dictionary = game.stock.get(store, {})
	var can: Array[RecipeData] = StallKitchen.servable(game, store).filter(func(d: RecipeData) -> bool:
		return StallKitchen.portions(shelf_now, d) > 0 and int(shelf_now.get(String(d.output), 0)) <= 0)
	for d: RecipeData in can:
		if String(d.output) == asked:
			return d
	if int(shelf_now.get(asked, 0)) > 0:
		return null
	return can[0] if not can.is_empty() else null


## D250: a tip of kokorozuke at random (0 most of the time): Common rarely, rarer tiers more often, spirits at night
## a little more. Added to the wallet here; the amount is returned.
const KOKOROZUKE_CHANCE: Array[float] = [0.02, 0.04, 0.08, 0.14, 0.25, 0.4]  # Common … Legendary
const KOKOROZUKE_NIGHT: float = 1.5


func _roll_kokorozuke(tier: int, night: bool, salt: String) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(salt + str(game.now()) + str(game.sold_today) + str(game.coins))
	var chance: float = KOKOROZUKE_CHANCE[clampi(tier, 0, KOKOROZUKE_CHANCE.size() - 1)] * (KOKOROZUKE_NIGHT if night else 1.0) \
		* (1.0 + skill_bonus(game, "tip_bonus")) \
		* MarketMood.effect(game, "tips") \
		* (MilestoneStages.BONUS_TIPS if MilestoneStages.bonus(game, "market_waters") else 1.0)  # (polish-04 #40; polish-05 §6; D1375)
	if rng.randf() >= chance:
		return 0
	var n: int = 1 + rng.randi_range(0, 1 + tier / 2)
	game.kokorozuke += n
	game.earn("tips", 0, n)
	game.fox_today += n
	return n


func _tip(r: BackendRequest) -> BackendResult:
	var night: bool = bool(r.payload.get("night", false))
	var spend: float = float(r.payload.get("spend", 1.0)) * float(r.payload.get("level", 1)) \
		* Demand.town_bonus(game.now(), String(r.payload.get("town", "")))  # (D221: an umbrella shop in the rain…)
	if night and StaffSkills.anyone(game, "fox_fire"):  # (D527: Kitsune-san's fox-fire)
		spend *= StaffSkills.FOX_FIRE_TIPS
	var paid: int = maxi(1, int(round(3.0 * spend)))  # (D250: coins by night too)
	game.coins += paid
	game.earn("tips", paid)
	var out := _ok()
	out.data = {"paid": paid, "night": night}
	return out


func _upgrade(r: BackendRequest) -> BackendResult:
	var key := String(r.payload.get("key", ""))
	var at: int = int(r.payload.get("level", 1))
	if key.is_empty() or at >= int(r.payload.get("max", 1)):
		return _no(&"max_level")
	var cost: Dictionary = GameState.upgrade_cost(at)
	if game.coins < int(cost.coins) or game.fox < int(cost.fox):
		return _no(&"not_enough")
	var items: Dictionary = Materials.upgrade_items(at)  # (D223: planks, nails and rope too, like Hay Day)
	if not Materials.has_all(game, items):
		return _no(&"not_enough_materials")
	Materials.take(game, items)
	game.coins -= int(cost.coins)
	game.fox -= int(cost.fox)
	game.spend("upgrades", int(cost.coins), int(cost.fox))
	game.building_levels[key] = at + 1
	game.add_xp(10 * at)
	game.record(&"upgrade")
	return _ok()


func _buy_decor(r: BackendRequest) -> BackendResult:
	var model := String(r.payload.get("model", ""))
	var cost: int = int(r.payload.get("cost", 0))
	var n: int = clampi(int(r.payload.get("count", 1)), 1, 99)  # (D901, the owner: "decorations can't be bought several at once")
	if model.is_empty() or cost < 0:
		return _no(&"bad_request")
	if game.coins < cost * n:
		return _no(&"not_enough_coins")
	game.coins -= cost * n
	game.spend("decorations", cost * n)
	game.decor_owned[model] = int(game.decor_owned.get(model, 0)) + n
	game.record(&"buy_decor", n)
	return _ok()


func _use_decor(r: BackendRequest) -> BackendResult:
	var model := String(r.payload.get("model", ""))
	if int(game.decor_owned.get(model, 0)) <= 0:
		return _no(&"none_owned")
	game.decor_owned[model] = int(game.decor_owned[model]) - 1
	if int(game.decor_owned[model]) <= 0:
		game.decor_owned.erase(model)
	game.record(&"place_decor")
	var file: String = model.get_file().to_lower()
	if file.contains("lantern") or file.contains("andon") or file.contains("toro") or file.contains("chochin"):
		game.record(&"place_lantern")  # (D610: a lantern set down on the farm is a lantern too)
	return _ok()


## Polish-01 item 23 (the owner: "trees can be moved in build mode, but not go back to storage; removing one needs
## the cleaning tool and gives back 50%"): a tree cleared with the cleaning tool (kept: a tool), half its shop price
## back. payload: {model}
const CLEAR_TREE_SHARE: float = 0.5


func _remove_tree(r: BackendRequest) -> BackendResult:
	var model := String(r.payload.get("model", ""))
	if model.is_empty():
		return _no(&"bad_request")
	if not use_tool(game, "cleaning_tool"):
		return _no(&"no_cleaning_tool")
	var cost: int = 0
	var cat := load("res://data/catalog/catalog.tres") as DecorCatalog
	if cat != null:
		for e: Dictionary in cat.entries:
			if String(e.get("model", "")) == model:
				cost = int(e.get("cost", 0))
	var back: int = int(floor(cost * CLEAR_TREE_SHARE))
	game.coins += back
	game.earn("resale", back)
	var out := _ok()
	out.data = {"coins": back}
	return out


func _store_decor(r: BackendRequest) -> BackendResult:
	var model := String(r.payload.get("model", ""))
	if model.is_empty():
		return _no(&"bad_request")
	game.decor_owned[model] = int(game.decor_owned.get(model, 0)) + 1
	return _ok()


## D648 (the owner: "for the rush tasks, if the player waits until it's ready to collect, the task goes away after
## that"): a chapter's open rush task of this kind, not done, leaves the list when the player harvests (or collects)
## without rushing: done, without its reward (nothing was rushed). A rush counted first keeps it claimable.
## Only for what the chapter asks to grow or make ("grow_tea_leaves", "make_green_tea"), not any harvest.
func _pass_rush_goal(kind: StringName, done_kind: String) -> void:
	if not _goals().any(func(g: GoalData) -> bool: return g.chapter == game.chapter and String(g.kind) == done_kind):
		return
	for goal: GoalData in _goals():
		if goal.kind == kind and goal.chapter == game.chapter and not game.goals_done.has(String(goal.id)) \
				and game.goal_have(goal) < goal.target:
			game.goals_done.append(String(goal.id))
			game.record(&"rush_passed")  # (the goals list redraws; the chapter ends if that was its last task)


static var _all_goals: Array[GoalData] = []


func _goals() -> Array[GoalData]:
	if _all_goals.is_empty():
		for file: String in ResourceLoader.list_directory("res://data/goals"):
			var g := load("res://data/goals".path_join(file)) as GoalData
			if g != null:
				_all_goals.append(g)
	return _all_goals


## A goal's reward, once its count is reached (GoalData: data/goals).
func _claim_goal(r: BackendRequest) -> BackendResult:
	var goal := load("res://data/goals/%s.tres" % String(r.payload.get("goal", ""))) as GoalData
	if goal == null or game.goals_done.has(String(goal.id)) or goal.chapter != game.chapter:
		return _no(&"bad_request")
	if game.goal_have(goal) < goal.target:
		return _no(&"not_ready")
	game.goals_done.append(String(goal.id))
	game.coins += goal.coins
	game.fox += goal.fox
	game.earn("goals", goal.coins, goal.fox)
	game.add_xp(goal.xp)
	var out := _ok()
	out.data = {"coins": goal.coins, "fox": goal.fox, "xp": goal.xp}
	return out


## The merchant boat's order: all its goods from the storehouse at once, its reward paid.
func _fill_order(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("order", ""))
	var order: Dictionary = {}
	for o: Variant in game.orders:
		if String((o as Dictionary).id) == id:
			order = o
	if order.is_empty():
		return _no(&"bad_request")
	for item: Variant in order.items:
		if game.count(StringName(item)) < OrderRules.still_needed(order, String(item)):
			return _no(&"missing_ingredients")
	for item: Variant in order.items:
		game.add_item(StringName(item), -OrderRules.still_needed(order, String(item)))  # (D816: what is in it already, kept)
	game.orders.erase(order)
	var paid: int = int(round(int(order.coins) * (1.0 + skill_bonus(game, "order_bonus"))))  # (polish-04 #40)
	game.coins += paid
	game.fox += int(order.fox)
	game.earn("crates", paid, int(order.fox))
	game.add_xp(int(order.xp))
	game.next_order_at = game.now() + 45
	game.record(&"order")
	var out := _ok()
	out.data = {"coins": int(order.coins), "fox": int(order.fox)}
	return out


## A good's price (game-flow v4 3.1, D102): -1 lower (sells surely), 0 the suggested price, +1 higher (more coins,
## some customers pass it by). Set per good; everywhere it is sold.
func _set_price(r: BackendRequest) -> BackendResult:
	var item := String(r.payload.get("item", ""))
	var setting: int = clampi(int(r.payload.get("setting", 0)), -1, 1)
	if not game.items.has(StringName(item)):
		return _no(&"bad_request")
	if setting == 0:
		game.prices.erase(item)
	else:
		game.prices[item] = setting
	return _ok()


## A good's price setting (-1, 0, +1).
static func price_setting(state: GameState, item: String) -> int:
	return clampi(int(state.prices.get(item, 0)), -1, 1)


## What a good sells for at its setting (coins, before a customer's tier).
static func price_of(state: GameState, item: ItemData) -> int:
	return sell_price(state, item)


## Polish-01 item 17: a good's special now: ×2 when the weather or the season wants it (Demand), ×2 when it is
## today's special (D93), ×3 when both. 1 otherwise.
static func special(state: GameState, item_id: String) -> int:
	var m: int = 1
	if Demand.is_wanted(state.now(), item_id):
		m += 1
	if String(state.today.get("special", "")) == item_id:
		m += 1
	return m


## What a good sells for now: its fixed price times its special.
static func sell_price(state: GameState, item: ItemData) -> int:
	var base: int = item.price * special(state, String(item.id))
	return maxi(1, int(round(base * (1.0 + skill_bonus(state, "sell_bonus")))))  # (polish-04 #40: the sell skills)


## While the game was closed: each stocked store sold one good every AWAY_SALE_SECONDS (at most AWAY_MAX_SECONDS
## counted), paid by day's prices. Counted once from the last save (the save's time moves on with it).
const AWAY_SALE_SECONDS: int = 90
const AWAY_MAX_SECONDS: int = 8 * 3600


func _away_sales(_r: BackendRequest) -> BackendResult:
	if game.saved_at <= 0:
		return _no(&"bad_request")
	# v5 (D219, the owner: "only with sellers"): the market never closes, and while the game was closed only the
	# stores with a seller sold
	var away: int = clampi(game.now() - game.saved_at, 0, AWAY_MAX_SECONDS)
	game.saved_at = game.now()
	var sold: int = 0
	var earned: int = 0
	for store: Variant in game.stock.keys():
		if game.sellers_at(String(store), true).is_empty() or game.shop_paused.has(String(store)):  # (D527; D1108: paused)
			continue
		var shelf: Dictionary = game.stock[store]
		var n: int = away / AWAY_SALE_SECONDS
		for key: Variant in shelf.keys():
			if n <= 0:
				break
			var take: int = mini(n, int(shelf[key]))
			var item: ItemData = game.items.get(StringName(key)) as ItemData
			if item == null:
				continue
			shelf[key] = int(shelf[key]) - take
			if int(shelf[key]) <= 0:
				shelf.erase(key)
			n -= take
			sold += take
			earned += price_of(game, item) * take
		game.stock[store] = shelf
	game.coins += earned
	game.earn("sales", earned)
	game.sold_today += sold
	game.earned_today += earned
	if sold > 0:
		game.record(&"sell", sold)
	var out := _ok()
	out.data = {"seconds": away, "sold": sold, "earned": earned}
	return out


## A sale on the market day's log (the live view's Sales tab, game-flow 3.3; the report): the place, the minute
## of the session, who bought, their tier, what, for how much, kitsunebi or coins. The last SALES_KEPT are kept.
const SALES_KEPT: int = 300


## D589 (the owner: "spirits pay coins, but the Sales tab shows the wrong currency"): every sale is coins ("paid"); a
## tip beside it ("tip", kokorozuke). "fox" only tells it was by night.
func _log_sale(store: String, who: String, tier: int, item: String, paid: int, night: bool, tip: int = 0) -> void:
	var entries: Array = game.today.get("sales", [])
	var at: int = game.now() - game.market_open_at if game.market_open_at > 0 else 0
	var last: Dictionary = entries.back() if not entries.is_empty() else {}
	if not who.is_empty() and String(last.get("who", "")) == who and String(last.get("s", "")) == store \
			and at - int(last.get("t", -99)) <= 3 and bool(last.get("fox", false)) == night:
		# (D224, the owner: "one customer, multi goods": a customer's goods are one line on the log)
		var items: Array = last.get("items", [String(last.item)])
		items.append(item)
		last["items"] = items
		last["paid"] = int(last.paid) + paid
		last["tip"] = int(last.get("tip", 0)) + tip
		game.today["sales"] = entries
		return
	entries.append({"s": store, "t": at, "who": who, "tier": tier, "item": item, "items": [item], "paid": paid, "fox": night, "tip": tip})
	if entries.size() > SALES_KEPT:
		entries = entries.slice(entries.size() - SALES_KEPT)
	game.today["sales"] = entries


## A place's sales this market day, newest first.
static func sales_at(state: GameState, store: String) -> Array:
	var out: Array = (state.today.get("sales", []) as Array).filter(func(e: Variant) -> bool: return String((e as Dictionary).s) == store)
	out.reverse()
	return out


## The moon over a market day (game-flow 6 "the next market"; rarity.md conditions): an eight-day round, full on the
## fifth. Customers who come only under the full moon wait for it.
const MOON_NAMES: Array[String] = ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous", "Full moon",
	"Waning gibbous", "Last quarter", "Waning crescent"]
const _MOON_WORDS: Array = ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous", "Full moon",  # i18n
	"Waning gibbous", "Last quarter", "Waning crescent"]  # i18n


static func moon_phase(day: int) -> int:
	return posmod(day, 8)


static func full_moon(day: int) -> bool:
	return moon_phase(day) == 4


## Game flow v5 (D219, docs/game-flow-v5.md: "the market keeps open day and night, not opened by the player"): the
## market's day is the game clock's day (GameClock: one real second a game minute; the day starts at midnight).
## These are pure functions of UTC, like the clock (the rules never read the clock's node).
static func game_day(unix: int) -> int:
	return int(floor(float(unix + time_shift - GameClock.DEFAULT_EPOCH + GameClock.DEFAULT_START_MINUTE) / float(MARKET_SECONDS))) + 1


## D627: the player's moved clock (game minutes = real seconds), so a market day ends at the clock's midnight.
static var time_shift: int = 0


## When a game day began (UTC).
static func day_start(day: int) -> int:
	return GameClock.DEFAULT_EPOCH - GameClock.DEFAULT_START_MINUTE + (day - 1) * MARKET_SECONDS - time_shift


## The hour of the game day at `unix` (0..24), on the player's moved clock as the HUD shows it (D1177, the owner's
## screenshot: "a giant tonight between 14:15 and 15:45": the time shift was left out, so its window, the thieves' and
## the giant's hours read hours off the clock).
static func hour_of(unix: int) -> float:
	return float(posmod(unix + time_shift - GameClock.DEFAULT_EPOCH + GameClock.DEFAULT_START_MINUTE, MARKET_SECONDS)) / 60.0


## The market is always open (v5). (Before v5 the player opened it for MARKET_SECONDS.)
static func market_open(_state: GameState) -> bool:
	return true


## Seconds left in today's market day (to midnight).
static func market_left(state: GameState) -> int:
	return maxi(0, day_start(game_day(state.now()) + 1) - state.now())


## The hour the market session has reached (game-flow 3.2): opened in the morning, ōmagatoki about minute 14, night
## (spirits) until about minute 22, dawn at 24 minutes. A quiet CLOSED_HOUR while the market is closed (the farm has
## no time limit). SESSION_HOURS: [real minute, hour] keyframes (hours past 24 wrap).
const SESSION_HOURS: Array = [[0.0, 7.5], [13.5, 18.0], [15.0, 19.5], [22.0, 28.5], [24.0, 30.5]]
const CLOSED_HOUR: float = 10.0


static func session_hour(state: GameState) -> float:
	return hour_of(state.now())  # (v5: the running clock's hour)


static func hour_at_minute(minute: float) -> float:
	for i: int in range(1, SESSION_HOURS.size()):
		var a: Array = SESSION_HOURS[i - 1]
		var b: Array = SESSION_HOURS[i]
		if minute <= float(b[0]):
			var t: float = (minute - float(a[0])) / (float(b[0]) - float(a[0]))
			return fposmod(lerpf(float(a[1]), float(b[1]), t), 24.0)
	return fposmod(float(SESSION_HOURS.back()[1]), 24.0)


## Is every stocked store's shelf empty? (Then the player may want to close: D102.)
static func sold_out(state: GameState) -> bool:
	for store: Variant in state.stock:
		if not (state.stock[store] as Dictionary).is_empty():
			return false
	return true


func _open_market(_r: BackendRequest) -> BackendResult:
	if game.market_open_at > 0:
		return _no(&"already_open")
	game.market_open_at = day_start(game_day(game.now()))  # (v5: today's market day, from midnight)
	game.record(&"market_open")
	var out := _ok()
	out.data = {"seconds": MARKET_SECONDS, "day": int(game.today.get("day", game.market_days))}
	return out


## The market day ends: the staff are paid for the time it was open (a full day's wage for 24 minutes), the offers
## go and orders still waiting are let go (they come back another day; no heart lost).
func _close_market(_r: BackendRequest) -> BackendResult:
	if game.market_open_at <= 0:
		return _no(&"closed")
	var seconds: int = clampi(game.now() - game.market_open_at, 0, MARKET_SECONDS)
	var due: int = int(ceil(game.wages() * float(seconds) / MARKET_SECONDS))
	var paid: int = mini(due, game.coins)
	game.coins -= paid
	if paid > 0:
		game.spend("wages", paid)
	var waiting: Array = []
	for o: Variant in game.taken:
		waiting.append(String((o as Dictionary).who))
		OrderRules.give_back(game, o)  # (D1223: what was filled goes back to the storehouse)
	game.taken.clear()
	game.offers.clear()
	game.market_open_at = 0
	game.tally("open_minutes", int(ceil(seconds / 60.0)))
	game.tally("let_go", waiting.size())
	var returned: int = 0  # (what wasn't sold goes back to the storehouse; the setups stay for "Same as last market")
	for store: Variant in game.stock.keys():
		for id: Variant in (game.stock[store] as Dictionary):
			game.add_item(StringName(String(id)), int(game.stock[store][id]))
			returned += int(game.stock[store][id])
	game.stock.clear()
	game.last_setups = game.setups.duplicate(true)
	var out := _ok()
	out.data = {"seconds": seconds, "wages": paid, "let_go": waiting, "returned": returned}
	return out


## v5 (D219): a game day is over (the next has begun): the sellers are paid a day's wages (as much as the purse holds,
## no debt); the goods stay on the shelves and the orders keep their own timers; the next day starts at its midnight.
## payload: {} (one day at a time; days missed while away are closed one by one by the game)
## D1006 (the owner: "every kind of building needs its path to the street"): how far (cells) a placed building's free
## dirt path is looked for; it was 24, and a building farther from any path was placed with none.
const ROUTE_REACH: int = 64


func _end_day(_r: BackendRequest) -> BackendResult:
	if game.market_open_at <= 0:
		return _no(&"closed")
	var ending: int = game_day(game.market_open_at)
	if ending >= game_day(game.now()):
		return _no(&"not_yet")
	# D936 (the owner: "when the staff's contract ends and the player hasn't the money to pay, they leave, with a
	# notification"): each is paid in the order they were hired; one whose day's wage the purse can't pay leaves
	# D992 (the owner: "closing the game, everything stops: why does the staff's time still run, and they leave?"): a day
	# that ended while the game was closed (before this save was loaded) charges no wages and no rent, and nobody leaves:
	# nothing sold and nobody worked then (D219's away sales are gone)
	var away: bool = game.loaded_at > 0 and day_start(ending + 1) <= game.loaded_at
	var paid: int = 0
	var left: Array = []
	for who: Variant in ([] if away else game.staff.keys()):
		var d: StaffData = game.staff_type(String(who))
		if d == null or d.wage <= 0:
			continue
		if game.coins >= d.wage:
			game.coins -= d.wage
			paid += d.wage
		else:
			left.append(String(who))
	for who: String in left:
		var d2: StaffData = game.staff_type(who)
		left[left.find(who)] = {"who": who, "type": String(d2.id) if d2 != null else "", "name": d2.display_name if d2 != null else who}
		game.coins += GatherHelper.allowance(game, who)  # (what is left of a gatherer's allowance comes back)
		game.staff.erase(who)
		for o: Variant in game.taken:  # (their order comes back to the player)
			if String((o as Dictionary).get("staff", "")) == who:
				(o as Dictionary).erase("staff")
	if paid > 0:
		game.spend("wages", paid)
	var rent: Array = [0, 0] if away else LandRent.charge(game)  # (D257: rented land's day; D992: not while closed)
	game.tally("open_minutes", MARKET_SECONDS / 60)
	game.last_setups = game.setups.duplicate(true)
	game.market_open_at = day_start(ending + 1)
	var out := _ok()
	out.data = {"day": ending, "wages": paid, "rent": int(rent[0]), "rent_owed": int(rent[1]), "left": left, "away": away}
	return out


## D223: something done (harvest, collect, serve, gather) may drop a material or a tool (Materials.roll, seeded by the
## request): into the storehouse when there is room, told in the answer's data ("drop").
func _drop(out: BackendResult, done: String, r: BackendRequest) -> void:
	var id: String = Materials.roll(done, "%s:%d" % [r.request_id, game.now()])
	if id.is_empty() or not has_room(1):
		return
	game.add_item(StringName(id), 1)
	game.tally("drops")
	out.data["drop"] = id


## Is this place a restaurant (customers sit and eat; its setup is a menu)?
static func is_restaurant_store(state: GameState, store: String) -> bool:
	var t: TownBuildingData = state.lot_type(StringName(store)) if state != null else null
	return t != null and RESTAURANTS.has(String(t.id))


## A place's room at a level: x goods (or dishes), y of each.
static func room(state: GameState, store: String, level: int) -> Vector2i:
	var table: Array = MENU_ROOM if is_restaurant_store(state, store) else SHELF_ROOM
	var r: Array = table[clampi(level, 1, table.size()) - 1]
	var each: int = int(r[1])
	var t: TownBuildingData = state.lot_type(StringName(store)) if state != null else null
	if t != null and not t.stock_each.is_empty():  # (D436: each shop its own most of each good by level)
		each = t.stock_each[clampi(level, 1, t.stock_each.size()) - 1]
	var slots: int = int(r[0])
	if t != null and not t.stock_slots.is_empty():  # (D468: and its own number of goods)
		slots = t.stock_slots[clampi(level, 1, t.stock_slots.size()) - 1]
	return Vector2i(slots, each)


## D468: once a game, every shelf with more goods than its type and level now hold (stock_slots made them fewer)
## gives its last goods (the setup's order) back to the storehouse. payload: {levels: {store: level}}; data: how many
## goods went back.
func _fit_shelves(r: BackendRequest) -> BackendResult:
	var levels: Dictionary = r.payload.get("levels", {})
	var moved: int = 0
	for store: Variant in game.stock.keys():
		var space: Vector2i = room(game, String(store), int(levels.get(String(store), 1)))
		var shelf: Dictionary = game.stock[store]
		if shelf.size() <= space.x:
			continue
		var order: Array = ((game.setups.get(store, {}) as Dictionary).get("order", []) as Array).duplicate()
		for id: Variant in shelf:
			if not order.has(String(id)):
				order.append(String(id))
		var keep: Array = order.filter(func(id: Variant) -> bool: return shelf.has(String(id))).slice(0, space.x)
		for id: Variant in shelf.keys():
			if not keep.has(String(id)):
				game.add_item(StringName(String(id)), int(shelf[id]))
				moved += int(shelf[id])
				shelf.erase(id)
		game.stock[store] = shelf
		if game.setups.has(store):
			var s: Dictionary = game.setups[store]
			s["order"] = (s.get("order", []) as Array).filter(func(id: Variant) -> bool: return keep.has(String(id)))
			var qty: Dictionary = s.get("qty", {})
			for id: Variant in qty.keys():
				if not keep.has(String(id)):
					qty.erase(id)
	var out := _ok()
	out.data = {"moved": moved}
	return out


## D436: what the taken orders and the neighbours' requests still need of a good: a seller leaves that much in the
## storehouse for the order keeper (the order board's offers aren't held: they come and go).
static func held_for_orders(_state: GameState, _item: String) -> int:
	# D1223 (the owner: "a Fill on every good of every kind of order: the player or the order keeper fills each good
	# when it is there; filled, it leaves the storehouse, so it is in no shop nor anywhere; a good not filled is free for
	# the staff to put in a shop"): nothing is kept back for an order any more; what an order needs is set aside by
	# filling it (fill_order_item), out of the storehouse
	return 0


## A place's setup for the market (game-flow 3.1, D111): which goods, in what order (the first sells first), how many
## of each. The shelves are filled from the storehouse (reserved for this market) or emptied back into it to match. At
## most `room` goods, each up to its most and to what there is. Allowed before and while the market is open.
## payload: {store, level, goods: [[item id, count], ...]}
func _setup_stall(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	var space: Vector2i = room(game, store, int(r.payload.get("level", 1)))
	var goods: Array = r.payload.get("goods", [])
	if store.is_empty():
		return _no(&"bad_request")
	if goods.size() > space.x:
		return _no(&"too_many_goods")
	var shelf: Dictionary = game.stock.get(store, {})
	var want: Dictionary = {}
	var order: Array = []
	for g: Variant in goods:
		var id := String((g as Array)[0])
		var item: ItemData = game.items.get(StringName(id)) as ItemData
		if item == null or String(item.store) != game.family_of(store) or want.has(id):
			return _no(&"wrong_store")
		want[id] = mini(clampi(int((g as Array)[1]), 0, space.y), int(shelf.get(id, 0)) + game.count(item.id))
		order.append(id)
	var put: int = 0
	for id: Variant in shelf:  # (lowered or taken off: back to the storehouse)
		var back: int = int(shelf[id]) - int(want.get(String(id), 0))
		if back > 0:
			game.add_item(StringName(String(id)), back)
	var fresh: Dictionary = {}
	for id: String in order:
		var more: int = int(want[id]) - int(shelf.get(id, 0))
		if more > 0:
			game.add_item(StringName(id), -more)
			put += more
		if int(want[id]) > 0:
			fresh[id] = int(want[id])
	game.stock[store] = fresh
	game.setups[store] = {"order": order, "qty": want}
	if put > 0:
		game.record(&"stock", put)
	var out := _ok()
	out.data = {"shelf": fresh, "put": put}
	return out


## D668 (the owner: "the goods stay on the list at 0 and the stall sells nothing when all of them are out; in setup, a
## switch letting the seller change the list to restock, on by default, with a short explanation that off, the seller
## keeps the player's list"): set_seller_swap {store, on}; seller_swap {store, out, in, by}: a good on the list sold out
## (none on the shelf, none in the storehouse) gives its place, and its quantity, to another of the store's goods the
## storehouse has, not on the list yet.
func _set_seller_swap(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	if store.is_empty():
		return _no(&"bad_request")
	if bool(r.payload.get("on", true)):
		game.seller_fixed.erase(store)
	else:
		game.seller_fixed[store] = true
	return _ok()


## D1108 (the owner: "the shop can be paused in setup, then the player can pause the shop's selling and stock"):
## set_shop_paused {store, on}. Paused: customers buy nothing there and its sellers put nothing out (here, in
## _helpers_restock and while away); the player's own setup still works, and what is on the shelf stays there.
func _set_shop_paused(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	if store.is_empty():
		return _no(&"bad_request")
	if bool(r.payload.get("on", true)):
		game.shop_paused[store] = true
	else:
		game.shop_paused.erase(store)
	return _ok()


func _seller_swap(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	var out_id := String(r.payload.get("out", ""))
	var in_id := String(r.payload.get("in", ""))
	if game.seller_fixed.has(store) or game.sellers_at(store, true).is_empty():
		return _no(&"bad_request")
	var setup: Dictionary = game.setups.get(store, {})
	var order: Array = setup.get("order", [])
	var qty: Dictionary = setup.get("qty", {})
	var shelf: Dictionary = game.stock.get(store, {})
	var dropped: Array = setup.get("dropped", [])
	if in_id.is_empty():  # (D1215, the owner: "remove the 0 quantity from the list; add it back whenever it is back,
		# except the ones in priority and on sale"): a good sold out, none in the storehouse, off the list, remembered
		if not order.has(out_id) or int(shelf.get(out_id, 0)) > 0 \
				or game.count(StringName(out_id)) - held_for_orders(game, out_id) > 0:  # (D1218: first or on sale alike)
			return _no(&"not_ready")
		order.erase(out_id)
		qty.erase(out_id)
		shelf.erase(out_id)
		if not dropped.has(out_id):
			dropped.append(out_id)
		game.stock[store] = shelf
		game.setups[store] = {"order": order, "qty": qty, "dropped": dropped}
		var gone := _ok()
		gone.data = {"out": out_id, "in": ""}
		return gone
	var item: ItemData = game.items.get(StringName(in_id)) as ItemData
	if order.has(in_id) or item == null or String(item.store) != game.family_of(store):
		return _no(&"bad_request")
	dropped.erase(in_id)  # (D1215: back on the list)
	if out_id.is_empty():  # (D705, the owner: "with staff and the switch on, they fill the list's empty places too")
		var space: Vector2i = room(game, store, game.building_level(&"market", StringName(store), 1))
		if order.size() >= space.x or game.count(item.id) <= 0:
			return _no(&"not_ready")
		order.append(in_id)
		qty[in_id] = space.y
	else:
		if not order.has(out_id):
			return _no(&"bad_request")
		if int(shelf.get(out_id, 0)) > 0 or game.count(StringName(out_id)) - held_for_orders(game, out_id) > 0 \
				or game.count(item.id) <= 0:  # (D1218: none to spare for it)
			return _no(&"not_ready")
		order[order.find(out_id)] = in_id
		qty[in_id] = maxi(1, int(qty.get(out_id, 1)))
		qty.erase(out_id)
		shelf.erase(out_id)
	game.stock[store] = shelf
	game.setups[store] = {"order": order, "qty": qty, "dropped": dropped}
	var out := _ok()
	out.data = {"out": out_id, "in": in_id}
	return out


## The setup a place had at the last market (the "Same as last market" shortcut): [[item, count], ...] in order.
static func last_setup(state: GameState, store: String) -> Array:
	var s: Dictionary = state.last_setups.get(store, state.setups.get(store, {}))
	var out: Array = []
	for id: Variant in s.get("order", []):
		var n: int = int((s.get("qty", {}) as Dictionary).get(String(id), 0))
		if n > 0:
			out.append([String(id), n])
	return out


## A building on an empty lot of the town (game-flow.md section 2): its cost from coins; the lot must be empty, the
## building unlocked and under its limit.
func _build_lot(r: BackendRequest) -> BackendResult:
	var slot := String(r.payload.get("slot", ""))
	var t: TownBuildingData = game.town_types.get(StringName(r.payload.get("type", ""))) as TownBuildingData
	if slot.is_empty() or t == null:
		return _no(&"bad_request")
	if game.lots.has(slot):
		return _no(&"lot_taken")
	if t.unlock_level > game.level:
		return _no(&"locked")
	if t.limit > 0 and game.count_built(t.id) >= t.limit:
		return _no(&"limit")
	if game.coins < t.cost:
		return _no(&"not_enough_coins")
	game.coins -= t.cost
	game.spend("buildings", t.cost)
	game.lots[slot] = String(t.id)
	game.building_levels["market:" + slot] = 1
	game.add_xp(10 + t.cost / 20)
	game.record(&"build")
	game.record(StringName("build_" + String(t.id)))
	game.record(StringName("build_" + ["shop", "home", "attraction"][t.kind]))
	if t.kind == TownBuildingData.Kind.HOME:
		game.next_move_in = mini(game.next_move_in, game.now() + 8)
	return _ok()


## A new resident: a day customer who isn't one yet, while the homes have room.
func _move_in(r: BackendRequest) -> BackendResult:
	var profile := String(r.payload.get("profile", ""))
	if profile.is_empty() or game.residents.has(profile):
		return _no(&"bad_request")
	if game.residents.size() >= game.housing():
		return _no(&"no_room")
	if game.now() < game.next_move_in:
		return _no(&"not_ready")
	game.residents.append(profile)
	game.next_move_in = game.now() + MOVE_IN_SECONDS
	game.add_xp(8)
	game.record(&"resident")
	return _ok()


const MOVE_IN_SECONDS: int = 45


## A block of the big field's land (opens 4 more plots), in order.
## Polish-02 #14 (the owner: "buying one crop plot also buys far-away plots"): the plot bought is the one asked for
## (payload {plot: its ordinal}); it alone opens. Its price is the next step by how many were bought (LAND_BLOCKS).
## (An older payload {block} buys the first plot not bought yet.)
func _buy_land(r: BackendRequest) -> BackendResult:
	var plot: int = int(r.payload.get("plot", first_unbought(game, false)))
	if r.payload.has("block") and int(r.payload.block) != game.farm_land:
		return _no(&"bad_request")
	if plot < OPEN_PLOTS or plot >= FIELD_PLOTS or game.field_bought.has(plot) or game.farm_land >= LAND_BLOCKS.size():
		return _no(&"bad_request")
	var step: Array = LAND_BLOCKS[game.farm_land]
	var cost: int = int(step[0])
	if game.level < int(step[1]):
		return _no(&"locked")
	if game.coins < cost:
		return _no(&"not_enough_coins")
	game.coins -= cost
	game.spend("land", cost)
	game.farm_land += 1
	game.field_bought.append(plot)
	game.add_xp(15)
	var out := _ok()
	out.data = {"plot": plot}
	return out


## The first plot (or paddy) not bought yet, -1 when all are.
static func first_unbought(state: GameState, paddy: bool) -> int:
	if paddy:
		for i: int in range(PADDIES_OPEN, PADDIES_OPEN + PADDY_BLOCKS.size()):
			if not state.paddy_bought.has(i):
				return i
		return -1
	for i: int in range(OPEN_PLOTS, FIELD_PLOTS):
		if not state.field_bought.has(i):
			return i
	return -1


## Demos and tests: the first n plots and m paddies bought (as if bought in order).
static func grant_land(state: GameState, n: int, m: int = 0) -> void:
	for k: int in mini(n, FIELD_PLOTS - OPEN_PLOTS):
		if not state.field_bought.has(OPEN_PLOTS + k):
			state.field_bought.append(OPEN_PLOTS + k)
	state.farm_land = state.field_bought.size()
	for k: int in mini(m, PADDY_BLOCKS.size()):
		if not state.paddy_bought.has(PADDIES_OPEN + k):
			state.paddy_bought.append(PADDIES_OPEN + k)
	state.paddy_land = state.paddy_bought.size()


## D228: the next block of rice paddies.
## #14: the paddy asked for (payload {paddy: its ordinal}) alone; its price by how many were bought.
func _buy_paddy(r: BackendRequest) -> BackendResult:
	var paddy: int = int(r.payload.get("paddy", first_unbought(game, true)))
	if r.payload.has("block") and int(r.payload.block) != game.paddy_land:
		return _no(&"bad_request")
	if paddy < PADDIES_OPEN or paddy >= PADDIES_OPEN + PADDY_BLOCKS.size() or game.paddy_bought.has(paddy) \
			or game.paddy_land >= PADDY_BLOCKS.size():
		return _no(&"bad_request")
	var step: Array = PADDY_BLOCKS[game.paddy_land]
	var cost: int = int(step[0])
	if game.level < int(step[1]):
		return _no(&"locked")
	if game.coins < cost:
		return _no(&"not_enough_coins")
	game.coins -= cost
	game.spend("land", cost)
	game.paddy_land += 1
	game.paddy_bought.append(paddy)
	game.add_xp(15)
	var out := _ok()
	out.data = {"paddy": paddy}
	return out


static func paddy_open(state: GameState, ordinal: int) -> bool:
	# (#14: the first ones, each bought one, and those placed past the fenced ones: D252)
	return ordinal < PADDIES_OPEN or state.paddy_bought.has(ordinal) or ordinal >= PADDIES_OPEN + PADDY_BLOCKS.size()


## The chicken coop or the cow barn, built once.
func _build_farm(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("id", ""))
	if not FARM_BUILD.has(id) or game.farm_built.has(id):
		return _no(&"bad_request")
	if game.level < int(FARM_BUILD[id][1]):
		return _no(&"locked")
	if game.coins < int(FARM_BUILD[id][0]):
		return _no(&"not_enough_coins")
	game.coins -= int(FARM_BUILD[id][0])
	game.spend("buildings", int(FARM_BUILD[id][0]))
	game.farm_built[id] = true
	if ANIMALS.has(id):  # (its first animals arrive hungry)
		var list: Array = []
		list.resize(int(ANIMALS[id].caps[0]))
		list.fill(0)
		game.animals[id] = list
	game.add_xp(20)
	game.record(&"build")
	game.record(StringName("build_" + id))
	return _ok()


# --- the animals, one by one (D97) -------------------------------------------------------------------------------------

## A pen's animals (an older save's built pen gets its first animals, hungry).
static func pen(state: GameState, id: String) -> Array:
	if not state.animals.has(id) and state.farm_built.has(id) and ANIMALS.has(id):
		var list: Array = []
		list.resize(int(ANIMALS[id].caps[0]))
		list.fill(0)
		state.animals[id] = list
	return state.animals.get(id, [])


## An animal: "hungry", "eating" or "ready".
## Can the pond raise `fish` now (its water open)?
static func pond_can_raise(state: GameState, fish: String) -> bool:
	return POND_FISH.has(fish) and (String(POND_FISH[fish][0]).is_empty() or state.waters_open.has(String(POND_FISH[fish][0])))


## What animal i of a pen gives: the pond's fish as it was fed (the current choice while hungry).
static func animal_product(state: GameState, id: String, i: int) -> String:
	if id == "fish_pond":
		return String(state.pond_raising.get(str(i), state.pond_fish))
	return String(ANIMALS[id].product)


## How long animal i of a pen takes (the pond: by its fish).
static func animal_seconds(state: GameState, id: String, i: int) -> int:
	var base: float = float(POND_FISH.get(animal_product(state, id, i), POND_FISH.ayu)[1]) if id == "fish_pond" else float(ANIMALS[id].seconds)
	var friend: float = StaffSkills.ANIMAL_SOONER if (StaffSkills.working(state, "animal_friend", ["animals"]) or StaffSkills.working(state, "gentle_night", ["animals"])) else 1.0  # (D501: Nana)
	return int(round(base / (1.0 + skill_bonus(state, "animal_speed")) / friend))  # (polish-03 #24: the Animals skills)


static func animal_state(state: GameState, id: String, i: int) -> String:
	var list: Array = pen(state, id)
	if i < 0 or i >= list.size() or int(list[i]) == 0:
		return "hungry"
	return "ready" if state.now() >= int(list[i]) else "eating"


## How far an eating animal is (0..1), 1 when ready, -1 when hungry.
static func animal_progress(state: GameState, id: String, i: int) -> float:
	var list: Array = pen(state, id)
	if i < 0 or i >= list.size() or int(list[i]) == 0:
		return -1.0
	var secs: int = animal_seconds(state, id, i)
	return clampf(1.0 - float(int(list[i]) - state.now()) / float(secs), 0.0, 1.0)


static func next_animal_price(state: GameState, id: String) -> int:
	return int(round(float(ANIMALS[id].price) * (1.0 + 0.25 * int(state.animals_bought.get(id, 0))) / 5.0)) * 5


static func pen_capacity(state: GameState, id: String) -> int:
	return int(ANIMALS[id].caps[int(state.pen_size.get(id, 0))])


## Feeds one animal (index) or every hungry one there is feed for (index -1).
func _feed_animal(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("pen", ""))
	if not ANIMALS.has(id) or not game.farm_built.has(id):
		return _no(&"bad_request")
	var spec: Dictionary = ANIMALS[id]
	var list: Array = pen(game, id)
	var index: int = int(r.payload.get("index", -1))
	var fish := String(r.payload.get("fish", game.pond_fish))
	if id == "fish_pond" and not pond_can_raise(game, fish):
		return _no(&"water_closed")
	var fed: int = 0
	var any_hungry: bool = false
	for i: int in list.size():
		if (index >= 0 and i != index) or int(list[i]) != 0:
			continue
		any_hungry = true
		if game.count(StringName(spec.feed)) <= 0:
			break
		game.add_item(StringName(spec.feed), -1)
		if id == "fish_pond":
			game.pond_raising[str(i)] = fish
		list[i] = game.now() + animal_seconds(game, id, i)
		fed += 1
	if not any_hungry:
		return _no(&"not_hungry")
	if fed == 0:
		var no := _no(&"missing_ingredients")
		no.data = {"item": String(spec.feed)}
		return no
	game.record(&"feed", fed)  # (D851, the owner: "Feed all counts as 1 time": each animal fed counts)
	var out := _ok()
	out.data = {"count": fed, "feed": String(spec.feed)}
	return out


## Collects one animal's product (index) or every ready one (index -1); the animal is hungry again.
func _collect_animal(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("pen", ""))
	if not ANIMALS.has(id) or not game.farm_built.has(id):
		return _no(&"bad_request")
	var spec: Dictionary = ANIMALS[id]
	var list: Array = pen(game, id)
	var index: int = int(r.payload.get("index", -1))
	var ready: Array[int] = []
	for i: int in list.size():
		if (index < 0 or i == index) and int(list[i]) != 0 and game.now() >= int(list[i]):
			ready.append(i)
	if ready.is_empty():
		return _no(&"not_ready")
	var n: int = ready.size()  # (11 Dec: the storehouse has no limit)
	var got: Dictionary = {}  # (product -> count: the pond's fish can differ, D242)
	for k: int in n:
		var product: String = animal_product(game, id, ready[k])
		got[product] = int(got.get(product, 0)) + 1
		list[ready[k]] = 0
		game.pond_raising.erase(str(ready[k]))
		game.add_item(StringName(product), 1)
		game.record(&"collect")
		game.record(StringName("make_" + product))
	game.add_xp(int(spec.xp) * n)
	var out := _ok()
	out.data = {"item": String(got.keys()[0]), "count": n, "items": got}
	return out


## D242: the fish the pond raises from now on (each fish fed takes it).
func _set_pond_fish(r: BackendRequest) -> BackendResult:
	var fish := String(r.payload.get("fish", ""))
	if not POND_FISH.has(fish):
		return _no(&"bad_request")
	if not pond_can_raise(game, fish):
		return _no(&"water_closed")
	game.pond_fish = fish
	return _ok()


## One more animal (hungry), up to the pen's size; each costs more than the last.
func _buy_animal(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("pen", ""))
	if not ANIMALS.has(id) or not game.farm_built.has(id):
		return _no(&"bad_request")
	var list: Array = pen(game, id)
	if list.size() >= pen_capacity(game, id):
		return _no(&"pen_full")
	var price: int = next_animal_price(game, id)
	if game.coins < price:
		return _no(&"not_enough_coins")
	game.coins -= price
	game.spend("animals", price)
	list.append(0)
	game.animals_bought[id] = int(game.animals_bought.get(id, 0)) + 1
	game.add_xp(5)
	var out := _ok()
	out.data = {"count": list.size(), "price": price}
	return out


## A bigger pen (room for more animals): coins and a level.
func _expand_pen(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("pen", ""))
	if not ANIMALS.has(id) or not game.farm_built.has(id):
		return _no(&"bad_request")
	var step: int = int(game.pen_size.get(id, 0))
	var next: Dictionary = next_pen_step(game, id)
	if next.is_empty():
		return _no(&"top_level")
	if game.level < int(next.level):
		return _no(&"locked")
	if game.coins < int(next.coins):
		return _no(&"not_enough_coins")
	if not Materials.has_all(game, next.items):
		return _no(&"not_enough_materials")
	Materials.take(game, next.items)
	game.coins -= int(next.coins)
	game.spend("buildings", int(next.coins))
	game.pen_size[id] = step + 1
	game.building_levels["farm:" + id] = mini(3, step + 2)  # (D568: a bigger pen shows its next look, lv2 then lv3)
	game.add_xp(15)
	game.record(&"upgrade")
	var out := _ok()
	out.data = {"capacity": pen_capacity(game, id), "model_level": mini(3, step + 2)}
	return out


## A book's reward (Books, D98): half found, then all found, each once.
func _claim_book(r: BackendRequest) -> BackendResult:
	var book := String(r.payload.get("book", ""))
	var step := String(r.payload.get("step", ""))
	if not Books.BOOKS.has(book) or not step in ["half", "all"]:
		return _no(&"bad_request")
	var key: String = book + ":" + step
	if game.books_claimed.has(key):
		return _no(&"already_claimed")
	var found: int = Books.found(game, book)
	var total: int = Books.pages(game, book).size()
	if found < (total if step == "all" else int(ceil(total / 2.0))):
		return _no(&"not_ready")
	game.books_claimed[key] = true
	var coins: int = Books.HALF_COINS if step == "half" else Books.ALL_COINS
	var fox: int = 0 if step == "half" else Books.ALL_FOX
	game.coins += coins
	game.fox += fox
	game.earn("goals", coins, fox)
	game.add_xp(10 if step == "half" else 30)
	var out := _ok()
	out.data = {"coins": coins, "fox": fox}
	return out


## The farm's cat and dog (D97, Hibi Town's pets): petted once every half hour (a heart, a little XP); the first pat of
## the day brings a gift: seed packets of a crop, a fertilizer, or a few coins (the rules draw it, seeded by the day).
const PETS: Array[String] = ["a04_cat", "a03_shiba"]
const PET_EVERY: int = 1800
## D1051 (the owner: "feeding them again and again: a cooldown for feeding; they say they're hungry when it's ready"):
## a pet eats once every half hour.
const PET_FEED_EVERY: int = 1800


## D1051: seconds until a pet may be petted again / fed again (0: now).
static func pet_pat_left(state: GameState, id: String) -> int:
	return maxi(0, int((state.pets.get(id, {}) as Dictionary).get("petted", 0)) + PET_EVERY - state.now())


static func pet_feed_left(state: GameState, id: String) -> int:
	# ("ate": the last meal the player gave; "fed" also starts when a catch is kept, for its gifts)
	var fed: int = int((state.pets.get(id, {}) as Dictionary).get("ate", 0))
	return maxi(0, fed + PET_FEED_EVERY - state.now()) if fed > 0 else 0


func _pet(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("pet", ""))
	var wild: bool = id.begins_with("wild_") and game.pets.has(id)  # (D513: a pet caught in the woods or on the mountain)
	if not PETS.has(id) and not wild:
		return _no(&"bad_request")
	var p: Dictionary = game.pets.get(id, {"petted": 0, "gift_day": -1, "hearts": 0})
	var left: int = int(p.petted) + PET_EVERY - game.now()
	if left > 0:
		var no := _no(&"too_soon")
		no.data = {"left": left}
		return no
	p["petted"] = game.now()
	p["hearts"] = int(p.hearts) + 1
	game.add_xp(1)
	game.record(&"pet")
	var out := _ok()
	out.data = {"hearts": int(p.hearts)}
	var day: int = game.now() / 86400
	if wild and int(p.gift_day) != day and int(p.get("fed", 0)) + PET_FED_FOR >= game.now():
		# (D513, the owner: "they bring materials to the player randomly": fed lately, the day's first pat brings one)
		p["gift_day"] = day
		var wrng := RandomNumberGenerator.new()
		wrng.seed = hash("gift:%s:%d" % [id, day])
		var item: String = PET_GIFTS[wrng.randi() % PET_GIFTS.size()]
		var n: int = wrng.randi_range(1, 3)
		game.add_item(StringName(item), n)
		out.data["gift"] = {"kind": "item", "item": item, "count": n}
	elif not wild and int(p.gift_day) != day:
		p["gift_day"] = day
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("gift:%s:%d" % [id, day])
		var roll: float = rng.randf()
		if roll < 0.5:
			var crops: Array[String] = []
			for item: ItemData in game.items.values():
				if item.kind == ItemData.Kind.CROP and item.unlock_level <= game.level:
					crops.append(String(item.id))
			crops.sort()
			var crop: String = crops[rng.randi() % crops.size()] if not crops.is_empty() else "daikon"
			game.seeds[crop] = int(game.seeds.get(crop, 0)) + 3
			out.data["gift"] = {"kind": "seeds", "item": crop, "count": 3}
		elif roll < 0.8:
			game.farm_items["fertilizer"] = int(game.farm_items.get("fertilizer", 0)) + 1
			out.data["gift"] = {"kind": "farm_item", "item": "fertilizer", "count": 1}
		else:
			game.coins += 30
			game.earn("gifts", 30)
			out.data["gift"] = {"kind": "coins", "item": "coin", "count": 30}
	game.pets[id] = p
	return out


## D513: a pet fed lately (within PET_FED_FOR) brings a gift with the day's first pat: one of PET_GIFTS.
const PET_FED_FOR: int = 6 * 3600
const PET_GIFTS: Array[String] = ["wood", "bamboo", "stone", "rope", "yomogi", "clay"]


## D513 (the owner: "a pet card: the player has to feed them, pet them"): a caught pet fed one crop from the storehouse.
func _feed_pet(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("pet", ""))
	if not PETS.has(id) and (not id.begins_with("wild_") or not game.pets.has(id)):  # (D1051: the cat and dog eat too)
		return _no(&"bad_request")
	var left: int = pet_feed_left(game, id)  # (D1051: once every half hour)
	if left > 0:
		var no := _no(&"too_soon")
		no.data = {"left": left}
		return no
	var food := StringName(String(r.payload.get("item", "")))
	var item: ItemData = game.items.get(food) as ItemData
	if item == null or item.kind != ItemData.Kind.CROP or game.count(food) < 1:
		return _no(&"no_food")
	game.add_item(food, -1)
	var p: Dictionary = game.pets.get(id, {"petted": 0, "gift_day": -1, "hearts": 0})
	p["fed"] = game.now()
	p["ate"] = game.now()  # (D1051: the feeding cooldown's start)
	p["hearts"] = int(p.get("hearts", 0)) + 1
	game.pets[id] = p
	game.record(&"pet_fed")
	return BackendResult.accept("", {"hearts": int(p.hearts)})


## One of today's tasks claimed (DailyQuests: done, not claimed yet): its coins and XP.
## Polish-02 #10: every finished task claimed together: one request, one id, checked together; one reward card.
func _claim_daily_all(_r: BackendRequest) -> BackendResult:
	var coins: int = 0
	var xp: int = 0
	var n: int = 0
	for q: Variant in (DailyQuests.draw(game).quests as Array):
		if bool(q.claimed) or DailyQuests.have(game, q) < int(q.target):
			continue
		q["claimed"] = true
		coins += int(q.coins)
		xp += int(q.xp)
		n += 1
	if n == 0:
		return _no(&"not_ready")
	game.coins += coins
	game.earn("quests", coins)
	game.add_xp(xp)
	game.record(&"daily", n)
	var out := _ok()
	out.data = {"coins": coins, "xp": xp, "count": n}
	return out


func _claim_daily(r: BackendRequest) -> BackendResult:
	var quests: Array = DailyQuests.draw(game).quests
	var i: int = int(r.payload.get("index", -1))
	if i < 0 or i >= quests.size():
		return _no(&"bad_request")
	var q: Dictionary = quests[i]
	if bool(q.claimed):
		return _no(&"already_claimed")
	if DailyQuests.have(game, q) < int(q.target):
		return _no(&"not_ready")
	q["claimed"] = true
	game.coins += int(q.coins)
	game.earn("quests", int(q.coins))
	game.add_xp(int(q.xp))
	game.record(&"daily")
	var out := _ok()
	out.data = {"coins": int(q.coins), "xp": int(q.xp)}
	return out


## Is a field (its place among the big field's plots, 0-based) open to plant?
static func plot_open(state: GameState, ordinal: int) -> bool:
	# (#14: the first ones, each bought one, and plots placed past the field: D252)
	return ordinal < OPEN_PLOTS or state.field_bought.has(ordinal) or ordinal >= all_plots()


## How many plots of the field are open: the first ones, and each piece of land bought.
static func open_plots(state: GameState) -> int:
	return OPEN_PLOTS + state.field_bought.filter(func(o: Variant) -> bool: return int(o) >= OPEN_PLOTS).size()


## Every plot of the field (open or not).
static func all_plots() -> int:
	var n: int = OPEN_PLOTS
	for b: Array in LAND_BLOCKS:
		n += int(b[2])
	return n


## The story moves on once every goal of the chapter is claimed.
## D870 (the owner: "chapter 13 opens only when the player reaches level 10; then keep showing the challenges and the
## chapters, the player switching any time"): the Town level a chapter waits for (the island's chapters: the island's
## level), and from which chapter's end the day's challenges are open (marked -2 in story_seen, kept).
const CHAPTER_LEVELS: Dictionary = {13: 8, 14: 9, 15: 10, 16: 10, 17: 10, 18: 10}  # (polish-05 §2, D1245: the mountain path 8, the open sea 9, Grandmother's lantern 10, the island's chapters after)  # (D939: the island sooner)  # (D926: each island chapter, its first place's level)
const CHALLENGES_AFTER: int = 12


static func chapter_level(n: int) -> int:
	return int(CHAPTER_LEVELS.get(n, 0))


## Whether the day's challenges are open: the story over, the first twelve chapters done, or past them.
static func challenges_open(state: GameState) -> bool:
	return state.story_seen.has(-1) or state.story_seen.has(-2) or state.chapter > CHALLENGES_AFTER


## D1099 (the owner: "a button to collect the reward pack here: no need to wait for chapter 13"): every goal of the
## chapter claimed: its pack waits to be opened at once, though the next chapter waits for its Town level (before, it
## was marked only on the way into the next one, so chapter 12's waited for level 10).
func _chapter_done(_r: BackendRequest) -> BackendResult:
	if not _chapter_goals_done():
		return _no(&"not_ready")
	if not game.chapter_packs.has(str(game.chapter)):
		game.chapter_packs[str(game.chapter)] = "waiting"
	return _ok()


func _chapter_goals_done() -> bool:
	for file: String in ResourceLoader.list_directory("res://data/goals"):
		var g := load("res://data/goals".path_join(file)) as GoalData
		if g != null and g.chapter == game.chapter and not game.goals_done.has(String(g.id)):
			return false
	return true


## D1309 (the owner: "the end game modal, reward"): the story's end (the last chapter, every goal done) has its own
## card: the journey in numbers and a reward, once.
const ENDING_COINS: int = 20000
const ENDING_KOKORO: int = 200
const ENDING_XP: int = 2000


static func story_over(state: GameState) -> bool:
	if ResourceLoader.exists("res://data/story/chapter_%d.tres" % (state.chapter + 1)):
		return false
	for file: String in ResourceLoader.list_directory("res://data/goals"):
		var g := load("res://data/goals".path_join(file)) as GoalData
		if g != null and g.chapter == state.chapter and not state.goals_done.has(String(g.id)):
			return false
	return true


static func ending_claimed(state: GameState) -> bool:
	return int(state.lifetime.get("ending", 0)) > 0


## The journey in numbers, for the ending card.
static func journey(game: GameState) -> Dictionary:
	var lt: Dictionary = game.lifetime
	return {"days": game_day(game.now()) + 1, "level": game.level, "met": game.met.size(),
		"sold": int(lt.get("sell", 0)) + int(lt.get("sell_night", 0)), "orders": int(lt.get("order", 0)),
		"harvest": int(lt.get("harvest", 0)), "fish": int(lt.get("fish", 0)), "talks": int(lt.get("talk", 0)),
		"thieves": int(lt.get("thief_caught", 0)) + int(lt.get("thief_caught_by_guard", 0))}


func _ending_claim(_r: BackendRequest) -> BackendResult:
	if not story_over(game):
		return _no(&"not_ready")
	if ending_claimed(game):
		return _no(&"already_claimed")
	game.record(&"ending")
	game.coins += ENDING_COINS
	game.fox += ENDING_KOKORO
	game.earn("story", ENDING_COINS, ENDING_KOKORO)
	game.add_xp(ENDING_XP)
	if not game.story_seen.has(-1):
		game.story_seen.append(-1)
	game.notify()
	return BackendResult.accept("", {"coins": ENDING_COINS, "kokoro": ENDING_KOKORO, "xp": ENDING_XP, "journey": journey(game)})


func _next_chapter(_r: BackendRequest) -> BackendResult:
	if not _chapter_goals_done():
		return _no(&"not_ready")
	if game.chapter >= CHALLENGES_AFTER and not game.story_seen.has(-2):
		game.story_seen.append(-2)  # (D870: the challenges open, for good)
	if not game.chapter_packs.has(str(game.chapter)):  # (D997: every goal done: the chapter's pack waits to be opened)
		game.chapter_packs[str(game.chapter)] = "waiting"
	if not ResourceLoader.exists("res://data/story/chapter_%d.tres" % (game.chapter + 1)):
		return _no(&"story_done")
	if game.level < chapter_level(game.chapter + 1):
		game.notify()
		return _no(&"locked")
	game.chapter += 1
	game.add_xp(25)
	var out := _ok()
	out.data = {"gift": _chapter_gift()}
	return out


## D1022 (the owner, on chapter 4's "Craft something at the craft table": "put 8 wood in the player's storehouse so they
## can do it with no need to go to the forest"): a chapter's starting gift, given once (when it starts, or, for a save
## already in it, by chapter_gift).
const CHAPTER_GIFTS: Dictionary = {4: {"wood": 8}}


func _chapter_gift() -> Dictionary:
	var gift: Dictionary = CHAPTER_GIFTS.get(game.chapter, {})
	if gift.is_empty() or game.chapter_gifts.has(game.chapter):
		return {}
	game.chapter_gifts.append(game.chapter)
	for id: Variant in gift:
		game.add_item(StringName(String(id)), int(gift[id]))
	game.notify()
	return gift


## D1022: chapter_gift {}: the chapter now's gift, if it wasn't given (a save already in it).
func _chapter_gift_request(_r: BackendRequest) -> BackendResult:
	var out := _ok()
	out.data = {"gift": _chapter_gift()}
	return out


## A resident's request given from the storehouse: their reward, one more heart (10 at most); at 10 hearts their gift
## (D1220: once, as a customer's).


func _give_request(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("resident", ""))
	if not game.requests.has(who):
		return _no(&"bad_request")
	var ask: Dictionary = game.requests[who]
	if game.count(StringName(ask.item)) < request_still(ask):  # (D1223: what is filled is in it already)
		return _no(&"missing_ingredients")
	game.add_item(StringName(ask.item), -request_still(ask))
	game.requests.erase(who)
	game.coins += int(ask.coins)
	game.earn("requests", int(ask.coins))
	game.tally("hearts_won")
	game.record(StringName("request_done_" + who))  # (D1184: a request delivered: a step to the collection)
	var up: Dictionary = _heart_up(who, "request" + str(game.now()))  # (D1220: full once, for good; the gift once)
	game.add_xp(6 + int(ask.count) * 2)
	game.record(&"request")
	var out := _ok()
	out.data = {"coins": int(ask.coins), "hearts": int(up.hearts), "gift": not (up.gift as Dictionary).is_empty(),
		"heart_gift": up.gift, "who": who}
	return out


## D1184 (the owner: "a customer counts in the collection once the player has talked to them, delivered their request
## and filled their hearts"): a talk with a customer (the chat). Counted in `lifetime` (talked_<who>); the first ever
## talk with someone a little experience.
## D1293 (the owner: "talking to customers earns XP too"): the first talk with someone 10 XP and counts for the "talk"
## goals (Talk to 3 customers, chapter 3); a talk again 2 XP, once a game day for each customer.
const TALK_XP: int = 10
const TALK_XP_AGAIN: int = 2


func _talk_customer(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	if profile_of(who) == null:  # (D1220, the owner: "I talked to her but it doesn't show Talked": the island's too)
		return _no(&"bad_request")
	var first: bool = int(game.lifetime.get("talked_" + who, 0)) == 0
	game.record(StringName("talked_" + who))
	# (D1194, the owner: "a customer only shows their order once the player has talked with them"): told now
	var told: bool = false
	for book: Dictionary in [game.offers, game.requests]:
		if book.has(who) and not bool((book[who] as Dictionary).get("told", true)):
			book[who]["told"] = true
			told = true
	var xp: int = 0
	var talked_today: Array = game.today.get("talked", []) as Array
	if first:
		xp = TALK_XP
		game.record(&"talk")
	elif not talked_today.has(who):
		xp = TALK_XP_AGAIN
	if not talked_today.has(who):
		talked_today.append(who)
		game.today["talked"] = talked_today
	if xp > 0:
		game.add_xp(xp)
	var out := _ok()
	out.data = {"who": who, "first": first, "told": told, "xp": xp}
	return out


# --- building the market on its grid (D75, game-flow.md section 9) -----------------------------------------------------

const MARKET_TERRAIN: String = "res://data/terrain/market_world.tres"
var _grid: MarketGrid = null


## The grid as the game has it now (the fixed cells once, the pieces from the save each time).
func market_grid() -> MarketGrid:
	if _grid == null:
		_grid = MarketGrid.new(load(MARKET_TERRAIN) as WorldTerrain)
	_grid.clear_pieces()
	_grid.owned = game.land_plots
	_grid.waters = game.water_plots  # (D619; D640: the parts bought)
	for p: Variant in game.market_pieces:
		var d: BuildPieceData = MarketGrid.piece_data(StringName(p.id))
		if d != null:
			_grid.add(String(p.uid), d, Vector2i(int(p.x), int(p.z)), int(p.turn), bool(p.get("bp", false)),
				String(p.get("on", "")), String(p.get("surface", "")), int(p.get("q", -1)))
	return _grid


## Polish-01 item 39: the pieces sitting on a host move and turn with it (each keeps its place on the host).
func _carry_riders(host: String, hd: BuildPieceData, from: Vector2i, from_turn: int, to: Vector2i, to_turn: int) -> void:
	var quarter: int = posmod(to_turn - from_turn, 4)
	var old_centre: Vector2 = Vector2(from) + Vector2(hd.turned_size(from_turn)) / 2.0
	var new_centre: Vector2 = Vector2(to) + Vector2(hd.turned_size(to_turn)) / 2.0
	for q: Variant in game.market_pieces:
		if String((q as Dictionary).get("on", "")) != host:
			continue
		var v: Vector2 = Vector2(int(q.x), int(q.z)) + Vector2(0.5, 0.5) - old_centre
		for k: int in quarter:
			v = Vector2(-v.y, v.x)
		var cell: Vector2 = new_centre + v - Vector2(0.5, 0.5)
		q.x = int(round(cell.x))
		q.z = int(round(cell.y))
		q.turn = posmod(int(q.turn) + quarter, 4)


## Polish-01 item 39: the pieces sitting on a host go to storage (a blueprint just goes).
func _store_riders(host: String) -> void:
	for q: Variant in game.market_pieces.duplicate():
		if String((q as Dictionary).get("on", "")) == host:
			game.market_pieces.erase(q)
			if not bool(q.get("bp", false)):
				game.build_inventory[String(q.id)] = int(game.build_inventory.get(String(q.id), 0)) + 1


func _find_piece(uid: String) -> Dictionary:
	return find_piece(game, uid)


## A market piece's saved entry by its uid ({} if none).
static func find_piece(state: GameState, uid: String) -> Dictionary:
	for p: Variant in state.market_pieces:
		if String(p.uid) == uid:
			return p
	return {}


## Keeps the town's buildings (shops that sell, homes) in step with the built (not blueprint) pieces.
func _sync_lots() -> void:
	var lots: Dictionary = {}
	for p: Variant in game.market_pieces:
		var d: BuildPieceData = MarketGrid.piece_data(StringName(p.id))
		if d != null and d.town != &"" and not bool(p.get("bp", false)):
			lots[String(p.uid)] = String(d.town)
	game.lots = lots
	# D526 (the owner: "when the home is put back, its citizens move out"): more residents than homes hold: the last to
	# come move out (told by GamePlay from `moved_out`)
	while game.residents.size() > game.housing():
		var gone: String = String(game.residents.pop_back())
		game.moved_out.append(gone)
		if game.requests.has(gone):
			OrderRules.give_back(game, game.requests[gone])  # (D1223: what was filled comes back)
		game.requests.erase(gone)


## A piece on the grid: from the inventory for free, or bought; a blueprint costs nothing until built.
func _place_piece(r: BackendRequest) -> BackendResult:
	var d: BuildPieceData = MarketGrid.piece_data(StringName(r.payload.get("id", "")))
	if d == null or d.fixed:
		return _no(&"bad_request")
	if d.unlock_level > game.level:
		return _no(&"locked")
	if not d.needs_water.is_empty() and not game.waters_open.has(d.needs_water):
		return _no(&"water_closed")
	var at := Vector2i(int(r.payload.get("x", 0)), int(r.payload.get("z", 0)))
	var turn: int = posmod(int(r.payload.get("turn", 0)), 4)
	var blueprint: bool = bool(r.payload.get("blueprint", false))
	var grid: MarketGrid = market_grid()
	var q: int = grid.free_quarter(d, at, turn, "", clampi(int(r.payload.get("q", -1)), -1, 3))  # (D297: a quarter of the cell)
	var spot: Dictionary = grid.place_check(d, at, turn, "", q)  # (polish-01 item 39: or sitting on a host)
	var why: StringName = spot.why
	var route: Array[Vector2i] = []
	var replaced: Dictionary = {}
	if why == &"occupied":  # (polish-02 #3: a ground tile painted over another: the old one back to storage)
		var old_uid: String = grid.ground_to_replace(d, at, turn)
		if not old_uid.is_empty():
			replaced = _find_piece(old_uid)
			why = &""
	if why == &"no_path":  # (placed freely: a free dirt path is laid from its front to the road, when there's a way)
		route = grid.route_to_road(d, at, turn, ROUTE_REACH, "", q)
		why = &""
	if why != &"":
		return _no(why)
	var paid: int = 0
	if not blueprint:
		if int(game.build_inventory.get(String(d.id), 0)) > 0:
			game.build_inventory[String(d.id)] = int(game.build_inventory[String(d.id)]) - 1
			if int(game.build_inventory[String(d.id)]) <= 0:
				game.build_inventory.erase(String(d.id))
		elif bool(r.payload.get("owned_only", false)):
			return _no(&"none_owned")  # (polish-03 #5: build mode places only what the player has; the shop fills a cart)
		elif game.coins >= d.cost:
			game.coins -= d.cost
			game.spend("decorations" if d.category == BuildPieceData.Category.DECORATION else "buildings", d.cost)
			paid = d.cost
		else:
			return _no(&"not_enough_coins")
	if not replaced.is_empty():
		game.market_pieces.erase(replaced)
		if not bool(replaced.get("bp", false)):
			game.build_inventory[String(replaced.id)] = int(game.build_inventory.get(String(replaced.id), 0)) + 1
	var uid := "p%d" % game.next_uid
	game.next_uid += 1
	var entry: Dictionary = {"uid": uid, "id": String(d.id), "x": at.x, "z": at.y, "turn": turn, "bp": blueprint, "paid": paid}
	_keep_offset(entry, r.payload)  # (D576)
	if not String(spot.get("host", "")).is_empty():
		entry["on"] = String(spot.host)
		entry["surface"] = String(spot.surface)
	elif q >= 0:
		entry["q"] = q
	if blueprint and bool(r.payload.get("cart", false)):
		entry["cart"] = true  # (polish-03 #5: from the build session's cart, unpaid until Done; drawn as it will be)
	game.market_pieces.append(entry)
	_lift_paths_under(d, at, turn, q, uid)  # (D1024: no path left under it)
	var laid: Array = _lay_path(route, uid)
	_sync_lots()
	if not blueprint:
		_record_built(d)
	var out := _ok()
	out.data = {"uid": uid, "path": laid}
	if not replaced.is_empty():
		out.data["replaced"] = {"id": String(replaced.id), "x": int(replaced.x), "z": int(replaced.z), "turn": int(replaced.turn)}
	return out


## The free dirt path to a building placed away from the paths (its cells; each piece can be moved or stored later).
## `for_uid`: the building it was laid for (undoing that building takes its path away too).
## D605 (the owner: "moving a stall, store, home or restaurant should take its path away too"): the dirt path laid to
## the road for `for_uid` goes (when it moves, is put back or sold); a move lays a new one if it needs one.
func _drop_laid_path(for_uid: String) -> void:
	for q: Variant in game.market_pieces.duplicate():
		if String((q as Dictionary).get("laid_for", "")) == for_uid:
			game.market_pieces.erase(q)


## D1024 (the owner: "the auto tiles should not go under the building: round it"): a building set down where path tiles
## are (free placement lets it, D576) lifts them: off the grid; a free one laid for another building just goes, one the
## player placed goes back to the build inventory. Its own path is then laid round it, to the road.
func _lift_paths_under(d: BuildPieceData, at: Vector2i, turn: int, q: int, uid: String) -> void:
	if d.ground or d.walkable or d.bridge:
		return
	if q >= 0 or d.is_small():  # (D1049: a lantern or toro by a path stands on its edge: the path stays (D300))
		return
	var grid: MarketGrid = market_grid()
	if grid == null:
		return
	var cells: Dictionary = {}
	for c: Vector2i in grid.cells_of(d, at, turn, q):
		cells[c] = true
	for piece: Variant in game.market_pieces.duplicate():
		var pe: Dictionary = piece
		if String(pe.uid) == uid:
			continue
		var pd: BuildPieceData = MarketGrid.piece_data(StringName(String(pe.id)))
		if pd == null or not pd.ground or not pd.walkable:
			continue
		var under: bool = false
		for c: Vector2i in grid.cells_of(pd, Vector2i(int(pe.x), int(pe.z)), int(pe.turn)):
			under = under or cells.has(c)
		if not under:
			continue
		game.market_pieces.erase(pe)
		grid.remove(String(pe.uid))
		if String(pe.get("laid_for", "")).is_empty() and not bool(pe.get("bp", false)):
			game.build_inventory[String(pe.id)] = int(game.build_inventory.get(String(pe.id), 0)) + 1


func _lay_path(route: Array[Vector2i], for_uid: String = "") -> Array:
	var laid: Array = []
	for c: Vector2i in route:
		var uid := "p%d" % game.next_uid
		game.next_uid += 1
		game.market_pieces.append({"uid": uid, "id": "dirt_path", "x": c.x, "z": c.y, "turn": 0, "bp": false, "paid": 0, "laid_for": for_uid})
		laid.append(uid)
	return laid


## D520 (the owner: "'Build 3 attractions': not clear which object; I put a shrine and it doesn't count"): the
## market's attractions, the places people come to enjoy: these pieces, and the town buildings of the attraction kind
## (the charm, fortune, fans, goldfish, mask, lantern, pottery and sake stalls, the izakaya, the bathhouse).
const ATTRACTION_PIECES: Array[String] = ["inari_shrine", "decor_shrine_mini_a", "bathhouse", "inn", "rest_pavilion",
	"decor_koi_pond_a", "decor_well", "decor_jizo_statue_a"]


static func is_attraction(state: GameState, d: BuildPieceData) -> bool:
	if d == null:
		return false
	if ATTRACTION_PIECES.has(String(d.id)):
		return true
	var t: TownBuildingData = state.town_types.get(d.town) as TownBuildingData if state != null and d.town != &"" else null
	return t != null and t.kind == TownBuildingData.Kind.ATTRACTION


func _record_built(d: BuildPieceData) -> void:
	game.add_xp(2 + d.cost / 25)
	game.record(&"build")
	game.record(StringName("place_" + String(d.id)))  # (polish-03 #37: the Decorations book)
	if d.town != &"":
		var t: TownBuildingData = game.town_types.get(d.town) as TownBuildingData
		game.record(StringName("build_" + String(d.town)))
		if t != null:
			game.record(StringName("build_" + ["shop", "home", "attraction"][t.kind]))
			if t.kind == TownBuildingData.Kind.HOME:
				game.next_move_in = mini(game.next_move_in, game.now())  # (D522: someone moves in at once)
	var town_t: TownBuildingData = game.town_types.get(d.town) as TownBuildingData if d.town != &"" else null
	if ATTRACTION_PIECES.has(String(d.id)) and (town_t == null or town_t.kind != TownBuildingData.Kind.ATTRACTION):
		game.record(&"build_attraction")  # (D520: a shrine, the inn, a koi pond… counts)
	if d.category == BuildPieceData.Category.DECORATION:
		game.record(&"place_decor")
		if String(d.id).contains("lantern") or String(d.id).contains("andon") or String(d.id).contains("toro"):
			game.record(&"place_lantern")


## Moving and turning are free (game-flow.md 9.3).
func _move_piece(r: BackendRequest) -> BackendResult:
	var p: Dictionary = _find_piece(String(r.payload.get("uid", "")))
	if p.is_empty():
		return _no(&"bad_request")
	var d: BuildPieceData = MarketGrid.piece_data(StringName(p.id))
	if d == null or d.fixed:
		return _no(&"fixed")
	var at := Vector2i(int(r.payload.get("x", 0)), int(r.payload.get("z", 0)))
	var turn: int = posmod(int(r.payload.get("turn", 0)), 4)
	var old_path: Array = game.market_pieces.filter(func(piece: Variant) -> bool:
		return String((piece as Dictionary).get("laid_for", "")) == String(p.uid))
	_drop_laid_path(String(p.uid))  # (D605: its old path goes; a new one is laid below when it needs one)
	var grid: MarketGrid = market_grid()
	var q: int = grid.free_quarter(d, at, turn, String(p.uid), clampi(int(r.payload.get("q", -1)), -1, 3))
	var spot: Dictionary = grid.place_check(d, at, turn, String(p.uid), q)  # (polish-01 item 39)
	var why: StringName = spot.why
	var route: Array[Vector2i] = []
	if why == &"no_path":
		route = grid.route_to_road(d, at, turn, ROUTE_REACH, String(p.uid), q)
		why = &""
	if why != &"":
		game.market_pieces.append_array(old_path)  # (refused: it stays, and so does its path)
		return _no(why)
	var from := Vector2i(int(p.x), int(p.z))
	var from_turn: int = int(p.turn)
	p.x = at.x
	p.z = at.y
	p.turn = turn
	_keep_offset(p, r.payload)  # (D576: exactly where the mouse set it down)
	p.erase("on")
	p.erase("surface")
	p.erase("q")
	if not String(spot.get("host", "")).is_empty():
		p["on"] = String(spot.host)
		p["surface"] = String(spot.surface)
	elif q >= 0:
		p["q"] = q
	_carry_riders(String(p.uid), d, from, from_turn, at, turn)
	_lift_paths_under(d, at, turn, q, String(p.uid))  # (D1024: no path left under it)
	var out := _ok()
	out.data = {"path": _lay_path(route, String(p.uid))}
	return out


## Stored into the inventory, free (a blueprint just goes away).
## D526 (the owner: "a home with 3 places: 3 citizens move in at once, line up and say hi"): a home just built
## welcomes its newcomers together: `welcome_home` {home: uid, profiles: [ids]}: as many as it holds (and the town has
## room for), once per home.
func _welcome_home(r: BackendRequest) -> BackendResult:
	var uid := String(r.payload.get("home", ""))
	var p: Dictionary = _find_piece(uid)
	if p.is_empty() or bool(p.get("bp", false)) or game.welcomed.has(uid):
		return _no(&"bad_request")
	var d: BuildPieceData = MarketGrid.piece_data(StringName(p.id))
	var t: TownBuildingData = game.town_types.get(d.town) as TownBuildingData if d != null and d.town != &"" else null
	if t == null or t.kind != TownBuildingData.Kind.HOME:
		return _no(&"bad_request")
	var holds: int = t.residents_at(game.building_level(&"market", StringName(uid), 1))
	var came: Array = []
	for id: Variant in r.payload.get("profiles", []):
		if came.size() >= holds or game.residents.size() >= game.housing():
			break
		if game.residents.has(String(id)) or came.has(String(id)):
			continue
		game.residents.append(String(id))
		came.append(String(id))
		game.add_xp(8)
		game.record(&"resident")
	game.welcomed[uid] = true
	game.next_move_in = game.now() + MOVE_IN_SECONDS
	var out := _ok()
	out.data = {"came": came}
	return out


func _store_piece(r: BackendRequest) -> BackendResult:
	var p: Dictionary = _find_piece(String(r.payload.get("uid", "")))
	if p.is_empty():
		return _no(&"bad_request")
	var d: BuildPieceData = MarketGrid.piece_data(StringName(p.id))
	if d == null or d.fixed:
		return _no(&"fixed")
	_store_riders(String(p.uid))  # (polish-01 item 39: what sits on it goes to storage first)
	game.market_pieces.erase(p)
	_drop_laid_path(String(p.uid))  # (D605)
	if not bool(p.get("bp", false)):
		game.build_inventory[String(d.id)] = int(game.build_inventory.get(String(d.id), 0)) + 1
	_sync_lots()
	return _ok()


## Polish-01 item 18 (the owner: "a Rush action: finish any timer now; pay with coins or night customers' tips
## (心付け); the price scales with the time left; a confirmation; a request and a validated result"): a growing crop, a
## workshop's job being made (the jobs behind it move up by the time saved) or an eating animal, done now.
##   rush {kind: "field" | "craft" | "animal", key (field key, workshop id, or "pen:index"), pay: "coins" | "kokorozuke"}
const RUSH_COINS_PER_MINUTE: float = 6.0
const RUSH_SECONDS_PER_KOKOROZUKE: int = 300


## Seconds left on a timer (0 when done or none): kind, key as for rush.
static func rush_left(state: GameState, kind: String, key: String) -> int:
	match kind:
		"field":
			if not state.fields.has(key):
				return 0
			var crop: ItemData = state.items.get(StringName(state.fields[key].crop)) as ItemData
			return maxi(0, int(ceil((1.0 - growth(state, key)) * float(crop.grow_seconds if crop != null else 0))))
		"craft":
			if not state.crafting.has(key):
				return 0
			var job: Dictionary = state.crafting[key]
			return maxi(0, int(job.start) + int(job.seconds) - state.now())
		"animal":
			var id: String = key.get_slice(":", 0)
			var i: int = int(key.get_slice(":", 1))
			var list: Array = pen(state, id)
			if i < 0 or i >= list.size() or int(list[i]) == 0:
				return 0
			return maxi(0, int(list[i]) - state.now())
		"tree":  # (D499, the owner: "everything on the farm can be rushed, even trees": its next fruit)
			var g: float = fruit_progress(state, key)
			if g < 0.0 or g >= 1.0 or (state.orchard[key] as Dictionary).has("care"):
				return 0
			var o: Dictionary = state.orchard[key]
			var t: TreeData = state.tree_types.get(StringName(o.tree)) as TreeData
			if t == null:
				return 0
			var picked: bool = int(o.get("picked_at", 0)) > 0
			var need: float = 8.0 if state.quick() else float(t.regrow_seconds if picked else t.first_seconds) / (1.0 + skill_bonus(state, "fruit_speed"))
			if (StaffSkills.working(state, "tree_talker", ["orchard"]) or StaffSkills.working(state, "trees_listen", ["orchard"])):
				need /= StaffSkills.TREE_SOONER
			return maxi(1, int(ceil((1.0 - g) * need)))
		"job":  # (polish-04 #19: any making place of a factory: "<workshop>#<place>")
			var jobs: Array = _jobs(state, key.get_slice("#", 0))
			var j: int = int(key.get_slice("#", 1))
			if j < 0 or j >= jobs.size():
				return 0
			return maxi(0, int(jobs[j].start) + int(jobs[j].seconds) - state.now())
	return 0


## What rushing costs now: [coins, kokorozuke] (0, 0 when there is nothing to rush).
static func rush_price(state: GameState, kind: String, key: String) -> Vector2i:
	var left: int = rush_left(state, kind, key)
	if left <= 0:
		return Vector2i.ZERO
	var off: float = 1.0 - minf(0.5, skill_bonus(state, "rush_discount"))  # (polish-04 #40: the rush skills, at most half)
	return Vector2i(maxi(1, int(ceil(float(left) / 60.0 * RUSH_COINS_PER_MINUTE * off))), maxi(1, int(ceil(float(left) / float(RUSH_SECONDS_PER_KOKOROZUKE) * off))))


func _rush(r: BackendRequest) -> BackendResult:
	var kind := String(r.payload.get("kind", ""))
	var key := String(r.payload.get("key", ""))
	var pay := String(r.payload.get("pay", "coins"))
	var left: int = rush_left(game, kind, key)
	if left <= 0:
		return _no(&"not_ready")
	var price: Vector2i = rush_price(game, kind, key)
	var by := String(r.payload.get("by", ""))
	if not by.is_empty() and kind == "craft" and factory_paused(game, key):
		return _no(&"paused")  # (D1363)
	if not by.is_empty():  # (D499: the order keeper, allowed to)
		if not game.staff.has(by) or not bool((game.staff[by] as Dictionary).get("rush", true)):
			return _no(&"not_allowed")
		# (D1187, the owner: "no limit for the order keeper and the gatherer, as long as the player has coins and night
		# coins; with neither they just wait"): no cap; coins, else kokorozuke (the rush's own kokorozuke price)
		var s: Dictionary = game.staff[by]
		if game.coins >= price.x:
			pay = "coins"
		elif game.kokorozuke >= price.y:
			pay = "kokorozuke"
		else:
			return _no(&"not_enough_coins")
		var rl: Array = s.get("rush_log", [])
		rl.append([game.now(), price.x if pay == "coins" else 0])
		s["rush_log"] = rl.slice(-40)
	if pay == "kokorozuke":
		if game.kokorozuke < price.y:
			return _no(&"not_enough_fox")
		game.kokorozuke -= price.y
	else:
		if game.coins < price.x:
			return _no(&"not_enough_coins")
		game.coins -= price.x
		game.spend("rush", price.x)
	match kind:
		"field":
			game.fields[key]["planted_at"] = int(game.fields[key].planted_at) - left - 1
		"craft":
			game.crafting[key]["start"] = int(game.crafting[key].start) - left  # (#8: only this one: the others run on their own)
		"animal":
			var list: Array = pen(game, key.get_slice(":", 0))
			list[int(key.get_slice(":", 1))] = game.now()
		"tree":  # (D499: its fruit ripe now)
			var o: Dictionary = game.orchard[key]
			if int(o.get("picked_at", 0)) > 0:
				o["picked_at"] = int(o.picked_at) - left - 1
			else:
				o["planted_at"] = int(o.planted_at) - left - 1
		"job":
			var ws: String = key.get_slice("#", 0)
			var all: Array = _jobs(game, ws)
			var j: int = int(key.get_slice("#", 1))
			all[j]["start"] = int(all[j].start) - left
			_set_jobs(ws, all)
	game.record(&"rush")
	if kind == "field":  # (D625: the chapter's "Rush the growing tea" and "Rush the green tea being made")
		game.record(&"rush_field")
	elif kind in ["craft", "job"]:
		game.record(&"rush_make")
	var out := _ok()
	out.data = {"seconds": left}
	return out


## D850 (the owner: "a rush button for the animals too, and a rush all"): every animal of a pen still eating, made
## ready now, for the sum of their rush prices, in coins or kokorozuke. payload: {pen, pay}
static func pen_rush_price(state: GameState, id: String) -> Vector2i:
	var total := Vector2i.ZERO
	for i: int in pen(state, id).size():
		if animal_state(state, id, i) == "eating":
			total += rush_price(state, "animal", "%s:%d" % [id, i])
	return total


## D863 (the owner: "a rush all button in the factories too"): every job of a factory still being made, done now, for
## the sum of their rush prices. payload: {workshop, pay}
static func factory_rush_price(state: GameState, ws: String) -> Vector2i:
	var total := Vector2i.ZERO
	for j: int in _jobs(state, ws).size():
		total += rush_price(state, "job", "%s#%d" % [ws, j])
	return total


func _rush_factory(r: BackendRequest) -> BackendResult:
	var ws := String(r.payload.get("workshop", ""))
	var pay := String(r.payload.get("pay", "coins"))
	var price: Vector2i = factory_rush_price(game, ws)
	if price == Vector2i.ZERO:
		return _no(&"not_ready")
	if pay == "kokorozuke":
		if game.kokorozuke < price.y:
			return _no(&"not_enough_fox")
		game.kokorozuke -= price.y
	else:
		if game.coins < price.x:
			return _no(&"not_enough_coins")
		game.coins -= price.x
		game.spend("rush", price.x)
	var all: Array = _jobs(game, ws)
	var n: int = 0
	for j: int in all.size():
		var left: int = int(all[j].start) + int(all[j].seconds) - game.now()
		if left > 0:
			all[j]["start"] = int(all[j].start) - left
			n += 1
	_set_jobs(ws, all)
	game.record(&"rush")
	game.record(&"rush_make")
	var out := _ok()
	out.data = {"count": n}
	return out


func _rush_pen(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("pen", ""))
	var pay := String(r.payload.get("pay", "coins"))
	if not ANIMALS.has(id):
		return _no(&"bad_request")
	var price: Vector2i = pen_rush_price(game, id)
	if price == Vector2i.ZERO:
		return _no(&"not_ready")
	if pay == "kokorozuke":
		if game.kokorozuke < price.y:
			return _no(&"not_enough_fox")
		game.kokorozuke -= price.y
	else:
		if game.coins < price.x:
			return _no(&"not_enough_coins")
		game.coins -= price.x
		game.spend("rush", price.x)
	var list: Array = pen(game, id)
	var n: int = 0
	for i: int in list.size():
		if animal_state(game, id, i) == "eating":
			list[i] = game.now()
			n += 1
	game.record(&"rush")
	var out := _ok()
	out.data = {"count": n, "coins": price.x if pay != "kokorozuke" else 0}
	return out


## Polish-01 item 16 (the owner: "resell stalls for 50% of their price, with confirmation"): a placed piece sold back
## for half its price (a blueprint, never paid, gives nothing and is just removed); a stall's goods go back to the
## storehouse first. payload: {uid}
const RESELL_SHARE: float = 0.5


func _sell_piece(r: BackendRequest) -> BackendResult:
	var p: Dictionary = _find_piece(String(r.payload.get("uid", "")))
	if p.is_empty():
		return _no(&"bad_request")
	var d: BuildPieceData = MarketGrid.piece_data(StringName(p.id))
	if d == null or d.fixed:
		return _no(&"fixed")
	var uid := String(p.uid)
	_store_riders(uid)  # (polish-01 item 39: what sits on it goes to storage first)
	for item: Variant in (game.stock.get(uid, {}) as Dictionary):
		game.add_item(StringName(String(item)), int(game.stock[uid][item]))
	game.stock.erase(uid)
	game.market_pieces.erase(p)
	_drop_laid_path(uid)  # (D605)
	var back: int = 0 if bool(p.get("bp", false)) else int(floor(d.cost * RESELL_SHARE))
	game.coins += back
	game.earn("resale", back)
	_sync_lots()
	var out := _ok()
	out.data = {"coins": back}
	return out


## Polish-03 #24 (the owner: "skills like Stardew Valley's professions; data-driven; effects applied by the rules,
## never client-only"): the skill tree (data/skills), what the learned skills add up to for an effect, and learning one.
const SKILLS_DIR: String = "res://data/skills"
static var _skills: Array[SkillData] = []
static var _skill_by_id: Dictionary = {}  # (D1374: id -> SkillData, so a lookup is not a search of the whole tree)
static var _bonus_cache: Dictionary = {}  # (D1374: effect -> total, for _bonus_of)
static var _bonus_of: Array = []  # (the learned skills the cache was made for)


static func skill_tree() -> Array[SkillData]:
	if _skills.is_empty():
		for f: String in ResourceLoader.list_directory(SKILLS_DIR):
			var d := load(SKILLS_DIR.path_join(f.trim_suffix(".remap"))) as SkillData if f.contains(".tres") else null
			if d != null:
				_skills.append(d)
		_skills.sort_custom(func(a: SkillData, b: SkillData) -> bool: return a.order < b.order)
	return _skills


static func skill(id: String) -> SkillData:
	if _skill_by_id.is_empty():
		for s: SkillData in skill_tree():
			_skill_by_id[String(s.id)] = s
	return _skill_by_id.get(id) as SkillData


## The sum of the learned skills' amounts for one effect (0.25: 25% more or faster).
static func skill_bonus(state: GameState, effect: String) -> float:
	var total: float = 0.0
	if state == null:
		return total
	# (D1374: called for every tree, plot and shelf many times a second: the totals kept until the learned skills change)
	if _bonus_of != state.skills:
		_bonus_of = state.skills.duplicate()
		_bonus_cache.clear()
	if _bonus_cache.has(effect):
		return float(_bonus_cache[effect])
	for id: Variant in state.skills:
		var s: SkillData = skill(String(id))
		if s != null and String(s.effect) == effect:
			total += s.amount
	_bonus_cache[effect] = total
	return total


## Polish-04 #25 (the market back to about 2×: the north ridge is mountains again) and #28 (no renting): a plot that
## is gone is refunded (its price) and what stood on it goes back to the inventory; rented land becomes the player's
## (the rent paid so far counts as its price: cozy, nothing taken back).
static func retire_plots(state: GameState) -> void:
	for id: Variant in MarketGrid.GONE_PLOTS:
		if state.land_plots.has(String(id)):
			state.land_plots.erase(String(id))
			if not state.rented.has(String(id)):
				state.coins += int(MarketGrid.GONE_PLOTS[id])
		state.rented.erase(String(id))
	for p: Variant in state.market_pieces.duplicate():
		var at := Vector2i(int((p as Dictionary).get("x", 0)), int((p as Dictionary).get("z", 0)))
		var inside: bool = at.x >= MarketGrid.MIN.x and at.y >= MarketGrid.MIN.y and at.x < MarketGrid.MIN.x + MarketGrid.SIZE.x \
			and at.y < MarketGrid.MIN.y + MarketGrid.SIZE.y
		if inside:
			continue
		state.market_pieces.erase(p)
		if not bool((p as Dictionary).get("bp", false)):
			var pid: String = String((p as Dictionary).get("id", ""))
			state.build_inventory[pid] = int(state.build_inventory.get(pid, 0)) + 1
	state.rented.clear()


## D1375 (the owner, 21 Dec: no ticket office, no import shop in the market: it will be on the island): pieces of
## buildings taken out of the game are taken down: their price back in coins (a blueprint: nothing), what their
## shelves held back to the storehouse. The sea's old tickets, passengers and wages dropped (Voyages.migrate).
const REMOVED_PIECES: Dictionary = {"ship_ticket_office": 800, "imported_goods": 480}


static func retire_removed(state: GameState) -> void:
	Voyages.migrate(state)
	for p: Variant in state.market_pieces.duplicate():
		var d: Dictionary = p
		var id: String = String(d.get("id", ""))
		if not REMOVED_PIECES.has(id):
			continue
		state.market_pieces.erase(p)
		var uid: String = String(d.get("uid", ""))
		if not bool(d.get("bp", false)):
			state.coins += int(REMOVED_PIECES[id])
		for item: Variant in (state.stock.get(uid, {}) as Dictionary):
			state.add_item(StringName(String(item)), int(state.stock[uid][item]))
		state.stock.erase(uid)
		state.lots.erase(uid)
		state.damaged.erase(uid)
	for id: Variant in REMOVED_PIECES:
		state.build_inventory.erase(String(id))


## Polish-04 #40: a skill's rank (how many points are in it).
static func skill_rank(state: GameState, id: String) -> int:
	return state.skills.count(id) if state != null else 0


## Points already spent in a branch.
static func branch_spent(state: GameState, branch: String) -> int:
	var n: int = 0
	for id: Variant in state.skills:
		if String(id).begins_with(branch + "_"):
			n += 1
	return n


## Why a skill can't take a point now (&"" when it can): maxed, no point, a node before it, points in its branch.
static func skill_block(state: GameState, s: SkillData) -> StringName:
	if s == null:
		return &"bad_request"
	if skill_rank(state, String(s.id)) >= s.max_rank:
		return &"maxed"
	if state.skill_points() <= 0:
		return &"no_skill_points"
	if not s.requires_any.is_empty() and not s.requires_any.any(func(q: StringName) -> bool: return state.skills.has(String(q))):
		return &"needs_skill"
	if branch_spent(state, String(s.branch)) < s.branch_points:
		return &"needs_points"
	return &""


##   learn_skill {id}: a point spent on a skill (one more rank): a node before it learned, enough points in its branch.
func _learn_skill(r: BackendRequest) -> BackendResult:
	var s: SkillData = skill(String(r.payload.get("id", "")))
	if s == null:
		return _no(&"bad_request")
	var why: StringName = skill_block(game, s)
	if why != &"":
		return _no(why)
	game.skills.append(String(s.id))
	game.record(&"skill")
	game.notify()
	return _ok()


## D1187: a helper's purchase of `coins`: from the purse, else its worth in kokorozuke (KOKORO_AS_COINS each, as the
## rush prices them: 6 coins a minute, a kokorozuke 5 minutes); false, and nothing taken, with neither.
const KOKORO_AS_COINS: int = 30


static func staff_pay(state: GameState, coins: int, kind: String) -> bool:
	if state.coins >= coins:
		state.coins -= coins
		state.spend(kind, coins)
		return true
	var kz: int = maxi(1, int(ceil(float(coins) / KOKORO_AS_COINS)))
	if state.kokorozuke >= kz:
		state.kokorozuke -= kz
		state.spend(kind, 0, kz)
		return true
	return false


## D499 (the owner: "the order keeper has an option, allow rush: he may use money to rush the goods"): off at first;
## when on, he rushes what an order is waiting on, with coins, up to this much a game day (the player's to change).
const KEEPER_RUSH_CAP: int = 500
const KEEPER_RUSH_CAP_MAX: int = 10000


##   set_keeper_rush {who, on, cap}
func _set_keeper_rush(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	if not game.staff.has(who) or String(game.staff[who].job) != "orders":
		return _no(&"bad_request")
	var s: Dictionary = game.staff[who]
	s["rush"] = bool(r.payload.get("on", false))
	s["rush_cap"] = clampi(int(r.payload.get("cap", s.get("rush_cap", KEEPER_RUSH_CAP))), 0, KEEPER_RUSH_CAP_MAX)
	return _ok()


## D484 (the owner: "right-click takes the point back"): unlearn_skill {id}: one rank of a skill given back (its
## point free again), unless a skill learned after it still needs it (it was the one before it, or its branch's points).
func _unlearn_skill(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("id", ""))
	var s: SkillData = skill(id)
	if s == null:
		return _no(&"bad_request")
	var at: int = game.skills.rfind(id)
	if at < 0:
		return _no(&"not_learned")
	var after: Array = game.skills.duplicate()
	after.remove_at(at)
	var ok: bool = true  # (the tree as it would be: every skill still learned must still stand)
	var seen: Dictionary = {}
	for k: Variant in after:
		if seen.has(String(k)):
			continue
		seen[String(k)] = true
		var other: SkillData = skill(String(k))
		if other == null:
			continue
		if not other.requires_any.is_empty() and not other.requires_any.any(func(q: StringName) -> bool: return after.has(String(q))):
			ok = false
		else:
			var in_branch: int = after.filter(func(q: Variant) -> bool: return String(q).begins_with(String(other.branch) + "_")).size()
			if in_branch - after.count(String(other.id)) < other.branch_points:
				ok = false
	if not ok:
		return _no(&"needed_by_others")
	game.skills = after
	game.notify()
	return _ok()


## Polish-03 #22: how many helpers work a role, and how much faster the role goes for it: 25% more work each helper
## beyond the first.
static func role_count(state: GameState, job: String) -> int:
	var n: int = 0
	for who: Variant in state.staff:
		if String(state.staff[who].get("job", "")) == job:
			n += 1
	return n


static func role_speed(state: GameState, job: String) -> float:
	return 1.0 + 0.25 * float(maxi(0, role_count(state, job) - 1))


## Polish-03 #22: what the taken orders still need (item -> how many more than the storehouse holds): the staff
## make these first.
static func order_needs(state: GameState) -> Dictionary:
	var want: Dictionary = {}
	for o: Variant in state.taken:
		for id: Variant in (o as Dictionary).get("items", {}):
			want[String(id)] = int(want.get(String(id), 0)) + OrderRules.still_needed(o, String(id))  # (D816: what is in it already: no more)
	for id: String in want.keys():
		want[id] = int(want[id]) - state.count(StringName(id))
		if int(want[id]) <= 0:
			want.erase(id)
	return want


## D431 (the owner 12 Dec: "the order keeper puts the order takers' orders first" and "takes care of every kind of
## order: neighbours, the order board"): every order the order keeper works for, first to last: the taken orders an
## order taker took, the other taken orders (ending soonest first), the neighbours' requests, the order board's (ship
## crates too). Each: {kind: "taken" | "request" | "board", id, items}.
## D818: an order's goods still needed (those already filled in left out).
static func _still(o: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for id: Variant in (o.get("items", {}) as Dictionary):
		var n: int = OrderRules.still_needed(o, String(id))
		if n > 0:
			out[String(id)] = n
	return out


static func keeper_queue(state: GameState) -> Array:
	var taken: Array = state.taken.duplicate()
	taken.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ta: bool = not String((a as Dictionary).get("taken_by", "")).is_empty()
		var tb: bool = not String((b as Dictionary).get("taken_by", "")).is_empty()
		if ta != tb:
			return ta
		return int((a as Dictionary).get("ends", 0)) < int((b as Dictionary).get("ends", 0)))
	var t_list: Array = []
	for o: Variant in taken:
		t_list.append({"kind": "taken", "id": String(o.id), "items": _still(o)})  # (D818: what it still needs)
	var who_list: Array = state.requests.keys()
	who_list.sort()
	var r_list: Array = []
	for who: Variant in who_list:
		var ask: Dictionary = state.requests[who]
		if bool(ask.get("told", true)):  # (D1194: a wish not told yet is not known)
			var left: int = request_still(ask)  # (D1223: what is still to fill)
			r_list.append({"kind": "request", "id": String(who), "items": {String(ask.item): left} if left > 0 else {}})
	var b_list: Array = []
	for o: Variant in state.orders:
		b_list.append({"kind": "board", "id": String(o.id), "items": _still(o)})
	# (D1200, the owner: "the order keeper: taken orders first, two taken orders, then one neighbour's, then one of the
	# board"): woven 2 : 1 : 1 while each list lasts, the rest of the longest after
	var out: Array = []
	while not (t_list.is_empty() and r_list.is_empty() and b_list.is_empty()):
		for i: int in 2:
			if not t_list.is_empty():
				out.append(t_list.pop_front())
		if not r_list.is_empty():
			out.append(r_list.pop_front())
		if not b_list.is_empty():
			out.append(b_list.pop_front())
	return out


## D431: the first order in the keeper's queue that can be handed over now, its goods not wanted by an order before it
## (an earlier order still short keeps what it needs); {} if none.
static func keeper_ready(state: GameState) -> Dictionary:
	var held: Dictionary = {}
	for e: Variant in keeper_queue(state):
		var items: Dictionary = e.items
		var ok: bool = true
		for id: Variant in items:
			ok = ok and state.count(StringName(String(id))) - int(held.get(String(id), 0)) >= int(items[id])
		if ok:
			return e
		for id: Variant in items:
			held[String(id)] = int(held.get(String(id), 0)) + int(items[id])
	return {}


## D440 (the owner 13 Dec: "the order keeper is stuck waiting for goods not done yet: while they cook he prepares
## the other orders"): what is on its way: the factories' batches (cooking, done, queued) and the crops growing.
static func coming(state: GameState) -> Dictionary:
	var out: Dictionary = {}
	var jobs: Array = []
	for ws: Variant in state.crafting:
		jobs.append(state.crafting[ws])
	for ws: Variant in state.queues:
		jobs.append_array(state.queues[ws] as Array)
	for job: Variant in jobs:
		var recipe: RecipeData = state.recipes.get(StringName(String((job as Dictionary).get("recipe", "")))) as RecipeData
		if recipe != null:
			out[String(recipe.output)] = int(out.get(String(recipe.output), 0)) + recipe.output_count
	for key: Variant in state.fields:
		var crop: ItemData = state.items.get(StringName(String((state.fields[key] as Dictionary).get("crop", "")))) as ItemData
		if crop != null and growth(state, String(key)) >= 0.0:
			out[String(crop.id)] = int(out.get(String(crop.id), 0)) + crop.harvest
	# (D731, the owner: "the order keeper keeps rushing the same things": the animals eating, or ready to collect, count
	# as on their way too: rushed once, their goods are the order's, not rushed again)
	for pen_id: String in ANIMALS.keys():
		var list: Array = pen(state, pen_id)
		for i: int in list.size():
			if int(list[i]) != 0:
				var product: String = animal_product(state, pen_id, i)
				out[product] = int(out.get(product, 0)) + 1
	return out


## D431: what the keeper's orders still lack, in their order (the first order's goods first): item -> count short.
## D440: what is cooking or growing counts as had: nothing made twice, the keeper goes on to the next order's goods.
## D1090 (the owner: "the order helper only rushes for the taken orders"): taken_only leaves the neighbours' wishes
## and the order board out (what his rushes may be spent on).
static func keeper_needs(state: GameState, taken_only: bool = false) -> Dictionary:
	var on_way: Dictionary = coming(state)
	var used: Dictionary = {}
	var want: Dictionary = {}
	# D821 (the owner: "the order keeper always puts the taken orders first"): while a customer's taken order still
	# lacks something, only the taken orders' needs are worked on; the neighbours' and the board's come after
	var taken_short: bool = false
	for pass_n: int in 2:
		for e: Variant in keeper_queue(state):
			if (String(e.kind) == "taken") != (pass_n == 0):
				continue
			for id: Variant in (e.items as Dictionary):
				var k := String(id)
				var n: int = int(e.items[id])
				var free: int = maxi(0, state.count(StringName(k)) + int(on_way.get(k, 0)) - int(used.get(k, 0)))
				used[k] = int(used.get(k, 0)) + n
				if n > free:
					want[k] = int(want.get(k, 0)) + n - free
					taken_short = taken_short or pass_n == 0
		if taken_short or taken_only:
			break
	return want


## Polish-03 #23: how fast a helper works: 15% faster each level they have learned.
static func staff_speed(state: GameState, who: String) -> float:
	var s: Dictionary = state.staff.get(who, {})
	return 1.0 + 0.15 * float(maxi(0, int(s.get("level", 1)) - 1))


## Polish-03 #14 (the owner: "factories and animal pens are bought in Tama's store and placed with build mode"): a farm
## building the player bought (in their stock, "building:<id>") set down on the farm: it is built there, a pen with
## its first animals (hungry). Where it stands is kept with the farm's layout changes.
##   place_farm_building {id, x, z, yaw}
func _place_farm_building(r: BackendRequest) -> BackendResult:
	var base: String = base_of(String(r.payload.get("id", "")))
	var key: String = "building:" + base
	if not FARM_BUILD.has(base):
		return _no(&"bad_request")
	if int(game.decor_owned.get(key, 0)) <= 0:
		return _no(&"none_owned")
	if not FarmLandRules.on_farm_land(game, Vector2(float(r.payload.get("x", 0.0)), float(r.payload.get("z", 0.0)))):
		return _no(&"outside_land")  # (D582: only on farm land the player owns)
	var id: String = next_copy_id(game, base)  # (D510: the first, or the next copy)
	game.decor_owned[key] = int(game.decor_owned[key]) - 1
	if int(game.decor_owned[key]) <= 0:
		game.decor_owned.erase(key)
	register_copy(id)
	game.farm_built[id] = true
	game.place_edits(&"farm").buildings[id] = [float(r.payload.get("x", 0.0)), float(r.payload.get("z", 0.0)), float(r.payload.get("yaw", 0.0))]
	if ANIMALS.has(id):
		var list: Array = []
		list.resize(int(ANIMALS[id].caps[0]))
		list.fill(0)
		game.animals[id] = list
	game.add_xp(20)
	game.record(&"build")
	game.record(StringName("build_" + base))
	var out := _ok()
	out.data = {"id": id}
	return out


## D860 (the owner: "a resell option for animal pens and factories, with a confirmation that the player gets 50% of
## the total spent back"): what a farm building has cost so far, in coins: the building (its copy's price), every
## upgrade step or pen expansion done, and the animals bought for it. Materials are not counted.
const RESELL_FARM_SHARE: float = 0.5


static func farm_building_spent(state: GameState, id: String) -> int:
	var base: String = base_of(id)
	var d: FarmBuildingData = farm_building(base)
	if d == null:
		return 0
	var n: int = copy_number(id) - 1
	var times: float = COPY_PRICE[n] if n < COPY_PRICE.size() else float(n)
	var total: int = int(round(float(d.cost) * times / 10.0)) * 10
	if ANIMALS.has(base):
		var expand: Array = ANIMALS[base].expand
		for k: int in mini(int(state.pen_size.get(id, 0)), expand.size()):
			total += int(round(UPGRADE_PRICE * int(expand[k][0]) / 10.0)) * 10
		for j: int in int(state.animals_bought.get(id, 0)):
			total += int(round(float(ANIMALS[base].price) * (1.0 + 0.25 * j) / 5.0)) * 5
	elif FACTORY_PRICE.has(base):
		for st: int in range(1, factory_step(state, id)):
			total += int(round(UPGRADE_PRICE * float(FACTORY_STEPS[st][2]) * float(FACTORY_PRICE.get(base, 1.0)) / 10.0)) * 10
	return total


## What selling it gives back (half of what it cost, to 10).
static func farm_building_resale(state: GameState, id: String) -> int:
	return int(round(float(farm_building_spent(state, id)) * RESELL_FARM_SHARE / 10.0)) * 10


## Whether it can be sold: a pen or a workshop the player placed (not the craft table every farm has), with no work
## under way.
static func farm_building_sellable(state: GameState, id: String) -> StringName:
	var base: String = base_of(id)
	if not state.farm_built.has(id) or farm_building(base) == null or base == "craft_table":
		return &"fixed"
	if not _jobs(state, id).is_empty():
		return &"busy"
	return &""


func _sell_farm_building(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("id", ""))
	var why: StringName = farm_building_sellable(game, id)
	if why != &"":
		return _no(why)
	var back: int = farm_building_resale(game, id)
	game.coins += back
	game.earn("resale", back)
	game.farm_built.erase(id)
	(game.place_edits(&"farm").buildings as Dictionary).erase(id)
	for d: Dictionary in [game.animals, game.pen_size, game.animals_bought, game.factory_steps, game.queues, game.crafting]:
		d.erase(id)
	for who: Variant in game.staff:  # (whoever worked there has no job now)
		if String((game.staff[who] as Dictionary).get("job", "")) == "workshop:" + id:
			game.staff[who]["job"] = ""
	var out := _ok()
	out.data = {"coins": back}
	return out


## Polish-03 #8 (the owner: "clicking an object: Move, Put back to inventory, Sell (50%) or Destroy"): a piece taken
## away for nothing (what sits on it goes to storage, the goods on its shelves back to the storehouse).
func _destroy_piece(r: BackendRequest) -> BackendResult:
	var p: Dictionary = _find_piece(String(r.payload.get("uid", "")))
	if p.is_empty():
		return _no(&"bad_request")
	var d: BuildPieceData = MarketGrid.piece_data(StringName(p.id))
	if d == null or d.fixed:
		return _no(&"fixed")
	var uid := String(p.uid)
	_store_riders(uid)
	for item: Variant in (game.stock.get(uid, {}) as Dictionary):
		game.add_item(StringName(String(item)), int(game.stock[uid][item]))
	game.stock.erase(uid)
	game.market_pieces.erase(p)
	_sync_lots()
	return _ok()


## A blueprint built: paid now (or from the inventory), and it must be valid now, path included.
func _build_blueprint(r: BackendRequest) -> BackendResult:
	var p: Dictionary = _find_piece(String(r.payload.get("uid", "")))
	if p.is_empty() or not bool(p.get("bp", false)):
		return _no(&"bad_request")
	var d: BuildPieceData = MarketGrid.piece_data(StringName(p.id))
	if d.unlock_level > game.level:
		return _no(&"locked")
	var grid: MarketGrid = market_grid()
	grid.remove(String(p.uid))
	var why: StringName = grid.check(d, Vector2i(int(p.x), int(p.z)), int(p.turn), "", int(p.get("q", -1)))
	if not String(p.get("on", "")).is_empty():
		why = &""  # (sitting on a host: checked when it was set down)
	var route: Array[Vector2i] = []
	if why == &"no_path":
		route = grid.route_to_road(d, Vector2i(int(p.x), int(p.z)), int(p.turn), ROUTE_REACH, String(p.uid))
		why = &""
	if why != &"":
		return _no(why)
	if int(game.build_inventory.get(String(d.id), 0)) > 0:
		game.build_inventory[String(d.id)] = int(game.build_inventory[String(d.id)]) - 1
		if int(game.build_inventory[String(d.id)]) <= 0:
			game.build_inventory.erase(String(d.id))
	elif game.coins >= d.cost:
		game.coins -= d.cost
		game.spend("decorations" if d.category == BuildPieceData.Category.DECORATION else "buildings", d.cost)
		p.paid = d.cost
	else:
		return _no(&"not_enough_coins")
	p.bp = false
	_lay_path(route, String(p.uid))
	_sync_lots()
	_record_built(d)
	return _ok()


## Undo of a placement: the piece goes, and what was paid comes back (or it returns to the inventory).
func _undo_place(r: BackendRequest) -> BackendResult:
	var p: Dictionary = _find_piece(String(r.payload.get("uid", "")))
	if p.is_empty():
		return _no(&"bad_request")
	var d: BuildPieceData = MarketGrid.piece_data(StringName(p.id))
	if d == null or d.fixed:
		return _no(&"fixed")
	game.market_pieces.erase(p)
	_drop_laid_path(String(p.uid))  # (the path laid for it goes too)
	if int(p.get("paid", 0)) > 0:
		game.coins += int(p.paid)
		game.spend("buildings", -int(p.paid))
	elif not bool(p.get("bp", false)):
		game.build_inventory[String(d.id)] = int(game.build_inventory.get(String(d.id), 0)) + 1
	_sync_lots()
	return _ok()


## More land along the shore (game-flow.md 9.1).
func _buy_plot(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("plot", ""))
	if not MarketGrid.PLOTS.has(id) or game.land_plots.has(id):
		return _no(&"bad_request")
	var spec: Array = MarketGrid.PLOTS[id]
	if game.level < int(spec[2]):
		return _no(&"locked")
	# (D708, the owner: "the port can't be bought: old code, we buy the water in parts now": the D92 rule that the sea be
	# opened first is gone)
	if game.coins < int(spec[1]):
		return _no(&"not_enough_coins")
	var deeds: int = Materials.deeds_for(id)  # (D223: land deeds, like Hay Day's)
	if game.count(&"land_deed") < deeds:
		return _no(&"not_enough_deeds")
	game.add_item(&"land_deed", -deeds)
	game.coins -= int(spec[1])
	game.spend("land", int(spec[1]))
	game.land_plots.append(id)
	game.add_xp(15)
	return _ok()


## D257: rented land bought outright (its price and deeds): the rent ends.
func _buy_rented(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("plot", ""))
	if not game.rented.has(id):
		return _no(&"bad_request")
	var spec: Array = MarketGrid.PLOTS[id]
	var deeds: int = Materials.deeds_for(id)
	if game.coins < int(spec[1]):
		return _no(&"not_enough_coins")
	if game.count(&"land_deed") < deeds:
		return _no(&"not_enough_deeds")
	game.add_item(&"land_deed", -deeds)
	game.coins -= int(spec[1])
	game.spend("land", int(spec[1]))
	game.rented.erase(id)
	return _ok()


# --- customers' orders (game-flow.md v3 section 3) --------------------------------------------------------------------

## Polish-02 #46 (the owner: "the player can swap any order for a new one by paying coins or another currency; the
## price rises a little with each change in the same day, resets at midnight"): {list: "orders" (the board's orders
## and ship crates) | "taken" (a customer's order being delivered), id, pay: "coins" | "fox"}. The new order follows
## the season and what can be made (#40, #12); a ship crate stays a ship crate, a customer's order keeps its customer,
## time and tier. Prices: CHANGE_COINS · (1 + CHANGE_RISE · changes today), or CHANGE_FOX + changes today / 3.
const CHANGE_COINS: int = 20
const CHANGE_RISE: float = 0.5
const CHANGE_FOX: int = 1


static func change_price(state: GameState, pay: String) -> int:
	var n: int = int(state.today.get("order_changes", 0))
	return int(round(CHANGE_COINS * (1.0 + CHANGE_RISE * n))) if pay == "coins" else CHANGE_FOX + n / 3


func _change_order(r: BackendRequest) -> BackendResult:
	var list_name := String(r.payload.get("list", ""))
	var id := String(r.payload.get("id", ""))
	var pay := String(r.payload.get("pay", "coins"))
	if list_name != "orders" or not pay in ["coins", "fox"]:  # (D437: a taken order is cancelled, not changed)
		return _no(&"bad_request")
	var list: Array = game.orders if list_name == "orders" else game.taken
	var at: int = -1
	for i: int in list.size():
		if String((list[i] as Dictionary).get("id", "")) == id:
			at = i
	if at < 0:
		return _no(&"bad_request")
	var price: int = change_price(game, pay)
	if pay == "coins" and game.coins < price:
		return _no(&"not_enough_coins")
	if pay == "fox" and game.fox < price:
		return _no(&"not_enough_fox")
	var old: Dictionary = list[at]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(r.request_id + id)  # (the rules decide what comes, seeded by the request)
	var fresh: Dictionary = {}
	if list_name == "orders":
		for attempt: int in 6:
			fresh = OrderRules.make_board_order(game, rng)
			if not fresh.is_empty() and fresh.items != old.items:
				break
		if fresh.is_empty():
			return _no(&"nothing_to_ask")
		if bool(old.get("ship", false)) and not bool(fresh.get("ship", false)):  # (a ship crate stays one)
			fresh.ship = true
			fresh.coins = int(round(int(fresh.coins) * 2.2 / 1.6))
	else:
		var pool: Array[ItemData] = OrderRules.goods_pool(game)
		if pool.is_empty():
			return _no(&"nothing_to_ask")
		var items: Dictionary = {}
		for k: int in maxi(1, (old.items as Dictionary).size()):
			var item: ItemData = pool[rng.randi() % pool.size()]
			items[String(item.id)] = OrderRules.amount_for(item, rng)
		fresh = old.duplicate(true)  # (the same customer, time left and tier)
		var priced: Dictionary = OrderRules.priced(game, null, items, 0.0)
		fresh.items = items
		fresh.coins = maxi(int(old.coins), int(priced.coins))
		fresh["off_season"] = OrderRules.off_season(game, items)
	OrderRules.give_back(game, old)  # (D816: what was put in comes back)
	fresh.erase("filled")
	if pay == "coins":
		game.coins -= price
		game.spend("order_changes", price)
	else:
		game.fox -= price
		game.spend("order_changes", 0, price)
	fresh["id"] = old.get("id", fresh.get("id", ""))
	list[at] = fresh
	game.today["order_changes"] = int(game.today.get("order_changes", 0)) + 1
	var out := _ok()
	out.data = {"id": String(fresh.id), "price": price}
	return out


## D449 (the owner 13 Dec: "hire 4 order takers at most, and 4 taken orders at a time"): both limits.
const TAKERS_MOST: int = 4


## D722 (the owner: "how many orders can be taken depends on the order takers and keepers: 2 takers and 1 keeper → 4,
## 2 and 2 → 5…; at most 4 takers and 4 keepers; at least 3"): the taken orders' room: 3, or one more than the takers
## and keepers together (each counted up to 4); a bigger room bought before is kept.
const KEEPERS_MOST: int = 4


static func order_room(state: GameState) -> int:
	var staffed: int = mini(role_count(state, "take_orders"), TAKERS_MOST) + mini(role_count(state, "orders"), KEEPERS_MOST)
	return maxi(maxi(OrderRules.SLOTS, staffed + 1), state.order_slots)


## D449: the taken orders an order taker took, still open.
static func taker_orders(state: GameState) -> int:
	var n: int = 0
	for o: Variant in state.taken:
		n += 0 if String((o as Dictionary).get("taken_by", "")).is_empty() else 1
	return n


## D1199: the order slots an order taker leaves for the player's own (talked) orders.
const PLAYER_SLOTS: int = 2


func _take_order(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	if not game.offers.has(who):
		return _no(&"bad_request")
	var taker := String(r.payload.get("taker", ""))
	if not taker.is_empty():  # (D421: an order taker takes it for the player: within their settings, into the player's slots)
		if not game.staff.has(taker) or String(game.staff[taker].job) != "take_orders":
			return _no(&"bad_request")
		if not taker_accepts(game, taker, who, game.offers[who]):
			return _no(&"not_wanted")
		if takers_paused(game):  # (D1220)
			return _no(&"paused")
		# (D1199, the owner: "always leave slots for the orders the player takes by talking, at most 2"): the taker
		# leaves PLAYER_SLOTS of the slots free
		if player_orders() >= order_room(game) - mini(PLAYER_SLOTS, order_room(game)):
			return _no(&"no_order_slot")
	var by := String(r.payload.get("by", ""))
	if not by.is_empty():  # (a seller takes it: Common and Uncommon only, one order each)
		if not game.staff.has(by) or not String(game.staff[by].job).begins_with("store:"):
			return _no(&"bad_request")
		if int(game.offers[who].get("tier", 0)) > RarityTier.Tier.UNCOMMON:
			return _no(&"too_rare_for_staff")
		for o: Variant in game.taken:
			if String((o as Dictionary).get("staff", "")) == by:
				return _no(&"staff_busy")
	elif player_orders() >= order_room(game):
		return _no(&"no_order_slot")
	var offer: Dictionary = game.offers[who]
	var seconds: int = int(offer.seconds) * (2 if OrderRules.relaxed() else 1)
	var order: Dictionary = offer.duplicate(true)
	order["id"] = "t%d_%s" % [game.now(), who]
	order["started"] = game.now()
	order["ends"] = game.now() + seconds
	if not by.is_empty():
		order["staff"] = by
	if not taker.is_empty():
		order["taken_by"] = taker
	game.taken.append(order)
	game.offers.erase(who)
	var out := _ok()
	out.data = {"id": order.id, "seconds": seconds}
	return out


## D420 (the owner 12 Dec: "an order taken from a customer can be cancelled, paying a little: coins for a day customer,
## kokorozuke for a night customer, so the heart isn't lost"): what it costs to call off a taken order.
const CANCEL_SHARE: float = 0.1
const CANCEL_MIN: int = 5
const CANCEL_TIPS: int = 2


static func cancel_price(order: Dictionary) -> Dictionary:
	var prof: CustomerProfile = profile_of(String(order.get("who", "")))
	if prof != null and prof.night:
		return {"pay": "fox", "price": CANCEL_TIPS + int(order.get("tier", 0)) / 2}
	return {"pay": "coins", "price": maxi(CANCEL_MIN, int(round(int(order.get("coins", 0)) * CANCEL_SHARE)))}


## cancel_order {id}: a taken order called off, paid for; no heart lost, the customer not sent away.
## D816: fill_order_item {list: "orders" (the board) or "taken", id, item}: as many of it as the storehouse has and the
## order still needs go into the order (out of the storehouse: nobody else takes them now); refused when none.
func _fill_order_item(r: BackendRequest) -> BackendResult:
	if String(r.payload.get("list", "")) == "requests":
		return _fill_request(String(r.payload.get("id", "")))
	var list: Array = game.orders if String(r.payload.get("list", "orders")) == "orders" else game.taken
	var id := String(r.payload.get("id", ""))
	var item := String(r.payload.get("item", ""))
	var order: Dictionary = {}
	for o: Variant in list:
		if String((o as Dictionary).get("id", "")) == id:
			order = o
	if order.is_empty() or not (order.items as Dictionary).has(item):
		return _no(&"bad_request")
	var n: int = mini(game.count(StringName(item)), OrderRules.still_needed(order, item))
	if n <= 0:
		return _no(&"missing_ingredients")
	game.add_item(StringName(item), -n)
	var f: Dictionary = order.get("filled", {})
	f[item] = int(f.get(item, 0)) + n
	order["filled"] = f
	game.notify()
	var out := _ok()
	out.data = {"item": item, "count": n, "left": OrderRules.still_needed(order, item)}
	return out


## D1223: fill_order_item {list: "requests", id: the resident}: a neighbour's wish filled as an order is: as many of
## its good as the storehouse has and the wish still needs go into it (out of the storehouse).
static func request_still(ask: Dictionary) -> int:
	return maxi(0, int(ask.get("count", 0)) - int((ask.get("filled", {}) as Dictionary).get(String(ask.get("item", "")), 0)))


func _fill_request(who: String) -> BackendResult:
	if not game.requests.has(who):
		return _no(&"bad_request")
	var ask: Dictionary = game.requests[who]
	var item := String(ask.item)
	var n: int = mini(game.count(StringName(item)), request_still(ask))
	if n <= 0:
		return _no(&"missing_ingredients")
	game.add_item(StringName(item), -n)
	var f: Dictionary = ask.get("filled", {})
	f[item] = int(f.get(item, 0)) + n
	ask["filled"] = f
	game.notify()
	var out := _ok()
	out.data = {"item": item, "count": n, "left": request_still(ask)}
	return out


func _cancel_order(r: BackendRequest) -> BackendResult:
	var order: Dictionary = _find_taken(String(r.payload.get("id", "")))
	if order.is_empty():
		return _no(&"bad_request")
	var c: Dictionary = cancel_price(order)
	if String(c.pay) == "fox":
		if game.fox < int(c.price):
			return _no(&"not_enough_fox")
		game.fox -= int(c.price)
		game.spend("order_changes", 0, int(c.price))
	else:
		if game.coins < int(c.price):
			return _no(&"not_enough_coins")
		game.coins -= int(c.price)
		game.spend("order_changes", int(c.price))
	OrderRules.give_back(game, order)  # (D816)
	game.taken.erase(order)
	game.tally("cancelled")
	var out := _ok()
	out.data = {"pay": c.pay, "price": int(c.price)}
	return out


# --- D421 (the owner 12 Dec: "in the market a helper can be hired to take the customers' orders; the player sets how
# many goods an order may have, which goods come first and which should not be in the orders taken; several can be
# hired (each goes to the customers to ask); humans for the day's customers, the tsukumogami for the night's") ---------

const TAKER_MAX: int = 10  # (goods in an order, by default)


## An order taker's settings: {max: goods in an order at most, prefer: [ids], exclude: [ids]}.
static func taker_settings(game: GameState, who: String) -> Dictionary:
	var s: Dictionary = (game.staff.get(who, {}) as Dictionary).get("taking", {})
	return {"max": int(s.get("max", TAKER_MAX)), "prefer": Array(s.get("prefer", [])), "exclude": Array(s.get("exclude", []))}


## Whether this taker would take this offer: its customer's time (a human by day, a tsukumogami by night), no
## excluded good, at most `max` goods.
static func taker_accepts(game: GameState, who: String, customer: String, offer: Dictionary) -> bool:
	var d: StaffData = game.staff_type(who)
	var prof: CustomerProfile = profile_of(customer)
	var night: bool = prof != null and prof.night
	if d == null or night != (d.shift == "night"):  # (D530: the night shift takes the night customers' orders)
		return false
	var s: Dictionary = taker_settings(game, who)
	var n: int = 0
	for id: Variant in offer.get("items", {}):
		if (s.exclude as Array).has(String(id)):
			return false
		n += int(offer.items[id])
	return n <= int(s.max)


## D423 (the owner 12 Dec: "a proper window for the helpers where the player sets their name, so they don't mix them
## up; the name visible over the character"): rename_staff {who, name}: 1-16 characters, one line; "" gives back the
## type's own name.
const STAFF_NAME_MAX: int = 16


func _rename_staff(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	if not game.staff.has(who):
		return _no(&"bad_request")
	var name_text: String = String(r.payload.get("name", "")).strip_edges().replace("\n", " ")
	if name_text.length() > STAFF_NAME_MAX:
		return _no(&"too_long")
	if name_text.is_empty():
		(game.staff[who] as Dictionary).erase("name")
	else:
		game.staff[who]["name"] = name_text
	var out := _ok()
	out.data = {"name": game.staff_name(who)}
	return out


## D476 (the owner: "after 2 hours of work (game time) a helper takes 30 minutes' rest (30 s); while resting, a status
## and a countdown over them"): a game hour is a real minute, so 120 s of work, then 30 s of rest. Timestamps (rule 5):
## a helper's "work_from" (when this stretch of work began) and "rest_until".
const WORK_SECONDS: int = 120
const REST_SECONDS: int = 30


## How long a helper still rests (seconds; 0: at work).
static func resting_left(state: GameState, who: String) -> int:
	var s: Dictionary = state.staff.get(who, {})
	return maxi(0, int(s.get("rest_until", 0)) - state.now())


## staff_rest {who: [ids]}: the helpers at work start their stretch, or go to rest when it is long enough; those whose
## rest is over start a new stretch. data: {resting: [ids]}.
func _staff_rest(r: BackendRequest) -> BackendResult:
	var now: int = game.now()
	var resting: Array = []
	for who: Variant in r.payload.get("who", []):
		if not game.staff.has(String(who)):
			continue
		var s: Dictionary = game.staff[String(who)]
		var until: int = int(s.get("rest_until", 0))
		if until > now:
			resting.append(String(who))
			continue
		var from: int = int(s.get("work_from", 0))
		if from <= 0 or from > now:  # (a first stretch; a rest's end is set as the next stretch's start)
			from = now
			s["work_from"] = now
		if now - from >= WORK_SECONDS:
			s["rest_until"] = now + REST_SECONDS
			s["work_from"] = now + REST_SECONDS
			resting.append(String(who))
	var out := _ok()
	out.data = {"resting": resting}
	return out


## D468: rename_place {id, name}: a stall's or store's own name, 1-20 characters, one line; "" gives back the town's.
const PLACE_NAME_MAX: int = 20


func _rename_place(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("id", ""))
	if id.is_empty():
		return _no(&"bad_request")
	var name_text: String = String(r.payload.get("name", "")).strip_edges().replace("\n", " ")
	if name_text.length() > PLACE_NAME_MAX:
		return _no(&"too_long")
	if name_text.is_empty():
		game.place_names.erase(id)
	else:
		game.place_names[id] = name_text
	return _ok()


## set_taking {who, max, prefer, exclude}: an order taker's settings.
func _set_taking(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	if not game.staff.has(who) or String(game.staff[who].job) != "take_orders":
		return _no(&"bad_request")
	var prefer: Array = []
	var exclude: Array = []
	for id: Variant in r.payload.get("prefer", []):
		if game.items.has(StringName(String(id))):
			prefer.append(String(id))
	for id: Variant in r.payload.get("exclude", []):
		if game.items.has(StringName(String(id))) and not prefer.has(String(id)):
			exclude.append(String(id))
	game.staff[who]["taking"] = {"max": clampi(int(r.payload.get("max", TAKER_MAX)), 1, 60), "prefer": prefer, "exclude": exclude}
	return _ok()


## D1363 (the owner: "the factory can have a pause button so helpers will not touch it anymore"): pause_factory
## {workshop, paused}. A paused factory is the player's alone: no helper makes, collects or rushes there.
func _pause_factory(r: BackendRequest) -> BackendResult:
	var ws := String(r.payload.get("workshop", ""))
	if ws.is_empty():
		return _no(&"bad_request")
	var list: Array = (game.prefs.get("factories_paused", []) as Array).duplicate()
	list.erase(ws)
	if bool(r.payload.get("paused", false)):
		list.append(ws)
	game.prefs["factories_paused"] = list
	game.notify()
	return BackendResult.accept("", {"paused": list.has(ws)})


static func factory_paused(state: GameState, ws: String) -> bool:
	return (state.prefs.get("factories_paused", []) as Array).has(ws)


## D1220 (the owner: "in Taken orders, a pause button: the order takers take no more orders"): pause_takers {paused}.
func _pause_takers(r: BackendRequest) -> BackendResult:
	game.prefs["takers_paused"] = bool(r.payload.get("paused", false))
	game.notify()
	return _ok()


static func takers_paused(state: GameState) -> bool:
	return bool(state.prefs.get("takers_paused", false))


func _decline_order(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	if not game.offers.has(who):
		return _no(&"bad_request")
	game.offers.erase(who)
	return _ok()


func _find_taken(id: String) -> Dictionary:
	for o: Variant in game.taken:
		if String((o as Dictionary).id) == id:
			return o
	return {}


func _deliver_order(r: BackendRequest) -> BackendResult:
	var order: Dictionary = _find_taken(String(r.payload.get("id", "")))
	if order.is_empty():
		return _no(&"bad_request")
	if int(order.ends) <= game.now():
		return _no(&"order_ran_out")
	if not OrderRules.ready_to_deliver(game, order):
		return _no(&"missing_ingredients")
	for id: Variant in order.items:
		game.add_item(StringName(id), -OrderRules.still_needed(order, String(id)))  # (D816)
	game.taken.erase(order)
	var tip: int = 0
	if not order.has("staff") and OrderRules.time_left(order, game.now()) > OrderRules.TIP_WHEN_LEFT:
		tip = maxi(1, int(round(int(order.coins) * OrderRules.TIP_SHARE)))
	var who := String(order.who)
	if not who.is_empty():
		game.record(StringName("request_done_" + who))  # (D1184: their order delivered: a step to the collection)
	# (D1220, the owner: "delivered in time, +heart; their hearts always full once filled, not reset like before"):
	# the gift once, at the tenth
	var up: Dictionary = _heart_up(who, "gift" + str(order.get("id", "")))
	var hearts: int = int(up.hearts)
	var heart_gift: Dictionary = up.gift
	var paid: int = int(round(int(order.coins) * (1.0 + skill_bonus(game, "order_bonus"))))  # (polish-04 #40)
	game.coins += paid + tip
	game.fox += int(order.fox)
	game.earn("orders", paid, int(order.fox))
	if tip > 0:
		game.earn("tips", tip)
	game.tally("delivered")
	game.tally("hearts_won")
	game.earned_today += int(order.coins) + tip
	game.fox_today += int(order.fox)
	var kz: int = _roll_kokorozuke(int(order.get("tier", 0)), _is_night_guest(who), "order" + str(order.get("id", "")))
	game.add_xp(int(order.xp))
	game.record(&"order")
	var rare: Dictionary = RareSeeds.roll(game, int(order.get("tier", 0)), true, "rare" + str(order.get("id", "")))  # (D254)
	var out := _ok()
	out.data = {"coins": int(order.coins), "tip": tip, "fox": int(order.fox) + kz, "xp": int(order.xp), "hearts": hearts, "who": who,
		"rare": rare, "heart_gift": heart_gift}
	return out


# --- D422 (the owner 12 Dec: "when the hearts are full they reset to 0 and start again; the player gets a gift from that
# customer: a decoration, or a unique decoration linked to that character") ------------------------------------------

const HEARTS_FULL: int = 10


## A customer's own keepsake decoration's id ("" if they have none).
static func keepsake_of(who: String) -> String:
	var id: String = "keepsake_" + who
	return id if MarketGrid.piece_data(StringName(id)) != null else ""


## D1220 (the owner: "when the hearts fill, the player gets a gift from the customer, the citizen; make it special,
## according to the character's profile; I don't like their gift now"): given once, when their hearts first fill:
## their own keepsake (else a decoration the town has unlocked), the goods they love most (the dearest two of their
## favourite families, more for a rarer one), coins and kokorozuke (a spirit more kokorozuke, fewer coins), more
## for a rarer one. {kind: "keepsake" | "decoration", id, items: {id: n}, coins, kokoro}.
const GIFT_COINS: Array[int] = [300, 500, 800, 1300, 2000, 3000]
const GIFT_KOKORO: Array[int] = [10, 20, 35, 55, 80, 120]
const GIFT_GOODS: Array[int] = [3, 4, 5, 6, 8, 10]


func _heart_gift(who: String, salt: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(salt + who + str(game.now()))
	game.record(StringName("hearts_full_" + who))
	var prof: CustomerProfile = profile_of(who)
	var tier: int = clampi(int(prof.tier.tier) if prof != null and prof.tier != null else 0, 0, GIFT_COINS.size() - 1)
	var night: bool = prof != null and prof.night
	var keep: String = keepsake_of(who)
	var id: String = keep
	var kind: String = "keepsake"
	if keep.is_empty():
		kind = "decoration"
		var pool: Array = MarketGrid.all_pieces().filter(func(d: BuildPieceData) -> bool:
			return d.category == BuildPieceData.Category.DECORATION and not d.fixed and not d.tags.has("gift") and d.cost > 0 \
				and d.unlock_level <= game.level)
		id = String((pool[rng.randi() % pool.size()] as BuildPieceData).id) if not pool.is_empty() else ""
	if not id.is_empty():
		game.build_inventory[id] = int(game.build_inventory.get(id, 0)) + 1
		if kind == "keepsake":
			game.record(StringName("keepsake_" + who))
	var loved: Array[ItemData] = []
	for item: ItemData in game.items.values():
		if prof != null and prof.favourite_goods.has(String(item.store)) and OrderRules.orderable(game, item):
			loved.append(item)
	loved.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.price > b.price or (a.price == b.price and String(a.id) < String(b.id)))
	var items: Dictionary = {}
	for item: ItemData in loved.slice(0, 2):
		items[String(item.id)] = GIFT_GOODS[tier]
		game.add_item(item.id, GIFT_GOODS[tier])
	var coins: int = GIFT_COINS[tier] / (2 if night else 1)  # (a spirit gives more kokorozuke, fewer coins)
	var kokoro: int = GIFT_KOKORO[tier] * (3 if night else 2) / 2
	game.coins += coins
	game.kokorozuke += kokoro
	game.earn("gifts", coins, kokoro)
	return {"kind": kind, "id": id, "items": items, "coins": coins, "kokoro": kokoro}


func _is_night_guest(who: String) -> bool:
	var profile: CustomerProfile = profile_of(who)
	return profile != null and profile.night


## D1220: a customer's profile, wherever it is kept (the town's customers, the island's): null for anyone else.
const PROFILE_FOLDERS: Array[String] = ["res://data/customers", "res://data/customers_island"]


static func profile_of(who: String) -> CustomerProfile:
	if who.is_empty() or who.contains("/") or who.contains("."):
		return null
	for folder: String in PROFILE_FOLDERS:
		var path: String = "%s/%s.tres" % [folder, who]
		if ResourceLoader.exists(path):
			return load(path) as CustomerProfile
	return null


## D1220: whether the player has ever talked with them (their talk icon goes, their orders show).
static func talked(state: GameState, who: String) -> bool:
	return int(state.lifetime.get("talked_" + who, 0)) > 0


## D1220 (the owner: "their hearts stay full, never reset like before, as a citizen's"): filled once, full for good.
static func hearts_full(state: GameState, who: String) -> bool:
	return int(state.lifetime.get("hearts_full_" + who, 0)) > 0 or int(state.hearts.get(who, 0)) >= HEARTS_FULL


## D1220: one more heart (a request given, an order delivered in time): at the tenth, their gift, once ever; full,
## they stay full. Returns {hearts, gift (the gift given now, {} none)}.
func _heart_up(who: String, salt: String) -> Dictionary:
	if hearts_full(game, who):
		game.hearts[who] = HEARTS_FULL
		return {"hearts": HEARTS_FULL, "gift": {}}
	var hearts: int = mini(HEARTS_FULL, int(game.hearts.get(who, 0)) + 1)
	game.hearts[who] = hearts
	var gift: Dictionary = _heart_gift(who, salt) if hearts >= HEARTS_FULL else {}
	return {"hearts": hearts, "gift": gift}


func _expire_orders(_r: BackendRequest) -> BackendResult:
	var gone: Array = []
	for o: Variant in game.taken.duplicate():
		var order: Dictionary = o
		if int(order.ends) > game.now():
			continue
		OrderRules.give_back(game, order)  # (D816)
		game.taken.erase(order)
		var who := String(order.who)
		if not hearts_full(game, who):  # (D1220: late, -1 heart; full ones stay full)
			if int(game.hearts.get(who, 0)) > 0:
				game.tally("hearts_lost")
			game.hearts[who] = maxi(0, int(game.hearts.get(who, 0)) - 1)
		game.tally("expired")
		game.record(&"order_missed")  # (polish-05 §6, D1246: the market mood)
		game.away_until[who] = game.now() + OrderRules.AWAY_SECONDS
		if int(order.get("tier", 0)) >= RarityTier.Tier.RARE:
			game.rare_dip_until = game.now() + OrderRules.RARE_DIP_SECONDS
		gone.append(who)
	var out := _ok()
	out.data = {"gone": gone}
	return out


# --- the farm store (game-flow.md v3 section 7) -----------------------------------------------------------------------

## D448 (the owner 13 Dec: "can't buy more than 10 in Tama's store; check Iwao's too"): the most of a thing bought at
## once (seeds counted one by one: 99 packets of 5).
const BUY_MOST: int = 999

func _buy_seeds(r: BackendRequest) -> BackendResult:
	var crop: ItemData = game.items.get(StringName(r.payload.get("crop", ""))) as ItemData
	var n: int = int(r.payload.get("count", 1))
	if crop == null or crop.kind != ItemData.Kind.CROP or n <= 0 or n > BUY_MOST:  # (D448: was 50 seeds: 10 packets)
		return _no(&"bad_request")
	if crop.unlock_level > game.level:
		return _no(&"locked")
	if crop.rare or crop.seed_cost <= 0:  # (D1103: rare seeds are the rare corner's, for kokorozuke: never free for coins)
		return _no(&"bad_request")
	var cost: int = crop.seed_cost * n
	if not String(r.payload.get("by", "")).is_empty():  # (D1187: a helper: coins, else kokorozuke)
		if not staff_pay(game, cost, "seeds"):
			return _no(&"not_enough_coins")
	else:
		if game.coins < cost:
			return _no(&"not_enough_coins")
		game.coins -= cost
		game.spend("seeds", cost)
	game.seeds[String(crop.id)] = int(game.seeds.get(String(crop.id), 0)) + n
	var out := _ok()
	out.data = {"crop": String(crop.id), "count": n, "have": int(game.seeds[String(crop.id)])}
	return out


## Polish-03 #15 (the owner: "tools are consumables; each tool has a number of uses and is bought in stacks"): one use of
## a tool; false if the player has none. The one in hand wears down; worn out, the next one of the stack is taken.
static func use_tool(state: GameState, tool: String) -> bool:
	var have: int = int(state.farm_items.get(tool, 0))
	if have <= 0:
		return false
	var data: FarmItemData = state.farm_item_types.get(StringName(tool)) as FarmItemData
	var full: int = maxi(1, data.uses if data != null else 1)
	state.tool_save_carry += skill_bonus(state, "tool_save")  # (polish-03 #24: Careful hands: now and then a use is spared)
	if MilestoneStages.bonus(state, "mountain_cleared"):  # (D1302: Mountain cleared: tools last a little longer)
		state.tool_save_carry += MilestoneStages.BONUS_TOOLS
	if state.tool_save_carry >= 1.0:
		state.tool_save_carry -= 1.0
		return true
	var left: int = int(state.tool_wear.get(tool, full)) - 1
	if left <= 0:
		state.farm_items[tool] = have - 1
		if have - 1 <= 0:
			state.farm_items.erase(tool)
			state.tool_wear.erase(tool)
		else:
			state.tool_wear[tool] = full
	else:
		state.tool_wear[tool] = left
	return true


## All the uses left of a tool: the one in hand, and the stack's fresh ones.
static func tool_uses(state: GameState, tool: String) -> int:
	var have: int = int(state.farm_items.get(tool, 0))
	if have <= 0:
		return 0
	var data: FarmItemData = state.farm_item_types.get(StringName(tool)) as FarmItemData
	var full: int = maxi(1, data.uses if data != null else 1)
	return int(state.tool_wear.get(tool, full)) + (have - 1) * full


func _buy_farm_item(r: BackendRequest) -> BackendResult:
	var item: FarmItemData = game.farm_item_types.get(StringName(r.payload.get("item", ""))) as FarmItemData
	var n: int = int(r.payload.get("count", 1))
	if item == null or n <= 0 or n > BUY_MOST:  # (D448)
		return _no(&"bad_request")
	if item.unlock_level > game.level:
		return _no(&"locked")
	# (polish-03 #15: tools are bought in stacks and wear out: no more "bought once and kept")
	if game.coins < item.price * n:
		return _no(&"not_enough_coins")
	game.coins -= item.price * n
	game.spend("farm_items", item.price * n)
	game.farm_items[String(item.id)] = int(game.farm_items.get(String(item.id), 0)) + n
	var out := _ok()
	out.data = {"item": String(item.id), "have": int(game.farm_items[String(item.id)])}
	return out


func _use_farm_item(r: BackendRequest) -> BackendResult:
	var item: FarmItemData = game.farm_item_types.get(StringName(r.payload.get("item", ""))) as FarmItemData
	var field := String(r.payload.get("field", ""))
	if item == null or int(game.farm_items.get(String(item.id), 0)) <= 0:
		return _no(&"bad_request")
	var g: float = growth(game, field)
	if g < 0.0 or g >= 1.0:
		return _no(&"not_growing")
	var crop: ItemData = game.items.get(StringName(game.fields[field].crop)) as ItemData
	var left: float = (1.0 - g) * crop.grow_seconds
	game.fields[field]["planted_at"] = int(game.fields[field].planted_at) - int(round(left * item.amount))
	game.farm_items[String(item.id)] = int(game.farm_items[String(item.id)]) - 1
	var out := _ok()
	out.data = {"growth": growth(game, field), "have": int(game.farm_items[String(item.id)])}
	return out


func _sell_goods(r: BackendRequest) -> BackendResult:
	var item: ItemData = game.items.get(StringName(r.payload.get("item", ""))) as ItemData
	var n: int = int(r.payload.get("count", 1))
	if item == null or n <= 0:
		return _no(&"bad_request")
	if is_building_material(game, String(item.id)):  # (D750: materials are for building and crafting, never sold)
		return _no(&"bad_request")
	if game.count(item.id) < n:
		return _no(&"missing_ingredients")
	game.add_item(item.id, -n)
	var paid: int = item.price * n
	game.coins += paid
	game.earn("farm_sales", paid)
	var out := _ok()
	out.data = {"item": String(item.id), "count": n, "paid": paid}
	return out


# --- the orchard, the gathering edge, the storehouse's room (D89) -----------------------------------------------------

const GATHER_SECONDS: int = 600
const GATHER_MATERIALS: Array[String] = ["wood", "bamboo", "stone"]
## Polish-01 item 26: the forest's other finds and how many each spot gives (herbs a bunch; a mushroom or a beetle one).
const FOREST_FINDS: Dictionary = {"yomogi": 2, "matsutake": 1, "kabutomushi": 1}
## Storehouse upgrades: level -> [coins, wood, bamboo, stone] to reach the next level.
static func storehouse_upgrade_cost(at_level: int) -> Array:
	return [240 * at_level, 2 + 2 * at_level, 1 + 2 * at_level, 2 + 2 * at_level]  # (D447: coins ×3)


## The owner (11 Dec): "the storehouse should have unlimited room": always room (the refusals stay for a later limit).
func has_room(_n: int) -> bool:
	return true


## How far an orchard tree has got toward its next fruit (0..1), -1 for an empty plot.
static func fruit_progress(state: GameState, plot: String) -> float:
	if not state.orchard.has(plot):
		return -1.0
	var o: Dictionary = state.orchard[plot]
	var t: TreeData = state.tree_types.get(StringName(o.tree)) as TreeData
	if t == null:
		return 1.0
	if o.has("care"):  # (polish-03 #18: it waits for its care before it bears again)
		return 0.0
	var picked: int = int(o.get("picked_at", 0))
	var start: int = picked if picked > 0 else int(o.planted_at)
	var need: float = 8.0 if state.quick() else float(t.regrow_seconds if picked > 0 else t.first_seconds) / (1.0 + skill_bonus(state, "fruit_speed"))
	if (StaffSkills.working(state, "tree_talker", ["orchard"]) or StaffSkills.working(state, "trees_listen", ["orchard"])):  # (D501: Kazu talks to the trees)
		need /= StaffSkills.TREE_SOONER
	return clampf(float(state.now() - start) / maxf(need, 1.0), 0.0, 1.0)


## Polish-03 #18 (the owner: "after each harvest a plant randomly needs one care action before it will produce again:
## flowers water, fruit trees remove worms, bushes and tea prune, bamboo clear old shoots; if it isn't done, that plant
## gives no harvest next cycle"): the care a plant waits for ("" none).
const CARE_CHANCE: float = 0.5
const CARE_WORDS: Dictionary = {"water": "Water it", "worms": "Remove the worms", "prune": "Prune it", "clear_shoots": "Clear the old shoots"}
const _WORDS_CARE: Array = ["Water it", "Remove the worms", "Prune it", "Clear the old shoots"]  # i18n


static func care_needed(state: GameState, plot: String) -> String:
	return String((state.orchard.get(plot, {}) as Dictionary).get("care", ""))


## The care given (by the player, or the orchard keeper with "by"): it grows fruit again. D410 (the owner 12 Dec:
## "when the trees need care I can't carry on, I have to wait; change it"): care given late no longer loses the cycle
## (its timer restarted from the care before): the fruit grows on from the last harvest, ripe at once if its time has
## passed.
##   care_plant {plot}
## D631 (the owner, "Not possible right now" on Clear the old shoots: "the care after a harvest should always work, with
## no time limit; and it costs a few coins"): asked when there is nothing left to do (an orchard keeper got there
## first) it is no refusal, nothing happens; the player's own care costs CARE_COINS (a keeper's is part of their wage).
const CARE_COINS: int = 5


func _care_plant(r: BackendRequest) -> BackendResult:
	var plot := String(r.payload.get("plot", ""))
	if not game.orchard.has(plot):
		return _no(&"bad_request")
	if care_needed(game, plot).is_empty():
		var nothing := _ok()
		nothing.data = {"care": ""}
		return nothing
	var by_staff: bool = r.payload.has("by")
	if not by_staff and game.coins < CARE_COINS:
		return _no(&"not_enough_coins")
	if not by_staff:
		game.coins -= CARE_COINS
		game.spend("trees", CARE_COINS)
	var o: Dictionary = game.orchard[plot]
	var care: String = String(o.care)
	o.erase("care")
	game.add_xp(2)
	game.record(&"care")
	game.record(StringName("care_" + care))
	var out := _ok()
	out.data = {"care": care}
	return out


func _buy_sapling(r: BackendRequest) -> BackendResult:
	var t: TreeData = game.tree_types.get(StringName(r.payload.get("tree", ""))) as TreeData
	if t == null:
		return _no(&"bad_request")
	if t.unlock_level > game.level:
		return _no(&"locked")
	if game.coins < t.sapling_cost:
		return _no(&"not_enough_coins")
	game.coins -= t.sapling_cost
	game.spend("trees", t.sapling_cost)
	game.saplings[String(t.id)] = int(game.saplings.get(String(t.id), 0)) + 1
	var out := _ok()
	out.data = {"tree": String(t.id), "have": int(game.saplings[String(t.id)])}
	return out


## Trees planted anywhere on the farm (D129, like Hibi Town: "trees can be planted anywhere"): their key is
## "tree:<x>:<z>" in decimetres; inside the farm's meadow, and this far from any other tree.
const FREE_TREE_AREA: Rect2 = Rect2(-40.0, -29.0, 80.0, 56.0)
const FREE_TREE_SPACING: float = 2.0


static func free_tree_key(at: Vector3) -> String:
	return "tree:%d:%d" % [roundi(at.x * 10.0), roundi(at.z * 10.0)]


static func free_tree_position(key: String) -> Vector3:
	var parts: PackedStringArray = key.split(":")
	if parts.size() != 3:
		return Vector3.INF
	return Vector3(float(parts[1]) / 10.0, 0.0, float(parts[2]) / 10.0)


func _plant_tree(r: BackendRequest) -> BackendResult:
	var plot := String(r.payload.get("plot", ""))
	var tree := String(r.payload.get("tree", ""))
	if not (plot.begins_with("orchard:") or plot.begins_with("tree:")) or not game.tree_types.has(StringName(tree)):
		return _no(&"bad_request")
	if game.orchard.has(plot):
		return _no(&"field_busy")
	if plot.begins_with("tree:"):  # (free ground)
		# D630 (the owner: "why can't a tree be planted anywhere like the objects? change it"): anywhere on the farm's
		# own land, like any object (no tree meadow, no room kept round it); on water only a bought water
		var at: Vector3 = free_tree_position(plot)
		if at == Vector3.INF:
			return _no(&"not_here")
		if not FarmLandRules.on_farm_land(game, Vector2(at.x, at.z)):
			return _no(&"outside_land")  # (D582)
	if int(game.saplings.get(tree, 0)) <= 0:
		return _no(&"no_saplings")
	game.saplings[tree] = int(game.saplings[tree]) - 1
	game.orchard[plot] = {"tree": tree, "planted_at": game.now(), "picked_at": 0}
	game.record(StringName("plant_" + tree))  # (polish-03 #37: the Trees and plants book)
	game.add_xp(5)
	game.record(&"plant_tree")
	return _ok()


## Polish-04 #12 (the owner: "trees, bushes and other plants can be selected and moved in the normal build mode"): a
## tree planted on free ground moved to another free spot: {from, to} keys ("tree:<x>:<z>"); it keeps its kind, its
## age and its fruit. The new spot follows the planting rules (in the meadow, room round it).
func _move_tree(r: BackendRequest) -> BackendResult:
	var from := String(r.payload.get("from", ""))
	var to := String(r.payload.get("to", ""))
	if not from.begins_with("tree:") or not to.begins_with("tree:") or not game.orchard.has(from):
		return _no(&"bad_request")
	if from == to:
		return _ok()
	if game.orchard.has(to):
		return _no(&"field_busy")
	var at: Vector3 = free_tree_position(to)
	if at == Vector3.INF:
		return _no(&"not_here")
	if not FarmLandRules.on_farm_land(game, Vector2(at.x, at.z)):
		return _no(&"outside_land")  # (D582; D630: anywhere on the farm's land, like any object)
	game.orchard[to] = game.orchard[from]
	game.orchard.erase(from)
	return _ok()


func _pick_fruit(r: BackendRequest) -> BackendResult:
	var plot := String(r.payload.get("plot", ""))
	if fruit_progress(game, plot) < 1.0:
		return _no(&"not_ready")
	var t: TreeData = game.tree_types.get(StringName(game.orchard[plot].tree)) as TreeData
	var also: bool = not String(t.also).is_empty() and t.also_count > 0 and game.items.has(t.also)
	if not has_room(t.fruit_count + (t.also_count if also else 0)):
		return _no(&"storehouse_full")
	game.add_item(t.fruit, t.fruit_count)
	if also:  # (D583: the bamboo grove gives bamboo too)
		game.add_item(t.also, t.also_count)
		game.record(StringName("grow_" + String(t.also)), t.also_count)
	var fruit: ItemData = game.items.get(t.fruit) as ItemData
	game.add_xp((fruit.xp if fruit != null else 2) * t.fruit_count)
	game.record(StringName("grow_" + String(t.fruit)), t.fruit_count)
	game.orchard[plot]["picked_at"] = game.now()
	var rng := RandomNumberGenerator.new()  # (polish-03 #18: now and then it needs its care before the next fruit)
	rng.seed = hash("%s:%d:care" % [plot, game.now()])
	if rng.randf() < CARE_CHANCE and not String(t.care).is_empty():
		game.orchard[plot]["care"] = String(t.care)
	game.record(&"harvest")
	game.tally("harvests", t.fruit_count)
	var out := _ok()
	out.data = {"item": String(t.fruit), "count": t.fruit_count, "also": String(t.also) if also else "", "also_count": t.also_count if also else 0}
	return out


## When a gathering spot can be gathered again (0 when ready now): its last find's own time (polish-02 #31).
static func gather_left(state: GameState, spot: String) -> int:
	if not state.gathered.has(spot):
		return 0
	return maxi(0, int(state.gathered[spot]) + int(state.gather_wait.get(spot, GATHER_SECONDS)) - state.now())


# --- polish-02 #31: the forest's finds ---------------------------------------------------------------------------------

const FINDS_DIR: String = "res://data/forest/finds"
## Polish-03 #39: the Mountain's first floor opens at this Town level (docs/mountain.md).
const MOUNTAIN_LEVEL: int = 8  # (polish-05 §2, D1244: the mountain at level 8, its chapter "The mountain path"; was 4)
## Polish-03 #38–39: the places where things are gathered with tools: [their layout, their finds]. A spot is
## "gather:<place>:<piece index>".
const GATHER_PLACES: Dictionary = {"forest": ["res://data/forest/forest_base.tres", "res://data/forest/finds"],
	"mountain": ["res://data/mountain/mountain_base.tres", "res://data/mountain/finds"],
	"island": ["res://data/island/island_base.tres", "res://data/island/finds"]}  # (D832)
static var _finds_by_place: Dictionary = {}
static var _layouts: Dictionary = {}


## The forest's finds (the Woods), or another gathering place's.
static func forest_finds(place: String = "forest") -> Array[ForestFindData]:
	if not _finds_by_place.has(place):
		var list: Array[ForestFindData] = []
		var dir: String = String(GATHER_PLACES.get(place, ["", ""])[1])
		for f: String in (ResourceLoader.list_directory(dir) if not dir.is_empty() else PackedStringArray()):
			var d := load(dir.path_join(f.trim_suffix(".remap"))) as ForestFindData if f.contains(".tres") else null
			if d != null:
				list.append(d)
		list.sort_custom(func(a: ForestFindData, b: ForestFindData) -> bool: return String(a.id) < String(b.id))
		_finds_by_place[place] = list
	return _finds_by_place[place]


## Every gathering place's finds (the books, an item's "where it comes from").
static func all_finds() -> Array[ForestFindData]:
	var out: Array[ForestFindData] = []
	for place: String in GATHER_PLACES:
		out.append_array(forest_finds(place))
	return out


## A spot's group, from its place's own layout (never the client's word): what stands at piece `index`.
static func forest_group(index: int, place: String = "forest") -> String:
	if not _layouts.has(place):
		_layouts[place] = load(String(GATHER_PLACES.get(place, [""])[0])) as PlaceLayout if GATHER_PLACES.has(place) else null
	var layout: PlaceLayout = _layouts[place]
	if layout == null or index < 0 or index >= layout.pieces.size():
		return ""
	var piece: PlacePiece = layout.pieces[index]
	if piece.kind == PlacePiece.Kind.GATHER:
		return group_of(piece)
	return clearing_group(piece)


## Polish-04 #30 (the owner: "clearing tools work on everything in the forest: every tree, rock and bush there,
## decorative ones included"): the woods' own trees (the saw), stones (the pickaxe) and plants (the sickle); "" for
## what is not nature (the signpost, the shrine, lanterns, the store).
static func clearing_group(piece: PlacePiece) -> String:
	var path: String = piece.model.resource_path if piece.model != null else ""
	if piece.kind == PlacePiece.Kind.TREE:
		return "bamboo" if path.contains("bamboo") else "tree"
	if piece.kind != PlacePiece.Kind.DECORATION:
		return ""
	if path.contains("rock") or path.contains("lawn_stone") or path.contains("boulder"):
		return "rock"
	if path.contains("fern") or path.contains("weed") or path.contains("grass_tall") or path.contains("lawn_flowers") or path.contains("bush"):
		return "herb"
	return ""


## The gathering place of a spot ("forest", "mountain") or "".
static func gather_place(spot: String) -> String:
	for place: String in GATHER_PLACES:
		if spot.begins_with("gather:%s:" % place):
			return place
	return ""


## What kind of thing a forest piece is, by its model (polish-03 #16): a tree (the saw), bamboo (the saw), rocks (the
## pickaxe), herbs (the sickle), mulberries and mushrooms (the basket), shoots and clay (the shovel), an old tree where
## the insects are (critter: the bug net) or a wild hare (the trap).
static func group_of(piece: PlacePiece) -> String:
	var path: String = piece.model.resource_path if piece.model != null else ""
	# D515: the woods' wild fruit trees, berry bushes, flowers and bees: each its own group (a persimmon tree always
	# gives persimmons)
	for k: String in WILD_GROUPS:
		if path.get_file().begins_with(k):
			return String(WILD_GROUPS[k])
	if path.contains("driftwood"):  # (D832: the island's shore)
		return "driftwood"
	if path.contains("tide_pool"):
		return "tidepool"
	if path.contains("fishing_rock"):  # (D833: the island's fish, with the rod)
		return "fishing_rock"
	if path.contains("seaweed"):
		return "seaweed"
	if path.contains("ore_vein"):  # (polish-03 #39: the mountain's ore veins, its serows and chestnut trees)
		return "ore"
	if path.contains("serow"):
		return "serow"
	if path.contains("chestnut"):
		return "forage"
	if path.contains("rock"):
		return "rock"
	if path.contains("bamboo"):
		return "bamboo"
	if path.contains("fern"):
		return "herb"
	if path.contains("mushroom") or path.contains("bush_kuwa"):
		return "forage"
	if path.contains("shoots"):
		return "dig"
	if path.contains("hare"):
		return "animal"
	if path.contains("tree_maple") or path.contains("tree_ginkgo"):
		return "critter"
	return "tree"


const WILD_GROUPS: Dictionary = {"tree_persimmon": "fruit_persimmon", "tree_plum": "fruit_ume", "tree_yuzu": "fruit_yuzu",
	"tree_peach": "fruit_peach", "bush_blueberry": "berry_blueberry", "bush_yusura": "berry_yusura",
	"hydrangea_bush": "flower_ajisai", "flowers_kiku": "flower_kiku", "wild_bee_nest": "wild_hive"}


## The find standing at a forest spot now: drawn from its group by rarity shares, the same all through one growth
## (seeded by the spot and when it was last gathered), so the view, the rules and a helper all see the same.
static func forest_find(state: GameState, spot: String) -> ForestFindData:
	var place: String = gather_place(spot)
	var group: String = forest_group(int(spot.get_slice(":", 2)), place) if not place.is_empty() else ""
	var pool: Array[ForestFindData] = []
	var total: float = 0.0
	# (D512: with the Gathering skills the rare ones come more often: rare and up weigh more)
	var rare_boost: float = 1.0 + 2.0 * skill_bonus(state, "gather_yield")
	for f: ForestFindData in (forest_finds(place) if not place.is_empty() else [] as Array[ForestFindData]):
		if String(f.group) == group:
			pool.append(f)
			total += f.weight * (rare_boost if int(f.tier) >= RarityTier.Tier.RARE else 1.0)
	if pool.is_empty():
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d" % [spot, int(state.gathered.get(spot, 0))])
	var roll: float = rng.randf() * total
	for f: ForestFindData in pool:
		roll -= f.weight * (rare_boost if int(f.tier) >= RarityTier.Tier.RARE else 1.0)
		if roll <= 0.0:
			return f
	return pool.back()


func _gather(r: BackendRequest) -> BackendResult:
	var spot := String(r.payload.get("spot", ""))
	if not gather_place(spot).is_empty():  # (the Woods, the Mountain)
		if gather_place(spot) == "mountain" and game.level < MOUNTAIN_LEVEL:
			return _no(&"locked")
		if gather_place(spot) == "mountain" and not MountainClear.spot_open(game, spot):
			return _no(&"area_uncleared")  # (D772: its area is cleared first)
		if gather_place(spot) == "island" and not IslandRules.can_go(game):
			return _no(&"locked")  # (D832: the ship first)
		return _gather_forest(spot, r)
	var material := String(r.payload.get("material", ""))
	if not spot.begins_with("gather:") or not (GATHER_MATERIALS.has(material) or FOREST_FINDS.has(material)):
		return _no(&"bad_request")
	if FOREST_FINDS.has(material) and not spot.begins_with("gather:forest:"):
		return _no(&"bad_request")
	if gather_left(game, spot) > 0:
		return _no(&"not_ready")
	if material == "kabutomushi" and not use_tool(game, "net"):
		return _no(&"needs_net")
	var n: int = 2 + (hash(spot + str(game.now() / 60)) % 2)  # (2 or 3: the rules decide, never the client)
	if FOREST_FINDS.has(material):
		n = int(FOREST_FINDS[material])
	if StaffSkills.of(game, String(r.payload.get("by", ""))) in ["gentle_giant", "strong_arms"]:  # (D501: Iwao; D527: Aka-oni)
		n += 1
	if not has_room(n):
		return _no(&"storehouse_full")
	game.add_item(StringName(material), n)
	game.gathered[spot] = game.now()
	game.add_xp(2)
	game.record(&"gather")
	game.record(StringName("gather_" + gather_place(spot)))  # (D915: where: "gather_island"…)
	var out := _ok()
	out.data = {"item": material, "count": n}
	_drop(out, "gather", r)
	return out


## Polish-02 #31: a forest find taken with its tool (the clearing tool or the net); the spot grows back on its own time.
func _gather_forest(spot: String, r: BackendRequest) -> BackendResult:
	var find: ForestFindData = forest_find(game, spot)
	if find == null:
		return _no(&"bad_request")
	if gather_left(game, spot) > 0:
		return _no(&"not_ready")
	if game.items.has(find.tool):  # (polish-03 #39: an animal calmed with food: one of it is given, used up)
		if game.count(find.tool) < 1:
			return _no(StringName("needs_food_" + String(find.tool)))
		game.add_item(find.tool, -1)
		if gather_place(spot) == "mountain":  # (polish-05 Chapter 13: "Catch or calm a wild mountain animal")
			game.record(&"mountain_animal")
	elif not use_tool(game, String(find.tool)):  # (polish-03 #15: one use of its tool)
		return _no(StringName("needs_" + String(find.tool)))
	var by: String = String(r.payload.get("by", ""))  # (D1179: where a gatherer last worked: seen there next time)
	if game.staff.has(by):
		(game.staff[by] as Dictionary)["last_spot"] = spot
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d:n" % [spot, game.now() / 60])  # (the rules decide how many, never the client)
	var n: int = rng.randi_range(find.amount.x, find.amount.y)
	var luck: float = skill_bonus(game, "gather_yield")
	n = int(round(float(n) * (1.0 + luck)))  # (polish-03 #24: the Gathering skills)
	# D511 (the owner: "the chance of dropping depends on the skill tree: sometimes a bonus, sometimes nothing"):
	# nothing GATHER_NOTHING (less with the Gathering skills), a double haul GATHER_BONUS (more with them)
	var roll: float = rng.randf()
	var nothing: bool = roll < gather_nothing_chance(game)
	var bonus: bool = not nothing and roll > 1.0 - gather_bonus_chance(game)
	if nothing:
		n = 0
	elif bonus:
		n *= 2
	if n > 0:
		game.add_item(find.item, n)
	var extra: String = ""  # (D599: rocks may give an iron ore or a lump of clay too)
	if n > 0 and not find.extras.is_empty():
		var pick: float = rng.randf()
		for k: Variant in find.extras:
			pick -= float(find.extras[k])
			if pick < 0.0 and game.items.has(StringName(String(k))):
				extra = String(k)
				game.add_item(StringName(extra), 1)
				break
	game.gathered[spot] = game.now()
	game.gather_wait[spot] = find.respawn_seconds
	game.add_xp(2 + 2 * int(find.tier))
	game.record(&"gather")
	game.record(StringName("gather_" + gather_place(spot)))  # (D915: where: "gather_island"…)
	game.record(StringName("find_" + String(find.id)))
	var out := _ok()
	out.data = {"item": String(find.item), "count": n, "find": String(find.id), "tier": int(find.tier), "nothing": nothing, "bonus": bonus,
		"extra": extra}
	if not nothing:
		_drop(out, "gather", r)
	return out


## D511: the chance a gathering gives nothing (20%, down to 5% with the Gathering skills) and of a double haul (10%,
## up to 40%).
const GATHER_NOTHING: float = 0.2
const GATHER_BONUS: float = 0.1


static func gather_nothing_chance(state: GameState) -> float:
	return clampf(GATHER_NOTHING - skill_bonus(state, "gather_yield") * 0.5, 0.05, GATHER_NOTHING)


static func gather_bonus_chance(state: GameState) -> float:
	return clampf(GATHER_BONUS + skill_bonus(state, "gather_yield"), GATHER_BONUS, 0.4)


func _upgrade_storehouse(_r: BackendRequest) -> BackendResult:
	var cost: Array = storehouse_upgrade_cost(game.storehouse_level)
	if game.coins < int(cost[0]):
		return _no(&"not_enough_coins")
	for i: int in 3:
		if game.count(StringName(GATHER_MATERIALS[i])) < int(cost[i + 1]):
			return _no(&"missing_ingredients")
	game.coins -= int(cost[0])
	game.spend("upgrades", int(cost[0]))
	for i: int in 3:
		game.add_item(StringName(GATHER_MATERIALS[i]), -int(cost[i + 1]))
	game.storehouse_level += 1
	game.add_xp(15)
	var out := _ok()
	out.data = {"level": game.storehouse_level, "capacity": GameState.storehouse_capacity(game.storehouse_level)}
	return out


# --- staff (game-flow.md v3 section 4; D90) ----------------------------------------------------------------------------

const STAFF_MAX_LEVEL: int = 5
## Polish-03 #22 (the owner: "three farm staff roles: crop keeper (crops and rice plots), animal keeper (all pens and
## fish ponds), orchard keeper (trees, bushes, flowers, bamboo, including the care actions). Staff do order items
## first; more staff in a role makes that role faster"): a farm helper's job is one of the three roles.
## D407 (the owner 12 Dec): "factories" (a factory keeper: keeps every farm factory going). D419: "orders" (an order
## keeper: grows, makes, buys seeds for the player's taken orders and delivers them) replaces the delivery job
## ("errands": a farm helper on it from before works as an order keeper).
const HELPER_JOBS: Array[String] = ["fields", "factories", "animals", "orchard", "orders", "fishing", "gather"]  # (D796, the owner: "the same order in every job picker: crops, factories, animals, orchard…")
# (D530: gather again: Iwao, Kago; D444, the owner 13 Dec: "the fisherman can be hired too": a helper fishes the farm's fishing spots into the storehouse)
## (an older save's helper on another job keeps it until it is changed: its work still runs)
const OLD_HELPER_JOBS: Array[String] = ["gather", "fishing", "workshop:sweets_kitchen", "workshop:tea_roaster", "workshop:tofu_press",
	"workshop:smokehouse"]


## Orders the player took (sellers' orders don't use the player's slots).
func player_orders() -> int:
	var n: int = 0
	for o: Variant in game.taken:
		if not (o as Dictionary).has("staff"):
			n += 1
	return n


## How many sellers a store holds at its level: 1 at lv1-2, 2 at lv3, 3 at lv4.
static func sellers_allowed(store_level: int) -> int:
	return 1 if store_level <= 2 else store_level - 1


## Polish-02 #30: what a helper did in the last game day (24 minutes): [when, action, item, count], newest last.
const WORK_LOG_SECONDS: int = 1440
const WORK_LOG_MAX: int = 60


func _log_work(s: Dictionary, action: String, out: BackendResult, r: BackendRequest) -> void:
	var item := String(out.data.get("item", ""))
	if item.is_empty() and r != null:
		item = String(r.payload.get("crop", r.payload.get("recipe", r.payload.get("material", ""))))
	if action == "craft" and r != null:  # (the good a recipe makes)
		var recipe: RecipeData = game.recipes.get(StringName(item)) as RecipeData
		item = String(recipe.output) if recipe != null else item
	var log: Array = s.get("log", [])
	# (D940: what it paid, an order's coins and tip, its kokorozuke: the order keeper's 24 minutes in coins too)
	log.append([game.now(), action, item, int(out.data.get("count", 1)),
		int(out.data.get("coins", 0)) + int(out.data.get("tip", 0)) if action in ["deliver_order", "give_request", "fill_order"] else 0,
		int(out.data.get("fox", 0)) if action in ["deliver_order", "give_request", "fill_order"] else 0])
	while not log.is_empty() and (int(log[0][0]) < game.now() - WORK_LOG_SECONDS or log.size() > WORK_LOG_MAX):
		log.pop_front()
	s["log"] = log


## D941: the coins the order keeper rushed with in the last 24 minutes (older entries dropped).
static func keeper_rush_spent(state: GameState, who: String) -> int:
	var s: Dictionary = state.staff.get(who, {})
	var rl: Array = s.get("rush_log", [])
	while not rl.is_empty() and int(rl[0][0]) < state.now() - WORK_LOG_SECONDS:
		rl.pop_front()
	var n: int = 0
	for e: Variant in rl:
		n += int(e[1])
	return n


## #30: a helper's work in the last 24 minutes.
static func work_log(state: GameState, who: String) -> Array:
	var out: Array = []
	for e: Variant in (state.staff.get(who, {}) as Dictionary).get("log", []):
		if int(e[0]) >= state.now() - WORK_LOG_SECONDS:
			out.append(e)
	return out


## #30: a hired one's contract runs day by day: paid at the game day's midnight; the seconds until then.
static func contract_left(state: GameState) -> int:
	return day_start(game_day(state.now()) + 1) - state.now()


func _hire_staff(r: BackendRequest) -> BackendResult:
	var base := GameState.staff_base(String(r.payload.get("who", "")))
	var d: StaffData = game.staff_type(base)
	if d == null:
		return _no(&"bad_request")
	var who: String = game.next_staff_key(base)  # (D406: another of the same type: "<id>#2"...)
	if d.unlock_level > game.level:
		return _no(&"locked")
	if d.fixed_job == "take_orders" and role_count(game, "take_orders") >= TAKERS_MOST:
		return _no(&"too_many_takers")  # (D449)
	var first_job: String = d.fixed_job
	if d.role == StaffData.Role.GUARD:  # (D1118, D1122: a guard starts at a post with room, the bansho first)
		first_job = ThiefRules.post_with_room(game, "night" if d.shift == "night" else "day")
		if first_job.is_empty():
			return _no(&"too_many_guards")
	if game.coins < d.hire_cost:
		return _no(&"not_enough_coins")
	game.coins -= d.hire_cost
	game.spend("hiring", d.hire_cost)
	game.staff[who] = {"job": first_job, "level": maxi(1, d.start_level), "xp": 0, "hired": game.now()}
	game.record(&"hire")
	var out := _ok()
	out.data = {"who": who}
	return out


func _assign_staff(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	var job := String(r.payload.get("job", ""))
	var d: StaffData = game.staff_type(String(who))
	if d == null or not game.staff.has(who) or not d.fixed_job.is_empty():
		return _no(&"bad_request")
	if d.role == StaffData.Role.GUARD:  # (D1122: a guard goes to a post with room, or off duty)
		if job == "":
			game.staff[who]["job"] = ""
			return _ok()
		if not ThiefRules.is_guard_job(job):
			return _no(&"bad_request")
		var uid: String = ThiefRules.post_of(game, job)
		if ThiefRules.job_for_post(game, uid) != job:
			return _no(&"bad_request")
		if ThiefRules.watch_count(game, uid, ThiefRules.watch_of(game, who), who) >= ThiefRules.config().guards_per_post:
			return _no(&"post_full")  # (D1325: four of each watch)
		game.staff[who]["job"] = job
		return _ok()
	if d.role == StaffData.Role.SELLER and job == "take_orders":
		if String(game.staff[who].job) != "take_orders" and role_count(game, "take_orders") >= TAKERS_MOST:
			return _no(&"too_many_takers")  # (D449: four order takers at most)
	elif d.role == StaffData.Role.SELLER and job != "":  # (D845: "" takes them off: no job, always allowed)
		var store := job.trim_prefix("store:")
		var t: TownBuildingData = game.lot_type(StringName(store))
		if not job.begins_with("store:") or t == null or t.kind != TownBuildingData.Kind.SHOP:
			return _no(&"bad_request")
		# D530 (the owner: "a place has one seller by day and one by night: another of the same shift replaces the
		# one there (who has no job then); a shift with nobody, they are added"): never refused, never the other shift
		for x: String in game.sellers_at(store, true):
			if x != who and game.staff_type(x) != null and game.staff_type(x).shift == d.shift:
				game.staff[x]["job"] = ""
	elif job != "" and not HELPER_JOBS.has(job):
		return _no(&"bad_request")
	if job == "orders" and String(game.staff[who].job) != "orders" and role_count(game, "orders") >= KEEPERS_MOST:
		return _no(&"too_many_keepers")  # (D722: four order keepers at most)
	if job == "gather":  # (D808: opens at level 8; assigning it, again too, starts a one-day contract)
		if game.level < GatherHelper.UNLOCK_LEVEL:
			return _no(&"locked")
		GatherHelper.start_contract(game, who)
	game.staff[who]["job"] = job
	return _ok()


func _let_go(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	if not game.staff.has(who):
		return _no(&"bad_request")
	game.coins += GatherHelper.allowance(game, who)  # (D808: what is left of his allowance comes back)
	game.staff.erase(who)
	for o: Variant in game.taken:  # (their order comes back to the player)
		if String((o as Dictionary).get("staff", "")) == who:
			(o as Dictionary).erase("staff")
	return _ok()


## The day's wages, at its close: as much as the purse holds (no debt).
func _pay_wages(_r: BackendRequest) -> BackendResult:
	var due: int = game.wages()
	var paid: int = mini(due, game.coins)
	game.coins -= paid
	if paid > 0:
		game.spend("wages", paid)
	var out := _ok()
	out.data = {"due": due, "paid": paid}
	return out


## D447 (the owner 13 Dec: "every staff level is upgraded by the player: coins, night coins, goods and materials"):
## the next level's price: coins, kokorozuke, a good of their trade (rice for a farm helper, mochi for a seller, green
## tea for a tsukumogami) and materials; {} at the top.
static func staff_upgrade_cost(state: GameState, who: String) -> Dictionary:
	var s: Dictionary = state.staff.get(who, {})
	var d: StaffData = state.staff_type(who)
	var at: int = int(s.get("level", 1))
	if s.is_empty() or d == null or at >= STAFF_MAX_LEVEL:
		return {}
	var good: String = "rice" if d.role == StaffData.Role.HELPER else ("mochi" if d.role == StaffData.Role.SELLER else "green_tea")
	var items: Dictionary = Materials.upgrade_items(at).duplicate()
	items[good] = int(items.get(good, 0)) + 4 * at
	return {"coins": int(round(UPGRADE_PRICE * 200.0 * pow(at, 1.5) / 10.0)) * 10, "fox": 2 * at, "items": items}


func _upgrade_staff(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	var cost: Dictionary = staff_upgrade_cost(game, who)
	if cost.is_empty():
		return _no(&"max_level")
	if game.coins < int(cost.coins) or game.fox < int(cost.fox):
		return _no(&"not_enough")
	if not Materials.has_all(game, cost.items):
		return _no(&"not_enough_materials")
	Materials.take(game, cost.items)
	game.coins -= int(cost.coins)
	game.fox -= int(cost.fox)
	game.spend("hiring", int(cost.coins), int(cost.fox))
	game.staff[who]["level"] = int(game.staff[who].level) + 1
	game.record(&"upgrade")
	var out := _ok()
	out.data = {"level": int(game.staff[who].level)}
	return out


## A job done teaches the one who did it (twice as fast at their favourite); every 8 × level, a level.
func _credit(who: String, action: String, out: BackendResult, r: BackendRequest = null) -> void:
	if not game.staff.has(who):
		return
	var s: Dictionary = game.staff[who]
	_log_work(s, action, out, r)
	var d: StaffData = game.staff_type(String(who))
	var fav: bool = d != null and not d.favourite.is_empty() and (String(s.job) == d.favourite
		or (String(s.job).begins_with("store:") and game.family_of(String(s.job).trim_prefix("store:")) == d.favourite))
	s["xp"] = int(s.xp) + (2 if fav else 1)  # (D447: kept as a count of their work; their level is the player's to raise)


# --- rarity's extras: tips and gifts (rarity.md section 2; D91) --------------------------------------------------------

const GIFT_EVERY: int = 600
const LEGENDARY_GIFT_FALLBACK: String = "decor_stone_lantern_tall_a"


## After a rare (or rarer) customer's purchase: a tip by the tier's chance (Mythic and Legendary always), a gift by
## its chance (seed packets, kitsunebi), a Legendary's unique decoration on the first visit. Rolled here, at most once
## every 10 minutes a customer; the client only names who.
func _customer_extras(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	var profile: CustomerProfile = profile_of(who)
	if profile == null or profile.tier == null:
		return _no(&"bad_request")
	if game.now() - int(game.gifts_at.get(who, 0)) < GIFT_EVERY:
		return _no(&"not_ready")
	game.gifts_at[who] = game.now()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(who + str(game.now()))
	var out := _ok()
	out.data = {"tip": 0, "gift": "", "count": 0}
	if int(profile.tier.tier) == RarityTier.Tier.MYTHIC and not Extras.blessed(game):  # (a happy Mythic spirit's favour: D93)
		game.blessing_until = game.now() + Extras.BLESSING_SECONDS
		out.data["blessing"] = true
	if rng.randf() < profile.tier.tip_chance:
		var tip: int = int(round(8 * profile.tier.spend_multiplier)) + rng.randi_range(0, 6)
		var kz: int = maxi(1, tip / (3 if profile.night else 4))  # (D250: a rare customer's tip is kokorozuke)
		game.kokorozuke += kz
		game.earn("tips", 0, kz)
		out.data.tip = kz
	out.data["rare"] = RareSeeds.roll(game, int(profile.tier.tier), false, "visit" + who)  # (D254)
	var first: bool = int(game.met.get(who, 0)) <= 1
	if int(profile.tier.tier) == RarityTier.Tier.LEGENDARY and first and not game.goals_done.has("gift_" + who):
		var piece: String = String(profile.first_visit_gift)
		if MarketGrid.piece_data(StringName(piece)) == null:
			piece = LEGENDARY_GIFT_FALLBACK
		game.build_inventory[piece] = int(game.build_inventory.get(piece, 0)) + 1
		game.goals_done.append("gift_" + who)
		out.data.gift = piece
		out.data.count = 1
	elif rng.randf() < profile.tier.gift_chance:
		if rng.randf() < 0.5:
			var crops: Array = game.items.values().filter(func(i: ItemData) -> bool: return i.kind == ItemData.Kind.CROP and i.unlock_level <= game.level)
			var crop: ItemData = crops[rng.randi() % crops.size()]
			game.seeds[String(crop.id)] = int(game.seeds.get(String(crop.id), 0)) + 3
			out.data.gift = "seeds:" + String(crop.id)
			out.data.count = 3
		else:
			var n: int = rng.randi_range(2, 5)
			game.kokorozuke += n
			out.data.gift = "kokorozuke"
			out.data.count = n
	return out


# --- the waters (game-flow.md v3 sections 8–9; D92) ---------------------------------------------------------------------

## river, lake, sea: [level, coins], each after the one before.
const WATERS: Dictionary = {"river": [4, 1500], "lake": [8, 4500], "sea": [9, 10000]}  # (polish-05 §2, D1244: the sea at 9, was 12)  # (D856, the owner: "water x5, farm and market")
const WATER_ORDER: Array[String] = ["river", "lake", "sea"]
## How long a fishing spot rests after a catch (seconds).
const FISH_SECONDS: Dictionary = {"river": 180, "lake": 300, "sea": 420}


func _open_water(r: BackendRequest) -> BackendResult:
	var water := String(r.payload.get("water", ""))
	if not WATERS.has(water) or game.waters_open.has(water):
		return _no(&"bad_request")
	var before: int = WATER_ORDER.find(water) - 1
	if before >= 0 and not game.waters_open.has(WATER_ORDER[before]):
		return _no(&"water_closed")
	if game.level < int(WATERS[water][0]):
		return _no(&"locked")
	if game.coins < int(WATERS[water][1]):
		return _no(&"not_enough_coins")
	game.coins -= int(WATERS[water][1])
	game.spend("land", int(WATERS[water][1]))
	game.waters_open.append(water)
	game.add_xp(30)
	game.record(&"open_water")
	return _ok()


## D659 (the owner: "for the farm helper and the fisherman, a time for each fish: about 18 s, shorter as they level up,
## to 8 s"): a helper's seconds a catch at their level (1–5).
static func helper_fish_seconds(level: int) -> int:
	return int(round(lerpf(18.0, 8.0, clampf((level - 1) / float(STAFF_MAX_LEVEL - 1), 0.0, 1.0))))


static func helper_fish_left(state: GameState, who: String) -> int:
	return maxi(0, int((state.staff.get(who, {}) as Dictionary).get("fish_next", 0)) - state.now())


static func fish_left(state: GameState, spot: String, water: String) -> int:
	if not state.fished.has(spot):
		return 0
	var rest: int = int(FISH_SECONDS.get(water, 300)) / (2 if Extras.blessed(state) else 1)
	return maxi(0, int(state.fished[spot]) + rest - state.now())


## A catch from an open water's spot: 1–2 of what lives there (the rules choose), XP; the spot rests.
func _fish(r: BackendRequest) -> BackendResult:
	var spot := String(r.payload.get("spot", ""))
	var water := String(r.payload.get("water", ""))
	if not spot.begins_with("fishing:") or not WATERS.has(water):
		return _no(&"bad_request")
	if not game.waters_open.has(water):
		return _no(&"water_closed")
	# D651 (the owner: "a farm helper hired for fishing just stands there; the player can fish too, with a rod from
	# Tama's store or Iwao's"): a part of the farm's water the player owns is a spot ("fishing:<part>"); the player's
	# own catch there wears their rod (a helper brings their own)
	var part: String = spot.trim_prefix("fishing:")
	if not part.is_valid_int() and not game.water_plots.has(part):  # (D656: the market's parts too)
		return _no(&"water_closed")
	var by: String = String(r.payload.get("by", ""))
	# (D689, the owner: "the waters can be fished on and on, no cooldown": only a pond spot rests; a water part never)
	if part.is_valid_int():
		if fish_left(game, spot, water) > 0:
			return _no(&"not_ready")
	elif not by.is_empty() and helper_fish_left(game, by) > 0:  # (D659: a helper at a water part: their own catch time)
		return _no(&"not_ready")
	if bool(r.payload.get("rod", false)) and tool_uses(game, "tool_rod") <= 0:
		return _no(&"no_tool")
	# (D1200, the owner: "the fisher needs rods; out of rods, buy one from the store"): a helper at a water part uses the
	# storehouse's rods; none left: one bought (coins, else kokorozuke: staff_pay); neither: he waits
	var helper_rod: bool = not by.is_empty() and not part.is_valid_int()
	if helper_rod and tool_uses(game, "tool_rod") <= 0:
		var rod: FarmItemData = game.farm_item_types.get(&"tool_rod") as FarmItemData
		if rod == null or not staff_pay(game, rod.price, "tools"):
			return _no(&"no_tool")
		game.farm_items["tool_rod"] = int(game.farm_items.get("tool_rod", 0)) + 1
	var roll: int = hash(spot + str(game.now()) + by)
	var quality := String(r.payload.get("timing", "good"))
	# D662 (the owner: "fishing like Hibi Town"): what bites was chosen when the line went in (cast_line: its shadow
	# showed its size); a strike too early or too late and it gets away. Helpers, Tetsu and the old timing catch: a roll
	# now (helpers mostly the common fish).
	var catch: ItemData = null
	var cast: Dictionary = _casts.get(spot, {})
	if by.is_empty() and not cast.is_empty():
		_casts.erase(spot)
		if quality == "miss" or game.now() > int(cast.until):
			if part.is_valid_int():
				game.fished[spot] = game.now()  # (a pond spot rests anyway)
			return _no(&"got_away")
		catch = game.items.get(StringName(String(cast.item))) as ItemData
	if catch == null:
		catch = CatchRoll.roll(game, water, CatchRoll.HELPER if not by.is_empty() else (CatchRoll.PERFECT if quality == "perfect" else CatchRoll.PLAYER), roll)
	if catch == null:
		return _no(&"bad_request")
	# (how many: the common ones 1–2, a perfect strike one more; a rare one or better, junk: just the one)
	var n: int = 1 if CatchRoll.rank(catch) >= 2 or catch.catch_kind == &"junk" else 1 + posmod(roll >> 3, 2) + (1 if quality == "perfect" else 0)
	var first: bool = int(game.lifetime.get("catch_" + String(catch.id), 0)) == 0
	if not has_room(n):
		return _no(&"storehouse_full")
	game.add_item(catch.id, n)
	game.record(StringName("catch_" + String(catch.id)), n)  # (the Fish Book: D98)
	if by.is_empty() and CatchRoll.is_rare(catch):
		game.record(&"catch_rare")  # (D671: a day's challenge)
	if by.is_empty() or part.is_valid_int():
		game.fished[spot] = game.now()
	elif game.staff.has(by):
		game.staff[by]["fish_next"] = game.now() + roundi(helper_fish_seconds(int(game.staff[by].get("level", 1))) \
			* (MilestoneStages.BONUS_FISHERS if MilestoneStages.bonus(game, "farm_waters") else 1.0))  # (D1302)
	if bool(r.payload.get("rod", false)) or helper_rod:
		use_tool(game, "tool_rod")
	game.add_xp(catch.xp * n)
	game.record(&"fish")
	game.tally("harvests", n)
	var out := _ok()
	out.data = {"item": String(catch.id), "count": n, "rarity": String(catch.rarity), "kind": String(catch.catch_kind), "new": first}
	return out


## D662: the player's line goes in: what will bite is chosen now (its shadow's size is shown, a hint, never a promise);
## the strike must come within its time (reel_in through _fish with "cast"). One cast a spot at a time.
const CAST_WINDOW: int = 40
var _casts: Dictionary = {}  # spot -> {item, until}


func _cast_line(r: BackendRequest) -> BackendResult:
	var spot := String(r.payload.get("spot", ""))
	var water := String(r.payload.get("water", ""))
	var part: String = spot.trim_prefix("fishing:")
	if not spot.begins_with("fishing:") or not WATERS.has(water) or not game.waters_open.has(water):
		return _no(&"water_closed")
	if not part.is_valid_int() and not game.water_plots.has(part):
		return _no(&"water_closed")
	if part.is_valid_int() and fish_left(game, spot, water) > 0:
		return _no(&"not_ready")
	if bool(r.payload.get("rod", false)) and tool_uses(game, "tool_rod") <= 0:
		return _no(&"no_tool")
	var catch: ItemData = CatchRoll.roll(game, water, CatchRoll.PLAYER, hash(spot + str(game.now()) + str(game.next_uid)))
	if catch == null:
		return _no(&"bad_request")
	game.next_uid += 1
	_casts[spot] = {"item": String(catch.id), "until": game.now() + CAST_WINDOW}
	var out := _ok()
	# (D699, the owner: "shadows of different sizes, even giant"): the greatest of the huge ones looms giant
	out.data = {"shadow": "giant" if catch.shadow == &"huge" and catch.rarity == &"legendary" else String(catch.shadow)}
	return out


## A fish trap (D99, Hay Day's way of fishing while away): set on the farm's water, it fills while the player does
## other things; emptied after its wait (the trap's `amount`, 20 minutes), it gives its catch and is used up.
## D1370 (the owner: "click a bought water part on the farm: two options, a fish trap here or fishing; a trap catches
## 12 fish in 20 minutes; at most 12 on the farm; the player collects, or the fisher helper"): a trap goes on any
## point of a farm water part the player owns ("trap:<x10>:<z10>", its place kept), or on an old fishing spot
## ("fishing:<index>"); TRAP_MOST at once; each holds TRAP_CATCH fish, rolled one by one (mostly the common ones).
const TRAP_CATCH: int = 12
const TRAP_MOST: int = 12
const TRAP_APART: float = 1.2  # (metres between two traps on the water)


static func trap_left(state: GameState, spot: String) -> int:
	if not state.traps.has(spot):
		return -1
	return maxi(0, int(state.traps[spot].ready) - state.now())


## The traps out on the farm's water now.
static func traps_out(state: GameState) -> int:
	return state.traps.size()


## A trap's place on the water (Vector3.INF for one on an old fishing spot: its spot's place).
static func trap_at(state: GameState, spot: String) -> Vector3:
	var t: Dictionary = state.traps.get(spot, {})
	if not t.has("x"):
		return Vector3.INF
	return Vector3(float(t.x), 0.0, float(t.z))


func _set_trap(r: BackendRequest) -> BackendResult:
	var spot := String(r.payload.get("spot", ""))
	var water := String(r.payload.get("water", ""))
	var part := String(r.payload.get("part", ""))
	var x: float = float(r.payload.get("x", 0.0))
	var z: float = float(r.payload.get("z", 0.0))
	if not part.is_empty():  # (D1370: a point on a farm water part the player owns)
		if not part.begins_with("farm_") or not game.water_plots.has(part):
			return _no(&"bad_request")
		spot = "trap:%d:%d" % [roundi(x * 10.0), roundi(z * 10.0)]
		for k: Variant in game.traps:
			var at: Vector3 = trap_at(game, String(k))
			if at != Vector3.INF and Vector2(at.x, at.z).distance_to(Vector2(x, z)) < TRAP_APART:
				return _no(&"trap_set")  # (one there already)
	elif not spot.begins_with("fishing:"):
		return _no(&"bad_request")
	if not WATERS.has(water):
		return _no(&"bad_request")
	if not game.waters_open.has(water):
		return _no(&"water_closed")
	if game.traps.has(spot):
		return _no(&"trap_set")
	if traps_out(game) >= TRAP_MOST:
		return _no(&"traps_most")
	var trap: FarmItemData = game.farm_item_types.get(&"fish_trap") as FarmItemData
	if trap == null or int(game.farm_items.get("fish_trap", 0)) <= 0:
		return _no(&"no_trap")
	game.farm_items["fish_trap"] = int(game.farm_items["fish_trap"]) - 1
	var t: Dictionary = {"water": water, "ready": game.now() + int(trap.amount * 60.0)}
	if not part.is_empty():
		t.merge({"x": x, "z": z, "part": part})
	game.traps[spot] = t
	var out := _ok()
	out.data = {"have": int(game.farm_items["fish_trap"]), "spot": spot}
	return out


func _empty_trap(r: BackendRequest) -> BackendResult:
	var spot := String(r.payload.get("spot", ""))
	if trap_left(game, spot) != 0:
		return _no(&"not_ready")
	var water := String(game.traps[spot].water)
	if not has_room(TRAP_CATCH):
		return _no(&"storehouse_full")
	# (D1370: TRAP_CATCH fish, each rolled as the helpers catch: mostly the common ones, now and then a finer one)
	var got: Dictionary = {}
	var first: String = ""
	for i: int in TRAP_CATCH:
		var catch: ItemData = CatchRoll.roll(game, water, CatchRoll.HELPER, hash("trap" + spot + str(game.traps[spot].ready) + str(i)))
		if catch == null:
			continue
		got[String(catch.id)] = int(got.get(String(catch.id), 0)) + 1
		if first.is_empty():
			first = String(catch.id)
	if got.is_empty():
		return _no(&"bad_request")
	game.traps.erase(spot)
	var total: int = 0
	for id: Variant in got:
		var it: ItemData = game.items.get(StringName(String(id))) as ItemData
		var n: int = int(got[id])
		game.add_item(StringName(String(id)), n)
		game.record(StringName("catch_" + String(id)), n)
		game.add_xp((it.xp if it != null else 1) * n)
		total += n
	game.record(&"fish")
	game.tally("harvests", total)
	var out := _ok()
	out.data = {"item": first, "count": total, "items": got}
	return out


# --- extras: the fair's prize, achievements (D93) -----------------------------------------------------------------------

## A fair day's prize: once 30 goods sold that day, a fair-only decoration (once a fair).
func _fair_prize(_r: BackendRequest) -> BackendResult:
	var day: int = int(game.today.get("day", 0))
	if not Extras.is_fair(day) or game.fair_prizes.has(day):
		return _no(&"bad_request")
	if DayRecord.total(game.today.get("sold", {})) < Extras.FAIR_PRIZE_SALES:
		return _no(&"not_ready")
	game.fair_prizes.append(day)
	game.build_inventory[Extras.FAIR_PRIZE] = int(game.build_inventory.get(Extras.FAIR_PRIZE, 0)) + 1
	game.add_xp(20)
	var out := _ok()
	out.data = {"gift": Extras.FAIR_PRIZE}
	return out


## D793: an earned achievement's reward, claimed once: claim_achievement {id}.
func _claim_achievement(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("id", ""))
	if not game.achievements.has(id) or game.achievements_claimed.has(id):
		return _no(&"bad_request")
	for a: Array in Extras.ACHIEVEMENTS:
		if String(a[0]) == id:
			var rw: Dictionary = Extras.reward_of(a)
			game.coins += int(rw.coins)
			game.fox += int(rw.kokoro)
			game.earn("achievements", int(rw.coins), int(rw.kokoro))
			for k: Variant in rw.get("items", {}):
				game.add_item(StringName(String(k)), int(rw["items"][k]))
			game.achievements_claimed.append(id)
			game.notify()
			var out := _ok()
			out.data = rw.duplicate(true)
			return out
	return _no(&"bad_request")


func _earn_achievement(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("id", ""))
	if game.achievements.has(id):
		return _no(&"bad_request")
	for a: Array in Extras.ACHIEVEMENTS:
		if String(a[0]) == id:
			var p: Vector2i = Extras.progress(game, a)
			if p.x < p.y:
				return _no(&"not_ready")
			game.achievements.append(id)
			game.add_xp(25)
			game.fox += 3
			var out := _ok()
			out.data = {"title": String(a[2])}
			return out
	return _no(&"bad_request")
