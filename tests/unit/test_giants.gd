extends "res://tests/test_case.gd"
## The giant spirits, rules side (D1126, docs/events.md Phase 2): the seeded nightly plan from Town level 8, one visit
## in its window, the batch at its end (only liked goods in season, only what the storehouse has), the reward once,
## the capped loss, nothing lost when the player leaves or the game was closed.

var clock: FixedUtcClock
var game: GameState
var backend: LocalBackend


func _setup() -> void:
	clock = FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.level = 9
	game.today = DayRecord.fresh(0)
	clock.time = MarketRules.day_start(MarketRules.game_day(game.now())) + 19 * 60  # (19:00)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary = {}) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


## Tonight's giant here now (its window opened at this moment).
func _arrived() -> GiantData:
	_ask(&"giant_plan")
	game.giant_night.giant = "daidarabotchi"  # (D1190: the week's giant may be another, or none: this one for the tests)
	game.giant_night.from = game.now()
	game.giant_night.to = game.now() + 90
	assert_true(_ask(&"giant_come").accepted, "it comes in its window")
	return GiantRules.giant_of(String(game.giant.giant))


func test_the_nightly_plan() -> void:
	_setup()
	game.level = 2
	assert_eq(_ask(&"giant_plan").error, &"locked", "from Town level 3 (D1182)")
	game.level = 9
	var r: BackendResult = _ask(&"giant_plan")
	assert_true(r.accepted, "planned")
	var cfg: EventsConfig = ThiefRules.config()
	var start: int = MarketRules.day_start(MarketRules.game_day(game.now()))
	var hour: float = float(int(game.giant_night.from) - start) / 60.0
	var evening: bool = hour >= cfg.giant_start_hours.x and hour <= cfg.giant_start_hours.y
	var small_hours: bool = hour >= cfg.giant_early_hours.x and hour <= cfg.giant_early_hours.y
	assert_true(evening or small_hours, "its window starts at night (%.2f h)" % hour)
	assert_true(GiantRules.giant_of(String(game.giant_night.giant)) != null, "a real giant (the fallback at least)")
	var again: Dictionary = game.giant_night.duplicate()
	_ask(&"giant_plan")
	assert_eq(game.giant_night.from, again.from, "once a night: the same plan")
	assert_eq(_ask(&"giant_come").error, &"not_ready", "not before its window")
	_teardown()


func test_fed_full_once() -> void:
	_setup()
	var g: GiantData = _arrived()
	assert_eq(_ask(&"giant_come").error, &"busy", "one giant at a time")
	var fav: String = String(g.favourites[0])
	var n: int = int(ceil(float(game.giant.need) / GiantRules.fill_of(g, fav)))
	assert_eq(_ask(&"giant_end", {"items": {fav: n}, "how": "full"}).error, &"bad_request", "not what the storehouse lacks")
	game.add_item(StringName(fav), n + 3)
	assert_eq(_ask(&"giant_end", {"items": {"tofu": 1}, "how": "full"}).error, &"bad_request", "only its liked goods")
	assert_eq(_ask(&"giant_end", {"items": {fav: 1}, "how": "full"}).error, &"not_ready", "full only when its meter is")
	var r: BackendResult = _ask(&"giant_end", {"items": {fav: n}, "how": "full"})
	assert_true(r.accepted, "fed full")
	assert_eq(int(r.data.get("xp", 0)), GiantRules.event_xp(game, 0.10), "D1355: fed in time: experience")
	assert_eq(game.count(StringName(fav)), 3, "what it ate taken from the storehouse, once")
	assert_true((r.data.got as Array).size() > 0, "its reward")
	assert_true(game.giant.is_empty(), "gone")
	assert_eq(_ask(&"giant_end", {"items": {}, "how": "full"}).error, &"bad_request", "rewarded once")
	_teardown()


