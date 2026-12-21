class_name MilestoneStages
extends RefCounted
## Polish-05 §14 (D1264): the milestones' stages. A stage (25, 50, 75, 100) is reached when the progress is at least
## that share; each pays once, by request: claim_milestone {id, stage} (rule 6). Progress is read from the game's own
## land, water and mountain state when asked (no per-frame checks). Saved in GameState.milestones {id: [stages]}.

const DIR: String = "res://data/milestones"
const STAGES: Array[int] = [25, 50, 75, 100]

static var _all: Array[MilestoneData] = []

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	backend.register(&"claim_milestone", Callable(self, "_claim_milestone"))


static func all() -> Array[MilestoneData]:
	if _all.is_empty():
		for f: String in ResourceLoader.list_directory(DIR):
			var d := load(DIR.path_join(f.trim_suffix(".remap"))) as MilestoneData if f.contains(".tres") else null
			if d != null:
				_all.append(d)
		_all.sort_custom(func(a: MilestoneData, b: MilestoneData) -> bool: return a.order < b.order)
	return _all


static func find(id: String) -> MilestoneData:
	for d: MilestoneData in all():
		if String(d.id) == id:
			return d
	return null


## [have, total] of a milestone.
static func progress(state: GameState, d: MilestoneData) -> Vector2i:
	if d.progress == "mountain_cleared":  # (every area cleared: MountainClear.area_complete)
		var n: int = MountainClear.GRID.x * MountainClear.GRID.y
		var done: int = 0
		for a: int in n:
			if MountainClear.area_complete(state, a):
				done += 1
		return Vector2i(done, n)
	return Extras.milestone(state, d.progress)


static func percent(state: GameState, d: MilestoneData) -> int:
	var p: Vector2i = progress(state, d)
	return 0 if p.y <= 0 else clampi(p.x * 100 / p.y, 0, 100)


static func claimed(state: GameState, id: String) -> Array:
	return (state.milestones.get(id, []) as Array).map(func(v: Variant) -> int: return int(v))  # (a JSON save gives floats)


## The stages reached and not claimed yet.
static func ready(state: GameState, d: MilestoneData) -> Array[int]:
	var out: Array[int] = []
	var pct: int = percent(state, d)
	for s: int in STAGES:
		if pct >= s and not claimed(state, String(d.id)).has(s):
			out.append(s)
	return out


## Polish-05 §14, D1302: a milestone's 100% reward claimed: its small lasting bonus is on (BONUS_* below).
static func bonus(state: GameState, id: String) -> bool:
	return claimed(state, id).has(100)


const BONUS_FISHERS: float = 0.9   # farm_waters: the fishermen's rest between catches ×0.9
const BONUS_TIPS: float = 1.1     # market_waters: tips ×1.1 (D1375: was the liner's tourists)
const BONUS_TOOLS: float = 0.1     # mountain_cleared: one tool use in ten spared


static func any_ready(state: GameState) -> bool:
	return all().any(func(d: MilestoneData) -> bool: return not ready(state, d).is_empty())


func _claim_milestone(r: BackendRequest) -> BackendResult:
	var d: MilestoneData = find(String(r.payload.get("id", "")))
	var stage: int = int(r.payload.get("stage", 0))
	if d == null or not STAGES.has(stage):
		return BackendResult.refuse("", &"bad_request")
	if claimed(game, String(d.id)).has(stage):
		return BackendResult.refuse("", &"already_claimed")
	if percent(game, d) < stage:
		return BackendResult.refuse("", &"not_ready")
	var list: Array = claimed(game, String(d.id)).duplicate()
	list.append(stage)
	game.milestones[String(d.id)] = list
	var big: bool = stage == 100
	var coins: int = d.big_coins if big else d.stage_coins
	var fox: int = d.big_kokoro if big else d.stage_kokoro
	game.coins += coins
	game.kokorozuke += fox
	game.earn("milestones", coins, fox)
	var out: Dictionary = {"id": String(d.id), "stage": stage, "coins": coins, "kokoro": fox}
	if big:
		if not d.piece.is_empty() and MarketGrid.piece_data(StringName(d.piece)) != null:
			game.build_inventory[d.piece] = int(game.build_inventory.get(d.piece, 0)) + 1
			out["piece"] = d.piece
		out["title"] = d.title
		game.record(StringName("milestone_" + String(d.id)))  # (its Steam achievement: the achievements count these)
	game.notify()
	return BackendResult.accept("", out)
