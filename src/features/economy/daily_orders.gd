class_name DailyOrders
extends RefCounted
## D671 (the owner: "after all the chapters, the orders of the day, for 24 minutes: sell 5 ramen at the restaurant, sell
## 1000 vegetables today, export things…; challenges for the 24 minutes, with what the player's level can do: the
## ships' exports and imports, farming, the woods and the mountain…; the end game, so make it good: finishing the list in
## the 24 minutes gives a reward pack (kokorozuke, decorations, materials), sometimes better, at random").
## Once the story is over, each game day (24 real minutes, MarketRules.game_day) has its list: six challenges drawn from
## what the player already does (what they have sold, made, grown, caught, gathered, shipped…), each counted from the
## moment the list was made (GameState.lifetime). All done within that day: its pack, opened on claiming (a normal pack,
## sometimes a fine one, rarely a grand one). Rules only (registered with the backend); GamePlay shows it.

const TASKS_A_DAY: int = 6
const PACKS: Array = [["normal", 70.0], ["fine", 25.0], ["grand", 5.0]]
const PACK_NAMES: Dictionary = {"normal": "Reward pack", "fine": "Fine reward pack", "grand": "Grand reward pack"}

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"daily_new", &"daily_check", &"daily_claim", &"daily_task_claim", &"daily_task_claim_all", &"daily_fix", &"daily_again",
			&"chapter_pack", &"open_treasure"]:
		backend.register(action, Callable(self, "_" + String(action)))


static func today(state: GameState) -> int:
	return MarketRules.game_day(state.now())


static func progress(state: GameState, task: Dictionary) -> int:
	if task.has("measure"):  # (D673: the town as it stands, counted from where it was)
		return mini(int(task.target), maxi(0, measure(state, String(task.measure), String(task.item)) - int(task.from)))
	return mini(int(task.target), maxi(0, int(state.lifetime.get(String(task.key), 0)) - int(task.from)))


## D673 (the owner: "the end-game challenges also add what the player hasn't done: missing stalls, pens, factories…;
## build what is missing, upgrade all to the top level, hire staff for them, a full farm, full plots, every factory,
## pen, stall, restaurant and store, all upgraded; every wild animal; decorate the farm, the farmhouse and the market,
## cozy; the whole fishing collection"): how far the town has got, for the growth challenges.
static func measure(state: GameState, what: String, arg: String) -> int:
	match what:
		"farm_built":  # (a farm building, its kind: 1 once one stands)
			for k: Variant in state.farm_built:
				if MarketRules.base_of(String(k)) == arg:
					return 1
			return 0
		"town_built":
			return mini(1, state.built_now(arg))
		"town_level":  # (the best of that kind of place)
			return state.top_level_of(StringName(arg), &"")
		"staffed":  # (that place has a seller)
			return 1 if not state.sellers_at(arg, true).is_empty() else 0
		"job":  # (D903: helpers on that job)
			return state.staff_on_job(arg)
		"plots":
			return state.field_bought.size() + state.paddy_bought.size() + state.extra_plots.size()
		"fish_kinds":
			return Books.found(state, "fish")
		"animal_kinds":
			return Books.found(state, "animals")
		"atmosphere":
			return state.atmosphere
		"pen_size":  # (D950: how many times that pen was made bigger)
			return int(state.pen_size.get(arg, 0))
		"pen_animals":  # (D950: the animals in that pen)
			return MarketRules.pen(state, arg).size() if state.farm_built.has(arg) else 0
	return 0


static func all_done(state: GameState) -> bool:
	var tasks: Array = state.day_orders.get("tasks", [])
	if tasks.is_empty():
		return false
	for t: Variant in tasks:
		if progress(state, t) < int((t as Dictionary).target):
			return false
	return true


## Seconds left in the list's day.
static func seconds_left(state: GameState) -> int:
	if state.day_orders.has("ends"):  # (D928: a list's own 24 minutes, from when it began)
		return int(state.day_orders.ends) - state.now()
	return MarketRules.day_start(int(state.day_orders.get("day", today(state))) + 1) - state.now()


## D928 (the owner: "the day's end won't affect the challenges' time since a new list can be started: each counts 24
## minutes from its start to its end"): a list runs LIST_SECONDS from when it was made, whatever the clock or the day.
const LIST_SECONDS: int = 1440


static func running(state: GameState) -> bool:
	if state.day_orders.is_empty():
		return false
	if state.day_orders.has("ends"):
		return state.now() < int(state.day_orders.ends)
	return int(state.day_orders.get("day", -1)) == today(state)  # (a list from before: its game day)


