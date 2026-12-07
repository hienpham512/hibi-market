class_name GameState
extends Node
## The player's game (Milestone 2's core loop, first playable): the wallet (coins by day, kitsunebi from spirits at
## night), experience and market level, the storehouse (shared by both places, world.md 3.3), the fields' crops, the
## workshops' work, the market stores' stock, the buildings' levels, the decorations owned, and the player's own
## layout changes (moved, added, stored pieces and stalls). Owned by the main scene (not an autoload: rule 3); its
## rules are in MarketRules (every grant or spend is a request to the Backend: rule 6). Saved to the main slot.

signal changed
signal levelled_up(level: int)

const SAVE_EVERY: float = 20.0
const ITEMS: String = "res://data/items"
const RECIPES: String = "res://data/recipes"

var coins: int = 80
var fox: int = 0
var xp: int = 0
var level: int = 1
var storehouse: Dictionary = {}       # item id -> count
var fields: Dictionary = {}           # field key -> {crop, planted_at}
var crafting: Dictionary = {}         # workshop id -> {recipe, start, seconds}
var stock: Dictionary = {}            # store id -> {item id -> count}
var building_levels: Dictionary = {}  # "place:building id" -> level
var decor_owned: Dictionary = {}      # model path -> count
var edits: Dictionary = {}            # place -> {pieces: {index: [x, z, yaw, removed]}, added: [...], buildings: {...}}
var sold_today: int = 0

var rules: RefCounted                 # its MarketRules (registered on the Backend)
var items: Dictionary = {}            # id -> ItemData
var recipes: Dictionary = {}          # id -> RecipeData
var _save_in: float = SAVE_EVERY
var saving: bool = true


func _ready() -> void:
	load_data()


func load_data() -> void:
	for file: String in ResourceLoader.list_directory(ITEMS):
		var item := load(ITEMS.path_join(file)) as ItemData
		if item != null:
			items[item.id] = item
	for file: String in ResourceLoader.list_directory(RECIPES):
		var r := load(RECIPES.path_join(file)) as RecipeData
		if r != null:
			recipes[r.id] = r


func _process(delta: float) -> void:
	if not saving:
		return
	_save_in -= delta
	if _save_in <= 0.0:
		_save_in = SAVE_EVERY
		save_game()


func now() -> int:
	return UtcClock.shared().now()


## XP needed to reach the next level (docs/economy.md: 100 × n^1.5, gentler for the first playable).
static func xp_for(at_level: int) -> int:
	return int(40.0 * pow(at_level, 1.5))


func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_for(level):
		xp -= xp_for(level)
		level += 1
		levelled_up.emit(level)


## (All the state's keys are plain Strings: they survive JSON saves unchanged.)
func count(item: StringName) -> int:
	return int(storehouse.get(String(item), 0))


func add_item(item: StringName, n: int) -> void:
	var key := String(item)
	storehouse[key] = count(item) + n
	if int(storehouse[key]) <= 0:
		storehouse.erase(key)


func building_level(place: StringName, id: StringName, default_level: int) -> int:
	return int(building_levels.get("%s:%s" % [place, id], default_level))


## How full a store may be: its shelf space by level.
static func store_capacity(at_level: int) -> int:
	return 6 + at_level * 4


func stock_total(store: StringName) -> int:
	var total: int = 0
	for n: Variant in (stock.get(String(store), {}) as Dictionary).values():
		total += int(n)
	return total


## What an upgrade to the next level costs: {coins, fox}.
static func upgrade_cost(at_level: int) -> Dictionary:
	return {"coins": int(60 * pow(at_level, 1.8)), "fox": 0 if at_level < 2 else at_level * 2}


func place_edits(place: StringName) -> Dictionary:
	if not edits.has(place):
		edits[place] = {"pieces": {}, "added": [], "buildings": {}, "stalls": []}
	return edits[place]


func notify() -> void:
	changed.emit()


# --- saving -------------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"coins": coins, "fox": fox, "xp": xp, "level": level, "storehouse": storehouse, "fields": fields,
		"crafting": crafting, "stock": stock, "building_levels": building_levels, "decor_owned": decor_owned,
		"edits": edits}


func from_dict(d: Dictionary) -> void:
	coins = int(d.get("coins", coins))
	fox = int(d.get("fox", fox))
	xp = int(d.get("xp", xp))
	level = int(d.get("level", level))
	storehouse = _ints(d.get("storehouse", {}))
	fields = d.get("fields", {})
	crafting = d.get("crafting", {})
	stock = {}
	for store: String in (d.get("stock", {}) as Dictionary):
		stock[store] = _ints(d.stock[store])
	building_levels = _ints(d.get("building_levels", {}))
	decor_owned = _ints(d.get("decor_owned", {}))
	edits = d.get("edits", {})


static func _ints(d: Variant) -> Dictionary:
	var out: Dictionary = {}
	if d is Dictionary:
		for k: Variant in d:
			out[str(k)] = int(d[k])
	return out


func save_game() -> void:
	SaveSystem.save_slot(SaveSystem.MAIN_SLOT, to_dict())


func load_game() -> bool:
	var d: Dictionary = SaveSystem.load_slot(SaveSystem.MAIN_SLOT)
	if d.is_empty():
		return false
	from_dict(d)
	return true
