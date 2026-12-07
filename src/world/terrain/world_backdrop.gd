class_name WorldBackdrop
extends Node3D
## Far mountains around a place (the owner, 7 Dec: "behind is forest and mountains"; "cozy, mystery, spiritual,
## beautiful"): two or three rings of ridges far beyond the land, each paler and bluer with distance (the depth fog
## adds the mist), snow on the tallest peaks, and one lone snow-capped volcano; an open gap where the sea is.

const SHADER: Shader = preload("res://src/world/terrain/backdrop.gdshader")

## (radius, base height, peak height, colour foot, colour top) per ring, nearest first.
var rings: Array[Dictionary] = [
	{"radius": 260.0, "low": 30.0, "high": 75.0, "foot": Color(0.27, 0.40, 0.40), "top": Color(0.40, 0.54, 0.56), "snow": 2.0},
	{"radius": 380.0, "low": 60.0, "high": 140.0, "foot": Color(0.36, 0.48, 0.56), "top": Color(0.52, 0.62, 0.72), "snow": 0.9},
	{"radius": 560.0, "low": 90.0, "high": 210.0, "foot": Color(0.50, 0.60, 0.70), "top": Color(0.66, 0.74, 0.82), "snow": 0.82},
]
## The open arc toward the sea (radians, centre and half width); none if the half width is 0.
var sea_gap: Vector2 = Vector2.ZERO
var centre: Vector2 = Vector2.ZERO
## The lone volcano (x, z, height, base radius); none if height is 0.
var volcano: Vector4 = Vector4.ZERO
var seed: int = 11


func build() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 1.6
	for i: int in rings.size():
		var r: Dictionary = rings[i]
		var mesh := _ring(r.radius, r.low, r.high, noise, i)
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter(&"foot", r.foot)
		material.set_shader_parameter(&"top", r.top)
		material.set_shader_parameter(&"snow_line", r.snow)
		var node := MeshInstance3D.new()
		node.name = "Range%d" % i
		node.mesh = mesh
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	if volcano.z > 0.0:
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter(&"foot", Color(0.42, 0.54, 0.64))
		material.set_shader_parameter(&"top", Color(0.58, 0.68, 0.78))
		material.set_shader_parameter(&"snow_line", 0.62)
		var node := MeshInstance3D.new()
		node.name = "Volcano"
		node.mesh = _volcano(volcano.z, volcano.w)
		node.material_override = material
		node.position = Vector3(volcano.x, -2.0, volcano.y)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## A ring of ridges: a strip from below the horizon up to a noisy ridge line (UV.y 0 at the foot, 1 at the top peak).
func _ring(radius: float, low: float, high: float, noise: FastNoiseLite, layer: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = 220
	var prev_top := Vector3.ZERO
	var prev_foot := Vector3.ZERO
	var prev_v: float = 0.0
	var prev_ok: bool = false
	for i: int in steps + 1:
		var a: float = TAU * i / steps
		var gap: float = 0.0
		if sea_gap.y > 0.0:
			gap = 1.0 - smoothstep(sea_gap.y * 0.7, sea_gap.y * 1.2, absf(angle_difference(a, sea_gap.x)))
		var n: float = noise.get_noise_2d(cos(a) * (1.0 + layer), sin(a) * (1.0 + layer)) * 0.5 + 0.5
		var peaks: float = pow(n, 1.6)
		var h: float = lerpf(low, high, peaks) * (1.0 - gap * 0.95)
		var rr: float = radius * (1.0 + 0.08 * sin(a * 3.0 + layer))
		var top := Vector3(centre.x + cos(a) * rr, h, centre.y + sin(a) * rr)
		var foot := Vector3(centre.x + cos(a) * rr * 0.9, -6.0, centre.y + sin(a) * rr * 0.9)
		var v: float = h / high
		if prev_ok:
			for p: Array in [[prev_foot, 0.0], [foot, 0.0], [top, v], [prev_foot, 0.0], [top, v], [prev_top, prev_v]]:
				st.set_uv(Vector2(0, p[1]))
				st.add_vertex(p[0])
		prev_top = top
		prev_foot = foot
		prev_v = v
		prev_ok = true
	st.generate_normals()
	return st.commit()


## A lone cone with a soft summit and a little noise on its slopes.
static func _volcano(height: float, base: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: int = 48
	var rings_n: int = 8
	for j: int in rings_n:
		var t0: float = float(j) / rings_n
		var t1: float = float(j + 1) / rings_n
		for i: int in sides:
			var a0: float = TAU * i / sides
			var a1: float = TAU * (i + 1) / sides
			var q: Array[Vector3] = []
			for pa: Vector2 in [Vector2(t0, a0), Vector2(t0, a1), Vector2(t1, a1), Vector2(t1, a0)]:
				var r: float = base * pow(1.0 - pa.x, 1.7) + base * 0.06  # (concave slopes, a flat crater top)
				var y: float = height * pa.x
				q.append(Vector3(cos(pa.y) * r, y, sin(pa.y) * r))
			for idx: int in [0, 2, 1, 0, 3, 2]:
				st.set_uv(Vector2(0, q[idx].y / height))
				st.add_vertex(q[idx])
	st.generate_normals()
	return st.commit()
