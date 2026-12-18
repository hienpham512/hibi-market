class_name ThiefData
extends Resource
## One kind of thief (docs/events.md Phase 1; D1117): data only, adding a kind needs no code.
## data/events/thieves/<id>.tres.

@export var id: StringName = &""
@export var display_name: String = ""
## Its character (data/characters/<id>.tres, the market events' cast: docs/cast.md section 10).
@export var character: StringName = &""
## How often it is picked against the other kinds (a rare one small).
@export var weight: float = 1.0
## The Town level from which it comes (on top of EventsConfig.thief_level).
@export var min_level: int = 5
## Running: its walk this many times faster.
@export var run_pace: float = 2.0
## Clicks that fill the catch meter.
@export var clicks: int = 6
## Real seconds from the theft until it gets away.
@export var time_limit: int = 30
## How sharply it zig-zags away from a click (0 calm, 1 wild).
@export var dodge: float = 0.4
## Goods it takes from the stall (the most; never more than the shelf has).
@export var steal_max: int = 3
## D1122 (the owner: "the cat thief can jump onto the roofs of the shops, or walk"): now and then, running away, it
## leaps up onto a building nearby, runs across its roof and jumps down the far side.
@export var roof_jumps: bool = false
## Looks like a customer after the theft (walks, no dust) until a click finds it (a smoke puff).
@export var disguised: bool = false
## Guards alone cannot catch it: two guards together, or the player's clicks (guards: next step).
@export var needs_two_guards: bool = false
## The bag when caught, rolled `loot_rolls` times; each entry a Dictionary:
##   {"kind": "coins" | "kokorozuke" | "item" | "rare_seed", "min": n, "max": n, "weight": w,
##    "pool": "material" | "product" | "fish" | "crop" | "fruit" (items), "tier": "common" | "good" | "rare" (items: the
##    cheaper, middle or dearest third of that pool)}
@export var loot: Array[Dictionary] = []
@export var loot_rolls: int = 2