# --- a new list ------------------------------------------------------------------------------------------------------

func _daily_new(_r: BackendRequest) -> BackendResult:
	if not MarketRules.challenges_open(game):  # (D870: from the twelfth chapter's end, beside the chapters)
		return BackendResult.refuse("", &"locked")
	var day: int = today(game)
	if running(game):  # (D928: the list still has its time)
		return BackendResult.refuse("", &"already")
	if bool(game.day_orders.get("done", false)) and not bool(game.day_orders.get("claimed", false)):
		return BackendResult.refuse("", &"claim_first")  # (a pack earned is never lost to the next day)
	var given: Array = _give_unclaimed()  # (D1237: a task's reward earned is never lost either)
	_log_day()
	_make_list(day, "")
	return BackendResult.accept("", {"tasks": game.day_orders.tasks, "given": given})


## D1237 (the owner: "a task's reward not collected stays, to collect"): a reward of today's tasks done and not claimed
## yet: given when the list is replaced (the next list, the day's turn), never lost. The rewards given: [reward].
func _give_unclaimed() -> Array:
	var out: Array = []
	var tasks: Array = game.day_orders.get("tasks", [])
	for i: int in tasks.size():
		var t: Dictionary = tasks[i]
		if t.has("reward") and not bool(t.get("claimed", false)) and progress(game, t) >= int(t.get("target", 1)):
			var r: BackendResult = _daily_task_claim(BackendRequest.new(&"daily_task_claim", {"index": i}))
			if r.accepted:
				out.append(r.data.reward)
	return out


## Polish-05 §13, D1301: Claim all for the challenges: every task done and not claimed, in one request (its rewards).
func _daily_task_claim_all(_r: BackendRequest) -> BackendResult:
	var got: Array = _give_unclaimed()
	if got.is_empty():
		return BackendResult.refuse("", &"not_ready")
	return BackendResult.accept("", {"rewards": got})


## D890 (the owner: "an option to start a new challenge list, paying coins and materials, and a little night coins"):
## today's list done and its pack claimed, another list at once for the same day (it ends with the day), for coins (by
## the Town level), planks, nails and rope, and a few of the night's coins (fox); each more that day costs more.
const AGAIN_COINS_A_LEVEL: int = 120
const AGAIN_ITEMS: Dictionary = {"plank": 4, "nail": 4, "rope": 2}
const AGAIN_KOKORO: int = 2


static func again_price(state: GameState) -> Dictionary:
	var n: int = int(state.day_orders.get("again", 0)) + 1
	var items: Dictionary = {}
	for k: Variant in AGAIN_ITEMS:
		items[k] = int(AGAIN_ITEMS[k]) * n
	return {"coins": maxi(500, AGAIN_COINS_A_LEVEL * state.level) * n, "kokoro": AGAIN_KOKORO * n, "items": items}


func _daily_again(_r: BackendRequest) -> BackendResult:
	var d: Dictionary = game.day_orders
	if not bool(d.get("claimed", false)):  # (D928: today's done and claimed, whenever)
		return BackendResult.refuse("", &"not_ready")
	var price: Dictionary = again_price(game)
	if game.coins < int(price.coins):
		return BackendResult.refuse("", &"not_enough_coins")
	if game.fox < int(price.kokoro):  # (the night's coins: the spirits' kitsunebi)
		return BackendResult.refuse("", &"not_enough_fox")
	for k: Variant in price.items:
		if game.count(StringName(String(k))) < int(price.items[k]):
			return BackendResult.refuse("", &"not_enough_materials")
	game.coins -= int(price.coins)
	game.fox -= int(price.kokoro)
	game.spend("challenges", int(price.coins), int(price.kokoro))
	for k2: Variant in price.items:
		game.add_item(StringName(String(k2)), -int(price.items[k2]))
	var again: int = int(d.get("again", 0)) + 1
	var given: Array = _give_unclaimed()  # (D1237)
	_log_day()
	_make_list(today(game), "again%d" % again)
	game.day_orders["again"] = again
	return BackendResult.accept("", {"tasks": game.day_orders.tasks, "again": again, "given": given})


## D946: the challenges about decorating (one a list at most).
const DECOR_KINDS: Array[String] = ["decorate", "furnish", "atmosphere"]


