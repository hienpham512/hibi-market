class_name ItemData
extends Resource
## A crop or a product (docs/economy.md): what it is, what it sells for (coins by day; spirits pay in kitsunebi at
## night), and for a crop how long it grows and what its seed costs. Data only (data/items/<id>.tres).

enum Kind { CROP, PRODUCT, FRUIT, MATERIAL, FISH }  # (FRUIT from the orchard, MATERIAL from the gathering edge: D89)

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.CROP
## What a customer pays (coins); spirits pay kitsunebi = ceil(price / 10).
@export var price: int = 5
@export var colour: Color = Color(0.8, 0.7, 0.5)
## Crops: growing seconds, seed cost (coins), how many come from one harvest, paddy (rice) or field.
@export var grow_seconds: int = 60
@export var seed_cost: int = 1
@export var harvest: int = 3
@export var paddy: bool = false
## The market level that unlocks it.
@export var unlock_level: int = 1
@export var xp: int = 1
## Which MVP store sells it (vegetable, sweets, tea).
@export var store: StringName = &""
## A catch: the water it comes from (river, lake, sea: D92).
@export var water: StringName = &""
## D254: a seasonal crop's season (spring, summer, autumn, winter): planted only then; "" for any season.
@export var season: StringName = &""
## D254: a rare seed: never in the seed shop; it drops from orders and customers (the trader ship sells some).
@export var rare: bool = false
## D662: a catch's rarity (common, uncommon, rare, epic, legendary), what it is (fish, creature, junk) and the size of its
## shadow in the water (tiny, small, medium, large, huge).
@export var rarity: StringName = &"common"
@export var catch_kind: StringName = &"fish"
@export var shadow: StringName = &"small"
## D1318 (polish-05 §4: "tourists want souvenirs"): a gift pack from the craft table; while the liner is in port, its
## tourists go first to a shop with one on the shelf and take it first.
@export var souvenir: bool = false


## What a spirit pays at night.
func fox_price() -> int:
	return maxi(1, ceili(price / 10.0))
