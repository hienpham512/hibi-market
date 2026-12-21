class_name MarketTouchesView
extends Node3D
## D1311: draws the market's open touches (MarketTouches), by day or by night (a view only, built in code: no new art).
##   goldfish  night: glowing goldfish lanterns floating slowly over the streets · day: paper kites bobbing high on their
##             strings (D1327, the owner: "the little lantern festival at level 7: kites by day, lanterns floating by night")
##   kites     day: festival flag lines · night: lanterns drifting down the river (the id kept for old saves)
##   mountain  day: hawks circling high · night: fireflies among the stalls
##   harbour   day: gulls circling the mothership · night: fireworks over the sea, now and then
## `sync(open, night)` rebuilds only when either changes.

const GOLDFISH: String = "res://assets/models/world/goldfish_lantern_a.glb"
const KITE: String = "res://assets/models/world/kite_a.glb"
## D1334 (the owner: "too few kites and lanterns: more, and more kinds"): three kites (the red sun Edo-dako, the indigo
## rokkaku with its wave crest, the yellow diamond with its tomoe) and rising sky lanterns.
const KITES: Array[String] = ["res://assets/models/world/kite_a.glb", "res://assets/models/world/kite_b.glb",
	"res://assets/models/world/kite_c.glb"]
const SKY_LANTERN: String = "res://assets/models/world/sky_lantern_a.glb"
## D1335: counts grow with the land the player owns: the first plot's, then more for each plot bought.
const KITE_COUNT: int = 8
const FISH_COUNT: int = 22
const SKY_COUNT: int = 10
const KITES_PER_PLOT: int = 3
const FISH_PER_PLOT: int = 7
const SKY_PER_PLOT: int = 4
const RIVER_LANTERN: String = "res://assets/models/world/river_lantern_a.glb"
const HAWK: String = "res://assets/models/world/hawk_a.glb"
const GULL: String = "res://assets/models/world/gull_a.glb"

var market: MarketBase
var _key: String = ""
var _time: float = 0.0
var _movers: Array[Dictionary] = []   # {node, kind, ...}
var _centre: Vector3 = Vector3.ZERO
var _places: Array[Vector3] = []  # D1335: ground points over all the land the player owns
var _runs: Array = []  # D1333: [from, to] at string height, along the market's streets, spread over the market
var _firework_in: float = 2.0
var _sea_at: Vector3 = Vector3.INF
var _rng := RandomNumberGenerator.new()


const LIGHTS_MOST: int = 12   # (D1359: the festival's real lights in all; there were 79)
const STRING_LIGHTS: int = 5
var _lights_left: int = 0
var _flags_drawn: bool = false
var _cords: Array[Transform3D] = []


func sync(open: Array[String], night: bool) -> void:
	var key: String = ",".join(open) + ("|n" if night else "|d") + "|" + _land_key()  # (D1335: anew when land is bought)
	if key == _key:
		return
	_key = key
	for c: Node in get_children():
		c.queue_free()
	_protos.clear()  # (the old copies go with the children)
	_fish_protos.clear()
	_movers.clear()
	_lights_left = LIGHTS_MOST
	_flags_drawn = false
	_cords.clear()
	_centre = _middle()
	_places = _land_places()  # (D1335: every owned plot's streets and open ground)
	_runs = _street_runs()  # (D1333: the market's own streets, for the strings and the spread)
	_rng.seed = 4242
	_sea_at = Vector3.INF
	for id: String in open:
		match id:
			"goldfish":  # (D1332: kites and festival flags by day; goldfish lanterns and lantern strings by night)
				if night:
					_goldfish()
					_sky_lanterns()
					_lantern_strings()
				else:
					_kites()
					_flags(_runs)  # (D1339: on every street, as the lantern strings by night)
			"kites":  # (chapter 12: the flags reach across the whole market; river lanterns by night)
				if night:
					_river_lanterns()
				else:
					_flags(_runs)
			"mountain":
				if night:
					_fireflies()
				else:
					_birds(3, HAWK, 1.6, 26.0, 18.0, _centre)
			"harbour":
				var ship: Vector3 = _ship_at()
				if night:
					_sea_at = ship
				else:
					_birds(6, GULL, 1.0, 12.0, 9.0, ship)
	_flush_cords()  # (D1359: every string's cord, one batch)


