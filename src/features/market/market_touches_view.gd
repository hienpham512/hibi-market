class_name MarketTouchesView
extends Node3D
## D1311: draws the market's open touches (MarketTouches), by day or by night (a view only, built in code: no new art).
##   goldfish  night: glowing goldfish lanterns swimming slowly over the streets · day: festival flag lines
##   kites     day: paper kites bobbing high on their strings · night: lanterns drifting down the river
##   mountain  day: hawks circling high · night: fireflies among the stalls
##   harbour   day: gulls circling the mothership · night: fireworks over the sea, now and then
## `sync(open, night)` rebuilds only when either changes.

var market: MarketBase
var _key: String = ""
var _time: float = 0.0
var _movers: Array[Dictionary] = []   # {node, kind, ...}
var _centre: Vector3 = Vector3.ZERO
var _firework_in: float = 2.0
var _sea_at: Vector3 = Vector3.INF
var _rng := RandomNumberGenerator.new()


func sync(open: Array[String], night: bool) -> void:
	var key: String = ",".join(open) + ("|n" if night else "|d")
	if key == _key:
		return
	_key = key
	for c: Node in get_children():
		c.queue_free()
	_movers.clear()
	_centre = _middle()
	_rng.seed = 4242
	_sea_at = Vector3.INF
	for id: String in open:
		match id:
			"goldfish":
				if night:
					_goldfish()
				else:
					_flags()
			"kites":
				if night:
					_river_lanterns()
				else:
					_kites()
			"mountain":
				if night:
					_fireflies()
				else:
					_birds(3, Color(0.35, 0.25, 0.18), 1.4, 26.0, 18.0, _centre)
			"harbour":
				var ship: Vector3 = _ship_at()
				if night:
					_sea_at = ship
				else:
					_birds(6, Color(0.96, 0.96, 0.94), 0.8, 12.0, 9.0, ship)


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
				n.position = c + Vector3(cos(a) * float(m.r), sin(_time * 1.3 + float(m.phase)) * 0.35, sin(a) * float(m.r))
				n.rotation.y = -a + (PI if float(m.speed) < 0.0 else 0.0)
				var tail := n.get_node_or_null(^"Tail") as Node3D
				if tail != null:
					tail.rotation.y = sin(_time * 5.0 + float(m.phase)) * 0.45
			"kite":
				var c2: Vector3 = m.c
				n.position = c2 + Vector3(sin(_time * 0.7 + float(m.phase)) * 1.2, sin(_time * 1.1 + float(m.phase)) * 0.8, 0)
				n.rotation.z = sin(_time * 0.9 + float(m.phase)) * 0.25
				var line := m.line as MeshInstance3D
				if is_instance_valid(line):
					_stretch(line, m.anchor, n.position)
			"bird":
				var a2: float = _time * float(m.speed) + float(m.phase)
				var c3: Vector3 = m.c
				n.position = c3 + Vector3(cos(a2) * float(m.r), sin(_time * 0.5 + float(m.phase)) * 1.5, sin(a2) * float(m.r))
				n.rotation.y = -a2
				var wings := n.get_node_or_null(^"Wings") as Node3D
				if wings != null:
					wings.rotation.z = sin(_time * float(m.flap) + float(m.phase)) * 0.35
			"drift":  # (along the river line, round again at its end)
				var pts: PackedVector2Array = m.pts
				var t: float = fposmod(_time * float(m.speed) + float(m.phase), float(pts.size() - 1))
				var i: int = int(t)
				var p: Vector2 = pts[i].lerp(pts[mini(i + 1, pts.size() - 1)], t - i) + Vector2(m.off)
				n.position = Vector3(p.x, LookDev.WATER_LEVEL + 0.12 + sin(_time * 2.0 + float(m.phase)) * 0.03, p.y)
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
	var body := _glow(Color(1.0, 0.32, 0.18), Color(1.0, 0.35, 0.15), 2.2)
	var belly := _glow(Color(1.0, 0.92, 0.8), Color(1.0, 0.8, 0.55), 1.6)
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color(0.08, 0.05, 0.05)
	for i: int in 14:
		var f := Node3D.new()
		var b := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.32
		s.height = 0.56
		s.material = body
		b.mesh = s
		b.scale = Vector3(1.0, 0.9, 1.35)
		f.add_child(b)
		var w := MeshInstance3D.new()  # (the white paper band round its middle)
		var band := CylinderMesh.new()
		band.top_radius = 0.33
		band.bottom_radius = 0.33
		band.height = 0.08
		band.material = belly
		w.mesh = band
		w.rotation.x = PI * 0.5
		f.add_child(w)
		var tail := Node3D.new()
		tail.name = "Tail"
		tail.position = Vector3(0, 0, -0.42)
		for side: float in [-1.0, 1.0]:
			var fin := MeshInstance3D.new()
			var q := PrismMesh.new()
			q.size = Vector3(0.36, 0.42, 0.04)
			q.material = body
			fin.mesh = q
			fin.rotation = Vector3(PI * 0.5, 0, side * 0.5)
			fin.position = Vector3(side * 0.1, 0, -0.12)
			tail.add_child(fin)
		f.add_child(tail)
		for side2: float in [-1.0, 1.0]:
			var e := MeshInstance3D.new()
			var es := SphereMesh.new()
			es.radius = 0.045
			es.height = 0.09
			es.material = eye
			e.mesh = es
			e.position = Vector3(side2 * 0.22, 0.06, 0.32)
			f.add_child(e)
		if i % 3 == 0:
			var o := OmniLight3D.new()
			o.light_color = Color(1.0, 0.5, 0.3)
			o.light_energy = 1.4
			o.omni_range = 6.0
			f.add_child(o)
		_no_shadow(f)
		add_child(f)
		var a: float = _rng.randf() * TAU
		var r: float = sqrt(_rng.randf()) * 16.0
		_movers.append({"node": f, "kind": "fish", "c": _centre + Vector3(cos(a) * r, _rng.randf_range(4.5, 7.5), sin(a) * r),
			"r": _rng.randf_range(1.5, 4.0), "speed": _rng.randf_range(0.12, 0.25) * (1.0 if i % 2 == 0 else -1.0),
			"phase": _rng.randf() * TAU})


