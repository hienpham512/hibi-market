class_name TempleRules
extends RefCounted
## D830 (the owner: "the NPCs go to the temples to pray: they buy goods from a store nearby and put them in the
## temple; the night customers go too and put night coins in the donation box, the same as the humans; the player can
## collect the donations; sometimes there are materials"). Every temple or shrine standing in the market (TEMPLES) has
## a donation box. A customer who prays there leaves: by day coins (more from rarer guests), by night kokorozuke, now
## and then a material; the good they bought on the way is the offering (counted). The box holds up to BOX_MOST.
## Saved in GameState.donations: {temple uid: {coins, kokoro, items: {id: n}, prayers}}.
## Requests: temple_offer {temple, night, tier, item} (a visitor's prayer) · temple_collect {temple} ("" every box).

const TEMPLES: Array[String] = ["ruin_temple", "inari_shrine", "decor_shrine_mini_a", "decor_jizo_statue_a"]
const DAY_COINS: Vector2i = Vector2i(4, 14)
const TIER_COINS: int = 6            # (more a tier: rare guests give more)
const NIGHT_KOKORO_CHANCE: float = 0.55
const MATERIAL_CHANCE: float = 0.08
## D839: once the island's shrine is restored, a night prayer leaves a piece of sea glass this often.
const SEA_GLASS_CHANCE: float = 0.25
const MATERIALS: Array[String] = ["plank", "rope", "stone", "nail", "bamboo", "iron_ore", "clay"]
const BOX_MOST: int = 2500           # (coins a box holds; past it, prayers still count, the box is full)
const PRAY_CHANCE_DAY: float = 0.22
const PRAY_CHANCE_NIGHT: float = 0.32

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"temple_offer", &"temple_collect"]:
		backend.register(action, Callable(self, "_" + String(action)))


static func box(state: GameState, temple: String) -> Dictionary:
	return (state.donations.get(temple, {}) as Dictionary)


## What every box holds together: {coins, kokoro, items, prayers}.
static func total(state: GameState) -> Dictionary:
	var out: Dictionary = {"coins": 0, "kokoro": 0, "items": {}, "prayers": 0}
	for k: Variant in state.donations:
		var b: Dictionary = state.donations[k]
		out.coins = int(out.coins) + int(b.get("coins", 0))
		out.kokoro = int(out.kokoro) + int(b.get("kokoro", 0))
		out.prayers = int(out.prayers) + int(b.get("prayers", 0))
		for id: Variant in (b.get("items", {}) as Dictionary):
			out.items[id] = int((out.items as Dictionary).get(id, 0)) + int(b.items[id])
	return out


static func has_any(state: GameState) -> bool:
	var t: Dictionary = total(state)
	return int(t.coins) > 0 or int(t.kokoro) > 0 or not (t.items as Dictionary).is_empty()


func _temple_offer(r: BackendRequest) -> BackendResult:
	var temple := String(r.payload.get("temple", ""))
	if temple.is_empty():
		return BackendResult.refuse("", &"bad_request")
	var night: bool = bool(r.payload.get("night", false))
	var tier: int = clampi(int(r.payload.get("tier", 0)), 0, 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(temple + str(game.now()) + str(r.request_id))
	var b: Dictionary = (game.donations.get(temple, {}) as Dictionary).duplicate(true)
	b["prayers"] = int(b.get("prayers", 0)) + 1
	var gave: Dictionary = {}
	if int(b.get("coins", 0)) < BOX_MOST:
		if night and rng.randf() < NIGHT_KOKORO_CHANCE:
			b["kokoro"] = int(b.get("kokoro", 0)) + 1 + (1 if tier >= 3 else 0)
			gave["kokoro"] = 1
		else:
			var c: int = rng.randi_range(DAY_COINS.x, DAY_COINS.y) + TIER_COINS * tier
			b["coins"] = mini(BOX_MOST, int(b.get("coins", 0)) + c)
			gave["coins"] = c
		if rng.randf() < MATERIAL_CHANCE:
			var m: String = MATERIALS[rng.randi() % MATERIALS.size()]
			if game.items.has(StringName(m)):
				var items: Dictionary = b.get("items", {})
				items[m] = int(items.get(m, 0)) + 1
				b["items"] = items
				gave["item"] = m
		if night and IslandRules.restored(game, "islet_shrine") and rng.randf() < SEA_GLASS_CHANCE:
			var items2: Dictionary = b.get("items", {})  # (D839: the sea's spirits leave sea glass)
			items2["sea_glass"] = int(items2.get("sea_glass", 0)) + 1
			b["items"] = items2
			gave["sea_glass"] = 1
	game.donations[temple] = b
	game.record(&"prayer")
	var item := String(r.payload.get("item", ""))
	if not item.is_empty():
		game.record(&"offering")
	game.notify()
	return BackendResult.accept("", gave)


func _temple_collect(r: BackendRequest) -> BackendResult:
	var temple := String(r.payload.get("temple", ""))
	var keys: Array = game.donations.keys() if temple.is_empty() else [temple]
	var got: Dictionary = {"coins": 0, "kokoro": 0, "items": {}}
	for k: Variant in keys:
		var b: Dictionary = game.donations.get(k, {})
		got.coins = int(got.coins) + int(b.get("coins", 0))
		got.kokoro = int(got.kokoro) + int(b.get("kokoro", 0))
		for id: Variant in (b.get("items", {}) as Dictionary):
			got.items[id] = int((got.items as Dictionary).get(id, 0)) + int(b.items[id])
		var kept: int = int(b.get("prayers", 0))
		game.donations[k] = {"prayers": kept}
	if int(got.coins) == 0 and int(got.kokoro) == 0 and (got.items as Dictionary).is_empty():
		return BackendResult.refuse("", &"nothing_ready")
	game.coins += int(got.coins)
	game.fox += int(got.kokoro)
	game.earn("donations", int(got.coins), int(got.kokoro))
	for id: Variant in (got.items as Dictionary):
		game.add_item(StringName(String(id)), int(got.items[id]))
	game.notify()
	return BackendResult.accept("", got)
