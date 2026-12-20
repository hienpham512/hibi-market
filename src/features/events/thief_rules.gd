class_name ThiefRules
extends RefCounted
## The market events' thieves, rules side (docs/events.md Phase 1; D1117). Every change is a request with a validated
## result (architecture rule 6); the game (ThiefEvent) shows what was accepted.
##   thief_plan {}            today's seeded plan: 3–6 times in the day hours, each with its kind (made once a day)
##   thief_come {store}       the next planned thief, if it is due, heads for this stocked stall
##   thief_steal {}           it takes up to its steal_max goods from that stall's shelf (that stall only)
##   thief_click {}           a click on it: the catch meter fills by one
##   thief_caught {by}        the meter full (by: [] the player) or caught by guards (by: their staff keys, D1118):
##                            its bag is made (D1124: at the catching guard's post, or the town's post)
##   thief_bag_open {id}      a bag opened: the stolen goods back, the loot, +1 item for a manual catch; once
##   thief_escaped {left}     its time is up (or the player left the market): what it stole is gone
##   thief_tidy {}            the game started with a thief recorded (it was closed mid-chase): no offline losses, the
##                            goods go back and the thief is gone
##   thief_arrive {}          D1123: the player reached the market after a theft while away: the chase's time starts
##   thief_debug {kind}       debug builds only (the F8 panel): a thief of this kind is due now
##   thief_debug_guard {who}  debug builds only (the F8 panel): a guard of this kind hired free (D1121)
## State: GameState.thief (the one thief now, {} none), GameState.thief_day (today's plan).

const CONFIG: String = "res://data/events/events.tres"
const KINDS_DIR: String = "res://data/events/thieves"
const MANUAL_BONUS: int = 1
## D1123 (the owner: "the thief can come even when the player is not at the market; a notice, and the notification
## takes the player there"): a theft while away waits this long (real seconds) for the player before its own time.
const AWAY_WAIT: int = 120
const CLICK_GAP_MS: int = 60  # (clicks closer than this count once: a held mouse is not a catch)

var game: GameState
var _last_click_ms: int = 0
var _debug_due: bool = false  # (a thief sent from the F8 panel: it may come at any hour)
static var _config: EventsConfig
static var _kinds: Dictionary = {}


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"thief_plan", &"thief_come", &"thief_steal", &"thief_click", &"thief_caught",
			&"thief_escaped", &"thief_tidy", &"thief_debug", &"thief_debug_guard", &"thief_arrive", &"thief_bag_open", &"thief_flee"]:
		backend.register(action, Callable(self, "_" + String(action)))


static func config() -> EventsConfig:
	if _config == null:
		_config = load(CONFIG) as EventsConfig
		if _config == null:
			_config = EventsConfig.new()
	return _config


## Every ThiefData by id (data/events/thieves/*.tres).
static func kinds() -> Dictionary:
	if _kinds.is_empty():
		for file: String in ResourceLoader.list_directory(KINDS_DIR):
			if file.contains(".tres"):
				var t := load(KINDS_DIR.path_join(file.trim_suffix(".remap"))) as ThiefData
				if t != null:
					_kinds[String(t.id)] = t
	return _kinds


static func kind_of(id: String) -> ThiefData:
	return kinds().get(id) as ThiefData


## Thieves may come now: the Town level reached, and the day hours.
static func open_now(state: GameState) -> bool:
	var cfg: EventsConfig = config()
	var hour: float = MarketRules.hour_of(state.now())
	return state.level >= cfg.thief_level and hour >= cfg.thief_hours.x and hour < cfg.thief_hours.y


## The plan's next thief that is due now (index into thief_day.times), -1 none. Ones missed by more than
## thief_late_seconds are skipped (events only while the game runs).
static func due_index(state: GameState) -> int:
	var plan: Dictionary = state.thief_day
	if plan.is_empty() or int(plan.get("day", -1)) != MarketRules.game_day(state.now()):
		return -1
	var times: Array = plan.get("times", [])
	var used: Array = plan.get("used", [])
	for i: int in times.size():
		if used.has(i):
			continue
		var t: int = int(times[i])
		if state.now() >= t and state.now() <= t + config().thief_late_seconds:
			return i
	return -1


