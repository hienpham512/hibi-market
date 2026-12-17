class_name MarketGrid
extends RefCounted
## The market's grid (D75, game-flow.md section 9.5): 2 m cells over the fixed terrain, each with its fixed type
## (land, shore, shallow, deep, slope) from the land's height, two layers of placed pieces (ground tiles; everything
## else), the land plots the player owns, and the rules: where a piece may stand and why not, which cells people walk
## on, which of them connect to the road. A plain object shared by the build mode and MarketRules (rule 6: the rules
## check every placement).

const CELL: float = 2.0
## Polish-02 #1: standing pieces (BuildPieceData.half) sit on 1 m half-cells and take only what their base needs.
const HALF: float = CELL * 0.5
const ORIGIN: Vector2 = Vector2(-64.0, -100.0)  # (cell (0, 0)'s corner: saves keep their cells)
## Polish-03 #25 made the market ×3; polish-04 #25 (the owner: "go back to the original size, then make it 2× bigger by
## extending the area near the lake"): the grid reaches west past cell (0, 0) (MIN, negative) and east, beside the
## lake's valley; the northern ridge is mountains again. World x -104..128, z -100..44 (was -64..76, -100..44).
const MIN: Vector2i = Vector2i(-20, 0)
const SIZE: Vector2i = Vector2i(116, 72)
const PIECES_DIR: String = "res://data/build/"
## The land plots (world rect x, z, w, d; coins; market level): the first is owned from the start (the river mouth).
## D447 (the owner 13 Dec: "the land office's prices ×5").
# D620 (the owner: "land ×3"): every plot's price three times what it was.
const PLOTS: Dictionary = {
	"west_town": [Rect2(-38, -46, 40, 50), 0, 1],
	"east_town": [Rect2(2, -46, 36, 50), 4500, 2],
	"lakeside_north": [Rect2(-38, -62, 76, 16), 6750, 3],
	"far_bank": [Rect2(-44, 10, 88, 12), 7500, 4],
	"east_hill": [Rect2(40, -42, 30, 30), 10500, 5],
	"temple_hill": [Rect2(-24, -100, 60, 36), 13500, 6],
	"port": [Rect2(40, 10, 38, 32), 18000, 8],
	# polish-04 #25: five more plots in the lake's valley, west and east of the old town (the market about 2×), on land
	# made flat for them (data/terrain/market_world.tres flats), each to buy like the others (polish-04 #28: no renting)
	"west_fields": [Rect2(-104, -92, 62, 46), 21000, 7],
	"west_wood": [Rect2(-104, -46, 62, 52), 24000, 9],
	"southwest_shore": [Rect2(-104, 6, 60, 34), 27000, 10],
	"east_terraces": [Rect2(76, -88, 52, 46), 36000, 11],
	"east_meadows": [Rect2(76, -42, 52, 44), 42000, 12],
}
## Polish-04 #25: plots that are gone (the north ridge is mountains again): a save that bought one has it refunded.
const GONE_PLOTS: Dictionary = {"north_ridge": 2200, "northeast_terraces": 2600}
## Where the old road enters from the farm (its first cell connects every path to the world).
const ROAD_START: Vector2i = Vector2i(0, 36)

var terrain: WorldTerrain
var kinds: PackedByteArray = PackedByteArray()  # per cell: 0 land, 1 shore, 2 shallow, 3 deep, 4 slope
var owned: Array = []                         # plot ids
var pieces: Dictionary = {}                   # uid -> {data: BuildPieceData, at: Vector2i, turn: int, bp: bool}
var ground_at: Dictionary = {}                # cell -> uid (ground tiles)
var object_at: Dictionary = {}                # cell -> uid (everything else)
var on_at: Dictionary = {}                    # cell -> [uids] pieces sitting on a host there (polish-01 item 39)
## Standing pieces on half-cells (polish-02 #1; small decorations took a quarter of a cell before, D297): half-cell ->
## uid, and cell -> the uids with a part in it. A piece's `q` (0 north-west, 1 north-east, 2 south-west, 3 south-east)
## is the half-cell of its `at` cell it starts in; -1 (old saves, the town's seeds) keeps it centred in its old cells.
var half_at: Dictionary = {}
var half_cells: Dictionary = {}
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
			kinds[y * SIZE.x + x] = _kind_of(Vector2i(x, y) + MIN)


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
	return cell.x >= MIN.x and cell.y >= MIN.y and cell.x < MIN.x + SIZE.x and cell.y < MIN.y + SIZE.y


