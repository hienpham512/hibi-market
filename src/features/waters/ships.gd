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

## Polish-05 §3 (D1250): the cargo ship and the trader ship are the trade ship's two halves, on one schedule: in port
## for a game day, away a game day (SeaTrade.SHIP_DOCK/SHIP_AWAY), each visit for one partner (SeaTrade).
const SCHEDULE: Dictionary = {"cargo": [1440, 1440, 0], "trader": [1440, 1440, 0]}  # dock s, away s, offset s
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
	for action: StringName in [&"fill_crate", &"buy_trader", &"buy_boat_fish", &"boat_request", &"boat_export"]:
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


## D766 (the owner: "the fishing boats: import, export, import requests: the player imports goods, exports their own,
## and asks for up to 3 goods to come next time"; chose: the sea's catch and the trader's imports; a list each visit;
## anything importable): what the boats bring (the sea's common and uncommon catch, and the imports), how many of
## each a visit (a requested good three times as many), what they want bought from the farm, and the requests.
const SEA_LOT: int = 6
const IMPORT_BOAT_LOT: int = 3
const IMPORT_BOAT_PRICE: float = 0.9   # (the trader's imports, dearer than at the trader ship, cheaper than the shop)
const REQUESTED_LOT: int = 3           # (×: what the player asked for)
const MOST_REQUESTS: int = 3
const EXPORT_PAY: float = 1.3
const EXPORT_GOODS: Vector2i = Vector2i(4, 6)


## Everything the boats can bring: the sea's catch (not the rare ones) and the trader's imports.
static func boat_goods(state: GameState) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in BOAT_CATCH:
		out.append(String(id))
	var sea: Array[String] = []
	for it: ItemData in state.items.values():
		if String(it.water) == "sea" and it.kind == ItemData.Kind.FISH and CatchRoll.rank(it) <= 1 and String(it.catch_kind) != "junk" \
				and not out.has(String(it.id)):
			sea.append(String(it.id))
	sea.sort()
	out.append_array(sea)
	for id: String in IMPORTS:
		if state.items.has(StringName(id)):
			out.append(id)
	return out


## The away visit the boats are in now (or come in next, while the cargo ship is docked).
static func boat_visit(state: GameState) -> int:
	return int(phase("cargo", state.now()).visit)


## The visit the player's requests are for: the next time the boats come in.
static func request_visit(state: GameState) -> int:
	return boat_visit(state) + (1 if boats_in(state) else 0)


## Whether the player asked for `item` this time the boats are in.
static func requested_now(state: GameState, item: String) -> bool:
	return int(state.boat_requests.get("visit", -1)) == boat_visit(state) and (state.boat_requests.get("items", []) as Array).has(item)


## The player's requests waiting for the next boats.
static func requests_next(state: GameState) -> Array:
	return (state.boat_requests.get("items", []) as Array) if int(state.boat_requests.get("visit", -1)) == request_visit(state) else []


## How many of a good the boats bring this time.
static func boat_lot(state: GameState, item: String) -> int:
	var lot: int = int(BOAT_CATCH.get(item, IMPORT_BOAT_LOT if IMPORTS.has(item) else SEA_LOT))
	return lot * (REQUESTED_LOT if requested_now(state, item) else 1)


## How many of a good the boats still have this time.
static func boat_left(state: GameState, item: String) -> int:
	var key: String = str(boat_visit(state))
	var bought: Dictionary = (state.boat_bought.get(key, {}) as Dictionary)
	return maxi(0, boat_lot(state, item) - int(bought.get(item, 0)))


static func boat_price(state: GameState, item: String) -> int:
	var d: ItemData = state.items.get(StringName(item)) as ItemData
	return maxi(1, int(round((d.price if d != null else 10) * (IMPORT_BOAT_PRICE if IMPORTS.has(item) else BOAT_PRICE))))


## boat_request {items}: up to 3 goods the boats bring three times as many of next time.
func _boat_request(r: BackendRequest) -> BackendResult:
	var want: Array = r.payload.get("items", [])
	if want.size() > MOST_REQUESTS or not open(game):
		return BackendResult.refuse("", &"bad_request")
	var goods: Array[String] = boat_goods(game)
	for id: Variant in want:
		if not goods.has(String(id)):
			return BackendResult.refuse("", &"bad_request")
	game.boat_requests = {"visit": request_visit(game), "items": want.duplicate()}
	game.notify()
	return BackendResult.accept("", {"visit": request_visit(game), "items": want})


## What the boats want from the farm this time: [[good, how many]] (the same all visit): goods the player has made or
## grown, not imports, not building materials, not the sea's catch.
static func boat_wants(state: GameState) -> Array:
	var pool: Array[String] = []
	for k: Variant in state.lifetime:
		var key: String = String(k)
		var id: String = ""
		if key.begins_with("make_"):
			id = key.trim_prefix("make_")
		elif key.begins_with("grow_"):
			id = key.trim_prefix("grow_")
		var it: ItemData = state.items.get(StringName(id)) as ItemData
		if it == null or pool.has(id) or IMPORTS.has(id) or String(it.water) == "sea" or String(it.store) == "" \
				or MarketRules.is_building_material(state, id):
			continue
		pool.append(id)
	pool.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("boats:%d" % boat_visit(state))
	var out: Array = []
	var n: int = mini(pool.size(), rng.randi_range(EXPORT_GOODS.x, EXPORT_GOODS.y))
	for i: int in n:
		var id: String = pool[rng.randi() % pool.size()]
		pool.erase(id)
		var it: ItemData = state.items.get(StringName(id)) as ItemData
		out.append([id, clampi(int(round(400.0 / maxf(it.price, 5.0))), 3, 15)])
	return out