func _make_list(day: int, salt: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("daily" + str(day) + str(game.next_uid) + salt)
	var pool: Array = _candidates(rng)
	var tasks: Array = []
	var kinds: Dictionary = {}
	pool.shuffle()
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("first", 0)) > int(b.get("first", 0)))
	for c: Variant in pool:
		var t: Dictionary = c
		var k: String = String(t.kind)
		if int(kinds.get(k, 0)) >= (2 if k in ["sell_item", "make_item"] else 1):
			continue
		if k in DECOR_KINDS and int(kinds.get("_decor", 0)) >= 1:
			continue  # (D946: one decorating challenge a list at most: placing decorations, furniture or the atmosphere)
		if k in DECOR_KINDS:
			kinds["_decor"] = 1
		if t.has("measure") and int(kinds.get("_growth", 0)) >= 2:
			continue  # (D673: two of what the town lacks a day, the rest its everyday trade)
		if t.has("measure"):
			kinds["_growth"] = int(kinds.get("_growth", 0)) + 1
		kinds[k] = int(kinds.get(k, 0)) + 1
		t["from"] = measure(game, String(t.measure), String(t.item)) if t.has("measure") else int(game.lifetime.get(String(t.key), 0))
		t["reward"] = _task_reward(rng)  # (D683: each challenge its own reward, anything)
		t.erase("first")
		tasks.append(t)
		if tasks.size() >= TASKS_A_DAY:
			break
	game.day_orders = {"day": day, "tasks": tasks, "done": false, "claimed": false, "start": game.now(), "ends": game.now() + LIST_SECONDS}
	game.notify()


## Every challenge the player can do now, each a target sized to their level: [{kind, key, item, target}].
## D744 (the owner: "it's a seasonal good that doesn't fit the season"): a crop whose season it isn't, with not enough
## stored for the task, is never asked for (sold or grown); nor what a crop out of season is made from.
## D937 (the owner: "tasks should not ask for goods out of season: fix it in every task and order"): only what can be
## grown or made this season (its ingredients too: OrderRules.in_season), stored or not. (The season was compared as
## "Spring" against the items' "spring": never equal, so a good passed only when enough was stored.)
func _in_season(id: String, _need: int = 0) -> bool:
	var it: ItemData = game.items.get(StringName(id)) as ItemData
	if it == null:
		return false
	return String(it.season) == "all" or OrderRules.in_season(game, it)


## D758 (the owner: "why does the number keep going up? It should depend on the level, the shops, the staff and the
## citizens the player has"; 2029 asked, 364 sold the day before): about a day's sales for what the town has: each
## selling shop (4 + level / 2), each seller there 3 more, each citizen 1 (a family: only its shops and their sellers);
## the owner's town (26 shops, ~50 sellers, 24 citizens, level 13) about 430, a little over a good day (364).
## D1133: the challenges ask about half of that (the owner: "too much to sell").
const SELL_SHARE: float = 0.5
static func sell_target(state: GameState, family: String = "") -> int:
	var lv: int = maxi(state.level, 1)
	var shops: int = 0
	var sellers: int = 0
	for slot: Variant in state.lots:
		var t: TownBuildingData = state.lot_type(StringName(String(slot)))
		if t == null or t.kind != TownBuildingData.Kind.SHOP:
			continue
		if not family.is_empty() and String(t.sells) != family:
			continue
		shops += 1
		sellers += state.sellers_at(String(slot), true).size()
	var people: int = mini(state.housing(), GameState.MAX_CITIZENS) if family.is_empty() else 0
	return maxi(20 if family.is_empty() else 10, shops * (4 + lv / 2) + sellers * 3 + people)


