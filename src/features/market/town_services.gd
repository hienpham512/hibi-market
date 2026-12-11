class_name TownServices
extends RefCounted
## D258 (overnight list items 23–25): the town's services, as rules (rule 6).
## - **Lost and found** (the guard post, 番所): customers sometimes drop a belonging; it lies glowing somewhere in the
##   market until picked up, then is returned at the guard post: hearts with its owner and a small reward.
##     drop_lost {owner, item, x, z}   a customer dropped something (at most MAX_LOST lying about, one every DROP_GAP s)
##     pick_lost {id}                  picked up (carried until returned)
##     return_lost {}                  everything carried, returned: +1 heart with each owner, coins, a chance of
##                                     kokorozuke
## - **Herbal requests** (the pharmacy, Midori-sensei): one request at a time for a good the farm makes; delivering it
##   gives coins, hearts with the doctor and XP; a new one comes a while later.
##     herbal_new {}  ·  deliver_herbal {}
## - **Fishermen** at the lake and the river sell part of their catch cheaply, a few each day.
##     buy_fish {who, count}

const MAX_LOST: int = 3
const DROP_GAP: int = 150
const LOST_COINS: int = 25
## Belongings: id -> line icon (all shown as a glowing bundle in the world; the words in the notification).
const BELONGINGS: Dictionary = {"fan": "Folding fan", "comb": "Hair comb", "pouch": "Coin pouch", "charm": "Shrine charm",
	"letter": "Letter", "pipe": "Pipe", "bell": "Little bell", "scarf": "Scarf"}
const _WORDS: Array = ["Folding fan", "Hair comb", "Coin pouch", "Shrine charm", "Letter", "Pipe", "Little bell", "Scarf"]  # i18n
const HERBS: Array[String] = ["tea_leaves", "umeboshi", "yuzu", "sesame", "mikan", "matcha", "ume", "green_tea", "miso"]
const HERBAL_SECONDS: int = 1800
const HERBAL_GAP: int = 300
const DOCTOR: String = "c19_midori"
## Fishermen: id -> the water they fish (the catch follows what that water gives).
const FISHERMEN: Dictionary = {"fisher_river": "river", "fisher_lake": "lake"}
const CATCH: Dictionary = {"river": ["ayu"], "lake": ["carp", "shijimi", "ayu"], "sea": ["tako", "tai", "nori"]}
const FISH_DISCOUNT: float = 0.6
const FISH_A_DAY: int = 6

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"drop_lost", &"pick_lost", &"return_lost", &"herbal_new", &"deliver_herbal", &"buy_fish"]:
		backend.register(action, Callable(self, "_" + String(action)))


# --- lost and found -----------------------------------------------------------------------------------------------

func _drop_lost(r: BackendRequest) -> BackendResult:
	var lying: int = game.lost_items.filter(func(e: Dictionary) -> bool: return not bool(e.get("carried", false))).size()
	if lying >= MAX_LOST:
		return BackendResult.refuse("", &"limit")
	var last: int = 0
	for e: Dictionary in game.lost_items:
		last = maxi(last, int(e.get("at", 0)))
	if game.now() - last < DROP_GAP:
		return BackendResult.refuse("", &"not_ready")
	var item := String(r.payload.get("item", ""))
	if not BELONGINGS.has(item):
		return BackendResult.refuse("", &"bad_request")
	var entry: Dictionary = {"id": "lost%d" % game.next_uid, "owner": String(r.payload.get("owner", "")), "item": item,
		"x": float(r.payload.get("x", 0.0)), "z": float(r.payload.get("z", 0.0)), "at": game.now(), "carried": false}
	game.next_uid += 1
	game.lost_items.append(entry)
	game.notify()
	return BackendResult.accept("", {"entry": entry})


func _pick_lost(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("id", ""))
	for e: Dictionary in game.lost_items:
		if String(e.id) == id and not bool(e.get("carried", false)):
			e.carried = true
			game.notify()
			return BackendResult.accept("", {"entry": e})
	return BackendResult.refuse("", &"bad_request")


func carried() -> Array:
	return game.lost_items.filter(func(e: Dictionary) -> bool: return bool(e.get("carried", false)))


