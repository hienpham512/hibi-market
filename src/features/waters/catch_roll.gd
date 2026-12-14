class_name CatchRoll
extends RefCounted
## D662 (the owner: "fishing like Hibi Town: river, lake and sea fish, creatures, junk too"): what comes up from a water,
## by rarity. The player's own line has the best luck (a well-timed strike better still); helpers and Old Tetsu catch
## mostly the common fish and never a legendary. A catch opens at its level (ItemData.unlock_level), so a new water
## starts with its plain fish. Rules only (MarketRules, TownServices): what the player sees comes from their answers.

const RARITIES: Array[StringName] = [&"common", &"uncommon", &"rare", &"epic", &"legendary"]
## Weights per rarity (common … legendary): the player's line, a perfect strike, a helper's or Tetsu's.
const PLAYER: Array[float] = [52.0, 26.0, 13.0, 6.5, 2.5]
const PERFECT: Array[float] = [40.0, 28.0, 18.0, 10.0, 4.0]
const HELPER: Array[float] = [72.0, 21.0, 6.0, 1.0, 0.0]


## The catches a water gives at this level (every one of them once the player is high enough).
static func pool(state: GameState, water: String) -> Array[ItemData]:
	var out: Array[ItemData] = []
	for item: ItemData in state.items.values():
		if item.kind == ItemData.Kind.FISH and String(item.water) == water and item.unlock_level <= maxi(state.level, 1):
			out.append(item)
	if out.is_empty():  # (below every catch's level: the water's commons anyway)
		for item: ItemData in state.items.values():
			if item.kind == ItemData.Kind.FISH and String(item.water) == water and item.rarity == &"common":
				out.append(item)
	return out


## One catch: a rarity by its weight (among those the water has now), then one of that rarity. `seed`: the rules' own.
static func roll(state: GameState, water: String, weights: Array[float], seed: int) -> ItemData:
	var items: Array[ItemData] = pool(state, water)
	if items.is_empty():
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var total: float = 0.0
	var have: Array[float] = []
	for k: int in RARITIES.size():
		var any: bool = items.any(func(i: ItemData) -> bool: return i.rarity == RARITIES[k])
		have.append(weights[k] if any else 0.0)
		total += have[k]
	var pick: float = rng.randf() * total
	var rarity: StringName = &"common"
	for k: int in RARITIES.size():
		if pick < have[k]:
			rarity = RARITIES[k]
			break
		pick -= have[k]
	var of_it: Array[ItemData] = items.filter(func(i: ItemData) -> bool: return i.rarity == rarity)
	if of_it.is_empty():
		of_it = items
	return of_it[rng.randi() % of_it.size()]


## Rare and above: the catch the player celebrates.
static func is_rare(item: ItemData) -> bool:
	return item != null and RARITIES.find(item.rarity) >= 2


static func rank(item: ItemData) -> int:
	return maxi(0, RARITIES.find(item.rarity)) if item != null else 0
