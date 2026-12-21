class_name IslandTown
extends RefCounted
## D1378 (the owner: "the task on the island is restore, make it live again, then unlock the tourists so there are
## customers going to the island, make it like a town again, with the shops as well, new shops, souvenirs made from
## island goods; island gatherings, island helpers; in the night fireworks festivals; when the island is fully
## unlocked a big festival happens and the game ends, the player free to play as they like"): Hoshimi-jima as a
## living town, its rules only (IslandView shows it, IslandUi its windows).
##
## - Tourists come once the port and the keeper's house are restored (`open`): so many an hour (`rate`), more for
##   each project restored, the onsen and the lodge; twice as many on a fireworks night. Each tourist visits a shop
##   with stock and buys one thing at its shop's price (the market price × its rate); the takings wait in its till.
##   Worked out from UTC whenever asked (`tick`, at most CATCH_UP hours at once), the same answer every time.
## - Renown: every tourist counts; at RENOWN visitors the island's renown grows a star (a shelf more at 2 and 4).
## - The workshop makes souvenirs from island goods (data/island/crafts), a queue of QUEUE, each its own wait.
## - Wishes: WISHES tourists' wishes on the board by the port, each a good wanted for coins and sea glass; a filled
##   one comes back WISH_WAIT later with a new wish.
## - Helpers: the islanders who came home (the restored projects' residents) each take a job: keep a shop (its
##   prices ×HELPER_SHOP), the workshop (its waits ×HELPER_CRAFT) or gather (a basket of island finds every
##   GATHER_HOURS).
## - Fireworks nights (`hanabi_night`): once the lodge stands, on new-moon and quarter-moon nights, 18:00–24:00.
## - The grand festival: every project restored and RENOWN_FESTIVAL stars: the Hoshimi Grand Festival, once; the
##   story's last step (chapter 18), then the game is the player's to play on.
## Saved in GameState.island.town: {last, carry, visitors, sold, shops {id: {slots: [[item, n]], till}},
##   crafts [[recipe, ready]], wishes [{item, n, coins, glass, back}], helpers {cast: job}, gathered {cast: unix},
##   grand (unix)}.
## Requests: island_tick · island_stock {shop, item, n} · island_unstock {shop, slot} · island_till {shop}
##   · island_craft {recipe} · island_craft_collect · island_wish {wish} · island_helper {who, job}
##   · island_gathered {who} · island_grand_festival.

const SHOPS_DIR: String = "res://data/island/shops"
const CRAFTS_DIR: String = "res://data/island/crafts"
const OPENS_WITH: Array[String] = ["port_beach", "keeper_house"]
const BASE_RATE: float = 4.0           # tourists an hour when it opens
const RATE_EACH: float = 2.0           # and for each project restored after
const ONSEN_RATE: float = 1.25
const LODGE_RATE: float = 1.5
const HANABI_RATE: float = 2.0
const CATCH_UP: float = 10.0           # hours worked out at most at once (away longer: the island waited)
const SLOT_SIZE: int = 10
const SLOTS: int = 3                   # shelves a shop, a shelf more at renown 2 and 4
const RENOWN: Array[int] = [0, 40, 120, 300, 600]   # visitors for each star (1–5)
const RENOWN_FESTIVAL: int = 4
const QUEUE: int = 3
const WISHES: int = 3
const WISH_WAIT: int = 2 * 3600
const HELPER_SHOP: float = 1.25
const HELPER_CRAFT: float = 0.7
const GATHER_HOURS: float = 3.0
const GATHER_FINDS: Array[String] = ["sea_glass", "kombu", "nori", "sazae", "ukidama", "wood", "shikwasa"]
const HELPER_JOBS: Array[String] = ["", "workshop", "gather"]   # and "shop:<id>"
const FESTIVAL_COINS: int = 30000
const FESTIVAL_KOKORO: int = 150
const FESTIVAL_XP: int = 2000
## Wishes: what tourists may wish for (souvenirs first), [item, n lo, n hi].
const WISH_GOODS: Array = [["sea_glass_chime", 1, 2], ["shell_charm", 1, 3], ["kokuto_candy", 1, 3],
	["kombu_gift", 1, 2], ["driftwood_owl", 1, 2], ["pearl_kanzashi", 1, 1], ["star_sand", 1, 3],
	["pineapple", 2, 5], ["shikwasa", 3, 6], ["kokuto", 2, 4], ["reef_fish", 1, 3], ["pineapple_jam", 1, 2],
	["coconut_mochi", 1, 3], ["onigiri", 2, 4]]

