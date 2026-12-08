class_name Books
extends RefCounted
## The collections (D98, game-flow 13 "Collections"): the Recipe Book (every good made in a workshop or given by an
## animal), the Fish Book (every catch of the waters), the Harvest Book (every crop and fruit). An entry is found once
## it has happened (GameState.lifetime: make_<id>, catch_<id>, grow_<id>); half a book, then the whole, pays a reward.

const BOOKS: Dictionary = {"recipes": "make_", "fish": "catch_", "harvest": "grow_"}
const NAMES: Dictionary = {"recipes": "Recipe Book", "fish": "Fish Book", "harvest": "Harvest Book"}
const _WORDS: Array = ["Recipe Book", "Fish Book", "Harvest Book"]  # i18n
const HALF_COINS: int = 150
const ALL_COINS: int = 500
const ALL_FOX: int = 10


## The book's entries: item ids, in unlock order.
static func entries(state: GameState, book: String) -> Array[ItemData]:
	var out: Array[ItemData] = []
	match book:
		"recipes":
			var seen: Dictionary = {}
			for r: RecipeData in state.recipes.values():
				var item: ItemData = state.items.get(r.output) as ItemData
				if item != null and not seen.has(r.output) and item.kind == ItemData.Kind.PRODUCT:
					seen[r.output] = true
					out.append(item)
			for pen: String in MarketRules.ANIMALS:
				var p: ItemData = state.items.get(StringName(MarketRules.ANIMALS[pen].product)) as ItemData
				if p != null and not seen.has(p.id):
					seen[p.id] = true
					out.append(p)
		"fish":
			for item: ItemData in state.items.values():
				if item.kind == ItemData.Kind.FISH:
					out.append(item)
		"harvest":
			for item: ItemData in state.items.values():
				if item.kind == ItemData.Kind.CROP or item.kind == ItemData.Kind.FRUIT:
					out.append(item)
	var level: Dictionary = {}  # (goods: the level their recipe opens at)
	for r: RecipeData in state.recipes.values():
		level[r.output] = mini(int(level.get(r.output, 99)), r.unlock_level)
	var at := func(i: ItemData) -> int: return int(level.get(i.id, i.unlock_level)) if book == "recipes" else i.unlock_level
	out.sort_custom(func(a: ItemData, b: ItemData) -> bool:
		return at.call(a) < at.call(b) or (at.call(a) == at.call(b) and String(a.id) < String(b.id)))
	return out


static func times(state: GameState, book: String, item: ItemData) -> int:
	return int(state.lifetime.get(String(BOOKS[book]) + String(item.id), 0))


static func found(state: GameState, book: String) -> int:
	var n: int = 0
	for item: ItemData in entries(state, book):
		n += 1 if times(state, book, item) > 0 else 0
	return n
