extends "res://tests/test_case.gd"
## Lighting presets: data for every period, blending through the day and past midnight.


func _preset(at_hour: float, energy: float, glow: float) -> LightingPreset:
	var p := LightingPreset.new()
	p.hour = at_hour
	p.sun_energy = energy
	p.lantern_glow = glow
	p.sun_color = Color(energy, energy, energy)
	return p


func test_blend_ends_and_middle() -> void:
	var a := _preset(10.0, 1.0, 0.0)
	var b := _preset(14.0, 2.0, 1.0)
	assert_near(LightingPreset.blend(a, b, 0.0).sun_energy, 1.0, 0.001)
	assert_near(LightingPreset.blend(a, b, 1.0).sun_energy, 2.0, 0.001)
	assert_near(LightingPreset.blend(a, b, 0.5).lantern_glow, 0.5, 0.001)
	assert_near(LightingPreset.blend(a, b, 0.5).sun_color.r, 1.5, 0.001)


func test_at_picks_the_presets_around_the_hour() -> void:
	var presets: Array[LightingPreset] = [_preset(14.0, 2.0, 0.0), _preset(10.0, 1.0, 0.0), _preset(20.0, 0.5, 1.0)]
	assert_near(LightingPreset.at(presets, 10.0).sun_energy, 1.0, 0.001, "exactly on a preset")
	assert_near(LightingPreset.at(presets, 12.0).sun_energy, 1.5, 0.001, "halfway (smoothstep is 0.5 there)")
	assert_near(LightingPreset.at(presets, 14.0).sun_energy, 2.0, 0.001)


func test_at_wraps_past_midnight() -> void:
	var presets: Array[LightingPreset] = [_preset(22.0, 0.0, 1.0), _preset(6.0, 1.0, 0.0)]
	assert_near(LightingPreset.at(presets, 2.0).lantern_glow, 0.5, 0.001, "02:00 is halfway from 22:00 to 06:00")
	assert_near(LightingPreset.at(presets, 23.0).lantern_glow, LightingPreset.at(presets, 23.0 + 24.0).lantern_glow, 0.001)


func test_azimuth_blends_the_short_way_round() -> void:
	var a := _preset(10.0, 1.0, 0.0)
	var b := _preset(14.0, 1.0, 0.0)
	a.sun_azimuth = 170.0
	b.sun_azimuth = -170.0
	assert_near(absf(LightingPreset.blend(a, b, 0.5).sun_azimuth), 180.0, 0.01)


func test_data_has_every_period() -> void:
	var presets: Array[LightingPreset] = DayLighting.load_presets()
	assert_true(presets.size() >= 6, "found %d presets" % presets.size())
	var periods: Dictionary = {}
	for p: LightingPreset in presets:
		periods[GameClock.period_at(p.hour)] = true
	for period: StringName in [&"dawn", &"morning", &"afternoon", &"golden_hour", &"omagatoki", &"night"]:
		assert_true(periods.has(period), "a preset in %s" % period)


func test_lanterns_on_at_night_off_by_day() -> void:
	var presets: Array[LightingPreset] = DayLighting.load_presets()
	assert_near(LightingPreset.at(presets, 13.0).lantern_glow, 0.0, 0.01)
	assert_true(LightingPreset.at(presets, 22.0).lantern_glow > 0.9)
	assert_true(LightingPreset.at(presets, 18.5).lantern_glow > 0.5, "lanterns light up at ōmagatoki")


func test_night_stays_readable() -> void:
	# lighting.md: night is never darker than about half brightness. Proxy: the
	# light reaching a surface (ambient + moon) stays at least half of the afternoon's.
	var presets: Array[LightingPreset] = DayLighting.load_presets()
	var day: LightingPreset = LightingPreset.at(presets, 13.0)
	var night: LightingPreset = LightingPreset.at(presets, 23.0)
	var day_light: float = day.ambient_color.get_luminance() * day.ambient_energy + day.sun_color.get_luminance() * day.sun_energy * 0.5
	var night_light: float = night.ambient_color.get_luminance() * night.ambient_energy + night.sun_color.get_luminance() * night.sun_energy * 0.5
	assert_true(night_light >= day_light * 0.45, "night %.2f vs day %.2f" % [night_light, day_light])