static var _shops: Array[IslandShopData] = []
static var _crafts: Array[IslandCraftData] = []

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"island_tick", &"island_stock", &"island_unstock", &"island_till", &"island_craft",
			&"island_craft_collect", &"island_wish", &"island_helper", &"island_gathered", &"island_grand_festival"]:
		backend.register(action, Callable(self, "_" + String(action)))


# --- data ---------------------------------------------------------------------------------------------------------

static func shops() -> Array[IslandShopData]:
	if _shops.is_empty():
		for f: String in ResourceLoader.list_directory(SHOPS_DIR):
			var d := load(SHOPS_DIR.path_join(f.trim_suffix(".remap"))) as IslandShopData if f.contains(".tres") else null
			if d != null:
				_shops.append(d)
		_shops.sort_custom(func(a: IslandShopData, b: IslandShopData) -> bool: return a.order < b.order)
	return _shops


static func shop(id: String) -> IslandShopData:
	for d: IslandShopData in shops():
		if String(d.id) == id:
			return d
	return null


static func crafts() -> Array[IslandCraftData]:
	if _crafts.is_empty():
		for f: String in ResourceLoader.list_directory(CRAFTS_DIR):
			var d := load(CRAFTS_DIR.path_join(f.trim_suffix(".remap"))) as IslandCraftData if f.contains(".tres") else null
			if d != null:
				_crafts.append(d)
		_crafts.sort_custom(func(a: IslandCraftData, b: IslandCraftData) -> bool: return a.order < b.order)
	return _crafts


static func craft(id: String) -> IslandCraftData:
	for d: IslandCraftData in crafts():
		if String(d.id) == id:
			return d
	return null


static func item(state: GameState, id: String) -> ItemData:
	return state.items.get(StringName(id)) as ItemData


# --- state --------------------------------------------------------------------------------------------------------

static func town(state: GameState) -> Dictionary:
	if not state.island.has("town"):
		state.island["town"] = {}
	var t: Dictionary = state.island.town
	for k: String in ["shops", "helpers", "gathered"]:
		if not t.has(k):
			t[k] = {}
	for k: String in ["crafts", "wishes"]:
		if not t.has(k):
			t[k] = []
	return t


## Tourists come: the port and the keeper's house restored.
static func is_open(state: GameState) -> bool:
	for id: String in OPENS_WITH:
		if not IslandRules.restored(state, id):
			return false
	return true


static func shop_open(state: GameState, id: String) -> bool:
	var d: IslandShopData = shop(id)
	return d != null and is_open(state) and (d.opens_after.is_empty() or IslandRules.restored(state, d.opens_after))


static func craft_open(state: GameState, id: String) -> bool:
	var d: IslandCraftData = craft(id)
	return d != null and shop_open(state, "workshop") and (d.opens_after.is_empty() or IslandRules.restored(state, d.opens_after))


static func visitors(state: GameState) -> int:
	return int(town(state).get("visitors", 0))


## The island's renown, 0 (closed) to 5 stars.
static func renown(state: GameState) -> int:
	if not is_open(state):
		return 0
	var v: int = visitors(state)
	var r: int = 0
	for k: int in RENOWN.size():
		if v >= RENOWN[k]:
			r = k + 1
	return r


## Visitors still wanted for the next star (0 at five).
static func renown_next(state: GameState) -> int:
	var r: int = renown(state)
	return 0 if r >= RENOWN.size() or r == 0 else RENOWN[r] - visitors(state)


static func slots(state: GameState) -> int:
	var r: int = renown(state)
	return SLOTS + (1 if r >= 2 else 0) + (1 if r >= 4 else 0)