func _process(delta: float) -> void:
	_time += delta
	for m: Dictionary in _movers:
		var n := m.node as Node3D
		if not is_instance_valid(n):
			continue
		match String(m.kind):
			"fish":  # (a slow circle round its own centre, bobbing, its tail swinging)
				var a: float = _time * float(m.speed) + float(m.phase)
				var c: Vector3 = m.c
				var at: Vector3 = c + Vector3(cos(a) * float(m.r), sin(_time * 1.3 + float(m.phase)) * 0.35, sin(a) * float(m.r))
				_face_along(n, at)
				var tail := m.get("tail") as Node3D
				if tail != null and is_instance_valid(tail):
					tail.rotation.y = sin(_time * 4.0 + float(m.phase)) * 0.35
			"kite":
				var c2: Vector3 = m.c
				n.position = c2 + Vector3(sin(_time * 0.7 + float(m.phase)) * 1.2, sin(_time * 1.1 + float(m.phase)) * 0.8, 0)
				n.look_at(m.face, Vector3.UP, true)
				n.rotate_object_local(Vector3.FORWARD, sin(_time * 0.9 + float(m.phase)) * 0.25)
				var line := m.line as MeshInstance3D
				if is_instance_valid(line):
					_stretch(line, m.anchor, n.position)
			"bird":
				var a2: float = _time * float(m.speed) + float(m.phase)
				var c3: Vector3 = m.c
				var at2: Vector3 = c3 + Vector3(cos(a2) * float(m.r), sin(_time * 0.5 + float(m.phase)) * 1.5, sin(a2) * float(m.r))
				_face_along(n, at2)
				n.rotate_object_local(Vector3.FORWARD, -0.35 * signf(float(m.speed)))  # (banking into its circle)
			"drift":  # (along the river line, round again at its end)
				var pts: PackedVector2Array = m.pts
				var t: float = fposmod(_time * float(m.speed) + float(m.phase), float(pts.size() - 1))
				var i: int = int(t)
				var p: Vector2 = pts[i].lerp(pts[mini(i + 1, pts.size() - 1)], t - i) + Vector2(m.off)
				n.position = Vector3(p.x, LookDev.WATER_LEVEL + 0.02 + sin(_time * 2.0 + float(m.phase)) * 0.03, p.y)
				n.rotation.y = float(m.phase) + _time * 0.05
			"rise":  # (D1334: a sky lantern rising from 3 m to 19 m, then again from below, small at both ends)
				var h: float = fposmod(_time * float(m.speed) + float(m.phase), 16.0)
				var c5: Vector3 = m.c
				var sw: float = float(m.sway)
				n.position = c5 + Vector3(sin(_time * 0.4 + sw) * 0.8, 3.0 + h, cos(_time * 0.3 + sw) * 0.8)
				n.scale = Vector3.ONE * 1.25 * clampf(minf(h / 1.5, (16.0 - h) / 3.0), 0.05, 1.0)
			"fly":  # (a firefly wandering, its glow pulsing)
				var c4: Vector3 = m.c
				n.position = c4 + Vector3(sin(_time * 0.6 + float(m.phase)) * 1.5, sin(_time * 0.9 + float(m.phase) * 2.0) * 0.6,
					cos(_time * 0.5 + float(m.phase)) * 1.5)
				n.scale = Vector3.ONE * (0.4 + 0.6 * absf(sin(_time * 1.7 + float(m.phase))))
	if _sea_at != Vector3.INF:
		_firework_in -= delta
		if _firework_in <= 0.0:
			_firework_in = _rng.randf_range(2.5, 6.0)
			_firework(_sea_at + Vector3(_rng.randf_range(-14, 14), _rng.randf_range(18, 26), _rng.randf_range(-14, 14)))


# --- goldfish lanterns (kingyo chōchin) -----------------------------------------------------------------------------