## Every cell of the grid, from MIN (polish-03 #25: loops over the grid use this, never 0..SIZE).
static func all_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			out.append(Vector2i(x, y) + MIN)
	return out


func kind(cell: Vector2i) -> String:
	return KIND_NAMES[kinds[(cell.y - MIN.y) * SIZE.x + (cell.x - MIN.x)]] if inside(cell) else "deep"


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


## A small piece's quarter in the cell: `prefer` if it is free there, else the first free one (-1: not a half piece).
## A bigger half piece keeps the `prefer` its placer worked out (where the mouse put it).
func free_quarter(d: BuildPieceData, at: Vector2i, turn: int, ignore_uid: String = "", prefer: int = -1) -> int:
	if not d.half():
		return -1
	if not d.is_small():
		return clampi(prefer, -1, 3)
	var order: Array = [prefer] if prefer >= 0 else []
	for q: int in 4:
		if q != prefer:
			order.append(q)
	for q: int in order:
		if check(d, at, turn, ignore_uid, q) in [&"", &"no_path"]:
			return q
	return prefer if prefer >= 0 else 0  # (none free: the preferred one, so the reason shows)


## Whether anything stands on the cell (an object, a ground tile, or a part of a standing piece).
func taken(cell: Vector2i) -> bool:
	return object_at.has(cell) or ground_at.has(cell) or _quarters_used(cell, "")


# --- polish-02 #1: the half-cells ----------------------------------------------------------------------------------

func hcell_of(world: Vector3) -> Vector2i:
	return Vector2i(floori((world.x - ORIGIN.x) / HALF), floori((world.z - ORIGIN.y) / HALF))


static func cell_of_half(hc: Vector2i) -> Vector2i:
	return Vector2i(floori(hc.x / 2.0), floori(hc.y / 2.0))


## The `at` cell and `q` of a first half-cell (what the saves keep).
static func at_q(hc: Vector2i) -> Array:
	var at: Vector2i = cell_of_half(hc)
	return [at, (hc.x - at.x * 2) + 2 * (hc.y - at.y * 2)]


## A half piece's first half-cell. q 0–3: that half-cell of `at`; -1: centred in its old whole cells. A piece with a
## front (a stall, a home) is set so its front edge meets a whole cell, where a 2 m path can be.
func anchor(d: BuildPieceData, at: Vector2i, turn: int, q: int) -> Vector2i:
	var hs: Vector2i = d.hsize(turn)
	var hc: Vector2i = at * 2 + Vector2i(q % 2, q / 2) if q >= 0 else at * 2 + (d.turned_size(turn) * 2 - hs) / 2
	if d.needs_path:
		match turn % 4:
			0:
				hc.y += posmod(hc.y + hs.y, 2)
			1:
				hc.x -= posmod(hc.x, 2)
			2:
				hc.y -= posmod(hc.y, 2)
			3:
				hc.x += posmod(hc.x + hs.x, 2)
	return hc


## The whole cells a piece touches.
func cells_of(d: BuildPieceData, at: Vector2i, turn: int, q: int = -1) -> Array[Vector2i]:
	if not d.half():
		return d.footprint(at, turn)
	var out: Array[Vector2i] = []
	for hc: Vector2i in d.hfoot(anchor(d, at, turn, q), turn):
		var c: Vector2i = cell_of_half(hc)
		if not out.has(c):
			out.append(c)
	return out


## The whole cells just in front of a piece (where its path must be).
func front_of(d: BuildPieceData, at: Vector2i, turn: int, q: int = -1) -> Array[Vector2i]:
	if not d.half():
		return d.front_cells(at, turn)
	var own: Array[Vector2i] = cells_of(d, at, turn, q)
	var out: Array[Vector2i] = []
	for hc: Vector2i in d.hfront(anchor(d, at, turn, q), turn):
		var c: Vector2i = cell_of_half(hc)
		if not out.has(c) and not own.has(c):
			out.append(c)
	return out


