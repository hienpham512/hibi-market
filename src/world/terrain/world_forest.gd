class_name WorldForest
extends Node3D
## Forests over a WorldTerrain's hills and mountains (the owner, 7 Dec: "behind is forest and mountains"): two painted
## tree shapes (a layered conifer and a round broadleaf crown) by the thousand in MultiMeshes, thick on the slopes,
## thinning toward the playable flats, never in the water or on cliffs; each tree its own green.

const SHADER: Shader = preload("res://src/world/terrain/forest.gdshader")
## The soft style's forest (D118): crowns of leaf cards.
const SOFT_SHADER: Shader = preload("res://src/world/terrain/forest_soft.gdshader")
const NEEDLES: String = "res://assets/textures/cards/needleclump_a.png"
const LEAVES: String = "res://assets/textures/cards/leafclump_a_soft.png"
const GREENS: Array[Color] = [Color(0.24, 0.46, 0.28), Color(0.32, 0.54, 0.30), Color(0.20, 0.40, 0.28),
	Color(0.38, 0.58, 0.30), Color(0.26, 0.44, 0.34)]

@export var count: int = 6500
@export var keep_clear: Array[Rect2] = []


## Scatters the trees over the terrain.
func grow(terrain: WorldTerrain, water_level: float) -> void:
	if ToonMaterials.soft_world:  # (D120, the owner: "too heavy, reduce ~3x": fewer, bigger trees)
		count = int(count * 0.4)
	var rng := RandomNumberGenerator.new()
	rng.seed = terrain.seed + 3
	var conifers: Array[Transform3D] = []
	var broad: Array[Transform3D] = []
	var conifer_colours: Array[Color] = []
	var broad_colours: Array[Color] = []
	var tries: int = 0
	var x0: float = terrain.centre.x - terrain.size.x / 2.0
	var z0: float = terrain.centre.y - terrain.size.y / 2.0
	while conifers.size() + broad.size() < count and tries < count * 8:
		tries += 1
		if tries % 128 == 0:
			await BuildBudget.pause()  # (D462: while loading, the screen keeps its frames)
		var x: float = x0 + rng.randf() * terrain.size.x
		var z: float = z0 + rng.randf() * terrain.size.y
		if keep_clear.any(func(r: Rect2) -> bool: return r.has_point(Vector2(x, z))):
			continue
		var h: float = terrain.height(x, z)
		if h < water_level + 1.2 or terrain.flatness(x, z) > 0.05 or terrain.slope(x, z) > 1.3:
			continue
		# thick on the hills and mountains, sparse on low land
		var density: float = clampf((h - 0.5) / 6.0, 0.15, 1.0)
		if rng.randf() > density:
			continue
		var s: float = rng.randf_range(0.55, 1.05) * (1.0 + clampf(h / 40.0, 0.0, 0.5)) * (1.3 if ToonMaterials.soft_world else 1.0)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.25), s)), Vector3(x, h - 0.2, z))
		var colour: Color = GREENS[rng.randi() % GREENS.size()]
		colour = colour.lerp(Color(0.40, 0.52, 0.56), clampf((h - 20.0) / 50.0, 0.0, 0.5))  # (cooler high up)
		if h > 7.0 and rng.randf() < 0.7 or rng.randf() < 0.3:
			conifers.append(t)
			conifer_colours.append(colour.darkened(0.08))
		else:
			broad.append(t)
			broad_colours.append(colour.lightened(0.05))
	if ToonMaterials.soft_world:
		_add("Conifers", conifer_cards(), conifers, conifer_colours, NEEDLES)
		_add("Broadleaves", broadleaf_cards(), broad, broad_colours, LEAVES)
	else:
		_add("Conifers", conifer_mesh(), conifers, conifer_colours)
		_add("Broadleaves", broadleaf_mesh(), broad, broad_colours)


func _add(node_name: String, mesh: Mesh, at: Array[Transform3D], colours: Array[Color], leaves: String = "") -> void:
	var material := ShaderMaterial.new()
	material.shader = SHADER if leaves.is_empty() else SOFT_SHADER
	material.set_shader_parameter(&"soft", ToonMaterials.soft_world)  # (the soft style: D116)
	if not leaves.is_empty():
		material.set_shader_parameter(&"leaves", load(leaves))
	mesh.surface_set_material(0, material)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i: int in at.size():
		mm.set_instance_transform(i, at[i])
		mm.set_instance_color(i, colours[i])
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # (far hills: no shadow pass for thousands of trees, D120)
	add_child(node)


## A conifer: a short trunk and three stacked, slightly drooping cones (UV.y: 0 at the foot .. 1 at the top).
static func conifer_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cone(st, 0.0, 0.9, 0.22, 0.18, 6, 0.0, 0.1)
	var layers: Array[Vector3] = [Vector3(0.7, 2.6, 1.6), Vector3(1.9, 3.6, 1.25), Vector3(3.0, 4.8, 0.85)]
	for i: int in layers.size():
		var l: Vector3 = layers[i]
		_cone(st, l.x, l.y, l.z, 0.0, 9, 0.2 + i * 0.25, 0.45 + i * 0.25)
	st.index()  # (shared vertices: smooth, soft shading instead of facets)
	st.generate_normals()
	return st.commit()


## A broadleaf: a trunk and a round lumpy crown (two squashed spheres).
static func broadleaf_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cone(st, 0.0, 1.4, 0.2, 0.14, 6, 0.0, 0.1)
	_blob(st, Vector3(0, 2.4, 0), Vector3(1.6, 1.3, 1.6), 0.3, 1.0)
	_blob(st, Vector3(0.5, 3.1, 0.2), Vector3(1.0, 0.85, 1.0), 0.6, 1.0)
	st.index()
	st.generate_normals()
	return st.commit()


