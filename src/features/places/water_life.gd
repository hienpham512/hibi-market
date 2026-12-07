class_name WaterLife
extends Node3D
## Life on a place's water (world.md 5.4 and 5.6): at the market, floating paper lanterns drift down the river from
## golden hour through the night; boats follow the place's routes (the ferry across the lake, fishing boats, the
## merchant boat from the sea, the spirits' lantern boats at night). Look only: no gameplay.

const FLOATING_LANTERN: String = "res://assets/models/world/water_floating_lantern_a.glb"
const LANTERNS: int = 12
const DRIFT: float = 0.18  # metres per second, downstream (+X)
const RIVER_END_X: float = 28.0
const RIVER_START_X: float = -28.0

var place: PlaceBase
## The boats' routes (MarketBase.BOAT_ROUTES, FarmBase.BOAT_ROUTES).
var routes: Array[Dictionary] = []
## Floating lanterns on the river street's river (the market).
var river_lanterns: bool = false
var _lanterns: Array[Node3D] = []
var _phase: Array[float] = []
## Each boat: {node, route: PackedVector3Array, speed, at: float (distance along), when: "day"/"night"/"always",
## bob}
var _boats: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 5
	var lantern_scene := load(FLOATING_LANTERN) as PackedScene
	for i: int in (LANTERNS if river_lanterns else 0):
		var l: Node3D = lantern_scene.instantiate()
		l.name = "FloatingLantern%d" % i
		add_child(l)
		ToonMaterials.apply(l)
		l.position = Vector3(_rng.randf_range(RIVER_START_X, RIVER_END_X), LookDev.WATER_LEVEL + 0.01,
			_rng.randf_range(LookDev.RIVER_NEAR_Z + 1.0, LookDev.RIVER_FAR_Z - 1.2))
		l.rotation.y = _rng.randf() * TAU
		_lanterns.append(l)
		_phase.append(_rng.randf() * TAU)
	for route: Dictionary in routes:
		if not ResourceLoader.exists(route.model):
			continue
		var scene := load(route.model) as PackedScene
		if scene == null:
			continue
		var boat: Node3D = scene.instantiate()
		boat.name = String(route.name)
		add_child(boat)
		ToonMaterials.apply(boat)
		var points := PackedVector3Array()
		for p: Vector2 in route.points:
			points.append(Vector3(p.x, LookDev.WATER_LEVEL + 0.02, p.y))
		_boats.append({"node": boat, "route": points, "speed": route.speed, "at": _rng.randf() * _length(points),
			"when": route.when, "loop": route.get("loop", false), "bob": _rng.randf() * TAU})


func _process(delta: float) -> void:
	if place == null:
		return
	var h: float = place.lighting.hour()
	var evening: bool = h >= 17.0 or h < 5.0
	var night: bool = place.is_night()
	var t: float = Time.get_ticks_msec() / 1000.0
	for i: int in _lanterns.size():
		var l: Node3D = _lanterns[i]
		l.visible = evening
		if not evening:
			continue
		l.position.x += DRIFT * delta * (0.8 + 0.4 * sin(_phase[i]))
		if l.position.x > RIVER_END_X:
			l.position.x = RIVER_START_X
		l.position.y = LookDev.WATER_LEVEL + 0.01 + 0.015 * sin(t * 1.3 + _phase[i])
		l.rotation.z = 0.04 * sin(t * 0.9 + _phase[i])
	for b: Dictionary in _boats:
		var node: Node3D = b.node
		var shown: bool = b.when == "always" or (b.when == "night") == night
		node.visible = shown
		if not shown:
			continue
		var route: PackedVector3Array = b.route
		var total: float = _length(route)
		b.at = float(b.at) + float(b.speed) * delta
		var span: float = total if b.loop else total * 2.0
		var d: float = fposmod(float(b.at), span)
		var back: bool = not b.loop and d > total
		if back:
			d = span - d
		var here: Vector3 = _point_at(route, d)
		var ahead: Vector3 = _point_at(route, clampf(d + (-1.0 if back else 1.0), 0.0, total))
		node.position = here + Vector3(0, 0.025 * sin(t * 1.1 + float(b.bob)), 0)
		if ahead.distance_to(here) > 0.01:
			node.rotation.y = atan2(-(ahead.z - here.z), ahead.x - here.x)  # (the bow is +X)
		node.rotation.z = 0.025 * sin(t * 0.8 + float(b.bob))


static func _length(route: PackedVector3Array) -> float:
	var total: float = 0.0
	for i: int in route.size() - 1:
		total += route[i].distance_to(route[i + 1])
	return total


## A boat by its route's name (the merchant boat: GamePlay opens the orders from it), null if none.
func boat(boat_name: String) -> Node3D:
	for b: Dictionary in _boats:
		if (b.node as Node3D).name == boat_name:
			return b.node
	return null


static func _point_at(route: PackedVector3Array, d: float) -> Vector3:
	for i: int in route.size() - 1:
		var seg: float = route[i].distance_to(route[i + 1])
		if d <= seg:
			return route[i].lerp(route[i + 1], d / maxf(seg, 0.001))
		d -= seg
	return route[route.size() - 1]
