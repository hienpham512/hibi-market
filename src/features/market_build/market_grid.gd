class_name MarketGrid
extends RefCounted
## The market's grid (D75, game-flow.md section 9.5): 2 m cells over the fixed terrain, each with its fixed type
## (land, shore, shallow, deep, slope) from the land's height, two layers of placed pieces (ground tiles; everything
## else), the land plots the player owns, and the rules: where a piece may stand and why not, which cells people walk
## on, which of them connect to the road. A plain object shared by the build mode and MarketRules (rule 6: the rules
## check every placement).

const CELL: float = 2.0
const ORIGIN: Vector2 = Vector2(-64.0, -100.0)
const SIZE: Vector2i = Vector2i(70, 72)
const PIECES_DIR: String = "res://data/build/"
## The land plots (world rect x, z, w, d; coins; market level): the first is owned from the start (the river mouth).
const PLOTS: Dictionary = {
	"west_town": [Rect2(-38, -46, 40, 50), 0, 1],
	"east_town": [Rect2(2, -46, 36, 50), 300, 2],
	"lakeside_north": [Rect2(-38, -62, 76, 16), 450, 3],
	"far_bank": [Rect2(-44, 10, 88, 12), 500, 4],
	"east_hill": [Rect2(40, -42, 30, 30), 700, 5],
	"temple_hill": [Rect2(-24, -100, 60, 36), 900, 6],
	"port": [Rect2(40, 10, 38, 32), 1200, 8],
}
## Where the old road enters from the farm (its first cell connects every path to the world).
const ROAD_START: Vector2i = Vector2i(0, 36)

var terrain: WorldTerrain
var kinds: PackedByteArray = PackedByteArray()  # per cell: 0 land, 1 shore, 2 shallow, 3 deep, 4 slope
var owned: Array = []                         # plot ids
var pieces: Dictionary = {}                   # uid -> {data: BuildPieceData, at: Vector2i, turn: int, bp: bool}
var ground_at: Dictionary = {}                # cell -> uid (ground tiles)
var object_at: Dictionary = {}                # cell -> uid (everything else)
var on_at: Dictionary = {}                    # cell -> [uids] pieces sitting on a host there (polish-01 item 39)
## Small decorations in quarters of a cell (BuildPieceData.is_small, D297): cell -> [4 uids, "" where free]; quarter q:
## 0 north-west, 1 north-east, 2 south-west, 3 south-east.
var quarter_at: Dictionary = {}
## Polish-01 item 39: a host's surfaces, the first that suits a piece wins (a lantern on a bridge sits on its deck).
const SURFACE_ORDER: Array[String] = ["deck", "rail", "counter", "fence_top", "rim", "wall", "water"]
static var _data_cache: Dictionary = {}

const KIND_NAMES: Array[String] = ["land", "shore", "shallow", "deep", "slope"]


static func piece_data(id: StringName) -> BuildPieceData:
	if _data_cache.has(id):
		return _data_cache[id]
	var path: String = PIECES_DIR + String(id) + ".tres"
	var d: BuildPieceData = load(path) as BuildPieceData if ResourceLoader.exists(path) else null
	_data_cache[id] = d
	return d


static func all_pieces() -> Array[BuildPieceData]:
	var out: Array[BuildPieceData] = []
	for f: String in ResourceLoader.list_directory(PIECES_DIR):
		if f.ends_with(".tres"):
			var d := piece_data(StringName(f.get_basename()))
			if d != null:
				out.append(d)
	return out


func _init(land: WorldTerrain = null) -> void:
	terrain = land
	kinds.resize(SIZE.x * SIZE.y)
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			kinds[y * SIZE.x + x] = _kind_of(Vector2i(x, y))


func _kind_of(cell: Vector2i) -> int:
	if terrain == null:
		return 0
	var c: Vector2 = center(cell)
	var h: float = terrain.height(c.x, c.y)
	var w: float = LookDev.WATER_LEVEL
	if h < w - 1.1:
		return 3
	if h < w:
		return 2
	if h < w + 0.45:
		return 1
	return 4 if terrain.slope(c.x, c.y) > 0.4 else 0


