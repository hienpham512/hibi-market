extends "res://tests/test_case.gd"
## Polish-02 #39: the weather's rules are data (data/weather_rules) and change where and how customers eat.


func _hour_where(cond: Callable) -> int:
	var t: int = 1_800_000_000
	for h: int in 24 * 400:
		if bool(cond.call(t + h * 3600)):
			return t + h * 3600
	return -1


func test_rules_are_data() -> void:
	var rules: Array[WeatherRuleData] = WeatherRules.all()
	assert_true(rules.size() >= 5, "rain, snow, cold, hot, wind at least")
	var ids: Array = rules.map(func(r: WeatherRuleData) -> String: return String(r.id))
	for id: String in ["rain", "snow", "cold", "hot", "wind"]:
		assert_true(ids.has(id), id)
	for r: WeatherRuleData in rules:
		assert_false(r.tips.is_empty(), "%s has tips" % r.id)


func test_rain_closes_open_seats() -> void:
	var t: int = _hour_where(func(u: int) -> bool: return int(Weather.draw(u)[0]) == Weather.Kind.RAIN)
	assert_true(t > 0, "a rainy hour")
	assert_false(WeatherRules.open_seats(t), "no open seats in the rain")
	assert_true(WeatherRules.patience(t) < 1.0, "less patience without shelter")
	assert_true(WeatherRules.shelter_tags(t).has("covered"), "covered places shelter")
	var none: float = WeatherRules.carry_chance(t, func(_id: String) -> bool: return false)
	var shop: float = WeatherRules.carry_chance(t, func(id: String) -> bool: return id == "umbrella")
	assert_true(shop > none, "an umbrella shop: more umbrellas")
	assert_true(Demand.is_wanted(t, "udon"), "hot noodles wanted (from the data)")
	assert_eq(Demand.town_bonus(t, "umbrella"), Demand.TOWN_BONUS, "the umbrella shop is busier")


func test_mild_and_hot_hours() -> void:
	var mild: int = _hour_where(func(u: int) -> bool: return WeatherRules.active(u).is_empty())
	assert_true(mild > 0 and WeatherRules.open_seats(mild) and WeatherRules.patience(mild) == 1.0, "mild: nothing changes")
	var hot := load("res://data/weather_rules/hot.tres") as WeatherRuleData
	assert_true(hot.holds(Weather.Kind.CLEAR, false, 30), "a clear 30 °C hour is hot")
	assert_false(hot.holds(Weather.Kind.CLEAR, false, 20), "20 °C is not")
	assert_false(hot.holds(Weather.Kind.RAIN, false, 30), "not in the rain")
	var wind := load("res://data/weather_rules/wind.tres") as WeatherRuleData
	assert_true(wind.holds(Weather.Kind.CLOUDY, true, 15) and not wind.holds(Weather.Kind.CLOUDY, false, 15), "wind: heavy hours only")
	assert_false(wind.light_seats, "no light seats in the wind")
