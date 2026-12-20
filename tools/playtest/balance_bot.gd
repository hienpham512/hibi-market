extends RefCounted
## D1260 (polish-05 §12): the balance bot, a pacing simulator on the game's real rules (debug only; never in a release:
## it lives under tools/). A new game, played through its requests by a modeled player with a style:
##   farm      — fields and workshops first, sells what it makes, few decorations
##   market    — shops first, keeps shelves full, fills every order
##   decorator — spends a lot on decorations and land (atmosphere, beauty), slower to expand production
## Modeled, not played (the scenes need a window): customers at a rate by the shops and the mood (each a real `sell`),
## the market's shops set as lots (paid at their price), gathering trips (materials at the woods' and mountain's rates),
## goals the rules can't reach without a scene (placing pieces, talking) done after a while (logged as "forced").
## Run: tools/playtest/run_bot.sh [style] [hours].

const STEP: int = 20                 # sim seconds a step
const SALES_PER_SHOP_MIN: float = 2.0  # customers a shop serves a minute at Calm (each a real `sell`; the scene draws ~3 a stall)
const SHELF: int = 24                # what the bot keeps on a shelf
const STUCK_MIN: float = 25.0        # minutes a goal may sit unmoving before the bot does it the scene's way
const TRIP_EVERY: int = 900          # a gathering trip every 15 min when materials are short
const START: int = 1_800_000_000

var style: String = "farm"
var clock: FixedUtcClock
var game: GameState
var backend: LocalBackend
var goals: Array[GoalData] = []
var t: int = 0                       # sim seconds played
var log_lines: Array[String] = []
var levels_at: Dictionary = {}       # level -> {t, coins, fox, xp_total, day}
var chapters_at: Dictionary = {}
var unlocks_at: Dictionary = {}      # name -> t
var income: Dictionary = {}          # kind -> coins (all days)
var spending: Dictionary = {}
var fox_in: int = 0
var fox_out: int = 0
var _ledger_day: Dictionary = {}
var idle_steps: int = 0
var idle_runs: Array = []            # [start t, seconds] of stretches with nothing useful to do
var _idle_from: int = -1
var forced: Array[String] = []
var _goal_seen: Dictionary = {}      # goal id -> [t last moved, progress]
var _next_trip: int = 0
var _trips: int = 0
var _shops: int = 0
var mood_samples: Array = []
var loops: Dictionary = {}           # loop name -> [count, total seconds]
var xp_total: int = 0
var _did: bool = false


## A human's time per action (seconds: find it, click, read the card); automatic ones (customers, ticks) cost none.
const ACTION_SECONDS: Dictionary = {"harvest": 2.5, "plant": 2.0, "till": 1.5, "buy_seeds": 4.0, "craft": 5.0, "collect": 2.0,
	"fill_order": 6.0, "claim_goal": 4.0, "chapter_done": 0.0, "next_chapter": 0.0, "build_farm": 8.0, "buy_land": 10.0,
	"open_water": 15.0, "fill_crate": 6.0, "buy_trader": 6.0, "deliver_import_request": 6.0, "repair_port": 15.0,
	"unlock_mothership": 8.0, "set_sail": 10.0, "island_restore": 15.0, "island_finish": 8.0, "island_collect": 4.0,
	"hire_crew": 10.0, "priority_make": 6.0, "priority_grow": 6.0, "story_talk": 8.0, "claim_daily_all": 5.0}
## How much of a minute the player spends acting (the rest: looking, reading, walking the camera round, menus).
const ATTENTION: Dictionary = {"farm": 0.55, "market": 0.5, "decorator": 0.4}
var _budget: float = 0.0             # seconds of action time left this step
var xp_by: Dictionary = {}           # action -> XP it gave
var refused: Dictionary = {}
var sell_fail: Dictionary = {}       # why a customer left: error -> count


func _xp_now() -> int:
	var n: int = game.xp
	for l: int in range(1, game.level):
		n += GameState.xp_for(l)
	return n


func _ask(a: StringName, p: Dictionary = {}) -> BackendResult:
	var cost: float = float(ACTION_SECONDS.get(String(a), 0.0))
	# (small repeated actions wait for time; a big one-off decision is taken now and its time is owed: the next steps
	# slow down)
	if cost > 0.0 and cost < 6.0 and _budget < cost:
		return BackendResult.refuse("", &"busy")
	if cost >= 6.0 and _budget < -60.0:
		return BackendResult.refuse("", &"busy")
	var before: int = _xp_now()
	var r: BackendResult = backend.submit(BackendRequest.new(a, p))
	if not r.accepted and String(a) in ["claim_goal", "build_farm", "next_chapter", "chapter_done", "fill_order", "open_water", "repair_port", "unlock_mothership", "island_restore", "upgrade"]:
		var key: String = "%s:%s" % [a, r.error]
		refused[key] = int(refused.get(key, 0)) + 1
	if r.accepted:
		_did = true
		_budget -= cost
		var gain: int = _xp_now() - before
		if gain > 0:
			xp_by[String(a)] = int(xp_by.get(String(a), 0)) + gain
	return r


