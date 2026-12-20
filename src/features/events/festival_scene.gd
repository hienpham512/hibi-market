class_name FestivalScene
extends Node3D
## D1310 (polish-05 §6, D1303's scene): the Lantern Festival night at the market (a view only; the rules and the reward
## are GiantRules'). Paper sky lanterns rise from the market's middle, sway and fade high up, new ones always rising;
## a few warm lights among them. Two of the giant spirits come in peace: they stroll a slow loop round the town's edge,
## no meter, no smashing, nobody running. Added by GiantEvent while the festival is on and the player is at the market;
## freed when it ends.

const LANTERNS: int = 40
const LIGHTS: int = 5             # (a few real lights: the rest glow by their own colour)
const SPREAD: float = 14.0        # (metres round the middle they rise from)
const TOP: float = 34.0           # (where they fade out)
const GIANT_SIZE: float = 2.0     # (as GiantEvent.SIZE)
const STROLLERS: Array[String] = ["daidarabotchi", "mikoshi_nyudo", "yuki_nyudo", "ogama"]

var market: MarketBase
var day: int = 0                  # (the night's day: picks which giants stroll)

var _lanterns: Array[Dictionary] = []   # {node, speed, phase, sway}
var _centre: Vector3 = Vector3.ZERO
var _time: float = 0.0
var _giants: Array[Node3D] = []


func _ready() -> void:
	_centre = _middle()
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(1.0, 0.62, 0.28)
	paper.emission_enabled = true
	paper.emission = Color(1.0, 0.55, 0.18)
	paper.emission_energy_multiplier = 2.6
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.24
	mesh.bottom_radius = 0.17
	mesh.height = 0.46
	mesh.radial_segments = 10
	mesh.rings = 1
	mesh.material = paper
	var rim := StandardMaterial3D.new()  # (the dark frame ring at its foot)
	rim.albedo_color = Color(0.25, 0.14, 0.08)
	var foot := TorusMesh.new()
	foot.inner_radius = 0.15
	foot.outer_radius = 0.19
	foot.material = rim
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 7919 + 17
	for i: int in LANTERNS:
		var l := MeshInstance3D.new()
		l.mesh = mesh
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var f := MeshInstance3D.new()
		f.mesh = foot
		f.position = Vector3(0, -0.23, 0)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.add_child(f)
		if i < LIGHTS:
			var o := OmniLight3D.new()
			o.light_color = Color(1.0, 0.66, 0.32)
			o.light_energy = 1.6
			o.omni_range = 7.0
			o.shadow_enabled = false
			l.add_child(o)
		add_child(l)
		var e: Dictionary = {"node": l, "speed": rng.randf_range(0.55, 1.05), "phase": rng.randf() * TAU,
			"sway": rng.randf_range(0.25, 0.7)}
		_place(e, rng, rng.randf() * TOP)  # (the first ones already on their way up)
		_lanterns.append(e)
	_strollers(rng)


func _process(delta: float) -> void:
	_time += delta
	var rng := RandomNumberGenerator.new()
	for e: Dictionary in _lanterns:
		var l := e.node as MeshInstance3D
		if not is_instance_valid(l):
			continue
		var p: Vector3 = l.position
		p.y += float(e.speed) * delta
		var base: Vector3 = e.base
		p.x = base.x + sin(_time * 0.4 + float(e.phase)) * float(e.sway) + p.y * 0.08  # (a soft breeze, drifting)
		p.z = base.z + cos(_time * 0.33 + float(e.phase)) * float(e.sway)
		l.position = p
		l.rotation.y += delta * 0.2
		var fade: float = clampf((TOP - p.y) / 6.0, 0.0, 1.0) * clampf(p.y / 1.5, 0.0, 1.0)
		l.scale = Vector3.ONE * maxf(0.05, fade)
		if p.y >= TOP:
			rng.randomize()
			_place(e, rng, 0.0)


func _place(e: Dictionary, rng: RandomNumberGenerator, height: float) -> void:
	var a: float = rng.randf() * TAU
	var r: float = sqrt(rng.randf()) * SPREAD
	var base := _centre + Vector3(cos(a) * r, 0.0, sin(a) * r)
	e["base"] = base
	(e.node as Node3D).position = base + Vector3(0, 1.2 + height, 0)


## Two of the giants, by the night, on a slow loop of street points round the town's edge.
func _strollers(rng: RandomNumberGenerator) -> void:
	if market == null or market.layout == null:
		return
	var ring: Array[Vector2] = []
	for w: Vector2 in market.layout.walk_points:
		var d: float = w.distance_to(Vector2(_centre.x, _centre.z))
		if d > 16.0 and d < 40.0:
			ring.append(w)
	if ring.size() < 4:
		return
	ring.sort_custom(func(a: Vector2, b: Vector2) -> bool:  # (round the middle, in order)
		return (a - Vector2(_centre.x, _centre.z)).angle() < (b - Vector2(_centre.x, _centre.z)).angle())
	var loop := PackedVector3Array()
	var step: int = maxi(1, ring.size() / 8)
	for i: int in range(0, ring.size(), step):
		loop.append(Vector3(ring[i].x, 0, ring[i].y))
	for k: int in 2:
		var g: GiantData = GiantRules.giant_of(STROLLERS[(day + k * 2) % STROLLERS.size()])
		if g == null:
			continue
		var cast := load("res://data/characters/%s.tres" % String(g.character)) as CastCharacterData
		if cast == null:
			continue
		var c := MarketCharacter.new()
		c.name = "FestivalGiant_%s" % g.id
		c.model_scene = cast.model
		c.colour_texture = cast.colour_texture
		c.model_scale = GIANT_SIZE
		c.lighting = market.lighting
		c.walk_speed = cast.walk_speed_m_s * sqrt(GIANT_SIZE)
		c.pace = MarketCharacter.WALK_PACE * g.pace * 0.6  # (a stroll)
		c.pause_seconds = 3.0  # (it stops to look at the lanterns)
		c.still_face = cast.still_face
		c.shadow_size = 0.42 * cast.height_m * GIANT_SIZE
		c.float_height = g.float_m
		var start: int = (k * loop.size()) / 2
		var mine := PackedVector3Array()
		for i: int in loop.size():
			mine.append(loop[(start + i) % loop.size()])
		c.position = mine[0]
		add_child(c)
		if not cast.effects.is_empty():
			c.add_child(SpiritEffects.from_data(cast))
		c.walk(mine, true)
		_giants.append(c)
	rng.randomize()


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
