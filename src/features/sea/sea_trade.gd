class_name SeaTrade
extends RefCounted
## Polish-05 §3–§4 (D1250–D1253): the sea's trade, opened at Town level 9 with the first sea water.
## - **The port** comes as a ruin with the sea: repaired once (PORT_COST) it lets the trade ship and the liner dock.
## - **The trade ship** (Ships' cargo and trader ships, on one schedule: SHIP_CYCLE, docked for one game day) sails
##   for one partner a visit, in turn (data/sea/partners): its export contract (3–6 crates of 30–150 of one good the
##   partner wants, Ships.crates) and its cargo (the partner's goods, Ships.trader_stock). A full contract raises
##   the partner's friendship: bigger bonuses, rarer imports.
## - **Pre-orders**: goods of a partner ordered (and paid) now, delivered to the storehouse when its ship next docks.
## - **The tourist liner** (the luxury ship already at sea, polish-04 #27): docks every LINER_CYCLE for half a game
##   day with tourists (their number by the market mood); while it is in port more customers come, spend more
##   and tip more. From level 10, half of them buy island tickets (Voyages).
## Saved in GameState.sea: {port, friend: {partner: n}, preorders: [{partner, item, count, visit}], liner_seen}.
## Requests: repair_port · preorder_import {item, count} · sea_tick (deliveries, the liner's arrival).

const SEA_LEVEL: int = 9  # (polish-05 §2: was 12; MarketRules.WATERS["sea"] follows it)
const PARTNERS_DIR: String = "res://data/sea/partners"
const PORT_COST: Dictionary = {"coins": 3000, "plank": 40, "stone": 30, "rope": 10}
## The trade ship: in port for a game day (24 min), away a game day: a visit every 2 game days.
const SHIP_DOCK: int = 1440
const SHIP_AWAY: int = 1440
## A crate's worth of goods at Town level 9 (coins at the good's price), growing by CRATE_GROWTH a level.
const CRATE_VALUE: float = 1500.0
const CRATE_GROWTH: float = 0.35
const CRATE_MIN: int = 30
const CRATE_MAX: int = 150
## The full contract's bonus: kokorozuke (+ per friendship level), coins (a share of the crates' pay).
const BONUS_KOKORO: int = 10
const BONUS_KOKORO_PER_FRIEND: int = 2
const BONUS_COINS_SHARE: float = 0.5
## Friendship: full contracts filled for each level (1 → 2 at 2, 3 at 5, 4 at 9, 5 at 14).
const FRIEND_STEPS: Array[int] = [0, 2, 5, 9, 14]
## Pre-orders cost this much of the good's price (cheaper than the Import shop, dearer than the ship's own cargo).
const PREORDER_COST: float = 0.75
const PREORDER_MOST: int = 60
## The liner: every 2 game days, offset half a day from the trade ship; in port half a game day.
const LINER_DOCK: int = 720
const LINER_CYCLE: int = 2880
const LINER_OFFSET: int = 1080
const TOURISTS_MIN: int = 20
const TOURISTS_MAX: int = 40
## While the liner is in port: customers ×(1 + this × tourists/30), tips ×TOURIST_TIPS, sales ×TOURIST_SPEND on the
## tourists' share.
const TOURIST_CROWD: float = 0.35
const TOURIST_TIPS: float = 1.5
const TOURIST_SPEND: float = 1.5

static var _partners: Array[TradePartnerData] = []

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"repair_port", &"preorder_import", &"sea_tick", &"sea_debug_ship"]:
		backend.register(action, Callable(self, "_" + String(action)))


static func partners() -> Array[TradePartnerData]:
	if _partners.is_empty():
		for f: String in ResourceLoader.list_directory(PARTNERS_DIR):
			var d := load(PARTNERS_DIR.path_join(f.trim_suffix(".remap"))) as TradePartnerData if f.contains(".tres") else null
			if d != null:
				_partners.append(d)
		_partners.sort_custom(func(a: TradePartnerData, b: TradePartnerData) -> bool: return a.order < b.order)
	return _partners


static func partner(id: String) -> TradePartnerData:
	for p: TradePartnerData in partners():
		if String(p.id) == id:
			return p
	return null


