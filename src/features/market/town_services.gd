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
## Polish-02 #33 (the owner: "opening land toward the river, lake or sea adds fishing spots; the player can hire more
## fishermen"): each plot by the water, once the player has it, has a fishing spot for one more: [its water, his name].
const FISHER_PLOTS: Dictionary = {"lakeside_north": ["lake", "Heita"], "far_bank": ["river", "Rokurō"], "port": ["sea", "Old Kanji"]}
const _WORDS_FISHERS: Array = ["Heita", "Rokurō", "Old Kanji"]  # i18n
const FISHER_HIRE: int = 300


## D656 (the owner: "remove the market's fishermen: we hire a fisherman as a farm helper"): the old sellers by the water
## are gone (their catch for sale, the waterside hires); Old Tetsu at each water part bought takes their place.
static func fishermen(_state: GameState) -> Dictionary:
	return {}


# --- Old Tetsu, at each water part (D656) --------------------------------------------------------------------------
## The owner: "Old Tetsu at every water part in the market: once the player buys the water he stands near it with a chat
## on top (I'm a fisherman, I can fish for you…); the player hires him there, one a part; the player collects his fish;
## he levels up twice: then he brings his fish in himself, then walks it to the stores, stalls and restaurants that sell
## it and goes back to fishing; he fishes by day only; at night only with a skill bought with kokorozuke and a lot of
## materials".
## D704 (the owner: "no paying Tetsu to fish again: we hired him; but his price ×3, for he's hired for 30 days (game
## time)"): a hire is 900 for 30 game days; hired again any time (the days added on); while hired he goes back to his
## fishing by himself whenever his bag is emptied.
const TETSU_HIRE: int = 900
const TETSU_DAYS: int = 30
## D659 (the owner: "each fish about 18 s, shorter as they level up, to 8 s"): his time per catch by level.
## D732 (the owner: "Tetsu's fishing time up to a minute each"): a minute a catch at level 1; training still quickens him.
const TETSU_EVERY: Array[int] = [60, 60, 50, 40]
## D701 (the owner: "hire Tetsu as often as the player wants, any time, no cooldown; he stops fishing with 12 fish in
## his bag; at a low level, or with no stall, store or restaurant needing fish yet, the player collects them; otherwise he
## walks them to each of those places while his bag has fish, and the player can still collect from him on the way (a
## fish over his head)"): one hire is one trip of up to 12 fish; sent out again whenever he is not fishing.
const TETSU_BASKET: int = 12
## D801 (the owner: "with nothing chosen to catch he catches at random, but slower, about 1.5 min a fish, and the chance
## of a rare fish is really low"): his own catch, nothing ordered: one fish each time, half as slow again, these odds
## (common, uncommon, rare, epic, legendary).
const TETSU_OWN_SLOW: float = 1.5
const TETSU_OWN_ODDS: Array[float] = [86.0, 12.5, 1.3, 0.2, 0.0]

const TETSU_LEVEL_COST: Array[int] = [0, 0, 800, 2000]  # (to level 2, to level 3)
const TETSU_NIGHT_FOX: int = 30
const TETSU_NIGHT_ITEMS: Dictionary = {"wood": 20, "plank": 10, "rope": 10, "iron_ore": 10, "candle": 2}  # (D1050: candles, not shop-made lanterns)


static func tetsu_at_work(state: GameState, part: String) -> bool:
	var t: Dictionary = state.tetsu.get(part, {})
	if t.is_empty() or not tetsu_fishing(t) or not tetsu_hired(state, t):
		return false
	return GameState.is_day_hour(GameClock.hour()) or bool(t.get("night", false)) or not GameState.shifts_on


## D704: fishing while his bag has room (a full bag: he delivers it or waits for the player; emptied, he fishes again).
static func tetsu_fishing(t: Dictionary) -> bool:
	return basket_count(t) < TETSU_BASKET


## D704: his hire still runs (saves from before D704: hired with no end, given their 30 days from now on first look).
static func tetsu_hired(state: GameState, t: Dictionary) -> bool:
	return state.now() < int(t.get("until", state.now() + 1))


static func tetsu_days_left(state: GameState, t: Dictionary) -> int:
	var left: int = int(t.get("until", state.now())) - state.now()
	return maxi(0, int(ceil(float(left) / float(MarketRules.MARKET_SECONDS))))


