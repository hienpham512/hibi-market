class_name IslandRules
extends RefCounted
## D823 (docs/island.md, the owner approved; shortened by D822): the Lighthouse Island's restoration, its rules only
## (the place itself comes with its art). It opens at Town level 10 (OPEN_LEVEL); its places (data/island/places)
## are restored one after another, each from its own Town level: pay its coins, kokorozuke and materials, wait its
## time (UTC), then finish it: its person comes back. The last, the lighthouse's great lamp, is the finale.
## Saved in GameState.island: {restored: [ids], working: {id, ready}}.
## Requests: island_restore {place} · island_finish {place}.

const OPEN_LEVEL: int = 10
const PLACES_DIR: String = "res://data/island/places"

static var _places: Array[IslandPlaceData] = []

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"island_restore", &"island_finish", &"island_charter"]:
		backend.register(action, Callable(self, "_" + String(action)))
	backend.register(&"island_collect", Callable(self, "_island_collect"))
	backend.register(&"island_trade", Callable(self, "_island_trade"))


## Every place, in the order they are restored.
static func places() -> Array[IslandPlaceData]:
	if _places.is_empty():
		for f: String in ResourceLoader.list_directory(PLACES_DIR):
			var d := load(PLACES_DIR.path_join(f.trim_suffix(".remap"))) as IslandPlaceData if f.contains(".tres") else null
			if d != null:
				_places.append(d)
		_places.sort_custom(func(a: IslandPlaceData, b: IslandPlaceData) -> bool: return a.order < b.order)
	return _places


static func place(id: String) -> IslandPlaceData:
	for d: IslandPlaceData in places():
		if String(d.id) == id:
			return d
	return null


## Polish-05 §1 (D1257): the Lighthouse Island's old places became Hoshimi-jima's projects: an older save's restored
## places map onto them (OLD_IDS), each counted whole.
const OLD_IDS: Dictionary = {"landing": "port_beach", "keeper_house": "keeper_house", "salt_house": "fields",
	"drying_racks": "onsen", "islet_shrine": "sea_cave", "pearl_beds": "reef_pier", "kitchen": "lodge",
	"lighthouse_stair": "lantern_tower", "lighthouse_room": "lantern_tower", "lighthouse_lamp": "lantern_flame"}


static func _i(state: GameState) -> Dictionary:
	if not state.island.has("restored"):
		state.island["restored"] = []
	if not state.island.has("v5"):  # (D1257: once, the old places' ids onto the new projects')
		state.island["v5"] = true
		var mapped: Array = []
		for id: Variant in state.island.restored:
			var to: String = String(OLD_IDS.get(String(id), String(id)))
			if not mapped.has(to) and place(to) != null:
				mapped.append(to)
		state.island["restored"] = mapped  # (all kept: next_place is the first not restored)
		state.island.erase("working")
		if bool(state.island.get("ship", false)):  # (the old charter: the mothership is Grandmother's ship now)
			state.sea["mothership"] = true
	if not state.island.has("stages"):
		state.island["stages"] = {}
	return state.island


## Polish-05 (D1257): the stages of a project done (all of them when restored).
static func stage(state: GameState, id: String) -> int:
	var d: IslandPlaceData = place(id)
	if restored(state, id):
		return d.stages if d != null else 1
	return int((_i(state).stages as Dictionary).get(id, 0))


static func is_open(state: GameState) -> bool:
	return state.level >= OPEN_LEVEL and Voyages.mothership(state)  # (polish-05 §5: only through the mothership)


## D832 (the owner: "first unlock the mother ship: a ticket office at the market"): the island's ship is chartered at
## the ticket office (CHARTER: coins and materials, from OPEN_LEVEL); then the island can be visited.
const CHARTER_COINS: int = 3000
const CHARTER_ITEMS: Dictionary = {"plank": 20, "rope": 12, "nail": 10}


static func ship(state: GameState) -> bool:
	return bool(_i(state).get("ship", false))


static func can_go(state: GameState) -> bool:
	return is_open(state) and ship(state)


static func restored(state: GameState, id: String) -> bool:
	return (_i(state).restored as Array).has(id)


## Polish-05 §1: the projects started (a stage paid for, or restored).
static func started(state: GameState) -> int:
	var n: int = 0
	for d: IslandPlaceData in places():
		if restored(state, String(d.id)) or stage(state, String(d.id)) > 0 \
				or String((_i(state).get("working", {}) as Dictionary).get("id", "")) == String(d.id):
			n += 1
	return n


## The next place to restore ("" when all are), whatever its level.
static func next_place(state: GameState) -> String:
	for d: IslandPlaceData in places():
		if not restored(state, String(d.id)):
			return String(d.id)
	return ""


## A place's state: "done", "working" (its wait running), "ready" (its wait over: finish it), "open" (can be
## restored now), "level" (the next, its Town level not reached), "later" (an earlier place first).
static func status(state: GameState, id: String) -> String:
	if restored(state, id):
		return "done"
	var w: Dictionary = _i(state).get("working", {})
	if String(w.get("id", "")) == id:
		return "ready" if state.now() >= int(w.get("ready", 0)) else "working"
	if next_place(state) != id:
		return "later"
	var d: IslandPlaceData = place(id)
	return "open" if d != null and state.level >= d.unlock_level and can_go(state) else "level"


static func left(state: GameState) -> int:
	return maxi(0, int((_i(state).get("working", {}) as Dictionary).get("ready", 0)) - state.now())


## D836: a restored place's yield: the time its basket was last collected, by place.
static func _yields(state: GameState) -> Dictionary:
	if not _i(state).has("yields"):
		state.island["yields"] = {}
	return state.island.yields