func _candidates(rng: RandomNumberGenerator) -> Array:
	var lv: int = maxi(game.level, 1)
	var out: Array = []
	var life: Dictionary = game.lifetime
	var add := func(kind: String, key: String, item: String, target: int, first: int = 0) -> void:
		out.append({"kind": kind, "key": key, "item": item, "target": maxi(1, target), "first": first})
	# selling: what they have sold before (an item, a whole kind), and in all
	var sold: Array = []
	for k: Variant in life:
		if String(k).begins_with("sold_item_") and int(life[k]) > 0:
			sold.append(String(k).trim_prefix("sold_item_"))
	sold.shuffle()
	var picked: int = 0
	for id: String in sold:
		var it: ItemData = game.items.get(StringName(id)) as ItemData
		if it == null or picked >= 3:
			continue
		# (D1133, the owner: "reduce the amount to sell in the challenges, it is too much": about a third as many)
		var n: int = clampi(int(round(220.0 / maxf(it.price, 5.0))), 3, 10) + rng.randi_range(0, 2)
		if not _in_season(id, n) or String(it.store) == "imported":
			continue  # (D744: out of season and not enough stored; D752, the owner: "not imported goods: rare and hard")
		add.call("sell_item", "sold_item_" + id, id, n, 2)
		picked += 1
	for k: Variant in life:
		if String(k).begins_with("sold_in_") and int(life[k]) > 20 and String(k) != "sold_in_imported":  # (D752)
			# (D681: sized to how many places of that kind the town has: a street of vegetable stalls sells far more)
			var fam: String = String(k).trim_prefix("sold_in_")
			add.call("sell_family", String(k), fam, int(sell_target(game, fam) * SELL_SHARE) + rng.randi_range(0, 5))
	add.call("sell_any", "sell", "", int(sell_target(game) * SELL_SHARE) + rng.randi_range(0, 10), 1)  # (D758: what the town can sell in a day)
	add.call("earn", "sales_coins", "", (1200 + lv * 260) / 100 * 100)
	# making, growing
	var made: Array = []
	var grown: Array = []
	for k: Variant in life:
		var key: String = String(k)
		if key.begins_with("make_") and int(life[k]) > 0 and game.items.has(StringName(key.trim_prefix("make_"))):
			made.append(key.trim_prefix("make_"))
		elif key.begins_with("grow_") and int(life[k]) > 0 and game.items.has(StringName(key.trim_prefix("grow_"))):
			grown.append(key.trim_prefix("grow_"))
	made.shuffle()
	grown.shuffle()
	for id: String in made.filter(func(g: String) -> bool: return _in_season(g)).slice(0, 2):  # (D937: made from what grows now)
		add.call("make_item", "make_" + id, id, rng.randi_range(3, 6) + lv / 4)
	for id: String in grown.filter(func(g: String) -> bool: return _in_season(g)).slice(0, 1):  # (D744: only what grows now)
		add.call("grow_item", "grow_" + id, id, rng.randi_range(12, 24) + lv)
	# the waters, the woods, the ships, the customers
	if not game.waters_open.is_empty():
		add.call("catch", "fish", "", rng.randi_range(5, 10) + lv / 3)
		if lv >= 8:
			add.call("catch_rare", "catch_rare", "", 1)
	if int(life.get("gather", 0)) > 0:
		add.call("gather", "gather", "", rng.randi_range(10, 20) + lv / 2)
	if int(life.get("crate", 0)) > 0 and Ships.open(game):
		add.call("export", "crate", "", rng.randi_range(3, 7))
	if int(life.get("boat_buy", 0)) > 0 and Ships.open(game):  # (D1375: bought from the fishing boats)
		add.call("import", "boat_buy", "", rng.randi_range(2, 5))
	if int(life.get("order", 0)) > 0:
		add.call("orders", "order", "", rng.randi_range(3, 6))
	if int(life.get("sell_night", 0)) > 0:
		add.call("sell_night", "sell_night", "", 10 + lv * 2 + rng.randi_range(0, 8))
	if int(life.get("request", 0)) > 0:
		add.call("requests", "request", "", rng.randi_range(2, 4))
	if int(life.get("feed", 0)) > 0:
		add.call("feed", "feed", "", rng.randi_range(8, 16))
	if int(life.get("care", 0)) > 0:
		add.call("care", "care", "", rng.randi_range(6, 14))
	_growth(out, rng)
	return out


