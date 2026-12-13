class_name LandMap
extends Control
## D229: the land office's map: the market's land plots seen from above (MarketGrid.PLOTS), each marked by state;
## clicking a plot selects it (`picked`).
## Polish-03 #27 (the owner: "a proper redesign that fits the game's art: painted map, Japanese-styled frame, clear
## owned / for rent / price markers; the current UI looks cheap"): the market's own picture from above, painted
## (PAINT: brighter whatever the hour, warm washi tones, inked edges, paper grain, a soft vignette), in a lacquered
## frame with brass corners and scroll rods; each plot inked by state: yours (a green wash, a solid edge and a
## vermilion seal), for rent now (a dashed gold edge and a wooden price tag with the coins and the day's rent), not yet
## (greyed, dashed, the Town level it opens at); its name on a cream paper slip; the chosen one ringed in vermilion.
## A compass in a corner and a legend under the map.

signal picked(plot: String)

var game: GameState
var selected: String = ""
var names: Dictionary = {}
## The market from above (GamePlay renders it once when the office opens), covering `photo_rect` (world x, z).
## Without one, washi paper with the water drawn on it.
var photo: Texture2D = null:
	set(value):
		photo = value
		if _photo_rect_node != null:
			_photo_rect_node.texture = value
			_set_gain()
var photo_rect: Rect2 = Rect2()
## D455 (the owner 13 Dec: "the land office's map needs a button to hide the squares and show just the nature"):
## false: the plots' squares, names and legend are not drawn.
var show_plots: bool = true
var _area: Rect2
var _photo_rect_node: TextureRect

const FRAME: float = 16.0
const LEGEND_H: float = 30.0
const LACQUER := Color(0.20, 0.11, 0.08)
const GOLD := Color(0.86, 0.66, 0.30)
const INK := Color(0.20, 0.13, 0.08)
const SLIP := Color(0.98, 0.94, 0.84)
const VERMILION := Color(0.85, 0.27, 0.18)
const YOURS := Color(0.42, 0.70, 0.38)
const RENTED := Color(0.94, 0.64, 0.26)
const FOR_RENT := Color(0.96, 0.78, 0.34)
const LATER := Color(0.55, 0.55, 0.58)
const _WORDS: Array = ["Yours", "For sale", "Opens later"]  # i18n

## The market's picture as a painted map (a canvas shader on the photo).
const PAINT: String = """
shader_type canvas_item;
uniform float gain = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec3 c = texture(TEXTURE, UV).rgb;
	c = c * gain;                                          // the same brightness at any hour
	c = pow(clamp(c, 0.0, 1.0), vec3(0.85));
	float g = lum(c);
	c = mix(vec3(g), c, 1.12);                             // a little more colour
	c = mix(c, c * vec3(1.06, 1.0, 0.86), 0.45);           // warm washi tones
	c = mix(c, floor(c * 9.0 + 0.5) / 9.0, 0.3);           // flatter, painted
	float gx = lum(texture(TEXTURE, UV + vec2(px.x, 0.0)).rgb) - lum(texture(TEXTURE, UV - vec2(px.x, 0.0)).rgb);
	float gy = lum(texture(TEXTURE, UV + vec2(0.0, px.y)).rgb) - lum(texture(TEXTURE, UV - vec2(0.0, px.y)).rgb);
	float edge = clamp(length(vec2(gx, gy)) * 3.0, 0.0, 1.0);
	c = mix(c, c * vec3(0.42, 0.34, 0.28), edge * 0.45);  // inked edges
	float grain = hash(floor(UV / px * 0.5)) * 0.08 - 0.04;
	c += grain;
	float v = smoothstep(0.35, 0.75, distance(UV, vec2(0.5)));
	c = mix(c, vec3(0.55, 0.42, 0.30), v * 0.45);          // an old map's darker edges
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
"""


func _ready() -> void:
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(520, 300)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_area = area()
	_photo_rect_node = TextureRect.new()
	_photo_rect_node.name = "Photo"
	_photo_rect_node.show_behind_parent = true
	_photo_rect_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo_rect_node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo_rect_node.stretch_mode = TextureRect.STRETCH_SCALE
	var sh := Shader.new()
	sh.code = PAINT
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_photo_rect_node.material = mat
	_photo_rect_node.texture = photo
	add_child(_photo_rect_node)
	_set_gain()
	resized.connect(_place_photo)
	_place_photo()


## The size that fits the market's map at this height, with its frame and legend (no empty bands at its sides).
static func size_for(height: float) -> Vector2:
	var a: Rect2 = area()
	var inner_h: float = height - FRAME * 2.0 - LEGEND_H
	return Vector2(inner_h * a.size.x / a.size.y + FRAME * 2.0, height)


