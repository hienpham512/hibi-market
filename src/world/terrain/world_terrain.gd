class_name WorldTerrain
extends Resource
## A place's land and water bed (the owner, 7 Dec: "make the market bigger, around the lake with the river and a port
## to the sea, forest and mountains behind; the farm with a lake, the sea, mountains, a waterfall"): a height field
## made from a few shapes (data, data/terrain/*.tres), turned into one mesh. Heights are metres; street level is 0;
## the water surface is LookDev.WATER_LEVEL (-0.75) everywhere (one water plane; the land rises out of it).
##   flats      the playable areas, kept at 0 (the market street and stores, the farm's fields), blended in softly
##   hills      gentle rolling land elsewhere
##   mountains  (x, z, radius, height) bumps with ridged noise
##   lakes      (x, z, radius x, radius z) basins down to lake_depth, with a sandy shelf at the edge
##   rivers     polylines (x, z points) cut to river_depth, river_widths each
##   sea        beyond a coast line (normal x, normal z, offset, beach width): the land slopes down into the sea
##   cliffs     (x, z, half width, height) steep steps up behind a waterfall

const SHORE: float = -1.0       # just under the water: the land at a lake's edge
@export var size: Vector2 = Vector2(400, 320)
@export var centre: Vector2 = Vector2(40, 30)
@export var step: float = 2.0
@export var flats: Array[Rect2] = []
@export var flat_margin: float = 8.0
@export var hills: float = 2.0
@export var mountains: Array[Vector4] = []
@export var lakes: Array[Vector4] = []
@export var lake_depth: float = -4.0
@export var rivers: Array[PackedVector2Array] = []
@export var river_widths: PackedFloat32Array = PackedFloat32Array()
@export var river_depth: float = -2.2
## Polish-02 #37 (the owner: "natural winding shape, uneven width, irregular banks"): how far a river's banks wander in
## and out (a share of its width) and how much its width grows and narrows along it.
@export var river_bank_noise: float = 0.0
@export var river_width_noise: float = 0.0
## Polish-03 #3 (the owner: "the bridge must cross the river fully, bank to bank"): where a river narrows to a crossing
## (x, z, its carve half width there, the reach in metres): inside the reach the width eases to that and the banks are
## even, so a bridge stands with both ends on dry land.
@export var narrows: Array[Vector4] = []
@export var sea: Vector4 = Vector4.ZERO
@export var sea_depth: float = -9.0
## D832 (the Lighthouse Island, docs/island.md): an island in the sea: (x, z, radius x, radius z); beyond its wavy
## shore the land slopes over island_beach metres into the sea (sea_depth) all round. Zero: none.
@export var island: Vector4 = Vector4.ZERO
@export var island_beach: float = 10.0
@export var cliffs: Array[Vector4] = []
@export var seed: int = 7

var _noise: FastNoiseLite
var _river_boxes: Array[Rect2] = []
## D218: banks built up at bridge ends (PlaceBase.bank_bridge): key -> [from (Vector2), to (Vector2), half width,
## height]. The land rises to the height along the strip and eases back into the ground over BANK_EASE metres.
var banks: Dictionary = {}
const BANK_EASE: float = 3.2


func _noise_at(x: float, z: float) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = seed
		_noise.frequency = 0.012
		_noise.fractal_octaves = 4
	return _noise.get_noise_2d(x, z)


## How flat the land must be here: 1 inside a playable area, falling to 0 over flat_margin.
func flatness(x: float, z: float) -> float:
	var best: float = 0.0
	for r: Rect2 in flats:
		var dx: float = maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
		var dz: float = maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
		best = maxf(best, 1.0 - smoothstep(0.0, flat_margin, sqrt(dx * dx + dz * dz)))
	return best


## The land's height at (x, z).
## The land as made, without the banks built up at bridge ends (D218).
func height_without_banks(x: float, z: float) -> float:
	var kept: Dictionary = banks
	banks = {}
	var h: float = height(x, z)
	banks = kept
	return h


