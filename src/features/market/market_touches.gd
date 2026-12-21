class_name MarketTouches
extends RefCounted
## D1311 (the owner: "finishing level 7, a little upgrade for the market about the lantern festival: goldfish lanterns
## flying, lighting up the market, and something else by day; something for chapter 12, the mountain chapter, then the
## mothership"): the market's touches, each opened by a step of the game, each with a day look and a night look
## (MarketTouchesView draws them). They are derived from the game's state; `touch_seen {id}` records that the player
## was told (once), so the notice is the only thing granted here.

const TOUCHES: Array[Dictionary] = [
	{"id": "goldfish", "name": "Little lantern festival", "icon": "lantern",
		"text": "By day, paper kites of many kinds fly high and festival flags flutter over the market; by night, goldfish lanterns float over the streets, sky lanterns rise and strings of lanterns light them."},
	{"id": "kites", "name": "Festival flags and river lanterns", "icon": "lantern",
		"text": "By day, festival flags reach across the whole market; by night, lanterns drift down the river."},
	{"id": "mountain", "name": "Hawks and fireflies", "icon": "star",
		"text": "By day, hawks from the mountain circle over the market; by night, fireflies glow among the stalls."},
	{"id": "harbour", "name": "Gulls and fireworks", "icon": "star",
		"text": "By day, gulls follow the mothership; by night, fireworks bloom over the sea."},
]
const GOLDFISH_LEVEL: int = 7
const KITES_AFTER_CHAPTER: int = 12     # (the Great Lantern Festival chapter done)
const MOUNTAIN_AFTER_CHAPTER: int = 13  # (the mountain path done)


static func is_open(state: GameState, id: String) -> bool:
	match id:
		"goldfish":
			return state.level >= GOLDFISH_LEVEL
		"kites":
			return state.chapter > KITES_AFTER_CHAPTER
		"mountain":
			return state.chapter > MOUNTAIN_AFTER_CHAPTER
		"harbour":
			return Voyages.mothership(state)
	return false


## Debug builds: every touch drawn (F8, look only: nothing is recorded or told).
static var debug_all: bool = false


## D1332 (the owner: "this can be removed in the settings for the player"): the touches drawn at the market or not
## (Settings, Graphics; this device only). Off: nothing drawn; they still open and are told.
const SETTINGS_SECTION: String = "display"
const SETTINGS_KEY: String = "market_touches"
static var settings_path: String = DeviceSettings.DEFAULT_PATH


static func shown() -> bool:
	return bool(DeviceSettings.get_value(settings_path, SETTINGS_SECTION, SETTINGS_KEY, true))


static func set_shown(on: bool) -> void:
	DeviceSettings.set_value(settings_path, SETTINGS_SECTION, SETTINGS_KEY, on)


static func open_ids(state: GameState) -> Array[String]:
	var out: Array[String] = []
	for t: Dictionary in TOUCHES:
		if is_open(state, String(t.id)) or (debug_all and OS.is_debug_build()):
			out.append(String(t.id))
	return out


static func seen(state: GameState, id: String) -> bool:
	return int(state.lifetime.get("touch_" + id, 0)) > 0


static func of(id: String) -> Dictionary:
	for t: Dictionary in TOUCHES:
		if String(t.id) == id:
			return t
	return {}


var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	backend.register(&"touch_seen", Callable(self, "_touch_seen"))


func _touch_seen(r: BackendRequest) -> BackendResult:
	var id: String = String(r.payload.get("id", ""))
	if of(id).is_empty() or not is_open(game, id):
		return BackendResult.refuse("", &"locked")
	if seen(game, id):
		return BackendResult.refuse("", &"already_claimed")
	game.record(StringName("touch_" + id))
	return BackendResult.accept("", {"id": id})


## The touches' words, for the translation files (never called: TOUCHES holds them as data).
func _words() -> void:
	tr("Little lantern festival")
	tr("By day, paper kites of many kinds fly high and festival flags flutter over the market; by night, goldfish lanterns float over the streets, sky lanterns rise and strings of lanterns light them.")
	tr("Festival flags and river lanterns")
	tr("By day, festival flags reach across the whole market; by night, lanterns drift down the river.")
	tr("Hawks and fireflies")
	tr("By day, hawks from the mountain circle over the market; by night, fireflies glow among the stalls.")
	tr("Gulls and fireworks")
	tr("By day, gulls follow the mothership; by night, fireworks bloom over the sea.")