# --- festival flags (by day) ----------------------------------------------------------------------------------------

func _flags() -> void:
	var colours: Array[Color] = [Color("d94f3d"), Color("f2c14e"), Color("3f7cac"), Color("f4f1e8"), Color("5a9e6f")]
	for k: int in 5:
		var a: float = _rng.randf() * TAU
		var from: Vector3 = _centre + Vector3(cos(a) * 11.0, 4.2, sin(a) * 11.0)
		var to: Vector3 = _centre + Vector3(cos(a + PI * 0.7) * 11.0, 4.2, sin(a + PI * 0.7) * 11.0)
		var cord := MeshInstance3D.new()
		var cm := StandardMaterial3D.new()
		cm.albedo_color = Color(0.3, 0.22, 0.15)
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.015
		cyl.bottom_radius = 0.015
		cyl.height = 1.0
		cyl.material = cm
		cord.mesh = cyl
		add_child(cord)
		_stretch(cord, from, to)
		var n: int = int(from.distance_to(to) / 0.7)
		for i: int in n:
			var t: float = (i + 0.5) / n
			var p: Vector3 = from.lerp(to, t) + Vector3(0, -sin(t * PI) * 0.8, 0)  # (it sags)
			var flag := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.36, 0.42, 0.02)
			var m := StandardMaterial3D.new()
			m.albedo_color = colours[(i + k) % colours.size()]
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			pm.material = m
			flag.mesh = pm
			flag.rotation = Vector3(PI, atan2(to.x - from.x, to.z - from.z) + PI * 0.5, 0)
			flag.position = p + Vector3(0, -0.22, 0)
			add_child(flag)
	_no_shadow(self)


# --- kites (by day) -------------------------------------------------------------------------------------------------

