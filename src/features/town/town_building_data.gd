class_name TownBuildingData
extends Resource
## A kind of building the player can put on one of the town's lots (game-flow.md section 2, SimCity-style): a shop
## that sells the farm's goods of one family, a home that brings residents (the daily customers), or an attraction
## (food stalls, games, the bathhouse…) that earns a little from every visitor and adds atmosphere. Data only
## (data/town/<id>.tres, written by tools/data/town_buildings.py): adding a building needs no code.

enum Kind { SHOP, HOME, ATTRACTION }

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.SHOP
## The models for each level, in order (res:// paths).
@export var levels: PackedStringArray = PackedStringArray()
@export var cost: int = 100
@export var unlock_level: int = 1
## A shop's family of goods (ItemData.store): "vegetable", "sweets", "tea", "tofu".
@export var sells: StringName = &""
## A home's residents at level 1 (one more per level).
@export var residents: int = 0
## Atmosphere it adds to the town.
@export var appeal: int = 2
## The shopkeeper (a cast id), if any.
@export var keeper: StringName = &""
## The picture in the build bubble (an icon id).
@export var icon: String = ""
## How many of it the town may have (0: any).
@export var limit: int = 0


func residents_at(at_level: int) -> int:
	return residents + maxi(0, at_level - 1) if kind == Kind.HOME else 0
## The kanji on its hanging signboard (kanban) over the roof (D88: every building its own iconic sign, Hay Day's big
## product signs in old Japan's way); shops show their goods' picture on a round plaque too.
@export var emblem: String = ""
## D436: a shop's most of each good on its shelf (a restaurant's of each dish) at levels 1, 2, 3, 4; empty: the common
## table (MarketRules.SHELF_ROOM / MENU_ROOM). Fast goods (vegetables) high, slow-made ones (crafts, imports) low, so
## a seller never empties the farm's storehouse into one stall.
@export var stock_each: PackedInt32Array = PackedInt32Array()
## D468 (the owner: "since the quantity on the stalls is lower, the number of goods listed must be lower too, by the
## stall's type"): how many different goods its shelf holds (a restaurant's dishes on its menu) at levels 1-4; empty:
## the common table.
@export var stock_slots: PackedInt32Array = PackedInt32Array()
## D536 (the owner: "after buying an umbrella the customer starts eating and drinking: that is only for places that
## sell food and drink"): its goods are carried away and used (an umbrella, a mask), never eaten at the place.
@export var take_away: bool = false