## D673: what the town still lacks, as challenges (one or two of them a day: "first" puts them on the list).
func _growth(out: Array, rng: RandomNumberGenerator) -> void:
	var lv: int = maxi(game.level, 1)
	var grow := func(kind: String, what: String, arg: String, target: int) -> void:
		out.append({"kind": kind, "key": "", "measure": what, "item": arg, "target": target, "first": 3 if rng.randf() < 0.55 else 0})
	for d: FarmBuildingData in MarketRules.farm_buildings():  # (a farm building of a kind not built yet)
		if d.unlock_level <= lv and measure(game, "farm_built", String(d.id)) == 0:
			grow.call("build_farm", "farm_built", String(d.id), 1)
	var buildable: Dictionary = {}  # (D748, the owner: "there is nothing called a goods stall": only kinds a shop piece builds)
	for d: BuildPieceData in MarketGrid.all_pieces():
		if d.town != &"" and not d.fixed:
			buildable[String(d.town)] = true
	for t: TownBuildingData in game.town_types.values():  # (a kind of shop, restaurant or attraction not built yet)
		if t.kind != TownBuildingData.Kind.HOME and t.unlock_level <= lv and game.built_now(String(t.id)) == 0 and buildable.has(String(t.id)):
			grow.call("build_town", "town_built", String(t.id), 1)
	for t: TownBuildingData in game.town_types.values():  # (one standing, below its top level: one level more)
		var at: int = game.top_level_of(t.id, &"")
		if t.kind == TownBuildingData.Kind.SHOP and at > 0 and at < t.levels.size():
			grow.call("upgrade_town", "town_level", String(t.id), 1)
	for slot: Variant in game.lots:  # (a place with no seller)
		var lt: TownBuildingData = game.lot_type(StringName(String(slot)))
		if lt != null and lt.kind == TownBuildingData.Kind.SHOP and game.sellers_at(String(slot), true).is_empty():
			grow.call("hire_seller", "staffed", String(slot), 1)
	if lv >= 5:  # (D903: a farm job with work to do and nobody on it: a helper there)
		var has_work: Dictionary = {"fields": true, "orchard": not game.orchard.is_empty(),
			"animals": game.farm_built.keys().any(func(k: Variant) -> bool: return MarketRules.ANIMALS.has(MarketRules.base_of(String(k)))),
			"factories": true, "orders": not game.orders.is_empty()}
		for job: String in has_work:
			if bool(has_work[job]) and game.staff_on_job(job) == 0:
				grow.call("hire_job", "job", job, 1)
	grow.call("plots", "plots", "", 2)
	# D950 (the owner: "the challenges can ask to expand an animal pen or buy more animals, only when possible"): one pen
	# whose next size the town's level allows; one with room for more animals (as many as it has room for, 1-3)
	var pens: Array = game.farm_built.keys().filter(func(k: Variant) -> bool: return MarketRules.ANIMALS.has(String(k)))
	pens.shuffle()
	for pk: Variant in pens:
		var nxt: Dictionary = MarketRules.next_pen_step(game, String(pk))
		if not nxt.is_empty() and lv >= int(nxt.level):
			grow.call("expand_pen", "pen_size", String(pk), 1)  # (counted from where it is: one step bigger)
			break
	for pk2: Variant in pens:
		var room: int = MarketRules.pen_capacity(game, String(pk2)) - MarketRules.pen(game, String(pk2)).size()
		if room > 0:
			grow.call("buy_animals", "pen_animals", String(pk2), mini(room, rng.randi_range(1, 3)))  # (that many more)
			break
	if not game.waters_open.is_empty():
		grow.call("new_fish", "fish_kinds", "", 1)
	grow.call("new_animal", "animal_kinds", "", 1)
	grow.call("atmosphere", "atmosphere", "", 5 + lv / 2)
	# (D946, the owner: "fewer decoration tasks in the challenges"): now and then, a few, never put first
	if rng.randf() < 0.35:
		out.append({"kind": "decorate", "key": "place_decor", "item": "", "target": rng.randi_range(1, 3)})
	if (int(game.lifetime.get("furniture", 0)) > 0 or lv >= 6) and rng.randf() < 0.35:
		out.append({"kind": "furnish", "key": "furniture", "item": "", "target": rng.randi_range(1, 2)})


# --- D683 (the owner: "a reward for each too, not just coins: it can be anything") ----------------------------------

## D688: the list that ends goes into the challenges' book: how many were done, the pack it gave.
func _log_day() -> void:
	var d: Dictionary = game.day_orders
	if d.is_empty() or d.get("logged", false):
		return
	var tasks: Array = d.get("tasks", [])
	var done: int = tasks.filter(func(t: Dictionary) -> bool: return progress(game, t) >= int(t.target)).size()
	game.day_log.push_front({"day": int(d.get("day", 0)), "done": done, "of": tasks.size(), "pack": String(d.get("pack", ""))})
	if game.day_log.size() > 30:
		game.day_log.resize(30)
	d["logged"] = true


