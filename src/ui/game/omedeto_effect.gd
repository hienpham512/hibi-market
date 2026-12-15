class_name OmedetoEffect
extends Control
## D770 (the owner: "the celebration effect is copied from Hibi Town: make our own, Japanese style"): drawn, not copied
## art. Behind a reward: a soft gold glow that breathes, a ring spreading out now and then like a temple bell's sound,
## sakura petals drifting down the whole screen, turning and swaying; at `level` 2 (a grand reward) small hanabi bursts
## of gold and pink sparks too. `level` 0 (a plain reward): the glow and a few petals; 1: more petals and the ring.

const PETAL_PINKS: Array[Color] = [Color(1.0, 0.80, 0.86), Color(1.0, 0.90, 0.93), Color(0.98, 0.70, 0.80), Color(1.0, 0.96, 0.97)]
const GOLD: Color = Color(1.0, 0.82, 0.48)

var level: int = 0
var colour: Color = GOLD
var centre_at: Vector2 = Vector2(-1, -1)  # (the glow's centre; -1: the middle of the screen)

var _t: float = 0.0
var _petals: Array = []   # [{p: Vector2, v: Vector2, a: angle, s: spin, size, c: Color, w: sway phase}]
var _bursts: Array = []   # [{p: Vector2, t: age, c: Color}]
var _next_burst: float = 0.4
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_rng.randomize()
	var n: int = [14, 30, 48][clampi(level, 0, 2)]
	for i: int in n:
		_petals.append(_new_petal(true))


func _view() -> Vector2:
	return size if size.x > 0 else get_viewport_rect().size


func _new_petal(anywhere: bool) -> Dictionary:
	var v: Vector2 = _view()
	return {"p": Vector2(_rng.randf_range(-40, v.x + 40), _rng.randf_range(-v.y, v.y) if anywhere else _rng.randf_range(-60, -10)),
		"v": Vector2(_rng.randf_range(10, 40), _rng.randf_range(35, 80)), "a": _rng.randf() * TAU, "s": _rng.randf_range(-2.4, 2.4),
		"size": _rng.randf_range(6.0, 11.0), "c": PETAL_PINKS[_rng.randi() % PETAL_PINKS.size()], "w": _rng.randf() * TAU}


func _process(delta: float) -> void:
	_t += delta
	var v: Vector2 = _view()
	for i: int in _petals.size():
		var pt: Dictionary = _petals[i]
		pt.p += Vector2(pt.v.x + sin(_t * 1.4 + float(pt.w)) * 22.0, pt.v.y) * delta
		pt.a = float(pt.a) + float(pt.s) * delta
		if pt.p.y > v.y + 30 or pt.p.x > v.x + 60:
			_petals[i] = _new_petal(false)
	if level >= 2:
		_next_burst -= delta
		if _next_burst <= 0.0:
			_next_burst = _rng.randf_range(0.7, 1.3)
			var c: Vector2 = _centre()
			var at := Vector2(_rng.randf_range(0.12, 0.88) * v.x, _rng.randf_range(0.1, 0.45) * v.y)
			if at.distance_to(c) < 240.0:  # (beside the card, never behind its words)
				at.x = c.x + (300.0 if at.x >= c.x else -300.0)
			_bursts.append({"p": at, "t": 0.0, "c": GOLD if _rng.randf() < 0.6 else Color(1.0, 0.62, 0.86)})
	for b: Dictionary in _bursts:
		b.t = float(b.t) + delta
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return float(b.t) < 1.4)
	queue_redraw()


func _centre() -> Vector2:
	return centre_at if centre_at.x >= 0 else _view() * 0.5


func _draw() -> void:
	var c: Vector2 = _centre()
	# the glow: a soft gold sun behind the card, breathing
	var breathe: float = 1.0 + 0.05 * sin(_t * 1.6)
	for k: int in 8:
		var r: float = (120.0 + k * 34.0) * breathe
		draw_circle(c, r, Color(colour, 0.05 * (1.0 - k / 8.0)))
	# the temple bell's ring: spreading out and fading, every 2.4 s
	if level >= 1:
		var ring: float = fmod(_t, 2.4) / 2.4
		draw_arc(c, 150.0 + ring * 330.0, 0, TAU, 96, Color(colour, 0.35 * (1.0 - ring)), 3.0 * (1.0 - ring) + 1.0, true)
	# hanabi: sparks flying out and falling, with a short trail each
	for b: Dictionary in _bursts:
		var age: float = float(b.t)
		var fade: float = clampf(1.0 - age / 1.4, 0.0, 1.0)
		for i: int in 18:
			var ang: float = TAU * i / 18.0
			var dir := Vector2(cos(ang), sin(ang))
			var reach: float = 70.0 * (1.0 - pow(1.0 - minf(age / 0.9, 1.0), 3.0))
			var tip: Vector2 = b.p + dir * reach + Vector2(0, 18.0 * age * age)
			draw_line(tip - dir * 10.0 * fade, tip, Color(b.c, 0.9 * fade), 2.0, true)
			draw_circle(tip, 2.0 * fade + 0.5, Color(Color.WHITE, 0.8 * fade))
	# sakura petals: five-sided, notched at the tip, turning as they fall
	for pt: Dictionary in _petals:
		_petal(pt.p, float(pt.a), float(pt.size), pt.c)


func _petal(at: Vector2, angle: float, s: float, c: Color) -> void:
	var pts := PackedVector2Array([Vector2(-s * 0.2, -s), Vector2(0, -s * 0.76), Vector2(s * 0.2, -s),  # (the notch at the tip)
		Vector2(s * 0.55, -s * 0.35), Vector2(s * 0.45, s * 0.6), Vector2(0, s * 0.9), Vector2(-s * 0.45, s * 0.6), Vector2(-s * 0.55, -s * 0.35)])
	var turned := PackedVector2Array()
	var squash: float = 0.55 + 0.45 * absf(sin(angle * 0.7))  # (turning over as it falls)
	for p: Vector2 in pts:
		turned.append(at + Vector2(p.x * squash, p.y).rotated(angle))
	draw_colored_polygon(turned, Color(c, 0.9))
	draw_line(at + Vector2(0, -s * 0.4).rotated(angle), at + Vector2(0, s * 0.5).rotated(angle), Color(c.darkened(0.15), 0.5), 1.0, true)
