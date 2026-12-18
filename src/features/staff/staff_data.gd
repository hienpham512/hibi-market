class_name StaffData
extends Resource
## Someone the player can hire (game-flow.md v3 section 4, the cast's stall sellers, farm workers and tsukumogami;
## D90): their role, the jobs they can do, what hiring costs, their daily wage, the level that unlocks them, their
## favourite (a seller's goods family, a helper's job: they learn twice as fast there). Data only
## (data/staff/<id>.tres, written by tools/data/staff_data.py).

enum Role { SELLER, HELPER, TSUKUMOGAMI, GUARD }  # (D1118: GUARD, the market events' guards)

@export var id: StringName = &""
@export var display_name: String = ""
@export var role: Role = Role.SELLER
## A tsukumogami's one job ("atmosphere", "fields", "gather", "workshop:<id>", "storehouse", "errands"); empty: any
## job of its role (a seller: a store; a helper: fields, orchard, animals, a workshop, gathering).
@export var fixed_job: String = ""
@export var favourite: String = ""
@export var hire_cost: int = 200
@export var wage: int = 20
@export var unlock_level: int = 5
@export var description: String = ""
## D500 (the owner: "a dearer helper should be better, and say so on its card and in its details"): the level a newly
## hired one starts at (each level 15% faster: MarketRules.staff_speed); dearer sellers and farm helpers start higher.
@export var start_level: int = 1
## D501: its special skill (StaffSkills.SKILLS; "" none).
@export var special: String = ""
## D527 (the owner: "the human staff work only by day; at night the spirit helpers, on the farm and the market both"):
## when they work: "day" (5:00–19:00), "night" (19:00–5:00) or "all" (the tsukumogami).
@export var shift: String = "day"
## D554 (the owner: "Chōchin at x1: it is big already"): how big they are drawn on the farm and at the counter; 0: their
## shift's size (the night's tsukumo 2.5x, FarmLife.NIGHT_SCALE; the day's 1x).
@export var size: float = 0.0
