class_name RiverLife
extends Node3D
## Life on the market's river (world.md 5): floating paper lanterns drift downstream from golden hour through the
## night (tōrō nagashi; the spirits come by them at ōmagatoki), and a spirit lantern boat glides along at night.
## Look only: no gameplay.

const FLOATING_LANTERN: String = "res://assets/models/world/water_floating_lantern_a.glb"
const LANTERN_BOAT: String = "res://assets/models/world/boat_lantern_a.glb"
const LANTERNS: int = 12
const DRIFT: float = 0.18  # metres per second, downstream (+X)
const BOAT_SPEED: float = 0.45
const HALF_LENGTH: float = 26.0

var market: MarketBase
var _lanterns: Array[Node3D] = []
var _phase: Array[float] = []
var _boat: Node3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 5
	var lantern_scene := load(FLOATING_LANTERN) as PackedScene
	for i: int in LANTERNS:
		var l: Node3D = lantern_scene.instantiate()
		l.name = "FloatingLantern%d" % i
		add_child(l)
		ToonMaterials.apply(l)
		l.position = Vector3(_rng.randf_range(-HALF_LENGTH, HALF_LENGTH), LookDev.WATER_LEVEL + 0.01,
			_rng.randf_range(LookDev.RIVER_NEAR_Z + 1.0, LookDev.RIVER_FAR_Z - 1.2))
		l.rotation.y = _rng.randf() * TAU
		_lanterns.append(l)
		_phase.append(_rng.randf() * TAU)
	_boat = (load(LANTERN_BOAT) as PackedScene).instantiate()
	_boat.name = "LanternBoat"
	add_child(_boat)
	ToonMaterials.apply(_boat)
	_boat.position = Vector3(-HALF_LENGTH * 0.5, LookDev.WATER_LEVEL + 0.02, (LookDev.RIVER_NEAR_Z + LookDev.RIVER_FAR_Z) / 2.0 + 0.6)


func _process(delta: float) -> void:
	if market == null:
		return
	var h: float = market.lighting.hour()
	var evening: bool = h >= 17.0 or h < 5.0
	var night: bool = market.is_night()
	var t: float = Time.get_ticks_msec() / 1000.0
	for i: int in _lanterns.size():
		var l: Node3D = _lanterns[i]
		l.visible = evening
		if not evening:
			continue
		l.position.x += DRIFT * delta * (0.8 + 0.4 * sin(_phase[i]))
		if l.position.x > HALF_LENGTH:
			l.position.x = -HALF_LENGTH
		l.position.y = LookDev.WATER_LEVEL + 0.01 + 0.015 * sin(t * 1.3 + _phase[i])
		l.rotation.z = 0.04 * sin(t * 0.9 + _phase[i])
	_boat.visible = night
	if night:
		_boat.position.x += BOAT_SPEED * delta
		if _boat.position.x > HALF_LENGTH:
			_boat.position.x = -HALF_LENGTH
		_boat.position.y = LookDev.WATER_LEVEL + 0.02 + 0.02 * sin(t * 1.1)
		_boat.rotation.z = 0.03 * sin(t * 0.8)
		_boat.rotation.y = 0.0  # (its prow points downstream, +X)