func height(x: float, z: float) -> float:
	var h: float = (_noise_at(x, z) * 0.5 + 0.5) * hills
	for m: Vector4 in mountains:
		var d: float = Vector2(x - m.x, z - m.y).length() / m.z
		if d < 1.0:
			var bump: float = pow(1.0 - d * d, 2.0)
			var ridge: float = 1.0 - absf(_noise_at(x * 2.3 + m.x, z * 2.3 + m.y))
			h += m.w * bump * (0.75 + 0.35 * ridge)
	for c: Vector4 in cliffs:  # a step up behind (toward -z) the cliff line, steepest at its middle
		var across: float = absf(x - c.x) / c.z
		if across < 1.6:
			var up: float = smoothstep(c.y + 1.0, c.y - 2.5, z)
			h = maxf(h, c.w * up * (1.0 - smoothstep(1.0, 1.6, across)))
	var flat: float = flatness(x, z)
	h = lerpf(h, 0.0, flat)
	# water: the lake basins, the rivers and the sea carve the land down (never the playable flats' middle)
	var carve: float = INF
	for l: Vector4 in lakes:
		var d: float = Vector2((x - l.x) / l.z, (z - l.y) / l.w).length() + _noise_at(x * 1.7 + 300.0, z * 1.7) * 0.14
		if d < 1.25:
			var shelf: float = smoothstep(1.25, 1.0, d)  # 0 at the outer edge, 1 at the shoreline
			var deep: float = smoothstep(1.0, 0.55, d)
			carve = minf(carve, lerpf(lerpf(0.2, SHORE, shelf), lake_depth, deep))
	var free: float = 1.0  # (1 away from any crossing, 0 at one)
	var narrow_w: float = 0.0
	for n: Vector4 in narrows:
		var f: float = smoothstep(n.w * 0.45, n.w, Vector2(x - n.x, z - n.y).length())
		if f < free:
			free = f
			narrow_w = n.z
	if _river_boxes.size() != rivers.size():
		_river_boxes.clear()
		for i: int in rivers.size():  # (polish-03 #25: a river's box, grown by its widest reach, to skip it far away)
			var box := Rect2(rivers[i][0], Vector2.ZERO)
			for q: Vector2 in rivers[i]:
				box = box.expand(q)
			var wmax: float = (river_widths[i] if i < river_widths.size() else 6.0) * (1.0 + river_width_noise) * (1.0 + river_bank_noise) * 1.7
			_river_boxes.append(box.grow(wmax + 1.0))
	for i: int in rivers.size():
		if not _river_boxes[i].has_point(Vector2(x, z)):
			continue
		var w: float = river_widths[i] if i < river_widths.size() else 6.0
		if river_width_noise > 0.0:
			w *= 1.0 + river_width_noise * _noise_at(x * 0.045 + 50.0, z * 0.045 - 80.0) * free
		if free < 1.0:
			w = lerpf(minf(narrow_w, w), w, free)
		var d: float = _distance_to_line(Vector2(x, z), rivers[i])
		if river_bank_noise > 0.0 and d < w * 1.6:
			d += river_bank_noise * w * _noise_at(x * 0.17 + 120.0, z * 0.17 + 40.0) * free
		if d < w:
			carve = minf(carve, lerpf(river_depth, 0.1, smoothstep(w * 0.45, w, d)))
	if sea.z != 0.0 or sea.x != 0.0 or sea.y != 0.0:
		var s: float = Vector2(sea.x, sea.y).normalized().dot(Vector2(x, z)) - sea.z
		if s > -sea.w:
			carve = minf(carve, lerpf(0.35, sea_depth, smoothstep(-sea.w, sea.w * 1.5, s)) if s < sea.w * 1.5 else sea_depth)
	if island.z > 0.0:  # (D832: the sea all round the island)
		var a: float = atan2(z - island.y, x - island.x)
		var wav: float = 1.0 + 0.10 * sin(a * 3.0 + 0.7) + 0.06 * sin(a * 7.0 + 2.1) + _noise_at(x * 0.6 + 500.0, z * 0.6) * 0.08
		var d2: float = Vector2((x - island.x) / island.z, (z - island.y) / island.w).length() / wav
		var r: float = minf(island.z, island.w)
		var past: float = (d2 - 1.0) * r  # (metres beyond the shore)
		if past > -island_beach * 0.4:
			carve = minf(carve, lerpf(0.3, sea_depth, smoothstep(-island_beach * 0.4, island_beach, past)) if past < island_beach else sea_depth)
	if carve < INF:
		var keep: float = flat * 0.0
		h = lerpf(minf(h, carve), h, keep)
	for key: Variant in banks:
		var bk: Array = banks[key]
		var along: Vector2 = Vector2(bk[1]) - Vector2(bk[0])
		if (Vector2(x, z) - Vector2(bk[0])).dot(along) < 0.0:
			continue  # (the owner, 11 Dec: "the water keeps flowing under the bridge": no bank behind the deck's end)
		var d: float = _distance_to_line(Vector2(x, z), PackedVector2Array([bk[0], bk[1]]))
		var hw: float = float(bk[2])
		if d < hw + BANK_EASE and h < float(bk[3]):
			h = lerpf(h, float(bk[3]), 1.0 - smoothstep(hw, hw + BANK_EASE, d))
	return h