static func basket_count(t: Dictionary) -> int:
	var n: int = 0
	for f: Variant in (t.get("basket", {}) as Dictionary):
		n += int(t.basket[f])
	return n


func _market_part(part: String) -> Dictionary:
	if part.begins_with("farm_") or not game.water_plots.has(part):
		return {}
	return MarketRules.water_plots(load(MarketRules.MARKET_TERRAIN) as WorldTerrain).get(part, {})


func _hire_tetsu(r: BackendRequest) -> BackendResult:
	var part := String(r.payload.get("part", ""))
	if _market_part(part).is_empty():
		return BackendResult.refuse("", &"water_closed")
	var t: Dictionary = game.tetsu.get(part, {})
	if game.coins < TETSU_HIRE:
		return BackendResult.refuse("", &"not_enough_coins")
	game.coins -= TETSU_HIRE
	game.spend("hiring", TETSU_HIRE)
	if t.is_empty():
		t = {"at": game.now(), "level": 1, "night": false, "basket": {}}
	var from: int = maxi(game.now(), int(t.get("until", 0)))  # (hired again while hired: the days added on)
	t["until"] = from + TETSU_DAYS * MarketRules.MARKET_SECONDS
	t["next"] = game.now() + TETSU_EVERY[clampi(int(t.get("level", 1)), 1, 3)]
	game.tetsu[part] = t
	game.record(&"hire_fisher")
	game.notify()
	return BackendResult.accept("", {"part": part, "fee": TETSU_HIRE, "until": int(t.until)})


## His catch, when it is due and he is at work: 1–2 of his water's fish into his bag (D701: every level); with 12 in it
## he stops ("full": the player is told).
func _tetsu_catch(r: BackendRequest) -> BackendResult:
	var part := String(r.payload.get("part", ""))
	var info: Dictionary = _market_part(part)
	var t: Dictionary = game.tetsu.get(part, {})
	if info.is_empty() or t.is_empty():
		return BackendResult.refuse("", &"bad_request")
	if not t.has("until"):  # (D704: hired before hires had days: his 30 start now)
		t["until"] = game.now() + TETSU_DAYS * MarketRules.MARKET_SECONDS
		game.tetsu[part] = t
	if not tetsu_at_work(game, part):
		return BackendResult.refuse("", &"off_shift")
	if game.now() < int(t.get("next", 0)):
		return BackendResult.refuse("", &"not_ready")
	var level: int = int(t.get("level", 1))
	if basket_count(t) >= TETSU_BASKET:
		return BackendResult.refuse("", &"basket_full")
	var roll: int = hash(part + str(game.now()))
	# (D690: what the player ordered (from their Fish Book); no order: his own mostly-common catch)
	# D1161 (the owner: "with a fish asked for, he fishes only that, maybe some junk, never other fish; his bag shared
	# out: one kind, that fish and some junk till the bag is full; two, 6 and 6; three, an equal share each"): each catch
	# is one of the chosen kinds (the one with the fewest in his bag, under its share: TETSU_BASKET / kinds) or, now and
	# then (ORDER_JUNK %), a bit of cheap junk; never another fish.
	var order: Array = t.get("order", [])
	var caught: ItemData = null
	var room: int = TETSU_BASKET
	if order.is_empty():
		caught = CatchRoll.roll(game, String(info.water), TETSU_OWN_ODDS, roll)  # (D662, D801)
	else:
		var share: int = maxi(1, TETSU_BASKET / order.size())
		var bag: Dictionary = t.get("basket", {})
		var fewest: String = ""
		for k: Variant in order:
			var have: int = int(bag.get(String(k), 0))
			if have < share and (fewest.is_empty() or have < int(bag.get(fewest, 0))):
				fewest = String(k)
		if fewest.is_empty() or posmod(roll >> 8, 100) < ORDER_JUNK:
			caught = _junk(roll)  # (every kind has its share, or a bit of junk now and then)
		else:
			caught = game.items.get(StringName(fewest)) as ItemData
			room = share - int(bag.get(fewest, 0))
	if caught == null:
		return BackendResult.refuse("", &"bad_request")
	var fish: String = String(caught.id)
	var n: int = 1 if CatchRoll.rank(caught) >= 2 or caught.catch_kind == &"junk" or order.is_empty() else 1 + posmod(roll >> 4, 2)
	n = mini(n, room)
	t["next"] = game.now() + int(TETSU_EVERY[clampi(level, 1, 3)] * (TETSU_OWN_SLOW if order.is_empty() else 1.0))
	n = mini(n, TETSU_BASKET - basket_count(t))
	var basket: Dictionary = t.get("basket", {})
	basket[fish] = int(basket.get(fish, 0)) + n
	t["basket"] = basket
	var full: bool = basket_count(t) >= TETSU_BASKET
	game.tetsu[part] = t
	game.record(StringName("catch_" + fish), n)
	game.record(&"fish", n)  # (D801: his catch counts for "Catch 10 fish")
	game.notify()
	return BackendResult.accept("", {"fish": fish, "count": n, "stored": false, "full": full})


