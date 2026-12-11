class_name WeatherRuleData
extends Resource
## Polish-02 #39: how a weather changes the way customers eat and what they want (data/weather_rules/<id>.tres, written
## by tools/data/weather_rules.py; no code per weather). A rule holds while the hour's weather is one of `kinds` (any
## when empty; `heavy_only` for wind) and the temperature is within [temp_min, temp_max]. Several rules can hold at once;
## their effects multiply (patience, eating time) or combine (seats are usable only if every rule allows them).

@export var id: StringName = &""
@export var title: String = ""              # the tips card's title ("Rain")
@export var kinds: PackedStringArray = PackedStringArray()  # Weather.Kind names: "RAIN", "SNOW", "CLEAR"…
@export var heavy_only: bool = false        # only the heavy (windy) hours of those kinds
@export var temp_min: int = -100
@export var temp_max: int = 100
@export var open_seats: bool = true         # a stall's open-air seats can be used
@export var light_seats: bool = true        # light seats (stools) and parasols can be used (wind: false)
## Pieces with one of these tags shelter the bench they stand by (within `shelter_reach` m), or are themselves sheltered.
@export var shelter_tags: PackedStringArray = PackedStringArray()
@export var shelter_reach: float = 3.5
@export var carry_chance: float = 0.0       # customers who bring their own (an umbrella, a fan, a hat)
@export var helpers: PackedStringArray = PackedStringArray()  # town businesses that help (and are busier: Demand)
@export var helper_carry: float = 0.0       # more customers carry one when a helping business stands in the town
@export var patience: float = 1.0           # a line's patience for customers without shelter or their own
@export var eat_time: float = 1.0           # how long they eat without shelter or their own
@export var wanted: PackedStringArray = PackedStringArray()   # goods customers want more now (Demand)
@export var tips: PackedStringArray = PackedStringArray()     # the tips card's lines: what customers need now


func holds(kind: int, heavy: bool, temperature: int) -> bool:
	if not kinds.is_empty() and not kinds.has(String(Weather.Kind.keys()[kind])):
		return false
	if heavy_only and not heavy:
		return false
	return temperature >= temp_min and temperature <= temp_max
