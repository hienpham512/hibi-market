class_name CatchRules
extends RefCounted
## D512 (the owner: "catching an animal in the woods and on the mountain is not just a click: touched, it runs and hides;
## keep after it until you get it; sometimes it gets away and drops nothing, sometimes a material; caught, the player
## keeps it on the farm as a pet or sells it; with skill points more animals come, and rare ones"): the chase.
##
## `chase` {spot}: one try at the animal there (the trap, or the net for a bug, must be in hand; D1176: each try uses
## one). The rules decide:
## caught (likelier each try: CATCH_FIRST + CATCH_STEP a try, more with the Gathering skills), got away (ESCAPE a try
## after the first; half the time it leaves a material), or it runs and hides (try again). Caught: what it gives as
## before (the D511 haul), and the animal waits in `catches` for `keep_catch` (a pet on the farm) or `sell_catch`.

const CATCH_FIRST: float = 0.25
const CATCH_STEP: float = 0.15
const CATCH_MOST: float = 0.85
const ESCAPE: float = 0.12
## D1178 (the owner: "never let the player catch an animal on the first try; lower catch rates; more caves so the
## animals escape more"): an animal (not a bug) is never caught on its first try, then ANIMAL_FIRST + ANIMAL_STEP a
## try (at most ANIMAL_MOST), and gets away into a cave ANIMAL_ESCAPE a try after the first.
const ANIMAL_FIRST: float = 0.15
const ANIMAL_STEP: float = 0.1
const ANIMAL_MOST: float = 0.6
const ANIMAL_ESCAPE: float = 0.2
## D1338 (the owner: "catching an animal: keep clicking it, each click one net; it keeps running and hiding; a
## percentage bar on it; it stays inside its area's fences; the percentage goes back down slowly to 0 if the player
## stops"): an animal (not a bug) is caught by a meter, no luck: each try (one use of its tool) adds METER_STEP_BASE /
## (METER_TRIES + its tier) percent (more with the Gathering skills); 100 catches it; between tries the meter falls
## METER_FALL percent a second, to 0. It never gets away now: it runs and hides until caught. `chases[spot]` keeps
## {"p": percent, "t": when}.
const METER_TRIES: int = 4
const METER_STEP_BASE: float = 100.0
const METER_FALL: float = 2.5
const METER_REST: int = 3  # (it starts falling only this many seconds after the last try: when the player stopped)


## D1342 (the owner: "in the forest don't show the percentage: it has the rate of catching"): the meter is the
## mountain's (and the island's); the forest's animals keep their chance a try, and may get away into a cave.
static func uses_meter(spot: String) -> bool:
	return MarketRules.gather_place(spot) != "forest"


## The animal's meter at `spot` now (0–100), fallen since the last try.
static func meter(state: GameState, spot: String) -> float:
	var c: Variant = state.chases.get(spot, null)
	if not c is Dictionary:
		return 0.0
	var at: int = int((c as Dictionary).get("t", state.now()))
	return maxf(0.0, float((c as Dictionary).get("p", 0.0)) - METER_FALL * maxf(0.0, state.now() - at - METER_REST))


## What one try adds to the meter for `find`.
static func meter_step(state: GameState, find: ForestFindData) -> float:
	var skill: float = MarketRules.skill_bonus(state, "gather_yield")
	return METER_STEP_BASE / float(METER_TRIES + int(find.tier)) * (1.0 + skill)


## What a caught animal sells for, by its tier (common … mythic). D1182 (the owner: "selling an animal caught in the
## forest should give night coins and more coins, now it is too low"): three times the coins it was (40 … 1000), and
## kokorozuke too (SELL_KOKORO), now that an animal takes several tries and a trap use each.
const SELL: Array[int] = [120, 240, 450, 900, 1800, 3000]
const SELL_KOKORO: Array[int] = [2, 4, 6, 10, 16, 25]
## What it may leave behind when it gets away, by place.
const LEFT_BEHIND: Dictionary = {"forest": ["wood", "bamboo"], "mountain": ["stone", "wood"], "island": ["driftwood", "sea_glass"]}
const MAX_PETS: int = 12

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"chase", &"keep_catch", &"sell_catch", &"rename_pet", &"release_pet"]:
		backend.register(action, Callable(self, "_" + String(action)))