func _return_lost(_r: BackendRequest) -> BackendResult:
	var back: Array = carried()
	if back.is_empty():
		return BackendResult.refuse("", &"nothing")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("lost" + str(game.now()))
	var tips: int = 0
	var owners: Array = []
	for e: Dictionary in back:
		var who: String = String(e.owner)
		if not who.is_empty():
			game.hearts[who] = mini(10, int(game.hearts.get(who, 0)) + 1)
			owners.append(who)
		if rng.randf() < 0.35:
			tips += 1
		game.lost_items.erase(e)
	var coins: int = LOST_COINS * back.size()
	game.coins += coins
	game.earn("gifts", coins, tips)
	game.kokorozuke += tips
	game.add_xp(5 * back.size())
	game.record(&"lost_returned", back.size())
	game.notify()
	return BackendResult.accept("", {"count": back.size(), "coins": coins, "kokorozuke": tips, "owners": owners})


# --- the pharmacy -------------------------------------------------------------------------------------------------

func _herbal_new(_r: BackendRequest) -> BackendResult:
	if not game.herbal.is_empty() and int(game.herbal.get("until", 0)) > game.now():
		return BackendResult.refuse("", &"not_ready")
	if int(game.herbal.get("next", 0)) > game.now():
		return BackendResult.refuse("", &"not_ready")
	var can: Array[String] = []
	for id: String in HERBS:
		var item: ItemData = game.items.get(StringName(id)) as ItemData
		if item != null and OrderRules.orderable(game, item):
			can.append(id)
	if can.is_empty():
		can.append("tea_leaves")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("herbal" + str(game.now()))
	var id: String = can[rng.randi() % can.size()]
	var item: ItemData = game.items.get(StringName(id)) as ItemData
	var n: int = clampi(int(round(60.0 / maxf(1.0, float(item.price)))), 2, 8)
	game.herbal = {"item": id, "count": n, "until": game.now() + HERBAL_SECONDS,
		"coins": int(round(item.price * n * 1.5)) + 20}
	game.notify()
	return BackendResult.accept("", game.herbal)


func _deliver_herbal(_r: BackendRequest) -> BackendResult:
	if game.herbal.is_empty() or not game.herbal.has("item"):
		return BackendResult.refuse("", &"bad_request")
	var id := StringName(String(game.herbal.item))
	var n: int = int(game.herbal.count)
	if game.count(id) < n:
		return BackendResult.refuse("", &"missing_ingredients")
	game.add_item(id, -n)
	var coins: int = int(game.herbal.coins)
	game.coins += coins
	game.earn("requests", coins)
	game.hearts[DOCTOR] = mini(10, int(game.hearts.get(DOCTOR, 0)) + 1)
	game.add_xp(8)
	game.record(&"herbal")
	game.herbal = {"next": game.now() + HERBAL_GAP}
	game.notify()
	return BackendResult.accept("", {"coins": coins, "hearts": int(game.hearts[DOCTOR])})


# --- the fishermen ------------------------------------------------------------------------------------------------

## A fisherman's catch for sale today: {fish, count, price, day} (made on the first look of the day).
static func catch_of(state: GameState, who: String) -> Dictionary:
	var day: int = MarketRules.game_day(state.now())
	var c: Dictionary = state.fishermen.get(who, {})
	if int(c.get("day", -1)) == day:
		return c
	var water: String = String(FISHERMEN.get(who, "river"))
	var pool: Array = CATCH.get(water, ["ayu"]).duplicate()
	if state.waters_open.has("sea") and who == "fisher_lake":
		pool.append_array(CATCH["sea"])  # (once the sea opens, the lake fisherman brings sea fish from the port too)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(who + str(day))
	var fish: String = String(pool[rng.randi() % pool.size()])
	var item: ItemData = state.items.get(StringName(fish)) as ItemData
	c = {"fish": fish, "count": FISH_A_DAY, "price": maxi(1, int(round((item.price if item != null else 10) * FISH_DISCOUNT))), "day": day}
	state.fishermen[who] = c
	return c


func _buy_fish(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	if not FISHERMEN.has(who):
		return BackendResult.refuse("", &"bad_request")
	var c: Dictionary = catch_of(game, who)
	var n: int = clampi(int(r.payload.get("count", 1)), 1, int(c.count))
	if int(c.count) <= 0:
		return BackendResult.refuse("", &"sold_out")
	var cost: int = int(c.price) * n
	if game.coins < cost:
		return BackendResult.refuse("", &"not_enough_coins")
	game.coins -= cost
	game.spend("farm_items", cost)
	game.add_item(StringName(String(c.fish)), n)
	c.count = int(c.count) - n
	game.record(StringName("catch_" + String(c.fish)), n)
	game.notify()
	return BackendResult.accept("", {"fish": String(c.fish), "count": n, "cost": cost})
