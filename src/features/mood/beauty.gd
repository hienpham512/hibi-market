class_name Beauty
extends RefCounted
## Polish-05 §11 (D1256): three beauty scores, 0–100, read from what the player has made (no per-frame work):
## - **Market beauty**: the market's atmosphere (decorations, lanterns, trees, benches: PlaceBase.atmosphere, kept in
##   GameState.atmosphere), eased so the first decorations count most (MARKET_EASE).
## - **Farm tidiness**: decorations, fences and paths placed on the farm (its edits), its buildings and pens, and the
##   farm land bought (fields grouped).
## - **Farmhouse coziness**: furniture in the house, lamps, plants and rugs counting double, the rooms furnished.
## They feed tasks and chapters (daily kinds "beauty_market", "beauty_farm", "beauty_house"), the market mood and the
## tourist liner (tourist_factor), and small bonuses (helpers a little faster on a tidy farm).

const MARKET_EASE: float = 220.0
const FARM_EASE: float = 40.0
const HOUSE_EASE: float = 30.0
const COZY_WORDS: Array[String] = ["lamp", "andon", "lantern", "plant", "bonsai", "rug", "flower", "ikebana", "light"]


static func _eased(x: float, ease_at: float) -> int:
	return clampi(roundi(100.0 * (1.0 - exp(-maxf(0.0, x) / ease_at))), 0, 100)


static func market(state: GameState) -> int:
	return _eased(float(state.atmosphere), MARKET_EASE)


static func farm(state: GameState) -> int:
	var placed: int = (state.place_edits(&"farm").get("added", []) as Array).size()
	var pts: float = float(placed) + 2.0 * float(state.farm_built.size()) + float(state.field_bought.size() + state.paddy_bought.size()) * 0.5
	return _eased(pts, FARM_EASE)


static func house(state: GameState) -> int:
	var pts: float = 0.0
	var rooms: Dictionary = {}
	for it: Variant in HouseRules.items(state):
		var piece := String((it as Dictionary).get("piece", ""))
		pts += 2.0 if COZY_WORDS.any(func(w: String) -> bool: return piece.contains(w)) else 1.0
		rooms[HouseRules.room_at(float(it.x), float(it.z))] = true
	pts += 2.0 * float(rooms.size())
	return _eased(pts, HOUSE_EASE)


## The liner brings more tourists to a beautiful market: ×0.8 at 0 to ×1.2 at 100.
static func tourist_factor(state: GameState) -> float:
	return 0.8 + 0.4 * float(market(state)) / 100.0


## Helpers work a little faster on a tidy farm: up to 10% at 100.
static func helper_speed(state: GameState) -> float:
	return 1.0 + 0.1 * float(farm(state)) / 100.0


static func all(state: GameState) -> Dictionary:
	return {"market": market(state), "farm": farm(state), "house": house(state)}
