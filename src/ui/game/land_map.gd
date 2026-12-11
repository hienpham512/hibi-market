class_name LandMap
extends Control
## D229: the land office's map: the market's land plots seen from above (MarketGrid.PLOTS), each coloured by state:
## yours (green), for rent now (gold), not yet (grey, the level it opens at), with its name; the selected one ringed.
## Clicking a plot selects it (`picked`).

signal picked(plot: String)

var game: GameState
var selected: String = ""
var names: Dictionary = {}
## Polish-02 #25 (the owner: "a beautiful, realistic map of the market"): a picture of the market itself from above
## (GamePlay renders it once from the market's world when the office opens), covering `photo_rect` (world x, z); the
## plots drawn over it see-through, each with its name and its price or rent. Without one, the painted map (D257).
var photo: Texture2D = null
var photo_rect: Rect2 = Rect2()
var _area: Rect2


func _ready() -> void:
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(520, 240)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_area = area()


## The world rect the map shows: every plot, with a little margin.
static func area() -> Rect2:
	var out := Rect2()
	var first := true
	for id: String in MarketGrid.PLOTS:
		var r: Rect2 = MarketGrid.PLOTS[id][0]
		out = r if first else out.merge(r)
		first = false
	return out.grow(6.0)


func _to_map(p: Vector2) -> Vector2:
	var s: float = minf(size.x / _area.size.x, size.y / _area.size.y)
	var off: Vector2 = (size - _area.size * s) * 0.5
	return off + (p - _area.position) * s


func _plot_rect(id: String) -> Rect2:
	var r: Rect2 = MarketGrid.PLOTS[id][0]
	var a: Vector2 = _to_map(r.position)
	var b: Vector2 = _to_map(r.end)
	return Rect2(a, b - a).grow(-2.0)


