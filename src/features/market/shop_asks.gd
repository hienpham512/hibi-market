class_name ShopAsks
extends RefCounted
## D766 (the owner: "at the import-export store, customers come and ask for something; the player accepts or refuses";
## chose: 1.5× its price and sometimes kokorozuke, one at a time, a new one every few minutes): a customer walks to the
## Import shop asking for a few of a good the town makes. Accepted, it is handed over from the storehouse at once and
## paid; refused (or left waiting too long), they go, and the next comes a while later.
##   shop_ask_new {who}  ·  shop_ask_accept {}  ·  shop_ask_refuse {}  ·  shop_ask_tidy {}

const EVERY: int = 240        # (seconds between one ask and the next)
const WAIT: int = 600         # (how long one waits for an answer)
const PAY: float = 1.5
const TIP_CHANCE: float = 0.3
const COUNT: Vector2i = Vector2i(2, 5)

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"shop_ask_new", &"shop_ask_accept", &"shop_ask_refuse", &"shop_ask_tidy"]:
		backend.register(action, Callable(self, "_" + String(action)))


## The player's Import shop (a lot id), "" when they have none.
static func import_shop(state: GameState) -> String:
	for slot: Variant in state.lots:
		var t: TownBuildingData = state.lot_type(StringName(String(slot)))
		if t != null and String(t.sells) == "imported":
			return String(slot)
	return ""


## Whether a new customer may come and ask now.
static func due(state: GameState) -> bool:
	return state.shop_ask.is_empty() and state.now() >= state.shop_ask_next and not import_shop(state).is_empty()


func _shop_ask_new(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	if not due(game) or who.is_empty():
		return BackendResult.refuse("", &"not_ready")
	# (what they ask for: a good the town has sold before, not an import, not a building material)
	var pool: Array[String] = []
	for k: Variant in game.lifetime:
		var key: String = String(k)
		if not key.begins_with("sold_item_"):
			continue
		var id: String = key.trim_prefix("sold_item_")
		var it: ItemData = game.items.get(StringName(id)) as ItemData
		if it != null and String(it.store) != "imported" and not MarketRules.is_building_material(game, id) and it.price > 0:
			pool.append(id)
	if pool.is_empty():
		return BackendResult.refuse("", &"not_ready")
	pool.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(who + str(game.now()))
	var item: String = pool[rng.randi() % pool.size()]
	var it2: ItemData = game.items.get(StringName(item)) as ItemData
	var n: int = rng.randi_range(COUNT.x, COUNT.y)
	game.shop_ask = {"who": who, "item": item, "count": n, "coins": int(ceil(it2.price * n * PAY)),
		"kokoro": rng.randi_range(1, 2) if rng.randf() < TIP_CHANCE else 0, "until": game.now() + WAIT, "store": import_shop(game)}
	game.notify()
	return BackendResult.accept("", game.shop_ask.duplicate())


func _shop_ask_accept(_r: BackendRequest) -> BackendResult:
	var ask: Dictionary = game.shop_ask
	if ask.is_empty():
		return BackendResult.refuse("", &"bad_request")
	if game.count(StringName(String(ask.item))) < int(ask.count):
		return BackendResult.refuse("", &"missing_ingredients")
	game.add_item(StringName(String(ask.item)), -int(ask.count))
	game.coins += int(ask.coins)
	game.fox += int(ask.kokoro)
	game.earn("requests", int(ask.coins), int(ask.kokoro))
	game.add_xp(4 + int(ask.count) * 2)
	game.record(&"request")  # (the day's "requests" challenge counts it)
	var out: Dictionary = ask.duplicate()
	game.shop_ask = {}
	game.shop_ask_next = game.now() + EVERY
	game.notify()
	return BackendResult.accept("", out)


func _shop_ask_refuse(_r: BackendRequest) -> BackendResult:
	if game.shop_ask.is_empty():
		return BackendResult.refuse("", &"bad_request")
	game.shop_ask = {}
	game.shop_ask_next = game.now() + EVERY
	game.notify()
	return BackendResult.accept("", {})


## One left waiting too long goes.
func _shop_ask_tidy(_r: BackendRequest) -> BackendResult:
	if game.shop_ask.is_empty() or game.now() < int(game.shop_ask.get("until", 0)):
		return BackendResult.refuse("", &"not_ready")
	game.shop_ask = {}
	game.shop_ask_next = game.now() + EVERY
	game.notify()
	return BackendResult.accept("", {})