## D701: what he walks round with (level 3): n of a fish out of his bag into the storehouse, for the place he stands at
## to shelve it (the `stock` request that follows); [] when his bag has none of it.
func _tetsu_hand(r: BackendRequest) -> BackendResult:
	var part := String(r.payload.get("part", ""))
	var fish := String(r.payload.get("fish", ""))
	var t: Dictionary = game.tetsu.get(part, {})
	var basket: Dictionary = t.get("basket", {})
	var n: int = mini(int(r.payload.get("count", 0)), int(basket.get(fish, 0)))
	if n <= 0:
		return BackendResult.refuse("", &"nothing_ready")
	basket[fish] = int(basket[fish]) - n
	if int(basket[fish]) <= 0:
		basket.erase(fish)
	t["basket"] = basket
	game.tetsu[part] = t
	game.add_item(StringName(fish), n)
	game.notify()
	return BackendResult.accept("", {"fish": fish, "count": n})


func _tetsu_collect(r: BackendRequest) -> BackendResult:
	var part := String(r.payload.get("part", ""))
	var t: Dictionary = game.tetsu.get(part, {})
	var n: int = basket_count(t)
	if n <= 0:
		return BackendResult.refuse("", &"nothing_ready")
	var got: Dictionary = (t.basket as Dictionary).duplicate()
	for f: Variant in got:
		game.add_item(StringName(String(f)), int(got[f]))
	t["basket"] = {}
	game.tetsu[part] = t
	game.add_xp(n)
	game.notify()
	return BackendResult.accept("", {"items": got, "count": n})


func _tetsu_level(r: BackendRequest) -> BackendResult:
	var part := String(r.payload.get("part", ""))
	var t: Dictionary = game.tetsu.get(part, {})
	var level: int = int(t.get("level", 1))
	if t.is_empty() or level >= 3:
		return BackendResult.refuse("", &"max_level")
	var cost: int = TETSU_LEVEL_COST[level + 1]
	if game.coins < cost:
		return BackendResult.refuse("", &"not_enough_coins")
	game.coins -= cost
	game.spend("hiring", cost)
	t["level"] = level + 1
	game.tetsu[part] = t
	game.notify()
	return BackendResult.accept("", {"level": level + 1})


func _tetsu_night(r: BackendRequest) -> BackendResult:
	var part := String(r.payload.get("part", ""))
	var t: Dictionary = game.tetsu.get(part, {})
	if t.is_empty() or bool(t.get("night", false)):
		return BackendResult.refuse("", &"bad_request")
	if game.fox < TETSU_NIGHT_FOX:
		return BackendResult.refuse("", &"not_enough_fox")
	for id: Variant in TETSU_NIGHT_ITEMS:
		if game.count(StringName(String(id))) < int(TETSU_NIGHT_ITEMS[id]):
			return BackendResult.refuse("", &"missing_ingredients")
	game.fox -= TETSU_NIGHT_FOX
	for id: Variant in TETSU_NIGHT_ITEMS:
		game.add_item(StringName(String(id)), -int(TETSU_NIGHT_ITEMS[id]))
	t["night"] = true
	game.tetsu[part] = t
	game.notify()
	return BackendResult.accept("", {})


