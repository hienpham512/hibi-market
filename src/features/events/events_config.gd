class_name EventsConfig
extends Resource
## The market events' shared numbers (docs/events.md "Rules for every event"; D1117), tuned here, never in code.

## Thieves come from this Town level (the request: 5).
@export var thief_level: int = 5
## How many thieves a game day: a random number in this range, at seeded times (the request: 3–6).
@export var thieves_per_day: Vector2i = Vector2i(3, 6)
## The game hours thieves come in (D1122, the owner: "the thief can come at night too": all day and night).
@export var thief_hours: Vector2 = Vector2(0.0, 24.0)
## Shortest real seconds between two planned thieves.
@export var thief_gap_seconds: int = 60
## A planned thief not met within this many real seconds of its time (the player away from the market, the game
## closed) does not come: events happen only while the game runs, at the market.
@export var thief_late_seconds: int = 180
## D1118: the guards: how far each sees a running thief (metres), how fast they run (times their walk) and how near they
## get before the net and the grab. D1122: guards belong to guard posts (the town's bansho and the ones the player
## builds): at most guards_per_post at each, each post securing the area within post_radius.
@export var guards_per_post: int = 4
@export var post_radius: float = 16.0
@export var guard_radius: float = 12.0
@export var guard_run_pace: float = 2.6
@export var guard_reach: float = 1.3
## Giants come every night from this Town level (Phase 2; read by nothing yet).
@export var giant_level: int = 8
