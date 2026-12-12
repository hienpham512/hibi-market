class_name MapDiorama
extends SubViewport
## Polish-04 #32 (the owner: "redraw the world map in 3D, like Hibi Town's map but 3D: real terrain, buildings, water
## and trees, with light animation (water, clouds, smoke, boats); keep the cost low: a small dedicated scene, rendered
## only while the map is open"): the land as a living miniature in its own small world (own_world_3d): the hills of the
## farm with its patchwork fields and farmhouse (west), the dark woods (north-west), the mountain's snowy peaks
## (north), the market town round its lake with the river down to the sea (east), the misty island (south-east); the
## sea and the lake moving and glinting, clouds drifting with their shadows, smoke from the chimneys, boats sailing.
## Exists only while the World Map is open (its window frees it); draws only while visible.

const W: float = 160.0
const D: float = 100.0
const STEP: float = 1.25
## The places on the miniature (map metres, x east, z south), where the markers stand.
const ANCHORS: Dictionary = {&"farm": Vector3(-34, 3.0, 10), &"market": Vector3(22, 2.0, 8), &"forest": Vector3(-36, 4.0, -18),
	&"mountain": Vector3(4, 16.0, -30), &"island": Vector3(54, 2.5, 30)}
const LAKE: Vector3 = Vector3(17, 0, 4)   # (x, z, radius in y)
const RIVER: Array[Vector2] = [Vector2(6, -26), Vector2(10, -14), Vector2(14, -3), Vector2(17, 4), Vector2(26, 14), Vector2(36, 24), Vector2(46, 32)]

var camera: Camera3D
var _t: float = 0.0
var _boats: Array = []          # [Node3D, path (Array[Vector3]), speed, offset]
var _clouds: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	own_world_3d = true
	transparent_bg = false
	msaa_3d = Viewport.MSAA_2X
	render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_rng.seed = 38
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.30, 0.46, 0.56)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.78, 0.80, 0.86)
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = false
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.92, 0.80)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 260.0
	sun.rotation_degrees = Vector3(-48, -35, 0)
	add_child(sun)
	camera = Camera3D.new()
	camera.fov = 32.0
	camera.far = 600.0
	add_child(camera)
	_place_camera()
	_land()
	_water()
	_trees()
	_buildings()
	_boats_make()
	_clouds_make()
	_smoke()


func _process(delta: float) -> void:
	_t += delta
	_place_camera()
	for b: Array in _boats:
		var node: Node3D = b[0]
		var path: Array = b[1]
		var u: float = fposmod(_t * float(b[2]) + float(b[3]), 1.0)
		var f: float = u * (path.size() - 1)
		var i: int = mini(int(f), path.size() - 2)
		var a: Vector3 = path[i]
		var c: Vector3 = path[i + 1]
		var p: Vector3 = a.lerp(c, f - i)
		node.position = p + Vector3(0, 0.08 * sin(_t * 2.0 + float(b[3]) * 9.0), 0)
		var dir: Vector3 = c - a
		node.rotation.y = atan2(dir.x, dir.z)
	for k: int in _clouds.size():
		var cl: Node3D = _clouds[k]
		cl.position.x += delta * (1.4 + 0.3 * k)
		if cl.position.x > W * 0.7:
			cl.position.x = -W * 0.7


func _place_camera() -> void:
	if camera == null:
		return
	var sway: float = 0.03 * sin(_t * 0.12)
	var target := Vector3(6, 0, -2)
	camera.position = target + Vector3(sin(sway) * 96.0, 96.0, cos(sway) * 96.0)
	camera.look_at(target, Vector3.UP)


## The screen point (viewport pixels) of a map point.
func project(p: Vector3) -> Vector2:
	return camera.unproject_position(p) if camera != null else Vector2.ZERO


# --- the land -------------------------------------------------------------------------------------------------------