## A fireworks night (花火の夜): the lodge restored; new-moon and quarter-moon nights, 18:00 to midnight.
static func hanabi_day(state: GameState, day: int) -> bool:
	return IslandRules.restored(state, "lodge") and MarketRules.moon_phase(day) in [0, 2, 6]


static func hanabi_night(state: GameState, unix: int) -> bool:
	return hanabi_day(state, MarketRules.game_day(unix)) and MarketRules.hour_of(unix) >= 18.0


## Tourists an hour now.
static func rate(state: GameState, unix: int = -1) -> float:
	if not is_open(state):
		return 0.0
	var at: int = state.now() if unix < 0 else unix
	var n: int = 0
	for d: IslandPlaceData in IslandRules.places():
		if IslandRules.restored(state, String(d.id)) and not OPENS_WITH.has(String(d.id)):
			n += 1
	var r: float = BASE_RATE + RATE_EACH * n
	if IslandRules.restored(state, "onsen"):
		r *= ONSEN_RATE
	if IslandRules.restored(state, "lodge"):
		r *= LODGE_RATE
	if hanabi_night(state, at):
		r *= HANABI_RATE
	return r


static func _shop_state(state: GameState, id: String) -> Dictionary:
	var shops_d: Dictionary = town(state).shops
	if not shops_d.has(id):
		shops_d[id] = {"slots": [], "till": 0}
	var s: Dictionary = shops_d[id]
	while (s.slots as Array).size() < slots(state):
		(s.slots as Array).append(["", 0])
	return s


static func shelves(state: GameState, id: String) -> Array:
	return _shop_state(state, id).slots


static func till(state: GameState, id: String) -> int:
	return int(_shop_state(state, id).till)


## Whether a shop takes a good.
static func sells(state: GameState, d: IslandShopData, item_id: String) -> bool:
	var it: ItemData = item(state, item_id)
	if d == null or d.workshop or it == null:
		return false
	match d.sells:
		&"souvenir":
			return it.souvenir
		&"imported":
			return it.store == &"imported"
		&"sweets":
			return it.store in [&"sweets", &"tea"] and it.kind == ItemData.Kind.PRODUCT
	return false


## What a tourist pays for one at a shop (its helper's bonus too).
static func price(state: GameState, d: IslandShopData, item_id: String) -> int:
	var it: ItemData = item(state, item_id)
	if it == null:
		return 0
	var p: float = float(it.price) * d.price_rate
	if helper_at(state, "shop:" + String(d.id)) != "":
		p *= HELPER_SHOP
	return maxi(1, roundi(p))


## Who works a job ("" none).
static func helper_at(state: GameState, job: String) -> String:
	var h: Dictionary = town(state).helpers
	for who: Variant in h:
		if String(h[who]) == job:
			return String(who)
	return ""


## The islanders home (the restored projects' residents), each a helper.
static func helpers(state: GameState) -> Array[String]:
	var out: Array[String] = []
	for d: IslandPlaceData in IslandRules.places():
		if IslandRules.restored(state, String(d.id)) and d.resident.begins_with("i"):
			out.append(d.resident)
	return out


static func job(state: GameState, who: String) -> String:
	return String((town(state).helpers as Dictionary).get(who, ""))


## Seconds until a gatherer's basket is full (0 ready, -1 not gathering).
static func gather_left(state: GameState, who: String) -> int:
	if job(state, who) != "gather":
		return -1
	var since: int = int((town(state).gathered as Dictionary).get(who, state.now()))
	var wait: int = 10 if state.quick() else int(GATHER_HOURS * 3600.0)
	return maxi(0, since + wait - state.now())


static func craft_seconds(state: GameState, d: IslandCraftData) -> int:
	var s: float = float(d.seconds)
	if helper_at(state, "workshop") != "":
		s *= HELPER_CRAFT
	return 6 if state.quick() else maxi(1, roundi(s))


## The workshop's queue: [[recipe, ready unix]].
static func queue(state: GameState) -> Array:
	return town(state).crafts


static func crafts_done(state: GameState) -> int:
	var n: int = 0
	for q: Variant in queue(state):
		if state.now() >= int((q as Array)[1]):
			n += 1
	return n