func test_rampage_is_capped_and_never_rare() -> void:
	_setup()
	_arrived()
	game.stock["vegetable"] = {"daikon": 20, "golden_rice": 5}
	assert_eq(_ask(&"giant_end", {"items": {}, "how": "timeout"}).error, &"not_ready", "not before its time is up")
	clock.time = int(game.giant.until)
	var r: BackendResult = _ask(&"giant_end", {"items": {}, "how": "timeout"})
	assert_false(r.data.has("xp"), "D1355: still hungry: no experience")
	assert_true(r.accepted, "its time ran out: it knocked the stalls about")
	assert_eq(String(r.data.pack), "normal", "unfed: the normal (yellow) pack")
	var lost: int = 0
	for k: Variant in (r.data.lost.get("vegetable", {}) as Dictionary):
		lost += int(r.data.lost.vegetable[k])
	assert_true(lost >= 1 and lost <= 2, "5–10%% of 20 goods (rounded down, at least one): %d" % lost)
	assert_eq(int(game.stock.vegetable.get("golden_rice", 0)), 5, "never a rare good")
	_teardown()


func test_leaving_and_closing_lose_nothing() -> void:
	_setup()
	_arrived()
	game.stock["vegetable"] = {"daikon": 20}
	assert_true(_ask(&"giant_end", {"items": {}, "how": "left"}).accepted, "the player left: it goes")
	assert_eq(int(game.stock.vegetable.daikon), 20, "nothing lost")
	game.giant = {"giant": "daidarabotchi", "since": 1, "strength": 1, "need": 10.0}
	assert_true(_ask(&"giant_tidy").accepted, "a visit from a closed game ends")
	assert_true(game.giant.is_empty(), "nothing left over")
	_teardown()


func test_liked_goods_are_farm_goods_in_season() -> void:
	_setup()
	for k: Variant in GiantRules.giants():
		var g: GiantData = GiantRules.giants()[k]
		for id: Variant in g.liked:
			var it: ItemData = game.items.get(StringName(String(id))) as ItemData
			assert_true(it != null, "%s likes a real good: %s" % [k, id])
			if it != null:
				assert_true(it.kind in [ItemData.Kind.CROP, ItemData.Kind.PRODUCT, ItemData.Kind.FRUIT, ItemData.Kind.FISH],
					"%s: a farm crop, a factory good or fish (%s)" % [k, id])
		for id: Variant in GiantRules.liked_now(game, g):
			assert_true(OrderRules.in_season(game, game.items[StringName(String(id))]), "asked only in season")
	_teardown()


## D1128: the five other giants' rules: Umibōzu takes from fish stalls first, Ōgama only from its stall, Bakekujira
## never takes anything, Yuki-nyūdō's frozen stalls thaw.
func _visit(id: String) -> GiantData:
	var g: GiantData = GiantRules.giant_of(id)
	game.giant = {"giant": id, "since": game.now(), "strength": 1, "need": g.hunger, "until": game.now() + 30, "smashed": []}
	clock.time += 31
	return g


func test_each_giants_loss() -> void:
	_setup()
	assert_eq(GiantRules.giants().size(), 6, "the six giants")
	game.stock["vegetable"] = {"daikon": 40}
	game.stock["fish"] = {"saba": 10}
	var fam: String = game.family_of("fish")
	_visit("umibozu")
	var r: BackendResult = _ask(&"giant_end", {"items": {}, "how": "rampage"})
	assert_true(r.accepted, "Umibōzu knocked the stalls about")
	if fam == "fish":
		assert_true((r.data.lost as Dictionary).has("fish"), "the fish stall first")
	_visit("ogama")
	r = _ask(&"giant_end", {"items": {}, "how": "rampage", "store": "vegetable"})
	assert_true(r.accepted and (r.data.lost as Dictionary).keys() == ["vegetable"], "Ōgama: only the stall it sat on")
	_visit("bakekujira")
	r = _ask(&"giant_end", {"items": {}, "how": "timeout"})
	assert_true(r.accepted and not (r.data as Dictionary).has("lost"), "Bakekujira drifts away, never takes")
	_teardown()


