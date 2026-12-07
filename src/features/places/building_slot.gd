class_name BuildingSlot
extends Resource
## A building's place and its models for each level: a market store (lv1 cart, lv2 stall, lv3 shop, lv4 two-storey
## shop) or a farm workshop (lv1 open shed to lv3 tiled workshop); docs/object-prompts.md sections B and C.
## Upgrading is gameplay (Milestone 2); the place bases show any level.

@export var id: StringName = &""
@export var display_name: String = ""
## The models for levels 1..4, in order.
@export var levels: Array[PackedScene] = []
@export var level: int = 1
@export var position: Vector3 = Vector3.ZERO
@export var yaw_degrees: float = 0.0
## How far in front of the store's centre a customer stands to buy, per level (metres; at lv3-lv4 in front of the
## store's own benches).
@export var buy_distance: Array[float] = [1.0, 1.25, 2.45, 2.65]
## How far forward each level stands from the slot's position (metres), so a small cart's front is near the street
## like a big shop's.
@export var level_forward: Array[float] = [1.6, 1.2, 0.3, 0.0]
## Listed on its own in the place menu (the MVP stores); the town's many other businesses share one row.
@export var in_menu: bool = true


## The model for a level (1-based), clamped to the levels there are.
func model_for(at_level: int) -> PackedScene:
	if levels.is_empty():
		return null
	return levels[clampi(at_level, 1, levels.size()) - 1]


## Where the store's model stands at a level.
func transform_for(at_level: int) -> Transform3D:
	var basis := Basis(Vector3.UP, deg_to_rad(yaw_degrees))
	var forward: float = level_forward[clampi(at_level, 1, level_forward.size()) - 1]
	return Transform3D(basis, position + basis * Vector3(0, 0, forward))


## Where a customer stands to buy at this level (`offset` across the front, metres).
func buy_spot(at_level: int, offset: float = 0.0) -> Vector3:
	var distance: float = buy_distance[clampi(at_level, 1, buy_distance.size()) - 1]
	return transform_for(at_level) * Vector3(offset, 0, distance)


## The store's front direction (customers face the opposite way while buying).
func front() -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(yaw_degrees)) * Vector3.BACK