static func wishes(state: GameState) -> Array:
	var t: Dictionary = town(state)
	var w: Array = t.wishes
	if not is_open(state):
		return w
	var rng := RandomNumberGenerator.new()
	while w.size() < WISHES:
		rng.seed = hash([state.now(), w.size(), int(t.get("visitors", 0))])
		w.append(_new_wish(state, rng, 0))
	return w


static func _new_wish(state: GameState, rng: RandomNumberGenerator, back: int) -> Dictionary:
	var choices: Array = []
	for g: Array in WISH_GOODS:
		var c: IslandCraftData = craft(String(g[0]))
		if c != null and not craft_open(state, String(g[0])):
			continue
		if item(state, String(g[0])) == null:
			continue
		choices.append(g)
	var g2: Array = choices[rng.randi_range(0, choices.size() - 1)] if not choices.is_empty() else ["wood", 3, 5]
	var n: int = rng.randi_range(int(g2[1]), int(g2[2]))
	var it: ItemData = item(state, String(g2[0]))
	var worth: int = (it.price if it != null else 10) * n
	return {"item": String(g2[0]), "n": n, "coins": roundi(worth * 1.6) + 50, "glass": 1 + n / 2 + (1 if worth > 400 else 0),
		"back": back}


static func all_restored(state: GameState) -> bool:
	return IslandRules.next_place(state).is_empty()


static func festival_ready(state: GameState) -> bool:
	return all_restored(state) and renown(state) >= RENOWN_FESTIVAL and not festival_done(state)


static func festival_done(state: GameState) -> bool:
	return int(town(state).get("grand", 0)) > 0


# --- the tourists' day (worked out from UTC) ------------------------------------------------------------------------

## The tourists since the last time: each visits a shop with stock and buys one thing. Returns {visitors, sold, coins}.
static func tick(state: GameState) -> Dictionary:
	var t: Dictionary = town(state)
	var now_t: int = state.now()
	var last: int = int(t.get("last", 0))
	var out: Dictionary = {"visitors": 0, "sold": 0, "coins": 0}
	if not is_open(state):
		t["last"] = now_t
		return out
	if last <= 0 or last > now_t:
		t["last"] = now_t
		return out
	var span: float = minf(float(now_t - last) / 3600.0, CATCH_UP)
	if state.quick():
		span *= 60.0
	var due: float = float(t.get("carry", 0.0)) + rate(state, now_t) * span
	var n: int = floori(due)
	t["carry"] = due - n
	t["last"] = now_t
	if n <= 0:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([last, now_t, int(t.get("visitors", 0))])
	var open_shops: Array[IslandShopData] = []
	for d: IslandShopData in shops():
		if not d.workshop and shop_open(state, String(d.id)):
			open_shops.append(d)
	for k: int in n:
		out.visitors += 1
		var stocked: Array = []
		for d: IslandShopData in open_shops:
			for s: Variant in shelves(state, String(d.id)):
				if int((s as Array)[1]) > 0:
					stocked.append(d)
					break
		if stocked.is_empty() or rng.randf() < 0.15:  # (some only look round, bathe and go)
			continue
		var d2: IslandShopData = stocked[rng.randi_range(0, stocked.size() - 1)]
		var full: Array = []
		for s: Variant in shelves(state, String(d2.id)):
			if int((s as Array)[1]) > 0:
				full.append(s)
		var slot: Array = full[rng.randi_range(0, full.size() - 1)]
		slot[1] = int(slot[1]) - 1
		var p: int = price(state, d2, String(slot[0]))
		if int(slot[1]) <= 0:
			slot[0] = ""
			slot[1] = 0
		var ss: Dictionary = _shop_state(state, String(d2.id))
		ss["till"] = int(ss.till) + p
		out.sold += 1
		out.coins += p
	t["visitors"] = int(t.get("visitors", 0)) + int(out.visitors)
	t["sold"] = int(t.get("sold", 0)) + int(out.sold)
	return out


# --- requests -----------------------------------------------------------------------------------------------------

