class_name DefenceData
extends Resource
## D1131 (docs/requests/market-event-01.md Phase 3): one kind of defence against the giant spirits, and the market
## pieces that count as it. Content only: GiantRules and GiantEvent read it (data/events/defences/*.tres).

@export var id: StringName = &""
@export var display_name: String = ""
## The kind a giant can be weak to (GiantData.weaknesses): shrine, temple, lantern, shimenawa, brazier, watchtower.
@export var kind: StringName = &""
## The build pieces that are this defence (ids in data/build).
@export var pieces: PackedStringArray = []
## Its reach, metres round the piece.
@export var radius: float = 6.0
## No giant walks into its circle (a shrine, a temple, a rope gate); the stalls inside are safe from a rampage.
@export var keep_out: bool = false
## A giant inside its reach goes this much slower (1 none); one weak to it stops a while instead (stun_seconds).
@export var slow: float = 1.0
@export var stun_seconds: float = 0.0
## Frozen stalls in its reach thaw and none freeze there (a brazier's warmth).
@export var thaw: bool = false
## A watchtower: the warning comes this many game minutes earlier, the giant comes in this many metres farther out.
@export var warn_minutes: float = 0.0
@export var spawn_farther: float = 0.0
## A temple or a shrine (D1152): its bell can be rung during a visit, when the giant is near it.
@export var bell: bool = false

## D1163 (the owner: "shrines and the temple guard the buildings round them like a guard post: the giant goes slower
## and doesn't destroy the buildings near them; each has a level: 2 slows it more and a building takes 3 times to
## destroy, 3 not at all; their size makes the circle"): a guardian (a shrine, the temple). Its circle: half its
## footprint plus `radius`, times level_radius by level; inside, the giant's pace × level_slow and a building takes
## level_hits hits to smash (0: never). Upgrades: coins and goods for levels 2 and 3.
@export var guardian: bool = false
@export var level_radius: PackedFloat32Array = [1.0, 1.3, 1.6]
@export var level_slow: PackedFloat32Array = [0.8, 0.6, 0.5]
@export var level_hits: PackedInt32Array = [2, 3, 0]  # (D1177, the owner: level 3 untouchable again; was 6, D1164)
@export var upgrade_coins: PackedInt32Array = [0, 600, 1500]
@export var upgrade_items: Array[Dictionary] = [{}, {"stone": 5, "plank": 5}, {"stone": 10, "plank": 10}]