func test_frozen_stalls_thaw() -> void:
	_setup()
	game.stock["vegetable"] = {"daikon": 5}
	var g: GiantData = _visit("yuki_nyudo")
	assert_true(_ask(&"giant_freeze", {"store": "vegetable"}).accepted, "frozen as it passes")
	assert_true(GiantRules.frozen_now(game, "vegetable"), "frozen now")
	clock.time += g.freeze_seconds + 1
	assert_false(GiantRules.frozen_now(game, "vegetable"), "thawed")
	_visit("daidarabotchi")
	assert_eq(_ask(&"giant_freeze", {"store": "vegetable"}).error, &"bad_request", "only Yuki-nyūdō freezes")
	_teardown()


## D1131: the defences. A stall in a shrine's circle is safe from a rampage; one by a brazier never freezes; a calm
## night in a town defended enough ends by itself; the temple bell pushes, with a cooldown, never Bakekujira.
func _piece(uid: String, id: String, x: int, z: int) -> void:
	game.market_pieces.append({"uid": uid, "id": id, "x": x, "z": z, "turn": 0, "bp": false, "paid": 0})


func test_shrine_keeps_stalls_safe_and_brazier_warm() -> void:
	_setup()
	game.market_pieces = []
	_piece("s1", "vegetable_stall", 10, 10)
	_piece("s2", "vegetable_stall", 40, 40)
	_piece("sh", "decor_shrine_mini_a", 12, 10)
	_piece("br", "defence_brazier", 41, 40)
	game.stock["s1"] = {"daikon": 50}
	game.stock["s2"] = {"daikon": 10}
	assert_true(GiantRules.safe(game, "s1"), "inside the shrine's circle")
	assert_false(GiantRules.safe(game, "s2"), "far from it")
	_visit("daidarabotchi")
	var r: BackendResult = _ask(&"giant_end", {"items": {}, "how": "rampage"})
	assert_true(r.accepted, "a rampage")
	assert_false((r.data.lost as Dictionary).has("s1"), "never the safe stall, though fullest")
	assert_eq(int(game.stock.s1.daikon), 50, "untouched")
	_visit("yuki_nyudo")
	assert_eq(_ask(&"giant_freeze", {"store": "s2"}).error, &"warm", "a brazier's warmth: no frost")
	_teardown()


func test_defended_calm_night_and_bell() -> void:
	_setup()
	game.market_pieces = []
	_piece("t1", "ruin_temple", 0, 0)
	_piece("sh1", "decor_shrine_mini_a", 20, 0)
	_visit("daidarabotchi")
	game.giant["strength"] = 0
	assert_eq(_ask(&"giant_end", {"items": {}, "how": "defended"}).error, &"not_ready", "two defences: not enough")
	_piece("sh2", "inari_shrine", 30, 0)
	game.giant["strength"] = 1
	assert_eq(_ask(&"giant_end", {"items": {}, "how": "defended"}).error, &"not_ready", "calm nights only")
	game.giant["strength"] = 0
	assert_true(_ask(&"giant_bell").accepted, "a temple: the bell rings")
	assert_eq(_ask(&"giant_bell").error, &"cooldown", "then waits")
	clock.time += ThiefRules.config().bell_cooldown
	game.giant["smashing"] = {"store": "s1", "at": game.now(), "seconds": 6}
	assert_true(_ask(&"giant_bell").accepted, "rings again after its cooldown")
	assert_true((game.giant.smashing as Dictionary).is_empty(), "D1376: the bell resets its countdown at a building")
	var r: BackendResult = _ask(&"giant_end", {"items": {}, "how": "defended"})
	assert_true(r.accepted and (r.data.got as Array).size() >= 1, "defended: it bows and goes, a small bag")
	_visit("bakekujira")
	assert_eq(_ask(&"giant_bell").error, &"not_ready", "Bakekujira is never pushed")
	game.market_pieces = []
	_visit("daidarabotchi")
	assert_eq(_ask(&"giant_bell").error, &"bad_request", "no temple: no bell")
	_teardown()


