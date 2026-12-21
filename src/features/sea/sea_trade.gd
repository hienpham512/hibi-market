class_name SeaTrade
extends RefCounted
## Polish-05 §3 (D1250): the sea's trade, opened at Town level 9 with the first sea water.
## - **The port** comes as a ruin with the sea: repaired once (PORT_COST); the mothership waits there (Voyages).
## - **The partners** (data/sea/partners): the far ports whose goods are imported (the island's Import shop deals in
##   them, import_goods).
## D1375 (the owner, 21 Dec: "remove the tourist features; remove the big boats of import and export, keep the small
## one"): the tourist liner, the trade ship's contracts and pre-orders are gone; the fishing boats' Import, Export and
## Requests stay (Ships).
## Saved in GameState.sea: {port}.  Requests: repair_port · sea_tick.

const SEA_LEVEL: int = 9  # (polish-05 §2: was 12; MarketRules.WATERS["sea"] follows it)
const PARTNERS_DIR: String = "res://data/sea/partners"
const PORT_COST: Dictionary = {"coins": 3000, "plank": 40, "stone": 30, "rope": 10}

static var _partners: Array[TradePartnerData] = []

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"repair_port", &"sea_tick"]:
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


## Is the sea open (a sea water bought, at level 9)?
static func sea_open(state: GameState) -> bool:
	return state.waters_open.has("sea")


static func port_ready(state: GameState) -> bool:
	return sea_open(state) and bool(state.sea.get("port", false))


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


# --- the tick: what happens with time, run from the game (and the bot) every few seconds ----------------------------

func _sea_tick(_r: BackendRequest) -> BackendResult:  # (D1375: nothing runs with the sea's time now; kept for callers)
	return BackendResult.accept("", {})


## Debug: moves every timer `seconds` ahead (the game's clock, as time closed does in reverse, D1053).
static func skip(state: GameState, seconds: int) -> void:
	state.closed_total -= seconds
	state.apply_closed_time()
	var c: UtcClock = UtcClock.shared()
	if c is FixedUtcClock:
		(c as FixedUtcClock).time += seconds