## Seconds until a restored place's basket is full (0: ready; -1: it makes nothing or is not restored).
static func yield_left(state: GameState, id: String) -> int:
	var d: IslandPlaceData = place(id)
	if d == null or d.yield_item.is_empty() or not restored(state, id):
		return -1
	var since: int = int(_yields(state).get(id, 0))
	var wait: int = 10 if state.quick() else int(d.yield_hours * 3600.0)
	return maxi(0, since + wait - state.now())


## The places whose baskets are full.
static func yields_ready(state: GameState) -> Array[String]:
	var out: Array[String] = []
	for d: IslandPlaceData in places():
		if yield_left(state, String(d.id)) == 0:
			out.append(String(d.id))
	return out


func _island_collect(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("place", ""))
	var d: IslandPlaceData = place(id)
	if d == null or yield_left(game, id) != 0:
		return BackendResult.refuse("", &"not_ready")
	game.add_item(StringName(d.yield_item), d.yield_count)
	_yields(game)[id] = game.now()
	game.add_xp(4)
	game.record(&"island_collect")  # (D915: the island chapters' goals)
	game.notify()
	return BackendResult.accept("", {"place": id, "item": d.yield_item, "count": d.yield_count})


## D839: the sea glass exchange at the ticket office (once chartered): sea glass for the island's rare things.
## [good id, how many, sea glass].
const TRADES: Array = [["pearl", 1, 8], ["kue", 1, 20], ["akamutsu", 2, 12], ["awabi", 3, 6], ["sea_salt", 5, 3],
	["biwa", 4, 4], ["tsubaki", 4, 4]]


func _island_trade(r: BackendRequest) -> BackendResult:
	var k: int = int(r.payload.get("trade", -1))
	if k < 0 or k >= TRADES.size():
		return BackendResult.refuse("", &"bad_request")
	if not ship(game):
		return BackendResult.refuse("", &"locked")
	var t: Array = TRADES[k]
	if game.count(&"sea_glass") < int(t[2]):
		return BackendResult.refuse("", &"not_enough_materials")
	game.add_item(&"sea_glass", -int(t[2]))
	game.add_item(StringName(String(t[0])), int(t[1]))
	game.record(&"island_trade")  # (D915)
	game.notify()
	return BackendResult.accept("", {"item": String(t[0]), "count": int(t[1])})


## D832: the ship chartered at the ticket office: the island opens.
func _island_charter(_r: BackendRequest) -> BackendResult:
	return BackendResult.refuse("", &"replaced")  # (polish-05 §5, D1252: the mothership replaced the charter)
	@warning_ignore("unreachable_code")
	if not is_open(game):
		return BackendResult.refuse("", &"locked")
	if ship(game):
		return BackendResult.refuse("", &"already")
	if game.coins < CHARTER_COINS:
		return BackendResult.refuse("", &"not_enough_coins")
	for item: Variant in CHARTER_ITEMS:
		if game.count(StringName(String(item))) < int(CHARTER_ITEMS[item]):
			return BackendResult.refuse("", &"not_enough_materials")
	game.coins -= CHARTER_COINS
	game.spend("island", CHARTER_COINS)
	for item: Variant in CHARTER_ITEMS:
		game.add_item(StringName(String(item)), -int(CHARTER_ITEMS[item]))
	_i(game)["ship"] = true
	game.add_xp(80)
	game.record(&"island_ship")
	game.notify()
	return BackendResult.accept("", {"ship": true})


func _island_restore(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("place", ""))
	var d: IslandPlaceData = place(id)
	if d == null:
		return BackendResult.refuse("", &"bad_request")
	match status(game, id):
		"done", "working", "ready":
			return BackendResult.refuse("", &"already")
		"later":
			return BackendResult.refuse("", &"not_ready")
		"level":
			return BackendResult.refuse("", &"locked")
	if not (_i(game).get("working", {}) as Dictionary).is_empty():
		return BackendResult.refuse("", &"queue_full")
	if game.coins < d.coins:
		return BackendResult.refuse("", &"not_enough_coins")
	if game.fox < d.kokoro:
		return BackendResult.refuse("", &"not_enough_fox")
	for item: Variant in d.items:
		if game.count(StringName(String(item))) < int(d.items[item]):
			return BackendResult.refuse("", &"not_enough_materials")
	game.coins -= d.coins
	game.fox -= d.kokoro
	game.spend("island", d.coins, d.kokoro)
	for item: Variant in d.items:
		game.add_item(StringName(String(item)), -int(d.items[item]))
	_i(game)["working"] = {"id": id, "ready": game.now() + (8 if game.quick() else d.seconds)}
	game.record(&"island_project")
	game.notify()
	return BackendResult.accept("", {"place": id, "ready": int(_i(game).working.ready)})


func _island_finish(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("place", ""))
	if status(game, id) != "ready":
		return BackendResult.refuse("", &"not_ready")
	var d: IslandPlaceData = place(id)
	_i(game).erase("working")
	var st: int = stage(game, id) + 1
	if st < d.stages:  # (polish-05: a stage of several: the next one opens)
		(_i(game).stages as Dictionary)[id] = st
		game.add_xp(d.xp / d.stages)
		game.record(&"island_stage")
		game.notify()
		return BackendResult.accept("", {"place": id, "stage": st, "stages": d.stages, "resident": "", "finale": false})
	(_i(game).stages as Dictionary).erase(id)
	(_i(game).restored as Array).append(id)
	_yields(game)[id] = 0  # (D926: its first basket full at once, its person's welcome: the chapters' "collect" goals; then a wait each)
	game.add_xp(d.xp)
	game.record(&"island_restore")
	game.notify()
	if id == "lantern_flame":
		game.record(&"lantern_relit")
	return BackendResult.accept("", {"place": id, "stage": d.stages, "stages": d.stages, "resident": d.resident,
		"finale": id == "lantern_flame"})