## D690 (the owner: "the player can only order what is in their collection book, and the fisherman's level decides how
## many kinds can be ordered at once: so the player has to fish to fill the book"): tetsu_order {part, fish: [ids]}.
## D755: how often (in 100) a catch is one of the chosen kinds; the rest is his usual catch.
const ORDER_SHARE: int = 50  # (D755: no longer used: D1161 catches only the chosen kinds)
## D1161: how often (%) a catch for a chosen list is junk instead; and the cheap junk he brings up (never koban,
## pearls or treasure boxes).
const ORDER_JUNK: int = 14
const CHEAP_JUNK: Array[String] = ["driftwood", "kelp_tangle", "old_geta", "zori", "broken_kasa", "broken_lantern", "ukidama"]


func _junk(roll: int) -> ItemData:
	var have: Array = CHEAP_JUNK.filter(func(id: String) -> bool: return game.items.has(StringName(id)))
	if have.is_empty():
		return null
	return game.items.get(StringName(String(have[posmod(roll >> 12, have.size())]))) as ItemData


static func tetsu_kinds(level: int) -> int:
	return clampi(level, 1, 3)


func _tetsu_order(r: BackendRequest) -> BackendResult:
	var part := String(r.payload.get("part", ""))
	var t: Dictionary = game.tetsu.get(part, {})
	var info: Dictionary = _market_part(part)
	if t.is_empty() or info.is_empty():
		return BackendResult.refuse("", &"bad_request")
	var want: Array = r.payload.get("fish", [])
	if want.size() > tetsu_kinds(int(t.get("level", 1))):
		return BackendResult.refuse("", &"too_many")
	for id: Variant in want:
		var it: ItemData = game.items.get(StringName(String(id))) as ItemData
		if it == null or it.kind != ItemData.Kind.FISH or String(it.water) != String(info.water):
			return BackendResult.refuse("", &"bad_request")
		if int(game.lifetime.get("catch_" + String(id), 0)) <= 0:
			return BackendResult.refuse("", &"not_in_book")
	t["order"] = want.duplicate()
	game.tetsu[part] = t
	game.notify()
	return BackendResult.accept("", {"order": want})


## The old waterside fishermen's hires paid back (they are gone), once.
func _refund_fishers(_r: BackendRequest) -> BackendResult:
	if game.fishers_refunded:
		return BackendResult.refuse("", &"bad_request")
	game.fishers_refunded = true
	var back: int = game.fishers_hired.size() * FISHER_HIRE
	game.coins += back
	game.fishers_hired.clear()
	game.notify()
	return BackendResult.accept("", {"coins": back})
const CATCH: Dictionary = {"river": ["ayu"], "lake": ["carp", "shijimi", "ayu"], "sea": ["tako", "tai", "nori"]}
const FISH_DISCOUNT: float = 0.6
const FISH_A_DAY: int = 6

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"drop_lost", &"pick_lost", &"return_lost", &"herbal_new", &"deliver_herbal", &"buy_fish", &"hire_fisher",
			&"hire_tetsu", &"tetsu_catch", &"tetsu_collect", &"tetsu_level", &"tetsu_night", &"refund_fishers", &"tetsu_order", &"tetsu_hand", &"deed_request", &"deed_collect"]:
		backend.register(action, Callable(self, "_" + String(action)))


# --- the town hall's land deeds (D712) ----------------------------------------------------------------------------
## The owner: "the town hall is where the player requests land deeds: it needs materials, coins, kokorozuke and a wait;
## so the deeds drop less elsewhere". One deed a request, one request at a time; each deed issued makes the next dearer.
const DEED_WAIT: int = 300  # (5 minutes; D805, the owner: "a third of the time": was 15)
const DEED_ITEMS: Dictionary = {"plank": 8, "stone": 10, "iron_ore": 4, "rope": 4}


static func deed_price(state: GameState) -> Vector2i:
	var issued: int = int(state.lifetime.get("deed_issued", 0))
	return Vector2i(1200 + 400 * mini(issued, 20), 15 + 5 * mini(issued, 12))  # (coins, kokorozuke)


static func deed_left(state: GameState) -> int:
	if state.deed_order.is_empty():
		return -1
	return maxi(0, int(state.deed_order.ready) - state.now())


