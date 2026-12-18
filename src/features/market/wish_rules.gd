class_name WishRules
extends RefCounted
## D517 (the owner: "the player can use kokoro to wish for items, goods… at the temple"): at the old temple the player
## offers kokorozuke (the night customers' tips) and wishes for a thing: they choose what, and get exactly that (never a
## draw: no gambling, CLAUDE.md rule 8). A good, crop, fruit, fish or material open at their level; D519 (the owner:
## "make it expensive"): a kokorozuke for each coin of its price (at least MIN_PRICE each), up to WISH_MOST at once;
## WISHES_A_DAY wishes a game day (D919; a real day before).

const WISHES_A_DAY: int = 3
const WISH_MOST: int = 10
const PRICE_DIVISOR: float = 1.0
const MIN_PRICE: int = 5
const KINDS: Array = [ItemData.Kind.CROP, ItemData.Kind.FRUIT, ItemData.Kind.PRODUCT, ItemData.Kind.FISH, ItemData.Kind.MATERIAL]

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	backend.register(&"make_wish", Callable(self, "_make_wish"))


## What one of `item` costs to wish for, in kokorozuke.
static func price(item: ItemData) -> int:
	return maxi(MIN_PRICE, ceili(float(item.price) / PRICE_DIVISOR))


## Whether `item` may be wished for at the player's level.
static func can_wish_for(state: GameState, item: ItemData) -> bool:
	return item != null and item.kind in KINDS and not item.rare and item.unlock_level <= state.level and item.price > 0


## D1171 (the owner: "each shrine is prayed at separately, not together; one that can't take more wishes: the button
## goes to one that can"): each temple and shrine (`at`, its uid) has its own WISHES_A_DAY; "" counts as before (one
## for all, older callers).
static func wishes_left(state: GameState, at: String = "") -> int:
	var day: int = MarketRules.game_day(state.now())  # (D919, the owner: "the wishes counted by the game's day")
	if int(state.wishes.get("day", -1)) != day:
		return WISHES_A_DAY
	var made: Variant = state.wishes.get("made", 0)
	if at.is_empty():
		return WISHES_A_DAY - (int(made) if not made is Dictionary else int((made as Dictionary).get("", 0)))
	return WISHES_A_DAY - (int((made as Dictionary).get(at, 0)) if made is Dictionary else 0)


## D1171: the temples and shrines standing (not smashed) that take wishes: their uids.
static func places(state: GameState) -> Array[String]:
	var out: Array[String] = []
	for p: Variant in state.market_pieces:
		var d: Dictionary = p
		if TempleRules.TEMPLES.has(String(d.get("id", ""))) and not bool(d.get("bp", false)) \
				and not state.damaged.has(String(d.get("uid", ""))):
			out.append(String(d.get("uid", "")))
	return out


## D1171: one with wishes left today ("" none).
static func available(state: GameState) -> String:
	for at: String in places(state):
		if wishes_left(state, at) > 0:
			return at
	return ""


func _make_wish(r: BackendRequest) -> BackendResult:
	var item: ItemData = game.items.get(StringName(String(r.payload.get("item", "")))) as ItemData
	var n: int = int(r.payload.get("count", 1))
	var at := String(r.payload.get("at", ""))
	if not can_wish_for(game, item) or n < 1 or n > WISH_MOST or (not at.is_empty() and not places(game).has(at)):
		return BackendResult.refuse("", &"bad_request")
	if wishes_left(game, at) <= 0:
		return BackendResult.refuse("", &"no_wishes_left")
	var cost: int = price(item) * n
	if game.kokorozuke < cost:
		return BackendResult.refuse("", &"not_enough_fox")
	game.kokorozuke -= cost
	game.spend("wishes", 0, cost)
	game.add_item(item.id, n)
	var day: int = MarketRules.game_day(game.now())  # (D919)
	if int(game.wishes.get("day", -1)) != day or not game.wishes.get("made", 0) is Dictionary:
		game.wishes = {"day": day, "made": {}}
	var made: Dictionary = game.wishes["made"]
	made[at] = int(made.get(at, 0)) + 1
	game.record(&"wish")
	game.notify()
	return BackendResult.accept("", {"item": String(item.id), "count": n, "paid": cost, "left": wishes_left(game, at), "at": at})
