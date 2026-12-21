class_name DailyQuests
extends RefCounted
## Today's tasks (D97, Hibi Town's daily quests; polish-02 #11/#12: 15–30 by level, only what can be done now): every
## UTC day "Visit your farm" and tasks drawn from what the player's level and farm allow, each with a target in its range; coins and XP grow with the target. Progress counts
## what happened since the task was drawn (GameState.lifetime). The draw is the rules' (MarketRules._daily), seeded by
## the day, so it is the same however often it is asked.

## kind (GameState.record), words (one %d), target min, max, coins each, xp each, level, needs ("" / "coop" / "water")
const POOL: Array = [
	["plant", "Plant %d crops", 6, 15, 4, 1, 1, ""],
	["harvest", "Harvest %d fields", 6, 15, 4, 1, 1, ""],
	["collect", "Collect %d goods from workshops and animals", 3, 8, 8, 2, 1, "workshop"],
	["sell", "Sell %d goods at the market", 8, 20, 4, 1, 1, "stall"],
	["order", "Deliver %d orders", 2, 4, 25, 5, 2, ""],
	["gather", "Gather materials %d times", 2, 4, 12, 3, 2, ""],
	["place_decor", "Place %d decorations", 1, 3, 20, 4, 2, ""],
	["feed", "Feed your animals %d times", 2, 5, 12, 2, 2, "coop"],
	["fish", "Catch %d fish", 2, 5, 15, 3, 4, "water"],
	# polish-05 §11, D1300: beauty tasks (lanterns lift the market's beauty, furniture the farmhouse's coziness)
	["place_lantern", "Place %d lanterns", 1, 3, 20, 4, 3, ""],
	["furniture", "Put %d pieces of furniture in your farmhouse", 1, 2, 20, 4, 3, ""],
]
const _WORDS: Array = ["Visit your farm", "Plant %d crops", "Harvest %d fields", "Collect %d goods from workshops and animals",  # i18n
	"Sell %d goods at the market", "Deliver %d orders", "Gather materials %d times", "Place %d decorations",  # i18n
	"Feed your animals %d times", "Catch %d fish", "Place %d lanterns", "Put %d pieces of furniture in your farmhouse"]  # i18n
const VISIT_COINS: int = 20
## Polish-02 #11: how many tasks a day: 15 at level 1, one more each level, 30 from level 16 (the visit included).
const FEWEST: int = 15
const MOST: int = 30
## #11/#12: tasks about one good, drawn only when it can be had now (`grow_<crop>`, `make_<good>` are recorded by the
## rules). [kind prefix, words (%s the good, %d the number), target min, max, coins each, xp each]
const GOOD_TASKS: Array = [
	["grow_", "%s: harvest %d", 6, 18, 3, 1],
	["make_", "%s: make %d", 1, 4, 14, 3],
]
const _WORDS_GOODS: Array = ["%s: harvest %d", "%s: make %d"]  # i18n


static func count_for(level: int) -> int:
	return clampi(FEWEST + level - 1, FEWEST, MOST)


## #12: can the player do this kind of task now (level, buildings, places)?
static func kind_doable(state: GameState, q: Array) -> bool:
	if state.level < int(q[6]):
		return false
	match String(q[7]):
		"coop":
			return state.farm_built.has("chicken_coop") or state.farm_built.has("cow_barn")
		"water":
			return not state.waters_open.is_empty()
		"stall":
			return not OrderRules.families_built(state).is_empty()
		"workshop":
			return not makeable(state).is_empty() or state.farm_built.has("chicken_coop") or state.farm_built.has("cow_barn")
	return true


## #12: crops that can be planted and harvested now (unlocked, in season).
static func growable(state: GameState) -> Array[ItemData]:
	var out: Array[ItemData] = []
	for item: ItemData in state.items.values():
		if item.kind == ItemData.Kind.CROP and item.unlock_level <= state.level and OrderRules.in_season(state, item):
			out.append(item)
	out.sort_custom(func(a: ItemData, b: ItemData) -> bool: return String(a.id) < String(b.id))
	return out