# --- cells -------------------------------------------------------------------------------------------------------

func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < SIZE.x and cell.y < SIZE.y


func kind(cell: Vector2i) -> String:
	return KIND_NAMES[kinds[cell.y * SIZE.x + cell.x]] if inside(cell) else "deep"


func cell_of(world: Vector3) -> Vector2i:
	return Vector2i(floori((world.x - ORIGIN.x) / CELL), floori((world.z - ORIGIN.y) / CELL))


func center(cell: Vector2i) -> Vector2:
	return ORIGIN + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


## Which quarter of its cell a world point is in (0 NW, 1 NE, 2 SW, 3 SE).
func quarter_of(world: Vector3) -> int:
	var f: Vector2 = (Vector2(world.x, world.z) - ORIGIN) / CELL
	return (1 if f.x - floorf(f.x) >= 0.5 else 0) + (2 if f.y - floorf(f.y) >= 0.5 else 0)


## A quarter's centre (world x, z).
func quarter_center(cell: Vector2i, q: int) -> Vector2:
	return center(cell) + Vector2(-0.25 if q % 2 == 0 else 0.25, -0.25 if q < 2 else 0.25) * CELL


## A small piece's quarter in the cell: `prefer` if it is free there, else the first free one (-1: none, or not small).
func free_quarter(d: BuildPieceData, at: Vector2i, turn: int, ignore_uid: String = "", prefer: int = -1) -> int:
	if not d.is_small():
		return -1
	var order: Array = [prefer] if prefer >= 0 else []
	for q: int in 4:
		if q != prefer:
			order.append(q)
	for q: int in order:
		if check(d, at, turn, ignore_uid, q) in [&"", &"no_path"]:
			return q
	return prefer if prefer >= 0 else 0  # (none free: the preferred one, so the reason shows)


## Whether anything stands on the cell (an object, a ground tile, or small things in its quarters).
func taken(cell: Vector2i) -> bool:
	return object_at.has(cell) or ground_at.has(cell) or _quarters_used(cell, "")


## D300: small things that may stand on a path (data: sits_on has "path"): at most this many on a path cell.
const PATH_SIDE_MAX: int = 2


func _quarter_count(cell: Vector2i, ignore_uid: String) -> int:
	var n: int = 0
	for u: Variant in quarter_at.get(cell, []):
		if not String(u).is_empty() and String(u) != ignore_uid:
			n += 1
	return n


## Whether a path tile may go under the small things on a cell (each may stand on a path; two at most).
func _quarters_fit_path(cell: Vector2i, ignore_uid: String) -> bool:
	if _quarter_count(cell, ignore_uid) > PATH_SIDE_MAX:
		return false
	for u: Variant in quarter_at.get(cell, []):
		if not String(u).is_empty() and String(u) != ignore_uid and not (pieces[u].data as BuildPieceData).sits_on.has("path"):
			return false
	return true


func _quarters_used(cell: Vector2i, ignore_uid: String) -> bool:
	for u: Variant in quarter_at.get(cell, []):
		if not String(u).is_empty() and String(u) != ignore_uid:
			return true
	return false


## The uid at a world point: an object, else the small thing in that quarter (else in any quarter), else the ground.
func uid_at_point(world: Vector3) -> String:
	var c: Vector2i = cell_of(world)
	if object_at.has(c):
		return String(object_at[c])
	var qs: Array = quarter_at.get(c, [])
	if not qs.is_empty():
		var mine: String = String(qs[quarter_of(world)])
		if not mine.is_empty():
			return mine
		for u: Variant in qs:
			if not String(u).is_empty():
				return String(u)
	return String(ground_at.get(c, ""))


## The world position of a piece's middle (its footprint's centre), at ground level; a small piece's quarter's centre.
func piece_center(d: BuildPieceData, at: Vector2i, turn: int, q: int = -1) -> Vector3:
	if q >= 0:
		var qc: Vector2 = quarter_center(at, q)
		return Vector3(qc.x, 0.0, qc.y)
	var s: Vector2i = d.turned_size(turn)
	var c: Vector2 = ORIGIN + (Vector2(at) + Vector2(s) * 0.5) * CELL
	return Vector3(c.x, 0.0, c.y)