## A challenge's own reward: kokorozuke, materials, seeds, a farm item (fertilizer, a fish trap), a land deed (rare) or a
## decoration; {kind, id, n}.
func _task_reward(rng: RandomNumberGenerator) -> Dictionary:
	var lv: int = maxi(game.level, 1)
	var roll: float = rng.randf()
	if roll < 0.2:
		return {"kind": "kokoro", "id": "kokorozuke", "n": rng.randi_range(5, 12)}
	if roll < 0.45:
		var mats: Array = game.items.values().filter(func(i: ItemData) -> bool: return i.kind == ItemData.Kind.MATERIAL and i.unlock_level <= lv and i.id != &"land_deed")
		if not mats.is_empty():
			var m: ItemData = mats[rng.randi() % mats.size()]
			return {"kind": "item", "id": String(m.id), "n": rng.randi_range(3, 8)}
	if roll < 0.65:
		var crops: Array = game.items.values().filter(func(i: ItemData) -> bool: return i.kind == ItemData.Kind.CROP and i.unlock_level <= lv and not i.rare)
		if not crops.is_empty():
			var c: ItemData = crops[rng.randi() % crops.size()]
			return {"kind": "seeds", "id": String(c.id), "n": rng.randi_range(5, 10)}
	if roll < 0.8:
		var fi: Array = ["fertilizer", "fish_trap"].filter(func(id: String) -> bool: return game.farm_item_types.has(StringName(id)))
		if not fi.is_empty():
			return {"kind": "farm_item", "id": String(fi[rng.randi() % fi.size()]), "n": rng.randi_range(1, 3)}
	if roll < 0.82:  # (D712: rarer: the town hall issues deeds)
		return {"kind": "item", "id": "land_deed", "n": 1}
	var catalog := load("res://data/catalog/catalog.tres") as DecorCatalog
	if catalog != null:
		var cheap: Array = catalog.entries.filter(func(e: Dictionary) -> bool:
			return String(e.kind) == "decor" and int(e.get("unlock", 1)) <= lv and int(e.cost) <= 90)
		if not cheap.is_empty():
			return {"kind": "decor", "id": String((cheap[rng.randi() % cheap.size()] as Dictionary).model), "n": 1}
	return {"kind": "kokoro", "id": "kokorozuke", "n": 8}


## D1352 (the owner: "doing a challenge should give a lot of experience, shown on the challenge"): each challenge's
## experience when its reward is claimed: a share of what the player's level needs (6%), in fives, at least 20.
const TASK_XP_SHARE: float = 0.06


static func task_xp(state: GameState) -> int:
	return maxi(20, int(round(state.xp_for(state.level) * TASK_XP_SHARE / 5.0)) * 5)


func _daily_task_claim(r: BackendRequest) -> BackendResult:
	var i: int = int(r.payload.get("index", -1))
	var tasks: Array = game.day_orders.get("tasks", [])
	if i < 0 or i >= tasks.size():
		return BackendResult.refuse("", &"bad_request")
	var t: Dictionary = tasks[i]
	if bool(t.get("claimed", false)) or progress(game, t) < int(t.target) or not t.has("reward"):
		return BackendResult.refuse("", &"not_ready")
	var rw: Dictionary = t.reward
	var n: int = int(rw.n)
	match String(rw.kind):
		"kokoro":
			game.fox += n
		"item":
			game.add_item(StringName(String(rw.id)), n)
		"seeds":
			game.seeds[String(rw.id)] = int(game.seeds.get(String(rw.id), 0)) + n
		"farm_item":
			game.farm_items[String(rw.id)] = int(game.farm_items.get(String(rw.id), 0)) + n
		"decor":
			game.decor_owned[String(rw.id)] = int(game.decor_owned.get(String(rw.id), 0)) + n
	t["claimed"] = true
	var xp: int = task_xp(game)
	game.add_xp(xp)  # (D1352)
	game.notify()
	return BackendResult.accept("", {"reward": rw, "xp": xp})


# --- finished in time, and the pack --------------------------------------------------------------------------------------