## How much the picture is brightened: its average brightness brought to a daylight level (a dawn or night photo too).
func _set_gain() -> void:
	if photo == null or _photo_rect_node == null:
		return
	if photo is ViewportTexture:  # (polish-04 #32: the live market: brightened a little, not measured every frame)
		(_photo_rect_node.material as ShaderMaterial).set_shader_parameter(&"gain", 1.25)
		return
	var img: Image = photo.get_image()
	if img == null or img.is_empty():
		return
	var total: float = 0.0
	for y: int in 16:
		for x: int in 16:
			total += img.get_pixel(int((x + 0.5) * img.get_width() / 16.0), int((y + 0.5) * img.get_height() / 16.0)).get_luminance()
	var avg: float = maxf(total / 256.0, 0.03)
	(_photo_rect_node.material as ShaderMaterial).set_shader_parameter(&"gain", clampf(0.45 / avg, 1.0, 4.0))


## The world rect the map shows: every plot, with a little margin.
static func area() -> Rect2:
	var out := Rect2()
	var first := true
	for id: String in MarketGrid.PLOTS:
		var r: Rect2 = MarketGrid.PLOTS[id][0]
		out = r if first else out.merge(r)
		first = false
	return out.grow(6.0)


## The map's own rectangle (inside the frame, above the legend).
func _inner() -> Rect2:
	return Rect2(Vector2(FRAME, FRAME), size - Vector2(FRAME * 2.0, FRAME * 2.0 + LEGEND_H))


func _to_map(p: Vector2) -> Vector2:
	var inner: Rect2 = _inner()
	var s: float = minf(inner.size.x / _area.size.x, inner.size.y / _area.size.y)
	var off: Vector2 = inner.position + (inner.size - _area.size * s) * 0.5
	return off + (p - _area.position) * s


func _plot_rect(id: String) -> Rect2:
	var r: Rect2 = MarketGrid.PLOTS[id][0]
	var a: Vector2 = _to_map(r.position)
	var b: Vector2 = _to_map(r.end)
	return Rect2(a, b - a).grow(-2.0)


func _place_photo() -> void:
	if _photo_rect_node == null:
		return
	var rect: Rect2 = photo_rect if photo_rect.has_area() else _area
	var a: Vector2 = _to_map(rect.position)
	var b: Vector2 = _to_map(rect.end)
	var inner: Rect2 = _inner()
	a = a.clamp(inner.position, inner.end)
	b = b.clamp(inner.position, inner.end)
	_photo_rect_node.position = a
	_photo_rect_node.size = b - a
	_photo_rect_node.visible = photo != null
	queue_redraw()


func _state(id: String) -> String:
	var spec: Array = MarketGrid.PLOTS[id]
	if game == null:
		return "later"
	if game.rented.has(id):
		return "rented"
	if game.land_plots.has(id):
		return "yours"
	return "for_rent" if game.level >= int(spec[2]) else "later"


func _draw() -> void:
	var inner: Rect2 = _inner()
	if photo == null:
		_draw_paper(inner)
	if show_plots:
		for id: String in MarketGrid.PLOTS:
			_draw_plot(id)
	_draw_compass(inner)
	_draw_frame(inner)
	if show_plots:
		_draw_legend()


