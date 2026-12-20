class_name ImportRequests
extends RefCounted
## Polish-05 §3 (D1251): the Import shop's customer requests. Once the port is repaired and an Import shop stands,
## requests come by themselves, now and then (tick):
## - at most WINDOW_MOST in any WINDOW seconds (48 real minutes) and at most OPEN_MOST open at once;
## - each asks for 1–3 imported goods (SeaTrade.import_goods), with a deadline one game day away (DEADLINE);
## - **fair rule**: a good is asked only when the storehouse has it or its partner's trade ship docks before the
##   deadline (the request names that ship: `ships`);
## - the player can't refuse one. Delivered in time: its value in coins, tips (kokorozuke) and a heart with that
##   customer. Missed: the player pays back PAYBACK (30%) of its value and loses a heart with them, once; the
##   market mood drops (MarketMood "import_request_missed").
## Saved in GameState.sea: {requests: [{id, who, goods: {item: n}, value, made, due, ships: {item: unix}}], made_at: [unix],
## next_at, req_n}.  Requests: deliver_import_request {id}.

const WINDOW: int = 2880
const WINDOW_MOST: int = 5
const OPEN_MOST: int = 5
const DEADLINE: int = 1440
const PAYBACK: float = 0.3
## Seconds between one request and the chance of the next.
const GAP_MIN: int = 240
const GAP_MAX: int = 720
## A request's value: its goods at their price × PAY (a premium: they're wanted).
const PAY: float = 1.4
const TIP_MIN: int = 1
const TIP_MAX: int = 3

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	backend.register(&"deliver_import_request", Callable(self, "_deliver_import_request"))
	backend.register(&"import_debug_request", Callable(self, "_import_debug_request"))


static func _s(state: GameState) -> Dictionary:
	for k: String in ["requests", "made_at"]:
		if not state.sea.has(k):
			state.sea[k] = []
	return state.sea


static func active(state: GameState) -> bool:
	return SeaTrade.port_ready(state) and state.built_now("imported_goods") > 0


static func open_requests(state: GameState) -> Array:
	return _s(state).requests


## How many requests were made in the last WINDOW seconds.
static func made_lately(state: GameState) -> int:
	var since: int = state.now() - WINDOW
	return (_s(state).made_at as Array).filter(func(t: Variant) -> bool: return int(t) > since).size()


## The goods a request may ask now, each with when it can be had: {item: unix (now: in stock; later: its ship)}.
static func fair_goods(state: GameState) -> Dictionary:
	var out: Dictionary = {}
	for id: String in SeaTrade.import_goods():
		var it: ItemData = state.items.get(StringName(id)) as ItemData
		if it == null:
			continue
		if state.count(StringName(id)) > 0:
			out[id] = state.now()
			continue
		var at: int = SeaTrade.next_dock_for(state, SeaTrade.seller_of(id), DEADLINE - 60)
		if at >= 0:
			out[id] = at
	return out


## Makes a request now if one may come ({} none).
static func make_one(state: GameState, force: bool = false) -> Dictionary:
	if not active(state) or open_requests(state).size() >= OPEN_MOST or made_lately(state) >= WINDOW_MOST:
		return {}
	if not force and state.now() < int(state.sea.get("next_at", 0)):
		return {}
	var fair: Dictionary = fair_goods(state)
	if fair.is_empty():
		return {}
	var n_req: int = int(state.sea.get("req_n", 0)) + 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("import_req" + str(n_req) + str(state.now() / 60))
	var pool: Array = fair.keys()
	var goods: Dictionary = {}
	var ships: Dictionary = {}
	var value: int = 0
	for i: int in rng.randi_range(1, mini(3, pool.size())):
		var id: String = pool.pop_at(rng.randi() % pool.size())
		var it: ItemData = state.items.get(StringName(id)) as ItemData
		var n: int = clampi(roundi(240.0 / maxf(10.0, float(it.price))), 1, 8)
		var have: int = state.count(StringName(id))
		if int(fair[id]) <= state.now() and have < n:  # (in stock now and no ship before the deadline: what there is)
			var ship_at: int = SeaTrade.next_dock_for(state, SeaTrade.seller_of(id), DEADLINE - 60)
			if ship_at < 0:
				n = maxi(1, have)
			else:
				ships[id] = ship_at
		elif int(fair[id]) > state.now():
			ships[id] = int(fair[id])
		goods[id] = n
		value += int(round(it.price * n * PAY))
	state.sea["req_n"] = n_req
	var req: Dictionary = {"id": n_req, "who": _customer(state, rng), "goods": goods, "value": value,
		"made": state.now(), "due": state.now() + DEADLINE, "ships": ships}
	(_s(state).requests as Array).append(req)
	(_s(state).made_at as Array).append(state.now())
	state.sea["made_at"] = (state.sea.made_at as Array).filter(func(t: Variant) -> bool: return int(t) > state.now() - WINDOW)
	state.sea["next_at"] = state.now() + rng.randi_range(GAP_MIN, GAP_MAX)
	state.record(&"import_request")
	return req


