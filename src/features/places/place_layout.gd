class_name PlaceLayout
extends Resource
## A place's layout (data/market/*.tres, data/farm/*.tres): its buildings with levels (the market's stores, the
## farm's workshops), its placed pieces, and for the market the street customers walk and the gate they come and go
## by (docs/world.md: the market on the water, the farm on the hill).

@export var buildings: Array[BuildingSlot] = []
@export var pieces: Array[PlacePiece] = []
## The street's packed-earth rectangle (x, z, width, depth), painted on the ground.
@export var street: Rect2 = Rect2()
## The line along the street that customers walk (its z), and where they appear and leave (outside the gate).
@export var walk_z: float = 4.0
@export var gate_point: Vector3 = Vector3.ZERO
@export var camera_start: Vector3 = Vector3.ZERO
## Where no grass grows besides the street (store yards, the gate).
@export var no_grass: Array[Rect2] = []
## A town's other streets, painted as packed earth (x, z, width, depth), and its plaza (centre x, z, radii x, z;
## none if zero): the market town's lakeside promenade.
@export var streets: Array[Rect2] = []
## Each street's paving (0 earth, 1 stone flagstones, 2 brick, 3 cobbles) and the plaza's.
@export var street_kinds: PackedInt32Array = PackedInt32Array()
@export var plaza_kind: int = 0
@export var plaza: Vector4 = Vector4.ZERO
## The townsfolk's walking network: points (x, z) and links (pairs of point indices).
@export var walk_points: PackedVector2Array = PackedVector2Array()
@export var walk_links: PackedInt32Array = PackedInt32Array()
## D1078: each walk point's cost to cross (a street 1, grass more), empty: all 1; with them, ways are found by A*.
var walk_weights: PackedFloat32Array = PackedFloat32Array()
var _astar: AStar2D = null


func building(id: StringName) -> BuildingSlot:
	for s: BuildingSlot in buildings:
		if s.id == id:
			return s
	return null


## The pieces of one kind.
func pieces_of(kind: PlacePiece.Kind) -> Array[PlacePiece]:
	return pieces.filter(func(p: PlacePiece) -> bool: return p.kind == kind)


## The shortest way along the walking network from one place to another (x, z): the nearest network point to each,
## the points between (Dijkstra over the links), and the destination itself. A straight line without a network.
func path(from: Vector2, to: Vector2, skip: Callable = Callable()) -> PackedVector2Array:
	var out := PackedVector2Array()
	if walk_points.is_empty():
		out.append(to)
		return out
	if not walk_weights.is_empty() and not skip.is_valid():  # (D1078: a big network (the market's dry land): A*)
		return _astar_path(from, to)
	var a: int = nearest_point(from)
	var b: int = nearest_point(to)
	var n: int = walk_points.size()
	var dist := PackedFloat32Array()
	dist.resize(n)
	dist.fill(INF)
	var prev := PackedInt32Array()
	prev.resize(n)
	prev.fill(-1)
	var done := PackedByteArray()
	done.resize(n)
	dist[a] = 0.0
	var neighbours: Array[PackedInt32Array] = _neighbours()
	for _step: int in n:
		var u: int = -1
		var best: float = INF
		for i: int in n:
			if done[i] == 0 and dist[i] < best:
				best = dist[i]
				u = i
		if u < 0 or u == b:
			break
		done[u] = 1
		for v: int in neighbours[u]:
			if skip.is_valid() and bool(skip.call(u, v)):  # (D252: a link the caller can't walk, e.g. across water)
				continue
			var d: float = dist[u] + walk_points[u].distance_to(walk_points[v])
			if d < dist[v]:
				dist[v] = d
				prev[v] = u
	if dist[b] == INF:  # (D252: no dry way there: stay at the start's point)
		out.append(walk_points[a])
		return out
	var chain: Array[int] = []
	var at: int = b
	while at >= 0:
		chain.push_front(at)
		if at == a:
			break
		at = prev[at]
	for i: int in chain:
		out.append(walk_points[i])
	out.append(to)
	return out


## D1078: the way by A* over the walk network, its points' weights making the streets the easier way.
func _astar_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	_ensure_astar()
	var out := PackedVector2Array()
	var a: int = nearest_point(from)
	var b: int = nearest_point(to)
	var ids: PackedInt64Array = _astar.get_id_path(a, b)
	if ids.is_empty():  # (no dry way there: stay at the start's point)
		out.append(walk_points[a])
		return out
	for id: int in ids:
		out.append(walk_points[id])
	out.append(to)
	return out


func _ensure_astar() -> void:
	if _astar == null or _astar.get_point_count() != walk_points.size():
		_astar = AStar2D.new()
		_astar.reserve_space(walk_points.size())
		for i: int in walk_points.size():
			_astar.add_point(i, walk_points[i], walk_weights[i] if i < walk_weights.size() else 1.0)
		for k: int in range(0, walk_links.size() - 1, 2):
			_astar.connect_points(walk_links[k], walk_links[k + 1])


func nearest_point(p: Vector2) -> int:
	if not walk_weights.is_empty():  # (D1079: thousands of points: the A* graph's own lookup, not a loop over them all)
		_ensure_astar()
		return int(_astar.get_closest_point(p))
	var best: int = 0
	for i: int in walk_points.size():
		if walk_points[i].distance_squared_to(p) < walk_points[best].distance_squared_to(p):
			best = i
	return best


var _links_cache: Array[PackedInt32Array] = []


func _neighbours() -> Array[PackedInt32Array]:
	if _links_cache.size() == walk_points.size():
		return _links_cache
	_links_cache.clear()
	_links_cache.resize(walk_points.size())
	for i: int in _links_cache.size():
		_links_cache[i] = PackedInt32Array()
	for k: int in range(0, walk_links.size() - 1, 2):
		_links_cache[walk_links[k]].append(walk_links[k + 1])
		_links_cache[walk_links[k + 1]].append(walk_links[k])
	return _links_cache
