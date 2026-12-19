class_name Books
extends RefCounted
## The collections (D98, game-flow 13 "Collections"): the Recipe Book (every good made in a workshop or given by an
## animal), the Fish Book (every catch of the waters), the Harvest Book (every crop and fruit). An entry is found once
## it has happened (GameState.lifetime: make_<id>, catch_<id>, grow_<id>); half a book, then the whole, pays a reward.

## Polish-03 #37 (the owner: "more sections in the collection book for the new content: trees and plants, animals (farm
## and wild), forest finds, sea and river fish, imported goods, crafted items, decorations, rare customers"): every book
## is a list of pages (`pages`: id, name, picture, how many times), found once it has happened.
const BOOKS: Dictionary = {"recipes": "make_", "fish": "catch_", "harvest": "grow_", "trees": "plant_", "animals": "",
	"forest": "find_", "imports": "import_", "crafted": "make_", "decor": "place_", "rare": ""}
const ORDER: Array[String] = ["harvest", "trees", "animals", "forest", "fish", "recipes", "crafted", "imports", "decor", "rare"]
const NAMES: Dictionary = {"recipes": "Recipe Book", "fish": "Sea and river fish", "harvest": "Harvest Book", "trees": "Trees and plants",
	"animals": "Animals", "forest": "Forest finds", "imports": "Imported goods", "crafted": "Crafted items", "decor": "Decorations",
	"rare": "Customers"}
## The picture on each book's tab.
const TAB_ICONS: Dictionary = {"recipes": "mochi", "fish": "ayu", "harvest": "daikon", "trees": "momo", "animals": "egg",
	"forest": "matsutake", "imports": "porcelain", "crafted": "saw", "decor": "lantern", "rare": "star"}
const _WORDS: Array = ["Recipe Book", "Fish Book", "Harvest Book", "Sea and river fish", "Trees and plants", "Animals",  # i18n
	"Forest finds", "Imported goods", "Crafted items", "Decorations", "Rare customers", "Customers"]  # i18n
const WILD_GROUPS: Array[StringName] = [&"animal", &"critter", &"serow"]
## D802 (the owner: "more coins to claim, it is too low: ×5"): was 150 and 500.
const HALF_COINS: int = 750
const ALL_COINS: int = 2500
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
	for p: Dictionary in pages(state, book):
		n += 1 if int(p.n) > 0 else 0
	return n


