class_name FarmLandRules
extends RefCounted
## D252 (overnight list items 8–10): the farm's land past its fenced field and paddies, and free turning.
##   place_extra_plot {x, z, r, paddy}   once every block of the field (or the paddies) is bought: a new plot or
##                                       paddy placed anywhere free on the farm, for its price (more each time)
##   rotate_piece {key, degrees}         a placed piece's turn (decorations, trees): any angle, kept in the save
## Every request is validated here (rule 6); the client also checks the ground (no water, nothing standing there).

## [first price, added each time, level]
const EXTRA_FIELD: Array = [400, 100, 10]
const EXTRA_PADDY: Array = [700, 150, 10]
## Where extra plots may go: the farm inside its boundary fence (FarmBase.BOUNDARY), not on the fenced field.
const FARM_RECT: Rect2 = Rect2(-41.0, -31.0, 81.0, 60.0)
const FIELD_RECT: Rect2 = Rect2(-32.0, -9.0, 15.8, 8.6)
const MIN_GAP: float = 2.2
const MAX_EXTRA: int = 40

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"place_extra_plot", &"rotate_piece"]:
		backend.register(action, Callable(self, "_" + String(action)))


## Every block of the field (or the paddies) is bought: more may be placed anywhere.
static func can_place_more(state: GameState, paddy: bool) -> bool:
	return state.paddy_land >= MarketRules.PADDY_BLOCKS.size() if paddy else state.farm_land >= MarketRules.LAND_BLOCKS.size()


static func extra_count(state: GameState, paddy: bool) -> int:
	return state.extra_plots.filter(func(e: Dictionary) -> bool: return bool(e.get("paddy", false)) == paddy).size()


## The next extra plot's price (coins) and level.
static func price(state: GameState, paddy: bool) -> Vector2i:
	var spec: Array = EXTRA_PADDY if paddy else EXTRA_FIELD
	return Vector2i(int(spec[0]) + int(spec[1]) * extra_count(state, paddy), int(spec[2]))


func _place_extra_plot(r: BackendRequest) -> BackendResult:
	var paddy: bool = bool(r.payload.get("paddy", false))
	var at := Vector2(float(r.payload.get("x", INF)), float(r.payload.get("z", INF)))
	if not can_place_more(game, paddy):
		return _no(&"locked")
	if not FARM_RECT.has_point(at) or FIELD_RECT.has_point(at) or game.extra_plots.size() >= MAX_EXTRA:
		return _no(&"no_room")
	for e: Dictionary in game.extra_plots:
		if Vector2(float(e.x), float(e.z)).distance_to(at) < MIN_GAP:
			return _no(&"no_room")
	var cost: Vector2i = price(game, paddy)
	if game.level < cost.y:
		return _no(&"locked")
	if game.coins < cost.x:
		return _no(&"not_enough_coins")
	game.coins -= cost.x
	game.spend("land", cost.x)
	var entry: Dictionary = {"x": snappedf(at.x, 0.05), "z": snappedf(at.y, 0.05), "r": fmod(float(r.payload.get("r", 0.0)), 360.0), "paddy": paddy}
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