static func _no(reason: StringName) -> BackendResult:
	return BackendResult.refuse("", reason)


## The animals chased like this (the woods' and the mountain's "animal" spots; the serow and the like are calmed with
## food instead).
static func is_chased(_state: GameState, spot: String) -> bool:
	var place: String = MarketRules.gather_place(spot)
	# (D1055, the owner: "make catching real: a bug jumps to another tree": the bugs are chased with the net too)
	return not place.is_empty() and MarketRules.forest_group(int(spot.get_slice(":", 2)), place) in ["animal", "critter"]


## The chance a try catches it (the `tries` before it, the Gathering skills; D1178: an animal never at its first try).
static func catch_chance(state: GameState, tries: int, animal: bool = false) -> float:
	var skill: float = MarketRules.skill_bonus(state, "gather_yield") * 0.5
	if animal:
		return 0.0 if tries <= 0 else minf(ANIMAL_MOST, ANIMAL_FIRST + ANIMAL_STEP * (tries - 1) + skill)
	return minf(CATCH_MOST, CATCH_FIRST + CATCH_STEP * tries + skill)


func _chase(r: BackendRequest) -> BackendResult:
	var spot := String(r.payload.get("spot", ""))
	if not is_chased(game, spot):
		return _no(&"bad_request")
	if MarketRules.gather_place(spot) == "mountain" and game.level < MarketRules.MOUNTAIN_LEVEL:
		return _no(&"locked")
	if MarketRules.gather_left(game, spot) > 0:
		return _no(&"not_ready")
	var find: ForestFindData = MarketRules.forest_find(game, spot)
	if find == null:
		return _no(&"bad_request")
	if MarketRules.tool_uses(game, String(find.tool)) <= 0:
		return _no(StringName("needs_" + String(find.tool)))
	var was: Variant = game.chases.get(spot, 0)
	var tries: int = int(was) if not was is Dictionary else int((was as Dictionary).get("n", 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("chase:%s:%d:%d" % [spot, tries, game.now()])
	var roll: float = rng.randf()
	var out := BackendResult.accept("", {"find": String(find.id), "tries": tries + 1})
	MarketRules.use_tool(game, String(find.tool))  # (D1176, the owner: "each catch costs a use of the tool": every try)
	out.data["uses_left"] = MarketRules.tool_uses(game, String(find.tool))
	var animal: bool = find.group != &"critter"
	var metered: bool = animal and uses_meter(spot)
	var filled: float = 0.0
	if metered:  # (D1338: the meter, no luck: the mountain's animals)
		filled = minf(100.0, meter(game, spot) + meter_step(game, find))
		out.data["meter"] = filled
	if (metered and filled >= 100.0) or (not metered and roll < catch_chance(game, tries, animal)):
		var n: int = rng.randi_range(find.amount.x, find.amount.y)
		game.add_item(find.item, n)
		var bug: bool = find.group == &"critter"
		if not bug:  # (D1055: a bug is what it gives, nothing to keep as a pet)
			game.catches.append(String(find.id))
		_gone(spot, find)
		game.add_xp(4 + 3 * int(find.tier))
		game.record(&"gather")
		game.record(StringName("gather_" + MarketRules.gather_place(spot)))  # (D915)
		game.record(StringName("find_" + String(find.id)))
		if animal and MarketRules.gather_place(spot) == "mountain":  # (polish-05 Chapter 13: a wild mountain animal)
			game.record(&"mountain_animal")
		out.data.merge({"caught": true, "item": String(find.item), "count": n, "tier": int(find.tier), "bug": bug})
		return out
	if not metered and tries >= 1 and roll > 1.0 - (ANIMAL_ESCAPE if animal else ESCAPE):  # (D1338: a mountain
		# animal never gets away; D1342: the forest's still do, into a cave)
		_gone(spot, find)
		var left: Array = LEFT_BEHIND.get(MarketRules.gather_place(spot), ["wood"])
		if rng.randf() < 0.5:
			var item: String = String(left[rng.randi() % left.size()])
			game.add_item(StringName(item), 1)
			out.data.merge({"escaped": true, "item": item, "count": 1})
		else:
			out.data.merge({"escaped": true, "count": 0})
		return out
	game.chases[spot] = {"p": filled, "t": game.now(), "n": tries + 1} if metered else tries + 1  # (it runs and hides: try again)
	out.data["fled"] = true
	return out


## It is gone from its spot until the spot grows back (sooner with the Gathering skills: more animals come).
func _gone(spot: String, find: ForestFindData) -> void:
	game.chases.erase(spot)
	game.gathered[spot] = game.now()
	var sooner: float = 1.0 - minf(0.4, MarketRules.skill_bonus(game, "gather_yield"))
	game.gather_wait[spot] = int(round(find.respawn_seconds * sooner))


## The find caught at `index` of `catches` (null if none).
func _caught(r: BackendRequest) -> ForestFindData:
	var i: int = game.catches.find(String(r.payload.get("find", "")))
	if i < 0:
		return null
	for f: ForestFindData in MarketRules.all_finds():
		if String(f.id) == String(game.catches[i]):
			return f
	return null


## Kept: a pet on the farm (`pets`: "wild_<n>" -> {kind, hearts, petted, gift_day, since}).
func _keep_catch(r: BackendRequest) -> BackendResult:
	var find: ForestFindData = _caught(r)
	if find == null:
		return _no(&"bad_request")
	var wild: int = 0
	for id: Variant in game.pets:
		wild += 1 if String(id).begins_with("wild_") else 0
	if wild >= MAX_PETS:
		return _no(&"too_many_pets")
	game.catches.erase(String(find.id))
	var n: int = 1
	while game.pets.has("wild_%d" % n):
		n += 1
	var id: String = "wild_%d" % n
	game.pets[id] = {"kind": String(find.id), "hearts": 0, "petted": 0, "gift_day": -1, "since": game.now(), "fed": game.now()}
	game.record(&"pet_kept")
	return BackendResult.accept("", {"pet": id, "kind": String(find.id)})


## D518: a kept pet's own name (1–16 letters; "" gives back its kind's name).
const NAME_MOST: int = 16


func _rename_pet(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("pet", ""))
	if not MarketRules.PETS.has(id) and (not id.begins_with("wild_") or not game.pets.has(id)):  # (D1051: the cat, the dog)
		return _no(&"bad_request")
	var name_text: String = String(r.payload.get("name", "")).strip_edges()
	if name_text.length() > NAME_MOST:
		return _no(&"too_long")
	var p: Dictionary = game.pets.get(id, {"petted": 0, "gift_day": -1, "hearts": 0})
	if name_text.is_empty():
		p.erase("name")
	else:
		p["name"] = name_text
	game.pets[id] = p
	return BackendResult.accept("", {"name": name_text})


## Sold: coins by how rare it is.
func _sell_catch(r: BackendRequest) -> BackendResult:
	var find: ForestFindData = _caught(r)
	if find == null:
		return _no(&"bad_request")
	game.catches.erase(String(find.id))
	var paid: int = sell_coins(find)
	var kokoro: int = sell_kokoro(find)
	game.coins += paid
	game.kokorozuke += kokoro
	game.earn("catches", paid, kokoro)
	return BackendResult.accept("", {"paid": paid, "kokoro": kokoro})


## D1182: a caught animal's price in coins and in kokorozuke, by its tier.
static func sell_coins(find: ForestFindData) -> int:
	return SELL[clampi(int(find.tier), 0, SELL.size() - 1)]


static func sell_kokoro(find: ForestFindData) -> int:
	return SELL_KOKORO[clampi(int(find.tier), 0, SELL_KOKORO.size() - 1)]


## D1182 (the owner: "in the farm, in the pet card, the player can release them"): a kept animal goes back to the
## wild: gone from the farm, its hearts with it (nothing paid). The farm's own cat and dog stay.
func _release_pet(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("pet", ""))
	if not id.begins_with("wild_") or not game.pets.has(id):
		return _no(&"bad_request")
	var kind: String = String((game.pets[id] as Dictionary).get("kind", ""))
	game.pets.erase(id)
	game.record(&"pet_released")
	return BackendResult.accept("", {"pet": id, "kind": kind})