## How many of a wanted good were sold to the boats this time.
static func exported(state: GameState, item: String) -> int:
	return int((state.boat_exported.get(str(boat_visit(state)), {}) as Dictionary).get(item, 0))


static func export_price(state: GameState, item: String) -> int:
	var d: ItemData = state.items.get(StringName(item)) as ItemData
	return maxi(1, int(round((d.price if d != null else 10) * EXPORT_PAY)))


## boat_export {item, count}: goods the boats want, sold to them while they are in.
## D1369: coins of an export line's value per night coin it pays when filled.
const EXPORT_KOKORO_PER: float = 300.0


func _boat_export(r: BackendRequest) -> BackendResult:
	var item := String(r.payload.get("item", ""))
	var n: int = int(r.payload.get("count", 1))
	if not boats_in(game):
		return BackendResult.refuse("", &"not_ready")
	var want: int = 0
	for w: Variant in boat_wants(game):
		if String((w as Array)[0]) == item:
			want = int((w as Array)[1])
	n = mini(n, want - exported(game, item))
	if want <= 0 or n <= 0:
		return BackendResult.refuse("", &"bad_request")
	if game.count(StringName(item)) < n:
		return BackendResult.refuse("", &"missing_ingredients")
	game.add_item(StringName(item), -n)
	var paid: int = export_price(game, item) * n
	game.coins += paid
	game.earn("crates", paid)
	game.add_xp(n)
	var key: String = str(boat_visit(game))
	var sold: Dictionary = game.boat_exported.get(key, {})
	var before: int = int(sold.get(item, 0))
	sold[item] = before + n
	game.boat_exported = {key: sold}  # (only this time's)
	game.record(&"crate", n)  # (the day's "export" challenge counts it)
	# D1369 (the owner: "export can get night coins too"): a line filled to what the boats want pays night coins too
	var kokoro: int = 0
	if before < want and before + n >= want:
		kokoro = export_kokoro(game, item, want)
		game.kokorozuke += kokoro
		game.earn("crates", 0, kokoro)
	game.notify()
	return BackendResult.accept("", {"item": item, "count": n, "coins": paid, "kokoro": kokoro})


## D1369: the night coins a filled export line pays: about a tenth of its value (a night coin is worth 30 coins), 1 or more.
static func export_kokoro(state: GameState, item: String, want: int) -> int:
	return maxi(1, roundi(float(export_price(state, item) * want) / EXPORT_KOKORO_PER))


## buy_boat_fish {item, count}: from the fishing boats while they are in.
func _buy_boat_fish(r: BackendRequest) -> BackendResult:
	var item := String(r.payload.get("item", ""))
	var n: int = int(r.payload.get("count", 1))
	if not boat_goods(game).has(item) or n <= 0:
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
	# (polish-05 §3, D1250: the visit's partner's export contract: 3–6 big crates of what it wants)
	var list: Array = SeaTrade.make_contract(state, int(ph.visit))
	var p: TradePartnerData = SeaTrade.partner_of_visit(int(ph.visit))
	state.ships["cargo"] = {"visit": int(ph.visit), "crates": list, "bonus": false, "partner": String(p.id) if p != null else ""}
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
	# (polish-05 §3, D1250: the visit's partner's goods, more and cheaper with its friendship)
	var p: TradePartnerData = SeaTrade.partner_of_visit(int(ph.visit))
	var sells: Array = Array(p.sells) if p != null else IMPORTS
	var pid: String = String(p.id) if p != null else ""
	for id: Variant in sells:
		var item: ItemData = state.items.get(StringName(String(id))) as ItemData
		if item != null:
			stock.append({"kind": "import", "id": String(id), "price": maxi(1, int(round(item.price * SeaTrade.cargo_cost(state, pid)))),
				"left": SeaTrade.cargo_lot(state, pid) + rng.randi() % 5, "coins": true})
	state.ships["trader"] = {"visit": int(ph.visit), "stock": stock}
	return stock


## D848 (the owner: "loading a cargo crate should give a reward"): what a crate pays (shown on its card before it
## is loaded): its goods' price × CRATE_PAY.
static func crate_coins(state: GameState, e: Dictionary) -> int:
	var it: ItemData = state.items.get(StringName(String(e.item))) as ItemData
	return int(round((it.price if it != null else 5) * int(e.count) * CRATE_PAY))


func _fill_crate(r: BackendRequest) -> BackendResult:
	if not SeaTrade.port_ready(game) or not bool(phase("cargo", game.now()).docked):  # (polish-05: the port repaired first)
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
	var coins: int = crate_coins(game, list[i])
	game.coins += coins
	game.earn("exports", coins)
	game.add_xp(4 + mini(n, 40))
	var out: Dictionary = {"coins": coins, "all": false}
	var c: Dictionary = game.ships["cargo"]
	if list.all(func(e: Dictionary) -> bool: return bool(e.filled)) and not bool(c.get("bonus", false)):
		c.bonus = true
		# (polish-05 §3, D1250: the full contract's big bonus: coins, kokorozuke by friendship, a rare seed; friendship up)
		var pay: int = 0
		for e: Variant in list:
			pay += crate_coins(game, e)
		var bonus: Dictionary = SeaTrade.contract_bonus(game, String(c.get("partner", "")), pay)
		game.coins += int(bonus.coins)
		game.kokorozuke += int(bonus.kokoro)
		game.earn("exports", int(bonus.coins), int(bonus.kokoro))
		SeaTrade.contract_done(game, String(c.get("partner", "")))
		out.all = true
		out.bonus = bonus
		out.rare = RareSeeds.roll(game, RarityTier.Tier.LEGENDARY, true, "cargo" + str(c.visit))
	game.record(&"crate")
	game.record(&"export_crate")  # (polish-05 Chapter 9: "Fill your first export contract")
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