## A book's pages: {id, name (to translate), icon (a picture id or a res:// path), n (times it happened, 0 not yet),
## "output" for crafted items (the window names them)}.
static func pages(state: GameState, book: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var life := func(key: String) -> int: return int(state.lifetime.get(key, 0))
	match book:
		"recipes", "fish", "harvest":
			for item: ItemData in entries(state, book):
				out.append({"id": String(item.id), "name": item.display_name, "icon": String(item.id), "n": times(state, book, item)})
		"trees":
			var growing: Dictionary = {}
			for plot: String in state.orchard:
				growing[String((state.orchard[plot] as Dictionary).get("tree", ""))] = true
			var trees: Array = state.tree_types.values()
			trees.sort_custom(func(a: TreeData, b: TreeData) -> bool: return a.unlock_level < b.unlock_level or (a.unlock_level == b.unlock_level and String(a.id) < String(b.id)))
			for t: TreeData in trees:
				var n: int = life.call("plant_" + String(t.id))
				out.append({"id": String(t.id), "name": t.display_name, "icon": String(t.fruit), "n": maxi(n, 1 if growing.has(String(t.id)) else 0)})
		"animals":
			for d: FarmBuildingData in MarketRules.farm_buildings():
				if d.kind == "pen":
					out.append({"id": String(d.id), "name": d.display_name, "icon": d.icon if not d.icon.is_empty() else String(d.product),
						"n": int(state.animals_bought.get(String(d.id), 0))})
			for f: ForestFindData in MarketRules.all_finds():
				if f.group in WILD_GROUPS:
					# (polish-04 #22: the animal's own picture, from its model)
					out.append({"id": String(f.id), "name": f.display_name, "icon": Icons.find_picture(f),  # (D889)
						"n": life.call("find_" + String(f.id))})
		"forest":
			for f: ForestFindData in MarketRules.all_finds():
				if not f.group in WILD_GROUPS:
					out.append({"id": String(f.id), "name": f.display_name, "icon": String(f.item), "n": life.call("find_" + String(f.id))})
		"imports":
			for id: String in Ships.IMPORTS:
				var it: ItemData = state.items.get(StringName(id)) as ItemData
				if it != null:
					out.append({"id": id, "name": it.display_name, "icon": id, "n": life.call("import_" + id)})
		"crafted":
			var seen: Dictionary = {}
			for r: RecipeData in state.recipes.values():
				if r.workshop == &"craft_table" and not seen.has(r.output):
					seen[r.output] = true
					out.append({"id": String(r.output), "name": String(r.output), "icon": String(r.output), "n": life.call("make_" + String(r.output)),
						"output": r})
		"decor":
			var placed: Dictionary = {}
			for p: Variant in state.market_pieces:
				placed[String((p as Dictionary).get("id", ""))] = true
			for d: BuildPieceData in MarketGrid.all_pieces():
				if d.category == BuildPieceData.Category.DECORATION and not d.fixed:
					var n: int = life.call("place_" + String(d.id))
					out.append({"id": String(d.id), "name": d.display_name, "icon": "catalog_" + String(d.id).trim_prefix("decor_"),
						"n": maxi(n, 1 if placed.has(String(d.id)) else 0)})
			var furnished: Dictionary = {}
			for it: Variant in (state.house_rooms.get("_items", []) as Array):
				furnished[String((it as Dictionary).get("piece", ""))] = true
			for piece: String in HouseRules.FURNITURE:
				out.append({"id": "furniture_" + piece, "name": String(HouseRules.FURNITURE[piece][0]), "icon": "furniture_" + piece,
					"n": maxi(life.call("furnish_" + piece), 1 if furnished.has(piece) else 0)})
		"rare":
			# D1184 (the owner: "add the normal customers too; one counts once the player has talked to them, delivered
			# their request and filled their hearts"): every customer, found once their three steps are done
			for prof: CustomerProfile in all_customers():
				if prof.tier == null or prof.character == null:
					continue
				var portrait: String = "res://assets/textures/portraits/%s.png" % String(prof.character.id)
				var st: Array[bool] = customer_steps(state, String(prof.id))
				out.append({"id": String(prof.id), "name": prof.character.display_name, "icon": portrait,
					# (D1220, the owner: "in the collection only once all their hearts are filled")
					"n": 1 if st[2] else 0, "tier": int(prof.tier.tier), "met": int(state.met.get(String(prof.id), 0)),
					"steps": st})
			out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.tier) < int(b.tier) or (int(a.tier) == int(b.tier) and String(a.id) < String(b.id)))
	return out


## D1220: every customer: the town's and the island's.
static func all_customers() -> Array[CustomerProfile]:
	var out: Array[CustomerProfile] = CustomerBook.load_profiles()
	out.append_array(CustomerBook.load_profiles("res://data/customers_island"))
	return out


## D1184: a customer's three steps to the collection: [talked with, a request or order of theirs delivered, their
## hearts filled once]. (Hearts come only from deliveries, so hearts given before D1184 count as a delivery.)
static func customer_steps(state: GameState, who: String) -> Array[bool]:
	var full: bool = int(state.lifetime.get("hearts_full_" + who, 0)) > 0 or int(state.hearts.get(who, 0)) >= 10
	var delivered: bool = int(state.lifetime.get("request_done_" + who, 0)) > 0 or int(state.hearts.get(who, 0)) > 0 or full
	return [int(state.lifetime.get("talked_" + who, 0)) > 0, delivered, full]


## D802: the rewards waiting to be claimed in a book (half, whole), or in every book with "".
static func claimable(state: GameState, book: String = "") -> int:
	var n: int = 0
	for b: String in ORDER:
		if not book.is_empty() and b != book:
			continue
		var ps: Array[Dictionary] = pages(state, b)  # (D953: the pages made once, not twice)
		var total: int = ps.size()
		if total == 0:
			continue
		var have: int = 0
		for pg: Dictionary in ps:
			have += 1 if int(pg.n) > 0 else 0
		if have >= int(ceil(total / 2.0)) and not state.books_claimed.has(b + ":half"):
			n += 1
		if have >= total and not state.books_claimed.has(b + ":all"):
			n += 1
	return n