## Without the market's picture: washi paper, the water in soft blue (D257's painted map).
func _draw_paper(inner: Rect2) -> void:
	draw_rect(inner, Color(0.93, 0.88, 0.76), true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in 90:
		var p := Vector2(rng.randf_range(inner.position.x, inner.end.x), rng.randf_range(inner.position.y, inner.end.y))
		draw_line(p, p + Vector2(rng.randf_range(4, 14), rng.randf_range(-2, 2)), Color(0.80, 0.74, 0.60, 0.35), 1.0)
	var water := Color(0.52, 0.70, 0.80, 0.85)
	draw_rect(Rect2(_to_map(Vector2(-60, -66)), _to_map(Vector2(60, -60)) - _to_map(Vector2(-60, -66))), water, true)
	draw_rect(Rect2(_to_map(Vector2(-2, -60)), _to_map(Vector2(2, 10)) - _to_map(Vector2(-2, -60))), water, true)
	draw_rect(Rect2(_to_map(Vector2(-60, 4)), _to_map(Vector2(90, 10)) - _to_map(Vector2(-60, 4))), Color(0.42, 0.62, 0.76, 0.85), true)


func _dashed_rect(r: Rect2, colour: Color, width: float) -> void:
	var pts: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i: int in 4:
		draw_dashed_line(pts[i], pts[i + 1], colour, width, 9.0)


func _draw_plot(id: String) -> void:
	var spec: Array = MarketGrid.PLOTS[id]
	var r: Rect2 = _plot_rect(id)
	var state: String = _state(id)
	var font: Font = UiStyle.BODY_FONT
	match state:
		"yours":
			draw_rect(r, Color(YOURS, 0.16), true)
			draw_rect(r, Color(YOURS.darkened(0.1), 0.95), false, 3.0)
		"rented":
			draw_rect(r, Color(RENTED, 0.18), true)
			draw_rect(r, Color(RENTED, 0.95), false, 3.0)
		"for_rent":
			draw_rect(r, Color(FOR_RENT, 0.12), true)
			_dashed_rect(r, Color(INK, 0.55), 4.0)
			_dashed_rect(r, FOR_RENT, 2.0)
		_:
			draw_rect(r, Color(0.30, 0.30, 0.34, 0.45), true)
			_dashed_rect(r, Color(LATER.lightened(0.3), 0.9), 2.0)
	if id == selected:
		draw_rect(r.grow(3.0), VERMILION, false, 3.0)
		draw_rect(r.grow(6.5), Color(VERMILION, 0.45), false, 1.5)
	# the name on a cream paper slip, a small seal of its state's colour at its left
	var label: String = String(names.get(id, id))
	var thin: bool = r.size.y < 52.0  # (a thin plot: its marker goes beside its name, inside it)
	var room_w: float = r.size.x - (86.0 if thin else 8.0)
	var fs: int = 13
	while fs > 10 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room_w - 22:
		fs -= 1
	# (polish-04: a long name on a narrow plot is never cut: its slip reaches past the plot's edge, over the map)
	var slip_w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 30
	var slip := Rect2(r.position + Vector2(4, 4), Vector2(slip_w, fs + 9))
	draw_rect(Rect2(slip.position + Vector2(2, 2), slip.size), Color(0, 0, 0, 0.28), true)
	draw_rect(slip, SLIP, true)
	draw_rect(slip, Color(INK, 0.35), false, 1.0)
	var dot: Color = {"yours": YOURS, "rented": RENTED, "for_rent": FOR_RENT}.get(state, LATER)
	draw_circle(slip.position + Vector2(10, slip.size.y * 0.5), 4.0, dot)
	draw_string(font, slip.position + Vector2(18, 3 + fs), label, HORIZONTAL_ALIGNMENT_LEFT, slip.size.x - 20, fs, INK)
	# its marker: a seal when it is yours, a wooden price tag when it is for rent, the level when not yet; on a thin
	# plot beside its name slip, else in its middle
	var centre := Vector2(r.get_center().x, maxf(r.get_center().y + 6.0, slip.end.y + 22.0))
	if thin:
		centre = Vector2(slip.end.x + 42.0, slip.get_center().y + 4.0)
	elif centre.y + 22.0 > r.end.y:  # (just under its slip)
		centre.y = slip.end.y + 20.0
	var inner: Rect2 = _inner()
	centre.x = clampf(centre.x, inner.position.x + 44.0, inner.end.x - 44.0)
	match state:
		"yours", "rented":
			var c: Color = VERMILION if state == "yours" else RENTED.darkened(0.15)
			draw_circle(centre, 14.0, Color(c, 0.92))
			draw_arc(centre, 11.5, 0, TAU, 28, Color(SLIP, 0.85), 1.5)
			var icon: Texture2D = Icons.line_texture("home")
			if icon != null:
				draw_texture_rect(icon, Rect2(centre - Vector2(8, 8), Vector2(16, 16)), false, SLIP)
			var word: String = tr("Yours") if state == "yours" else tr("Rented")
			var ws: Vector2 = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
			draw_string_outline(font, centre + Vector2(-ws.x * 0.5, 29), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 5, Color(0.10, 0.06, 0.04, 0.85))
			draw_string(font, centre + Vector2(-ws.x * 0.5, 29), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, SLIP)
		"for_rent":
			_price_tag(centre, int(spec[1]), LandRent.daily(id), r.size.x - 10.0)
		_:
			var lv: String = tr("Level %d") % int(spec[2])
			var star: Texture2D = Icons.best("star")
			var ls: Vector2 = font.get_string_size(lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
			var pill := Rect2(centre - Vector2(ls.x * 0.5 + 14, 10), Vector2(ls.x + 26, 20))
			draw_rect(pill, Color(0.12, 0.12, 0.16, 0.78), true)
			if star != null:
				draw_texture_rect(star, Rect2(pill.position + Vector2(3, 3), Vector2(14, 14)), false)
			draw_string(font, pill.position + Vector2(19, 14), lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.92, 0.90, 0.86))


## A wooden ema-shaped tag on a cord with the price to buy (the day's rent is on the Rent button beside the map).
func _price_tag(at: Vector2, price: int, _rent: int, room: float) -> void:
	var font: Font = UiStyle.BODY_FONT
	var top: String = Money.t("%d銭") % price
	var w: float = minf(font.get_string_size(top, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 16, maxf(room, 50.0))
	var body := Rect2(at - Vector2(w * 0.5, 6), Vector2(w, 24))
	draw_line(at - Vector2(0, 16), body.position + Vector2(w * 0.5, 0), Color(INK, 0.8), 1.5)
	draw_circle(at - Vector2(0, 16), 2.0, Color(INK, 0.9))
	var pts := PackedVector2Array([body.position + Vector2(0, 5), body.position + Vector2(w * 0.5, -3), body.position + Vector2(w, 5),
		body.end, Vector2(body.position.x, body.end.y)])
	draw_colored_polygon(PackedVector2Array(Array(pts).map(func(p: Vector2) -> Vector2: return p + Vector2(2, 2))), Color(0, 0, 0, 0.3))
	draw_colored_polygon(pts, Color(0.74, 0.54, 0.34))
	pts.append(pts[0])
	draw_polyline(pts, Color(0.42, 0.26, 0.16), 1.5)
	draw_string(font, body.position + Vector2(4, 18), top, HORIZONTAL_ALIGNMENT_CENTER, w - 8, 13, Color(0.18, 0.10, 0.06))


func _draw_compass(inner: Rect2) -> void:
	var c: Vector2 = Vector2(inner.end.x - 28.0, inner.position.y + 28.0)
	draw_circle(c, 18.0, Color(SLIP, 0.9))
	draw_arc(c, 18.0, 0, TAU, 32, Color(INK, 0.7), 1.5)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -15), c + Vector2(-5, 0), c + Vector2(5, 0)]), VERMILION)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, 15), c + Vector2(-5, 0), c + Vector2(5, 0)]), Color(INK, 0.75))