## D1136: the collection page's counts: a rampage counted as one (never a defended night as a rampage), the strongest
## night, the goods given.
func test_collection_counts() -> void:
	_setup()
	game.stock["vegetable"] = {"daikon": 20}
	_visit("daidarabotchi")
	game.giant["strength"] = 2
	assert_true(_ask(&"giant_end", {"items": {}, "how": "rampage"}).accepted, "a rampage")
	assert_eq(int(game.lifetime.get("giant_rampage_daidarabotchi", 0)), 1, "counted")
	assert_eq(int(game.lifetime.get("giant_strongest_daidarabotchi", -1)), 2, "its strongest night")
	game.market_pieces = []
	for i: int in 3:
		_piece("sh%d" % i, "decor_shrine_mini_a", i * 20, 0)
	_visit("daidarabotchi")
	game.giant["strength"] = 0
	game.add_item(&"rice", 2)
	assert_true(_ask(&"giant_end", {"items": {"rice": 2}, "how": "defended"}).accepted, "defended")
	assert_eq(int(game.lifetime.get("giant_rampage_daidarabotchi", 0)), 1, "a defended night is no rampage")
	assert_eq(int(game.lifetime.get("giant_defended_daidarabotchi", 0)), 1, "turned away once")
	assert_eq(int(game.lifetime.get("giant_given_daidarabotchi_rice", 0)), 2, "the rice it was given")
	_teardown()


## D1138: a giant every night, at a random time over the whole night (evening or small hours), never by day.
func test_every_night_at_a_random_time() -> void:
	_setup()
	var cfg: EventsConfig = ThiefRules.config()
	var hours: Dictionary = {}
	var early: int = 0
	for day: int in range(500, 560):
		var plan: Dictionary = GiantRules.plan_for(game, day)
		assert_false(plan.is_empty(), "day %d: a giant" % day)
		var h: float = float(int(plan.from) - MarketRules.day_start(day)) / 60.0
		assert_true((h >= cfg.giant_start_hours.x and h <= cfg.giant_start_hours.y) or h <= cfg.giant_early_hours.y, "at night: %.2f" % h)
		hours[int(h)] = true
		if h < 12.0:
			early += 1
	assert_true(hours.size() >= 6, "at many different hours")
	assert_true(early > 0 and early < 60, "some after midnight, some in the evening")
	_teardown()



## D1139: in time, the grand pack; almost (60% or more) when time runs out, the fine one; less, the normal one. A
## hungry giant smashes buildings (its cap a night, never one in a shrine's circle); a smashed one sells and houses
## nothing until repaired (coins, planks, nails by its level).
func test_packs_by_how_it_went() -> void:
	_setup()
	var g: GiantData = _arrived()
	var fav: String = String(g.favourites[0])
	var n: int = int(ceil(float(game.giant.need) / GiantRules.fill_of(g, fav)))
	game.add_item(StringName(fav), n * 3)
	var r: BackendResult = _ask(&"giant_end", {"items": {fav: n}, "how": "full"})
	assert_true(r.accepted and String(r.data.pack) == "grand", "full in time: the grand (pink) pack")
	game.giant_night.erase("came")  # (another visit, for the test)
	g = _arrived()
	clock.time = int(game.giant.until) + 10
	assert_eq(_ask(&"giant_end", {"items": {fav: n}, "how": "full"}).error, &"not_ready", "too late for the grand pack")
	var almost: int = int(ceil(n * 0.7))
	r = _ask(&"giant_end", {"items": {fav: almost}, "how": "timeout"})
	assert_true(r.accepted and String(r.data.pack) == "fine", "almost full: the fine (blue) pack")
	assert_false((r.data as Dictionary).has("lost"), "almost full: nothing taken")
	_teardown()


