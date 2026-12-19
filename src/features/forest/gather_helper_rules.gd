class_name GatherHelper
extends RefCounted
## D808 (the owner: "the gathering job: he goes to the forest and clears it, with an allowance he can spend on more
## clearing tools; he goes round the forest using all the tools in the storehouse; when they are used up he buys one of
## each and goes on; out of tools and money: a card and a notification. Each clearing depends on the skill tree and his
## level: by default 15 s a tree, 12 s a rock…; works 2 h (game time), rests 30 min; the contract doesn't renew itself;
## opens at level 8"):
## - the Gathering job opens at Town level 8; assigning it starts a contract of one game day, which ends on its own;
## - on the job he works two game hours, then rests half an hour, again and again, from when the contract began;
## - one forest spot at a time (trees, rocks, bamboo, digging, plants and fruit; never the net's or the trap's), each
##   taking its own seconds (SECONDS), shorter with his level and the Gathering skills;
## - the spot's tool from the storehouse; none left: one bought from his allowance (coins the player gave him, kept
##   on his record, given back when he is let go); neither: refused `needs_allowance` (the game shows the card).
## Requests: gather_turn {by, spot} (his pace, shift, contract and tool; then the usual `gather` by him does the
## work); set_allowance {who, coins} (coins moved between the purse and his allowance).

const UNLOCK_LEVEL: int = 8
const GAME_HOUR: int = MarketRules.MARKET_SECONDS / 24  # (a game hour: 60 s)
const WORK: int = 2 * GAME_HOUR
const REST: int = GAME_HOUR / 2
const CONTRACT: int = MarketRules.MARKET_SECONDS  # (one game day)
## Seconds a clearing takes, by the spot's group, at level 1 without skills.
## (D1193, the owner: "increase the time of the helper's farming in the forest"): twice what it was (15, 12, 12, 10; 8).
const SECONDS: Dictionary = {"tree": 30.0, "rock": 24.0, "bamboo": 24.0, "dig": 20.0}
const PLANT_SECONDS: float = 16.0  # (herbs, flowers, forage, fruit, berries, wild hives)
const NOT_HIS: Array[String] = ["net", "tool_trap"]  # (catching, not clearing)
const ALLOWANCE_MOST: int = 100000

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"gather_turn", &"set_allowance"]:
		backend.register(action, Callable(self, "_" + String(action)))


## Whether he clears this kind of spot (not one caught with the net or a trap, nor one calmed with food).
static func clears(state: GameState, find: ForestFindData) -> bool:
	return find != null and not NOT_HIS.has(String(find.tool)) and not state.items.has(find.tool)


## Seconds one clearing of this spot takes him: its group's, shorter with his level (+10% a level) and the Gathering
## skills (their bonus as speed too).
static func seconds_for(state: GameState, who: String, find: ForestFindData) -> int:
	var base: float = float(SECONDS.get(String(find.group), PLANT_SECONDS))
	var level: int = int((state.staff.get(who, {}) as Dictionary).get("level", 1))
	var speed: float = (1.0 + 0.1 * float(maxi(0, level - 1))) * (1.0 + MarketRules.skill_bonus(state, "gather_yield"))
	return maxi(3, int(round(base / speed)))


## "" while he works; "resting", "contract_over" or "no_contract" otherwise.
static func status(state: GameState, who: String) -> String:
	var s: Dictionary = state.staff.get(who, {})
	if not s.has("gather_until"):
		return "no_contract"
	# (D1062, the owner: "update his contract like the other helpers: a fee, paid by the day, renewed by itself": it no
	# longer ends: his daily wage keeps him, as every helper; his shifts of work and rest go on from when it began)
	var phase: int = posmod(state.now() - int(s.get("gather_from", 0)), WORK + REST)
	return "resting" if phase >= WORK else ""


## Seconds until he works again (resting), else 0.
static func rest_left(state: GameState, who: String) -> int:
	var s: Dictionary = state.staff.get(who, {})
	var phase: int = posmod(state.now() - int(s.get("gather_from", 0)), WORK + REST)
	return WORK + REST - phase if phase >= WORK else 0


static func contract_left(state: GameState, who: String) -> int:
	return maxi(0, int((state.staff.get(who, {}) as Dictionary).get("gather_until", 0)) - state.now())


static func allowance(state: GameState, who: String) -> int:
	return int((state.staff.get(who, {}) as Dictionary).get("allowance", 0))


## His contract from now (assigning the job, or renewing it).
static func start_contract(state: GameState, who: String) -> void:
	state.staff[who]["gather_from"] = state.now()
	state.staff[who]["gather_until"] = state.now() + CONTRACT
	(state.staff[who] as Dictionary).erase("clear_next")


# --- requests -----------------------------------------------------------------------------------------------------------

func _gather_turn(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("by", ""))
	var spot := String(r.payload.get("spot", ""))
	if not game.staff.has(who) or String(game.staff[who].get("job", "")) != "gather" or MarketRules.gather_place(spot) != "forest":
		return BackendResult.refuse("", &"bad_request")
	if game.level < UNLOCK_LEVEL:
		return BackendResult.refuse("", &"locked")
	var st: String = status(game, who)
	if st == "contract_over" or st == "no_contract":
		return BackendResult.refuse("", &"contract_over")
	if st == "resting":
		return BackendResult.refuse("", &"off_shift")
	if game.now() < int(game.staff[who].get("clear_next", 0)):
		return BackendResult.refuse("", &"not_ready")
	var find: ForestFindData = MarketRules.forest_find(game, spot)
	if not clears(game, find) or MarketRules.gather_left(game, spot) > 0:
		return BackendResult.refuse("", &"not_ready")
	var tool := String(find.tool)
	var bought: bool = false
	if allowance(game, who) > 0:  # (D1187: no allowance any more: what was set aside goes back to the purse)
		game.coins += allowance(game, who)
		game.staff[who]["allowance"] = 0
	if MarketRules.tool_uses(game, tool) <= 0:  # (none in the storehouse: one bought)
		var data: FarmItemData = game.farm_item_types.get(StringName(tool)) as FarmItemData
		if data == null:
			return BackendResult.refuse("", &"bad_request")
		# (D1187, the owner: "no limit: as long as the player has coins and night coins; with neither he waits"): from
		# the purse, else kokorozuke
		if not MarketRules.staff_pay(game, data.price, "tools"):
			var no := BackendResult.refuse("", &"not_enough_coins")
			no.data = {"tool": tool}
			return no
		game.farm_items[tool] = int(game.farm_items.get(tool, 0)) + 1
		bought = true
	game.staff[who]["clear_next"] = game.now() + seconds_for(game, who, find)
	game.notify()
	return BackendResult.accept("", {"tool": tool, "bought": bought, "seconds": seconds_for(game, who, find)})


func _set_allowance(r: BackendRequest) -> BackendResult:
	var who := String(r.payload.get("who", ""))
	var coins: int = clampi(int(r.payload.get("coins", 0)), 0, ALLOWANCE_MOST)
	if not game.staff.has(who):
		return BackendResult.refuse("", &"bad_request")
	var more: int = coins - allowance(game, who)
	if more > game.coins:
		return BackendResult.refuse("", &"not_enough_coins")
	game.coins -= more
	game.staff[who]["allowance"] = coins
	game.notify()
	return BackendResult.accept("", {"allowance": coins, "purse": game.coins})