func owned_cell(cell: Vector2i) -> bool:
	var c: Vector2 = center(cell)
	for id: String in owned:
		if (PLOTS[id][0] as Rect2).has_point(c):
			return true
	return false


func plot_at(world: Vector3) -> String:
	for id: String in PLOTS:
		if (PLOTS[id][0] as Rect2).has_point(Vector2(world.x, world.z)):
			return id
	return ""


# --- the pieces on the grid ----------------------------------------------------------------------------------------

func add(uid: String, d: BuildPieceData, at: Vector2i, turn: int, bp: bool = false, on: String = "", surface: String = "",
		q: int = -1) -> void:
	q = q if on.is_empty() and d.is_small() and q >= 0 and q < 4 else -1
	pieces[uid] = {"data": d, "at": at, "turn": turn, "bp": bp, "on": on, "surface": surface, "q": q}
	if q >= 0:  # (a quarter of its cell, D297)
		var qs: Array = quarter_at.get(at, ["", "", "", ""])
		qs[q] = uid
		quarter_at[at] = qs
		return
	if not on.is_empty():  # (sitting on a host: its own layer, the host keeps its cells)
		for c: Vector2i in d.footprint(at, turn):
			var list: Array = on_at.get(c, [])
			list.append(uid)
			on_at[c] = list
		return
	var layer: Dictionary = ground_at if d.ground else object_at
	for c: Vector2i in d.footprint(at, turn):
		layer[c] = uid


func remove(uid: String) -> void:
	if not pieces.has(uid):
		return
	var p: Dictionary = pieces[uid]
	var d: BuildPieceData = p.data
	if not String(p.get("on", "")).is_empty():
		for c: Vector2i in d.footprint(p.at, p.turn):
			(on_at.get(c, []) as Array).erase(uid)
		pieces.erase(uid)
		return
	if int(p.get("q", -1)) >= 0:
		var qs: Array = quarter_at.get(p.at, [])
		if int(p.q) < qs.size() and String(qs[int(p.q)]) == uid:
			qs[int(p.q)] = ""
		if qs.all(func(u: Variant) -> bool: return String(u).is_empty()):
			quarter_at.erase(p.at)
		pieces.erase(uid)
		return
	var layer: Dictionary = ground_at if d.ground else object_at
	for c: Vector2i in d.footprint(p.at, p.turn):
		if layer.get(c, "") == uid:
			layer.erase(c)
	pieces.erase(uid)


## Is the cell one people walk on (a path tile, a boardwalk, a pier, a bridge, the gate)? Blueprints don't count.
func walkable(cell: Vector2i) -> bool:
	# (small things in a path cell's quarters stand at its side: people still walk it, D300)
	for layer: Dictionary in [object_at, ground_at]:
		if layer.has(cell):
			var p: Dictionary = pieces[layer[cell]]
			if layer == object_at and not (p.data as BuildPieceData).walkable:
				return false
			if (p.data as BuildPieceData).walkable and not bool(p.bp):
				return true
	return false