func setup(play_style: String) -> void:
	style = play_style
	clock = FixedUtcClock.new()
	clock.time = START
	UtcClock.set_shared(clock)
	UtcClock.closed_seconds = 0
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.quick_start = true
	game.coins = GameState.STARTER_COINS
	game.storehouse = {"rice": 10, "daikon": 6}
	game.seeds = GameState.STARTER_SEEDS.duplicate()
	game.today = DayRecord.fresh(0)
	MarketWorld.seed_new_game(game)
	game.residents = ["c04_fumi", "c01_hana"]
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)
	for f: String in ResourceLoader.list_directory("res://data/goals"):
		var g := load("res://data/goals".path_join(f.trim_suffix(".remap"))) as GoalData if f.contains(".tres") else null
		if g != null:
			goals.append(g)
	goals.sort_custom(func(a: GoalData, b: GoalData) -> bool: return a.order < b.order)
	game.happened.connect(_on_happened)
	levels_at[1] = {"t": 0, "coins": game.coins, "fox": game.kokorozuke}
	chapters_at[game.chapter] = 0


## As GamePlay._on_happened: only the current chapter's goals count.
func _on_happened(kind: StringName, amount: int) -> void:
	var k: StringName = &"order" if kind in [&"request", &"crate"] else kind
	for g: GoalData in goals:
		if g.state or g.chapter != game.chapter or g.kind != k or game.goals_done.has(String(g.id)):
			continue
		game.goal_progress[String(g.id)] = int(game.goal_progress.get(String(g.id), 0)) + amount


func run(hours: float) -> Dictionary:
	var end: int = int(hours * 3600.0)
	while t < end:
		t += STEP
		clock.time += STEP
		_did = false
		_budget = minf(_budget + STEP * float(ATTENTION[style]), STEP * 2.0)
		_step()
		_ledger()
		var before: int = game.level
		if game.level != int(levels_at.keys().max()):
			for lv: int in range(int(levels_at.keys().max()) + 1, game.level + 1):
				levels_at[lv] = {"t": t, "coins": game.coins, "fox": game.kokorozuke, "income": income.duplicate(), "spending": spending.duplicate()}
				_log("level %d at %s (coins %d, kokoro %d, chapter %d)" % [lv, _hm(t), game.coins, game.kokorozuke, game.chapter])
		if not chapters_at.has(game.chapter):
			chapters_at[game.chapter] = t
			_log("chapter %d at %s (level %d)" % [game.chapter, _hm(t), game.level])
		if _did:
			if _idle_from >= 0 and t - _idle_from >= 120:
				idle_runs.append([_idle_from, t - _idle_from])
			_idle_from = -1
		else:
			idle_steps += 1
			if _idle_from < 0:
				_idle_from = t
		if t % 600 == 0:
			mood_samples.append([t, roundi(MarketMood.value(game))])
		if IslandRules.restored(game, "lantern_flame") and not unlocks_at.has("lantern_relit"):
			_unlock("lantern_relit")
		if before == LevelTrack.MAX_LEVEL and IslandRules.restored(game, "sea_cave"):
			break
	return report()


func _step() -> void:
	if t % 60 == 0:  # (a player claims and builds first, then farms)
		_goals()
		_expand()
	_farm()
	_workshops()
	_market()
	_orders()
	if t % 60 == 0:
		_sea()
		_island()
		_ask(&"expire_orders")
		_ask(&"claim_daily_all")


# --- the farm -------------------------------------------------------------------------------------------------------

func _crops() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for it: Variant in game.items.values():
		var item: ItemData = it
		if item.kind == ItemData.Kind.CROP and not item.rare and item.unlock_level <= game.level and not item.paddy \
				and (item.season == &"" or Weather.season_of(game.now()).to_lower() == String(item.season)):
			out.append(item)
	return out


func _best_crop() -> ItemData:
	var best: ItemData = null
	var best_v: float = -1.0
	var need: Dictionary = _wanted_goods()
	for c: ItemData in _crops():
		var v: float = (float(c.price * c.harvest - c.seed_cost) + float(c.xp) * (6.0 if style == "farm" else 3.0)) / maxf(30.0, float(c.grow_seconds))
		if need.has(String(c.id)):
			v *= 3.0
		if v > best_v:
			best_v = v
			best = c
	return best


