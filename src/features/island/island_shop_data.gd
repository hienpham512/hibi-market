class_name IslandShopData
extends Resource
## D1378 (the owner: "unlock the tourists so customers go to the island, make it a town again, with shops: new shops,
## souvenirs made from island goods"): one of Hoshimi-jima's shops. It opens with an island project; the player
## stocks its shelves from the storehouse and the island's tourists buy from them (IslandTown), its takings in its
## till. A workshop (`workshop`) makes souvenirs instead of selling.

@export var id: StringName = &""
@export var display_name: String = ""
@export var description: String = ""
@export var order: int = 0
@export var opens_after: String = ""          # the island project that opens it ("" none: with the tourists)
@export var sells: StringName = &"souvenir"   # souvenir (ItemData.souvenir) · imported · sweets (the sweets/tea stores)
@export var price_rate: float = 1.4           # what tourists pay on the market price
@export var workshop: bool = false
@export var model: String = ""
@export var spot: Vector3 = Vector3.ZERO      # x, z, yaw on the island
@export var emblem: String = ""               # its kanban's one character
