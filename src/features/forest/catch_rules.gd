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
## D1346 (the owner: "the animal keeps running, non-stop, toward the cave, hiding under the trees, so the player has to
## follow it to catch it; when it reaches the cave it is gone"; on the mountain "the same as the forest"; D1338's meter is
## gone): an animal's first try starts its run (RUN_SECONDS to reach its cave); every try (one use of its tool) is a
## chance to catch it; it gets away only by reaching the cave (`chase_lost`, from its arrival, or a try once its time is
## up). `chases[spot]` keeps {"n": tries, "until": when it reaches the cave}.
## D1358 (the owner: "faster, to the closest cave; as soon as it reaches the cave it disappears"): RUN_SECONDS is
## the longest a run may last (a try after it: it was in); it is gone the moment it is in its cave, told by its arrival
## (`chase_lost`, the player's loss, so taken when told).
const RUN_SECONDS: int = 30


## When the animal at `spot` reaches its cave (0: not running).
static func run_until(state: GameState, spot: String) -> int:
	var c: Variant = state.chases.get(spot, null)
	return int((c as Dictionary).get("until", 0)) if c is Dictionary else 0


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
	for action: StringName in [&"chase", &"chase_lost", &"keep_catch", &"sell_catch", &"rename_pet", &"release_pet"]:
		backend.register(action, Callable(self, "_" + String(action)))


static func _no(reason: StringName) -> BackendResult:
	return BackendResult.refuse("", reason)


## The animals chased like this (the woods' and the mountain's "animal" spots; the serow and the like are calmed with
## food instead).
static func is_chased(_state: GameState, spot: String) -> bool:
	var place: String = MarketRules.gather_place(spot)
	# (D1055, the owner: "make catching real: a bug jumps to another tree": the bugs are chased with the net too)
	return not place.is_empty() and MarketRules.forest_group(int(spot.get_slice(":", 2)), place) in ["animal", "critter", "serow"]  # (D1347: the serow too, with a trap)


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
	if MarketRules.gather_place(spot) == "mountain" and not MountainClear.animal_open(game, spot):
		return _no(&"area_uncleared")  # (D1347: its area opened first)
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
	var until: int = run_until(game, spot)
	if animal and until > 0 and game.now() >= until:  # (D1346: its time is up: it reached the cave)
		return _escaped(spot, find, out, rng)
	if roll < catch_chance(game, tries, animal):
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
	if not animal and tries >= 1 and roll > 1.0 - ESCAPE:  # (a bug may still fly off; an animal only by its cave)
		return _escaped(spot, find, out, rng)
	if animal:
		if until <= 0 and MarketRules.gather_place(spot) != "mountain":
			until = game.now() + RUN_SECONDS  # (its first try: it starts running for its cave; the mountain's hide instead)
		game.chases[spot] = {"n": tries + 1, "until": until}
		out.data["left"] = maxi(0, until - game.now()) if until > 0 else 0
	else:
		game.chases[spot] = tries + 1
	out.data["fled"] = true
	return out


func _escaped(spot: String, find: ForestFindData, out: BackendResult, rng: RandomNumberGenerator) -> BackendResult:
	_gone(spot, find)
	var left: Array = LEFT_BEHIND.get(MarketRules.gather_place(spot), ["wood"])
	if rng.randf() < 0.5:
		var item: String = String(left[rng.randi() % left.size()])
		game.add_item(StringName(item), 1)
		out.data.merge({"escaped": true, "item": item, "count": 1})
	else:
		out.data.merge({"escaped": true, "count": 0})
	return out


## D1346, D1358: the running animal reached its cave (told by its arrival): gone.
func _chase_lost(r: BackendRequest) -> BackendResult:
	var spot := String(r.payload.get("spot", ""))
	var until: int = run_until(game, spot)
	if until <= 0:
		return _no(&"bad_request")
	var find: ForestFindData = MarketRules.forest_find(game, spot)
	if find == null:
		game.chases.erase(spot)
		return _no(&"bad_request")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("lost:%s:%d" % [spot, until])
	return _escaped(spot, find, BackendResult.accept("", {"find": String(find.id)}), rng)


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