## Done within its day: marked so (the pack can be opened even after the day turns).
## D749 (the owner: "even with the shop built, I can't finish this task"): a Build challenge made before D748 for a kind
## no shop piece builds (the old "goods stall") is swapped for a kind that can be built and isn't yet (its reward kept).
func _daily_fix(_r: BackendRequest) -> BackendResult:
	var buildable: Dictionary = {}
	for d: BuildPieceData in MarketGrid.all_pieces():
		if d.town != &"" and not d.fixed:
			buildable[String(d.town)] = true
	var tasks: Array = game.day_orders.get("tasks", [])
	var fixed: int = 0
	for t: Variant in tasks:  # (D758: a day's sales target asked of an old day, brought down to what the town can sell)
		var sd: Dictionary = t
		var fam_now: String = String(sd.get("item", "")) if String(sd.get("kind", "")) == "sell_family" else ""
		if String(sd.get("kind", "")) in ["sell_any", "sell_family"]:
			var fair: int = int(sell_target(game, fam_now) * SELL_SHARE) + (10 if fam_now.is_empty() else 5)  # (D1133)
			if int(sd.get("target", 0)) > fair:
				sd["target"] = fair
				fixed += 1
		elif String(sd.get("kind", "")) == "sell_item" and not bool(sd.get("claimed", false)):  # (D1133: a list made before)
			var it_s: ItemData = game.items.get(StringName(String(sd.get("item", "")))) as ItemData
			var most: int = (clampi(int(round(220.0 / maxf(it_s.price, 5.0))), 3, 10) + 2) if it_s != null else 12
			if int(sd.get("target", 0)) > most:
				sd["target"] = most
				fixed += 1
		elif String(sd.get("kind", "")) == "sell_night" and int(sd.get("target", 0)) > 18 + game.level * 2:
			sd["target"] = 18 + game.level * 2
			fixed += 1
	for t: Variant in tasks:  # (D752: a Sell challenge for an imported good: another good the player has sold, in season)
		var st: Dictionary = t
		var sit: ItemData = game.items.get(StringName(String(st.get("item", "")))) as ItemData
		if String(st.get("kind", "")) != "sell_item" or sit == null or String(sit.store) != "imported":
			continue
		var other: String = ""
		for k: Variant in game.lifetime:
			var cand: String = String(k).trim_prefix("sold_item_")
			var cit: ItemData = game.items.get(StringName(cand)) as ItemData
			if String(k).begins_with("sold_item_") and cit != null and String(cit.store) != "imported" and _in_season(cand) \
					and not tasks.any(func(o: Variant) -> bool: return String((o as Dictionary).get("item", "")) == cand):
				other = cand
				break
		if other.is_empty():
			st["target"] = 0
		else:
			st["item"] = other
			st["key"] = "sold_item_" + other
			st["from"] = int(game.lifetime.get("sold_item_" + other, 0))
		fixed += 1
	# D937: a list made before (a Sell, Make or Grow challenge for a good out of season, not yet done): another good of
	# that kind the player has sold, made or grown before, in season; none: the challenge is dropped (target 0)
	var prefixes: Dictionary = {"sell_item": "sold_item_", "make_item": "make_", "grow_item": "grow_"}
	for t: Variant in tasks:
		var so: Dictionary = t
		var pre: String = String(prefixes.get(String(so.get("kind", "")), ""))
		if pre.is_empty() or _in_season(String(so.get("item", ""))) or bool(so.get("claimed", false)) or progress(game, so) >= int(so.get("target", 0)):
			continue
		var swap: String = ""
		for k: Variant in game.lifetime:
			var cand: String = String(k).trim_prefix(pre)
			var cit: ItemData = game.items.get(StringName(cand)) as ItemData
			if String(k).begins_with(pre) and int(game.lifetime[k]) > 0 and cit != null and String(cit.store) != "imported" \
					and _in_season(cand) and not tasks.any(func(o: Variant) -> bool: return String((o as Dictionary).get("item", "")) == cand):
				swap = cand
				break
		if swap.is_empty():
			so["target"] = 0
		else:
			so["item"] = swap
			so["key"] = pre + swap
			so["from"] = int(game.lifetime.get(pre + swap, 0))
		fixed += 1
	for t: Variant in tasks:
		var task: Dictionary = t
		if String(task.get("kind", "")) != "build_town" or buildable.has(String(task.get("item", ""))):
			continue
		var pick: String = ""
		for tt: TownBuildingData in game.town_types.values():
			if buildable.has(String(tt.id)) and tt.unlock_level <= game.level and game.built_now(String(tt.id)) == 0 \
					and tt.kind != TownBuildingData.Kind.HOME and not tasks.any(func(o: Variant) -> bool: return String((o as Dictionary).get("item", "")) == String(tt.id)):
				pick = String(tt.id)
				break
		if pick.is_empty():  # (every kind built already: the task counts as done)
			task["target"] = 0
		else:
			task["item"] = pick
			task["from"] = measure(game, String(task.get("measure", "town_built")), pick)
		fixed += 1
	if fixed == 0:
		return BackendResult.refuse("", &"bad_request")
	game.notify()
	return BackendResult.accept("", {"fixed": fixed})


func _daily_check(_r: BackendRequest) -> BackendResult:
	if game.day_orders.is_empty() or bool(game.day_orders.get("done", false)):
		return BackendResult.refuse("", &"bad_request")
	if not running(game) or not all_done(game):  # (D928: within the list's own time)
		return BackendResult.refuse("", &"not_ready")
	game.day_orders["done"] = true
	game.notify()
	return BackendResult.accept("", {})


func _daily_claim(r: BackendRequest) -> BackendResult:
	if not bool(game.day_orders.get("done", false)) or bool(game.day_orders.get("claimed", false)):
		return BackendResult.refuse("", &"not_ready")
	var data: Dictionary = _grant_pack("pack" + str(game.day_orders.get("day", 0)), String(r.payload.get("pick", "")))
	game.day_orders["claimed"] = true
	game.day_orders["pack"] = String(data.pack)
	game.record(&"daily_pack")
	game.notify()
	return BackendResult.accept("", data)


