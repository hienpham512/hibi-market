class_name Ships
extends RefCounted
## D259 (overnight list item 27): the sea's two ships, once the sea is open. Each comes and goes on a fixed schedule
## of real time (UTC, rule 5): in port for DOCK seconds, away for AWAY seconds; the phase is read from the clock, so
## nothing needs saving but what was done on this visit.
## - **The cargo ship** asks for CRATES crates of goods; each crate filled from the storehouse pays coins and XP,
##   all of them a kokorozuke bonus and a rare seed chance. A new list each visit.
## - **The trader ship** brings goods from other lands: rare seeds and rare saplings, sold for kokorozuke (a few of
##   each a visit).
##   fill_crate {ship_visit, index}  ·  buy_trader {visit, index}
## The game tells the player 5 minutes before a ship leaves and when it comes back (Notifications, D251).

const SCHEDULE: Dictionary = {"cargo": [1200, 2400, 0], "trader": [900, 2700, 1500]}  # dock s, away s, offset s
const WARN_BEFORE: int = 300
const CRATES: int = 6
## Polish-02 #34: what the trader ship brings from other lands each visit, and what it asks (a share of their price:
## the Import shop sells them on at their full price).
const IMPORTS: Array[String] = ["porcelain", "silk", "glassware", "kokuto"]
const IMPORT_COST: float = 0.55
const IMPORT_LOT: int = 6
const CRATE_PAY: float = 1.35
const ALL_CRATES_KOKOROZUKE: int = 3

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"fill_crate", &"buy_trader", &"buy_boat_fish"]:
		backend.register(action, Callable(self, "_" + String(action)))


static func open(state: GameState) -> bool:
	return state.waters_open.has("sea")


# --- polish-02 #36 (the owner: "small fishing boats that come back from the sea; while the big ship is away, the player
# can buy sea fish from them") ---------------------------------------------------------------------------------------
## What the boats bring home each time the cargo ship is away, and their price against the fish's own.
const BOAT_CATCH: Dictionary = {"tai": 8, "nori": 10}
const BOAT_PRICE: float = 1.3


## Are the fishing boats in (the sea open, the cargo ship away)?
static func boats_in(state: GameState) -> bool:
	return open(state) and not bool(phase("cargo", state.now()).docked)


## How many of a fish the boats still have this time.
static func boat_left(state: GameState, item: String) -> int:
	var key: String = str(int(phase("cargo", state.now()).visit))
	var bought: Dictionary = (state.boat_bought.get(key, {}) as Dictionary)
	return maxi(0, int(BOAT_CATCH.get(item, 0)) - int(bought.get(item, 0)))


static func boat_price(state: GameState, item: String) -> int:
	var d: ItemData = state.items.get(StringName(item)) as ItemData
	return maxi(1, int(round((d.price if d != null else 10) * BOAT_PRICE)))


## buy_boat_fish {item, count}: from the fishing boats while they are in.
func _buy_boat_fish(r: BackendRequest) -> BackendResult:
	var item := String(r.payload.get("item", ""))
	var n: int = int(r.payload.get("count", 1))
	if not BOAT_CATCH.has(item) or n <= 0:
		return BackendResult.refuse("", &"bad_request")
	if not boats_in(game):
		return BackendResult.refuse("", &"not_ready")
	if boat_left(game, item) < n:
		return BackendResult.refuse("", &"sold_out")
	var cost: int = boat_price(game, item) * n
	if game.coins < cost:
		return BackendResult.refuse("", &"not_enough_coins")
	game.coins -= cost
	game.spend("farm_items", cost)
	game.add_item(StringName(item), n)
	var key: String = str(int(phase("cargo", game.now()).visit))
	var bought: Dictionary = game.boat_bought.get(key, {})
	bought[item] = int(bought.get(item, 0)) + n
	game.boat_bought = {key: bought}  # (only this time's: the boats bring a fresh catch next time)
	game.notify()
	return BackendResult.accept("", {"item": item, "count": n, "coins": cost})


## {docked, visit, left (seconds until it leaves or arrives)} for a ship at a time.
static func phase(ship: String, unix: int) -> Dictionary:
	var spec: Array = SCHEDULE[ship]
	var cycle: int = int(spec[0]) + int(spec[1])
	var t: int = unix + int(spec[2])
	var visit: int = floori(float(t) / cycle)
	var into: int = posmod(t, cycle)
	var docked: bool = into < int(spec[0])
	return {"docked": docked, "visit": visit, "left": (int(spec[0]) - into) if docked else (cycle - into)}


## This visit's cargo list: [{item, count, filled}] (made at first look; the same for the whole visit).
static func crates(state: GameState) -> Array:
	var ph: Dictionary = phase("cargo", state.now())
	var c: Dictionary = state.ships.get("cargo", {})
	if int(c.get("visit", -1)) == int(ph.visit):
		return c.crates
	var pool: Array[ItemData] = OrderRules.goods_pool(state)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("cargo" + str(ph.visit))
	var list: Array = []
	for i: int in CRATES:
		if pool.is_empty():
			break
		var item: ItemData = pool[rng.randi() % pool.size()]
		list.append({"item": String(item.id), "count": clampi(roundi(120.0 / maxf(1.0, float(item.price))), 2, 10), "filled": false})
	state.ships["cargo"] = {"visit": int(ph.visit), "crates": list, "bonus": false}
	return list