func height(x: float, z: float) -> float:
	var n := func(a: float, b: float, f: float) -> float: return sin(a * f + 1.3) * cos(b * f * 1.1 + 0.7)
	var wob: float = 0.08 * n.call(x, z, 0.09) + 0.05 * n.call(z, x, 0.21)
	var main: float = 1.0 - pow((x + 6.0) / 66.0, 2.0) - pow((z + 3.0) / 40.0, 2.0) + wob
	var isle: float = 1.0 - pow((x - 54.0) / 12.0, 2.0) - pow((z - 30.0) / 7.5, 2.0) + wob * 0.6
	var land: float = maxf(main, isle)
	if land <= 0.0:
		return -1.2 + land * 4.0
	var shore: float = smoothstep(0.0, 0.12, land)  # (a beach that slopes into the sea, not a cliff)
	var h: float = lerpf(-1.2, 0.6 + land * 1.6, shore)
	h += 1.6 * maxf(0.0, 1.0 - Vector2(x + 34, z - 10).length() / 18.0) * (0.5 + 0.5 * n.call(x, z, 0.35))  # (the farm's hills)
	h += 2.4 * maxf(0.0, 1.0 - Vector2(x + 36, z + 18).length() / 20.0) * (0.6 + 0.4 * n.call(z, x, 0.5))  # (the woods)
	var m: float = maxf(0.0, 1.0 - Vector2(x - 4, z + 32).length() / 28.0)  # (the mountain: peaks)
	h += 26.0 * m * m * (0.75 + 0.25 * n.call(x, z, 0.32)) + 5.0 * maxf(0.0, 1.0 - Vector2(x + 14, z + 30).length() / 12.0)
	h += 6.0 * maxf(0.0, 1.0 - Vector2(x - 24, z + 30).length() / 11.0)
	h -= 1.2 * maxf(0.0, 1.0 - Vector2(x - 22, z - 8).length() / 16.0)  # (the market's flat by the lake)
	var lake: float = 1.0 - Vector2(x - LAKE.x, z - LAKE.y).length() / LAKE.z
	if lake > 0.0:
		h = lerpf(h, -1.4, minf(1.0, lake * 2.2))
	var rd: float = _river_dist(x, z)
	if rd < 2.2:
		h = lerpf(h, -1.0, 1.0 - rd / 2.2)
	return h


func _river_dist(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best: float = 999.0
	for i: int in RIVER.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, RIVER[i], RIVER[i + 1]).distance_to(p))
	return best


func _colour(x: float, z: float, h: float, slope: float) -> Color:
	if h < 0.35:
		return Color(0.80, 0.74, 0.56)  # (sand by the water)
	var c := Color(0.42, 0.62, 0.30)
	var farm: float = maxf(0.0, 1.0 - Vector2(x + 33, z - 12).length() / 16.0)
	if farm > 0.15:  # (the farm's patchwork: fields in greens and golds, square plots)
		var cell: int = int(floor((x + 100.0) / 4.0)) * 7 + int(floor((z + 100.0) / 3.0)) * 13
		c = [Color(0.52, 0.66, 0.30), Color(0.74, 0.66, 0.34), Color(0.44, 0.60, 0.28), Color(0.62, 0.70, 0.36), Color(0.56, 0.44, 0.28)][cell % 5]
	var woods: float = maxf(0.0, 1.0 - Vector2(x + 36, z + 18).length() / 22.0)
	c = c.lerp(Color(0.24, 0.40, 0.22), clampf(woods * 1.5, 0.0, 0.85))
	if h > 9.0 or slope > 0.9:
		c = c.lerp(Color(0.50, 0.48, 0.46), clampf((h - 9.0) / 5.0 + (slope - 0.9), 0.0, 1.0))
	if h > 17.0:
		c = c.lerp(Color(0.96, 0.97, 1.0), clampf((h - 17.0) / 3.0, 0.0, 1.0))
	return c