## A placed piece's half-cells (empty for whole-cell pieces).
func halves_of(uid: String) -> Array[Vector2i]:
	var p: Dictionary = pieces.get(uid, {})
	if p.is_empty() or not p.has("hc"):
		return []
	return (p.data as BuildPieceData).hfoot(p.hc, p.turn)


## D300: small things that may stand on a path (data: sits_on has "path"): at most this many on a path cell.
const PATH_SIDE_MAX: int = 2


func _quarter_count(cell: Vector2i, ignore_uid: String) -> int:
	var n: int = 0
	for u: Variant in half_cells.get(cell, []):
		if String(u) != ignore_uid:
			n += 1
	return n


## Whether a path tile may go under the small things on a cell (each may stand on a path; two at most).
func _quarters_fit_path(cell: Vector2i, ignore_uid: String) -> bool:
	if _quarter_count(cell, ignore_uid) > PATH_SIDE_MAX:
		return false
	for u: Variant in half_cells.get(cell, []):
		if String(u) != ignore_uid and not ((pieces[u].data as BuildPieceData).is_small() and (pieces[u].data as BuildPieceData).sits_on.has("path")):
			return false
	return true


func _quarters_used(cell: Vector2i, ignore_uid: String) -> bool:
	for u: Variant in half_cells.get(cell, []):
		if String(u) != ignore_uid:
			return true
	return false


## The uid at a world point: an object, else the small thing in that quarter (else in any quarter), else the ground.
func uid_at_point(world: Vector3) -> String:
	var c: Vector2i = cell_of(world)
	if object_at.has(c):
		return String(object_at[c])
	var mine: String = String(half_at.get(hcell_of(world), ""))
	if not mine.is_empty():
		return mine
	for u: Variant in half_cells.get(c, []):
		return String(u)
	return String(ground_at.get(c, ""))


## The world position of a piece's middle (its footprint's centre), at ground level; a small piece's quarter's centre.
func piece_center(d: BuildPieceData, at: Vector2i, turn: int, q: int = -1) -> Vector3:
	if d.is_small() and q < 0:  # (an old save's small piece, or one sitting on a host: its cell's middle)
		var cc: Vector2 = center(at)
		return Vector3(cc.x, 0.0, cc.y)
	if d.half():  # (polish-02 #1: its half-cells' middle)
		var hm: Vector2 = ORIGIN + (Vector2(anchor(d, at, turn, q)) + Vector2(d.hsize(turn)) * 0.5) * HALF
		return Vector3(hm.x, 0.0, hm.y)
	var s: Vector2i = d.turned_size(turn)
	var c: Vector2 = ORIGIN + (Vector2(at) + Vector2(s) * 0.5) * CELL
	return Vector3(c.x, 0.0, c.y)


## The cell under a piece's middle (D582: free placement asks only that its middle is on owned land).
func _middle_cell(d: BuildPieceData, at: Vector2i, turn: int) -> Vector2i:
	var s: Vector2i = d.turned_size(turn)
	return at + Vector2i(s.x / 2, s.y / 2)


## D891 (the owner: "the land in a bought square is the player's, but it should go to the land's edge, not just inside
## the square"): a cell in no plot (the strips between them, the shore, the margins) goes with the nearest plot within
## EDGE_REACH metres: owned when that plot is.
const EDGE_REACH: float = 8.0


func owned_cell(cell: Vector2i) -> bool:
	var c: Vector2 = center(cell)
	for id: String in owned:
		if (PLOTS[id][0] as Rect2).has_point(c):
			return true
	# (D893b, the owner's screenshot "still bug": the shore between the owned town and the far bank (not bought) went
	# with the far bank, the nearer: a cell in no plot is the player's when any plot they own is within EDGE_REACH)
	for pid: String in PLOTS:
		if (PLOTS[pid][0] as Rect2).has_point(c):
			return false
	for id2: String in owned:
		if not PLOTS.has(id2):
			continue
		var r: Rect2 = PLOTS[id2][0]
		var dx: float = maxf(maxf(r.position.x - c.x, 0.0), c.x - r.end.x)
		var dz: float = maxf(maxf(r.position.y - c.y, 0.0), c.y - r.end.y)
		if Vector2(dx, dz).length() <= EDGE_REACH:
			return true
	return false