func _farm() -> void:
	var n: int = MarketRules.open_plots(game)
	for i: int in n:
		var key: String = "farm:%d" % i
		if game.fields.has(key):
			var f: Dictionary = game.fields[key]
			if _ask(&"harvest", {"field": key}).accepted:
				_loop("crop", game.now() - int(f.get("planted_at", game.now())))
			continue
		if game.is_untilled(key):
			_ask(&"till", {"field": key})
		var crop: ItemData = _best_crop()
		if crop == null:
			continue
		if int(game.seeds.get(String(crop.id), 0)) <= 0:
			_ask(&"buy_seeds", {"crop": String(crop.id), "count": 10})
		_ask(&"plant", {"field": key, "crop": String(crop.id), "paddy": false, "ordinal": i})
	for i: int in 4:  # (the four paddies open from the start: rice)
		var pk: String = "paddy:%d" % i
		if game.fields.has(pk):
			_ask(&"harvest", {"field": pk})
			continue
		if int(game.seeds.get("rice", 0)) <= 0:
			_ask(&"buy_seeds", {"crop": "rice", "count": 10})
		_ask(&"plant", {"field": pk, "crop": "rice", "paddy": true, "paddy_ordinal": i})


# --- workshops ------------------------------------------------------------------------------------------------------

func _workshop_ids() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in game.farm_built:
		var id := String(k)
		if not MarketRules.ANIMALS.has(MarketRules.base_of(id)):
			out.append(id)
	return out


func _workshops() -> void:
	for ws: String in _workshop_ids():
		var base: String = ws.get_slice("@", 0)
		if _ask(&"collect", {"workshop": ws}).accepted:
			_loop("factory", 0)
		var best: RecipeData = null
		var best_v: float = -1.0
		var need: Dictionary = _wanted_goods()
		for rv: Variant in game.recipes.values():
			var rc: RecipeData = rv
			if String(rc.workshop) != base or rc.unlock_level > game.level or rc.stall != &"":
				continue
			if not Materials.has_all(game, rc.inputs):
				continue
			var out_item: ItemData = game.items.get(rc.output) as ItemData
			var v: float = float(out_item.price if out_item != null else 1) * rc.output_count / maxf(30.0, float(rc.seconds))
			if need.has(String(rc.output)):
				v *= 4.0
			if v > best_v:
				best_v = v
				best = rc
		if best != null:
			_ask(&"craft", {"workshop": ws, "recipe": String(best.id), "level": 1})


# --- the market (modeled customers, real sales) ---------------------------------------------------------------------

func _market() -> void:
	var shops: Array = []
	for slot: Variant in game.lots:
		var td: TownBuildingData = game.town_types.get(StringName(String(game.lots[slot]))) as TownBuildingData
		if td != null and td.kind == TownBuildingData.Kind.SHOP:
			shops.append([String(slot), td])
	_shops = shops.size()
	for s: Array in shops:  # (the sellers restock from the storehouse: D1233)
		var slot: String = s[0]
		var td: TownBuildingData = s[1]
		var shelf: Dictionary = game.stock.get(slot, {})
		var on: int = 0
		for k: Variant in shelf:
			on += int(shelf[k])
		for it: Variant in game.items.values():
			var item: ItemData = it
			if on >= SHELF or item.store != td.sells or item.store == &"":
				continue
			var keep: int = int(_wanted_goods().get(String(item.id), 0))
			var have: int = game.count(item.id) - keep
			if have <= 0:
				continue
			var put: int = mini(have, SHELF - on)
			game.add_item(item.id, -put)
			shelf[String(item.id)] = int(shelf.get(String(item.id), 0)) + put
			on += put
		game.stock[slot] = shelf
	var rate: float = SALES_PER_SHOP_MIN * shops.size() * MarketMood.effect(game, "customers") * SeaTrade.tourist_crowd(game)
	var n: int = int(floor(rate * STEP / 60.0 + fmod(float(t) * 0.618, 1.0)))
	var sold_any: bool = false
	var open_shops: Array = shops.filter(func(e: Array) -> bool: return not (game.stock.get(String(e[0]), {}) as Dictionary).is_empty())
	for i: int in n:
		if open_shops.is_empty():
			game.record(&"customer_left")
			sell_fail["no_stock"] = int(sell_fail.get("no_stock", 0)) + 1
			break
		var s: Array = open_shops[(t / STEP + i) % open_shops.size()]
		# (each customer's rarity tier as the Customer Book's shares give it: the rules roll their kokorozuke; night by the
		# game clock: spirits)
		var roll: float = fmod(float(t + i * 7919) * 0.6180339, 1.0)
		var tier: int = 0 if roll < 0.70 else (1 if roll < 0.92 else (2 if roll < 0.99 else 3))
		var hour: float = fmod(float(game.now() + MarketRules.time_shift * 60) / 60.0, 24.0)
		var sr: BackendResult = _ask(&"sell", {"store": String(s[0]), "night": not GameState.is_day_hour(hour), "tier": tier,
			"spend": SeaTrade.tourist_spend(game)})
		if sr.accepted:
			sold_any = true
		else:
			sell_fail[String(sr.error)] = int(sell_fail.get(String(sr.error), 0)) + 1
			if i % 4 == 0:
				game.record(&"customer_left")
	if sold_any:
		_loop("sale", 0)


