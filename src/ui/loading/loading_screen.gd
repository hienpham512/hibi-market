class_name LoadingScreen
extends CanvasLayer
## D461: the loading screen (a view only) over everything while the game starts: a night sky in the lantern-night
## colours (D74) with a moon, stars and drifting fireflies, the game's name, a string of paper lanterns that light one
## by one as the loading goes (the progress), a thin glowing bar, what is being done, and a tip. When the world is
## ready it fades away onto the title. Everything moves by real time, so after a long build step it carries on
## smoothly. With reduced motion: still lanterns, no drifting, a shorter fade.

signal finished

const LANTERNS: int = 9
## The bar and the lanterns follow the real progress at this speed (per second): smooth, never behind for long.
const FOLLOW: float = 5.0
const FADE_SECONDS: float = 0.7
const TIP_SECONDS: float = 6.5
const TIPS: Array[String] = [
	# (D1233, the owner: "add this to the tips, first"): food stalls cook ahead; dishes can be made now
	"Tip: Food stalls cook their dishes ahead from the ingredients you load. Make dishes now in Priority: they go straight to their stall.",  # i18n
	"Tip: Spirits shop after dusk. They pay well and tip more often.",  # i18n
	"Tip: Tab switches between the farm and the market.",  # i18n
	"Tip: Hold a tool and move over the plots to work them all.",  # i18n
	"Tip: Decorations draw the customers who like them.",  # i18n
	"Tip: Fill a customer's wishes to open new chapters of their story.",  # i18n
	"Tip: Crops grow while you are at the market: helpers keep the farm going.",  # i18n
	"Tip: Q and E turn the camera; the mouse wheel zooms.",  # i18n
	# (D986, the owner: "hiring an order keeper helps: add it to the tips")
	"Tip: Too many orders? Hire a farm helper and make them your Order keeper: they fill orders for you.",  # i18n
]
const SKY_TOP: Color = Color("090c1d")
const SKY_MID: Color = Color("121630")
const SKY_LOW: Color = Color("1f1a34")
const WARM: Color = Color(1.0, 0.66, 0.32)
const CREAM: Color = Color("fff4e0")

var _root: Control
var _sky: _Sky
var _waves: _Waves
var _row: _LanternRow
var _status: Label
var _tip: Label
var _target: float = 0.0
var _shown: float = 0.0
var _tip_index: int = 0
var _tip_since: float = 0.0
var _last_ms: int = 0
var _finishing: bool = false
var _creep_to: float = 0.0
var _creep_seconds: float = 1.0


func _ready() -> void:
	layer = 100  # (over the title, the HUD and the name screen)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP  # (nothing behind it can be clicked while it loads)
	add_child(_root)
	_sky = _Sky.new()
	_sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_sky)
	_waves = _Waves.new()
	_root.add_child(_waves)
	var title: Label = UiStyle.title("HIBI Market", 52, CREAM)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_glow(title, 16, 0.45)
	_center(title, 0.30, 70)
	_root.add_child(title)
	var jp: Label = UiStyle.label("ひびの市", 14, Color("e8c48a"))
	jp.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	jp.visible = GameLanguage.current() == "ja"  # (the Japanese name only in Japanese, as on the title)
	_center(jp, 0.30 + 0.105, 24)
	_root.add_child(jp)
	_row = _LanternRow.new()
	_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_row)
	_status = UiStyle.label("", 11, Color(CREAM, 0.72))
	_center(_status, 0.735, 24)
	_root.add_child(_status)
	_tip = UiStyle.label("", 11, Color(CREAM, 0.62))
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.anchor_left = 0.5
	_tip.anchor_right = 0.5
	_tip.anchor_top = 1.0
	_tip.anchor_bottom = 1.0
	_tip.offset_left = -290
	_tip.offset_right = 290
	_tip.offset_top = -66
	_tip.offset_bottom = -30
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_root.add_child(_tip)
	_tip_index = 0  # (D1233: the first tip first, the food stalls' one; then in turn)
	_tip.text = tr(TIPS[_tip_index])
	_row.reduced = UiMotion.is_reduced()
	_sky.reduced = _row.reduced
	_waves.reduced = _row.reduced
	_last_ms = Time.get_ticks_msec()


## The real progress, 0 to 1 (the lanterns and the bar catch up smoothly).
func set_progress(value: float) -> void:
	_target = maxf(_target, clampf(value, 0.0, 1.0))


## D462: while a step of unknown length runs, the progress creeps toward `to` (about two thirds of the way in
## `seconds`, never quite there), so the bar never sits still; the step's real end sets the progress.
func creep(to: float, seconds: float) -> void:
	_creep_to = clampf(to, 0.0, 1.0)
	_creep_seconds = maxf(seconds, 0.1)