func test_smash_and_repair() -> void:
	_setup()
	game.market_pieces = []
	_piece("s1", "vegetable_stall", 10, 10)
	_piece("s2", "vegetable_stall", 40, 40)
	_piece("s3", "vegetable_stall", 60, 40)
	_piece("sh", "decor_shrine_mini_a", 12, 10)
	for id: String in ["s1", "s2", "s3"]:
		game.lots[id] = "vegetable_stall"
		game.stock[id] = {"daikon": 10}
	_visit("daidarabotchi")
	game.giant["strength"] = 0
	# (D1169: a countdown from when the giant reaches it: 6 s, a level 1 shrine's circle twice that)
	assert_eq(GiantRules.smash_seconds(game, "s1"), 12, "guarded: 12 s")
	assert_true(_ask(&"giant_smash_start", {"store": "s1"}).accepted, "its countdown starts")
	assert_eq(_ask(&"giant_smash", {"store": "s1"}).error, &"not_ready", "not before its countdown ends")
	clock.time += 12
	assert_true(bool(_ask(&"giant_smash", {"store": "s1"}).data.smashed), "then it falls")
	assert_true(_smash("s2"), "smashed")
	assert_true(_smash("s3"), "D1148: no limit: it keeps smashing")
	_piece("bn", "bansho", 80, 40)
	assert_true(_smash("bn"), "services too")
	assert_true(ThiefRules.posts(game).is_empty(), "a smashed bansho has no guards on duty")
	assert_false(GiantRules.smashable(game, "sh"), "D1167: never the shrine itself")
	_piece("dc", "decor_bench_wood", 90, 40)
	assert_eq(_ask(&"giant_smash", {"store": "dc"}).error, &"bad_request", "never a decoration")
	assert_eq(_ask(&"sell", {"store": "s2", "item": "daikon", "night": true, "spend": 1.0}).error, &"damaged", "a smashed stall sells nothing")
	var cost: Dictionary = GiantRules.repair_cost(game, "s2")
	game.coins = int(cost.coins) - 1
	assert_eq(_ask(&"giant_repair", {"store": "s2"}).error, &"not_enough_coins", "its price first")
	game.coins = int(cost.coins) + 5
	game.add_item(&"plank", int(cost.plank))
	game.add_item(&"nail", int(cost.nail))
	assert_true(_ask(&"giant_repair", {"store": "s2"}).accepted, "repaired")
	assert_false(game.damaged.has("s2"), "working again")
	assert_eq(game.coins, 5, "paid")
	_piece("s4", "vegetable_stall", 100, 40)
	game.lots["s4"] = "vegetable_stall"
	_visit("bakekujira")
	assert_eq(_ask(&"giant_smash", {"store": "s4"}).error, &"not_ready", "Bakekujira never smashes")
	_teardown()


## D1146: plain clicks count a little each (giant_click_share of its need), never more than giant_click_rate a second
## of its visit: enough clicks alone can fill it in time.
func test_clicks_count_slowly() -> void:
	_setup()
	_arrived()
	var cfg: EventsConfig = ThiefRules.config()
	var need: float = float(game.giant.need)
	# (D1166: taps alone, as fast as they count for its whole time, almost fill it: the fine pack, not the grand)
	var span: int = int(game.giant.until) - int(game.giant.since)
	clock.time = int(game.giant.until)
	var taps: int = int(span * cfg.giant_click_rate)
	var r: BackendResult = _ask(&"giant_end", {"items": {}, "how": "timeout", "clicks": taps * 10})
	assert_true(r.accepted, "its time up")
	var counted: float = float(r.data.meter)
	assert_true(counted <= (span + 1) * cfg.giant_click_rate * need * cfg.giant_click_share + 0.01, "no more taps count than its time allows")
	assert_true(String(r.data.pack) in ["fine", "normal"], "taps alone never the grand pack (%s, %.0f of %.0f)" % [r.data.pack, counted, need])
	_teardown()



## D1169: a smash, as the giant does it: its countdown begun at the building, then its end.
func _smash(store: String) -> bool:
	var st: BackendResult = _ask(&"giant_smash_start", {"store": store})
	if not st.accepted:
		return false
	clock.time += int(st.data.seconds)
	return _ask(&"giant_smash", {"store": store}).accepted


