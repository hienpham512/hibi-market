class_name StaffData
extends Resource
## Someone the player can hire (game-flow.md v3 section 4, the cast's stall sellers, farm workers and tsukumogami;
## D90): their role, the jobs they can do, what hiring costs, their daily wage, the level that unlocks them, their
## favourite (a seller's goods family, a helper's job: they learn twice as fast there). Data only
## (data/staff/<id>.tres, written by tools/data/staff_data.py).

enum Role { SELLER, HELPER, TSUKUMOGAMI }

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