## What is being done now (already translated by the caller).
func set_status(text: String) -> void:
	_status.text = text


## Lights the last lanterns, then fades away; emits finished and frees itself.
func finish() -> void:
	if _finishing:
		return
	_finishing = true
	set_progress(1.0)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE  # (the title answers as soon as it shows)
	await get_tree().create_timer(0.35 if not _row.reduced else 0.1).timeout
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_root, ^"modulate:a", 0.0, FADE_SECONDS if not _row.reduced else 0.3)
	await t.finished
	finished.emit()
	queue_free()


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	var dt: float = minf((now - _last_ms) / 1000.0, 0.5)  # (real time: smooth again after a long build frame)
	_last_ms = now
	if _creep_to > _target:
		_target += (_creep_to - _target) * minf(1.0, dt / _creep_seconds)
	_shown = move_toward(_shown, _target, maxf(dt * FOLLOW * absf(_target - _shown), dt * 0.25))
	_row.progress = _shown
	_row.time = now / 1000.0
	_sky.time = now / 1000.0
	_waves.time = now / 1000.0
	_row.queue_redraw()
	_sky.queue_redraw()
	_tip_since += dt
	if _tip_since > TIP_SECONDS:  # (the next tip, faded through)
		_tip_since = 0.0
		_tip_index = (_tip_index + 1) % TIPS.size()
		var t := create_tween()
		t.tween_property(_tip, ^"modulate:a", 0.0, 0.35)
		t.tween_callback(func() -> void: _tip.text = tr(TIPS[_tip_index]))
		t.tween_property(_tip, ^"modulate:a", 1.0, 0.45)


static func _glow(label: Label, size: int, alpha: float) -> void:
	label.add_theme_color_override(&"font_shadow_color", Color(WARM, alpha))
	label.add_theme_constant_override(&"shadow_offset_x", 0)
	label.add_theme_constant_override(&"shadow_offset_y", 0)
	label.add_theme_constant_override(&"shadow_outline_size", size)


## A label centred across the screen, its top at `top` (a share of the height).
static func _center(label: Label, top: float, height: float) -> void:
	label.anchor_left = 0.0
	label.anchor_right = 1.0
	label.anchor_top = top
	label.anchor_bottom = top
	label.offset_bottom = height
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


## A soft round glow (white in the middle, clear at the edge), tinted when drawn.
static func glow_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.45))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	return tex


## The night behind: the sky's colours, a warm glow low down (the market's lanterns far off), the moon, stars,
## fireflies and a band of seigaiha waves along the bottom.
class _Sky extends Control:
	const WAVE_R: float = 26.0
	const WAVE_BAND: float = 88.0
	var time: float = 0.0
	var reduced: bool = false
	var _glow: GradientTexture2D = LoadingScreen.glow_texture()
	var _stars: Array[Vector3] = []  # x, y (shares of the screen), phase
	var _flies: Array[Vector4] = []  # x, y (shares), phase, speed

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i: int in 46:
			_stars.append(Vector3(rng.randf(), rng.randf() * 0.5, rng.randf() * TAU))
		for i: int in 16:
			_flies.append(Vector4(rng.randf(), 0.45 + rng.randf() * 0.5, rng.randf() * TAU, 0.4 + rng.randf() * 0.6))

	func _draw() -> void:
		var s: Vector2 = size
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, s.y * 0.55), Vector2(0, s.y * 0.55)]),
			PackedColorArray([LoadingScreen.SKY_TOP, LoadingScreen.SKY_TOP, LoadingScreen.SKY_MID, LoadingScreen.SKY_MID]))
		var low: float = s.y - WAVE_BAND - WAVE_R  # (the sky reaches the waves' colour where they begin: no seam)
		draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.55), Vector2(s.x, s.y * 0.55), Vector2(s.x, low), Vector2(0, low)]),
			PackedColorArray([LoadingScreen.SKY_MID, LoadingScreen.SKY_MID, LoadingScreen.SKY_LOW, LoadingScreen.SKY_LOW]))
		draw_rect(Rect2(0, low, s.x, s.y - low), LoadingScreen.SKY_LOW)
		# the warm glow low down, and a softer one behind the lanterns
		draw_texture_rect(_glow, Rect2(s.x * 0.5 - s.x * 0.55, s.y * 0.62, s.x * 1.1, s.y * 0.75), false,
			Color(LoadingScreen.WARM, 0.16))
		draw_texture_rect(_glow, Rect2(s.x * 0.5 - 260, s.y * 0.6 - 90, 520, 180), false, Color(LoadingScreen.WARM, 0.07))
		# stars
		for st: Vector3 in _stars:
			var a: float = 0.25 + 0.35 * (0.5 + 0.5 * sin(time * 1.3 + st.z)) if not reduced else 0.4
			draw_circle(Vector2(st.x * s.x, st.y * s.y), 0.9, Color(1, 0.97, 0.9, a))
		# the moon, high on the right, with its halo
		var moon := Vector2(s.x * 0.83, s.y * 0.17)
		draw_texture_rect(_glow, Rect2(moon - Vector2(90, 90), Vector2(180, 180)), false, Color(1.0, 0.93, 0.78, 0.13))
		draw_circle(moon, 19.0, Color("fbefd2"))
		draw_circle(moon + Vector2(-5, 4), 4.0, Color("efe0bd"))
		draw_circle(moon + Vector2(6, -6), 2.6, Color("efe0bd"))
		draw_circle(moon + Vector2(4, 8), 2.0, Color("efe0bd"))
		_draw_flies(s)

	func _draw_flies(s: Vector2) -> void:
		# fireflies: warm points drifting up and sideways, glowing on and off
		for f: Vector4 in _flies:
			var t: float = 0.0 if reduced else time
			var y: float = fposmod(f.y - t * 0.012 * f.w, 1.0)
			var p := Vector2(fposmod(f.x + 0.02 * sin(t * 0.5 * f.w + f.z), 1.0) * s.x, (0.4 + y * 0.6) * s.y)
			var on: float = clampf(0.5 + 0.5 * sin(t * 1.7 * f.w + f.z * 3.0), 0.0, 1.0)
			var fade: float = clampf(y * 4.0, 0.0, 1.0) * clampf((1.0 - y) * 4.0, 0.0, 1.0)
			draw_texture_rect(_glow, Rect2(p - Vector2(10, 10), Vector2(20, 20)), false, Color(1.0, 0.8, 0.4, 0.5 * on * fade))
			draw_circle(p, 1.3, Color(1.0, 0.93, 0.7, (0.4 + 0.6 * on) * fade))