func _kites() -> void:
	var faces: Array[Color] = [Color("c8392b"), Color("2e5e8c"), Color("e3a72f")]
	for i: int in 3:
		var a: float = TAU * i / 3.0 + 0.4
		var anchor: Vector3 = _centre + Vector3(cos(a) * 8.0, 0.5, sin(a) * 8.0)
		var kite := Node3D.new()
		var sheet := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.6, 2.0, 0.03)
		var m := StandardMaterial3D.new()
		m.albedo_color = faces[i]
		box.material = m
		sheet.mesh = box
		kite.add_child(sheet)
		var mark := MeshInstance3D.new()  # (a pale round crest in its middle)
		var disc := CylinderMesh.new()
		disc.top_radius = 0.45
		disc.bottom_radius = 0.45
		disc.height = 0.02
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color("f4ecd8")
		disc.material = dm
		mark.mesh = disc
		mark.rotation.x = PI * 0.5
		mark.position.z = 0.02
		kite.add_child(mark)
		for t: int in 4:  # (its tail of paper bows)
			var bow := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.3, 0.12, 0.02)
			bm.material = dm
			bow.mesh = bm
			bow.position = Vector3(0, -1.2 - t * 0.45, 0)
			kite.add_child(bow)
		add_child(kite)
		var line := MeshInstance3D.new()
		var lc := CylinderMesh.new()
		lc.top_radius = 0.01
		lc.bottom_radius = 0.01
		lc.height = 1.0
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color(0.9, 0.88, 0.82)
		lc.material = lm
		line.mesh = lc
		add_child(line)
		var c: Vector3 = anchor + Vector3(cos(a) * 6.0, _rng.randf_range(17.0, 22.0), sin(a) * 6.0)
		kite.position = c
		kite.look_at_from_position(c, _centre + Vector3(0, c.y, 0))
		_movers.append({"node": kite, "kind": "kite", "c": c, "anchor": anchor, "line": line, "phase": _rng.randf() * TAU})
	_no_shadow(self)


# --- river lanterns (tōrō nagashi, by night) ------------------------------------------------------------------------

func _river_lanterns() -> void:
	var terrain: WorldTerrain = market.terrain if market != null else null
	if terrain == null or terrain.rivers.is_empty():
		return
	var pts: PackedVector2Array = terrain.rivers[0]
	if pts.size() < 2:
		return
	var paper := _glow(Color(1.0, 0.9, 0.7), Color(1.0, 0.72, 0.38), 2.4)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.32, 0.2, 0.12)
	for i: int in 18:
		var l := Node3D.new()
		var base := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.42, 0.06, 0.42)
		bm.material = wood
		base.mesh = bm
		l.add_child(base)
		var box := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.32, 0.36, 0.32)
		pm.material = paper
		box.mesh = pm
		box.position.y = 0.21
		l.add_child(box)
		if i % 4 == 0:
			var o := OmniLight3D.new()
			o.light_color = Color(1.0, 0.7, 0.4)
			o.light_energy = 1.2
			o.omni_range = 5.0
			o.position.y = 0.4
			l.add_child(o)
		_no_shadow(l)
		add_child(l)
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

func _birds(count: int, colour: Color, size: float, height: float, radius: float, at: Vector3) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i: int in count:
		var b := Node3D.new()
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.08 * size
		cap.height = 0.5 * size
		cap.material = m
		body.mesh = cap
		body.rotation.x = PI * 0.5
		b.add_child(body)
		var wings := Node3D.new()
		wings.name = "Wings"
		var wm := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(1.4 * size, 0.3 * size, 0.02)
		pm.material = m
		wm.mesh = pm
		wm.rotation.x = -PI * 0.5
		wings.add_child(wm)
		b.add_child(wings)
		_no_shadow(b)
		add_child(b)
		_movers.append({"node": b, "kind": "bird", "c": at + Vector3(_rng.randf_range(-4, 4), height + _rng.randf_range(-2, 3), _rng.randf_range(-4, 4)),
			"r": radius * _rng.randf_range(0.7, 1.2), "speed": _rng.randf_range(0.15, 0.3), "phase": _rng.randf() * TAU,
			"flap": _rng.randf_range(2.0, 4.0) if size < 1.0 else 1.2})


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


# --- helpers --------------------------------------------------------------------------------------------------------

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