func _land() -> void:
	var nx: int = int(W / STEP) + 1
	var nz: int = int(D / STEP) + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hs: Array[float] = []
	hs.resize(nx * nz)
	for j: int in nz:
		for i: int in nx:
			hs[j * nx + i] = height(-W / 2 + i * STEP, -D / 2 + j * STEP)
	var at := func(i: int, j: int) -> Vector3: return Vector3(-W / 2 + i * STEP, hs[j * nx + i], -D / 2 + j * STEP)
	for j: int in nz - 1:
		for i: int in nx - 1:
			var a: Vector3 = at.call(i, j)
			var b: Vector3 = at.call(i + 1, j)
			var c: Vector3 = at.call(i + 1, j + 1)
			var d: Vector3 = at.call(i, j + 1)
			if maxf(maxf(a.y, b.y), maxf(c.y, d.y)) < -0.6:
				continue  # (under the sea: nothing to draw)
			for tri: Array in [[a, b, c], [a, c, d]]:
				var n: Vector3 = ((tri[1] as Vector3) - (tri[0] as Vector3)).cross((tri[2] as Vector3) - (tri[0] as Vector3)).normalized()
				if n.y < 0.0:
					n = -n
				for v: Vector3 in tri:
					st.set_normal(n)
					st.set_color(_colour(v.x, v.z, v.y, 1.0 - n.y))
					st.add_vertex(v)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true  # (the colours are written as seen)
	mat.roughness = 0.95
	st.set_material(mat)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	add_child(mi)