## Why a piece can't stand there (&"" if it can): outside_map, outside_land, deep_water, not_on_water, on_slope,
## occupied, blocks_path, no_path, bridge_ends, needs_land_nearby.
func check(d: BuildPieceData, at: Vector2i, turn: int, ignore_uid: String = "", q: int = -1) -> StringName:
	var cells: Array[Vector2i] = d.footprint(at, turn)
	q = q if d.is_small() else -1
	for c: Vector2i in cells:
		if not inside(c):
			return &"outside_map"
		if not d.fixed and not owned_cell(c):
			return &"outside_land"
	if d.bridge:  # (both ends on land or shore, water somewhere under the middle)
		var s: Vector2i = d.turned_size(turn)
		var water_under: bool = false
		for c: Vector2i in cells:
			var along: int = (c - at).y if turn % 2 == 0 else (c - at).x
			var length: int = s.y if turn % 2 == 0 else s.x
			var k: String = kind(c)
			if along == 0 or along == length - 1:
				if k != "land" and k != "shore":
					return &"bridge_ends"
			elif k == "shallow" or k == "deep":
				water_under = true
		if not water_under:
			return &"bridge_ends"
	else:
		for c: Vector2i in cells:
			var k: String = kind(c)
			if not d.cells.has(k):
				if k == "deep":
					return &"deep_water"
				if k == "slope":
					return &"on_slope"
				return &"not_on_water" if d.on_water and d.category == BuildPieceData.Category.BOAT else &"wrong_ground"
	for c: Vector2i in cells:  # (one ground tile and one object a cell, or up to four small things; nothing on a path)
		var mine: Dictionary = ground_at if d.ground else object_at
		if mine.has(c) and mine[c] != ignore_uid:
			return &"occupied"
		if q >= 0:
			var qs: Array = quarter_at.get(c, [])
			if not qs.is_empty() and not String(qs[q]).is_empty() and String(qs[q]) != ignore_uid:
				return &"occupied"
		elif d.ground and d.walkable and not _quarters_fit_path(c, ignore_uid):
			return &"occupied"  # (a path under small things only if they may stand on one, two at most)
		elif not d.ground and _quarters_used(c, ignore_uid):
			return &"occupied"
		if not d.ground and ground_at.has(c) and ground_at[c] != ignore_uid:
			var under: BuildPieceData = pieces[ground_at[c]].data
			if under.walkable and not d.walkable:
				# (D300: a small thing that may stand on a path takes a side of the cell; two at most, so people pass)
				if not (q >= 0 and d.sits_on.has("path") and _quarter_count(c, ignore_uid) < PATH_SIDE_MAX):
					return &"blocks_path"
		if d.ground and d.walkable and object_at.has(c) and object_at[c] != ignore_uid:
			if not (pieces[object_at[c]].data as BuildPieceData).walkable:
				return &"occupied"
	if d.category == BuildPieceData.Category.WATER_EDGE or d.category == BuildPieceData.Category.BOAT:
		if not _touches_land(cells):  # (water-edge pieces and boats are moored to the land or a pier)
			return &"needs_land_nearby"
	if d.needs_path:
		var any: bool = false
		for c: Vector2i in d.front_cells(at, turn):
			if walkable(c):
				any = true
		if not any:
			return &"no_path"
	return &""


## Polish-01 item 39: can the piece sit on what stands there (one host under all its cells, a surface of the host it
## may sit on, a free slot on that surface, nothing else sitting on those cells)? {why, host, surface}; why "" = yes.
func attach_check(d: BuildPieceData, at: Vector2i, turn: int, ignore_uid: String = "") -> Dictionary:
	var cells: Array[Vector2i] = d.footprint(at, turn)
	var host: String = ""
	for c: Vector2i in cells:
		var u: String = String(object_at.get(c, ""))
		if u.is_empty() or u == ignore_uid or (not host.is_empty() and u != host):
			return {"why": &"cant_sit_there"}
		host = u
	var hd: BuildPieceData = pieces[host].data
	var surface: String = ""
	for s: String in SURFACE_ORDER:
		if d.sits_on.has(s) and hd.surfaces.has(s):
			surface = s
			break
	if surface.is_empty():
		return {"why": &"cant_sit_there"}
	var used: int = 0
	for uid: Variant in pieces:
		var q: Dictionary = pieces[uid]
		if String(uid) != ignore_uid and String(q.get("on", "")) == host and String(q.get("surface", "")) == surface:
			used += 1
	if used >= int(hd.surfaces[surface]):
		return {"why": &"host_full"}
	for c: Vector2i in cells:
		for uid: Variant in on_at.get(c, []):
			if String(uid) != ignore_uid:
				return {"why": &"occupied"}
	return {"why": &"", "host": host, "surface": surface}