## The plot a point outside every plot goes with (the nearest within EDGE_REACH), "" none (or the point is in a plot).
static func _nearest_plot(c: Vector2) -> String:
	var best: String = ""
	var best_d: float = EDGE_REACH
	for id: String in PLOTS:
		var r: Rect2 = PLOTS[id][0]
		if r.has_point(c):
			return ""
		var dx: float = maxf(maxf(r.position.x - c.x, 0.0), c.x - r.end.x)
		var dz: float = maxf(maxf(r.position.y - c.y, 0.0), c.y - r.end.y)
		var d: float = Vector2(dx, dz).length()
		if d <= best_d:
			best_d = d
			best = id
	return best


func plot_at(world: Vector3) -> String:
	for id: String in PLOTS:
		if (PLOTS[id][0] as Rect2).has_point(Vector2(world.x, world.z)):
			return id
	return _nearest_plot(Vector2(world.x, world.z))  # (D891: an edge goes with its nearest plot)


# --- the pieces on the grid ----------------------------------------------------------------------------------------

func add(uid: String, d: BuildPieceData, at: Vector2i, turn: int, bp: bool = false, on: String = "", surface: String = "",
		q: int = -1) -> void:
	q = q if on.is_empty() and d.half() and q >= 0 and q < 4 else -1
	pieces[uid] = {"data": d, "at": at, "turn": turn, "bp": bp, "on": on, "surface": surface, "q": q}
	if on.is_empty() and d.half():  # (polish-02 #1: its half-cells)
		var hc: Vector2i = anchor(d, at, turn, q)
		pieces[uid]["hc"] = hc
		for h: Vector2i in d.hfoot(hc, turn):
			half_at[h] = uid
			var c: Vector2i = cell_of_half(h)
			var list: Array = half_cells.get(c, [])
			if not list.has(uid):
				list.append(uid)
			half_cells[c] = list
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
	if p.has("hc"):
		for h: Vector2i in d.hfoot(p.hc, p.turn):
			if String(half_at.get(h, "")) == uid:
				half_at.erase(h)
			var c: Vector2i = cell_of_half(h)
			var list: Array = half_cells.get(c, [])
			list.erase(uid)
			if list.is_empty():
				half_cells.erase(c)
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


## Polish-03 #3: set while the town's own pieces are laid (its bridges reach the far banks, which are in no plot).
var town_seeding: bool = false

## Polish-03 #3 (the owner: "the bridge on the river must cross the river fully, bank to bank: both ends on land, no
## gap, no part floating in water"): a bridge stands only where it really crosses running water. Both end rows are on
## the banks (land, shore or the bank's steep side), every row between is over the water or the banks' sides (never flat
## dry land), and the
## water runs on to both sides of it (it crosses a river, not the corner of a pond). "" or &"bridge_ends".
func crossing(d: BuildPieceData, at: Vector2i, turn: int) -> StringName:
	var s: Vector2i = d.turned_size(turn)
	var along_z: bool = turn % 2 == 0
	var length: int = s.y if along_z else s.x
	var width: int = s.x if along_z else s.y
	var wet_rows: int = 0
	for a: int in length:
		var wet: int = 0
		for w: int in width:
			var c: Vector2i = at + (Vector2i(w, a) if along_z else Vector2i(a, w))
			var k: String = kind(c)
			if a == 0 or a == length - 1:
				pass  # (D507: its ends on a bank, or in the water: a bridge on a lake, to look at)
			elif k == "land":  # (under the deck only water and the banks' sides: never across dry ground)
				return &"bridge_ends"
			elif k == "shallow" or k == "deep":
				wet += 1
		if a == 0 or a == length - 1 or wet < width:
			continue
		wet_rows += 1
	# D507 (the owner: "can't place the bridge across the river, or on the lake to decorate: its footprint is on
	# water"): over water, whatever the water's width or shape (a river crossed, a lake's middle, a pond's corner);
	# never across dry land only
	return &"" if wet_rows > 0 else &"bridge_ends"