## D1163: a shrine's level: its circle grows with its size and level; level 2 needs 3 hits, level 3 none smashed;
## upgrades cost coins and goods, up to level 3.
func test_guardian_levels() -> void:
	_setup()
	game.market_pieces = []
	_piece("s1", "vegetable_stall", 10, 10)
	_piece("sh", "decor_shrine_mini_a", 12, 10)
	game.lots["s1"] = "vegetable_stall"
	var r1: float = 0.0
	for e: Dictionary in GiantRules.placed_defences(game):
		if String(e.uid) == "sh":
			r1 = float(e.radius)
	game.coins = 0
	assert_eq(_ask(&"shrine_upgrade", {"uid": "sh"}).error, &"not_enough_coins", "its price first")
	game.coins = 100000
	game.add_item(&"stone", 50)
	game.add_item(&"plank", 50)
	assert_true(_ask(&"shrine_upgrade", {"uid": "sh"}).accepted, "level 2")
	assert_eq(GiantRules.hits_needed(game, "s1"), 3, "level 2: three hits")
	for e2: Dictionary in GiantRules.placed_defences(game):
		if String(e2.uid) == "sh":
			assert_true(float(e2.radius) > r1, "its circle grew")
	assert_true(_ask(&"shrine_upgrade", {"uid": "sh"}).accepted, "level 3")
	assert_eq(GiantRules.hits_needed(game, "s1"), 0, "level 3: untouchable (D1177)")
	_visit("daidarabotchi")
	assert_false(_ask(&"giant_smash_start", {"store": "s1"}).accepted, "level 3: it can't start on it")
	clock.time += 600
	var final: BackendResult = _ask(&"giant_smash", {"store": "s1", "final": true})
	assert_false(final.accepted and bool(final.data.get("smashed", false)), "not even at the end")
	assert_eq(_ask(&"shrine_upgrade", {"uid": "sh"}).error, &"maxed", "three levels at most")
	_teardown()


## D1171: each shrine and the temple: its own wishes a day and its own bell cooldown.
func test_each_shrine_on_its_own() -> void:
	_setup()
	game.market_pieces = []
	_piece("t1", "ruin_temple", 0, 0)
	_piece("sh", "decor_shrine_mini_a", 30, 0)
	game.kokorozuke = 100000
	for i: int in WishRules.WISHES_A_DAY:
		assert_true(_ask(&"make_wish", {"item": "daikon", "count": 1, "at": "t1"}).accepted, "a wish at the temple")
	assert_eq(_ask(&"make_wish", {"item": "daikon", "count": 1, "at": "t1"}).error, &"no_wishes_left", "the temple has heard enough")
	assert_eq(WishRules.available(game), "sh", "the shrine still listens")
	assert_true(_ask(&"make_wish", {"item": "daikon", "count": 1, "at": "sh"}).accepted, "a wish at the shrine")
	_visit("daidarabotchi")
	assert_true(_ask(&"giant_bell", {"at": "t1"}).accepted, "the temple's bell")
	assert_eq(_ask(&"giant_bell", {"at": "t1"}).error, &"cooldown", "its own cooldown")
	assert_true(_ask(&"giant_bell", {"at": "sh"}).accepted, "the shrine's bell rings all the same")
	_teardown()


## D1183 (the owner: "everything customers can pray at can be a protection; the Jizo statue wasn't"): each temple piece
## (TempleRules.TEMPLES) is a guardian.
func test_every_prayer_place_guards() -> void:
	for pid: String in TempleRules.TEMPLES:
		var d: DefenceData = GiantRules.defence_of_piece(pid)
		assert_true(d != null and d.guardian, "%s guards against the giants" % pid)


## D1190 (the owner: "don't let a giant come twice within 7 days; a few giants never come"): every giant the town can
## have comes once a week; never the same one twice within 7 nights.
func test_a_week_of_different_giants() -> void:
	_setup()
	game.waters_open.append("sea")
	var last: Dictionary = {}
	var seen: Dictionary = {}
	for day: int in range(700, 760):
		var id: String = String(GiantRules.plan_for(game, day).get("giant", ""))
		if id.is_empty():
			continue
		if last.has(id):
			assert_true(day - int(last[id]) >= 7, "%s came again after %d nights" % [id, day - int(last[id])])
		last[id] = day
		seen[id] = true
	assert_eq(seen.size(), GiantRules.giants().size(), "every giant came (%s)" % [seen.keys()])
	_teardown()


## D1207 (the owner: "giants are fed only crops and the trees' products"): every giant's liked goods are so.
func test_giants_eat_crops_and_fruit() -> void:
	_setup()
	for k: Variant in GiantRules.giants():
		var g: GiantData = GiantRules.giants()[k]
		for id: Variant in g.liked:
			var it: ItemData = game.items.get(StringName(String(id))) as ItemData
			assert_true(it != null and GiantRules.feeds_giant(game, it), "%s likes %s: a crop or a tree's" % [k, id])
		for f: String in g.favourites:
			assert_true(g.liked.has(f), "%s's favourite %s is liked" % [k, f])
	_teardown()