func _deed_request(_r: BackendRequest) -> BackendResult:
	if not game.deed_order.is_empty():
		return BackendResult.refuse("", &"not_ready")
	var price: Vector2i = deed_price(game)
	if game.coins < price.x:
		return BackendResult.refuse("", &"not_enough_coins")
	if game.fox < price.y:
		return BackendResult.refuse("", &"not_enough_fox")
	for id: Variant in DEED_ITEMS:
		if game.count(StringName(String(id))) < int(DEED_ITEMS[id]):
			return BackendResult.refuse("", &"missing_ingredients")
	game.coins -= price.x
	game.fox -= price.y
	game.spend("land", price.x)
	for id: Variant in DEED_ITEMS:
		game.add_item(StringName(String(id)), -int(DEED_ITEMS[id]))
	# D1016 (the owner: "this request is instant: remove the waiting"): the deed is sealed at once, into the storehouse
	# (a deed already being drawn up on an older save is still collected as before)
	game.add_item(&"land_deed", 1)
	game.record(&"deed_issued")
	game.notify()
	return BackendResult.accept("", {"item": "land_deed", "count": 1})


func _deed_collect(_r: BackendRequest) -> BackendResult:
	if game.deed_order.is_empty() or game.now() < int(game.deed_order.ready):
		return BackendResult.refuse("", &"not_ready")
	game.deed_order = {}
	game.add_item(&"land_deed", 1)
	game.record(&"deed_issued")
	game.notify()
	return BackendResult.accept("", {"item": "land_deed", "count": 1})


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


## Polish-04 #31 (Hibi Town's lost & found desk): {id} returns one thing (a Return button a row), none returns all;
## each return is kept in `lost_returned` (what, whose, when) for the desk's list.
func _return_lost(r: BackendRequest) -> BackendResult:
	var back: Array = carried()
	var one := String(r.payload.get("id", ""))
	if not one.is_empty():
		back = back.filter(func(e: Dictionary) -> bool: return String(e.id) == one)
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
		var tip: int = 1 if rng.randf() < 0.35 else 0
		tips += tip
		game.lost_items.erase(e)
		# (D865: what this return gave, shown on the desk's list)
		game.lost_returned.push_front({"item": String(e.item), "owner": who, "at": game.now(), "found": int(e.get("at", 0)),
			"coins": LOST_COINS, "kokorozuke": tip, "hearts": 1 if not who.is_empty() else 0, "xp": 5})
	if game.lost_returned.size() > 20:
		game.lost_returned.resize(20)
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
		var herb: ItemData = game.items.get(StringName(id)) as ItemData
		if herb != null and OrderRules.orderable(game, herb):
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

## hire_fisher {plot}: one more fisherman at a plot by the water the player has (its water open).
func _hire_fisher(r: BackendRequest) -> BackendResult:
	var plot := String(r.payload.get("plot", ""))
	if not FISHER_PLOTS.has(plot) or game.fishers_hired.has(plot):
		return BackendResult.refuse("", &"bad_request")
	if not game.land_plots.has(plot):
		return BackendResult.refuse("", &"outside_land")
	if not game.waters_open.has(String(FISHER_PLOTS[plot][0])) and String(FISHER_PLOTS[plot][0]) != "river":
		return BackendResult.refuse("", &"water_closed")
	if game.coins < FISHER_HIRE:
		return BackendResult.refuse("", &"not_enough_coins")
	game.coins -= FISHER_HIRE
	game.spend("hiring", FISHER_HIRE)
	game.fishers_hired[plot] = game.now()
	game.notify()
	return BackendResult.accept("", {"who": "fisher_" + plot})

## A fisherman's catch for sale today: {fish, count, price, day} (made on the first look of the day).
static func catch_of(state: GameState, who: String) -> Dictionary:
	var day: int = MarketRules.game_day(state.now())
	var c: Dictionary = state.fishermen.get(who, {})
	if int(c.get("day", -1)) == day:
		return c
	var water: String = String(fishermen(state).get(who, "river"))
	var pool: Array = CATCH.get(water, ["ayu"]).duplicate()  # (#35: each his own water's fish: the sea's only from the sea)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(who + str(day))
	var fish: String = String(pool[rng.randi() % pool.size()])
	var item: ItemData = state.items.get(StringName(fish)) as ItemData
	c = {"fish": fish, "count": FISH_A_DAY, "price": maxi(1, int(round((item.price if item != null else 10) * FISH_DISCOUNT))), "day": day}
	state.fishermen[who] = c
	return c


func _buy_fish(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	if not fishermen(game).has(who):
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