func _goldfish() -> void:
	var count: int = _per_land(FISH_COUNT, FISH_PER_PLOT)
	var spots: Array[Vector3] = _spread(_places, count)  # (D1333, D1335: over all the owned land)
	for i: int in count:
		var f: Node3D = _fish_copy(i % 3)
		f.scale = Vector3.ONE * _rng.randf_range(1.0, 1.25)
		if i % 3 == 0:
			_light(f, Vector3.ZERO, Color(1.0, 0.5, 0.3), 1.4, 6.0)
		var spot: Vector3 = spots[i % spots.size()] if not spots.is_empty() \
			else _centre + Vector3(cos(i * 2.4) * 10.0, 0, sin(i * 2.4) * 10.0)
		_movers.append({"node": f, "kind": "fish", "c": spot + Vector3(_rng.randf_range(-1.5, 1.5), _rng.randf_range(4.5, 7.5), _rng.randf_range(-1.5, 1.5)),
			"r": _rng.randf_range(1.5, 4.0), "speed": _rng.randf_range(0.12, 0.25) * (1.0 if i % 2 == 0 else -1.0),
			"phase": _rng.randf() * TAU, "tail": f.find_child("Tail", true, false)})


## D1374 (the owner: "laggy"; the market froze ~2 s after loading): each goldfish was loaded, coloured and joined
## anew (~30 ms each, dozens of them); now each of the three looks is made once and copied.
var _fish_protos: Dictionary = {}  # variant -> a finished goldfish, kept out of sight


func _fish_copy(variant: int) -> Node3D:
	var proto: Node3D = _fish_protos.get(variant) as Node3D
	if proto == null or not is_instance_valid(proto):
		proto = _model(GOLDFISH)
		_warm_goldfish(proto, variant)  # (D1334: red-and-white, all red, golden)
		_merge_but_tail(proto)  # (D1359: its 40 parts were 40 draw calls each; now one per material, the tail apart)
		proto.visible = false  # (a hidden template: what callers add (lights) goes on the copies only)
		_fish_protos[variant] = proto
	return _copy_of(proto)


## A copy of a finished model (its joined meshes and materials shared), added here.
func _copy_of(proto: Node3D) -> Node3D:
	var n := proto.duplicate(Node.DUPLICATE_SIGNALS | Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS) as Node3D
	n.transform = Transform3D()
	n.visible = true
	add_child(n)
	return n


## D1359: a goldfish's parts joined by material (MeshMerge, shared by every copy), its swinging tail kept as it is.
func _merge_but_tail(f: Node3D) -> void:
	var tail: Node3D = f.find_child("Tail", true, false) as Node3D
	var holder: Node = tail.get_parent() if tail != null else null
	var at: Transform3D = tail.transform if tail != null else Transform3D()
	if tail != null:
		holder.remove_child(tail)
	MeshMerge.merge(f)
	if tail != null:
		holder.add_child(tail)
		tail.transform = at


var _fish_looks: Dictionary = {}  # Toon material name -> its warmer copy (shared by every lantern)


## D1331 (the owner, from the night screenshot: the goldfish lanterns looked pale white): the white paper's glow kept
## low and the red paper's raised and deepened, so each reads as a warm red-orange lantern lit from inside.
func _warm_goldfish(f: Node3D, variant: int = 0) -> void:
	for mi: Node in f.find_children("*", "MeshInstance3D", true, false):
		var m3: MeshInstance3D = mi
		if m3.mesh == null:
			continue
		for i: int in m3.mesh.get_surface_count():
			var mat := m3.get_active_material(i) as ShaderMaterial
			if mat == null:
				continue
			var name_now: String = mat.resource_name
			var key: String = "%d|%s" % [variant, name_now]
			if not _fish_looks.has(key):
				var red: bool = name_now.contains("Red") or name_now.contains("Blush")
				var white: bool = name_now.contains("White") or name_now.contains("RibShadow")
				var warm: ShaderMaterial = null
				# [albedo or null, glow colour, glow amount] for the red paper and the white paper, by variant
				var looks: Array = [
					[[null, Color(1.0, 0.3, 0.12), 2.4], [null, Color(1.0, 0.55, 0.25), 0.7]],  # (red and white)
					[[null, Color(1.0, 0.28, 0.1), 2.4], [Color(0.88, 0.3, 0.16), Color(1.0, 0.36, 0.14), 1.9]],  # (all red)
					[[Color(0.98, 0.62, 0.16), Color(1.0, 0.62, 0.18), 2.4], [Color(1.0, 0.86, 0.55), Color(1.0, 0.72, 0.36), 1.0]]]  # (golden)
				if red or white:
					var lk: Array = looks[clampi(variant, 0, 2)][0 if red else 1]
					warm = mat.duplicate() as ShaderMaterial
					if lk[0] != null:
						warm.set_shader_parameter(&"albedo", lk[0])
					warm.set_shader_parameter(&"glow_amount", float(lk[2]))
					warm.set_shader_parameter(&"glow_colour", lk[1])  # (soft.gdshader: the glow's own tint)
					warm.set_shader_parameter(&"glow_tint", lk[1])  # (toon.gdshader)
				_fish_looks[key] = warm
			if _fish_looks[key] != null:
				m3.set_surface_override_material(i, _fish_looks[key])


