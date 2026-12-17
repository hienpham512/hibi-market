class_name GateLamps
extends Node3D
## Polish-03 #26 (the owner: "remove the light string that runs from outside the gate across the bridge; put lanterns
## along that way instead"): lantern posts along the way in, from where the customers arrive outside the town to the
## gate, a post every SPACING metres on alternate sides, none on the bridge (it has its own lamps). Lit like the
## lake's lamps (glowing parts, RichLight's pools). Built once. (D106's street strings are gone: 12 Dec.)

const MODEL: String = "res://assets/models/world/town_lantern_post.glb"
const SPACING: float = 4.5
const SIDE: float = 1.7
const MAX_LAMPS: int = 12
## Kept clear of the bridge's middle (its own lamps light it).
const BRIDGE_CLEAR: float = 3.5
## D1020: kept out of the gate's passage (it is 6 m wide); the pair just outside it stays.
const GATE_CLEAR: float = 4.5  # (D1076: the whole gate (6 m long) and its eaves: was 2.6, its middle only)
var _gate_at: Vector3 = Vector3.INF

var market: MarketBase
var lamps: Array[Node3D] = []


## The way in (x, z points): the walk path from outside the town to the gate.
static func way_in(m: MarketBase) -> PackedVector2Array:
	if m == null or m.layout == null or m.world == null or m.world.grid == null:
		return PackedVector2Array()
	var gate: Vector3 = _piece_at(m, &"ruin_gate")
	if gate == Vector3.INF:
		return PackedVector2Array()
	var from := Vector2(m.layout.gate_point.x, m.layout.gate_point.z)
	var out := PackedVector2Array([from])
	out.append_array(m.layout.path(from, Vector2(gate.x, gate.z)))
	return out


## Is this spot on the way in (within `reach` metres of it)?
static func near(way: PackedVector2Array, at: Vector2, reach: float = 2.5) -> bool:
	for i: int in way.size() - 1:
		if Geometry2D.get_closest_point_to_segment(at, way[i], way[i + 1]).distance_to(at) < reach:
			return true
	return false


static func _piece_at(m: MarketBase, id: StringName) -> Vector3:
	for uid: Variant in m.world.grid.pieces:
		if (m.world.grid.pieces[uid].data as BuildPieceData).id == id and m.world.nodes.has(uid):
			return (m.world.nodes[uid] as Node3D).global_position
	return Vector3.INF


func build() -> void:
	if not lamps.is_empty() or market == null:
		return
	var scene := load(MODEL) as PackedScene
	var way: PackedVector2Array = way_in(market)
	if scene == null or way.size() < 2:
		return
	var bridge: Vector3 = _piece_at(market, &"old_bridge")
	var gate: Vector3 = _piece_at(market, &"ruin_gate")
	_gate_at = gate
	var walked: float = SPACING * 0.5
	var side: float = 1.0
	for i: int in way.size() - 1:
		var a: Vector2 = way[i]
		var b: Vector2 = way[i + 1]
		var length: float = a.distance_to(b)
		if length < 0.01:
			continue
		var dir: Vector2 = (b - a) / length
		var normal := Vector2(-dir.y, dir.x)
		while walked <= length and lamps.size() < MAX_LAMPS:
			var at: Vector2 = a + dir * walked + normal * SIDE * side
			walked += SPACING
			side = -side
			if bridge != Vector3.INF and at.distance_to(Vector2(bridge.x, bridge.z)) < BRIDGE_CLEAR:
				continue
			# D1020 (the owner's screenshot: a lantern post in the middle of the gate: "remove it"): none under the gate
			if gate != Vector3.INF and at.distance_to(Vector2(gate.x, gate.z)) < GATE_CLEAR:
				continue
			_post(scene, at)
		walked -= length
	var last: Vector2 = way[way.size() - 1]  # (a pair either side of the way, just outside the gate)
	var prev: Vector2 = way[way.size() - 2]
	var d: Vector2 = (last - prev).normalized()
	for sgn: float in [-1.0, 1.0]:  # (D1038: clear of the gate's eaves and outside its posts, never under it)
		_post(scene, last - d * 4.0 + Vector2(-d.y, d.x) * (SIDE + 1.9) * sgn)


func _post(scene: PackedScene, at: Vector2) -> void:
	# (D1076, the owner: "the market's gate still has a lantern stand in its middle": no post, the pair's either, within
	# reach of the gate, whichever way the path meets it)
	if _gate_at != Vector3.INF and at.distance_to(Vector2(_gate_at.x, _gate_at.z)) < GATE_CLEAR:
		return
	for l: Node3D in lamps:  # (never two posts on top of each other)
		if Vector2(l.global_position.x, l.global_position.z).distance_to(at) < 1.5:
			return
	var post: Node3D = scene.instantiate()
	post.name = "GateLamp"
	add_child(post)
	var y: float = market.terrain.height(at.x, at.y) if market.terrain != null else 0.0
	post.global_position = Vector3(at.x, y, at.y)
	var glows: Array[Vector3] = ToonMaterials.apply(post)
	MeshMerge.merge(post)
	market.set_glows(post, glows)
	lamps.append(post)