# --- orders ---------------------------------------------------------------------------------------------------------

func _wanted_goods() -> Dictionary:
	var need: Dictionary = {}
	for o: Variant in game.orders:
		for k: Variant in (o as Dictionary).get("items", {}):
			need[String(k)] = int(need.get(String(k), 0)) + int(o.items[k])
	var np: String = IslandRules.next_place(game) if Voyages.mothership(game) else ""
	if not np.is_empty():  # (the next island project's goods are kept, not sold)
		for k: Variant in IslandRules.place(np).items:
			need[String(k)] = int(need.get(String(k), 0)) + int(IslandRules.place(np).items[k])
	var c: Dictionary = game.ships.get("cargo", {})
	if bool(Ships.phase("cargo", game.now()).docked) and SeaTrade.port_ready(game):
		for e: Variant in c.get("crates", []):
			if not bool(e.filled):
				need[String(e.item)] = int(need.get(String(e.item), 0)) + int(e.count)
	return need


func _orders() -> void:
	if game.orders.size() < 3 and game.now() >= game.next_order_at:
		var rng := RandomNumberGenerator.new()
		rng.seed = t
		var o: Dictionary = OrderRules.make_board_order(game, rng)
		if not o.is_empty():
			game.orders.append(o)
			game.next_order_at = game.now() + 20
	for o: Variant in game.orders.duplicate():
		if _ask(&"fill_order", {"order": String((o as Dictionary).id)}).accepted:
			_loop("order", 0)


## D1294: buildings the bot can't place (the scene's build mode): stood up in the state until the step counts.
func _force_built(what: String, target: int) -> void:
	var kinds: Array = ["shop", "home", "attraction"]
	for n: int in 20:
		if game.built_now(what) >= target:
			return
		if what == "attraction":
			game.market_pieces.append({"uid": "bot_a%d" % n, "id": MarketRules.ATTRACTION_PIECES[n % MarketRules.ATTRACTION_PIECES.size()],
				"x": 0, "z": 0, "turn": 0, "bp": false, "paid": 0})
			continue
		if game.town_types.has(StringName(what)):
			game.lots["bot_%s_%d" % [what, n]] = what
			continue
		if kinds.has(what):
			for t: Variant in game.town_types:
				if int((game.town_types[t] as TownBuildingData).kind) == kinds.find(what):
					game.lots["bot_%s_%d" % [what, n]] = String(t)
					break
			continue
		game.farm_built[what] = true


# --- goals and chapters ---------------------------------------------------------------------------------------------

func _goals() -> void:
	var open_n: int = 0
	for g: GoalData in goals:
		if g.chapter != game.chapter or game.goals_done.has(String(g.id)):
			continue
		open_n += 1
		var have: int = game.goal_have(g)
		if have >= g.target:
			_ask(&"claim_goal", {"goal": String(g.id)})
			continue
		_try_goal(g)
		var seen: Array = _goal_seen.get(String(g.id), [t, have])
		if have != int(seen[1]):
			seen = [t, have]
		_goal_seen[String(g.id)] = seen
		if float(t - int(seen[0])) / 60.0 > STUCK_MIN and game.level >= MarketRules.chapter_level(g.chapter):
			# (a step the rules can't do without the scene: done the scene's way, logged)
			game.goal_progress[String(g.id)] = g.target
			game.lifetime[String(g.kind)] = maxi(int(game.lifetime.get(String(g.kind), 0)), g.target)
			if g.state:
				_force_state(g)
			if g.kind in [&"bridges", &"restaurants"]:  # (counted from the placements' record: one placed the scene's way)
				for d: BuildPieceData in MarketGrid.all_pieces():
					if (d.bridge if g.kind == &"bridges" else d.category == BuildPieceData.Category.RESTAURANT):
						game.lifetime["place_" + String(d.id)] = int(game.lifetime.get("place_" + String(d.id), 0)) + g.target
						break
			if g.kind == &"sellers":  # (D1296: a seller hired, the staff window's way)
				for d: StaffData in game.staff_types.values():
					if d.role == StaffData.Role.SELLER and not game.staff.has(String(d.id)):
						game.staff[String(d.id)] = {"job": "", "level": 1, "xp": 0}
						break
			if String(g.kind).begins_with("build_"):  # (D1294: build steps count what stands: stand one up the scene's way)
				_force_built(String(g.kind).trim_prefix("build_"), g.target)
			forced.append("%s (%s) at %s" % [g.id, g.kind, _hm(t)])
			_goal_seen.erase(String(g.id))
	if open_n == 0:
		_ask(&"chapter_done")
		for k: Variant in game.chapter_packs.keys():
			if String(game.chapter_packs[k]) == "waiting":
				game.chapter_packs[k] = "opened"
		_ask(&"next_chapter")