## D257 (the owner: "the market map, all areas drawn as a painted map with plots coloured by state"): a painted look:
## washi-paper land, the water (the river and lake round the town, the sea by the port) in soft blue strokes, each plot
## an inked shape in its state's colour (yours green, rented amber, for rent cream with a gold edge, not yet grey) with
## its name brushed on, made smaller until it fits.
func _draw() -> void:
	if photo != null:
		_draw_photo()
		return
	var paper := Color(0.93, 0.88, 0.76)
	draw_rect(Rect2(Vector2.ZERO, size), paper, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in 70:  # (paper fibres)
		var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		draw_line(p, p + Vector2(rng.randf_range(4, 14), rng.randf_range(-2, 2)), Color(0.80, 0.74, 0.60, 0.35), 1.0)
	var water := Color(0.52, 0.70, 0.80, 0.85)
	var lake: Rect2 = Rect2(_to_map(Vector2(-60, -66)), _to_map(Vector2(60, -60)) - _to_map(Vector2(-60, -66)))
	draw_rect(lake, water, true)  # (the lake north of the town)
	var river_a: Vector2 = _to_map(Vector2(-2, -60))
	var river_b: Vector2 = _to_map(Vector2(2, 10))
	draw_rect(Rect2(river_a, river_b - river_a), water, true)  # (the river down the middle)
	var sea: Rect2 = Rect2(_to_map(Vector2(-60, 4)), _to_map(Vector2(90, 10)) - _to_map(Vector2(-60, 4)))
	draw_rect(sea, Color(0.42, 0.62, 0.76, 0.85), true)  # (the water by the far bank and the port)
	for i: int in 26:  # (ripples)
		var p := Vector2(rng.randf_range(lake.position.x, lake.end.x), rng.randf_range(lake.position.y, lake.end.y))
		draw_arc(p, 5.0, PI * 1.1, PI * 1.9, 6, Color(1, 1, 1, 0.5), 1.0)
	var font: Font = UiStyle.BODY_FONT
	for id: String in MarketGrid.PLOTS:
		var spec: Array = MarketGrid.PLOTS[id]
		var r: Rect2 = _plot_rect(id)
		var owned: bool = game != null and game.land_plots.has(id)
		var rented: bool = game != null and game.rented.has(id)
		var open_now: bool = game != null and game.level >= int(spec[2])
		var fill: Color
		if rented:
			fill = Color(0.94, 0.70, 0.34, 0.9)
		elif owned:
			fill = Color(0.48, 0.70, 0.40, 0.92)
		elif open_now:
			fill = Color(0.98, 0.92, 0.74, 0.95)
		else:
			fill = Color(0.66, 0.64, 0.60, 0.85)
		draw_rect(r, fill, true)
		for k: int in 3:  # (a few brush hatch lines inside: painted, not flat)
			var y: float = r.position.y + r.size.y * (0.3 + 0.2 * k)
			draw_line(Vector2(r.position.x + 4, y), Vector2(r.end.x - 4, y + 2), Color(fill.darkened(0.12), 0.5), 1.0)
		var edge: Color = Color(0.86, 0.62, 0.22) if open_now and not owned else Color(0.30, 0.22, 0.16, 0.8)
		draw_rect(r, edge, false, 2.0)
		if id == selected:
			draw_rect(r.grow(3.0), Color(0.80, 0.24, 0.20), false, 3.0)
		var label: String = String(names.get(id, id))
		var fs: int = 14
		while fs > 8 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 8:
			fs -= 1
		var ink := Color(0.20, 0.13, 0.08)
		draw_string(font, r.position + Vector2(5, 4 + fs), label, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 6, fs, ink)
		var room: bool = r.size.y > fs * 2.0 + 12.0
		if not owned and room:
			var sub: String = (tr("Level %d") % int(spec[2])) if not open_now else Money.t("%d銭") % int(spec[1])
			draw_string(font, r.position + Vector2(5, 8 + fs * 2), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 6, maxi(8, fs - 2), Color(ink, 0.75))
		elif rented and room:
			draw_string(font, r.position + Vector2(5, 8 + fs * 2), tr("Rented"), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 6, maxi(8, fs - 2), Color(ink, 0.75))


## #25: the market seen from above, the plots over it as tinted, inked shapes with their names and prices.
func _draw_photo() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.12, 0.16), true)
	var a: Vector2 = _to_map(photo_rect.position)
	var b: Vector2 = _to_map(photo_rect.end)
	draw_texture_rect(photo, Rect2(a, b - a), false)
	var font: Font = UiStyle.BODY_FONT
	for id: String in MarketGrid.PLOTS:
		var spec: Array = MarketGrid.PLOTS[id]
		var r: Rect2 = _plot_rect(id)
		var owned: bool = game != null and game.land_plots.has(id)
		var rented: bool = game != null and game.rented.has(id)
		var open_now: bool = game != null and game.level >= int(spec[2])
		var tint: Color = Color(0.95, 0.68, 0.30) if rented else (Color(0.45, 0.85, 0.45) if owned else (Color(1.0, 0.86, 0.45) if open_now else Color(0.55, 0.55, 0.6)))
		draw_rect(r, Color(tint, 0.18 if owned else 0.32), true)
		draw_rect(r, Color(tint, 0.95), false, 2.5 if id != selected else 4.0)
		if id == selected:
			draw_rect(r.grow(4.0), Color(1.0, 0.95, 0.85, 0.9), false, 2.0)
		var label: String = String(names.get(id, id))
		var sub: String = tr("Yours") if owned and not rented else (tr("Rented") if rented else ((tr("Level %d") % int(spec[2])) if not open_now
			else Money.t("%d銭") % int(spec[1]) + "  ·  " + tr("rent %s a day") % (Money.t("%d銭") % LandRent.daily(id))))
		var fs: int = 15
		while fs > 9 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 10:
			fs -= 1
		if font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2).x > r.size.x - 20 and open_now and not owned:
			sub = Money.t("%d銭") % int(spec[1])  # (a narrow plot: its price; the rent shows beside the map)
		var tag_w: float = minf(r.size.x - 6, maxf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x,
			font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2).x) + 14)
		var tag := Rect2(r.position + Vector2(3, 3), Vector2(tag_w, fs * 2 + 12))
		draw_rect(tag, Color(0.08, 0.08, 0.16, 0.78), true)
		draw_string(font, tag.position + Vector2(7, 3 + fs), label, HORIZONTAL_ALIGNMENT_LEFT, tag.size.x - 8, fs, Color(1.0, 0.96, 0.88))
		draw_string(font, tag.position + Vector2(7, 7 + fs * 2), sub, HORIZONTAL_ALIGNMENT_LEFT, tag.size.x - 8, fs - 2, Color(tint.lightened(0.25)))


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
