class_name ExchangeRules
extends RefCounted
## D1366 (the owner: "the koban can be exchanged for night coins at the temples; add a building at the market where the
## player resells junk for night coins, like 30 for 1, because there is a lot of junk"):
## - trade_koban {n}: at a temple, each gold koban for KOBAN_KOKORO kokorozuke (a night coin is worth
##   MarketRules.KOKORO_AS_COINS coins: 30 night coins is three times a koban's 300-coin price, for something so rare).
## - sell_junk {lots}: at the junk dealer (a market service building), JUNK_EACH pieces of any junk for one kokorozuke,
##   the cheapest kinds first (the most common go first; the rarer junk is kept as long as there is enough cheaper).

const KOBAN_KOKORO: int = 30
const JUNK_EACH: int = 30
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


## How many junk pieces are in the storehouse, all kinds together.
static func junk_count(state: GameState) -> int:
	var n: int = 0
	for id: String in JUNK:
		n += state.count(StringName(id))
	return n


## Whether a junk dealer stands in the market (placed, not a blueprint, not smashed).
static func dealer_built(state: GameState) -> bool:
	return state.market_pieces.any(func(p: Variant) -> bool:
		var d: Dictionary = p
		return String(d.get("id", "")) == DEALER and not bool(d.get("bp", false)) and not state.damaged.has(String(d.get("uid", ""))))


## How many lots of JUNK_EACH can be sold now.
static func junk_lots(state: GameState) -> int:
	return junk_count(state) / JUNK_EACH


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
	var lots: int = int(r.payload.get("lots", 1))
	if lots <= 0:
		return BackendResult.refuse("", &"bad_request")
	if not dealer_built(game):
		return BackendResult.refuse("", &"not_built")
	if junk_lots(game) < lots:
		return BackendResult.refuse("", &"not_enough")
	var left: int = lots * JUNK_EACH
	var taken: Dictionary = {}
	for id: String in JUNK:  # (the cheapest kinds first: JUNK is in that order)
		if left <= 0:
			break
		var k: int = mini(left, game.count(StringName(id)))
		if k > 0:
			game.add_item(StringName(id), -k)
			taken[id] = k
			left -= k
	game.kokorozuke += lots
	game.earn("junk", 0, lots)
	game.notify()
	return BackendResult.accept("", {"kokoro": lots, "taken": taken})