## Why a piece can't stand there (&"" if it can): outside_map, outside_land, deep_water, not_on_water, on_slope,
## occupied, blocks_path, no_path, bridge_ends, needs_land_nearby.
## D570 (the owner: "the footprint isn't important any more: the player puts things anywhere, even on water; they decide
## the look"): anything (but the town's fixed pieces) may stand anywhere on the map: over others, off owned land, on any
## ground or water. A shop still asks for a path (no_path): the rules then lay one to the road when there is a way.
static var free_placement: bool = true
## D619, D640: the parts of the water the player has bought (MarketRules.water_plots): only on these may anything stand.
var waters: Array = []


func check(d: BuildPieceData, at: Vector2i, turn: int, ignore_uid: String = "", q: int = -1) -> StringName:
	if free_placement and not d.fixed and not d.ground and not town_seeding:  # (paths and tiles paint as before)
		for c: Vector2i in d.footprint(at, turn):
			if not inside(c):
				return &"outside_map"
		# D582 (the owner: "anywhere they want, on condition they have bought that land"): its middle on an owned plot;
		# a bridge, a boat and a floating decoration over water need none (the water is no one's land; D509)
		# D619 (the owner: "the water must be bought like the land, then things may go on it"): on the water, that water
		# bought (any piece; no land needed there); on the land, the land owned
		var mid: Vector2i = _middle_cell(d, at, turn)
		if kind(mid) in ["shallow", "deep"]:
			var c: Vector2 = center(mid)
			var part: String = MarketRules.water_plot_at(terrain, c.x, c.y)  # (D640: that part of the water bought)
			if not part.is_empty() and not waters.has(part):
				return &"water_closed"
		elif not owned_cell(mid):
			return &"outside_land"
		if d.needs_path:
			for c: Vector2i in d.front_cells(at, turn):
				if walkable(c):
					return &""
			return &"no_path"
		return &""
	if d.half():
		return _check_half(d, at, turn, ignore_uid, q)
	var cells: Array[Vector2i] = d.footprint(at, turn)
	q = -1
	var s_len: int = d.turned_size(turn).y if turn % 2 == 0 else d.turned_size(turn).x
	for c: Vector2i in cells:
		if not inside(c):
			return &"outside_map"
		var along: int = (c - at).y if turn % 2 == 0 else (c - at).x
		# (polish-03 #3: the canal is no one's land; D507: nor a lake a bridge stands on)
		var over_water: bool = (d.bridge and along > 0 and along < s_len - 1) \
			or ((d.bridge or (d.on_water and d.category == BuildPieceData.Category.DECORATION)) and kind(c) in ["shallow", "deep"])
		# (D509: a floating decoration, like a bridge, needs no owned land on the water)
		if not d.fixed and not owned_cell(c) and not over_water and not town_seeding:
			return &"outside_land"
	if d.bridge:
		var why_not: StringName = crossing(d, at, turn)
		if why_not != &"":
			return why_not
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
		if d.ground and d.walkable and not _quarters_fit_path(c, ignore_uid):
			return &"occupied"  # (a path under small things only if they may stand on one, two at most)
		elif not d.ground and _quarters_used(c, ignore_uid):
			return &"occupied"
		if not d.ground and ground_at.has(c) and ground_at[c] != ignore_uid:
			var under: BuildPieceData = pieces[ground_at[c]].data
			if under.walkable and not d.walkable:
				# (D300: a small thing that may stand on a path takes a side of the cell; two at most, so people pass)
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


