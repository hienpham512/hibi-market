class_name DailyQuests
extends RefCounted
## Today's tasks (D97, Hibi Town's daily quests): every UTC day "Visit your farm" and three tasks drawn from what the
## player's level and farm allow, each with a target in its range; coins and XP grow with the target. Progress counts
## what happened since the task was drawn (GameState.lifetime). The draw is the rules' (MarketRules._daily), seeded by
## the day, so it is the same however often it is asked.

## kind (GameState.record), words (one %d), target min, max, coins each, xp each, level, needs ("" / "coop" / "water")
const POOL: Array = [
	["plant", "Plant %d crops", 6, 15, 4, 1, 1, ""],
	["harvest", "Harvest %d fields", 6, 15, 4, 1, 1, ""],
	["collect", "Collect %d goods from workshops and animals", 3, 8, 8, 2, 1, ""],
	["sell", "Sell %d goods at the market", 8, 20, 4, 1, 1, ""],
	["order", "Deliver %d orders", 2, 4, 25, 5, 2, ""],
	["gather", "Gather materials %d times", 2, 4, 12, 3, 2, ""],
	["place_decor", "Place %d decorations", 1, 3, 20, 4, 2, ""],
	["feed", "Feed your animals %d times", 2, 5, 12, 2, 2, "coop"],
	["fish", "Catch %d fish", 2, 5, 15, 3, 4, "water"],
]
const _WORDS: Array = ["Visit your farm", "Plant %d crops", "Harvest %d fields", "Collect %d goods from workshops and animals",  # i18n
	"Sell %d goods at the market", "Deliver %d orders", "Gather materials %d times", "Place %d decorations",  # i18n
	"Feed your animals %d times", "Catch %d fish"]  # i18n
const VISIT_COINS: int = 20


static func today(state: GameState) -> int:
	return state.now() / 86400


## Today's tasks: {day, quests: [{kind, text, target, base, coins, xp, claimed}]}, drawn if the day changed.
static func draw(state: GameState) -> Dictionary:
	var d: int = today(state)
	if int(state.daily.get("day", -1)) == d:
		return state.daily
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("daily:%d:%s" % [d, state.town_name])
	var allowed: Array = []
	for q: Array in POOL:
		if state.level < int(q[6]):
			continue
		if String(q[7]) == "coop" and not (state.farm_built.has("chicken_coop") or state.farm_built.has("cow_barn")):
			continue
		if String(q[7]) == "water" and state.waters_open.is_empty():
			continue
		allowed.append(q)
	var quests: Array = [{"kind": "visit", "text": "Visit your farm", "target": 1, "base": 0, "coins": VISIT_COINS, "xp": 2, "claimed": false}]
	for i: int in 3:
		if allowed.is_empty():
			break
		var q: Array = allowed.pop_at(rng.randi() % allowed.size())
		var target: int = rng.randi_range(int(q[2]), int(q[3]))
		quests.append({"kind": String(q[0]), "text": String(q[1]), "target": target, "base": int(state.lifetime.get(String(q[0]), 0)),
			"coins": target * int(q[4]), "xp": target * int(q[5]), "claimed": false})
	state.daily = {"day": d, "quests": quests}
	return state.daily


static func have(state: GameState, q: Dictionary) -> int:
	if String(q.kind) == "visit":
		return 1
	return clampi(int(state.lifetime.get(String(q.kind), 0)) - int(q.base), 0, int(q.target))


## How many can be claimed now (the dock's dot).
static func claimable(state: GameState) -> int:
	var n: int = 0
	for q: Variant in (draw(state).quests as Array):
		if not bool(q.claimed) and have(state, q) >= int(q.target):
			n += 1
	return n