const WATER_SHADER: String = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 deep : source_color = vec3(0.16, 0.36, 0.48);
uniform vec3 shallow : source_color = vec3(0.36, 0.60, 0.66);
void vertex() {
	VERTEX.y += 0.12 * sin(VERTEX.x * 0.35 + TIME * 1.1) * cos(VERTEX.z * 0.3 + TIME * 0.8);
}
void fragment() {
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ripple = sin(w.x * 1.6 + TIME * 1.4) * sin(w.z * 1.3 - TIME * 1.1);
	float glint = smoothstep(0.985, 1.0, ripple * 0.5 + 0.5);
	ALBEDO = mix(deep, shallow, 0.35 + 0.25 * sin(w.x * 0.05 + w.z * 0.04)) + glint * 0.22;
	ROUGHNESS = 0.18;
	METALLIC = 0.0;
	SPECULAR = 0.6;
}
"""


func _water() -> void:
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(W * 2.2, D * 2.4)
	plane.subdivide_width = 60
	plane.subdivide_depth = 60
	sea.mesh = plane
	var sh := Shader.new()
	sh.code = WATER_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	sea.material_override = m
	sea.position = Vector3(0, -0.15, 0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)


# --- trees, buildings ---------------------------------------------------------------------------------------------------

func _tree_mesh(pine: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add_cone := func(y0: float, y1: float, r: float, col: Color, sides: int) -> void:
		for k: int in sides:
			var a0: float = TAU * k / sides
			var a1: float = TAU * (k + 1) / sides
			var p0 := Vector3(cos(a0) * r, y0, sin(a0) * r)
			var p1 := Vector3(cos(a1) * r, y0, sin(a1) * r)
			var top := Vector3(0, y1, 0)
			var n: Vector3 = (p1 - p0).cross(top - p0).normalized() * -1.0
			for v: Vector3 in [p0, top, p1]:
				st.set_color(col.darkened(0.12 if k % 2 else 0.0))
				st.set_normal(n)
				st.add_vertex(v)
	add_cone.call(0.0, 0.7, 0.12, Color(0.36, 0.24, 0.16), 5)
	if pine:
		add_cone.call(0.4, 1.7, 0.75, Color(0.18, 0.36, 0.22), 7)
		add_cone.call(1.0, 2.4, 0.55, Color(0.22, 0.42, 0.24), 7)
	else:
		var sph := SphereMesh.new()
		sph.radius = 0.75
		sph.height = 1.3
		sph.radial_segments = 8
		sph.rings = 5
		var arr: Array = sph.get_mesh_arrays()
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for k: int in idx.size():
			var v: Vector3 = verts[idx[k]]
			st.set_color(Color(0.34, 0.56, 0.28).lightened(0.15 * clampf(v.y, 0.0, 1.0)))
			st.set_normal(norms[idx[k]])
			st.add_vertex(v + Vector3(0, 1.3, 0))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	st.set_material(mat)
	return st.commit()


func _trees() -> void:
	for pine: bool in [true, false]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _tree_mesh(pine)
		var xs: Array[Transform3D] = []
		for k: int in (520 if pine else 260):
			var x: float = _rng.randf_range(-W / 2, W / 2)
			var z: float = _rng.randf_range(-D / 2, D / 2)
			var h: float = height(x, z)
			if h < 0.6 or h > 16.0:
				continue
			var woods: bool = Vector2(x + 36, z + 18).length() < 22.0
			var slope: bool = Vector2(x - 4, z + 32).length() < 30.0
			var farm: bool = Vector2(x + 33, z - 12).length() < 14.0
			var town: bool = Vector2(x - 22, z - 8).length() < 12.0
			if pine and not (woods or slope or _rng.randf() < 0.08):
				continue
			if not pine and (farm or town or slope) and _rng.randf() < 0.85:
				continue
			var s: float = _rng.randf_range(0.8, 1.4) * (1.3 if woods else 1.0)
			xs.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, h - 0.05, z)))
		mm.instance_count = xs.size()
		for k: int in xs.size():
			mm.set_instance_transform(k, xs[k])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)


func _house(at: Vector3, size: Vector3, wall: Color, roof: Color, yaw: float) -> void:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = yaw
	add_child(holder)
	var body := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	body.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = wall
	m.roughness = 0.9
	body.material_override = m
	body.position.y = size.y / 2.0
	holder.add_child(body)
	var top := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(size.x + 0.3, size.y * 0.7, size.z + 0.3)
	top.mesh = pr
	var rm := StandardMaterial3D.new()
	rm.albedo_color = roof
	rm.roughness = 0.8
	top.material_override = rm
	top.position.y = size.y + size.y * 0.35
	holder.add_child(top)


func _buildings() -> void:
	# the market town round the lake: houses with dark tiled and red roofs, a temple pagoda to the north
	for k: int in 34:
		var a: float = _rng.randf() * TAU
		var r: float = _rng.randf_range(LAKE.z + 1.5, LAKE.z + 9.0)
		var x: float = LAKE.x + cos(a) * r * 1.2
		var z: float = LAKE.y + sin(a) * r * 0.85
		if _river_dist(x, z) < 2.6 or height(x, z) < 0.4:
			continue
		_house(Vector3(x, height(x, z), z), Vector3(_rng.randf_range(1.2, 2.0), 0.9, _rng.randf_range(1.0, 1.4)),
			Color(0.90, 0.86, 0.76), [Color(0.30, 0.32, 0.36), Color(0.66, 0.24, 0.18), Color(0.34, 0.36, 0.42)][k % 3], a + PI / 2)
	var pag := Vector3(18, 0, -8)
	pag.y = height(pag.x, pag.z)
	for f: int in 4:
		_house(pag + Vector3(0, f * 0.9, 0), Vector3(1.8 - f * 0.3, 0.6, 1.8 - f * 0.3), Color(0.70, 0.22, 0.18), Color(0.24, 0.26, 0.30), 0.2)
	# the farm: the farmhouse, the barn, the kura
	for spec: Array in [[Vector3(-37, 0, 7), Vector3(2.6, 1.2, 1.8), Color(0.88, 0.82, 0.70), Color(0.56, 0.44, 0.24)],
			[Vector3(-28, 0, 13), Vector3(2.0, 1.1, 1.5), Color(0.66, 0.46, 0.30), Color(0.40, 0.30, 0.20)],
			[Vector3(-33, 0, 4), Vector3(1.2, 1.4, 1.2), Color(0.94, 0.92, 0.86), Color(0.30, 0.30, 0.32)]]:
		var p: Vector3 = spec[0]
		p.y = height(p.x, p.z)
		_house(p, spec[1], spec[2], spec[3], 0.3)
	# the mountain's shrine and the island's lighthouse
	var sh := Vector3(-2, 0, -22)
	sh.y = height(sh.x, sh.z)
	_house(sh, Vector3(0.9, 0.6, 0.9), Color(0.72, 0.24, 0.18), Color(0.26, 0.26, 0.28), 0.0)
	var lh := Vector3(57, 0, 28)
	lh.y = height(lh.x, lh.z)
	_house(lh, Vector3(0.7, 2.6, 0.7), Color(0.96, 0.96, 0.94), Color(0.70, 0.22, 0.18), 0.0)


# --- life: boats, clouds, smoke ---------------------------------------------------------------------------------------

func _boats_make() -> void:
	var sea_path: Array = [Vector3(42, 0, 40), Vector3(54, 0, 42), Vector3(68, 0, 36), Vector3(68, 0, 24), Vector3(54, 0, 20), Vector3(42, 0, 30), Vector3(42, 0, 40)]
	var sea_path2: Array = [Vector3(-60, 0, 38), Vector3(-30, 0, 45), Vector3(0, 0, 46), Vector3(30, 0, 44), Vector3(0, 0, 46), Vector3(-30, 0, 45), Vector3(-60, 0, 38)]
	var lake_path: Array = []
	for k: int in 13:
		var a: float = TAU * k / 12.0
		lake_path.append(Vector3(LAKE.x + cos(a) * 3.0, 0, LAKE.y + sin(a) * 2.4))
	for spec: Array in [[sea_path, 0.02, 0.0, 1.3], [sea_path2, 0.012, 0.4, 1.0], [lake_path, 0.03, 0.2, 0.6]]:
		var boat := Node3D.new()
		var hull := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(0.6, 0.3, 1.6) * float(spec[3])
		hull.mesh = hb
		var hm := StandardMaterial3D.new()
		hm.albedo_color = Color(0.42, 0.30, 0.20)
		hull.material_override = hm
		boat.add_child(hull)
		var sail := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(1.1, 1.3, 0.04) * float(spec[3])
		sail.mesh = sb
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.96, 0.94, 0.88)
		sail.material_override = sm
		sail.position.y = 0.9 * float(spec[3])
		boat.add_child(sail)
		add_child(boat)
		_boats.append([boat, spec[0], spec[1], spec[2]])


func _clouds_make() -> void:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in 64:
		for x: int in 64:
			var d: float = Vector2(x - 31.5, y - 31.5).length() / 32.0
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 1.6 * 0.85))
	var tex := ImageTexture.create_from_image(img)
	for k: int in 5:
		var cl := Node3D.new()
		for p: int in 3:
			var s := Sprite3D.new()
			s.texture = tex
			s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			s.pixel_size = _rng.randf_range(0.06, 0.09)
			s.modulate = Color(1, 1, 1, 0.7)
			s.shaded = false
			s.position = Vector3(p * 2.4 - 3.6, _rng.randf_range(-0.4, 0.6), _rng.randf_range(-1.0, 1.0))
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			cl.add_child(s)
		cl.position = Vector3(_rng.randf_range(-W / 2, W / 2), _rng.randf_range(24.0, 30.0), _rng.randf_range(-D / 2, D / 2))
		add_child(cl)
		_clouds.append(cl)


func _smoke() -> void:
	for at: Vector3 in [Vector3(-37, 0, 7), Vector3(20, 0, 14), Vector3(26, 0, 2), Vector3(12, 0, 12)]:
		var p := CPUParticles3D.new()
		p.amount = 14
		p.lifetime = 4.0
		p.direction = Vector3(0.2, 1, 0)
		p.spread = 10.0
		p.initial_velocity_min = 0.6
		p.initial_velocity_max = 0.9
		p.gravity = Vector3(0.15, 0.05, 0)
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.2
		var curve := Curve.new()
		curve.add_point(Vector2(0, 0.4))
		curve.add_point(Vector2(1, 1.8))
		p.scale_amount_curve = curve
		var q := QuadMesh.new()
		q.size = Vector2(0.8, 0.8)
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_color = Color(0.92, 0.92, 0.94, 0.45)
		m.vertex_color_use_as_albedo = true
		q.material = m
		p.mesh = q
		var grad := Gradient.new()
		grad.set_color(0, Color(1, 1, 1, 0.7))
		grad.set_color(1, Color(1, 1, 1, 0.0))
		p.color_ramp = grad
		p.position = at + Vector3(0, height(at.x, at.z) + 1.6, 0)
		add_child(p)