## Who asks: a customer the player has talked with, or a resident; "" a passer-by.
static func _customer(state: GameState, rng: RandomNumberGenerator) -> String:
	var known: Array = []
	for k: Variant in state.lifetime:
		if String(k).begins_with("talked_"):
			known.append(String(k).trim_prefix("talked_"))
	known.append_array(state.residents)
	return String(known[rng.randi() % known.size()]) if not known.is_empty() else ""


## The time's work: missed requests settled (payback, a heart), a new one maybe. Returns {made, missed: [ids]}.
static func tick(state: GameState) -> Dictionary:
	var missed: Array = []
	for e: Variant in open_requests(state).duplicate():
		var req: Dictionary = e
		if state.now() > int(req.due):
			_miss(state, req)
			missed.append(int(req.id))
	var made: Dictionary = make_one(state)
	if not missed.is_empty() or not made.is_empty():
		state.notify()
	return {"made": made, "missed": missed}


static func payback(req: Dictionary) -> int:
	return int(round(int(req.value) * PAYBACK))


static func _miss(state: GameState, req: Dictionary) -> void:
	(_s(state).requests as Array).erase(req)
	var pay: int = mini(state.coins, payback(req))  # (never below nothing)
	state.coins -= pay
	state.spend("import_payback", pay)
	var who := String(req.who)
	if not who.is_empty() and not MarketRules.hearts_full(state, who):
		state.hearts[who] = maxi(0, int(state.hearts.get(who, 0)) - 1)
	state.tally("import_missed")
	state.record(&"import_request_missed")


func _deliver_import_request(r: BackendRequest) -> BackendResult:
	var id: int = int(r.payload.get("id", -1))
	var req: Dictionary = {}
	for e: Variant in open_requests(game):
		if int((e as Dictionary).id) == id:
			req = e
	if req.is_empty():
		return BackendResult.refuse("", &"bad_request")
	if game.now() > int(req.due):
		return BackendResult.refuse("", &"too_late")
	for item: Variant in req.goods:
		if game.count(StringName(String(item))) < int(req.goods[item]):
			return BackendResult.refuse("", &"missing_ingredients")
	for item: Variant in req.goods:
		game.add_item(StringName(String(item)), -int(req.goods[item]))
	(_s(game).requests as Array).erase(req)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("import_tip" + str(id))
	var tip: int = roundi(rng.randi_range(TIP_MIN, TIP_MAX) * MarketMood.effect(game, "tips"))
	game.coins += int(req.value)
	game.kokorozuke += tip
	game.earn("import_shop", int(req.value), tip)
	game.add_xp(10 + int(req.value) / 100)
	var who := String(req.who)
	var hearts: int = 0
	if not who.is_empty():
		if MarketRules.hearts_full(game, who):
			hearts = MarketRules.HEARTS_FULL
		else:
			hearts = mini(MarketRules.HEARTS_FULL, int(game.hearts.get(who, 0)) + 1)
			game.hearts[who] = hearts
	game.record(&"import_request_done")
	game.notify()
	return BackendResult.accept("", {"coins": int(req.value), "kokoro": tip, "who": who, "hearts": hearts})


## Debug: a request now, whatever the window's count says.
func _import_debug_request(_r: BackendRequest) -> BackendResult:
	game.sea["made_at"] = []
	var req: Dictionary = make_one(game, true)
	return BackendResult.accept("", req) if not req.is_empty() else BackendResult.refuse("", &"not_ready")
