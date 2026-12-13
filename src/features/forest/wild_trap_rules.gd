class_name WildTrapRules
extends RefCounted
## D514 (the owner: "in the woods and the mountain, a lake and a cave where players put animal traps; it can succeed or
## not, also by the skill points"): three trap spots at the woods' lake and three at the mountain's cave
## ("wtrap:<place>:<n>"). `set_wild_trap` lays one (one use of a trap); after TRAP_SECONDS (shorter with the Gathering
## skills) `check_wild_trap` empties it: caught (SUCCESS, more with the skills) or empty. Caught: an animal of the place
## (it waits among `catches` to be kept as a pet or sold, D512) or what the water or the cave gives.

const SPOTS: int = 3
const TRAP_SECONDS: int = 1800
const SUCCESS: float = 0.55
## What each place's traps catch: [kind ("find" | "item"), id, weight, from, to].
const POOLS: Dictionary = {
	"forest": [["find", "wild_duck", 18, 1, 1], ["find", "grey_heron", 7, 1, 1], ["item", "ayu", 28, 2, 3],
		["item", "carp", 20, 1, 2], ["item", "shijimi", 27, 3, 5]],
	"mountain": [["find", "macaque", 14, 1, 1], ["find", "boar_piglet", 14, 1, 1], ["find", "white_hare", 7, 1, 1],
		["item", "iron_ore", 25, 1, 2], ["item", "clay", 20, 2, 3], ["item", "stone", 20, 3, 4]],
}
const SITE_NAMES: Dictionary = {"forest": "The lake", "mountain": "The cave"}
const _WORDS: Array = ["The lake", "The cave"]  # i18n

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"set_wild_trap", &"check_wild_trap"]:
		backend.register(action, Callable(self, "_" + String(action)))


static func key(place: String, n: int) -> String:
	return "wtrap:%s:%d" % [place, n]


static func _valid(spot: String) -> bool:
	var parts: PackedStringArray = spot.split(":")
	return parts.size() == 3 and parts[0] == "wtrap" and POOLS.has(parts[1]) and parts[2].is_valid_int() \
		and int(parts[2]) >= 0 and int(parts[2]) < SPOTS


## Seconds until a trap can be checked: -1 not set, 0 ready.
static func left(state: GameState, spot: String) -> int:
	if not state.wild_traps.has(spot):
		return -1
	return maxi(0, int(state.wild_traps[spot].ready) - state.now())


static func success_chance(state: GameState) -> float:
	return minf(0.9, SUCCESS + MarketRules.skill_bonus(state, "gather_yield") * 0.5)


func _set_wild_trap(r: BackendRequest) -> BackendResult:
	var spot := String(r.payload.get("spot", ""))
	if not _valid(spot):
		return BackendResult.refuse("", &"bad_request")
	if spot.get_slice(":", 1) == "mountain" and game.level < MarketRules.MOUNTAIN_LEVEL:
		return BackendResult.refuse("", &"locked")
	if game.wild_traps.has(spot):
		return BackendResult.refuse("", &"already_set")
	if not MarketRules.use_tool(game, "tool_trap"):
		return BackendResult.refuse("", &"needs_tool_trap")
	var wait: int = int(round(TRAP_SECONDS * (1.0 - minf(0.4, MarketRules.skill_bonus(game, "gather_yield")))))
	game.wild_traps[spot] = {"set": game.now(), "ready": game.now() + wait}
	return BackendResult.accept("", {"ready": game.now() + wait})


func _check_wild_trap(r: BackendRequest) -> BackendResult:
	var spot := String(r.payload.get("spot", ""))
	if not _valid(spot) or not game.wild_traps.has(spot):
		return BackendResult.refuse("", &"bad_request")
	if left(game, spot) > 0:
		var no := BackendResult.refuse("", &"not_ready")
		no.data = {"left": left(game, spot)}
		return no
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("wtrap:%s:%d" % [spot, int(game.wild_traps[spot].set)])
	game.wild_traps.erase(spot)
	if rng.randf() >= success_chance(game):
		return BackendResult.accept("", {"empty": true})
	var pool: Array = POOLS[spot.get_slice(":", 1)]
	var total: float = 0.0
	for e: Array in pool:
		total += float(e[2])
	var roll: float = rng.randf() * total
	var pick: Array = pool.back()
	for e: Array in pool:
		roll -= float(e[2])
		if roll <= 0.0:
			pick = e
			break
	game.add_xp(4)
	game.record(&"trap_catch")
	if String(pick[0]) == "find":
		game.catches.append(String(pick[1]))
		return BackendResult.accept("", {"find": String(pick[1])})
	var n: int = rng.randi_range(int(pick[3]), int(pick[4]))
	game.add_item(StringName(String(pick[1])), n)
	return BackendResult.accept("", {"item": String(pick[1]), "count": n})
