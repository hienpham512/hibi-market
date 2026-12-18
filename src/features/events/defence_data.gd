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
