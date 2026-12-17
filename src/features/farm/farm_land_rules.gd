class_name FarmLandRules
extends RefCounted
## D252 (overnight list items 8–10): the farm's land past its fenced field and paddies, and free turning.
##   place_extra_plot {x, z, r, paddy}   once every block of the field (or the paddies) is bought: a new plot or
##                                       paddy placed anywhere free on the farm, for its price (more each time)
##   rotate_piece {key, degrees}         a placed piece's turn (decorations, trees): any angle, kept in the save
## Every request is validated here (rule 6); the client also checks the ground (no water, nothing standing there).

## [first price, added each time, level]
const EXTRA_FIELD: Array = [800, 0, 10]  # (D620: plots ×2)  # (polish-01 item 19: past 25, every plot the same price)
const EXTRA_PADDY: Array = [1400, 300, 10]  # (D620: ×2)
## D260: ponds (fishing spots with koi) placed on the farm, any time from their level, at most MAX_PONDS.
const EXTRA_POND: Array = [350, 150, 6]
const MAX_PONDS: int = 6
## D260 (the owner: "the farm land can be expanded: new land areas, not only plots"): the farm's own land (west of
## the stream) and areas to buy east of it; extra plots and ponds go only on land the farm has.
const BASE_LAND: Rect2 = Rect2(-41.0, -31.0, 52.0, 60.0)
const AREAS: Dictionary = {"east_meadow": [Rect2(11.0, -31.0, 29.0, 30.0), 2400, 6], "south_meadow": [Rect2(11.0, -1.0, 29.0, 30.0), 4500, 9],
	# D892 (the owner: "the part outside the fences down to the lake should be buyable, the fence gone where it reaches
	# the lake"): the lakeside, from the farm's south edge down to the lake's shore (the water itself bought apart)
	"lakeside": [Rect2(-41.0, 29.0, 81.0, 21.0), 6000, 10]}  # (D620: ×3)
const AREA_NAMES: Dictionary = {"east_meadow": "The east meadow", "south_meadow": "The south meadow", "lakeside": "The lakeside"}
const _WORDS: Array = ["The east meadow", "The south meadow", "The lakeside"]  # i18n
## D892 (the owner: "the farm's edge can't be used"): the land the player has reaches its fence, FENCE_OUT past it.
const FENCE_OUT: float = 1.5
## Where extra plots may go: the farm inside its boundary fence (FarmBase.BOUNDARY), not on the fenced field.
const FARM_RECT: Rect2 = Rect2(-41.0, -31.0, 81.0, 60.0)
const FIELD_RECT: Rect2 = Rect2(-32.0, -9.0, 15.8, 8.6)
const MIN_GAP: float = 2.2
const MAX_EXTRA: int = 50  # (polish-04 #18: a plot group holds at most 50)

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"place_extra_plot", &"rotate_piece", &"buy_farm_area"]:
		backend.register(action, Callable(self, "_" + String(action)))


## Every block of the field (or the paddies) is bought: more may be placed anywhere.
static func can_place_more(state: GameState, paddy: bool) -> bool:
	return state.paddy_land >= MarketRules.PADDY_BLOCKS.size() if paddy else state.farm_land >= MarketRules.LAND_BLOCKS.size()


## An extra's kind: "plot", "paddy" or "pond" (older saves: from "paddy").
static func kind_of(e: Dictionary) -> String:
	return String(e.get("kind", "paddy" if bool(e.get("paddy", false)) else "plot"))


static func extra_count(state: GameState, paddy: bool, kind: String = "") -> int:
	var want: String = kind if not kind.is_empty() else ("paddy" if paddy else "plot")
	return state.extra_plots.filter(func(e: Dictionary) -> bool: return kind_of(e) == want).size()


## The next extra plot's price (coins) and level.
static func price(state: GameState, paddy: bool, kind: String = "") -> Vector2i:
	var k: String = kind if not kind.is_empty() else ("paddy" if paddy else "plot")
	var spec: Array = {"plot": EXTRA_FIELD, "paddy": EXTRA_PADDY, "pond": EXTRA_POND}[k]
	return Vector2i(int(spec[0]) + int(spec[1]) * extra_count(state, paddy, k), int(spec[2]))


## Is the point on land the farm has (its own, or an area bought)?
static func on_farm_land(state: GameState, at: Vector2) -> bool:
	if BASE_LAND.grow(FENCE_OUT).has_point(at):
		return true
	for id: Variant in state.farm_areas:
		if AREAS.has(String(id)) and (AREAS[String(id)][0] as Rect2).grow(FENCE_OUT).has_point(at):
			return true
	return false


func _buy_farm_area(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("area", ""))
	if not AREAS.has(id) or game.farm_areas.has(id):
		return _no(&"bad_request")
	var spec: Array = AREAS[id]
	if game.level < int(spec[2]):
		return _no(&"locked")
	if game.coins < int(spec[1]):
		return _no(&"not_enough_coins")
	game.coins -= int(spec[1])
	game.spend("land", int(spec[1]))
	game.farm_areas.append(id)
	game.add_xp(20)
	game.notify()
	return BackendResult.accept("", {"area": id})


func _place_extra_plot(r: BackendRequest) -> BackendResult:
	var kind := String(r.payload.get("kind", "paddy" if bool(r.payload.get("paddy", false)) else "plot"))
	var paddy: bool = kind == "paddy"
	var at := Vector2(float(r.payload.get("x", INF)), float(r.payload.get("z", INF)))
	if kind == "pond":
		if extra_count(game, false, "pond") >= MAX_PONDS:
			return _no(&"limit")
	elif not can_place_more(game, paddy):
		return _no(&"locked")
	if not FARM_RECT.has_point(at) or FIELD_RECT.has_point(at) or game.extra_plots.size() >= MAX_EXTRA or not on_farm_land(game, at):
		return _no(&"no_room")
	for e: Dictionary in game.extra_plots:
		if Vector2(float(e.x), float(e.z)).distance_to(at) < MIN_GAP:
			return _no(&"no_room")
	var cost: Vector2i = price(game, paddy, kind)
	if game.level < cost.y:
		return _no(&"locked")
	var credit: String = "plot:" + kind  # (polish-03 #30: plots bought in build mode's cart, set down on Done)
	if bool(r.payload.get("owned", false)) and int(game.decor_owned.get(credit, 0)) > 0:
		game.decor_owned[credit] = int(game.decor_owned[credit]) - 1
		if int(game.decor_owned[credit]) <= 0:
			game.decor_owned.erase(credit)
		cost.x = 0
	elif game.coins < cost.x:
		return _no(&"not_enough_coins")
	game.coins -= cost.x
	game.spend("land", cost.x)
	var entry: Dictionary = {"x": snappedf(at.x, 0.05), "z": snappedf(at.y, 0.05), "r": fmod(float(r.payload.get("r", 0.0)), 360.0), "paddy": paddy, "kind": kind}
	game.extra_plots.append(entry)
	game.add_xp(10)
	game.notify()
	return BackendResult.accept("", {"entry": entry, "index": game.extra_plots.size() - 1, "cost": cost.x})


func _rotate_piece(r: BackendRequest) -> BackendResult:
	var key := String(r.payload.get("key", ""))
	if key.is_empty():
		return _no(&"bad_request")
	game.rotations[key] = fposmod(float(r.payload.get("degrees", 0.0)), 360.0)
	return BackendResult.accept("", {})


func _no(error: StringName) -> BackendResult:
	return BackendResult.refuse("", error)