## Where a piece may go: on its own ground (check), or else sitting on a host (attach_check). {why, host, surface}.
func place_check(d: BuildPieceData, at: Vector2i, turn: int, ignore_uid: String = "", q: int = -1) -> Dictionary:
	var why: StringName = check(d, at, turn, ignore_uid, q)
	# (the ground below a host doesn't matter; a floor tile never sits on anything)
	if not d.ground and why in [&"occupied", &"blocks_path", &"deep_water", &"wrong_ground", &"on_slope", &"not_on_water"] \
			and _all_hosted(d, at, turn, ignore_uid):
		var on: Dictionary = attach_check(d, at, turn, ignore_uid)
		return on if on.why == &"" else {"why": on.why, "host": "", "surface": ""}
	return {"why": why, "host": "", "surface": ""}


func _all_hosted(d: BuildPieceData, at: Vector2i, turn: int, ignore_uid: String) -> bool:
	for c: Vector2i in d.footprint(at, turn):
		var u: String = String(object_at.get(c, ""))
		if u.is_empty() or u == ignore_uid:
			return false
	return true


func _touches_land(cells: Array[Vector2i]) -> bool:
	for c: Vector2i in cells:
		for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k: String = kind(c + n)
			if (k == "land" or k == "shore") or walkable(c + n):
				return true
		if kind(c) == "shore":
			return true
	return false


## A short path for a building placed with no path at its front (the owner, 8 Dec: "why does it need the tiles? just
## place it normally"): the free cells a dirt path can go on, from its front to the town's connected paths, shortest
## first (BFS, at most `limit` cells). Empty when its front already touches the paths or there is no way through.
func route_to_road(d: BuildPieceData, at: Vector2i, turn: int, limit: int = 24, ignore_uid: String = "") -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var net: Dictionary = connected()
	if net.is_empty():
		return out
	var path_piece: BuildPieceData = piece_data(&"dirt_path")
	var own: Dictionary = {}
	for c: Vector2i in d.footprint(at, turn):
		own[c] = true
	var came: Dictionary = {}
	var todo: Array[Vector2i] = []
	for c: Vector2i in d.front_cells(at, turn):
		if net.has(c):
			return out
		if not own.has(c) and check(path_piece, c, 0, ignore_uid) == &"":
			came[c] = c
			todo.append(c)
	var head: int = 0
	while head < todo.size():
		var c: Vector2i = todo[head]
		head += 1
		var steps: int = 1
		var back: Vector2i = c
		while came[back] != back:
			back = came[back]
			steps += 1
		for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m: Vector2i = c + n
			if net.has(m):  # (reached: walk back to the front)
				var cur: Vector2i = c
				out.append(cur)
				while came[cur] != cur:
					cur = came[cur]
					out.append(cur)
				return out
			if steps < limit and not came.has(m) and not own.has(m) and check(path_piece, m, 0, ignore_uid) == &"":
				came[m] = c
				todo.append(m)
	return out


## Every walkable cell reachable from the road (the town's connected paths).
func connected() -> Dictionary:
	var seen: Dictionary = {}
	if not walkable(ROAD_START):
		return seen
	var todo: Array[Vector2i] = [ROAD_START]
	seen[ROAD_START] = true
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m: Vector2i = c + n
			if not seen.has(m) and walkable(m):
				seen[m] = true
				todo.append(m)
	return seen


## Is a placed building reached by a path connected to the road? (Unconnected ones glow red in the overlay.)
func reaches_road(uid: String, net: Dictionary) -> bool:
	var p: Dictionary = pieces.get(uid, {})
	if p.is_empty() or not (p.data as BuildPieceData).needs_path:
		return true
	for c: Vector2i in (p.data as BuildPieceData).front_cells(p.at, p.turn):
		if net.has(c):
			return true
	return false


## The walk network for customers (PlaceLayout.walk_points / walk_links): the connected walkable cells' centres,
## linked to their neighbours.
func walk_network() -> Array:
	var net: Dictionary = connected()
	var index: Dictionary = {}
	var points := PackedVector2Array()
	for c: Vector2i in net:
		index[c] = points.size()
		points.append(center(c))
	var links := PackedInt32Array()
	for c: Vector2i in net:
		for n: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			if index.has(c + n):
				links.append(index[c])
				links.append(index[c + n])
	return [points, links]
