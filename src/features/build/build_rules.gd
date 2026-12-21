class_name BuildRules
extends RefCounted
## Polish-03 #7 (the owner: "if the session includes items bought in the shop, the confirmation shows the total cost
## and a list (item, quantity, price); the player chooses to pay or not. One request for the whole session's
## purchases"): the build mode's shop puts things in a cart while building; Done pays for the whole cart in one
## request, and what was bought goes into the player's own stock (then the pieces placed from it are set down).
##   pay_build_cart {items: [{key, qty}]}      key: "decor:<model>" | "stall:<id>" | "sapling:<tree>" |
##                                             "piece:<market piece>" | "furniture:<piece>"; prices from the data,
##                                             never from the request
##   sell_decor {model, index | added}         polish-03 #8: a farm decoration sold back for half its price (it must
##                                             stand there: the layout's own piece at `index`, or the player's
##                                             `added` one), taken off the farm by the rule itself
## Keys a place's shop sells are listed by `price_of`; an unknown key refuses the whole cart.

const FARM_LAYOUT: String = "res://data/farm/farm_base.tres"
const CATALOG: String = "res://data/catalog/catalog.tres"

var game: GameState
var _catalog: DecorCatalog
var _farm_models: Array = []  # (the farm layout's own pieces' model paths, by index: what stands where at first)


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"pay_build_cart", &"sell_decor"]:
		backend.register(action, Callable(self, "_" + String(action)))


func _no(error: StringName) -> BackendResult:
	return BackendResult.refuse("", error)


func _catalog_entry(key: String) -> Dictionary:
	if _catalog == null:
		_catalog = load(CATALOG) as DecorCatalog
	if _catalog == null:
		return {}
	for e: Dictionary in _catalog.entries:
		if GamePlay.entry_key(e) == key:
			return e
	return {}


## What one of `key` costs and the level it opens at: Vector2i(coins, level); (-1, 0) if nothing is sold by that key.
func price_of(key: String) -> Vector2i:
	if key.begins_with("decor:") or key.begins_with("stall:"):
		var e: Dictionary = _catalog_entry(key.trim_prefix("decor:"))
		return Vector2i(int(e.cost), int(e.get("unlock", 1))) if not e.is_empty() else Vector2i(-1, 0)
	if key.begins_with("sapling:"):
		var t: TreeData = game.tree_types.get(StringName(key.trim_prefix("sapling:"))) as TreeData
		return Vector2i(t.sapling_cost, t.unlock_level) if t != null else Vector2i(-1, 0)
	if key.begins_with("piece:"):
		var d: BuildPieceData = MarketGrid.piece_data(StringName(key.trim_prefix("piece:")))
		return Vector2i(d.cost, d.unlock_level) if d != null and not d.fixed else Vector2i(-1, 0)
	if key.begins_with("furniture:"):
		var piece: String = key.trim_prefix("furniture:")
		return Vector2i(int(HouseRules.FURNITURE[piece][1]), 1) if HouseRules.FURNITURE.has(piece) else Vector2i(-1, 0)
	if key.begins_with("plot:"):  # (polish-03 #30: a plot, paddy or pond to place anywhere on the farm)
		var kind: String = key.trim_prefix("plot:")
		if not kind in ["plot", "paddy", "pond"]:
			return Vector2i(-1, 0)
		if kind != "pond" and not FarmLandRules.can_place_more(game, kind == "paddy"):
			return Vector2i(-1, 0)
		return FarmLandRules.price(game, kind == "paddy", kind)
	if key.begins_with("building:"):  # (polish-03 #14; D510: several of each, the next one dearer, at most 4)
		var b: FarmBuildingData = MarketRules.farm_building(key.trim_prefix("building:"))
		if b == null:
			return Vector2i(-1, 0)
		if MarketRules.copy_block(game, String(b.id)) != &"":  # (D510b: the ones there fully upgraded first)
			return Vector2i(-1, 0)
		return Vector2i(MarketRules.copy_price(game, String(b.id)), b.unlock_level)
	return Vector2i(-1, 0)


func _grant(key: String, qty: int) -> void:
	if key.begins_with("decor:") or key.begins_with("stall:") or key.begins_with("building:") or key.begins_with("plot:"):
		var k: String = key.trim_prefix("decor:")
		game.decor_owned[k] = int(game.decor_owned.get(k, 0)) + qty
	elif key.begins_with("sapling:"):
		var t: String = key.trim_prefix("sapling:")
		game.saplings[t] = int(game.saplings.get(t, 0)) + qty
	elif key.begins_with("piece:"):
		var p: String = key.trim_prefix("piece:")
		game.build_inventory[p] = int(game.build_inventory.get(p, 0)) + qty
	elif key.begins_with("furniture:"):
		var box: Dictionary = game.house_rooms.get("_box", {})
		var f: String = key.trim_prefix("furniture:")
		box[f] = int(box.get(f, 0)) + qty
		game.house_rooms["_box"] = box