func _island_tick(_r: BackendRequest) -> BackendResult:
	var before: int = renown(game)
	var got: Dictionary = tick(game)
	got["renown_up"] = renown(game) > before
	if int(got.visitors) > 0:
		game.record(&"island_visitors", int(got.visitors))
		game.notify()
	return BackendResult.accept("", got)


func _island_stock(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("shop", ""))
	var item := String(r.payload.get("item", ""))
	var n: int = int(r.payload.get("n", 1))
	var d: IslandShopData = shop(id)
	if d == null or n <= 0:
		return BackendResult.refuse("", &"bad_request")
	if not shop_open(game, id):
		return BackendResult.refuse("", &"locked")
	if not sells(game, d, item):
		return BackendResult.refuse("", &"wrong_item")
	tick(game)  # (the tourists so far first)
	var room: int = 0
	var target: Array = []
	for s: Variant in shelves(game, id):  # (its own shelf first, else an empty one)
		if String((s as Array)[0]) == item and int((s as Array)[1]) < SLOT_SIZE:
			target = s
			break
	if target.is_empty():
		for s: Variant in shelves(game, id):
			if int((s as Array)[1]) <= 0:
				target = s
				break
	if target.is_empty():
		return BackendResult.refuse("", &"full")
	room = SLOT_SIZE - int(target[1])
	n = mini(n, mini(room, game.count(StringName(item))))
	if n <= 0:
		return BackendResult.refuse("", &"not_enough_materials")
	game.add_item(StringName(item), -n)
	target[0] = item
	target[1] = int(target[1]) + n
	game.record(&"island_stock", n)
	game.notify()
	return BackendResult.accept("", {"shop": id, "item": item, "n": n})


func _island_unstock(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("shop", ""))
	var k: int = int(r.payload.get("slot", -1))
	if shop(id) == null or k < 0 or k >= shelves(game, id).size():
		return BackendResult.refuse("", &"bad_request")
	tick(game)
	var s: Array = shelves(game, id)[k]
	if int(s[1]) <= 0:
		return BackendResult.refuse("", &"bad_request")
	game.add_item(StringName(String(s[0])), int(s[1]))
	var out: Dictionary = {"item": String(s[0]), "n": int(s[1])}
	s[0] = ""
	s[1] = 0
	game.notify()
	return BackendResult.accept("", out)


func _island_till(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("shop", ""))
	if shop(id) == null:
		return BackendResult.refuse("", &"bad_request")
	tick(game)
	var ss: Dictionary = _shop_state(game, id)
	var c: int = int(ss.till)
	if c <= 0:
		return BackendResult.refuse("", &"not_ready")
	ss["till"] = 0
	game.coins += c
	game.earn("island", c, 0)
	game.add_xp(maxi(1, c / 200))
	game.record(&"island_till", c)
	game.notify()
	return BackendResult.accept("", {"shop": id, "coins": c})


func _island_craft(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("recipe", ""))
	var d: IslandCraftData = craft(id)
	if d == null:
		return BackendResult.refuse("", &"bad_request")
	if not craft_open(game, id):
		return BackendResult.refuse("", &"locked")
	var q: Array = queue(game)
	if q.size() >= QUEUE:
		return BackendResult.refuse("", &"queue_full")
	if not Materials.has_all(game, d.inputs):
		return BackendResult.refuse("", &"not_enough_materials")
	for item: Variant in d.inputs:
		game.add_item(StringName(String(item)), -int(d.inputs[item]))
	var start: int = game.now()
	if not q.is_empty():
		start = maxi(start, int((q[q.size() - 1] as Array)[1]))
	var ready: int = start + craft_seconds(game, d)
	q.append([id, ready])
	game.record(&"island_craft")
	game.notify()
	return BackendResult.accept("", {"recipe": id, "ready": ready})


func _island_craft_collect(_r: BackendRequest) -> BackendResult:
	var q: Array = queue(game)
	var got: Dictionary = {}
	var keep: Array = []
	for e: Variant in q:
		var a: Array = e
		if game.now() >= int(a[1]):
			var d: IslandCraftData = craft(String(a[0]))
			if d != null:
				got[String(d.id)] = int(got.get(String(d.id), 0)) + d.count
		else:
			keep.append(a)
	if got.is_empty():
		return BackendResult.refuse("", &"not_ready")
	town(game)["crafts"] = keep
	for item: String in got:
		game.add_item(StringName(item), int(got[item]))
		game.add_xp(6 * int(got[item]))
	game.record(&"island_souvenir", got.size())
	game.notify()
	return BackendResult.accept("", {"got": got})