## A goal the bot can work towards through the rules.
func _try_goal(g: GoalData) -> void:
	var k := String(g.kind)
	if k.begins_with("build_") and game.town_types.has(StringName(k.trim_prefix("build_"))):
		_build_shop(k.trim_prefix("build_"))
	elif k.begins_with("build_") and MarketRules.FARM_BUILD.has(k.trim_prefix("build_")):
		_ask(&"build_farm", {"id": k.trim_prefix("build_")})
	elif k in ["rumour", "letter", "meet_keeper"]:
		_ask(&"story_talk", {"talk": k})
	elif k in ["helpers_day", "helpers_night"] or k.begins_with("job_"):
		_hire_helpers(k)


## Helpers hired (the real hire_staff) and put on a job (assign_staff).
func _hire_helpers(kind: String) -> void:
	var night: bool = kind == "helpers_night"
	for f: String in ResourceLoader.list_directory("res://data/staff"):
		var d := load("res://data/staff".path_join(f.trim_suffix(".remap"))) as StaffData if f.contains(".tres") else null
		if d == null or d.role != StaffData.Role.HELPER or (d.shift == "night") != night:
			continue
		var who: String = String(d.id)
		if not game.staff.has(who):
			if _ask(&"hire_staff", {"who": who, "confirmed": true}).accepted:
				_unlock("helper_" + who)
		if game.staff.has(who) and kind.begins_with("job_"):
			_ask(&"assign_staff", {"who": who, "job": kind.trim_prefix("job_")})
		if game.staff.has(who):
			return


## A state goal whose state the bot sets the scene's way (a decoration placed, a resident moved in…).
func _force_state(g: GoalData) -> void:
	match String(g.kind):
		"residents":
			while game.residents.size() < g.target:
				game.residents.append("bot_resident_%d" % game.residents.size())
		"atmosphere":
			game.atmosphere = maxi(game.atmosphere, g.target)
		"market_land":  # (the land office the scene's way)
			for id: String in MarketGrid.PLOTS:
				if game.land_plots.size() >= g.target:
					break
				if not game.land_plots.has(id):
					game.land_plots.append(id)
		"beauty_market":  # (D1306: decorations placed the scene's way)
			for n: int in 200:
				if Beauty.market(game) >= g.target:
					break
				game.atmosphere += 20
		"beauty_farm":
			var added: Array = game.place_edits(&"farm").get("added", [])
			for n: int in 300:
				if Beauty.farm(game) >= g.target:
					break
				added.append({"id": "bot_fence", "x": 0.0, "z": 0.0})
				game.place_edits(&"farm")["added"] = added
		"beauty_house":
			HouseRules.items(game)
			var its: Array = game.house_rooms.get("_items", [])
			for n: int in 300:
				if Beauty.house(game) >= g.target:
					break
				its.append({"piece": "bot_lamp", "x": 0.0, "z": 0.0})
				game.house_rooms["_items"] = its
		"sea_water":
			game.water_plots.append("sea_0_0")
		"sea_fishers":
			game.tetsu["sea_0_0"] = {"until": game.now() + 30 * 86400, "level": 1}
		"stall_level":
			_upgrade_shops(g.target, true)
		"helpers_day", "helpers_night":
			var base: String = "f01_hiro"
			for sv: Variant in game.staff_types.values():
				var sd: StaffData = sv
				if sd.role == StaffData.Role.HELPER and (sd.shift == "night") == (String(g.kind) == "helpers_night"):
					base = String(sd.id)
			for i: int in g.target:
				game.staff[game.next_staff_key(base)] = {"job": "fields"}
		"fishers":
			game.tetsu["river_0_0"] = {"until": game.now() + 30 * 86400, "level": 1}
		"market_water":
			for i: int in g.target:
				game.water_plots.append("river_%d_bot" % i)
		"bridges":
			game.lifetime["place_bridge_wood_a"] = maxi(int(game.lifetime.get("place_bridge_wood_a", 0)), g.target)
		"pens":
			for a: Variant in MarketRules.ANIMALS:
				if game.farm_built.size() > 40 or game.farm_built.keys().filter(func(k: Variant) -> bool: return MarketRules.ANIMALS.has(MarketRules.base_of(String(k)))).size() >= g.target:
					break
				game.farm_built[String(a)] = true


func _build_shop(type_id: String) -> bool:
	var td: TownBuildingData = game.town_types.get(StringName(type_id)) as TownBuildingData
	if td == null or td.unlock_level > game.level or game.coins < td.cost * 3:
		return false
	game.coins -= td.cost * 3  # (the piece's price, about 3× its old lot cost: market_rules' build prices)
	game.spend("buildings", td.cost * 3)
	game.lots["bot_lot_%d" % game.lots.size()] = type_id
	game.record(StringName("build_" + type_id))
	game.record(&"build")
	_unlock("shop_" + type_id)
	return true


