class_name RareSeeds
extends RefCounted
## D254 (overnight list 2.3): rare seeds and trees that drop at random from delivered orders and customers' visits;
## rarer customers give better odds, and a Rare (or rarer) customer's long order a little more. A seed drop is a
## packet of a rare crop (ItemData.rare); a tree drop is a rare decoration tree for the market (crimson maple,
## sakura), put in the build inventory. Every rare thing found is remembered (game.rare_seeds) for the Collections.

## Chance by tier, Common … Legendary (first guesses).
const CHANCE: Array[float] = [0.01, 0.02, 0.05, 0.08, 0.12, 0.2]
const ORDER_BONUS: float = 0.05
## The rare trees: build piece ids (market decorations).
const TREES: Array[String] = ["decor_tree_maple_a", "decor_sakura"]
const TREE_SHARE: float = 0.25


static func rare_crops(game: GameState) -> Array[ItemData]:
	var out: Array[ItemData] = []
	for item: ItemData in game.items.values():
		if item.rare:
			out.append(item)
	out.sort_custom(func(a: ItemData, b: ItemData) -> bool: return String(a.id) < String(b.id))
	return out


## Rolls a drop and grants it (rules side only). Returns {"kind": "seed"|"tree", "id", "count"} or {}.
static func roll(game: GameState, tier: int, from_order: bool, salt: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(salt + str(game.now()) + str(game.coins))
	var chance: float = CHANCE[clampi(tier, 0, CHANCE.size() - 1)] + (ORDER_BONUS if from_order and tier >= RarityTier.Tier.RARE else 0.0)
	if rng.randf() >= chance:
		return {}
	return grant(game, rng)


static func grant(game: GameState, rng: RandomNumberGenerator) -> Dictionary:
	if rng.randf() < TREE_SHARE:
		var tree: String = TREES[rng.randi() % TREES.size()]
		game.build_inventory[tree] = int(game.build_inventory.get(tree, 0)) + 1
		game.rare_seeds[tree] = int(game.rare_seeds.get(tree, 0)) + 1
		return {"kind": "tree", "id": tree, "count": 1}
	var crops: Array[ItemData] = rare_crops(game)
	if crops.is_empty():
		return {}
	var crop: ItemData = crops[rng.randi() % crops.size()]
	var n: int = 1 + (1 if rng.randf() < 0.3 else 0)
	game.seeds[String(crop.id)] = int(game.seeds.get(String(crop.id), 0)) + n
	game.rare_seeds[String(crop.id)] = int(game.rare_seeds.get(String(crop.id), 0)) + n
	return {"kind": "seed", "id": String(crop.id), "count": n}


# --- D417 (the owner 12 Dec: "the rare seeds and trees can be bought at Tama's store, paid with the night customers'
# tips (kokorozuke), medium expensive") ---------------------------------------------------------------------------------

## Seeds in a rare packet; a rare tree's price.
const PACK: int = 3
const TREE_PRICE: int = 15


## A rare crop's packet in kokorozuke: its worth, 4 at the least, 12 at the most.
static func seed_price(item: ItemData) -> int:
	return clampi(int(round(float(item.price) / 15.0)), 4, 12)


## buy_rare {kind: "seed" | "tree", id}: paid in kokorozuke; a seed packet into the seeds, a tree into the build store.
## D505 (the owner: "kokoro items have no quantity, unlike coin ones"): `qty` packets or trees at once (1–99).
static func buy(game: GameState, kind: String, id: String, qty: int = 1) -> BackendResult:
	qty = clampi(qty, 1, 99)
	var price: int = 0
	if kind == "tree":
		if not TREES.has(id):
			return BackendResult.refuse("", &"bad_request")
		price = TREE_PRICE
	else:
		var item: ItemData = game.items.get(StringName(id)) as ItemData
		if item == null or not item.rare:
			return BackendResult.refuse("", &"bad_request")
		price = seed_price(item)
	price *= qty
	if game.kokorozuke < price:
		return BackendResult.refuse("", &"not_enough_fox")
	game.kokorozuke -= price
	game.spend("rare_shop", 0, price)
	if kind == "tree":
		game.build_inventory[id] = int(game.build_inventory.get(id, 0)) + qty
	else:
		game.seeds[id] = int(game.seeds.get(id, 0)) + PACK * qty
	var got: int = qty if kind == "tree" else PACK * qty
	game.rare_seeds[id] = int(game.rare_seeds.get(id, 0)) + got
	game.notify()
	return BackendResult.accept("", {"kind": kind, "id": id, "count": got, "paid": price})

