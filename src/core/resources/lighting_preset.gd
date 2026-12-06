class_name LightingPreset
extends Resource
## The look of one part of the day (docs/lighting.md, "Period presets").
## Data only: data/lighting/<period>.tres, tuned without code. DayLighting
## blends between the presets around the current game hour.

## The game hour this preset is exactly reached (0..24).
@export_range(0.0, 24.0, 0.25) var hour: float = 12.0
@export_group("Sun / moon")
@export var sun_color: Color = Color(1.0, 0.93, 0.80)
@export_range(0.0, 4.0, 0.05) var sun_energy: float = 1.2
## Height of the sun above the horizon, degrees.
@export_range(-10.0, 90.0, 1.0) var sun_elevation: float = 45.0
## Compass direction the light comes from, degrees (0 = from +Z / south-east of
## the default view; the default view sees it from the top left).
@export_range(-180.0, 180.0, 1.0) var sun_azimuth: float = -35.0
@export_group("Ambient and shadows")
@export var ambient_color: Color = Color(0.62, 0.52, 0.56)
@export_range(0.0, 2.0, 0.05) var ambient_energy: float = 0.45
## How much the shaded side is lifted by its tint (colored shadows).
@export_range(0.0, 1.0, 0.05) var shadow_fill: float = 0.35
@export_group("Sky")
@export var sky_top: Color = Color(0.48, 0.68, 0.86)
@export var sky_horizon: Color = Color(0.96, 0.88, 0.74)
@export var cloud_color: Color = Color(1.0, 0.97, 0.92)
@export_group("Atmosphere and grading")
@export var fog_color: Color = Color(0.92, 0.86, 0.76)
@export_range(0.0, 0.1, 0.001) var fog_density: float = 0.004
@export_range(0.0, 2.0, 0.05) var saturation: float = 1.0
@export_range(0.0, 2.0, 0.05) var brightness: float = 1.0
@export_range(0.0, 2.0, 0.05) var contrast: float = 1.0
@export_group("Water")
## The colour the water leans to at this hour, alpha = how much (world.md: "the
## lake turns gold" at golden hour, rose at ōmagatoki). Alpha 0 leaves it alone.
@export var water_tint: Color = Color(1, 1, 1, 0)
@export_group("Lights at night")
## 0 = lanterns off .. 1 = lanterns fully lit (paper glow and lantern lights).
@export_range(0.0, 1.0, 0.05) var lantern_glow: float = 0.0
## Tint for the painted characters (so they belong to the light of the hour).
@export var character_tint: Color = Color(1, 1, 1)


## The blend of two presets: t = 0 gives a, t = 1 gives b.
static func blend(a: LightingPreset, b: LightingPreset, t: float) -> LightingPreset:
	var out := LightingPreset.new()
	out.hour = lerpf(a.hour, b.hour, t)
	for property: Dictionary in a.get_property_list():
		if not (property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var name: StringName = property.name
		if name == &"hour":
			continue
		var va: Variant = a.get(name)
		var vb: Variant = b.get(name)
		if va is Color:
			out.set(name, (va as Color).lerp(vb, t))
		elif va is float:
			if name == &"sun_azimuth":
				out.set(name, rad_to_deg(lerp_angle(deg_to_rad(va), deg_to_rad(vb), t)))
			else:
				out.set(name, lerpf(va, vb, t))
	return out


## The look at `at_hour` from presets (any order): blends the two around it,
## wrapping past midnight.
static func at(presets: Array[LightingPreset], at_hour: float) -> LightingPreset:
	if presets.is_empty():
		return LightingPreset.new()
	var sorted: Array[LightingPreset] = presets.duplicate()
	sorted.sort_custom(func(x: LightingPreset, y: LightingPreset) -> bool: return x.hour < y.hour)
	at_hour = fposmod(at_hour, 24.0)
	if sorted.size() == 1:
		return sorted[0]
	var after: int = sorted.size()
	for i: int in sorted.size():
		if sorted[i].hour > at_hour:
			after = i
			break
	var b: LightingPreset = sorted[after % sorted.size()]
	var a: LightingPreset = sorted[(after - 1 + sorted.size()) % sorted.size()]
	var span: float = fposmod(b.hour - a.hour, 24.0)
	var into: float = fposmod(at_hour - a.hour, 24.0)
	var t: float = into / span if span > 0.0 else 0.0
	return blend(a, b, smoothstep(0.0, 1.0, t))