# --- festival flags (by day) ----------------------------------------------------------------------------------------

func _flags(runs: Array) -> void:
	if _flags_drawn:  # (D1359: the level 7 festival's and chapter 12's flags are the same: once)
		return
	_flags_drawn = true
	var colours: Array[Color] = [Color("d94f3d"), Color("f2c14e"), Color("3f7cac"), Color("f4f1e8"), Color("5a9e6f")]
	var at: Array[Transform3D] = []
	var tint: Array[Color] = []
	for k: int in runs.size():
		var from: Vector3 = runs[k][0]
		var to: Vector3 = runs[k][1]
		_cord(from, to)
		var n: int = int(from.distance_to(to) / 0.7)
		var turn := Basis.from_euler(Vector3(PI, atan2(to.x - from.x, to.z - from.z) + PI * 0.5, 0))
		for i: int in n:
			var t: float = (i + 0.5) / n
			var p: Vector3 = from.lerp(to, t) + Vector3(0, -sin(t * PI) * 0.8, 0)  # (it sags)
			at.append(Transform3D(turn, p + Vector3(0, -0.22, 0)))
			tint.append(colours[(i + k) % colours.size()])
	var pm := PrismMesh.new()
	pm.size = Vector3(0.36, 0.42, 0.02)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true  # (each flag its colour: one batch for them all)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	pm.material = m
	_batch(pm, at, tint)
	_no_shadow(self)


## D1339 (the owner: "a rule for the lantern and flag strings: they are on the tiles, so when the player places a
## building and its tiles appear, the string appears on them too"): strings only over path tiles (never over open
## ground), runs of 2 tiles or more, and the view is drawn again whenever the tiles change (_land_key).
## D1333 (the owner: "the strings are not organised: around the market, not just the gate; the same for the lanterns
## and kites"): the market's streets, from its grid: every straight run of path cells (along x or z) at least
## RUN_MIN cells long, cut into pieces of at most RUN_MOST, each a [from, to] STRING_HEIGHT above the ground; the
## longest first, none nearer than RUN_APART metres to one already kept (so they spread over the market), at most
## RUNS_MOST.
const RUN_MIN: int = 2  # (D1339: a building's short path gets its string too)
const RUN_MOST: int = 7
const RUN_APART: float = 5.0
const RUNS_MOST: int = 24
const RUNS_PER_PLOT: int = 10
const STRING_HEIGHT: float = 4.0


func _street_cells() -> Dictionary:
	var out: Dictionary = {}
	if market == null or market.world == null or market.world.grid == null:
		return out
	var grid: MarketGrid = market.world.grid
	for c: Variant in grid.ground_at:
		if grid.walkable(c) and grid.owned_cell(c):  # (D1335: on the player's land)
			out[c] = true
	return out


func _at_cell(c: Vector2i, up: float) -> Vector3:
	var grid: MarketGrid = market.world.grid
	var p: Vector2 = grid.center(c)
	var y: float = market.terrain.height(p.x, p.y) if market.terrain != null else _centre.y
	return Vector3(p.x, y + up, p.y)


