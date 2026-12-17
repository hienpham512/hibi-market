class_name MapLife
extends Control
## D787 (the owner: "add some animation to the painting, the same kind of drawing"): the painted map breathes, drawn in
## its own brush: soft mist wisps drifting across the mountains, little ink waves forming and fading on the sea, light
## glints running down the river, and now and then a flock of ink birds gliding across. Positions are shares of the
## map (its painting: tools/paint/paint_ezu_map.py). Laid over the map, under the pins; never takes a click.

const INK: Color = Color(0.16, 0.14, 0.13)
const MIST: Color = Color(0.98, 0.96, 0.9)
## The river's course (as painted), for its glints.
const RIVER: Array[Vector2] = [Vector2(0.64, 0.28), Vector2(0.58, 0.36), Vector2(0.52, 0.44), Vector2(0.5, 0.52), Vector2(0.56, 0.6),
	Vector2(0.64, 0.66), Vector2(0.72, 0.7), Vector2(0.78, 0.74)]

var _t: float = 0.0
var _wisps: Array = []    # [{p: Vector2 (share), v: float, s: Vector2 (share), a: float}]
var _waves: Array = []    # [{p: Vector2, age: float, life: float, r: float}]
var _birds: Array = []    # [{p: Vector2, v: Vector2, flap: float}]
var _next_birds: float = 3.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	for k: int in 7:
		_wisps.append({"p": Vector2(_rng.randf(), _rng.randf_range(0.16, 0.34)), "v": _rng.randf_range(0.006, 0.014),
			"s": Vector2(_rng.randf_range(0.12, 0.22), _rng.randf_range(0.025, 0.045)), "a": _rng.randf_range(0.18, 0.32)})
	for k: int in 14:
		_waves.append(_new_wave(true))


func _new_wave(any_age: bool) -> Dictionary:
	# (somewhere on the sea: the lower right, beyond the coast)
	var p := Vector2(_rng.randf_range(0.66, 0.98), _rng.randf_range(0.66, 0.97))
	while p.x + p.y < 1.45:
		p = Vector2(_rng.randf_range(0.66, 0.98), _rng.randf_range(0.66, 0.97))
	var life: float = _rng.randf_range(2.2, 3.6)
	return {"p": p, "age": _rng.randf() * life if any_age else 0.0, "life": life, "r": _rng.randf_range(0.007, 0.013)}


func _process(delta: float) -> void:
	_t += delta
	for w: Dictionary in _wisps:
		w.p = Vector2(fposmod(float(w.p.x) + float(w.v) * delta + 0.3, 1.6) - 0.3, w.p.y)
	for i: int in _waves.size():
		var wv: Dictionary = _waves[i]
		wv.age = float(wv.age) + delta
		if float(wv.age) > float(wv.life):
			_waves[i] = _new_wave(false)
	_next_birds -= delta
	if _next_birds <= 0.0 and _birds.is_empty():
		_next_birds = _rng.randf_range(9.0, 16.0)
		var y: float = _rng.randf_range(0.18, 0.5)
		for k: int in _rng.randi_range(4, 7):
			_birds.append({"p": Vector2(-0.04 - k * 0.02 - _rng.randf() * 0.02, y + _rng.randf_range(-0.03, 0.03) + absf(k - 3) * 0.008),
				"v": Vector2(_rng.randf_range(0.05, 0.065), _rng.randf_range(-0.006, 0.004)), "flap": _rng.randf() * TAU})
	for b: Dictionary in _birds:
		b.p = (b.p as Vector2) + (b.v as Vector2) * delta
		b.flap = float(b.flap) + delta * 7.0
	_birds = _birds.filter(func(b: Dictionary) -> bool: return (b.p as Vector2).x < 1.06)
	queue_redraw()


func _at(share: Vector2) -> Vector2:
	return share * size


func _draw() -> void:
	# mist: soft wisps drifting across the mountains (layered circles, faint at the edges)
	for w: Dictionary in _wisps:
		var c: Vector2 = _at(w.p)
		var s: Vector2 = (w.s as Vector2) * size
		for k: int in 6:
			var off := Vector2((k - 2.5) * s.x * 0.16, sin(_t * 0.3 + k) * s.y * 0.12)
			draw_circle(c + off, s.y * (0.9 + 0.25 * sin(k * 1.7)), Color(MIST, float(w.a) * 0.32))
	# the sea: little ink waves (a gentle arc) forming and fading
	for wv: Dictionary in _waves:
		var f: float = float(wv.age) / float(wv.life)
		var alpha: float = sin(f * PI) * 0.5
		var c2: Vector2 = _at(wv.p)
		var r: float = float(wv.r) * size.x * (0.8 + f * 0.4)
		var pts := PackedVector2Array()
		for k: int in 9:
			var a: float = lerpf(0.25, PI - 0.25, k / 8.0)
			pts.append(c2 + Vector2(cos(a) * r, -sin(a) * r * 0.45))
		draw_polyline(pts, Color(0.2, 0.32, 0.36, alpha), 1.6, true)
	# the river: glints running down it
	for g: int in 5:
		var u: float = fposmod(_t * 0.05 + g / 5.0, 1.0)
		var seg: float = u * (RIVER.size() - 1)
		var i: int = int(seg)
		var p: Vector2 = RIVER[i].lerp(RIVER[mini(i + 1, RIVER.size() - 1)], seg - i)
		var tw: float = 0.5 + 0.5 * sin(_t * 3.0 + g * 1.3)
		draw_circle(_at(p), 2.2, Color(1, 1, 0.95, 0.55 * tw))
		draw_line(_at(p) - Vector2(5, 0), _at(p) + Vector2(5, 0), Color(1, 1, 0.95, 0.35 * tw), 1.0, true)
	# birds: ink strokes, wings beating
	for b: Dictionary in _birds:
		var c3: Vector2 = _at(b.p)
		var span: float = size.x * 0.009
		var lift: float = sin(float(b.flap)) * span * 0.55
		draw_polyline(PackedVector2Array([c3 + Vector2(-span, -lift), c3 + Vector2(-span * 0.35, -span * 0.15), c3,
			c3 + Vector2(span * 0.35, -span * 0.15), c3 + Vector2(span, -lift)]), Color(INK, 0.75), 1.8, true)