## #12: goods a workshop the player has can make now, from ingredients that can be had now (no stall dishes).
static func makeable(state: GameState) -> Array[ItemData]:
	var out: Array[ItemData] = []
	for recipe: RecipeData in state.recipes.values():
		if recipe.stall != &"" or recipe.unlock_level > state.level:
			continue
		if MarketRules.FARM_BUILD.has(String(recipe.workshop)) and not state.farm_built.has(String(recipe.workshop)):
			continue
		var item: ItemData = state.items.get(recipe.output) as ItemData
		if item == null or out.has(item) or not OrderRules.orderable(state, item):
			continue
		var ok: bool = true
		for id: Variant in recipe.inputs:
			if not OrderRules.orderable(state, state.items.get(StringName(String(id))) as ItemData):
				ok = false
		if ok:
			out.append(item)
	out.sort_custom(func(a: ItemData, b: ItemData) -> bool: return String(a.id) < String(b.id))
	return out


static func today(state: GameState) -> int:
	return state.now() / 86400


## Today's tasks: {day, quests: [{kind, text, target, base, coins, xp, claimed}]}, drawn if the day changed.
static func draw(state: GameState) -> Dictionary:
	var d: int = today(state)
	if int(state.daily.get("day", -1)) == d and int(state.daily.get("v", 1)) >= 2:
		return state.daily  # (a save from before #11, with its four tasks, draws today's full list once)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("daily:%d:%s" % [d, state.town_name])
	var quests: Array = [{"kind": "visit", "text": "Visit your farm", "target": 1, "base": 0, "coins": VISIT_COINS, "xp": 2, "claimed": false}]
	quests.append_array(make_tasks(state, rng, count_for(state.level) - 1))
	state.daily = {"day": d, "quests": quests, "v": 2}
	return state.daily


## #11/#12: `n` tasks the player can do now: every doable general task and one per good that can be had (shuffled),
## then, if still short, a bigger second round of the general ones (a larger target: "and then some more").
static func make_tasks(state: GameState, rng: RandomNumberGenerator, n: int) -> Array:
	var kinds: Array = []  # [kind, words, min, max, coins, xp, item]
	for q: Array in POOL:
		if kind_doable(state, q):
			kinds.append([String(q[0]), String(q[1]), int(q[2]), int(q[3]), int(q[4]), int(q[5]), ""])
	var goods: Array = []
	for item: ItemData in growable(state):
		var g: Array = GOOD_TASKS[0]
		goods.append([String(g[0]) + String(item.id), String(g[1]), int(g[2]), int(g[3]), int(g[4]), int(g[5]), String(item.id)])
	for item: ItemData in makeable(state):
		var g: Array = GOOD_TASKS[1]
		goods.append([String(g[0]) + String(item.id), String(g[1]), int(g[2]), int(g[3]), int(g[4]) + item.price / 4, int(g[5]), String(item.id)])
	_shuffle(goods, rng)
	var picks: Array = kinds.duplicate()
	picks.append_array(goods)
	var bigger: Array = []
	for k: Array in kinds:  # (the second round: twice to three times the target, a little more per piece)
		bigger.append([k[0], k[1], int(k[2]) * 2, int(k[3]) * 3, int(k[4]) + 1, int(k[5]), "", true])
	_shuffle(bigger, rng)
	picks.append_array(bigger)
	var out: Array = []
	for t: Array in picks.slice(0, n):
		var kind := String(t[0])
		var target: int = rng.randi_range(int(t[2]), int(t[3]))
		var base: int = int(state.lifetime.get(kind, 0))
		var row: Dictionary = {"kind": kind, "text": String(t[1]), "target": target, "base": base,
			"coins": target * int(t[4]), "xp": target * int(t[5]), "claimed": false}
		if not String(t[6]).is_empty():
			row["item"] = String(t[6])
		if t.size() > 7:  # (a second task of a kind counts from the first one's end: "and then some more")
			for prev: Dictionary in out:
				if String(prev.kind) == kind and not prev.has("then"):
					row["base"] = base + int(prev.target)
					row["then"] = true
		out.append(row)
	return out


static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(list.size() - 1, 0, -1):
		var j: int = rng.randi() % (i + 1)
		var t: Variant = list[i]
		list[i] = list[j]
		list[j] = t


## The words of a task in the player's language.
static func text_of(state: GameState, q: Dictionary) -> String:
	var words := String(q.text)
	if q.has("item"):
		var item: ItemData = state.items.get(StringName(String(q.item))) as ItemData
		return TranslationServer.translate(words) % [String(TranslationServer.translate(item.display_name)) if item != null else String(q.item), int(q.target)]
	return String(TranslationServer.translate(words)) % int(q.target) if words.contains("%d") else String(TranslationServer.translate(words))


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
