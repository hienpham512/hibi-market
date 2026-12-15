class_name Materials
extends RefCounted
## Game flow v5, phase E (D223; the owner: "collect materials the way Hay Day does"). Like Hay Day's bolts, planks and
## duct tape, deeds and tools:
##   drops   harvesting a field, collecting a workshop's goods and serving a customer sometimes give one material or
##           tool (DROP_CHANCE by what was done; DROPS weighs which). The rules roll it (seeded by the request), so
##           the game never invents one.
##   uses    building upgrades take planks, nails and rope as well as coins (UPGRADE_ITEMS); renting land takes deeds
##           (DEEDS).
## Polish-01: the land's obstacles are gone (and the axe, saw and pickaxe with them); wood, bamboo and stone come from
## the Forest (D292, D295).

## what was done -> the chance it drops something
const DROP_CHANCE: Dictionary = {"harvest": 0.08, "collect": 0.12, "serve": 0.04, "gather": 0.1}
## material -> weight
const DROPS: Dictionary = {"plank": 30, "nail": 26, "rope": 20, "land_deed": 2}  # (D712: deeds rarer: the town hall issues them)  # (polish-01: no axe, saw, pickaxe: nothing left to clear)
## a building's upgrade from level n (index n - 1) -> materials, on top of GameState.upgrade_cost's coins
## D447 (the owner 13 Dec: "every upgrade needs materials, so the player has to go far, not let the game play itself"):
## the farm's drops (planks, nails, rope) and what is gathered out in the forest and on the mountain (wood, bamboo,
## stone, clay, iron ore). Index n - 1 for an upgrade from step n; past the table, its last line.
const UPGRADE_ITEMS: Array = [{"plank": 2, "nail": 2, "wood": 4}, {"plank": 4, "nail": 3, "rope": 2, "wood": 6, "bamboo": 4},
	{"plank": 6, "nail": 5, "rope": 3, "stone": 6, "clay": 3}, {"plank": 9, "nail": 7, "rope": 5, "stone": 8, "iron_ore": 4},
	{"plank": 12, "nail": 9, "rope": 6, "iron_ore": 6, "clay": 6, "wood": 10}]
## land plot -> deeds to rent it
const DEEDS: Dictionary = {"east_town": 1, "lakeside_north": 2, "far_bank": 2, "east_hill": 3, "temple_hill": 3, "port": 4,
	"west_fields": 4, "west_wood": 5, "southwest_shore": 5, "east_terraces": 6, "east_meadows": 6}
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
