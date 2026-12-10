class_name Materials
extends RefCounted
## Game flow v5, phase E (D223; the owner: "collect materials the way Hay Day does"). Like Hay Day's bolts, planks and
## duct tape, deeds and tools:
##   drops   harvesting a field, collecting a workshop's goods and serving a customer sometimes give one material or
##           tool (DROP_CHANCE by what was done; DROPS weighs which). The rules roll it (seeded by the request), so
##           the game never invents one.
##   uses    building upgrades take planks, nails and rope as well as coins (UPGRADE_ITEMS); renting land takes deeds
##           (DEEDS); clearing an obstacle takes its tool (OBSTACLES).
##   obstacles  the land to rent has fallen logs, rocks and bamboo thickets (market pieces "obstacle_*"); one cleared
##           with its tool gives wood, stone or bamboo, a chance of a plank, and some XP.
## The gathering spots on the farm stay as they are (wood, bamboo, stone that grow back).

## what was done -> the chance it drops something
const DROP_CHANCE: Dictionary = {"harvest": 0.08, "collect": 0.12, "serve": 0.04, "gather": 0.1}
## material -> weight
const DROPS: Dictionary = {"plank": 30, "nail": 26, "rope": 20, "axe": 8, "saw": 6, "pickaxe": 6, "land_deed": 6}
## a building's upgrade from level n (index n - 1) -> materials, on top of GameState.upgrade_cost's coins
const UPGRADE_ITEMS: Array = [{"plank": 1, "nail": 1}, {"plank": 3, "nail": 2, "rope": 1}, {"plank": 5, "nail": 4, "rope": 3},
	{"plank": 8, "nail": 6, "rope": 5}]
## land plot -> deeds to rent it
const DEEDS: Dictionary = {"east_town": 1, "lakeside_north": 2, "far_bank": 2, "east_hill": 3, "temple_hill": 3, "port": 4}
## obstacle piece -> [tool, [[material, count], ...], xp]
const OBSTACLES: Dictionary = {
	"obstacle_log": ["axe", [["wood", 3]], 6],
	"obstacle_rock": ["pickaxe", [["stone", 3]], 6],
	"obstacle_bamboo": ["saw", [["bamboo", 3]], 6],
}
## (tests: a fixed chance, -1 to use DROP_CHANCE)
static var chance_override: float = -1.0


## What drops for `done` (harvest, collect, serve, gather) under the request `seed_text`: a material id, or "".
static func roll(done: String, seed_text: String) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("drop:" + seed_text)
	var chance: float = chance_override if chance_override >= 0.0 else float(DROP_CHANCE.get(done, 0.0))
	if rng.randf() >= chance:
		return ""
	var total: int = 0
	for id: String in DROPS:
		total += int(DROPS[id])
	var pick: int = rng.randi() % total
	for id: String in DROPS:
		pick -= int(DROPS[id])
		if pick < 0:
			return id
	return ""


## The materials an upgrade from `at_level` takes.
static func upgrade_items(at_level: int) -> Dictionary:
	return UPGRADE_ITEMS[clampi(at_level, 1, UPGRADE_ITEMS.size()) - 1]


## Has the storehouse all of `items` (id -> count)?
static func has_all(game: GameState, items: Dictionary) -> bool:
	for id: Variant in items:
		if game.count(StringName(String(id))) < int(items[id]):
			return false
	return true


## Takes `items` from the storehouse (check has_all first).
static func take(game: GameState, items: Dictionary) -> void:
	for id: Variant in items:
		game.add_item(StringName(String(id)), -int(items[id]))


static func deeds_for(plot: String) -> int:
	return int(DEEDS.get(plot, 0))