## This visit's trader stock: [{kind: "seed"|"tree", id, price (kokorozuke), left}].
static func trader_stock(state: GameState) -> Array:
	var ph: Dictionary = phase("trader", state.now())
	var t: Dictionary = state.ships.get("trader", {})
	if int(t.get("visit", -1)) == int(ph.visit):
		return t.stock
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("trader" + str(ph.visit))
	var stock: Array = []
	var crops: Array[ItemData] = RareSeeds.rare_crops(state)
	for i: int in 3:
		if crops.is_empty():
			break
		var crop: ItemData = crops[rng.randi() % crops.size()]
		stock.append({"kind": "seed", "id": String(crop.id), "price": 4 + crop.price / 40, "left": 3})
	var tree: String = RareSeeds.TREES[rng.randi() % RareSeeds.TREES.size()]
	stock.append({"kind": "tree", "id": tree, "price": 12, "left": 1})
	for id: String in IMPORTS:  # (polish-02 #34: goods from other lands, for coins, for the Import shop)
		var item: ItemData = state.items.get(StringName(id)) as ItemData
		if item != null:
			stock.append({"kind": "import", "id": id, "price": int(round(item.price * IMPORT_COST)), "left": IMPORT_LOT + rng.randi() % 5,
				"coins": true})
	state.ships["trader"] = {"visit": int(ph.visit), "stock": stock}
	return stock


func _fill_crate(r: BackendRequest) -> BackendResult:
	if not open(game) or not bool(phase("cargo", game.now()).docked):
		return BackendResult.refuse("", &"not_ready")
	var list: Array = crates(game)
	var i: int = int(r.payload.get("index", -1))
	if i < 0 or i >= list.size() or bool(list[i].filled):
		return BackendResult.refuse("", &"bad_request")
	var item := StringName(String(list[i].item))
	var n: int = int(list[i].count)
	if game.count(item) < n:
		return BackendResult.refuse("", &"missing_ingredients")
	game.add_item(item, -n)
	list[i].filled = true
	var it: ItemData = game.items.get(item) as ItemData
	var coins: int = int(round((it.price if it != null else 5) * n * CRATE_PAY))
	game.coins += coins
	game.earn("crates", coins)
	game.add_xp(4 + n)
	var out: Dictionary = {"coins": coins, "all": false}
	var c: Dictionary = game.ships["cargo"]
	if list.all(func(e: Dictionary) -> bool: return bool(e.filled)) and not bool(c.get("bonus", false)):
		c.bonus = true
		game.kokorozuke += ALL_CRATES_KOKOROZUKE
		game.earn("crates", 0, ALL_CRATES_KOKOROZUKE)
		out.all = true
		out.rare = RareSeeds.roll(game, RarityTier.Tier.LEGENDARY, true, "cargo" + str(c.visit))
	game.record(&"crate")
	game.notify()
	return BackendResult.accept("", out)


func _buy_trader(r: BackendRequest) -> BackendResult:
	if not open(game) or not bool(phase("trader", game.now()).docked):
		return BackendResult.refuse("", &"not_ready")
	var stock: Array = trader_stock(game)
	var i: int = int(r.payload.get("index", -1))
	if i < 0 or i >= stock.size() or int(stock[i].left) <= 0:
		return BackendResult.refuse("", &"sold_out")
	var e: Dictionary = stock[i]
	if String(e.kind) == "import":  # (#34: bought with coins, into the storehouse)
		var n: int = clampi(int(r.payload.get("count", 1)), 1, int(e.left))
		if game.coins < int(e.price) * n:
			return BackendResult.refuse("", &"not_enough_coins")
		game.coins -= int(e.price) * n
		game.spend("seeds", int(e.price) * n)
		e.left = int(e.left) - n
		game.add_item(StringName(String(e.id)), n)
		game.record(StringName("import_" + String(e.id)), n)  # (polish-03 #37: the Imported goods book)
		game.record(&"import", n)  # (D671: a day's challenge)
		game.notify()
		return BackendResult.accept("", {"kind": "import", "id": String(e.id), "count": n})
	if game.kokorozuke < int(e.price):
		return BackendResult.refuse("", &"not_enough")
	game.kokorozuke -= int(e.price)
	game.spend("seeds", 0, int(e.price))
	e.left = int(e.left) - 1
	if String(e.kind) == "seed":
		game.seeds[String(e.id)] = int(game.seeds.get(String(e.id), 0)) + 1
	else:
		game.build_inventory[String(e.id)] = int(game.build_inventory.get(String(e.id), 0)) + 1
	game.rare_seeds[String(e.id)] = int(game.rare_seeds.get(String(e.id), 0)) + 1
	game.notify()
	return BackendResult.accept("", {"kind": String(e.kind), "id": String(e.id)})
