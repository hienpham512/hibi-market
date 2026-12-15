class_name LevelTrack
extends RefCounted
## D820 (the owner approved docs/island.md: "everything open by 20, the cap at 30, the finale at 30"): the levels' end.
## - Town level stops at MAX_LEVEL (30); XP past it turns into a gift every GIFT_XP (GIFT_KOKORO kokorozuke), counted
##   in GameState.add_xp.
## - Levels 21–30 are reward levels: each gives REWARDS[level] once (coins, kokorozuke, sometimes a decoration into
##   build mode's storage), claimed by the level-up card: claim_level_reward {level}.
## Content is data here (rule 2): a reward is a line in REWARDS.

const MAX_LEVEL: int = 30
const GIFT_XP: int = 2000
const GIFT_KOKORO: int = 5
const REWARDS: Dictionary = {
	21: {"coins": 3000, "kokoro": 10},
	22: {"coins": 3500, "kokoro": 10, "piece": "decor_stone_lantern_tall_a"},
	23: {"coins": 4000, "kokoro": 12},
	24: {"coins": 4500, "kokoro": 12, "piece": "decor_lantern_string_a"},
	25: {"coins": 5000, "kokoro": 15},
	26: {"coins": 5500, "kokoro": 15, "piece": "decor_koi_pond_a"},
	27: {"coins": 6000, "kokoro": 18},
	28: {"coins": 7000, "kokoro": 18, "piece": "decor_stone_lantern_tall_a"},
	29: {"coins": 8000, "kokoro": 20},
	30: {"coins": 10000, "kokoro": 30, "piece": "decor_koi_pond_a"},
}

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	backend.register(&"claim_level_reward", Callable(self, "_claim_level_reward"))


## The reward of a level ({} none), its piece only when that piece exists.
static func reward(level: int) -> Dictionary:
	var r: Dictionary = (REWARDS.get(level, {}) as Dictionary).duplicate()
	if r.has("piece") and MarketGrid.piece_data(StringName(String(r.piece))) == null:
		r.erase("piece")
	return r


func _claim_level_reward(r: BackendRequest) -> BackendResult:
	var level: int = int(r.payload.get("level", 0))
	var rw: Dictionary = reward(level)
	if rw.is_empty() or level > game.level:
		return BackendResult.refuse("", &"bad_request")
	if game.level_rewards.has(level):
		return BackendResult.refuse("", &"already_claimed")
	game.level_rewards.append(level)
	game.coins += int(rw.get("coins", 0))
	game.kokorozuke += int(rw.get("kokoro", 0))
	game.earn("level", int(rw.get("coins", 0)))
	if rw.has("piece"):
		game.build_inventory[String(rw.piece)] = int(game.build_inventory.get(String(rw.piece), 0)) + 1
	game.notify()
	return BackendResult.accept("", rw)
