class_name StateDiff
extends RefCounted
## Polish-01 items 6–7: what an action changes, read from the game itself so every purchase, sale, trade and reward
## is described the same way without a hand-written price per action.
##   StateDiff.dry_run(game, action, payload) -> {result, changes, coins_after, kokorozuke_after}: the rule run on a
##     copy of the game (the same validation the real request gets), so a confirmation shows exactly what will happen.
##   StateDiff.snapshot(game) / StateDiff.between(before, after): what an accepted request gave (the reward card).
## A change is [kind ("coins", "kokorozuke", "item", "seed", "sapling", "farm_item", "piece"), id, amount (+/-)].

const BAGS: Dictionary = {"item": "storehouse", "seed": "seeds", "sapling": "saplings", "farm_item": "farm_items",
	"piece": "build_inventory"}


static func snapshot(game: GameState) -> Dictionary:
	var s: Dictionary = {"coins": game.coins, "kokorozuke": game.kokorozuke}
	for kind: String in BAGS:
		var bag: Variant = game.get(String(BAGS[kind]))
		s[kind] = (bag as Dictionary).duplicate(true) if bag is Dictionary else {}
	return s


static func between(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for money: String in ["coins", "kokorozuke"]:
		var d: int = int(b.get(money, 0)) - int(a.get(money, 0))
		if d != 0:
			out.append([money, money, d])
	for kind: String in BAGS:
		var before: Dictionary = a.get(kind, {})
		var after: Dictionary = b.get(kind, {})
		var keys: Dictionary = {}
		for k: Variant in before:
			keys[k] = true
		for k: Variant in after:
			keys[k] = true
		for k: Variant in keys:
			var d: int = _count(after.get(k, 0)) - _count(before.get(k, 0))
			if d != 0:
				out.append([kind, String(k), d])
	return out


static func _count(v: Variant) -> int:
	if v is int or v is float:
		return int(v)
	if v is Array:
		return (v as Array).size()
	return 0


## Runs the action on a copy of the game: the real rule, nothing kept.
static func dry_run(game: GameState, action: StringName, payload: Dictionary) -> Dictionary:
	var copy := GameState.new()
	copy.saving = false
	for data: String in ["items", "recipes", "town_types", "farm_item_types", "tree_types", "staff_types"]:
		copy.set(data, game.get(data))
	copy.from_dict(game.to_dict().duplicate(true))
	var backend := LocalBackend.new()
	MarketRules.new(copy).register(backend)
	var before: Dictionary = snapshot(copy)
	var result: BackendResult = backend.submit(BackendRequest.new(action, payload.duplicate(true)))
	var out: Dictionary = {"result": result, "changes": between(before, snapshot(copy)), "coins_after": copy.coins,
		"kokorozuke_after": copy.kokorozuke}
	copy.free()
	return out


## Whether the changes spend or give something away (a purchase, a sale or a trade: worth confirming).
static func spends(changes: Array) -> bool:
	for c: Array in changes:
		if int(c[2]) < 0:
			return true
	return false
