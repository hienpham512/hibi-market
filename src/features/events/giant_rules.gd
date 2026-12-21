class_name GiantRules
extends RefCounted
## The giant spirits, rules side (docs/events.md Phase 2; D1126). Every change is a request with a validated result
## (architecture rule 6); the game (GiantEvent) shows what was accepted.
##   giant_plan {}               tonight's seeded plan: which giant (its conditions met; the fallback otherwise), its
##                               arrival window, its strength (calm, normal, strong); from Town level 3 (D1182)
##   giant_come {}               the giant arrives (in its window, one at a time): the visit starts
##   giant_end {items, how}      one batch for the whole visit (the request's rule): every liked item thrown is taken
##                               from the storehouse; how "full" (its meter filled: the reward), "rampage" (it sat in
##                               the middle unfed: a capped loss from the stalls, never rare goods or the storehouse),
##                               "left" (the player went away: no reward, no loss)
##   giant_tidy {}               a visit left from another session (the game was closed): it ends, nothing lost
##   giant_freeze {store}        D1128: Yuki-nyūdō passed this stall: frozen a while (it sells slowly until it thaws)
##   giant_smash {store}         D1139: a hungry giant smashed this building (its cap a night; never a safe one)
##   giant_repair {store}        D1139: a smashed building repaired (coins, planks, nails by its level): it works again
##   giant_bell {}               D1131: the temple bell rung (a temple standing, its cooldown over): a strong push
##   giant_end {how: "defended"} D1131: a calm night in a town defended against this giant: it bows and goes, a small
##                               reward
## State: GameState.giant (the visit now, {} none), GameState.giant_night (tonight's plan).

const DIR: String = "res://data/events/giants"
const DEFENCE_DIR: String = "res://data/events/defences"
const STRENGTHS: Array[String] = ["calm", "normal", "strong"]
## How a night's strength is shown (D1134: "normal" alone is an id other texts use, left untranslated).
const STRENGTH_WORDS: Array[String] = ["Calm night", "Normal night", "Strong night"]  # i18n

var game: GameState
static var _giants: Dictionary = {}
static var _defences: Dictionary = {}  # (D1131: piece id -> DefenceData)


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"giant_plan", &"giant_come", &"giant_end", &"giant_tidy", &"giant_freeze", &"giant_bell",
			&"giant_smash", &"giant_smash_start", &"giant_repair", &"shrine_upgrade", &"giant_debug_items", &"giant_debug_time_up", &"festival_claim", &"giant_pause", &"giant_resume", &"giant_debug_festival"]:
		backend.register(action, Callable(self, "_" + String(action)))


## Every GiantData by id (data/events/giants/*.tres).
static func giants() -> Dictionary:
	if _giants.is_empty():
		for file: String in ResourceLoader.list_directory(DIR):
			if file.contains(".tres"):
				var g := load(DIR.path_join(file.trim_suffix(".remap"))) as GiantData
				if g != null:
					_giants[String(g.id)] = g
	return _giants


static func giant_of(id: String) -> GiantData:
	return giants().get(id) as GiantData


## The liked items a giant asks for now: those in season (an item out of season is never asked for), id -> fill.
static func liked_now(state: GameState, g: GiantData) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in g.liked:
		var it: ItemData = state.items.get(StringName(String(k))) as ItemData
		if it != null and OrderRules.in_season(state, it) and feeds_giant(state, it):
			out[String(k)] = float(g.liked[k])
	return out


## D1207 (the owner: "giants are fed only crops and the trees' products"): a crop, a fruit, or what a tree gives.
static func feeds_giant(state: GameState, it: ItemData) -> bool:
	if it.kind == ItemData.Kind.CROP or it.kind == ItemData.Kind.FRUIT:
		return true
	for t: TreeData in state.tree_types.values():
		if t.fruit == it.id or t.also == it.id:
			return true
	return false


## How much one of `id` fills a giant's meter (favourites more).
static func fill_of(g: GiantData, id: String) -> float:
	return float(g.liked.get(id, 0.0)) * (g.favourite_bonus if g.favourites.has(id) else 1.0)


## Tonight's plan, if it is for today ({} none).
static func tonight(state: GameState) -> Dictionary:
	var plan: Dictionary = state.giant_night
	if plan.is_empty() or int(plan.get("day", -1)) != MarketRules.game_day(state.now()):
		return {}
	return plan


## The giant's meter tonight (its hunger scaled by the night's strength).
static func need_of(g: GiantData, strength: int) -> float:
	var scale: Vector3 = ThiefRules.config().giant_strength_scale
	return g.hunger * [scale.x, scale.y, scale.z][clampi(strength, 0, 2)]


## A giant's conditions at a time: its seasons, weathers, the sea, the full moon, once a season.
static func fits(state: GameState, g: GiantData, at: int) -> bool:
	if not g.seasons.is_empty() and not g.seasons.has(Weather.season_of(at)):
		return false
	if not g.weathers.is_empty():
		var kind: int = int(Weather.draw(at)[0])
		if not g.weathers.has(String(Weather.Kind.keys()[kind])):
			return false
	if g.needs_sea and not state.waters_open.has("sea"):
		return false
	if g.full_moon and not MarketRules.full_moon(MarketRules.game_day(at)):  # (D1128: Bakekujira, full moons only)
		return false
	if g.once_a_season and state.lifetime.has("giant_season_%s_%s" % [String(g.id), Weather.season_of(at)]):
		return false
	return true