static func _s(state: GameState) -> Dictionary:
	for k: String in ["friend", "preorders"]:
		if not state.sea.has(k):
			state.sea[k] = {} if k == "friend" else []
	return state.sea


## Is the sea open (a sea water bought, at level 9)?
static func sea_open(state: GameState) -> bool:
	return state.waters_open.has("sea")


static func port_ready(state: GameState) -> bool:
	return sea_open(state) and bool(state.sea.get("port", false))


## The partner a trade ship visit sails for (in turn).
static func partner_of_visit(visit: int) -> TradePartnerData:
	var all: Array[TradePartnerData] = partners()
	return all[posmod(visit, all.size())] if not all.is_empty() else null


static func partner_now(state: GameState) -> TradePartnerData:
	return partner_of_visit(int(Ships.phase("cargo", state.now()).visit))


static func friend_count(state: GameState, id: String) -> int:
	return int((_s(state).friend as Dictionary).get(id, 0))


## A partner's friendship level, 1–5, from its full contracts.
static func friend_level(state: GameState, id: String) -> int:
	var n: int = friend_count(state, id)
	var lv: int = 1
	for i: int in FRIEND_STEPS.size():
		if n >= FRIEND_STEPS[i]:
			lv = i + 1
	return lv


## What a partner wants now: unlocked goods, in season (its later wants once the island's reef pier is restored).
static func wants_now(state: GameState, p: TradePartnerData) -> Array[ItemData]:
	var out: Array[ItemData] = []
	var ids: Array = Array(p.wants)
	if IslandRules.restored(state, "reef_pier"):
		ids.append_array(Array(p.wants_later))
	for id: Variant in ids:
		var it: ItemData = state.items.get(StringName(String(id))) as ItemData
		if it != null and it.unlock_level <= state.level and OrderRules.in_season(state, it):
			out.append(it)
	return out


## A crate's size for a good at the player's level: about CRATE_VALUE coins' worth, between 30 and 150.
static func crate_count(state: GameState, item: ItemData, rng: RandomNumberGenerator) -> int:
	var value: float = CRATE_VALUE * (1.0 + CRATE_GROWTH * float(maxi(0, state.level - SEA_LEVEL))) * rng.randf_range(0.8, 1.3)
	return clampi(roundi(value / maxf(1.0, float(item.price)) / 5.0) * 5, CRATE_MIN, CRATE_MAX)


## This visit's export contract (Ships.crates calls it): 3–6 crates, each a good its partner wants.
static func make_contract(state: GameState, visit: int) -> Array:
	var p: TradePartnerData = partner_of_visit(visit)
	var list: Array = []
	if p == null:
		return list
	var pool: Array[ItemData] = wants_now(state, p)
	if pool.is_empty():
		pool = OrderRules.goods_pool(state)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("contract" + str(visit))
	var n: int = rng.randi_range(3, 6)
	for i: int in n:
		if pool.is_empty():
			break
		var item: ItemData = pool[rng.randi() % pool.size()]
		list.append({"item": String(item.id), "count": crate_count(state, item, rng), "filled": false})
	return list


## The full contract's bonus for a partner: {coins, kokoro}.
static func contract_bonus(state: GameState, partner_id: String, crates_pay: int) -> Dictionary:
	return {"coins": int(round(crates_pay * BONUS_COINS_SHARE)),
		"kokoro": BONUS_KOKORO + BONUS_KOKORO_PER_FRIEND * (friend_level(state, partner_id) - 1)}


## Called by Ships when a contract is filled to its last crate: the partner's friendship up.
static func contract_done(state: GameState, partner_id: String) -> void:
	var f: Dictionary = _s(state).friend
	f[partner_id] = int(f.get(partner_id, 0)) + 1
	state.record(&"export_contract")


## The partner's cargo at a visit: its goods, more of them and cheaper with friendship.
static func cargo_lot(state: GameState, partner_id: String) -> int:
	return 4 + 2 * friend_level(state, partner_id)


static func cargo_cost(state: GameState, partner_id: String) -> float:
	return maxf(0.4, Ships.IMPORT_COST - 0.03 * float(friend_level(state, partner_id) - 1))