## The shops upgraded to `to` (the real `upgrade` where its materials are there; else paid the scene's way).
func _upgrade_shops(to: int, force: bool = false) -> void:
	for slot: Variant in game.lots:
		var key: String = "market:" + String(slot)
		var lv: int = int(game.building_levels.get(key, 1))
		while lv < to:
			if not _ask(&"upgrade", {"key": key, "level": lv, "max": 3}).accepted:
				if not force:
					return
				game.building_levels[key] = lv + 1  # (a forced goal: the scene's way, nothing paid)
			lv += 1


## What the player is saving for now (coins): the next water, the port, the Import shop, the mothership, the next
## island project; decorations come only from what is above it.
func _saving_for() -> int:
	for w: String in MarketRules.WATER_ORDER:
		if not game.waters_open.has(w) and game.level >= int(MarketRules.WATERS[w][0]) - 1:
			return int(MarketRules.WATERS[w][1])
	if SeaTrade.sea_open(game) and not SeaTrade.port_ready(game):
		return int(SeaTrade.PORT_COST.coins)
	if game.level >= Voyages.OPEN_LEVEL - 1 and not Voyages.mothership(game):
		return int(Voyages.MOTHERSHIP_COST.coins)
	var next: String = IslandRules.next_place(game)
	if Voyages.mothership(game) and not next.is_empty():
		return IslandRules.place(next).coins
	return 0


# --- expansion by style ---------------------------------------------------------------------------------------------

func _expand() -> void:
	var reserve: int = 300 + 80 * game.level
	if game.coins < reserve:
		return
	if game.level >= 3 and t % 1800 == 0:  # (shops upgraded now and then, as players do)
		_upgrade_shops(mini(3, 1 + game.level / 4))
	# waters (first, before land and decorations: what the player saves for)
	for w: String in MarketRules.WATER_ORDER:
		if not game.waters_open.has(w) and game.level >= int(MarketRules.WATERS[w][0]) and game.coins > int(MarketRules.WATERS[w][1]) + 300:
			if _ask(&"open_water", {"water": w}).accepted:
				_unlock("water_" + w)
				if w == "sea":
					game.water_plots.append("sea_0_0")
				return
	# farm buildings (workshops) by unlock
	if style != "decorator" or game.coins > reserve * 3:
		for id: Variant in MarketRules.FARM_BUILD:
			if game.farm_built.has(String(id)) or int(MarketRules.FARM_BUILD[id][1]) > game.level:
				continue
			if game.coins - int(MarketRules.FARM_BUILD[id][0]) > reserve and _ask(&"build_farm", {"id": String(id)}).accepted:
				_unlock("farm_" + String(id))
				return
	# shops: one of each kind the town can sell, more for the market style
	var want_shops: int = 2 + game.level / (1 if style == "market" else 2)
	if _shops < want_shops:
		for tv: Variant in game.town_types.values():
			var td: TownBuildingData = tv
			if td.kind != TownBuildingData.Kind.SHOP or td.unlock_level > game.level or game.built_now(String(td.id)) > 0:
				continue
			if _build_shop(String(td.id)):
				return
	# land
	var plots_cap: int = 25 if style == "farm" else 20
	if MarketRules.open_plots(game) < plots_cap and game.coins > reserve * 2:
		if _ask(&"buy_land", {"plot": MarketRules.first_unbought(game, false), "confirmed": true}).accepted:
			_unlock("land_%d" % MarketRules.open_plots(game))
			return
	# decorations (the decorator spends most; the others once their workshops are built)
	var share: float = {"decorator": 0.5, "market": 0.15, "farm": 0.05}[style]
	reserve += _saving_for() if style != "decorator" else _saving_for() / 2  # (decorations only from above the saving goal)
	var missing_ws: bool = MarketRules.FARM_BUILD.keys().any(func(id: Variant) -> bool:
		return not game.farm_built.has(String(id)) and int(MarketRules.FARM_BUILD[id][1]) <= game.level)
	if game.coins > reserve * 2 and (style == "decorator" or not missing_ws):
		var spend: int = int((game.coins - reserve) * share)
		if spend > 200:
			game.coins -= spend
			game.spend("decorations", spend)
			game.atmosphere += spend / 60
			game.record(&"place_decor")
			game.record(&"buy_decor")


# --- gathering trips (modeled) --------------------------------------------------------------------------------------

