class_name WorldForest
extends Node3D
## Forests over a WorldTerrain's hills and mountains (the owner, 7 Dec: "behind is forest and mountains"): two painted
## tree shapes (a layered conifer and a round broadleaf crown) by the thousand in MultiMeshes, thick on the slopes,
## thinning toward the playable flats, never in the water or on cliffs; each tree its own green.

const SHADER: Shader = preload("res://src/world/terrain/forest.gdshader")
const GREENS: Array[Color] = [Color(0.24, 0.46, 0.28), Color(0.32, 0.54, 0.30), Color(0.20, 0.40, 0.28),
	Color(0.38, 0.58, 0.30), Color(0.26, 0.44, 0.34)]

@export var count: int = 6500
@export var keep_clear: Array[Rect2] = []


## Scatters the trees over the terrain.
func grow(terrain: WorldTerrain, water_level: float) -> void:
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
		var s: float = rng.randf_range(0.55, 1.05) * (1.0 + clampf(h / 40.0, 0.0, 0.5))
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.25), s)), Vector3(x, h - 0.2, z))
		var colour: Color = GREENS[rng.randi() % GREENS.size()]
		colour = colour.lerp(Color(0.40, 0.52, 0.56), clampf((h - 20.0) / 50.0, 0.0, 0.5))  # (cooler high up)
		if h > 7.0 and rng.randf() < 0.7 or rng.randf() < 0.3:
			conifers.append(t)
			conifer_colours.append(colour.darkened(0.08))
		else:
			broad.append(t)
			broad_colours.append(colour.lightened(0.05))
	_add("Conifers", conifer_mesh(), conifers, conifer_colours)
	_add("Broadleaves", broadleaf_mesh(), broad, broad_colours)


func _add(node_name: String, mesh: Mesh, at: Array[Transform3D], colours: Array[Color]) -> void:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"soft", ToonMaterials.soft_world)  # (the soft style: D116)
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
