class_name GiantData
extends Resource
## One giant spirit (docs/events.md Phase 2; D1126): data only, adding a giant needs no code.
## data/events/giants/<id>.tres. Friendly, hungry, never evil: it is handled with the farm's own goods.

@export var id: StringName = &""
@export var display_name: String = ""
## Its character (data/characters/<id>.tres, the market events' cast).
@export var character: StringName = &""
## How often it is picked among the giants whose conditions are met tonight.
@export var weight: float = 1.0
## The fallback when no other giant's conditions are met (Daidarabotchi).
@export var fallback: bool = false
## Conditions: seasons ("Winter", "Spring", "Summer", "Autumn"; empty: any), weathers (Weather.NAMES' keys as words:
## "CLEAR", "RAIN"…; empty: any), the sea unlocked, a full moon only, at most once a season.
@export var seasons: PackedStringArray = PackedStringArray()
@export var weathers: PackedStringArray = PackedStringArray()
@export var needs_sea: bool = false
@export var full_moon: bool = false
@export var once_a_season: bool = false
## How it moves (GiantEvent): "walk_to_centre" (Daidarabotchi; the others come later).
@export var behaviour: StringName = &"walk_to_centre"
## Its pace (times its walk).
@export var pace: float = 0.6
## What it eats: item id -> how much one fills its meter (farm crops, farm factory goods, fish; never stall dishes).
## Only those in season tonight are asked for.
@export var liked: Dictionary = {}
## Favourites fill this many times more.
@export var favourites: PackedStringArray = PackedStringArray()
@export var favourite_bonus: float = 3.0
## The meter to fill (at normal strength; calm and strong nights scale it).
@export var hunger: float = 20.0
## A full meter's reward: rolls of {"kind": "coins" | "kokorozuke" | "rare_seed" | "item", "id" (item), "min", "max",
## "weight"}, more rolls for a strong night and for favourites given.
@export var rewards: Array[Dictionary] = []
@export var reward_rolls: int = 2
## A failure (it sat in the market's middle unfed): this share of the stock of the stalls nearest the middle (never rare
## goods, never the storehouse).
@export var loss_share: Vector2 = Vector2(0.05, 0.10)
@export var loss_stalls: int = 3