## Seigaiha (overlapping wave scales) along the bottom, faded into the night at the top: drawn once (hundreds of arcs:
## redrawn each frame they cost a dozen milliseconds) and slid sideways to drift.
class _Waves extends Control:
	const R: float = 26.0
	const BAND: float = 88.0
	var reduced: bool = false
	var time: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fit()
		get_viewport().size_changed.connect(_fit)

	func _fit() -> void:
		var s: Vector2 = get_viewport().get_visible_rect().size
		size = Vector2(s.x + R * 4.0, BAND + R * 2.0)
		position.y = s.y - BAND - R
		queue_redraw()

	func _process(_delta: float) -> void:
		position.x = -R * 2.0 + (0.0 if reduced else -fposmod(time * 6.0, R * 2.0))

	func _draw() -> void:
		var line := Color(1.0, 0.85, 0.6, 0.07)
		var fill: Color = LoadingScreen.SKY_LOW
		var row: int = 0
		var y: float = R
		while y < size.y + R:
			var x: float = (R if row % 2 == 1 else 0.0)
			while x < size.x + R:
				var c := Vector2(x, y)
				draw_circle(c, R, fill)
				for k: int in 3:
					draw_arc(c, R * (1.0 - k * 0.3), PI, TAU, 24, line, 1.0, true)
				x += R * 2.0
			y += R * 0.5
			row += 1
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, R + 40.0), Vector2(0, R + 40.0)]),
			PackedColorArray([fill, fill, Color(fill, 0.0), Color(fill, 0.0)]))