func _thief_plan(_r: BackendRequest) -> BackendResult:
	var day: int = MarketRules.game_day(game.now())
	if int(game.thief_day.get("day", -1)) == day:
		return BackendResult.accept("", game.thief_day.duplicate(true))
	var cfg: EventsConfig = config()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("thieves:%d:%s" % [day, game.town_name])  # (one seeded plan a day: the forecast can read it too)
	var start: int = MarketRules.day_start(day)
	var from: int = start + int(cfg.thief_hours.x * 60.0)  # (a game hour is a real minute: MARKET_SECONDS 1440)
	var to: int = start + int(cfg.thief_hours.y * 60.0)
	var n: int = rng.randi_range(cfg.thieves_per_day.x, cfg.thieves_per_day.y)
	var times: Array = []
	var tries: int = 0
	while times.size() < n and tries < 200:
		tries += 1
		var t: int = rng.randi_range(from, to - 30)
		if times.all(func(o: Variant) -> bool: return absi(int(o) - t) >= cfg.thief_gap_seconds):
			times.append(t)
	times.sort()
	var kinds_now: Array = []
	for t: Variant in times:
		kinds_now.append(_pick_kind(rng))
	game.thief_day = {"day": day, "times": times, "kinds": kinds_now, "used": []}
	return BackendResult.accept("", game.thief_day.duplicate(true))


## A kind allowed at this Town level, by weight ("" none).
func _pick_kind(rng: RandomNumberGenerator) -> String:
	var pool: Array[ThiefData] = []
	var total: float = 0.0
	for t: Variant in kinds().values():
		var d := t as ThiefData
		if d.min_level <= maxi(game.level, config().thief_level) and d.weight > 0.0:
			pool.append(d)
			total += d.weight
	pool.sort_custom(func(a: ThiefData, b: ThiefData) -> bool: return String(a.id) < String(b.id))
	var roll: float = rng.randf() * total
	for d: ThiefData in pool:
		roll -= d.weight
		if roll <= 0.0:
			return String(d.id)
	return String(pool[0].id) if not pool.is_empty() else ""