func _gather_trip(need: Dictionary) -> void:
	if t < _next_trip:
		return
	_next_trip = t + TRIP_EVERY
	_trips += 1
	var got: Dictionary = {"wood": 12, "stone": 8, "bamboo": 8, "clay": 3}
	if game.level >= MarketRules.MOUNTAIN_LEVEL:
		got["iron_ore"] = 4
		got["stone"] = 14
		if _trips % 2 == 0:  # (a cave or a chest now and then: about one koban every two mountain trips)
			got["koban"] = 1
	else:
		got["iron_ore"] = 1
	for k: String in got:
		if need.is_empty() or need.has(k):
			game.add_item(StringName(k), int(got[k]))
	game.record(&"gather", 4)
	if game.level >= MarketRules.MOUNTAIN_LEVEL:
		game.record(&"gather_mountain", 2)
		game.record(&"clear_mountain")
		if _trips % 4 == 0:
			game.record(&"mountain_animal")
	# rope at the craft table from bamboo
	if game.count(&"bamboo") >= 4 and game.count(&"rope") < int(need.get("rope", 20)):
		_ask(&"craft", {"workshop": "craft_table", "recipe": "rope", "level": 1})
	_did = true


# --- the sea (level 9) ----------------------------------------------------------------------------------------------

func _sea() -> void:
	if game.level >= MarketRules.MOUNTAIN_LEVEL and not unlocks_at.has("mountain"):
		_unlock("mountain")
		game.record(&"mountain_visit")
	if not SeaTrade.sea_open(game):
		return
	if not SeaTrade.port_ready(game):
		_gather_trip({"plank": 1, "stone": 1, "rope": 1, "wood": 1, "bamboo": 1})
		if game.count(&"plank") < 40 and game.count(&"wood") >= 4:
			_ask(&"craft", {"workshop": "craft_table", "recipe": "plank", "level": 1})
		if _ask(&"repair_port", {"confirmed": true}).accepted:
			_unlock("port")
		return
	_ask(&"sea_tick")
	if game.built_now("imported_goods") == 0:
		_build_shop("imported_goods")
	# export crates
	if bool(Ships.phase("cargo", game.now()).docked):
		var crates: Array = Ships.crates(game)
		for i: int in crates.size():
			if _ask(&"fill_crate", {"index": i}).accepted:
				_loop("export_crate", 0)
				_unlock("first_export")
		# imports for the requests
		var stock: Array = Ships.trader_stock(game)
		var want_imp: Dictionary = {}
		var np: String = IslandRules.next_place(game)
		if not np.is_empty():
			want_imp = IslandRules.place(np).items
		for i: int in stock.size():
			var e: Dictionary = stock[i]
			if String(e.kind) == "import" and int(e.left) > 0 and game.coins > 3000 \
					and game.count(StringName(String(e.id))) < maxi(6, int(want_imp.get(String(e.id), 0))):
				_ask(&"buy_trader", {"index": i, "count": mini(4, int(e.left)), "confirmed": true})
	for e: Variant in ImportRequests.open_requests(game).duplicate():
		if _ask(&"deliver_import_request", {"id": int((e as Dictionary).id)}).accepted:
			_loop("import_request", 0)
	# the mothership at 10
	if game.level >= Voyages.OPEN_LEVEL and not Voyages.mothership(game):
		_gather_trip(Voyages.MOTHERSHIP_COST.items)
		if _ask(&"unlock_mothership", {"confirmed": true}).accepted:
			_unlock("mothership")
	if Voyages.mothership(game):
		if not Voyages.office_built(game):
			game.market_pieces.append({"uid": "bot_office", "id": "ship_ticket_office", "x": 0, "z": 0, "turn": 0, "bp": false, "paid": 0})
		if Voyages.waiting(game) >= Voyages.capacity(game) and (game.sea.get("voyage", {}) as Dictionary).is_empty():
			var v: BackendResult = _ask(&"set_sail", {"ride": false})
			if v.accepted:
				if String(v.data.event) == "pirates":
					_ask(&"voyage_pirates", {"cut": 5 if t % 3 != 0 else 3})
				if String(v.data.event) == "crate":
					_ask(&"voyage_crate")
				clock.time += Voyages.VOYAGE_SECONDS  # (the voyage plays: its time passes)
				t += Voyages.VOYAGE_SECONDS
				_ask(&"voyage_end")
				_loop("voyage", Voyages.VOYAGE_SECONDS)
		if not Voyages.crew_hired(game, "captain") and game.coins > 30000:
			_ask(&"hire_crew", {"role": "captain", "confirmed": true})
		if Voyages.debt(game) > 0 and game.coins > Voyages.debt(game) * 2:
			_ask(&"pay_debt", {"confirmed": true})


# --- the island -----------------------------------------------------------------------------------------------------