## Polish-02 #1: a standing piece on half-cells: its cells on the map, on owned land, on ground it may stand on; its
## half-cells free; no whole-cell piece on its cells; not on a path (a small thing that may stand on one takes a side:
## two at most, D300); its front on a path.
func _check_half(d: BuildPieceData, at: Vector2i, turn: int, ignore_uid: String, q: int) -> StringName:
	var hc: Vector2i = anchor(d, at, turn, q)
	var cells: Array[Vector2i] = cells_of(d, at, turn, q)
	for c: Vector2i in cells:
		if not inside(c):
			return &"outside_map"
		if not owned_cell(c):
			return &"outside_land"
	for c: Vector2i in cells:
		var k: String = kind(c)
		if not d.cells.has(k):
			if k == "deep":
				return &"deep_water"
			if k == "slope":
				return &"on_slope"
			return &"wrong_ground"
	for h: Vector2i in d.hfoot(hc, turn):
		var u: String = String(half_at.get(h, ""))
		if not u.is_empty() and u != ignore_uid:
			return &"occupied"
	for c: Vector2i in cells:
		if object_at.has(c) and object_at[c] != ignore_uid:
			return &"occupied"
		if ground_at.has(c) and ground_at[c] != ignore_uid and (pieces[ground_at[c]].data as BuildPieceData).walkable:
			if not (d.is_small() and d.sits_on.has("path") and _quarter_count(c, ignore_uid) < PATH_SIDE_MAX):
				return &"blocks_path"
	if d.needs_path:
		var any: bool = false
		for c: Vector2i in front_of(d, at, turn, q):
			if walkable(c):
				any = true
		if not any:
			return &"no_path"
	return &""


## The host under a rider (polish-02 #1: a stall on half-cells hosts by its half-cells): "" if none or several.
func _host_under(d: BuildPieceData, at: Vector2i, turn: int, ignore_uid: String, q: int = -1) -> String:
	var host: String = ""
	if d.half():
		for h: Vector2i in d.hfoot(anchor(d, at, turn, q), turn):
			var u: String = String(half_at.get(h, object_at.get(cell_of_half(h), "")))
			if u.is_empty() or u == ignore_uid or (not host.is_empty() and u != host) or (pieces[u].data as BuildPieceData).surfaces.is_empty():
				return ""
			host = u
		return host
	for c: Vector2i in d.footprint(at, turn):
		var u: String = String(object_at.get(c, ""))
		if u.is_empty():
			for v: Variant in half_cells.get(c, []):
				if not (pieces[v].data as BuildPieceData).surfaces.is_empty():
					u = String(v)
		if u.is_empty() or u == ignore_uid or (not host.is_empty() and u != host) or (pieces[u].data as BuildPieceData).surfaces.is_empty():
			return ""
		host = u
	return host


## Polish-01 item 39: can the piece sit on what stands there (one host under all its cells, a surface of the host it
## may sit on, a free slot on that surface, nothing else sitting on those cells)? {why, host, surface}; why "" = yes.
func attach_check(d: BuildPieceData, at: Vector2i, turn: int, ignore_uid: String = "", q: int = -1) -> Dictionary:
	var cells: Array[Vector2i] = d.footprint(at, turn)
	var host: String = _host_under(d, at, turn, ignore_uid, q)
	if host.is_empty():
		return {"why": &"cant_sit_there"}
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
		var other: Dictionary = pieces[uid]
		if String(uid) != ignore_uid and String(other.get("on", "")) == host and String(other.get("surface", "")) == surface:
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
			and _all_hosted(d, at, turn, ignore_uid, q):
		var on: Dictionary = attach_check(d, at, turn, ignore_uid, q)
		return on if on.why == &"" else {"why": on.why, "host": "", "surface": ""}
	return {"why": why, "host": "", "surface": ""}


func _all_hosted(d: BuildPieceData, at: Vector2i, turn: int, ignore_uid: String, q: int = -1) -> bool:
	return not _host_under(d, at, turn, ignore_uid, q).is_empty()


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
func route_to_road(d: BuildPieceData, at: Vector2i, turn: int, limit: int = 24, ignore_uid: String = "", q: int = -1) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var net: Dictionary = connected()
	if net.is_empty():
		return out
	var path_piece: BuildPieceData = piece_data(&"dirt_path")
	var own: Dictionary = {}
	for c: Vector2i in cells_of(d, at, turn, q):
		own[c] = true
	var came: Dictionary = {}
	var depth: Dictionary = {}  # (D1006: each cell's distance kept, not walked back each time: the search reaches 64)
	var todo: Array[Vector2i] = []
	for c: Vector2i in front_of(d, at, turn, q):
		if net.has(c):
			return out
		if not own.has(c) and check(path_piece, c, 0, ignore_uid) == &"":
			came[c] = c
			depth[c] = 1
			todo.append(c)
	var head: int = 0
	while head < todo.size():
		var c: Vector2i = todo[head]
		head += 1
		var steps: int = int(depth[c])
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
				depth[m] = steps + 1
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
	for c: Vector2i in front_of(p.data, p.at, p.turn, int(p.get("q", -1))):
		if net.has(c):
			return true
	return false