## Every good any partner sells (what the Import shop deals in).
static func import_goods() -> Array[String]:
	var out: Array[String] = []
	for p: TradePartnerData in partners():
		for id: String in p.sells:
			if not out.has(id):
				out.append(id)
	return out


## The partner that sells a good ("" none).
static func seller_of(item: String) -> String:
	for p: TradePartnerData in partners():
		if p.sells.has(item):
			return String(p.id)
	return ""


## When the trade ship next docks for a partner (unix; now's visit if docked now), within `within` seconds; -1 none.
static func next_dock_for(state: GameState, partner_id: String, within: int) -> int:
	var now: int = state.now()
	var cycle: int = SHIP_DOCK + SHIP_AWAY
	var ph: Dictionary = Ships.phase("cargo", now)
	var visit: int = int(ph.visit)
	if bool(ph.docked) and String(partner_of_visit(visit).id) == partner_id:
		return now
	for k: int in range(1, 8):
		var start: int = (visit + k) * cycle
		if start - now > within:
			break
		if String(partner_of_visit(visit + k).id) == partner_id:
			return start
	return -1


# --- the port -------------------------------------------------------------------------------------------------------

func _repair_port(_r: BackendRequest) -> BackendResult:
	if not sea_open(game):
		return BackendResult.refuse("", &"locked")
	if port_ready(game):
		return BackendResult.refuse("", &"already")
	if game.coins < int(PORT_COST.coins):
		return BackendResult.refuse("", &"not_enough_coins")
	for item: String in PORT_COST:
		if item != "coins" and game.count(StringName(item)) < int(PORT_COST[item]):
			return BackendResult.refuse("", &"not_enough_materials")
	game.coins -= int(PORT_COST.coins)
	game.spend("port", int(PORT_COST.coins))
	for item: String in PORT_COST:
		if item != "coins":
			game.add_item(StringName(item), -int(PORT_COST[item]))
	game.sea["port"] = true
	game.add_xp(120)
	game.record(&"port_repaired")
	game.notify()
	return BackendResult.accept("", {"port": true})


# --- pre-orders -----------------------------------------------------------------------------------------------------

static func preorder_price(state: GameState, item: String, n: int) -> int:
	var it: ItemData = state.items.get(StringName(item)) as ItemData
	return int(round((it.price if it != null else 10) * PREORDER_COST)) * n


func _preorder_import(r: BackendRequest) -> BackendResult:
	var item := String(r.payload.get("item", ""))
	var n: int = int(r.payload.get("count", 0))
	var who: String = seller_of(item)
	if not port_ready(game):
		return BackendResult.refuse("", &"locked")
	if who.is_empty() or n <= 0 or n > PREORDER_MOST:
		return BackendResult.refuse("", &"bad_request")
	var price: int = preorder_price(game, item, n)
	if game.coins < price:
		return BackendResult.refuse("", &"not_enough_coins")
	var at: int = next_dock_for(game, who, 7 * (SHIP_DOCK + SHIP_AWAY))
	game.coins -= price
	game.spend("imports", price)
	(_s(game).preorders as Array).append({"partner": who, "item": item, "count": n, "at": at})
	game.notify()
	return BackendResult.accept("", {"item": item, "count": n, "at": at, "coins": price})


## Delivers the pre-orders whose ship has docked; returns what came: {item: n}.
static func deliver_preorders(state: GameState) -> Dictionary:
	var got: Dictionary = {}
	var keep: Array = []
	for e: Variant in _s(state).preorders:
		var o: Dictionary = e
		var ph: Dictionary = Ships.phase("cargo", state.now())
		if int(o.at) <= state.now() and bool(ph.docked) and String(partner_now(state).id) == String(o.partner):
			state.add_item(StringName(String(o.item)), int(o.count))
			got[String(o.item)] = int(got.get(String(o.item), 0)) + int(o.count)
			state.record(&"import", int(o.count))
		elif int(o.at) < 0 or int(o.at) + SHIP_DOCK < state.now():
			o.at = next_dock_for(state, String(o.partner), 7 * (SHIP_DOCK + SHIP_AWAY))  # (missed while closed: the next one)
			keep.append(o)
		else:
			keep.append(o)
	state.sea["preorders"] = keep
	return got