func _island_wish(r: BackendRequest) -> BackendResult:
	var k: int = int(r.payload.get("wish", -1))
	var w: Array = wishes(game)
	if k < 0 or k >= w.size():
		return BackendResult.refuse("", &"bad_request")
	var wish: Dictionary = w[k]
	if game.now() < int(wish.get("back", 0)):
		return BackendResult.refuse("", &"not_ready")
	if game.count(StringName(String(wish.item))) < int(wish.n):
		return BackendResult.refuse("", &"not_enough_materials")
	game.add_item(StringName(String(wish.item)), -int(wish.n))
	game.coins += int(wish.coins)
	game.earn("island", int(wish.coins), 0)
	game.add_item(&"sea_glass", int(wish.glass))
	game.add_xp(12 + int(wish.n) * 3)
	var t: Dictionary = town(game)
	t["visitors"] = int(t.get("visitors", 0)) + 2  # (a wish granted: the word goes round)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([game.now(), k, int(t.visitors)])
	w[k] = _new_wish(game, rng, game.now() + (5 if game.quick() else WISH_WAIT))
	game.record(&"island_wish")
	game.notify()
	return BackendResult.accept("", {"coins": int(wish.coins), "glass": int(wish.glass), "item": String(wish.item), "n": int(wish.n)})


func _island_helper(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	var j := String(r.payload.get("job", ""))
	if not helpers(game).has(who):
		return BackendResult.refuse("", &"bad_request")
	if j.begins_with("shop:"):
		var sd: IslandShopData = shop(j.trim_prefix("shop:"))
		if sd == null or sd.workshop or not shop_open(game, String(sd.id)):
			return BackendResult.refuse("", &"bad_request")
	elif not HELPER_JOBS.has(j):
		return BackendResult.refuse("", &"bad_request")
	var other: String = helper_at(game, j) if not j.is_empty() and j != "gather" else ""
	if not other.is_empty() and other != who:
		(town(game).helpers as Dictionary).erase(other)  # (one to a shop or the workshop: the other goes idle)
	if j.is_empty():
		(town(game).helpers as Dictionary).erase(who)
	else:
		(town(game).helpers as Dictionary)[who] = j
	if j == "gather":
		(town(game).gathered as Dictionary)[who] = game.now()
	game.notify()
	return BackendResult.accept("", {"who": who, "job": j, "replaced": other})


func _island_gathered(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	if gather_left(game, who) != 0:
		return BackendResult.refuse("", &"not_ready")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([who, game.now()])
	var got: Dictionary = {}
	for k: int in 4:
		var it_id: String = GATHER_FINDS[rng.randi_range(0, GATHER_FINDS.size() - 1)]
		if item(game, it_id) != null:
			got[it_id] = int(got.get(it_id, 0)) + rng.randi_range(1, 2)
	for item: String in got:
		game.add_item(StringName(item), int(got[item]))
	(town(game).gathered as Dictionary)[who] = game.now()
	game.add_xp(5)
	game.record(&"island_gathered")
	game.notify()
	return BackendResult.accept("", {"who": who, "got": got})


func _island_grand_festival(_r: BackendRequest) -> BackendResult:
	if festival_done(game):
		return BackendResult.refuse("", &"already")
	if not festival_ready(game):
		return BackendResult.refuse("", &"not_ready")
	town(game)["grand"] = game.now()
	game.coins += FESTIVAL_COINS
	game.fox += FESTIVAL_KOKORO
	game.earn("story", FESTIVAL_COINS, FESTIVAL_KOKORO)
	game.add_xp(FESTIVAL_XP)
	game.record(&"island_festival")
	game.notify()
	return BackendResult.accept("", {"coins": FESTIVAL_COINS, "kokoro": FESTIVAL_KOKORO})