static func _cone(st: SurfaceTool, y0: float, y1: float, r0: float, r1: float, sides: int, v0: float, v1: float) -> void:
	for i: int in sides:
		var a0: float = TAU * i / sides
		var a1: float = TAU * (i + 1) / sides
		var b0 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
		var b1 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
		var t0 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
		var t1 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
		for p: Array in [[b0, v0], [b1, v0], [t1, v1], [b0, v0], [t1, v1], [t0, v1]]:  # (clockwise: Godot's front)
			st.set_uv(Vector2(0, p[1]))
			st.add_vertex(p[0])
		if r0 > 0.3:  # the cone's underside
			for p: Vector3 in [b0, Vector3(0, y0 + 0.2, 0), b1]:
				st.set_uv(Vector2(0, v0))
				st.add_vertex(p)


static func _blob(st: SurfaceTool, c: Vector3, r: Vector3, v0: float, v1: float) -> void:
	var rings: int = 5
	var sides: int = 8
	for j: int in rings:
		var p0: float = PI * j / rings - PI / 2.0
		var p1: float = PI * (j + 1) / rings - PI / 2.0
		for i: int in sides:
			var a0: float = TAU * i / sides
			var a1: float = TAU * (i + 1) / sides
			var q: Array[Vector3] = []
			for pa: Array in [[p0, a0], [p0, a1], [p1, a1], [p1, a0]]:
				var lump: float = 1.0 + 0.08 * sin(pa[1] * 3.0 + pa[0] * 2.0)
				q.append(c + Vector3(cos(pa[0]) * cos(pa[1]) * r.x, sin(pa[0]) * r.y, cos(pa[0]) * sin(pa[1]) * r.z) * lump)
			for idx: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(Vector2(0, lerpf(v0, v1, (q[idx].y - c.y + r.y) / (2.0 * r.y))))
				st.add_vertex(q[idx])


## The soft style's conifer (D118): a trunk and four tiers of needle cards, each a ring of cards tipped down and out
## like a fir's branches, smaller toward the top, and one card standing at the tip.
static func conifer_cards() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_trunk(st, 1.4, 0.2)
	var tiers: Array[Vector3] = [Vector3(1.3, 1.8, 5), Vector3(2.5, 1.35, 5), Vector3(3.6, 0.9, 4)]
	for i: int in tiers.size():
		var t: Vector3 = tiers[i]
		for k: int in int(t.z):
			var a: float = TAU * (k + 0.5 * i) / t.z
			var out := Vector3(cos(a), 0, sin(a))
			var centre := Vector3(0, t.x, 0) + out * t.y * 0.45
			_card(st, centre, out.cross(Vector3.UP).normalized(), (Vector3.UP * 0.8 - out * 0.6).normalized(), t.y * 1.25, t.x / 4.6)
	_card(st, Vector3(0, 4.5, 0), Vector3.RIGHT, Vector3.UP, 0.9, 1.0)
	_card(st, Vector3(0, 4.5, 0), Vector3.BACK, Vector3.UP, 0.9, 1.0)
	st.generate_normals()
	return st.commit()


## The soft style's broadleaf (D118): a trunk and a round crown of leaf-mass cards facing out all round it.
static func broadleaf_cards() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_trunk(st, 1.8, 0.18)
	var n: int = 10
	for k: int in n:  # (a Fibonacci spread over the crown, cards facing out)
		var y: float = 1.0 - 2.0 * (k + 0.5) / n
		var r: float = sqrt(1.0 - y * y)
		var a: float = k * 2.39996
		var out := Vector3(cos(a) * r, y * 0.8, sin(a) * r).normalized()
		var centre := Vector3(0, 2.7, 0) + Vector3(out.x * 1.25, out.y * 1.0, out.z * 1.25)
		var side: Vector3 = out.cross(Vector3.UP).normalized() if absf(out.y) < 0.95 else Vector3.RIGHT
		var up: Vector3 = side.cross(out).normalized()
		_card(st, centre, side, up, 1.9, clampf((centre.y - 1.2) / 2.8, 0.0, 1.0))
	st.generate_normals()
	return st.commit()


static func _trunk(st: SurfaceTool, height: float, r: float) -> void:
	for i: int in 5:
		var a0: float = TAU * i / 5.0
		var a1: float = TAU * (i + 1) / 5.0
		var b0 := Vector3(cos(a0) * r, 0, sin(a0) * r)
		var b1 := Vector3(cos(a1) * r, 0, sin(a1) * r)
		var t0 := Vector3(cos(a0) * r * 0.6, height, sin(a0) * r * 0.6)
		var t1 := Vector3(cos(a1) * r * 0.6, height, sin(a1) * r * 0.6)
		for p: Vector3 in [b0, b1, t1, b0, t1, t0]:
			st.set_uv(Vector2.ZERO)
			st.set_uv2(Vector2(p.y / 5.0, 0.0))
			st.add_vertex(p)


## One leaf card: a square of `size` at `centre`, spanned by `side` and `up`; `height` (0..1) for the crown's light.
static func _card(st: SurfaceTool, centre: Vector3, side: Vector3, up: Vector3, size: float, height: float) -> void:
	var h: float = size * 0.5
	var corners: Array[Vector3] = [centre - side * h - up * h, centre + side * h - up * h, centre + side * h + up * h, centre - side * h + up * h]
	var uvs: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for idx: int in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uvs[idx])
		st.set_uv2(Vector2(height, 1.0))
		st.add_vertex(corners[idx])