func test_no_giant_on_the_night_the_level_came() -> void:
	# D1283: the first night of the giants' level is quiet; the next night they may come
	_setup()
	var cfg: EventsConfig = ThiefRules.config()
	var today: int = MarketRules.game_day(game.now())
	game.level = cfg.giant_level - 1
	game.xp = 0
	game.add_xp(GameState.xp_for(game.level))
	assert_eq(game.level, cfg.giant_level, "the giants' level reached")
	assert_true(GiantRules.plan_for(game, today).is_empty(), "no giant tonight")
	assert_eq(_ask(&"giant_plan").error, &"not_ready", "the rules agree")
	var later: int = -1
	for d: int in range(today + 1, today + 15):
		if not GiantRules.plan_for(game, d).is_empty():
			later = d
			break
	assert_true(later > today, "giants come on a later night (%d)" % later)
	_teardown()


func test_lantern_festival_on_full_moons_once_relit() -> void:
	# D1303: the flame relit (Lantern Shrine stage 2): a full-moon night is the Lantern Festival, no giant, its reward
	# once; strong nights rare
	_setup()
	var day: int = MarketRules.game_day(game.now())
	while not MarketRules.full_moon(day):
		day += 1
	clock.time = MarketRules.day_start(day) + 23 * 60
	assert_false(GiantRules.lantern_festival_on(game, day), "not before the flame is relit")
	IslandRules._i(game)["restored"] = ["lantern_tower", "lantern_flame"]
	assert_true(GiantRules.lantern_festival_on(game, day), "a full moon, the flame relit")
	var plan: Dictionary = GiantRules.plan_for(game, day)
	assert_true(bool(plan.get("festival", false)) and String(plan.giant).is_empty(), "the festival: no giant to face")
	game.giant_night = plan
	clock.time = int(plan.from) + 5
	var coins: int = game.coins
	assert_true(backend.submit(BackendRequest.new(&"festival_claim", {})).accepted, "its reward")
	assert_eq(game.coins, coins + GiantRules.FESTIVAL_COINS, "the coins")
	assert_eq(backend.submit(BackendRequest.new(&"festival_claim", {})).error, &"already_claimed", "once a night")
	assert_false(GiantRules.lantern_festival_on(game, day + 1), "not the next night")
	_teardown()


func test_a_visit_waits_while_the_player_is_away() -> void:
	# D1307: leaving the market mid-visit pauses it: back, its time is moved on by the time away, bells' rests too
	_setup()
	game.giant = {"giant": "e07_daidarabotchi", "since": game.now(), "until": game.now() + 100, "bells": {"t1": game.now()}, "need": 10.0}
	assert_true(_ask(&"giant_pause").accepted, "paused")
	clock.time += 40
	assert_true(_ask(&"giant_resume").accepted, "back")
	assert_eq(int(game.giant.until), game.now() + 100 - 0, "its time waited")
	assert_eq(int(game.giant.bells.t1), game.now(), "the bell's rest waited too")
	assert_false(game.giant.has("paused_at"), "running again")
	assert_eq(float(game.giant.need), 10.0, "the rest as it was")
	_teardown()


func test_the_festival_scene_lanterns_rise() -> void:
	# D1310: the scene's sky lanterns rise and start again from the bottom once high up
	var f := FestivalScene.new()
	f.day = 3
	var host := Node3D.new()
	Engine.get_main_loop().root.add_child(host)
	host.add_child(f)
	var l := f.get_child(0) as Node3D
	var y0: float = l.position.y
	f._process(0.5)
	assert_true(l.position.y > y0, "it rises")
	f._process(80.0)
	assert_true(l.position.y < FestivalScene.TOP, "high up, it starts again")
	assert_eq(f.get_child_count(), FestivalScene.LANTERNS, "every lantern (no market: no giants)")
	host.free()
