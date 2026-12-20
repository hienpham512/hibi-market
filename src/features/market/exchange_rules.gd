class_name ExchangeRules
extends RefCounted
## D1366 (the owner: "the koban can be exchanged for night coins at the temples; add a building at the market where the
## player resells junk for night coins, like 30 for 1, because there is a lot of junk"):
## - trade_koban {n}: at a temple, each gold koban for KOBAN_KOKORO kokorozuke (a night coin is worth
##   MarketRules.KOKORO_AS_COINS coins: 30 night coins is three times a koban's 300-coin price, for something so rare).
## - sell_junk {item, lots}: at the junk dealer (a market service building), each junk kind at its own rate (JUNK_RATE,
##   by rarity: D1371).

const KOBAN_KOKORO: int = 30
const JUNK_EACH: int = 30  # (a common kind's rate, and the rate of any kind without a rarity)
## The junk a dealer takes: the fishing's junk catches, not the pearl or the treasure chest (worth a lot on their own).
const JUNK: Array[String] = ["kelp_tangle", "old_geta", "zori", "driftwood", "broken_kasa", "broken_lantern",
	"lost_kanzashi", "ukidama", "old_anchor"]
const DEALER: String = "junk_dealer"

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	backend.register(&"trade_koban", Callable(self, "_trade_koban"))
	backend.register(&"sell_junk", Callable(self, "_sell_junk"))
	backend.register(&"tetsu_sell_junk", Callable(self, "_tetsu_sell_junk"))


## D1371 (the owner: "not 30 for 1 for all of them: the rare ones can be dearer"): pieces of a junk kind for one night
## coin, by its rarity.
const JUNK_RATE: Dictionary = {&"common": 30, &"uncommon": 10, &"rare": 3}


## Pieces of `id` for one night coin (0: not junk the dealer takes).
static func junk_rate(state: GameState, id: String) -> int:
	if not JUNK.has(id):
		return 0
	var it: ItemData = state.items.get(StringName(id)) as ItemData
	return int(JUNK_RATE.get(it.rarity if it != null else &"common", JUNK_EACH))


## How many night coins `id` in the storehouse would fetch now.
static func junk_lots(state: GameState, id: String) -> int:
	var rate: int = junk_rate(state, id)
	return state.count(StringName(id)) / rate if rate > 0 else 0


## Whether a junk dealer stands in the market (placed, not a blueprint, not smashed).
static func dealer_built(state: GameState) -> bool:
	return state.market_pieces.any(func(p: Variant) -> bool:
		var d: Dictionary = p
		return String(d.get("id", "")) == DEALER and not bool(d.get("bp", false)) and not state.damaged.has(String(d.get("uid", ""))))


func _trade_koban(r: BackendRequest) -> BackendResult:
	var n: int = int(r.payload.get("n", 1))
	if n <= 0:
		return BackendResult.refuse("", &"bad_request")
	if WishRules.places(game).is_empty():
		return BackendResult.refuse("", &"not_built")  # (a temple in the market first)
	if game.count(&"koban") < n:
		return BackendResult.refuse("", &"not_enough")
	game.add_item(&"koban", -n)
	var got: int = n * KOBAN_KOKORO
	game.kokorozuke += got
	game.earn("koban_trade", 0, got)
	game.notify()
	return BackendResult.accept("", {"kokoro": got, "koban": n})


func _sell_junk(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("item", ""))
	var lots: int = int(r.payload.get("lots", 1))
	var rate: int = junk_rate(game, id)
	if lots <= 0 or rate <= 0:
		return BackendResult.refuse("", &"bad_request")
	if not dealer_built(game):
		return BackendResult.refuse("", &"not_built")
	if junk_lots(game, id) < lots:
		return BackendResult.refuse("", &"not_enough")
	game.add_item(StringName(id), -lots * rate)
	game.kokorozuke += lots
	game.earn("junk", 0, lots)
	game.notify()
	return BackendResult.accept("", {"kokoro": lots, "item": id, "count": lots * rate})


## D1372 (the owner: "with a junk dealer built, Tetsu takes the junk in his bag there after delivering his fish, to
## empty his bag"): all the junk in Old Tetsu's bag at `part` sold at the dealer, each kind at its rate; what is short
## of a whole night coin goes into the storehouse, so his bag is empty of junk either way.
static func bag_junk(state: GameState, part: String) -> Array[String]:
	var out: Array[String] = []
	var bag: Dictionary = (state.tetsu.get(part, {}) as Dictionary).get("basket", {})
	for k: Variant in bag:
		if JUNK.has(String(k)) and int(bag[k]) > 0:
			out.append(String(k))
	return out


func _tetsu_sell_junk(r: BackendRequest) -> BackendResult:
	var part := String(r.payload.get("part", ""))
	if not game.tetsu.has(part):
		return BackendResult.refuse("", &"bad_request")
	if not dealer_built(game):
		return BackendResult.refuse("", &"not_built")
	var kinds: Array[String] = bag_junk(game, part)
	if kinds.is_empty():
		return BackendResult.refuse("", &"nothing_ready")
	var t: Dictionary = game.tetsu[part]
	var bag: Dictionary = t.get("basket", {})
	var kokoro: int = 0
	var kept: Dictionary = {}
	for id: String in kinds:
		var n: int = int(bag[id])
		var rate: int = junk_rate(game, id)
		kokoro += n / rate
		if n % rate > 0:
			kept[id] = n % rate
			game.add_item(StringName(id), n % rate)
		bag.erase(id)
	t["basket"] = bag
	game.tetsu[part] = t
	if kokoro > 0:
		game.kokorozuke += kokoro
		game.earn("junk", 0, kokoro)
	game.notify()
	return BackendResult.accept("", {"kokoro": kokoro, "kept": kept, "kinds": kinds})