# --- the tourist liner ----------------------------------------------------------------------------------------------

static func liner_phase(unix: int) -> Dictionary:
	var t: int = unix + LINER_OFFSET
	var visit: int = floori(float(t) / LINER_CYCLE)
	var into: int = posmod(t, LINER_CYCLE)
	var docked: bool = into < LINER_DOCK
	return {"docked": docked, "visit": visit, "left": (LINER_DOCK - into) if docked else (LINER_CYCLE - into)}


## How many tourists this liner visit brings (0: it skipped this visit, the market Upset; or no port yet).
static func tourists(state: GameState, visit: int) -> int:
	if not port_ready(state):
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("liner" + str(visit))
	var base: int = rng.randi_range(TOURISTS_MIN, TOURISTS_MAX)
	var bonus: float = MilestoneStages.BONUS_TOURISTS if MilestoneStages.bonus(state, "market_waters") else 1.0  # (D1302)
	return roundi(base * MarketMood.effect(state, "tourists") * Beauty.tourist_factor(state) * bonus)


static func liner_in(state: GameState) -> bool:
	return port_ready(state) and bool(liner_phase(state.now()).docked) and tourists(state, int(liner_phase(state.now()).visit)) > 0


## The crowd's factor while the liner is in port (1 otherwise).
static func tourist_crowd(state: GameState) -> float:
	if not liner_in(state):
		return 1.0
	return 1.0 + TOURIST_CROWD * float(tourists(state, int(liner_phase(state.now()).visit))) / 30.0


static func tourist_tips(state: GameState) -> float:
	return TOURIST_TIPS if liner_in(state) else 1.0


## A sale's coins while tourists are in town: the tourists' share spends TOURIST_SPEND (an average over the crowd).
static func tourist_spend(state: GameState) -> float:
	if not liner_in(state):
		return 1.0
	var share: float = 1.0 - 1.0 / tourist_crowd(state)
	return 1.0 + (TOURIST_SPEND - 1.0) * share


# --- the tick: what happens with time, run from the game (and the bot) every few seconds ----------------------------

func _sea_tick(_r: BackendRequest) -> BackendResult:
	var out: Dictionary = {"delivered": deliver_preorders(game), "liner": {}}
	if liner_in(game):
		var visit: int = int(liner_phase(game.now()).visit)
		if int(game.sea.get("liner_seen", -1)) != visit:
			game.sea["liner_seen"] = visit
			var n: int = tourists(game, visit)
			game.record(&"tourist_served", n)  # (they shop the whole visit: counted on arrival, polish-05 Chapter 9 step 7)
			game.record(&"liner_visit")
			Voyages.tourists_arrive(game, n)
			out.liner = {"visit": visit, "tourists": n}
	for k: String in ["requests", "made_at", "next_at", "req_n"]:  # (D1373: import requests removed: an old save's dropped)
		game.sea.erase(k)
	out["voyages"] = Voyages.tick(game)
	if not (out.delivered as Dictionary).is_empty() or not (out.liner as Dictionary).is_empty():
		game.notify()
	return BackendResult.accept("", out)


## Debug: moves every timer `seconds` ahead (the game's clock, as time closed does in reverse, D1053).
static func skip(state: GameState, seconds: int) -> void:
	state.closed_total -= seconds
	state.apply_closed_time()
	var c: UtcClock = UtcClock.shared()
	if c is FixedUtcClock:
		(c as FixedUtcClock).time += seconds


## Debug (Settings › Developer): the trade ship or the liner into port now (the clock shifted to its next arrival).
func _sea_debug_ship(r: BackendRequest) -> BackendResult:
	var which := String(r.payload.get("ship", "trade"))
	var left: int = 0
	if which == "liner":
		var ph: Dictionary = liner_phase(game.now())
		left = 0 if bool(ph.docked) else int(ph.left) + 1
	else:
		var ph2: Dictionary = Ships.phase("cargo", game.now())
		left = 0 if bool(ph2.docked) else int(ph2.left) + 1
	skip(game, left)
	game.notify()
	return BackendResult.accept("", {"shifted": left})