func _thief_come(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	if not game.thief.is_empty():
		return BackendResult.refuse("", &"busy")  # (one thief at a time)
	if not game.giant.is_empty():
		return BackendResult.refuse("", &"giant_here")  # (D1183, the owner: "when the giant is there, no thief comes")
	var i: int = due_index(game)
	var debug_one: bool = OS.is_debug_build() and _debug_due and i >= 0
	if not open_now(game) and not debug_one:
		return BackendResult.refuse("", &"not_ready")
	if i < 0:
		return BackendResult.refuse("", &"not_ready")
	var kind: ThiefData = kind_of(String((game.thief_day.kinds as Array)[i]))
	if kind == null:
		return BackendResult.refuse("", &"bad_request")
	if store.is_empty() or (game.stock.get(store, {}) as Dictionary).is_empty():
		return BackendResult.refuse("", &"sold_out")
	(game.thief_day.used as Array).append(i)
	_debug_due = false
	game.thief = {"kind": String(kind.id), "store": store, "stolen": {}, "since": game.now(), "until": 0, "clicks": 0,
		"need": kind.clicks, "found": not kind.disguised}
	return BackendResult.accept("", game.thief.duplicate(true))


func _thief_steal(r: BackendRequest) -> BackendResult:
	if game.thief.is_empty() or int(game.thief.until) > 0:
		return BackendResult.refuse("", &"bad_request")
	var kind: ThiefData = kind_of(String(game.thief.kind))
	var store := String(game.thief.store)
	var shelf: Dictionary = game.stock.get(store, {})
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("steal:%s:%d" % [store, game.now()])
	var keys: Array = shelf.keys()
	keys.sort()
	var left: int = kind.steal_max
	var stolen: Dictionary = {}
	var tries: int = 0
	while left > 0 and not shelf.is_empty() and tries < 50:  # (that stall only, capped)
		tries += 1
		keys = shelf.keys()
		keys.sort()
		var k: String = String(keys[rng.randi() % keys.size()])
		shelf[k] = int(shelf[k]) - 1
		if int(shelf[k]) <= 0:
			shelf.erase(k)
		stolen[k] = int(stolen.get(k, 0)) + 1
		left -= 1
	if stolen.is_empty():
		game.thief = {}
		return BackendResult.refuse("", &"sold_out")
	game.thief["stolen"] = stolen
	game.thief["away"] = bool(r.payload.get("away", false))  # (D1123: the player elsewhere: it waits for them a while)
	game.thief["until"] = game.now() + kind.time_limit + (AWAY_WAIT if bool(game.thief.away) else 0)
	game.notify()
	return BackendResult.accept("", game.thief.duplicate(true))


func _thief_click(_r: BackendRequest) -> BackendResult:
	if game.thief.is_empty() or int(game.thief.until) <= 0 or game.now() > int(game.thief.until):
		return BackendResult.refuse("", &"bad_request")
	var ms: int = Time.get_ticks_msec()
	if ms - _last_click_ms < CLICK_GAP_MS:
		return BackendResult.refuse("", &"too_soon")
	_last_click_ms = ms
	if not bool(game.thief.found):  # (the tanuki: the first click finds him)
		game.thief["found"] = true
		return BackendResult.accept("", {"found": true, "clicks": 0, "need": int(game.thief.need)})
	game.thief["clicks"] = mini(int(game.thief.clicks) + 1, int(game.thief.need))
	return BackendResult.accept("", {"clicks": int(game.thief.clicks), "need": int(game.thief.need)})


## D1355 (the owner: "defeating the thief gives XP too"): a thief caught, a share of what the player's level needs.
const CAUGHT_XP_SHARE: float = 0.04


func _thief_caught(r: BackendRequest) -> BackendResult:
	if game.thief.is_empty() or int(game.thief.until) <= 0:
		return BackendResult.refuse("", &"bad_request")
	var kind: ThiefData = kind_of(String(game.thief.kind))
	var by: Array = r.payload.get("by", [])  # (D1118: guards who caught it; empty: the player's clicks)
	if by.is_empty():
		if int(game.thief.clicks) < int(game.thief.need):
			return BackendResult.refuse("", &"bad_request")
	elif not guards_may_catch(game, kind, by):
		return BackendResult.refuse("", &"bad_request")
	elif bool(r.payload.get("away", false)):  # (D1123: caught with the player away: by the guards of posts round the stall)
		var near: Array[String] = covering_guards(game, String(game.thief.store))
		for w: Variant in by:
			if not near.has(String(w)):
				return BackendResult.refuse("", &"bad_request")
	# D1124 (the owner: "when a guard catches the thief, its bag is claimed at the guard post; caught by the player, a
	# pop-up bag to open"): the catch makes a bag; what is in it (the stolen goods back and the loot) is given when it
	# is opened (thief_bag_open), exactly once. A guard's catch: at that guard's post; the player's: at the town's post
	# until the pop-up opens it.
	var post: String = post_of(game, String(game.staff[String(by[0])].job)) if not by.is_empty() else post_of(game, "guard")
	var bag: Dictionary = {"id": "bag%d" % game.next_uid, "post": post, "kind": String(kind.id),
		"stolen": (game.thief.stolen as Dictionary).duplicate(), "manual": by.is_empty(), "by": by.duplicate(), "at": game.now()}
	game.next_uid += 1
	game.thief_bags.append(bag)
	game.record(&"thief_caught")
	game.record(StringName("thief_caught_" + String(kind.id)))
	if not by.is_empty():
		game.record(&"thief_caught_by_guard")
	var out: Dictionary = {"kind": String(kind.id), "bag": bag.duplicate(true), "by": by}
	out["xp"] = GiantRules.event_xp(game, CAUGHT_XP_SHARE)  # (D1355: caught, by the player or the guards: experience)
	game.add_xp(int(out.xp))
	game.thief = {}
	game.notify()
	return BackendResult.accept("", out)


## D1124: a thief's bag opened (in the pop-up, or claimed at a guard post): the stolen goods back into the storehouse,
## its kind's loot, +1 item when the player caught it; the bag is gone.
func _thief_bag_open(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("id", ""))
	var bag: Dictionary = {}
	for b: Variant in game.thief_bags:
		if String((b as Dictionary).get("id", "")) == id:
			bag = b
	if bag.is_empty():
		return BackendResult.refuse("", &"bad_request")
	var kind: ThiefData = kind_of(String(bag.kind))
	var got: Array = []  # ([kind, id, n] as the reward card reads them)
	for k: Variant in bag.stolen:  # (the stolen goods back, into the storehouse)
		game.add_item(StringName(String(k)), int(bag.stolen[k]))
		got.append(["item", String(k), int(bag.stolen[k])])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("loot:%s:%s:%d" % [String(bag.kind), id, int(bag.at)])
	if kind != null:
		for _i: int in kind.loot_rolls:
			_grant(_roll(kind, rng), rng, got)
	if bool(bag.get("manual", false)):  # (a manual catch: +1 item, so clicking stays worth it)
		_grant({"kind": "item", "min": 1, "max": 1, "pool": "material", "tier": "good"}, rng, got)
	game.thief_bags.erase(bag)
	game.notify()
	return BackendResult.accept("", {"got": _merge(got), "kind": String(bag.kind)})


## D1124: the bags waiting at a post (a post that is gone: the town's).
static func bags_at(state: GameState, uid: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Variant in state.thief_bags:
		var bag: Dictionary = b
		var at: String = String(bag.get("post", ""))
		if job_for_post(state, at).is_empty():
			at = post_of(state, "guard")
		if at == uid:
			out.append(bag)
	return out


func _thief_escaped(r: BackendRequest) -> BackendResult:
	if game.thief.is_empty():
		return BackendResult.refuse("", &"bad_request")
	var left: bool = bool(r.payload.get("left", false))
	if int(game.thief.until) <= 0:  # (gone before it stole anything)
		game.thief = {}
		return BackendResult.accept("", {"stolen": {}})
	if not left and game.now() <= int(game.thief.until):
		return BackendResult.refuse("", &"not_ready")
	var out: Dictionary = {"kind": String(game.thief.kind), "stolen": (game.thief.stolen as Dictionary).duplicate()}
	game.record(&"thief_escaped")
	game.thief = {}
	game.notify()
	return BackendResult.accept("", out)


## D1230 (the owner: "a thief can't come when the giant is there"): thief_flee {}: a giant arrives while a thief is in
## town: the thief drops everything it stole (back to the storehouse) and runs off scared. {kind, returned}.
func _thief_flee(_r: BackendRequest) -> BackendResult:
	if game.thief.is_empty():
		return BackendResult.refuse("", &"bad_request")
	var kind := String(game.thief.get("kind", ""))
	var back: Dictionary = (game.thief.get("stolen", {}) as Dictionary).duplicate()
	for k: Variant in back:
		game.add_item(StringName(String(k)), int(back[k]))
	game.record(&"thief_fled_giant")
	game.thief = {}
	game.notify()
	return BackendResult.accept("", {"kind": kind, "returned": back})


func _thief_tidy(_r: BackendRequest) -> BackendResult:
	if game.thief.is_empty():
		return BackendResult.refuse("", &"bad_request")
	for k: Variant in game.thief.get("stolen", {}):  # (no offline losses)
		game.add_item(StringName(String(k)), int(game.thief.stolen[k]))
	var back: Dictionary = (game.thief.get("stolen", {}) as Dictionary).duplicate()
	game.thief = {}
	game.notify()
	return BackendResult.accept("", {"returned": back})


func _thief_arrive(_r: BackendRequest) -> BackendResult:
	if game.thief.is_empty() or int(game.thief.until) <= 0 or not bool(game.thief.get("away", false)):
		return BackendResult.refuse("", &"bad_request")
	if game.now() > int(game.thief.until):
		return BackendResult.refuse("", &"not_ready")
	var kind: ThiefData = kind_of(String(game.thief.kind))
	game.thief["away"] = false
	game.thief["until"] = game.now() + kind.time_limit
	return BackendResult.accept("", game.thief.duplicate(true))


## D1123: the guards whose post's area takes in this stall (grid cells: MarketGrid.CELL metres), in order.
static func covering_guards(state: GameState, store: String) -> Array[String]:
	var out: Array[String] = []
	var at: Dictionary = {}
	for p: Variant in state.market_pieces:
		if String((p as Dictionary).get("uid", "")) == store:
			at = p
	if at.is_empty():
		return out
	for post: Dictionary in posts(state):
		var d: float = Vector2(float(post.x), float(post.z)).distance_to(Vector2(float(at.x), float(at.z))) * MarketGrid.CELL
		if d <= config().post_radius:
			out.append_array(guards_at(state, String(post.uid)))
	out.sort()
	return out


func _thief_debug(r: BackendRequest) -> BackendResult:
	if not OS.is_debug_build():  # (never in a release build)
		return BackendResult.refuse("", &"bad_request")
	var id := String(r.payload.get("kind", ""))
	if kind_of(id) == null or not game.thief.is_empty():
		return BackendResult.refuse("", &"busy" if not game.thief.is_empty() else &"bad_request")
	if int(game.thief_day.get("day", -1)) != MarketRules.game_day(game.now()):
		_thief_plan(r)  # (today's own thieves still come)
	(game.thief_day.times as Array).append(game.now())
	(game.thief_day.kinds as Array).append(id)
	_debug_due = true
	return BackendResult.accept("", {"kind": id})


## D1118: these guards may catch this thief: each hired on a guard job, no one twice, enough of them (two for a thief
## that needs two), and the thief found (a disguised one is first found by the player).
static func guards_may_catch(state: GameState, kind: ThiefData, by: Array) -> bool:
	var seen: Dictionary = {}
	for w: Variant in by:
		var who := String(w)
		if seen.has(who) or not state.staff.has(who) or not is_guard_job(String(state.staff[who].get("job", ""))) or not on_watch(state, who):
			return false
		seen[who] = true
	return bool(state.thief.get("found", true)) and seen.size() >= (2 if kind.needs_two_guards else 1)


## The hired guards on duty (a guard job, and their watch now: D1290, day guards by day, night guards by night), in order.
static func guards(state: GameState) -> Array[String]:
	var out: Array[String] = []
	for w: Variant in state.staff:
		if is_guard_job(String(state.staff[w].get("job", ""))) and on_watch(state, String(w)):
			out.append(String(w))
	out.sort()
	return out


## D1290 (the owner: "add guards by night too"): a guard keeps its own watch: the day guards from 5 am to 7 pm, the night
## guards (Komainu, Tengu) from 7 pm to 5 am, by the market's clock.
static func on_watch(state: GameState, who: String) -> bool:
	var d: StaffData = state.staff_type(who)
	if d == null or d.shift == "all":
		return true
	return GameState.is_day_hour(MarketRules.hour_of(state.now())) == (d.shift != "night")


## D1122: guard posts. A guard's job is "guard" (the town's own post, the bansho) or "guard:<piece uid>" (a guard post
## the player built). A post that is gone sends its guards back to the bansho.
const POST_PIECE: String = "guard_post"
const TOWN_POST: String = "bansho"


static func is_guard_job(job: String) -> bool:
	return job == "guard" or job.begins_with("guard:")


## Every guard post: [{"uid", "id", "x", "z"}] (grid cells), the town's bansho first.
static func posts(state: GameState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Variant in state.market_pieces:
		var d: Dictionary = p
		if String(d.get("id", "")) in [TOWN_POST, POST_PIECE] and not bool(d.get("bp", false)) \
				and not state.damaged.has(String(d.get("uid", ""))):  # (D1148: a smashed post has no guards on duty)
			out.append(d)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if String(a.id) != String(b.id):
			return String(a.id) == TOWN_POST
		return String(a.uid).naturalnocasecmp_to(String(b.uid)) < 0)
	return out


## The guard job for a post (the bansho's: "guard"; "" no such post).
static func job_for_post(state: GameState, uid: String) -> String:
	for p: Dictionary in posts(state):
		if String(p.uid) == uid:
			return "guard" if String(p.id) == TOWN_POST else "guard:" + uid
	return ""


## The post a guard job belongs to (its uid; the bansho's for "guard" or for a post that is gone; "" no post at all).
static func post_of(state: GameState, job: String) -> String:
	var all: Array[Dictionary] = posts(state)
	if job.begins_with("guard:"):
		var uid: String = job.trim_prefix("guard:")
		for p: Dictionary in all:
			if String(p.uid) == uid:
				return uid
	for p: Dictionary in all:
		if String(p.id) == TOWN_POST:
			return String(p.uid)
	return String(all[0].uid) if not all.is_empty() else ""


## The guards at a post (by its uid).
static func guards_at(state: GameState, uid: String) -> Array[String]:
	var out: Array[String] = []
	for w: String in guards(state):
		if post_of(state, String(state.staff[w].job)) == uid:
			out.append(w)
	return out


## D1325 (the owner: "the guard post can have up to 8: 4 by night, 4 by day"): guards_per_post is each watch's limit;
## a guard's watch is "night" (Komainu, Tengu) or "day" (the others).
static func watch_of(state: GameState, who: String) -> String:
	var d: StaffData = state.staff_type(who)
	return "night" if d != null and d.shift == "night" else "day"


## Every guard placed at a post (on watch now or not), in order.
static func assigned_at(state: GameState, uid: String) -> Array[String]:
	var out: Array[String] = []
	for w: Variant in state.staff:
		var job := String(state.staff[w].get("job", ""))
		if is_guard_job(job) and post_of(state, job) == uid:
			out.append(String(w))
	out.sort()
	return out


## How many of a watch a post has (`but` left out: the guard being moved).
static func watch_count(state: GameState, uid: String, watch: String, but: String = "") -> int:
	var n: int = 0
	for w: String in assigned_at(state, uid):
		if w != but and watch_of(state, w) == watch:
			n += 1
	return n


## A post with room for one more guard of this watch (its job), the bansho first; "" when every post is full.
static func post_with_room(state: GameState, watch: String = "day") -> String:
	for p: Dictionary in posts(state):
		if watch_count(state, String(p.uid), watch) < config().guards_per_post:
			return job_for_post(state, String(p.uid))
	return ""


func _thief_debug_guard(r: BackendRequest) -> BackendResult:
	if not OS.is_debug_build():  # (never in a release build)
		return BackendResult.refuse("", &"bad_request")
	var base := String(r.payload.get("who", ""))
	var d: StaffData = game.staff_type(base)
	if d == null or d.role != StaffData.Role.GUARD:
		return BackendResult.refuse("", &"bad_request")
	var job: String = post_with_room(game, "night" if d.shift == "night" else "day")
	if job.is_empty():
		return BackendResult.refuse("", &"too_many_guards")
	var who: String = game.next_staff_key(base)
	game.staff[who] = {"job": job, "level": 1, "xp": 0, "hired": game.now()}
	game.notify()
	return BackendResult.accept("", {"who": who})


## D1123 (the owner: "the new characters should have name tags too, and highlighted"): a highlighted name plate for
## the market events' characters: the staff's bigger outlined plate, in its own colour with a gold edge and a badge
## (shown in Japanese, as the tiers' are). Thieves red (盗), guards indigo (番).
const THIEF_PLATE: Color = Color(0.78, 0.26, 0.2)
const GUARD_PLATE: Color = Color(0.24, 0.34, 0.62)


static func event_plate(words: String, colour: Color, badge: String, height: float) -> RarityPlate:
	var t := RarityTier.new()
	t.colour = colour
	t.edge = Color(1.0, 0.84, 0.45)
	t.badge = badge
	var plate: RarityPlate = RarityPlate.make(t, words, height)
	plate.name = "RarityPlate"
	plate.staff = true
	return plate


## One loot entry by weight.
func _roll(kind: ThiefData, rng: RandomNumberGenerator) -> Dictionary:
	var total: float = 0.0
	for e: Dictionary in kind.loot:
		total += float(e.get("weight", 1))
	var x: float = rng.randf() * total
	for e: Dictionary in kind.loot:
		x -= float(e.get("weight", 1))
		if x <= 0.0:
			return e
	return kind.loot[0] if not kind.loot.is_empty() else {}


func _grant(e: Dictionary, rng: RandomNumberGenerator, got: Array) -> void:
	if e.is_empty():
		return
	var n: int = rng.randi_range(int(e.get("min", 1)), int(e.get("max", 1)))
	match String(e.get("kind", "")):
		"coins":
			game.coins += n
			game.earn("thieves", n)
			got.append(["coins", "coins", n])
		"kokorozuke":
			game.fox += n
			game.earn("thieves", 0, n)
			got.append(["kokorozuke", "kokorozuke", n])
		"rare_seed":
			var crops: Array[ItemData] = RareSeeds.rare_crops(game)
			if crops.is_empty():
				_grant({"kind": "kokorozuke", "min": 1, "max": 2}, rng, got)
				return
			var crop: ItemData = crops[rng.randi() % crops.size()]
			var id := String(crop.id)
			game.seeds[id] = int(game.seeds.get(id, 0)) + n
			game.rare_seeds[id] = int(game.rare_seeds.get(id, 0)) + n
			got.append(["seed", id, n])
		"item":
			var pool: Array[ItemData] = pool_of(game, String(e.get("pool", "material")), String(e.get("tier", "common")))
			if pool.is_empty():
				_grant({"kind": "coins", "min": 20, "max": 40}, rng, got)
				return
			var it: ItemData = pool[rng.randi() % pool.size()]
			game.add_item(it.id, n)
			got.append(["item", String(it.id), n])


## The goods of a pool the player can have now (materials: any; the rest: unlocked and in season), cheapest first,
## cut to its tier: the cheaper, middle or dearest third.
static func pool_of(state: GameState, pool: String, tier: String) -> Array[ItemData]:
	var want: int = {"crop": ItemData.Kind.CROP, "product": ItemData.Kind.PRODUCT, "fruit": ItemData.Kind.FRUIT,
		"material": ItemData.Kind.MATERIAL, "fish": ItemData.Kind.FISH}.get(pool, ItemData.Kind.MATERIAL)
	var all: Array[ItemData] = []
	for it: ItemData in state.items.values():
		if it.kind != want or it.price <= 0 or it.rare:
			continue
		if want != ItemData.Kind.MATERIAL and not OrderRules.orderable(state, it):
			continue
		all.append(it)
	all.sort_custom(func(a: ItemData, b: ItemData) -> bool:
		return a.price < b.price if a.price != b.price else String(a.id) < String(b.id))
	if all.size() < 3:
		return all
	var third: int = int(ceil(all.size() / 3.0))
	match tier:
		"good":
			return all.slice(third, mini(all.size(), third * 2))
		"rare":
			return all.slice(all.size() - third)
	return all.slice(0, third)


## Same kind and id added together, in order.
static func _merge(got: Array) -> Array:
	var out: Array = []
	for g: Array in got:
		var found: bool = false
		for o: Array in out:
			if o[0] == g[0] and o[1] == g[1]:
				o[2] = int(o[2]) + int(g[2])
				found = true
		if not found:
			out.append(g.duplicate())
	return out
