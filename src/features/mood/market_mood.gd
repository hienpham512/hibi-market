class_name MarketMood
extends RefCounted
## Polish-05 §6 (D1246): the market mood (気分), from Upset to Thriving: how happy the town is with the market.
## A value from -100 to 100 (0 = Calm), moved only by the listed sources (SOURCES, by what the game records, and
## change() for the rest), drifting back toward Calm over time (DRIFT_PER_MIN, read lazily from the clock: nothing
## runs per frame). Never a game over, never a block: its tier only scales customers, tips, rare customers and the
## tourist liner (EFFECTS).
## Saved in GameState.mood: {value, at, log: [[unix, delta, reason]]}.

enum Tier { UPSET, GRUMPY, CALM, HAPPY, THRIVING }
const TIER_NAMES: Array[String] = ["Upset", "Grumpy", "Calm", "Happy", "Thriving"]  # i18n
const TIER_KANJI: Array[String] = ["不機嫌", "むっ", "穏やか", "上機嫌", "大賑わい"]
## The lowest value of each tier, Upset to Thriving.
const TIER_FROM: Array[int] = [-100, -59, -19, 20, 60]
## Per tier, Upset to Thriving: customers ×, tips ×, rare customers ×, tourists × (0 = the liner skips its visit).
const EFFECTS: Array = [
	{"customers": 0.70, "tips": 0.80, "rare": 0.0, "tourists": 0.0},
	{"customers": 0.85, "tips": 0.90, "rare": 1.0, "tourists": 0.8},
	{"customers": 1.00, "tips": 1.00, "rare": 1.0, "tourists": 1.0},
	{"customers": 1.00, "tips": 1.05, "rare": 1.0, "tourists": 1.0},
	{"customers": 1.00, "tips": 1.20, "rare": 1.5, "tourists": 1.25},
]
## Points per real minute back toward Calm (a game hour is a real minute).
const DRIFT_PER_MIN: float = 0.5
const LOG_SIZE: int = 20
## What the game records (GameState.happened) → [points, its reason in REASONS]. A key ending in "_" matches the
## kinds that begin with it (giant_fed_daidarabotchi…).
const SOURCES: Dictionary = {
	"order": [1, 0],
	"wish": [1, 1],
	"order_missed": [-4, 2],
	"import_request_done": [3, 3],
	"import_request_missed": [-6, 4],
	"thief_caught": [3, 5],
	"thief_caught_by_guard": [2, 6],
	"thief_escaped": [-4, 7],
	"giant_fed_": [4, 8],
	"giant_defended_": [2, 9],
	"giant_timeout_": [-4, 10],
	"giant_smashed": [-3, 11],
	"customer_left": [-1, 12],
	"queue_long": [-2, 13],
	"port_wait_long": [-2, 14],
	"stall_empty_long": [-2, 15],
	"tourists_happy": [3, 16],
	"festival": [10, 17],
}
## The reasons shown in "Why?", by SOURCES' index.
const REASONS: Array[String] = [
	"An order delivered",  # i18n
	"A neighbour's wish granted",  # i18n
	"An order missed",  # i18n
	"An import request delivered in time",  # i18n
	"An import request missed",  # i18n
	"A thief caught",  # i18n
	"A guard caught a thief",  # i18n
	"A thief escaped",  # i18n
	"A giant fed happily",  # i18n
	"A giant turned away by the defences",  # i18n
	"A giant left hungry",  # i18n
	"A giant smashed a building",  # i18n
	"A customer left without being served",  # i18n
	"A queue too long",  # i18n
	"Passengers waited too long at the port",  # i18n
	"A stall empty for a long time",  # i18n
	"Tourists went home happy",  # i18n
	"A festival",  # i18n
]

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	backend.register(&"mood_debug_set", Callable(self, "_mood_debug_set"))
	# (one listener per game, however many times the rules are registered: tests make several)
	if not game.has_meta(&"mood_hooked"):
		game.set_meta(&"mood_hooked", true)
		game.happened.connect(func(kind: StringName, amount: int) -> void: on_happened(game, kind, amount))


static func _m(state: GameState) -> Dictionary:
	if not state.mood.has("value"):
		state.mood["value"] = 0.0
		state.mood["at"] = state.now()
		state.mood["log"] = []
	return state.mood


## The mood now (the drift back toward Calm applied up to now).
static func value(state: GameState) -> float:
	var m: Dictionary = _m(state)
	var v: float = float(m.value)
	var mins: float = maxf(0.0, float(state.now() - int(m.at)) / 60.0)
	var drift: float = mins * DRIFT_PER_MIN
	return maxf(0.0, v - drift) if v > 0.0 else minf(0.0, v + drift)


static func tier(state: GameState) -> int:
	var v: float = value(state)
	for t: int in range(TIER_FROM.size() - 1, -1, -1):
		if v >= float(TIER_FROM[t]):
			return t
	return Tier.UPSET


static func effect(state: GameState, what: String) -> float:
	return float((EFFECTS[tier(state)] as Dictionary).get(what, 1.0))


## Moves the mood by `delta` for `reason` (shown in "Why?").
static func change(state: GameState, delta: float, reason: String) -> void:
	if delta == 0.0:
		return
	var m: Dictionary = _m(state)
	m["value"] = clampf(value(state) + delta, -100.0, 100.0)
	m["at"] = state.now()
	var entries: Array = m.log
	entries.push_front([state.now(), delta, reason])
	if entries.size() > LOG_SIZE:
		entries.resize(LOG_SIZE)


static func source_of(kind: String) -> Array:
	if SOURCES.has(kind):
		return SOURCES[kind]
	for k: String in SOURCES:
		if k.ends_with("_") and kind.begins_with(k):
			return SOURCES[k]
	return []


static func on_happened(state: GameState, kind: StringName, amount: int) -> void:
	var src: Array = source_of(String(kind))
	if src.is_empty():
		return
	# (an order of several goods is one order; a batch of n of the same kind counts n, up to 5)
	change(state, float(int(src[0]) * clampi(amount, 1, 5)), REASONS[int(src[1])])


## The last changes, newest first: [[unix, delta, reason]].
static func history(state: GameState) -> Array:
	return _m(state).log


## Tips for "Why?": what would lift the mood now.
static func tips(state: GameState) -> Array[String]:
	var out: Array[String] = []
	var t: int = tier(state)
	if t <= Tier.CALM:
		out.append("Deliver orders and import requests in time.")  # i18n
		out.append("Feed the giants what they like; keep guards near the stalls for thieves.")  # i18n
	out.append("Keep stalls stocked and queues short.")  # i18n
	out.append("Decorate: lanterns, flowers and lights at night.")  # i18n
	return out


func _mood_debug_set(r: BackendRequest) -> BackendResult:
	var m: Dictionary = _m(game)
	m["value"] = clampf(float(r.payload.get("value", 0.0)), -100.0, 100.0)
	m["at"] = game.now()
	(m.log as Array).push_front([game.now(), 0.0, "Debug"])
	game.notify()
	return BackendResult.accept("", {"value": float(m.value)})
