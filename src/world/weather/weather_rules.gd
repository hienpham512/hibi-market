class_name WeatherRules
extends RefCounted
## Polish-02 #39: the weather rules in force (data/weather_rules, WeatherRuleData) and what they add up to. Pure
## functions of UTC like the weather itself (drawn per real hour), so the rules, the customers and the HUD agree.

const FOLDER: String = "res://data/weather_rules"
static var _all: Array[WeatherRuleData] = []
## The tips card when the weather changes (Settings: on by default).
const SECTION: String = "gameplay"
const TIPS_KEY: String = "weather_tips"
static var settings_path: String = DeviceSettings.DEFAULT_PATH
static var _tips: int = -1


static func tips_on() -> bool:
	if _tips < 0:
		_tips = 1 if bool(DeviceSettings.get_value(settings_path, SECTION, TIPS_KEY, true)) else 0
	return _tips == 1


static func set_tips_on(on: bool) -> void:
	_tips = 1 if on else 0
	DeviceSettings.set_value(settings_path, SECTION, TIPS_KEY, on)


static func all() -> Array[WeatherRuleData]:
	if _all.is_empty():
		for f: String in ResourceLoader.list_directory(FOLDER):
			var r := load(FOLDER.path_join(f.trim_suffix(".remap"))) as WeatherRuleData if f.ends_with(".tres") or f.ends_with(".tres.remap") else null
			if r != null:
				_all.append(r)
		_all.sort_custom(func(a: WeatherRuleData, b: WeatherRuleData) -> bool: return String(a.id) < String(b.id))
	return _all


## The rules holding at `unix`.
static func active(unix: int) -> Array[WeatherRuleData]:
	var w: Array = Weather.draw(unix)
	var t: int = Weather.temperature(unix)
	var out: Array[WeatherRuleData] = []
	for r: WeatherRuleData in all():
		if r.holds(int(w[0]), bool(w[1]), t):
			out.append(r)
	return out


## Which rules hold: their ids joined (the tips card opens when this changes).
static func signature(unix: int) -> String:
	return ",".join(active(unix).map(func(r: WeatherRuleData) -> String: return String(r.id)))


static func open_seats(unix: int) -> bool:
	return active(unix).all(func(r: WeatherRuleData) -> bool: return r.open_seats)


static func light_seats(unix: int) -> bool:
	return active(unix).all(func(r: WeatherRuleData) -> bool: return r.light_seats)


## A customer's line patience and eating time factors when they have no shelter and nothing of their own.
static func patience(unix: int) -> float:
	var f: float = 1.0
	for r: WeatherRuleData in active(unix):
		f *= r.patience
	return f


static func eat_time(unix: int) -> float:
	var f: float = 1.0
	for r: WeatherRuleData in active(unix):
		f *= r.eat_time
	return f


## The chance a customer brings their own (an umbrella in the rain, a fan in the heat): more with a helping business.
static func carry_chance(unix: int, town_built: Callable) -> float:
	var best: float = 1.0
	var any: bool = false
	for r: WeatherRuleData in active(unix):
		if r.patience >= 1.0 and r.open_seats:
			continue
		any = true
		var c: float = r.carry_chance
		for h: String in r.helpers:
			if bool(town_built.call(h)):
				c += r.helper_carry
				break
		best = minf(best, clampf(c, 0.0, 1.0))
	return best if any else 1.0


## The tags that shelter now (a covered place in the rain, shade in the heat…).
static func shelter_tags(unix: int) -> PackedStringArray:
	var out := PackedStringArray()
	for r: WeatherRuleData in active(unix):
		for t: String in r.shelter_tags:
			if not out.has(t):
				out.append(t)
	return out


static func wanted(unix: int) -> Array[String]:
	var out: Array[String] = []
	for r: WeatherRuleData in active(unix):
		for id: String in r.wanted:
			if not out.has(id):
				out.append(id)
	return out


static func helpers(unix: int) -> Array[String]:
	var out: Array[String] = []
	for r: WeatherRuleData in active(unix):
		for id: String in r.helpers:
			if not out.has(id):
				out.append(id)
	return out