## D619 (the owner: "water has to be bought like land, then things may go on it"): which water a point is in: "sea",
## "lake" or "river" (the nearest of its shapes), "" on land far from any.
func water_body(x: float, z: float) -> String:
	if in_sea(x, z):
		return "sea"
	var best: String = ""
	var best_d: float = 1.6  # (in units of the shape's size: inside it is below 1)
	for l: Vector4 in lakes:
		var d: float = Vector2((x - l.x) / l.z, (z - l.y) / l.w).length()
		if d < best_d:
			best_d = d
			best = "lake"
	for i: int in rivers.size():
		var w: float = river_widths[i] if i < river_widths.size() else 6.0
		var d: float = _distance_to_line(Vector2(x, z), rivers[i]) / maxf(w, 0.1)
		if d < best_d:
			best_d = d
			best = "river"
	return best


## Polish-02 #35: is this the sea (salt water: its fish and weed), not a lake, river or pond?
func in_sea(x: float, z: float) -> bool:
	if island.z > 0.0:  # (D832: round an island, all the water is the sea)
		return height(x, z) < LookDev.WATER_LEVEL
	if sea.z == 0.0 and sea.x == 0.0 and sea.y == 0.0:
		return false
	return Vector2(sea.x, sea.y).normalized().dot(Vector2(x, z)) - sea.z > -sea.w * 0.6


## The sea's beach: dry land just above the sea's edge (where the wakame racks stand).
func on_sea_beach(x: float, z: float) -> bool:
	if sea.z == 0.0 and sea.x == 0.0 and sea.y == 0.0:
		return false
	var s: float = Vector2(sea.x, sea.y).normalized().dot(Vector2(x, z)) - sea.z
	return s > -sea.w - 10.0 and s < -sea.w * 0.6


static func _distance_to_line(p: Vector2, line: PackedVector2Array) -> float:
	var best: float = INF
	for i: int in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var t: float = clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0.0, 1.0)
		best = minf(best, p.distance_to(a + (b - a) * t))
	return best


## The land as one mesh (a grid of `step` metres, smooth normals).
func build_mesh() -> ArrayMesh:
	var nx: int = int(size.x / step) + 1
	var nz: int = int(size.y / step) + 1
	var origin := Vector2(centre.x - size.x / 2.0, centre.y - size.y / 2.0)
	var verts := PackedVector3Array()
	verts.resize(nx * nz)
	for j: int in nz:
		if j % 2 == 0:
			await BuildBudget.pause()  # (D462: while loading, the screen keeps its frames)
		for i: int in nx:
			var x: float = origin.x + i * step
			var z: float = origin.y + j * step
			verts[j * nx + i] = Vector3(x, height(x, z), z)
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for j: int in nz:
		if j % 4 == 0:
			await BuildBudget.pause()
		for i: int in nx:
			var l: float = verts[j * nx + maxi(i - 1, 0)].y
			var r: float = verts[j * nx + mini(i + 1, nx - 1)].y
			var d: float = verts[maxi(j - 1, 0) * nx + i].y
			var u: float = verts[mini(j + 1, nz - 1) * nx + i].y
			normals[j * nx + i] = Vector3(l - r, 2.0 * step, d - u).normalized()
	var indices := PackedInt32Array()
	for j: int in nz - 1:
		if j % 8 == 0:
			await BuildBudget.pause()
		for i: int in nx - 1:
			var a: int = j * nx + i
			indices.append_array([a, a + 1, a + nx, a + 1, a + nx + 1, a + nx])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The slope at (x, z): rise over run (0 flat, 1 at 45 degrees, up to 3).
func slope(x: float, z: float) -> float:
	var e: float = 1.0
	var dx: float = height(x + e, z) - height(x - e, z)
	var dz: float = height(x, z + e) - height(x, z - e)
	return clampf(Vector2(dx, dz).length() / (2.0 * e), 0.0, 3.0)
