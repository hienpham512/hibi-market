class_name Voyages
extends RefCounted
## Grandmother's mothership and its crew: the only way to Hoshimi-jima.
## D1375 (the owner, 21 Dec: "remove the loading screen of the ship, the ticket stalls, the tourist features; to unlock
## the ship to the island just click the mothership at the port; to go to the island first unlock the mothership,
## then hire the captain and sailors, then it's ready"):
## - **The mothership** (level 10, the port repaired) waits under its tarp at the port: clicked, its window unlocks it
##   once for MOTHERSHIP_COST (coins, kokorozuke, materials).
## - **The crew**: the captain, then the sailors, each hired once (CREW: coins and goods). No wages, no debt: cozy.
## - **Ready** (mothership + captain + sailors): `travel {to: "island"|"mainland"}` takes the player there at once (no
##   voyage screen, no tickets, no passengers). While on the island the mainland's staff keep working.
## The old ticket office, passengers, voyage events, wages and debt (D1252–D1255) are gone; an old save's are dropped.
## Saved in GameState.sea: {mothership, on_island, been, crew: {role: {hired_at}}}.
## Requests: unlock_mothership · hire_crew {role} · travel {to}.

const OPEN_LEVEL: int = 10
const MOTHERSHIP_COST: Dictionary = {"coins": 88888, "kokoro": 666,
	"items": {"wood": 300, "stone": 200, "bamboo": 100, "rope": 80, "iron_ore": 50}}  # (D1365: no koban)
## The crew, hired in this order: role -> what the hire costs.
const CREW: Dictionary = {
	"captain": {"coins": 5000, "rope": 30, "plank": 30},
	"sailors": {"coins": 4000, "rope": 20, "mochi": 10},  # (D1380: all farm-made: mochi from the sweets kitchen, not onigiri)
}
const CREW_ORDER: Array[String] = ["captain", "sailors"]
## Old save keys (tickets, passengers, voyages, wages, debt) dropped once.
const OLD_KEYS: Array[String] = ["office", "sold_at", "queue", "waiting", "waiting_since", "cap_level", "crew_paid_day",
	"crew_stopped", "debt", "voyage", "trips", "queue_told", "full_told"]

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"unlock_mothership", &"travel", &"hire_crew"]:
		backend.register(action, Callable(self, "_" + String(action)))


## An old save's tickets, passengers, voyages and wages dropped; its hired crew kept (the sailors: any of the old
## sailor, lookout or cook).
static func migrate(state: GameState) -> void:
	if state.sea.is_empty():
		return
	for k: String in OLD_KEYS:
		state.sea.erase(k)
	for k: String in ["requests", "made_at", "next_at", "req_n", "preorders", "friend", "liner_seen"]:
		state.sea.erase(k)  # (D1373, D1375: import requests, pre-orders, contracts, the liner)
	state.ships.erase("trader")
	state.ships.erase("cargo")
	var crew: Dictionary = state.sea.get("crew", {})
	for old: String in ["sailor", "lookout", "cook"]:
		if crew.has(old):
			if not crew.has("sailors"):
				crew["sailors"] = crew[old]
			crew.erase(old)
	if not crew.is_empty():
		state.sea["crew"] = crew


static func mothership(state: GameState) -> bool:
	return bool(state.sea.get("mothership", false))


static func on_island(state: GameState) -> bool:
	return bool(state.sea.get("on_island", false))


static func crew_hired(state: GameState, role: String) -> bool:
	return (state.sea.get("crew", {}) as Dictionary).has(role)


## The next crew role to hire ("" when all are aboard).
static func next_crew(state: GameState) -> String:
	for role: String in CREW_ORDER:
		if not crew_hired(state, role):
			return role
	return ""


## The mothership unlocked and its whole crew aboard: the island can be reached.
static func ready(state: GameState) -> bool:
	return mothership(state) and next_crew(state).is_empty()


## Why the mothership can't be unlocked now ("" it can).
static func can_unlock(state: GameState) -> String:
	if state.level < OPEN_LEVEL or not SeaTrade.port_ready(state):
		return "locked"
	if mothership(state):
		return "already"
	if state.coins < int(MOTHERSHIP_COST.coins):
		return "not_enough_coins"
	if state.kokorozuke < int(MOTHERSHIP_COST.kokoro):
		return "not_enough_fox"
	for item: Variant in MOTHERSHIP_COST.items:
		if state.count(StringName(String(item))) < int(MOTHERSHIP_COST.items[item]):
			return "not_enough_materials"
	return ""


func _unlock_mothership(_r: BackendRequest) -> BackendResult:
	var why: String = can_unlock(game)
	if not why.is_empty():
		return BackendResult.refuse("", StringName(why))
	game.coins -= int(MOTHERSHIP_COST.coins)
	game.kokorozuke -= int(MOTHERSHIP_COST.kokoro)
	game.spend("mothership", int(MOTHERSHIP_COST.coins), int(MOTHERSHIP_COST.kokoro))
	for item: Variant in MOTHERSHIP_COST.items:
		game.add_item(StringName(String(item)), -int(MOTHERSHIP_COST.items[item]))
	game.sea["mothership"] = true
	game.add_xp(500)
	game.record(&"mothership")
	game.notify()
	return BackendResult.accept("", {"mothership": true})


## Why this crew role can't be hired now ("" it can).
static func can_hire(state: GameState, role: String) -> String:
	if not CREW.has(role):
		return "bad_request"
	if not mothership(state):
		return "locked"
	if crew_hired(state, role):
		return "already"
	if next_crew(state) != role:
		return "captain_first"
	var cost: Dictionary = CREW[role]
	if state.coins < int(cost.get("coins", 0)):
		return "not_enough_coins"
	for k: Variant in cost:
		if String(k) != "coins" and state.count(StringName(String(k))) < int(cost[k]):
			return "not_enough_materials"
	return ""


func _hire_crew(r: BackendRequest) -> BackendResult:
	var role := String(r.payload.get("role", ""))
	var why: String = can_hire(game, role)
	if not why.is_empty():
		return BackendResult.refuse("", StringName(why))
	var cost: Dictionary = CREW[role]
	for k: Variant in cost:
		if String(k) == "coins":
			game.coins -= int(cost[k])
			game.spend("crew", int(cost[k]))
		else:
			game.add_item(StringName(String(k)), -int(cost[k]))
	var crew: Dictionary = game.sea.get("crew", {})
	crew[role] = {"hired_at": game.now()}
	game.sea["crew"] = crew
	game.record(StringName("crew_" + role))
	if ready(game):
		game.record(&"crew_ready")
	game.add_xp(100)
	game.notify()
	return BackendResult.accept("", {"role": role, "ready": ready(game)})


func _travel(r: BackendRequest) -> BackendResult:
	var to := String(r.payload.get("to", ""))
	if not mothership(game):
		return BackendResult.refuse("", &"locked")
	if to == "island" and not ready(game):
		return BackendResult.refuse("", &"no_crew")
	if to not in ["island", "mainland"] or (to == "island") == on_island(game):
		return BackendResult.refuse("", &"already")
	game.sea["on_island"] = to == "island"
	var first: bool = to == "island" and not bool(game.sea.get("been", false))
	game.sea["been"] = true
	if to == "island":
		game.record(&"island_sail")
	game.notify()
	return BackendResult.accept("", {"to": to, "first": first})