## D1190: the nights of a week; each giant once in them.
const WEEK: int = 7


## D1190: the town's week of giants: every giant it can have, in an order seeded by the town (the same week after
## week, so a giant is a week from its last visit).
static func week_order(state: GameState) -> Array[GiantData]:
	var ids: Array = giants().keys()
	ids.sort()
	var out: Array[GiantData] = []
	for k: Variant in ids:
		var g: GiantData = giants()[k]
		if g.weight <= 0.0 or (g.needs_sea and not state.waters_open.has("sea")):
			continue
		out.append(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("giant_week:%s" % state.town_name)
	for i: int in range(out.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: GiantData = out[i]
		out[i] = out[j]
		out[j] = t
	return out.slice(0, WEEK)


## D1134: a night's plan, the same whenever it is asked (seeded by the day: the forecast shows it days ahead, and the
## night keeps it): {day, giant, from, to, strength}; {} none (no giant at all).
static func plan_for(state: GameState, day: int) -> Dictionary:
	var cfg: EventsConfig = ThiefRules.config()
	# (D1283, the owner: "the first night of the level, don't let the giant out: wait till the next night"): no giant on
	# the game day the giants' level was reached; the next night is the first
	var reached: int = int(state.lifetime.get("level_day_%d" % cfg.giant_level, 0)) - 1
	if reached >= 0 and day <= reached:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("giant:%d:%s" % [day, state.town_name])
	var start: int = MarketRules.day_start(day)
	# (D1138: any time of the night, at random: the evening's hours or the small hours of this game day, by their length)
	var eve: float = cfg.giant_start_hours.y - cfg.giant_start_hours.x
	var early: float = cfg.giant_early_hours.y - cfg.giant_early_hours.x
	var pick: float = rng.randf() * (eve + early)
	var hour: float = cfg.giant_start_hours.x + pick if pick < eve else cfg.giant_early_hours.x + (pick - eve)
	var from: int = start + int(hour * 60.0)
	var to: int = from + int(cfg.giant_window_hours * 60.0)
	# D1190 (the owner: "don't let a giant come twice within 7 days; a few giants never come"): each giant had its own
	# season, weather or moon (Mikoshi only on cloudy autumn nights, Yuki on snowy winter ones, Bakekujira on full
	# moons…), so most nights fell back to Daidarabotchi. Now a week of WEEK nights: each giant the town can have (the
	# sea open for Umibōzu) once, in an order of the town's own, the rest quiet nights; the same giant comes back only
	# a week later.
	# polish-05 §1, D1303 (the island's Lantern Shrine): relit (stage 2), a full-moon night is the Lantern Festival: the
	# giants come in peace, no visit to feed or fend off, a festival reward instead
	if lantern_festival_on(state, day):
		return {"day": day, "giant": "", "from": from, "to": to, "strength": 0, "festival": true}
	var order: Array[GiantData] = week_order(state)
	var slot: int = posmod(day, WEEK)
	var chosen: GiantData = order[slot] if slot < order.size() else null
	# (D1303: the stone tower rebuilt (stage 1): calm nights more common, one giant night in four stays quiet)
	if chosen != null and IslandRules.restored(state, "lantern_tower") and rng.randf() < CALM_TOWER:
		chosen = null
	if chosen == null:  # (a quiet night: no giant; the plan says so, so the night isn't asked again)
		return {"day": day, "giant": "", "from": from, "to": to, "strength": 0}
	var w: Vector3 = cfg.giant_strength_weights
	if IslandRules.restored(state, "lantern_flame"):  # (D1303: strong giant nights become rare)
		w.z *= STRONG_AFTER_FLAME
	var s_roll: float = rng.randf() * (w.x + w.y + w.z)
	var strength: int = 0 if s_roll < w.x else (1 if s_roll < w.x + w.y else 2)
	return {"day": day, "giant": String(chosen.id), "from": from, "to": to, "strength": strength}


## D1303: the Lantern Shrine's effects on the giants' nights.
const CALM_TOWER: float = 0.25
const STRONG_AFTER_FLAME: float = 0.2
## The Lantern Festival's reward, once each festival night: coins, kokorozuke, the market's mood (+10, "festival").
const FESTIVAL_COINS: int = 3000
const FESTIVAL_KOKORO: int = 30


## Whether this game day's night is the Lantern Festival: the flame relit and a full moon.
static func lantern_festival_on(state: GameState, day: int) -> bool:
	return IslandRules.restored(state, "lantern_flame") and MarketRules.full_moon(day)


## The festival is on now: tonight's plan says so and its night has begun.
static func festival_now(state: GameState) -> bool:
	var plan: Dictionary = tonight(state)
	return bool(plan.get("festival", false)) and state.now() >= int(plan.get("from", 0))


func _festival_claim(_r: BackendRequest) -> BackendResult:
	var plan: Dictionary = tonight(game)
	if not festival_now(game):
		return BackendResult.refuse("", &"not_ready")
	if bool(plan.get("festival_claimed", false)):
		return BackendResult.refuse("", &"already_claimed")
	game.giant_night["festival_claimed"] = true
	game.coins += FESTIVAL_COINS
	game.kokorozuke += FESTIVAL_KOKORO
	game.earn("festival", FESTIVAL_COINS, FESTIVAL_KOKORO)
	game.record(&"festival")  # (the mood: +10)
	game.notify()
	return BackendResult.accept("", {"coins": FESTIVAL_COINS, "kokoro": FESTIVAL_KOKORO})


func _giant_plan(_r: BackendRequest) -> BackendResult:
	var cfg: EventsConfig = ThiefRules.config()
	if game.level < cfg.giant_level:
		return BackendResult.refuse("", &"locked")
	var day: int = MarketRules.game_day(game.now())
	if int(game.giant_night.get("day", -1)) == day:
		return BackendResult.accept("", game.giant_night.duplicate(true))
	var plan: Dictionary = plan_for(game, day)
	if plan.is_empty():
		return BackendResult.refuse("", &"not_ready")
	game.giant_night = plan
	return BackendResult.accept("", game.giant_night.duplicate(true))


func _giant_come(_r: BackendRequest) -> BackendResult:
	var plan: Dictionary = tonight(game)
	if plan.is_empty() or not game.giant.is_empty():
		return BackendResult.refuse("", &"busy" if not game.giant.is_empty() else &"not_ready")
	if game.now() < int(plan.from) or game.now() > int(plan.to) or bool(plan.get("came", false)):
		return BackendResult.refuse("", &"not_ready")
	var g: GiantData = giant_of(String(plan.giant))
	if g == null:
		return BackendResult.refuse("", &"bad_request")
	plan["came"] = true
	var cfg2: EventsConfig = ThiefRules.config()
	var ts: Vector3 = cfg2.giant_time_scale
	var limit: int = int(round(cfg2.giant_time_limit * [ts.x, ts.y, ts.z][clampi(int(plan.strength), 0, 2)]))
	game.giant = {"giant": String(g.id), "since": game.now(), "strength": int(plan.strength),
		"need": need_of(g, int(plan.strength)), "until": game.now() + limit, "smashed": []}  # (D1139: its time)
	game.record(StringName("giant_met_" + String(g.id)))
	return BackendResult.accept("", game.giant.duplicate(true))


## D1355: the experience of a giant's night, by how it went (a share of what the player's level needs): fed in time,
## almost full, sent home by the defences.
const XP_SHARE: Dictionary = {"grand": 0.10, "fine": 0.05, "defended": 0.06}


## A share of the level's need as experience, in fives, at least 20.
static func event_xp(state: GameState, share: float) -> int:
	return maxi(20, int(round(state.xp_for(state.level) * share / 5.0)) * 5)


func _giant_end(r: BackendRequest) -> BackendResult:
	if game.giant.is_empty():
		return BackendResult.refuse("", &"bad_request")
	var g: GiantData = giant_of(String(game.giant.giant))
	var how := String(r.payload.get("how", "left"))
	if how == "rampage":  # (D1139: the old name of a visit that ran out of time)
		how = "timeout"
	var items: Dictionary = r.payload.get("items", {})
	var liked: Dictionary = liked_now(game, g)
	var meter: float = 0.0
	var fav: float = 0.0
	for k: Variant in items:  # (only liked items in season, only what the storehouse has)
		var id := String(k)
		var n: int = int(items[k])
		if n <= 0 or not liked.has(id) or game.count(StringName(id)) < n:
			return BackendResult.refuse("", &"bad_request")
		meter += fill_of(g, id) * n
		if g.favourites.has(id):
			fav += fill_of(g, id) * n
	var need: float = float(game.giant.need)
	var cfg: EventsConfig = ThiefRules.config()
	# (D1146: plain clicks on it count a little each, no more than giant_click_rate a second of its visit)
	var clicks: int = clampi(int(r.payload.get("clicks", 0)), 0, int((game.now() - int(game.giant.since) + 1) * cfg.giant_click_rate))
	meter += clicks * need * cfg.giant_click_share
	var until: int = int(game.giant.get("until", int(game.giant.since) + cfg.giant_time_limit))
	if not how in ["full", "timeout", "left", "defended"]:
		return BackendResult.refuse("", &"bad_request")
	if how == "full" and (meter < need or game.now() > until + 5):
		return BackendResult.refuse("", &"not_ready")  # (full, and in time)
	if how == "timeout" and game.now() < until - 3:
		return BackendResult.refuse("", &"not_ready")
	if how == "defended" and (int(game.giant.strength) != 0 or defence_score(game, g) < cfg.defended_score):
		return BackendResult.refuse("", &"not_ready")  # (D1131: calm nights only, defences it is weak to enough)
	var landed := String(r.payload.get("store", ""))
	if g.loss_landed and (game.stock.get(landed, {}) as Dictionary).is_empty():
		landed = ""  # (it landed on an empty stall: the usual fullest ones)
	for k: Variant in items:  # (what it ate: gone from the storehouse)
		game.add_item(StringName(String(k)), -int(items[k]))
	var share: float = meter / maxf(need, 0.001)
	var out: Dictionary = {"giant": String(g.id), "how": how, "meter": meter, "need": need, "share": share}
	var strength: int = int(game.giant.strength)
	match how:
		"full":  # (D1139: in time: the grand pack)
			out["pack"] = "grand"
			out["got"] = _pack_reward(g, "grand", strength, fav / maxf(meter, 0.001))
			game.record(StringName("giant_fed_" + String(g.id)))
			if g.once_a_season:
				game.record(StringName("giant_season_%s_%s" % [String(g.id), Weather.season_of(game.now())]))
		"timeout":  # (its time ran out: almost full, the fine pack; less, the normal one and its anger)
			out["pack"] = "fine" if share >= cfg.giant_almost else "normal"
			out["got"] = _pack_reward(g, String(out.pack), strength, fav / maxf(meter, 0.001))
			if share < cfg.giant_almost and not g.never_loss:
				out["lost"] = _rampage(g, landed if g.loss_landed else "")
				game.record(StringName("giant_rampage_" + String(g.id)))
			game.record(StringName("giant_timeout_" + String(g.id)))
		"defended":  # (D1131: it bows and goes: the normal pack)
			out["pack"] = "normal"
			out["got"] = _pack_reward(g, "normal", 0, 0.0)
			game.record(StringName("giant_defended_" + String(g.id)))
	# (D1136: its collection page: the strongest night met, the goods it was given)
	var best_key: String = "giant_strongest_" + String(g.id)
	game.lifetime[best_key] = maxi(int(game.lifetime.get(best_key, -1)), strength)
	for k: Variant in items:
		var given_key: String = "giant_given_%s_%s" % [String(g.id), String(k)]
		game.lifetime[given_key] = int(game.lifetime.get(given_key, 0)) + int(items[k])
	if int(game.giant.get("bell_at", -1)) >= 0:
		game.record(StringName("giant_pushed_" + String(g.id)))
	# D1355 (the owner: "defeating the thief and the giant gives XP too"): a share of what the player's level needs
	var xp_share: float = float(XP_SHARE.get(String(out.get("pack", "")) if how != "defended" else "defended", 0.0))
	if how == "timeout" and String(out.get("pack", "")) == "normal":
		xp_share = 0.0  # (still hungry: no win)
	if xp_share > 0.0:
		out["xp"] = event_xp(game, xp_share)
		game.add_xp(int(out.xp))
	if how == "left":
		_reopen_night()  # (D1195)
	game.giant = {}
	game.notify()
	return BackendResult.accept("", out)


## D1139: a reward pack by how it went (grand: in time; fine: almost; normal: not): money as the day's packs give it
## (less), and the giant's own gifts (rolls by the pack, more for a strong night and for favourites).
func _pack_reward(g: GiantData, pack: String, strength: int, fav_share: float) -> Array:
	var k: int = {"normal": 1, "fine": 2, "grand": 3}.get(pack, 1)
	var scale: Vector3 = ThiefRules.config().giant_strength_scale
	var times: float = [scale.x, scale.y, scale.z][clampi(strength, 0, 2)]
	var lv: int = maxi(game.level, 1)
	# (D1195, the owner: "the giant's reward is too small, add more"): about 2.5 times the money (was 300 + 30 a level,
	# and 10 / 25 / 60 kokorozuke) and twice the goods
	var coins: int = int(round((750 + lv * 80) * k * times))
	var kokoro: int = int(round([0, 25, 60, 150][k] * times))
	game.coins += coins
	game.fox += kokoro
	game.earn("giants", coins, kokoro)
	var got: Array = [["coins", "coins", coins]]
	if kokoro > 0:
		got.append(["kokorozuke", "kokorozuke", kokoro])
	var rolls: int = 1
	match pack:
		"fine":
			rolls = g.reward_rolls
		"grand":
			rolls = g.reward_rolls + 1 + (1 if fav_share >= 0.5 else 0) + (1 if strength == 2 else 0)
	got.append_array(_reward(g, strength, 0.0, rolls * 2, 0.6 if pack == "normal" else 1.0))  # (D1195: twice the rolls)
	return ThiefRules._merge(got)


## D1307: the player left the market mid-visit: its time stops (paused_at) until they are back.
func _giant_pause(_r: BackendRequest) -> BackendResult:
	if game.giant.is_empty():
		return BackendResult.refuse("", &"bad_request")
	if not game.giant.has("paused_at"):
		game.giant["paused_at"] = game.now()
	return _ok_empty()


## D1307: back at the market: the time away is added to its time; everything else is as it was.
func _giant_resume(_r: BackendRequest) -> BackendResult:
	if game.giant.is_empty() or not game.giant.has("paused_at"):
		return BackendResult.refuse("", &"bad_request")
	var away: int = maxi(0, game.now() - int(game.giant.paused_at))
	game.giant["until"] = int(game.giant.get("until", game.now())) + away
	var bells: Dictionary = game.giant.get("bells", {})
	for uid: Variant in bells:  # (the bells' rests wait too)
		bells[uid] = int(bells[uid]) + away
	game.giant.erase("paused_at")
	return _ok_empty()


func _giant_tidy(_r: BackendRequest) -> BackendResult:
	if game.giant.is_empty():
		return BackendResult.refuse("", &"bad_request")
	game.giant = {}  # (no offline losses)
	_reopen_night()
	game.notify()
	return _ok_empty()


## D1195 (the owner: "the giant was coming; I went to the market and didn't see it"): a visit that ended with nothing
## decided (the player left the market, or the game was closed mid-visit) leaves the night open: while its window lasts
## the giant comes again when the player is at the market.
func _reopen_night() -> void:
	var plan: Dictionary = tonight(game)
	if not plan.is_empty() and game.now() < int(plan.get("to", 0)):
		plan["came"] = false


func _giant_freeze(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	if game.giant.is_empty() or not game.stock.has(store):
		return BackendResult.refuse("", &"bad_request")
	var g: GiantData = giant_of(String(game.giant.giant))
	if g == null or g.freeze_seconds <= 0:
		return BackendResult.refuse("", &"bad_request")
	if warm(game, store):
		return BackendResult.refuse("", &"warm")  # (D1131: a brazier's warmth: no frost here)
	game.frozen[store] = game.now() + g.freeze_seconds
	return BackendResult.accept("", {"store": store, "until": int(game.frozen[store])})


## D1128: a stall Yuki-nyūdō froze, still frozen.
static func frozen_now(state: GameState, store: String) -> bool:
	return int(state.frozen.get(store, 0)) > state.now() and not warm(state, store)  # (D1131: a brazier thaws it)


func _giant_bell(r: BackendRequest) -> BackendResult:
	# (D1152: rung at a shrine or the temple ("at", its uid), standing and not smashed; "" any, for older callers)
	var at := String(r.payload.get("at", ""))
	var standing: bool = false
	for e: Dictionary in placed_defences(game):
		if (e.def as DefenceData).bell and (at.is_empty() or String(e.uid) == at):
			standing = true
	if game.giant.is_empty() or not standing:
		return BackendResult.refuse("", &"bad_request")
	var g: GiantData = giant_of(String(game.giant.giant))
	if g != null and g.never_loss:
		return BackendResult.refuse("", &"not_ready")  # (Bakekujira is never pushed)
	var cfg: EventsConfig = ThiefRules.config()
	# (D1171, the owner: "each shrine rings on its own cooldown, not one for all")
	var bells: Dictionary = game.giant.get("bells", {})
	if game.now() < int(bells.get(at, -cfg.bell_cooldown)) + cfg.bell_cooldown:
		return BackendResult.refuse("", &"cooldown")
	bells[at] = game.now()
	game.giant["bells"] = bells
	game.giant["bell_at"] = game.now()
	game.giant["smashing"] = {}  # (D1376: its countdown at a building reset: it must walk back and start again)
	return BackendResult.accept("", {"push": cfg.bell_push, "stun": cfg.bell_stun, "next": game.now() + cfg.bell_cooldown})


# --- D1131: the defences ---------------------------------------------------------------------------------------------

## Every defence kind by the pieces that are it (data/events/defences/*.tres).
static func defence_of_piece(piece_id: String) -> DefenceData:
	if _defences.is_empty():
		for file: String in ResourceLoader.list_directory(DEFENCE_DIR):
			if file.contains(".tres"):
				var d := load(DEFENCE_DIR.path_join(file.trim_suffix(".remap"))) as DefenceData
				if d != null:
					for pid: String in d.pieces:
						_defences[pid] = d
	return _defences.get(piece_id) as DefenceData


## A placed piece's middle in the world (metres, x and z).
static func piece_world(d: Dictionary) -> Vector2:
	var size := Vector2.ONE
	var data: BuildPieceData = MarketGrid.piece_data(StringName(String(d.get("id", ""))))
	if data != null:
		size = Vector2(data.size)
		if int(d.get("turn", 0)) % 2 == 1:
			size = Vector2(size.y, size.x)
	return MarketGrid.ORIGIN + (Vector2(float(d.get("x", 0)), float(d.get("z", 0))) + size * 0.5) * MarketGrid.CELL


## The defences standing in the market (built, not blueprints): [{uid, def: DefenceData, at: Vector2}].
static func placed_defences(state: GameState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Variant in state.market_pieces:
		var d: Dictionary = p
		if bool(d.get("bp", false)) or state.damaged.has(String(d.get("uid", ""))):
			continue  # (D1148: a smashed shrine or temple keeps nothing out until repaired)
		var def: DefenceData = defence_of_piece(String(d.get("id", "")))
		if def != null:
			var uid := String(d.get("uid", ""))
			var lv: int = guardian_level(state, uid) if def.guardian else 1
			out.append({"uid": uid, "def": def, "at": piece_world(d), "level": lv, "radius": defence_radius(def, d, lv)})
	return out


## D1163: a guardian's level (1 to 3; GameState.shrine_levels).
static func guardian_level(state: GameState, uid: String) -> int:
	return clampi(int(state.shrine_levels.get(uid, 1)), 1, 3)


## D1163: a defence's reach: a guardian's from its size (half its footprint plus its own radius) and its level; the
## others their own radius.
static func defence_radius(def: DefenceData, piece: Dictionary, level: int) -> float:
	if not def.guardian:
		return def.radius
	var data: BuildPieceData = MarketGrid.piece_data(StringName(String(piece.get("id", ""))))
	var half: float = float(maxi(data.size.x, data.size.y)) * MarketGrid.CELL * 0.5 if data != null else 1.0
	return (half + def.radius) * def.level_radius[clampi(level, 1, 3) - 1]


## D1163: the highest guardian level whose circle holds this building (0: none).
static func protection_level(state: GameState, store: String) -> int:
	var at: Variant = _store_at(state, store)
	if at == null:
		return 0
	var best: int = 0
	for e: Dictionary in placed_defences(state):
		if (e.def as DefenceData).guardian and (e.at as Vector2).distance_to(at) <= float(e.radius) + _store_half(state, store):
			best = maxi(best, int(e.level))  # (D1174: touching the ring is enough)
	return best


## D1163: the hits it takes to smash a building (1 unguarded; a guardian's level_hits; 0: it can't be smashed).
static func hits_needed(state: GameState, store: String) -> int:
	var lv: int = protection_level(state, store)
	if lv <= 0:
		return 1
	var best: int = 1
	for e: Dictionary in placed_defences(state):
		var def: DefenceData = e.def
		var at: Variant = _store_at(state, store)
		if def.guardian and int(e.level) == lv and at != null and (e.at as Vector2).distance_to(at) <= float(e.radius) + _store_half(state, store):
			var h: int = def.level_hits[lv - 1]
			if h <= 0:
				return 0
			best = maxi(best, h)
	return best


## How well the town is defended against a giant: the defences it is weak to (each counts once, at most 6).
static func defence_score(state: GameState, g: GiantData) -> int:
	var n: int = 0
	for e: Dictionary in placed_defences(state):
		if g.weaknesses.has(String((e.def as DefenceData).kind)):
			n += 1
	return mini(n, 6)


## D1174 (the owner: "a building only needs to touch the ring"): half a building's width (metres), to reach a circle.
static func _store_half(state: GameState, store: String) -> float:
	for p: Variant in state.market_pieces:
		if String((p as Dictionary).get("uid", "")) == store:
			var data: BuildPieceData = MarketGrid.piece_data(StringName(String((p as Dictionary).get("id", ""))))
			if data != null:
				return float(maxi(data.size.x, data.size.y)) * MarketGrid.CELL * 0.5
	return 0.0


static func _store_at(state: GameState, store: String) -> Variant:
	for p: Variant in state.market_pieces:
		if String((p as Dictionary).get("uid", "")) == store:
			return piece_world(p)
	return null


## A stall inside a shrine's, a temple's or a rope gate's circle: no giant takes from it.
static func safe(state: GameState, store: String) -> bool:
	var at: Variant = _store_at(state, store)
	if at == null:
		return false
	for e: Dictionary in placed_defences(state):
		var def: DefenceData = e.def
		if (def.keep_out or def.guardian) and (e.at as Vector2).distance_to(at) <= float(e.radius) + _store_half(state, store):
			return true  # (D1163: the goods on its shelves are safe in a guardian's circle)
	return false


## A stall in a brazier's warmth: it never freezes.
static func warm(state: GameState, store: String) -> bool:
	var at: Variant = _store_at(state, store)
	if at == null:
		return false
	for e: Dictionary in placed_defences(state):
		var def: DefenceData = e.def
		if def.thaw and (e.at as Vector2).distance_to(at) <= float(e.radius):
			return true
	return false


static func has_bell(state: GameState) -> bool:
	for e: Dictionary in placed_defences(state):
		if (e.def as DefenceData).bell:
			return true
	return false


## The watchtowers' share: [earlier warning (game minutes, at most 60), farther arrival (metres, at most 24)].
static func watch(state: GameState) -> Vector2:
	var w := Vector2.ZERO
	for e: Dictionary in placed_defences(state):
		var def: DefenceData = e.def
		w += Vector2(def.warn_minutes, def.spawn_farther)
	return Vector2(minf(w.x, 60.0), minf(w.y, 24.0))


## D1148 (the owner: "the giant keeps destroying every shop, building, service, house, everything"): what a giant can
## smash: every building on a lot (shops, restaurants, homes) and every service (the bansho, guard posts, the bath
## house, the inn, the land office, the pharmacy, the school, the ship office, the town hall, the shrines, the temple).
static func smashable(state: GameState, uid: String) -> bool:
	if state.lots.has(uid):
		return true
	for p: Variant in state.market_pieces:
		var d: Dictionary = p
		if String(d.get("uid", "")) != uid or bool(d.get("bp", false)):
			continue
		var data: BuildPieceData = MarketGrid.piece_data(StringName(String(d.get("id", ""))))
		var def: DefenceData = defence_of_piece(String(d.get("id", "")))
		if def != null and def.guardian:
			return false  # (D1167, the owner: "the giant can't destroy the temple or a shrine")
		return data != null and data.category == BuildPieceData.Category.SERVICE
	return false


func _giant_smash(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	if game.giant.is_empty() or not smashable(game, store) or game.damaged.has(store):
		return BackendResult.refuse("", &"bad_request")
	var g: GiantData = giant_of(String(game.giant.giant))
	if g == null or g.never_loss or hits_needed(game, store) <= 0:
		return BackendResult.refuse("", &"not_ready")  # (Bakekujira never)
	# (D1169, the owner: "the countdown starts when it reaches the building": smashed only when its countdown, begun
	# there (giant_smash_start), has run; its time up ("final"), the last smash is at once)
	var final: bool = bool(r.payload.get("final", false))
	var until: int = int(game.giant.get("until", int(game.giant.since) + ThiefRules.config().giant_time_limit))
	if final:
		if game.now() < until - 3:
			return BackendResult.refuse("", &"not_ready")
	else:
		var sm: Dictionary = game.giant.get("smashing", {})
		if String(sm.get("store", "")) != store or game.now() < int(sm.get("at", 0)) + int(sm.get("seconds", 0)) - 1:
			return BackendResult.refuse("", &"not_ready")
	game.giant["smashing"] = {}
	var smashed: Array = game.giant.get("smashed", [])  # (D1148: no limit a night: it keeps smashing while hungry)
	smashed.append(store)
	game.giant["smashed"] = smashed
	game.damaged[store] = {"by": String(g.id), "at": game.now()}
	game.record(&"giant_smashed")
	game.notify()
	return BackendResult.accept("", {"store": store, "smashed": true})


## D1169: the giant has reached a building and starts on it: its countdown (smash_seconds) from now.
func _giant_smash_start(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	if game.giant.is_empty() or not smashable(game, store) or game.damaged.has(store):
		return BackendResult.refuse("", &"bad_request")
	var g: GiantData = giant_of(String(game.giant.giant))
	if g == null or g.never_loss or hits_needed(game, store) <= 0:  # (D1177: a level-3 circle: untouchable)
		return BackendResult.refuse("", &"not_ready")
	var secs: int = smash_seconds(game, store)
	game.giant["smashing"] = {"store": store, "at": game.now(), "seconds": secs}
	return BackendResult.accept("", {"store": store, "seconds": secs, "at": game.now()})


## D1169: how long a building holds once the giant is at it: giant_smash_seconds, times its guardian's level_hits
## (2 / 3: the owner's "3 times"; level 3 none, D1177) inside a shrine's or the temple's circle.
static func smash_seconds(state: GameState, store: String) -> int:
	return ThiefRules.config().giant_smash_seconds * maxi(1, hits_needed(state, store))


## D1163: a shrine or the temple a level up (2, then 3): its coins and goods; its circle grows, the giant slows more,
## buildings in it take more hits (level 3: none smashed).
func _shrine_upgrade(r: BackendRequest) -> BackendResult:
	var uid := String(r.payload.get("uid", ""))
	var def: DefenceData = null
	for e: Dictionary in placed_defences(game):
		if String(e.uid) == uid and (e.def as DefenceData).guardian:
			def = e.def
	if def == null:
		return BackendResult.refuse("", &"bad_request")
	var lv: int = guardian_level(game, uid)
	if lv >= 3:
		return BackendResult.refuse("", &"maxed")
	var coins: int = def.upgrade_coins[lv]
	var items: Dictionary = def.upgrade_items[lv]
	if game.coins < coins:
		return BackendResult.refuse("", &"not_enough_coins")
	for k: Variant in items:
		if game.count(StringName(String(k))) < int(items[k]):
			return BackendResult.refuse("", &"not_enough")
	game.coins -= coins
	game.spend("buildings", coins)
	for k2: Variant in items:
		game.add_item(StringName(String(k2)), -int(items[k2]))
	game.shrine_levels[uid] = lv + 1
	game.record(&"upgrade")  # (D1185: a shrine's or the temple's level counts as an upgrade, as a shop's)
	game.notify()
	return BackendResult.accept("", {"uid": uid, "level": lv + 1, "coins": coins, "items": items})


## D1139: what a smashed building's repair costs: coins, planks and nails by its level.
static func repair_cost(state: GameState, store: String) -> Dictionary:
	var cfg: EventsConfig = ThiefRules.config()
	var lv: int = maxi(1, state.building_level(&"market", StringName(store), 1))
	return {"coins": cfg.repair_coins * lv, "plank": cfg.repair_planks * lv, "nail": cfg.repair_nails * lv}


func _giant_repair(r: BackendRequest) -> BackendResult:
	var store := String(r.payload.get("store", ""))
	if not game.damaged.has(store):
		return BackendResult.refuse("", &"bad_request")
	var cost: Dictionary = repair_cost(game, store)
	if game.coins < int(cost.coins):
		return BackendResult.refuse("", &"not_enough_coins")
	for id: String in ["plank", "nail"]:
		if game.count(StringName(id)) < int(cost[id]):
			return BackendResult.refuse("", &"not_enough")
	game.coins -= int(cost.coins)
	game.spend("buildings", int(cost.coins))
	for id: String in ["plank", "nail"]:
		game.add_item(StringName(id), -int(cost[id]))
	game.damaged.erase(store)
	game.record(&"giant_repaired")
	game.notify()
	return BackendResult.accept("", cost)


## D1141 (the request's Debug: "add liked items to storage"): debug builds only, 20 of each good the giant likes now.
func _giant_debug_items(r: BackendRequest) -> BackendResult:
	if not OS.is_debug_build():
		return BackendResult.refuse("", &"bad_request")
	var g: GiantData = giant_of(String(r.payload.get("giant", "")))
	if g == null:
		return BackendResult.refuse("", &"bad_request")
	var got: Dictionary = {}
	for id: Variant in liked_now(game, g):
		game.add_item(StringName(String(id)), 20)
		got[String(id)] = 20
	game.notify()
	return BackendResult.accept("", {"items": got})


## D1141: debug builds only: the visiting giant's time is up now.
func _giant_debug_time_up(_r: BackendRequest) -> BackendResult:
	if not OS.is_debug_build() or game.giant.is_empty():
		return BackendResult.refuse("", &"bad_request")
	game.giant["until"] = game.now()
	return _ok_empty()


## D1310: debug builds only: tonight is the Lantern Festival, from now for 10 minutes (to see its scene).
func _giant_debug_festival(_r: BackendRequest) -> BackendResult:
	if not OS.is_debug_build() or not game.giant.is_empty():
		return BackendResult.refuse("", &"bad_request")
	game.giant_night = {"day": MarketRules.game_day(game.now()), "giant": "", "from": game.now(), "to": game.now() + 600,
		"strength": 0, "festival": true}
	return _ok_empty()


func _ok_empty() -> BackendResult:
	return BackendResult.accept("", {})


## The reward: its rolls (one more on a strong night, one more when favourites filled half its meter or more), the
## amounts scaled by the night's strength. Granted here; returned as [kind, id, n] (the reward card's way).
func _reward(g: GiantData, strength: int, fav_share: float, only_rolls: int = 0, times: float = 1.0) -> Array:
	var scale: Vector3 = ThiefRules.config().giant_strength_scale
	var k: float = [scale.x, scale.y, scale.z][clampi(strength, 0, 2)] * times
	var rolls: int = g.reward_rolls + (1 if strength == 2 else 0) + (1 if fav_share >= 0.5 else 0)
	if only_rolls > 0:
		rolls = only_rolls
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("giantgift:%s:%d" % [String(g.id), game.now()])
	var got: Array = []
	for _i: int in rolls:
		var e: Dictionary = _pick(g.rewards, rng)
		if e.is_empty():
			continue
		var n: int = maxi(1, int(round(rng.randi_range(int(e.get("min", 1)), int(e.get("max", 1))) * k)))
		match String(e.get("kind", "")):
			"coins":
				game.coins += n
				game.earn("giants", n)
				got.append(["coins", "coins", n])
			"kokorozuke":
				game.fox += n
				game.earn("giants", 0, n)
				got.append(["kokorozuke", "kokorozuke", n])
			"rare_seed":
				var crops: Array[ItemData] = RareSeeds.rare_crops(game)
				if crops.is_empty():
					continue
				var crop: ItemData = crops[rng.randi() % crops.size()]
				var id := String(crop.id)
				game.seeds[id] = int(game.seeds.get(id, 0)) + n
				game.rare_seeds[id] = int(game.rare_seeds.get(id, 0)) + n
				got.append(["seed", id, n])
			"item":
				var item_id := String(e.get("id", ""))
				if game.items.has(StringName(item_id)):
					game.add_item(StringName(item_id), n)
					got.append(["item", item_id, n])
	return ThiefRules._merge(got)


static func _pick(table: Array[Dictionary], rng: RandomNumberGenerator) -> Dictionary:
	var total: float = 0.0
	for e: Dictionary in table:
		total += float(e.get("weight", 1))
	var x: float = rng.randf() * total
	for e: Dictionary in table:
		x -= float(e.get("weight", 1))
		if x <= 0.0:
			return e
	return {}


## The failure: on the fullest stalls (at most loss_stalls), a share of each stall's goods (loss_share: 5–10%, at
## least one), taken from its biggest piles, never a rare good; the storehouse is never touched. Returns
## {store: {item: n}}.
func _rampage(g: GiantData, landed: String = "") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("giantloss:%s:%d" % [String(g.id), game.now()])
	var stores: Array = game.stock.keys().filter(func(k: Variant) -> bool:  # (D1131: never a stall in a safe circle)
		return not (game.stock[k] as Dictionary).is_empty() and not safe(game, String(k)))
	stores.sort_custom(func(a: Variant, b: Variant) -> bool:  # (D1128: its own family first: Umibōzu the fish stalls)
		var fa: bool = not g.loss_family.is_empty() and game.family_of(String(a)) == g.loss_family
		var fb: bool = not g.loss_family.is_empty() and game.family_of(String(b)) == g.loss_family
		if fa != fb:
			return fa
		return game.stock_total(StringName(String(a))) > game.stock_total(StringName(String(b))))
	if not landed.is_empty() and not safe(game, landed):  # (D1128: Ōgama eats from the stall it sat on, that one only)
		stores = [landed]
	var lost: Dictionary = {}
	for store: Variant in stores.slice(0, g.loss_stalls):
		var shelf: Dictionary = game.stock[store]
		var total: int = 0
		var piles: Array = []
		for k: Variant in shelf:
			var it: ItemData = game.items.get(StringName(String(k))) as ItemData
			if it != null and not it.rare:
				total += int(shelf[k])
				piles.append(String(k))
		if piles.is_empty():
			continue
		var budget: int = maxi(1, int(floor(total * rng.randf_range(g.loss_share.x, g.loss_share.y))))
		var gone: Dictionary = {}
		while budget > 0:
			piles.sort_custom(func(a: String, b: String) -> bool: return int(shelf.get(a, 0)) > int(shelf.get(b, 0)))
			var top: String = piles[0]
			if int(shelf.get(top, 0)) <= 0:
				break
			shelf[top] = int(shelf[top]) - 1
			gone[top] = int(gone.get(top, 0)) + 1
			if int(shelf[top]) <= 0:
				shelf.erase(top)
				piles.erase(top)
				if piles.is_empty():
					break
			budget -= 1
		if not gone.is_empty():
			lost[String(store)] = gone
	return lost