## D997 (the owner: "finishing a chapter gives a pack reward too, the same as the challenges'"): a finished chapter's
## pack, claimed once (when a card is picked). payload: {chapter}
func _chapter_pack(r: BackendRequest) -> BackendResult:
	var ch: String = str(int(r.payload.get("chapter", 0)))
	if String(game.chapter_packs.get(ch, "")) != "waiting":
		return BackendResult.refuse("", &"not_ready")
	var data: Dictionary = _grant_pack("chapter_pack" + ch, String(r.payload.get("pick", "")))
	game.chapter_packs[ch] = "claimed"
	game.notify()
	return BackendResult.accept("", data)


## D1227 (the owner, of the sunken treasure chest caught at the sea: "what is this, can we open it?"): open_treasure {}:
## one chest from the storehouse opened: a reward pack (a fine one, one in four a grand one) and lake pearls, worth more
## than the chest sells for. {pack, coins, kokoro, items, decor, skill}.
const TREASURE: String = "treasure_box"
const TREASURE_GRAND: float = 0.25


func _open_treasure(_r: BackendRequest) -> BackendResult:
	if game.count(StringName(TREASURE)) <= 0:
		return BackendResult.refuse("", &"missing_ingredients")
	game.add_item(StringName(TREASURE), -1)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("treasure" + str(game.next_uid) + str(game.now()))
	var data: Dictionary = _grant_pack("treasure", "grand" if rng.randf() < TREASURE_GRAND else "fine")
	var pearls: int = rng.randi_range(2, 4)
	game.add_item(&"pearl", pearls)
	(data.items as Dictionary)["pearl"] = int((data.items as Dictionary).get("pearl", 0)) + pearls
	game.record(&"treasure_opened")
	game.notify()
	return BackendResult.accept("", data)


## A pack drawn at its odds (PACKS) and given: coins, kokorozuke, materials, decorations, a land deed in a grand one.
## D1085 (the owner: "the cards must be real: the one chosen after the shuffle opens as the right one"): `pick`, the
## card the player chose (normal, fine, grand), is the pack given; none (an older caller): drawn at the odds.
func _grant_pack(seed_key: String, pick: String = "") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_key + str(game.next_uid))
	game.next_uid += 1
	var roll: float = rng.randf() * 100.0
	var kind: String = "normal"
	for p: Array in PACKS:
		if roll < float(p[1]):
			kind = String(p[0])
			break
		roll -= float(p[1])
	if pick in ["normal", "fine", "grand"]:
		kind = pick
	var k: int = {"normal": 1, "fine": 2, "grand": 3}[kind]
	var lv: int = maxi(game.level, 1)
	var coins: int = (500 + lv * 40) * k
	var kokoro: int = [0, 15, 40, 90][k]
	game.coins += coins
	game.fox += kokoro
	game.earn("daily", coins, kokoro)
	var items: Dictionary = {}
	var mats: Array = []
	for it: ItemData in game.items.values():
		if it.kind == ItemData.Kind.MATERIAL and it.unlock_level <= lv:
			mats.append(String(it.id))
	mats.shuffle()
	for id: String in mats.slice(0, 2 + k):
		items[id] = rng.randi_range(3, 5) * k
	# D1233 (the owner: "the player can get these dishes as rewards too; in stock they load into their shop"): a dish of
	# one of the player's food stalls, two a pack's grade
	var dishes: Array[String] = []
	for lot: Variant in game.lots:
		for d: String in StallKitchen.dish_order(game, String(lot)):
			if not dishes.has(d):
				dishes.append(d)
	if not dishes.is_empty():
		dishes.sort()
		var dish: String = dishes[rng.randi() % dishes.size()]
		items[dish] = int(items.get(dish, 0)) + 2 * k
	var skill: int = 0
	if kind == "grand":
		items["land_deed"] = 1
		skill = 1  # (D1132: a grand pack, one more skill point)
		game.bonus_skill_points += 1
	for id: Variant in items:
		game.add_item(StringName(String(id)), int(items[id]))
	var decor: Array = []
	var catalog := load("res://data/catalog/catalog.tres") as DecorCatalog
	if catalog != null:
		var fine: Array = catalog.entries.filter(func(e: Dictionary) -> bool:
			return String(e.kind) == "decor" and int(e.get("unlock", 1)) <= lv and (int(e.cost) >= 80 if k >= 2 else int(e.cost) <= 80))
		fine.shuffle()
		for e: Variant in fine.slice(0, k):
			var model: String = String((e as Dictionary).model)
			game.decor_owned[model] = int(game.decor_owned.get(model, 0)) + 1
			decor.append(model)
	return {"pack": kind, "coins": coins, "kokoro": kokoro, "items": items, "decor": decor, "skill": skill}