func _island() -> void:
	if not Voyages.mothership(game):
		return
	if not unlocks_at.has("island_visit"):
		_ask(&"travel", {"to": "island"})
		game.record(&"island_visit")
		_unlock("island_visit")
		_ask(&"travel", {"to": "mainland"})
	for id: String in IslandRules.yields_ready(game):
		_ask(&"island_collect", {"place": id})
	var next: String = IslandRules.next_place(game)
	if next.is_empty():
		return
	var st: String = IslandRules.status(game, next)
	if st == "ready":
		var f: BackendResult = _ask(&"island_finish", {"place": next})
		if f.accepted and int(f.data.stage) >= int(f.data.stages):
			_unlock("project_" + next)
	elif st == "open":
		var d: IslandPlaceData = IslandRules.place(next)
		_gather_trip(d.items)
		for k: Variant in d.items:  # (goods the farm makes: crafted; what it can't, "Make now" when rich, as players do)
			var short: int = int(d.items[k]) - game.count(StringName(String(k)))
			if short > 0:
				_craft_for(String(k))
				if game.coins > d.coins * 2 and game.kokorozuke > d.kokoro + 60:  # ("Make now" costs kokorozuke: kept for the project)
					var it: ItemData = game.items.get(StringName(String(k))) as ItemData
					var act: StringName = &"priority_grow" if it != null and it.kind == ItemData.Kind.CROP else &"priority_make"
					_ask(act, {"item": String(k), "count": mini(short, 20), "instant": true, "confirmed": true})
		_ask(&"island_restore", {"place": next})


func _craft_for(item: String) -> void:
	for rv: Variant in game.recipes.values():
		var rc: RecipeData = rv
		if String(rc.output) == item and rc.unlock_level <= game.level and Materials.has_all(game, rc.inputs):
			var ws: String = String(rc.workshop)
			if ws.is_empty() or not (game.farm_built.has(ws) or ws == "craft_table"):
				continue
			_ask(&"craft", {"workshop": ws, "recipe": String(rc.id), "level": 1})
			return


# --- bookkeeping ----------------------------------------------------------------------------------------------------

func _ledger() -> void:
	var day: Dictionary = game.today
	if _ledger_day.is_empty() or int(_ledger_day.get("day", -1)) != int(day.get("day", -2)) or not is_same(day, game.today):
		pass
	# (summed each step from what this step added)
	var inc: Dictionary = day.get("income", {})
	var spd: Dictionary = day.get("spending", {})
	var last_inc: Dictionary = _ledger_day.get("income", {})
	var last_spd: Dictionary = _ledger_day.get("spending", {})
	var same_day: bool = int(_ledger_day.get("day", -1)) == int(day.get("day", -2))
	for k: Variant in inc:
		var add: int = int(inc[k]) - (int(last_inc.get(k, 0)) if same_day else 0)
		income[String(k)] = int(income.get(String(k), 0)) + maxi(0, add)
	for k: Variant in spd:
		var add2: int = int(spd[k]) - (int(last_spd.get(k, 0)) if same_day else 0)
		spending[String(k)] = int(spending.get(String(k), 0)) + maxi(0, add2)
	_ledger_day = {"day": int(day.get("day", -1)), "income": inc.duplicate(), "spending": spd.duplicate()}


func _loop(name: String, seconds: int) -> void:
	var l: Array = loops.get(name, [0, 0])
	loops[name] = [int(l[0]) + 1, int(l[1]) + seconds]
	_did = true


func _unlock(name: String) -> void:
	if not unlocks_at.has(name):
		unlocks_at[name] = t
		_log("unlocked %s at %s (level %d)" % [name, _hm(t), game.level])


func _log(s: String) -> void:
	log_lines.append(s)


static func _hm(sec: int) -> String:
	return "%dh%02d" % [sec / 3600, (sec % 3600) / 60]


func report() -> Dictionary:
	var lv: Dictionary = {}
	for k: Variant in levels_at:
		lv[int(k)] = int((levels_at[k] as Dictionary).t)
	return {"style": style, "played": t, "level": game.level, "chapter": game.chapter, "levels": lv, "level_state": levels_at,
		"chapters": chapters_at, "unlocks": unlocks_at, "income": income, "spending": spending, "coins": game.coins,
		"kokoro": game.kokorozuke, "xp_by": xp_by, "sell_fail": sell_fail, "refused": refused, "storehouse": game.storehouse.duplicate(), "stock": game.stock.duplicate(true), "lots": game.lots.duplicate(), "idle_steps": idle_steps, "idle_runs": idle_runs, "forced": forced, "loops": loops,
		"mood": mood_samples, "mood_log": MarketMood.history(game), "log": log_lines,
		"island": (game.island.get("restored", []) as Array).duplicate(), "friend": (game.sea.get("friend", {}) as Dictionary).duplicate(),
		"materials": {"wood": game.count(&"wood"), "stone": game.count(&"stone"), "iron_ore": game.count(&"iron_ore"),
			"rope": game.count(&"rope"), "koban": game.count(&"koban")}}