func _street_runs() -> Array:
	var cells: Dictionary = _street_cells()
	if market == null or market.world == null or market.world.grid == null:  # (no grid: a ring round the middle)
		var ring: Array = []
		for k: int in 8:
			var a0: float = TAU * k / 8.0
			ring.append([_centre + Vector3(cos(a0) * 11.0, STRING_HEIGHT, sin(a0) * 11.0),
				_centre + Vector3(cos(a0 + PI * 0.6) * 11.0, STRING_HEIGHT, sin(a0 + PI * 0.6) * 11.0)])
		return ring
	if cells.is_empty():
		return []  # (D1339: no tiles, no strings)
	var runs: Array = []  # [length, a cell, b cell]
	for axis: int in 2:
		var step := Vector2i(1, 0) if axis == 0 else Vector2i(0, 1)
		for c: Variant in cells:
			var cell: Vector2i = c
			if cells.has(cell - step):
				continue  # (not a run's start)
			var n: int = 1
			while cells.has(cell + step * n):
				n += 1
			var start: int = 0
			while n - start >= RUN_MIN:
				var take: int = mini(RUN_MOST, n - start)
				if n - start - take > 0 and n - start - take < RUN_MIN:
					take = (n - start) / 2 if n - start >= RUN_MIN * 2 else n - start
				runs.append([take, cell + step * start, cell + step * (start + take - 1)])
				start += take
	runs.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) != int(b[0]):
			return int(a[0]) > int(b[0])
		return String(str(a[1])) < String(str(b[1])))
	var kept: Array = []
	var mids: Array[Vector3] = []
	for r: Array in runs:
		if kept.size() >= RUNS_MOST + RUNS_PER_PLOT * (_plots().size() - 1):
			break
		var from: Vector3 = _at_cell(r[1], STRING_HEIGHT)
		var to: Vector3 = _at_cell(r[2], STRING_HEIGHT)
		var mid: Vector3 = (from + to) * 0.5
		if mids.any(func(m: Vector3) -> bool: return m.distance_to(mid) < RUN_APART):
			continue
		mids.append(mid)
		kept.append([from, to])
	return kept


## D1335 (the owner: "the decorations should be all round the map, and when the player buys more land, there too"):
## the plots the player owns (the first alone when there is no grid).
func _plots() -> Array:
	if market == null or market.world == null or market.world.grid == null:
		return ["west_town"]
	return market.world.grid.owned.filter(func(id: Variant) -> bool: return MarketGrid.PLOTS.has(id))


func _land_key() -> String:
	if market == null or market.world == null or market.world.grid == null:
		return ""
	var sum: int = 0  # (D1339: where the tiles are, not only how many: a tile moved draws the strings again too)
	for c: Variant in market.world.grid.ground_at:
		sum += (c as Vector2i).x * 7919 + (c as Vector2i).y * 104729
	return "%s/%d/%d" % [",".join(PackedStringArray(market.world.grid.owned)), market.world.grid.ground_at.size(), sum]


func _per_land(base: int, per_plot: int) -> int:
	return base + per_plot * maxi(0, _plots().size() - 1)


## The streets on owned land, then open dry ground every LAND_STEP metres on every owned plot.
const LAND_STEP: float = 10.0


func _land_places() -> Array[Vector3]:
	var out: Array[Vector3] = _street_points()
	if market == null or market.world == null or market.world.grid == null:
		return out
	for id: String in _plots():
		var rect: Rect2 = MarketGrid.PLOTS[id][0]
		var x: float = rect.position.x + LAND_STEP * 0.5
		while x < rect.end.x:
			var z: float = rect.position.y + LAND_STEP * 0.5
			while z < rect.end.y:
				var y: float = market.terrain.height(x, z) if market.terrain != null else _centre.y
				if y > LookDev.WATER_LEVEL + 0.3:
					out.append(Vector3(x, y, z))
				z += LAND_STEP
			x += LAND_STEP
	return out


## Every street cell's middle on the ground, in a fixed order.
func _street_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var cells: Array = _street_cells().keys()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	for c: Vector2i in cells:
		out.append(_at_cell(c, 0.0))
	return out


## `k` of the points spread as far apart as they go (each next one the farthest from those taken), from the one
## nearest the market's middle.
func _spread(points: Array[Vector3], k: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if points.is_empty():
		return out
	var first: Vector3 = points[0]
	for p: Vector3 in points:
		if p.distance_to(_centre) < first.distance_to(_centre):
			first = p
	out.append(first)
	var near := PackedFloat32Array()  # (each point's distance to the nearest taken: kept up to date, so k × n)
	near.resize(points.size())
	for i: int in points.size():
		near[i] = points[i].distance_to(first)
	while out.size() < k and out.size() < points.size():
		var bi: int = 0
		for i: int in points.size():
			if near[i] > near[bi]:
				bi = i
		var best: Vector3 = points[bi]
		out.append(best)
		for i: int in points.size():
			near[i] = minf(near[i], points[i].distance_to(best))
	return out


## A dark cord stretched from `from` to `to`.
func _cord(from: Vector3, to: Vector3) -> void:
	var d: Vector3 = to - from
	var len: float = d.length()
	if len < 0.01:
		return
	var up: Vector3 = d / len  # (as _stretch: a unit cylinder along from → to; drawn with the others, _flush_cords)
	var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	_cords.append(Transform3D(Basis(side, up * len, side.cross(up)), (from + to) * 0.5))


func _flush_cords() -> void:
	if _cords.is_empty():
		return
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.3, 0.22, 0.15)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.015
	cyl.bottom_radius = 0.015
	cyl.height = 1.0
	cyl.radial_segments = 6
	cyl.rings = 1
	cyl.material = cm
	_batch(cyl, _cords)
	_cords.clear()