## Polish-02 #3 (the owner: "the player can repaint/replace ground tiles"): the ground tile a new ground tile would
## replace there (another kind, not the old town's, not a blueprint), "" if none, or if something else stops it.
func ground_to_replace(d: BuildPieceData, at: Vector2i, turn: int, ignore_uid: String = "") -> String:
	if not d.ground or d.size != Vector2i.ONE or not ground_at.has(at):
		return ""
	var old: String = String(ground_at[at])
	var p: Dictionary = pieces.get(old, {})
	if p.is_empty() or old == ignore_uid or (p.data as BuildPieceData).id == d.id or (p.data as BuildPieceData).fixed \
			or (p.data as BuildPieceData).size != Vector2i.ONE:
		return ""
	return old if check(d, at, turn, old) == &"" else ""


## Empties every layer (the pieces are added again from the save).
func clear_pieces() -> void:
	pieces.clear()
	ground_at.clear()
	object_at.clear()
	on_at.clear()
	half_at.clear()
	half_cells.clear()


## D1078 (the owner: "tiles and bridges, once placed, people walk on them too; people can walk anywhere but water"):
## where people may step: a walkable piece there (a path, a bridge, a pier, the gate), else dry ground nothing solid
## stands on (a building, a stall, a fence: small things at a cell's side don't count); never water.
func walk_free(cell: Vector2i) -> bool:
	if not inside(cell):
		return false
	if object_at.has(cell):
		return (pieces[object_at[cell]].data as BuildPieceData).walkable
	if ground_at.has(cell) and (pieces[ground_at[cell]].data as BuildPieceData).walkable:
		return true
	for u: Variant in half_cells.get(cell, []):
		if not (pieces[u].data as BuildPieceData).is_small():
			return false
	# (D1079, the owner: "people walk anywhere, but on the bought land": open ground only on the player's own land;
	# paths, bridges and the old road (above) wherever they are)
	return not (kind(cell) in ["shallow", "deep"]) and owned_cell(cell)


## The walk network for customers (PlaceLayout.walk_points / walk_links, and walk_weights): every cell people may step
## on reached from the road (D1078: the dry ground too, not only the paths), linked to its neighbours (diagonals where
## both sides are free); a street costs 1 to cross, grass 1.8, a slope 2.5, so people keep to the streets when they can.
func walk_network() -> Array:
	var net: Dictionary = {}
	if walk_free(ROAD_START):
		var todo: Array[Vector2i] = [ROAD_START]
		net[ROAD_START] = true
		while not todo.is_empty():
			var c0: Vector2i = todo.pop_back()
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var m: Vector2i = c0 + d
				if not net.has(m) and walk_free(m):
					net[m] = true
					todo.append(m)
	var index: Dictionary = {}
	var points := PackedVector2Array()
	var weights := PackedFloat32Array()
	for c: Vector2i in net:
		index[c] = points.size()
		points.append(center(c))
		# (D1079, the owner: "the tiles first": a street far the easier way; grass only to shorten a long way round)
		weights.append(1.0 if walkable(c) else (4.0 if kind(c) == "slope" else 3.0))
	var links := PackedInt32Array()
	for c: Vector2i in net:
		for n: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			if index.has(c + n):
				links.append(index[c])
				links.append(index[c + n])
		for n2: Vector2i in [Vector2i(1, 1), Vector2i(1, -1)]:  # (a diagonal step, round no corner)
			if index.has(c + n2) and index.has(c + Vector2i(n2.x, 0)) and index.has(c + Vector2i(0, n2.y)):
				links.append(index[c])
				links.append(index[c + n2])
	return [points, links, weights]