func _pay_build_cart(r: BackendRequest) -> BackendResult:
	var items: Array = r.payload.get("items", [])
	if items.is_empty():
		return _no(&"bad_request")
	var total: int = 0
	var lines: Array = []
	for it: Variant in items:
		if not it is Dictionary:
			return _no(&"bad_request")
		var key := String(it.get("key", ""))
		var qty: int = int(it.get("qty", 0))
		var price: Vector2i = price_of(key)
		if price.x < 0 or qty <= 0 or qty > 999 or (key.begins_with("building:") and qty != 1):
			return _no(&"bad_request")
		if price.y > game.level:
			return _no(&"locked")
		if key.begins_with("piece:"):  # (D778: a second shop of a kind once the first is fully upgraded, one at a time)
			var block: StringName = MarketRules.shop_copy_block(game, key.trim_prefix("piece:"))
			if block != &"" or (qty > 1 and _is_shop(key.trim_prefix("piece:"))):
				return _no(&"shop_waiting" if block == &"waiting" else (&"shop_upgrade" if block == &"upgrade" else &"bad_request"))
		if key.begins_with("plot:"):  # (each one dearer than the last, as if bought one by one)
			var kind: String = key.trim_prefix("plot:")
			var spec: Array = {"plot": FarmLandRules.EXTRA_FIELD, "paddy": FarmLandRules.EXTRA_PADDY, "pond": FarmLandRules.EXTRA_POND}[kind]
			for k: int in qty:
				total += price.x + int(spec[1]) * k
			lines.append([key, qty])
			continue
		total += price.x * qty
		lines.append([key, qty])
	if game.coins < total:
		return _no(&"not_enough_coins")
	game.coins -= total
	game.spend("build", total)
	for line: Array in lines:
		_grant(String(line[0]), int(line[1]))
		if String(line[0]).begins_with("decor:") or String(line[0]).begins_with("stall:"):
			game.record(&"buy_decor")
	game.notify()
	return BackendResult.accept("", {"total": total})


static func _is_shop(piece_id: String) -> bool:
	var d: BuildPieceData = MarketGrid.piece_data(StringName(piece_id))
	return d != null and d.town != &"" and d.category in [BuildPieceData.Category.STALL, BuildPieceData.Category.STORE, BuildPieceData.Category.RESTAURANT]


func _farm_model(i: int) -> String:
	if _farm_models.is_empty():
		var lay := load(FARM_LAYOUT) as PlaceLayout
		if lay != null:
			for p: PlacePiece in lay.pieces:
				_farm_models.append(p.model.resource_path if p.model != null else "")
	return String(_farm_models[i]) if i >= 0 and i < _farm_models.size() else ""


func _sell_decor(r: BackendRequest) -> BackendResult:
	var model := String(r.payload.get("model", ""))
	var e: Dictionary = _catalog_entry(model)
	if e.is_empty() or String(e.kind) != "decor":
		return _no(&"bad_request")
	var place := StringName(String(r.payload.get("place", "farm")))  # (D1319: the island's decorations too)
	if not place in [&"farm", &"island"]:
		return _no(&"bad_request")
	var edits: Dictionary = game.place_edits(place)
	if place != &"farm" and not r.payload.has("added"):
		return _no(&"bad_request")  # (only what the player set down there)
	if r.payload.has("added"):
		var k: int = int(r.payload.added)
		if k < 0 or k >= (edits.added as Array).size():
			return _no(&"bad_request")
		var a: Dictionary = edits.added[k]
		if String(a.model) != model or bool(a.get("removed", false)):
			return _no(&"bad_request")
		a.removed = true
	else:
		var i: int = int(r.payload.get("index", -1))
		if _farm_model(i) != model:
			return _no(&"bad_request")
		var was: Variant = (edits.pieces as Dictionary).get(str(i))
		if was != null and (was as Array).size() > 3 and bool(was[3]):
			return _no(&"bad_request")  # (already gone)
		edits.pieces[str(i)] = [float(r.payload.get("x", 0.0)), float(r.payload.get("z", 0.0)), float(r.payload.get("yaw", 0.0)), true]
	var back: int = int(e.cost) / 2
	game.coins += back
	game.earn("sold_pieces", back)
	game.notify()
	return BackendResult.accept("", {"coins": back})