## D1359 (the owner: "the game is so laggy now"): the strings' thousands of flags, lanterns and rims were each their own
## mesh and material (about 4,000 nodes at night); now one MultiMesh for each look, drawn in one call.
func _batch(mesh: Mesh, at: Array[Transform3D], tint: Array[Color] = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not tint.is_empty()
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i: int in at.size():
		mm.set_instance_transform(i, at[i])
		if mm.use_colors:
			mm.set_instance_color(i, tint[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## D1359: a real light, while the festival's budget lasts (LIGHTS_MOST in all; the paper glows by itself without).
func _light(parent: Node3D, at: Vector3, colour: Color, energy: float, reach: float) -> void:
	if _lights_left <= 0:
		return
	_lights_left -= 1
	var o := OmniLight3D.new()
	o.light_color = colour
	o.light_energy = energy
	o.omni_range = reach
	o.position = at
	o.shadow_enabled = false
	parent.add_child(o)


# --- sky lanterns (by night) ---------------------------------------------------------------------------------------

## D1334: paper sky lanterns rising slowly from over the streets, swaying, fading out high up and rising again.
func _sky_lanterns() -> void:
	var count: int = _per_land(SKY_COUNT, SKY_PER_PLOT)
	var spots: Array[Vector3] = _spread(_places, count)
	for i: int in count:
		var l: Node3D = _model(SKY_LANTERN)
		l.scale = Vector3.ONE * _rng.randf_range(1.1, 1.4)
		if i % 3 == 0:
			_light(l, Vector3.ZERO, Color(1.0, 0.6, 0.3), 1.0, 5.0)
		var base: Vector3 = spots[i] if i < spots.size() else _centre + Vector3(cos(i * 2.1) * 10.0, 0, sin(i * 2.1) * 10.0)
		_movers.append({"node": l, "kind": "rise", "c": base + Vector3(_rng.randf_range(-2, 2), 0, _rng.randf_range(-2, 2)),
			"speed": _rng.randf_range(0.35, 0.6), "phase": _rng.randf() * 16.0, "sway": _rng.randf() * TAU})


# --- lantern strings (by night) -------------------------------------------------------------------------------------

## D1332 (the owner: "at night we add the lantern strings"): cords across the streets hung with small round paper
## chōchin, red and cream in turn, lit from inside, a real light every few.
func _lantern_strings() -> void:
	var red := _glow(Color(0.9, 0.25, 0.12), Color(1.0, 0.32, 0.12), 1.6)
	var cream := _glow(Color(1.0, 0.72, 0.4), Color(1.0, 0.58, 0.26), 1.5)  # (warm, never white: from above a white
	# ball with a dark cap read as an eye)
	var cap := StandardMaterial3D.new()
	cap.albedo_color = Color(0.42, 0.24, 0.14)
	var bodies_red: Array[Transform3D] = []
	var bodies_cream: Array[Transform3D] = []
	var rims: Array[Transform3D] = []
	var lit: int = 0
	for k: int in _runs.size():  # (D1333: along every street, not round one spot)
		var from: Vector3 = _runs[k][0]
		var to: Vector3 = _runs[k][1]
		_cord(from, to)
		var n: int = int(from.distance_to(to) / 1.1)
		for i: int in n:
			var t: float = (i + 0.5) / n
			var p: Vector3 = from.lerp(to, t) + Vector3(0, -sin(t * PI) * 0.7 - 0.38, 0)
			(bodies_red if (i + k) % 2 == 0 else bodies_cream).append(Transform3D(Basis(), p))
			for dy: float in [0.19, -0.19]:  # (its dark top and bottom rims)
				rims.append(Transform3D(Basis(), p + Vector3(0, dy, 0)))
		if n > 0 and k % 3 == 0 and lit < STRING_LIGHTS:  # (D1359: a light every third string, a few in all)
			lit += 1
			_light(self, from.lerp(to, 0.5) + Vector3(0, -0.9, 0), Color(1.0, 0.55, 0.3), 1.1, 6.0)
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.34
	sm.radial_segments = 12
	sm.rings = 6
	var sm2: SphereMesh = sm.duplicate()
	sm.material = red
	sm2.material = cream
	_batch(sm, bodies_red)
	_batch(sm2, bodies_cream)
	var cm2 := CylinderMesh.new()
	cm2.top_radius = 0.05
	cm2.bottom_radius = 0.05
	cm2.height = 0.04
	cm2.radial_segments = 8
	cm2.rings = 1
	cm2.material = cap
	_batch(cm2, rims)
	_no_shadow(self)


# --- kites (by day) -------------------------------------------------------------------------------------------------

func _kites() -> void:
	var count: int = _per_land(KITE_COUNT, KITES_PER_PLOT)
	var spots: Array[Vector3] = _spread(_places, count)  # (D1333, D1335: over all the owned land)
	for i: int in count:
		var a: float = TAU * i / float(count) + 0.4
		var anchor: Vector3 = (spots[i] if i < spots.size() else _centre + Vector3(cos(a) * 8.0, 0.0, sin(a) * 8.0)) + Vector3(0, 0.5, 0)
		var kite: Node3D = _model(KITES[i % KITES.size()])  # (D1334: three kinds in turn)
		kite.scale = Vector3.ONE * 1.6  # (D1330: big and low enough to be seen from the market's camera)
		var line := MeshInstance3D.new()
		var lc := CylinderMesh.new()
		lc.top_radius = 0.01
		lc.bottom_radius = 0.01
		lc.height = 1.0
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color(0.9, 0.88, 0.82)
		lc.material = lm
		line.mesh = lc
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(line)
		var c: Vector3 = anchor + Vector3(cos(a) * 5.0, _rng.randf_range(12.0, 15.0), sin(a) * 5.0)
		kite.position = c
		_movers.append({"node": kite, "kind": "kite", "c": c, "anchor": anchor, "line": line, "phase": _rng.randf() * TAU,
			"face": _centre + Vector3(0, c.y - 4.0, 0)})


# --- river lanterns (tōrō nagashi, by night) ------------------------------------------------------------------------

func _river_lanterns() -> void:
	var terrain: WorldTerrain = market.terrain if market != null else null
	if terrain == null or terrain.rivers.is_empty():
		return
	var pts: PackedVector2Array = terrain.rivers[0]
	if pts.size() < 2:
		return
	for i: int in 18:
		var l: Node3D = _model(RIVER_LANTERN)
		l.scale = Vector3.ONE * 1.6
		if i % 4 == 0:
			_light(l, Vector3(0, 0.3, 0), Color(1.0, 0.7, 0.4), 1.2, 5.0)
		_movers.append({"node": l, "kind": "drift", "pts": pts, "speed": _rng.randf_range(0.04, 0.07),
			"phase": _rng.randf() * float(pts.size() - 1), "off": Vector2(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.5, 1.5))})


# --- fireflies (by night) -------------------------------------------------------------------------------------------

func _fireflies() -> void:
	var glow := _glow(Color(0.85, 1.0, 0.45), Color(0.75, 1.0, 0.35), 4.0)
	var dot := SphereMesh.new()
	dot.radius = 0.05
	dot.height = 0.1
	dot.radial_segments = 6
	dot.rings = 3
	dot.material = glow
	for i: int in 60:
		var f := MeshInstance3D.new()
		f.mesh = dot
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		var a: float = _rng.randf() * TAU
		var r: float = sqrt(_rng.randf()) * 20.0
		_movers.append({"node": f, "kind": "fly", "c": _centre + Vector3(cos(a) * r, _rng.randf_range(0.6, 2.4), sin(a) * r),
			"phase": _rng.randf() * TAU})


# --- birds: hawks by day (mountain), gulls by day (harbour) ---------------------------------------------------------

func _birds(count: int, path: String, size: float, height: float, radius: float, at: Vector3) -> void:
	for i: int in count:
		var b: Node3D = _model(path)
		b.scale = Vector3.ONE * size * _rng.randf_range(0.9, 1.1)
		_movers.append({"node": b, "kind": "bird", "c": at + Vector3(_rng.randf_range(-4, 4), height + _rng.randf_range(-2, 3), _rng.randf_range(-4, 4)),
			"r": radius * _rng.randf_range(0.7, 1.2), "speed": _rng.randf_range(0.15, 0.3) * (1.0 if i % 2 == 0 else -1.0),
			"phase": _rng.randf() * TAU})


# --- fireworks (by night, harbour) ----------------------------------------------------------------------------------

func _firework(at: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.amount = 90
	p.lifetime = 1.8
	p.explosiveness = 1.0
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 6.0
	pm.initial_velocity_max = 8.0
	pm.gravity = Vector3(0, -2.5, 0)
	pm.damping_min = 1.5
	pm.damping_max = 2.5
	var hue: float = _rng.randf()
	var ramp := Gradient.new()
	ramp.set_color(0, Color.from_hsv(hue, 0.55, 1.0))
	ramp.set_color(1, Color.from_hsv(fposmod(hue + 0.08, 1.0), 0.8, 1.0, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.35, 0.35)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = qm
	p.draw_pass_1 = q
	p.position = at
	add_child(p)
	p.emitting = true
	var light := OmniLight3D.new()
	light.light_color = Color.from_hsv(hue, 0.5, 1.0)
	light.light_energy = 3.0
	light.omni_range = 30.0
	p.add_child(light)
	light.create_tween().tween_property(light, ^"light_energy", 0.0, 1.2)
	Later.after(self, 2.2).connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free())


# --- helpers ---------------------------------------------------------------------------------------------------------

## One of the touches' models (tools/blender/market_touches.py), in the game's materials, its static parts joined
## (`keep` leaves its parts apart: the goldfish's tail swings).
var _protos: Dictionary = {}  # (D1374) "path|keep" -> the first finished copy: the rest are copies of it


func _model(path: String, keep: bool = false) -> Node3D:
	var pk: String = "%s|%s" % [path, keep]
	var made: Node3D = _protos.get(pk) as Node3D
	if made != null and is_instance_valid(made):
		return _copy_of(made)
	if path == GOLDFISH:
		return _model_new(path, keep)
	made = _model_new(path, keep)
	made.visible = false  # (a hidden template, as the goldfish's)
	_protos[pk] = made
	return _copy_of(made)


func _model_new(path: String, keep: bool = false) -> Node3D:
	var scene := load(path) as PackedScene
	var n: Node3D = scene.instantiate() as Node3D if scene != null else Node3D.new()
	add_child(n)  # (in the scene first: the materials and the join read where its parts are)
	ToonMaterials.apply(n)
	if not keep and n.find_child("Tail", true, false) == null:
		MeshMerge.merge(n)
	_no_shadow(n)
	return n


## Moves to `at` facing the way it goes (the models' front is +Z).
func _face_along(n: Node3D, at: Vector3) -> void:
	var was: Vector3 = n.position
	n.position = at
	var d: Vector3 = at - was
	d.y *= 0.3
	if d.length() > 0.0005:
		n.look_at(at + d, Vector3.UP, true)

func _glow(albedo: Color, emission: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emission
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c: Node in n.get_children():
		_no_shadow(c)


## A thin cylinder (height 1) laid from a to b.
func _stretch(line: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d: Vector3 = b - a
	var len: float = d.length()
	if len < 0.01:
		return
	line.position = (a + b) * 0.5
	var up: Vector3 = d / len
	var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var fwd: Vector3 = side.cross(up)
	line.basis = Basis(side, up * len, fwd)


func _ship_at() -> Vector3:
	var ship := get_tree().get_first_node_in_group(&"mothership_ship") as Node3D if is_inside_tree() else null
	return ship.global_position if ship != null and is_instance_valid(ship) else _centre + Vector3(30, 0, 30)


func _middle() -> Vector3:
	if market == null or market.layout == null:
		return Vector3.ZERO
	var sum := Vector3.ZERO
	var n: int = 0
	for b: BuildingSlot in market.layout.buildings:
		if b.in_menu:
			sum += b.position
			n += 1
	return sum / float(n) if n > 0 else market.layout.gate_point
