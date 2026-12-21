class_name Ships
extends RefCounted
## D259: the sea's boats, once the sea is open. D1375 (the owner, 21 Dec: "remove the big boats of import and export,
## keep the small one"): the trade ship (its cargo crates and its trader's stock) is gone; the fishing boats stay, and
## come in and go out on the old schedule (`phase("cargo")`, real UTC time, rule 5): Import (their catch and the
## imported goods), Export (what they ask of the player's goods, D1369 night coins when a line is filled), Requests.
## Requests: buy_boat_fish · boat_request · boat_export.

const SCHEDULE: Dictionary = {"cargo": [1440, 1440, 0]}  # dock s, away s, offset s (the fishing boats' clock)
## Polish-02 #34: the goods from other lands (the Imported goods book section; the island's Import shop).
const IMPORTS: Array[String] = ["porcelain", "silk", "glassware", "kokuto"]

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"buy_boat_fish", &"boat_request", &"boat_export"]:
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
		game.record(&"export_line")  # (D1375: chapter 14's goal)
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
	game.record(&"boat_buy", n)  # (D1375: chapter 14's goal)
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


