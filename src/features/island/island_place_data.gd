class_name IslandPlaceData
extends Resource
## D823 (docs/island.md §2.1): one place of the Lighthouse Island to restore, in order: what it takes (coins,
## kokorozuke, materials, a wait), from what Town level, who comes back, and the models for its two looks.

@export var id: StringName = &""
@export var display_name: String = ""
@export var order: int = 0                  # restored one after another
@export var unlock_level: int = 10
@export var coins: int = 0
@export var kokoro: int = 0
@export var items: Dictionary = {}          # good id -> how many
@export var seconds: int = 300              # the restoration's wait (UTC)
@export var resident: String = ""           # who comes back (a cast id), "" none
@export var description: String = ""        # what it brings, said on its card
@export var ruin_model: String = ""
@export var model: String = ""
@export var xp: int = 60
## D836: what the place makes once restored, collected from its card: yield_count of yield_item every yield_hours
## (UTC), "" none.
@export var yield_item: String = ""
@export var yield_count: int = 0
@export var yield_hours: float = 4.0
## Polish-05 §1 (D1257): a project is restored in this many stages, each paying the cost above and waiting its time.
@export var stages: int = 1