## The string of paper lanterns (chōchin) that light up with the progress, the thin bar under them.
class _LanternRow extends Control:
	var progress: float = 0.0
	var time: float = 0.0
	var reduced: bool = false
	var _lit: Array[float] = []
	var _glow: GradientTexture2D = LoadingScreen.glow_texture()
	var _last: float = 0.0

	func _ready() -> void:
		for i: int in LoadingScreen.LANTERNS:
			_lit.append(0.0)

	func _draw() -> void:
		var dt: float = clampf(time - _last, 0.0, 0.5) if _last > 0.0 else 0.0
		_last = time
		var s: Vector2 = size
		var n: int = LoadingScreen.LANTERNS
		var gap: float = 46.0
		var width: float = gap * (n - 1)
		var x0: float = s.x * 0.5 - width * 0.5
		var base_y: float = s.y * 0.535
		var sag: float = 16.0
		# the rope, sagging between two posts just beyond the end lanterns
		var rope := PackedVector2Array()
		var ends: float = 34.0
		for k: int in 41:
			var u: float = float(k) / 40.0
			var x: float = lerpf(x0 - ends, x0 + width + ends, u)
			rope.append(Vector2(x, _rope_y(x, x0 - ends, x0 + width + ends, base_y, sag)))
		draw_polyline(rope, Color(1.0, 0.88, 0.7, 0.22), 1.2, true)
		draw_circle(rope[0], 2.0, Color(1.0, 0.88, 0.7, 0.35))
		draw_circle(rope[rope.size() - 1], 2.0, Color(1.0, 0.88, 0.7, 0.35))
		for i: int in n:
			var want: float = 1.0 if progress >= (float(i) + 0.6) / float(n) else 0.0
			_lit[i] = move_toward(_lit[i], want, dt * 2.6)
			var x: float = x0 + gap * i
			var at := Vector2(x, _rope_y(x, x0 - ends, x0 + width + ends, base_y, sag))
			var sway: float = 0.0 if reduced else sin(time * 1.1 + i * 0.9) * 0.05
			var flicker: float = 1.0 if reduced else 0.9 + 0.1 * sin(time * 7.3 + i * 1.7) * sin(time * 2.9 + i)
			_draw_lantern(at, sway, _lit[i] * flicker)
		# the bar
		var bar_w: float = width + 20.0
		var bar := Rect2(s.x * 0.5 - bar_w * 0.5, base_y + sag + 60.0, bar_w, 3.0)
		draw_rect(bar, Color(1.0, 0.9, 0.75, 0.1))
		var fill := Rect2(bar.position, Vector2(bar.size.x * progress, bar.size.y))
		if fill.size.x > 0.5:
			draw_texture_rect(_glow, Rect2(fill.end.x - 18, fill.position.y - 16, 36, 35), false, Color(LoadingScreen.WARM, 0.55))
			draw_rect(Rect2(fill.position - Vector2(0, 2), fill.size + Vector2(0, 4)), Color(LoadingScreen.WARM, 0.18))
			draw_rect(fill, Color("f6b45e"))

	func _rope_y(x: float, a: float, b: float, y: float, sag: float) -> float:
		var u: float = (x - a) / (b - a) * 2.0 - 1.0
		return y + sag * (1.0 - u * u)

	## One chōchin hanging from `at`: a cord, a black cap, a round ribbed paper body (dark until lit, then warm and
	## glowing), a bottom cap and a small red tassel.
	func _draw_lantern(at: Vector2, sway: float, lit: float) -> void:
		draw_set_transform(at, sway, Vector2.ONE)
		var body_c := Vector2(0, 25)
		var rx: float = 11.5
		var ry: float = 13.0
		if lit > 0.01:
			draw_texture_rect(_glow, Rect2(body_c - Vector2(44, 44), Vector2(88, 88)), false, Color(LoadingScreen.WARM, 0.5 * lit))
		draw_line(Vector2(0, 0), Vector2(0, 9), Color(0.05, 0.05, 0.08, 0.9), 1.0, true)
		var cap := Color("1b140f")
		draw_rect(Rect2(-6.5, 9, 13, 4), cap)
		var dark := Color("2a2f52")
		var dark_edge := Color("3a3f66")
		var warm_out := Color("d8662a")
		var warm_mid := Color("f39a3e")
		var warm_in := Color("ffd890")
		_ellipse(body_c, rx, ry, dark_edge.lerp(warm_out, lit))
		_ellipse(body_c, rx - 1.6, ry - 1.4, dark.lerp(warm_mid, lit))
		_ellipse(body_c + Vector2(0, 1), rx * 0.55, ry * 0.55, dark.lerp(warm_in, lit * 0.9))
		# the ribs: thin bowed lines across the paper
		var rib := Color(0.0, 0.0, 0.0, 0.2).lerp(Color(0.5, 0.2, 0.05, 0.35), lit)
		if lit < 0.5:
			rib = Color(1.0, 1.0, 1.0, 0.07).lerp(rib, lit * 2.0)
		for k: float in [-9.0, -4.5, 0.0, 4.5, 9.0]:
			var hw: float = rx * sqrt(maxf(0.0, 1.0 - pow(k / ry, 2.0))) - 0.8
			var pts := PackedVector2Array()
			for j: int in 7:
				var u: float = lerpf(-1.0, 1.0, j / 6.0)
				pts.append(body_c + Vector2(u * hw, k + 1.3 * (1.0 - u * u)))
			draw_polyline(pts, rib, 1.0, true)
		draw_rect(Rect2(-5.5, body_c.y + ry - 1.0, 11, 3.5), cap)
		draw_line(Vector2(0, body_c.y + ry + 2.5), Vector2(0, body_c.y + ry + 9.0),
			Color("8a3a2a").lerp(Color("e0503a"), lit), 2.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _ellipse(c: Vector2, rx: float, ry: float, color: Color) -> void:
		var pts := PackedVector2Array()
		for k: int in 28:
			var a: float = TAU * k / 28.0
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, color)