## A lacquered frame with a gold inner line, brass corners and a scroll rod top and bottom.
func _draw_frame(inner: Rect2) -> void:
	var outer := Rect2(Vector2.ZERO, Vector2(size.x, size.y - LEGEND_H))
	for band: Rect2 in [Rect2(outer.position, Vector2(outer.size.x, FRAME)), Rect2(Vector2(0, outer.end.y - FRAME), Vector2(outer.size.x, FRAME)),
			Rect2(outer.position, Vector2(FRAME, outer.size.y)), Rect2(Vector2(outer.end.x - FRAME, 0), Vector2(FRAME, outer.size.y))]:
		draw_rect(band, LACQUER, true)
	draw_rect(outer, Color(0.08, 0.04, 0.03), false, 2.0)
	draw_rect(inner, GOLD, false, 2.0)
	draw_rect(inner.grow(4.0), Color(GOLD, 0.35), false, 1.0)
	for y: float in [outer.position.y + FRAME * 0.5, outer.end.y - FRAME * 0.5]:  # (the scroll rods)
		var rod := Rect2(Vector2(-4, y - 5), Vector2(outer.size.x + 8, 10))
		draw_rect(rod, Color(0.42, 0.26, 0.16), true)
		draw_line(rod.position + Vector2(0, 2), Vector2(rod.end.x, rod.position.y + 2), Color(0.62, 0.42, 0.26), 2.0)
		for x: float in [-4.0, outer.size.x + 4.0]:
			draw_circle(Vector2(x, y), 7.0, GOLD.darkened(0.15))
	for corner: Vector2 in [outer.position, Vector2(outer.end.x, 0), Vector2(0, outer.end.y), outer.end]:  # (brass corners)
		var sx: float = 1.0 if corner.x < 1.0 else -1.0
		var sy: float = 1.0 if corner.y < 1.0 else -1.0
		var l: float = 26.0
		draw_colored_polygon(PackedVector2Array([corner, corner + Vector2(l * sx, 0), corner + Vector2(l * sx, 6 * sy),
			corner + Vector2(6 * sx, 6 * sy), corner + Vector2(6 * sx, l * sy), corner + Vector2(0, l * sy)]), GOLD)
		draw_circle(corner + Vector2(10 * sx, 10 * sy), 2.5, Color(0.40, 0.28, 0.12))


func _draw_legend() -> void:
	var font: Font = UiStyle.BODY_FONT
	var x: float = 8.0
	var y: float = size.y - LEGEND_H * 0.5
	for entry: Array in [[YOURS, tr("Yours")], [FOR_RENT, tr("For sale")], [LATER, tr("Opens later")]]:  # (polish-04 #28: no renting)
		draw_circle(Vector2(x + 7, y), 7.0, entry[0])
		draw_arc(Vector2(x + 7, y), 7.0, 0, TAU, 16, Color(0, 0, 0, 0.4), 1.0)
		draw_string(font, Vector2(x + 19, y + 5), String(entry[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.94, 0.92, 0.86))
		x += 32.0 + font.get_string_size(String(entry[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	for id: String in MarketGrid.PLOTS:
		if _plot_rect(id).has_point(mb.position):
			selected = id
			queue_redraw()
			picked.emit(id)
			accept_event()
			return
