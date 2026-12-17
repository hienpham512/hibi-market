class_name MountainMap
extends Control
## D1075 (the owner: "make the mountain's areas a map like the land office's"); D1089 (the owner: "real, like the land
## office's map of the market"): the mountain seen from straight above (a photo taken while the player was there, north
## at the top) that zooms (the wheel) and pans (a drag) like the land office's, its 3 x 3 areas over it as the plots
## are there: a dashed outline and a light wash (green open, with how much is cleared; gold the ones that can open next,
## "Open it with a permit"; dimmed the rest, "Clear the area beside it first"), each name on a small paper label, the
## compass in a corner. A click on a gold one calls `on_pick(area)`. Before any photo, a plain ground of greens.

var game: GameState
var photo: Texture2D
var on_pick: Callable
var _hover: int = -1
var _zoom: float = 1.0
var _centre: Vector2 = Vector2(0.5, 0.5)  # (the view's middle, 0..1 of the map)
var _press_at: Vector2 = Vector2.INF
var _dragged: bool = false
const ZOOM_MOST: float = 3.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	var t: Rect2 = MountainClear.TERRACE
	custom_minimum_size = Vector2(480.0, 480.0 * t.size.y / t.size.x)


## The whole map's rect on screen (zoomed and panned).
func _map_rect() -> Rect2:
	var full: Vector2 = size * _zoom
	return Rect2(size * 0.5 - full * _centre, full)


func _to_map(p: Vector2) -> Vector2:
	var t: Rect2 = MountainClear.TERRACE
	var m: Rect2 = _map_rect()
	return m.position + Vector2((p.x - t.position.x) / t.size.x * m.size.x, (p.y - t.position.y) / t.size.y * m.size.y)


func _area_rect(area: int) -> Rect2:
	var r: Rect2 = MountainClear.area_rect(area)
	var a: Vector2 = _to_map(r.position)
	var b: Vector2 = _to_map(r.end)
	return Rect2(a, b - a)


func _area_under(at: Vector2) -> int:
	for a: int in MountainClear.GRID.x * MountainClear.GRID.y:
		if _area_rect(a).has_point(at):
			return a
	return -1


func _clamp_view() -> void:
	var half: float = 0.5 / _zoom
	_centre = Vector2(clampf(_centre.x, half, 1.0 - half), clampf(_centre.y, half, 1.0 - half))


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var before: Rect2 = _map_rect()
		var at: Vector2 = (mb.position - before.position) / before.size  # (zoom round the point under the mouse)
		_zoom = clampf(_zoom * (1.15 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15), 1.0, ZOOM_MOST)
		var after_full: Vector2 = size * _zoom
		_centre = at + (size * 0.5 - mb.position) / after_full
		_clamp_view()
		accept_event()
		queue_redraw()
		return
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_press_at = mb.position
			_dragged = false
		else:
			if not _dragged:
				var a: int = _area_under(mb.position)
				if a >= 0 and MountainClear.openable(game).has(a) and on_pick.is_valid():
					on_pick.call(a)
			_press_at = Vector2.INF
		accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm != null:
		if _press_at != Vector2.INF and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and _zoom > 1.0:
			if mm.position.distance_to(_press_at) > 4.0:
				_dragged = true
			_centre -= mm.relative / (size * _zoom)
			_clamp_view()
			queue_redraw()
		var h: int = _area_under(mm.position)
		if h != _hover:
			_hover = h
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h >= 0 and MountainClear.openable(game).has(h) \
				else (Control.CURSOR_DRAG if _zoom > 1.0 else Control.CURSOR_ARROW)
			queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = -1
		queue_redraw()


func _dashed(r: Rect2, colour: Color, width: float) -> void:
	var dash: float = 9.0
	for side: Array in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end],
			[r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]:
		var a: Vector2 = side[0]
		var b: Vector2 = side[1]
		var length: float = a.distance_to(b)
		var dir: Vector2 = (b - a) / maxf(length, 0.001)
		var d: float = 0.0
		while d < length:
			draw_line(a + dir * d, a + dir * minf(d + dash, length), colour, width, true)
			d += dash * 2.0


func _draw() -> void:
	var m: Rect2 = _map_rect()
	if photo != null:
		draw_texture_rect(photo, m, false)
	else:  # (no photo yet: a soft ground of greens)
		draw_rect(m, Color(0.32, 0.45, 0.26))
	var font: Font = get_theme_default_font()
	var nexts: Array[int] = MountainClear.openable(game)
	var lv: int = MountainClear.level_for_next(game)
	for a: int in MountainClear.GRID.x * MountainClear.GRID.y:
		var r: Rect2 = _area_rect(a).grow(-1.5)
		var open: bool = MountainClear.is_open(game, a)
		var next: bool = nexts.has(a)
		var words: String
		if open:
			var done: float = MountainClear.progress(game, a)
			draw_rect(r, Color(0.45, 0.9, 0.45, 0.08))
			_dashed(r, Color(0.65, 1.0, 0.65, 0.95), 2.0)
			words = tr("Open") + "  ·  " + (tr("cleared") if done >= 1.0 else tr("%d%% cleared") % int(round(done * 100.0)))
		elif next:
			draw_rect(r, Color(1.0, 0.82, 0.4, 0.2 if _hover == a else 0.1))
			draw_rect(r, Color(1.0, 0.82, 0.45, 1.0), false, 3.0 if _hover == a else 2.0)
			words = tr("Open it with a permit") if game.level >= lv else tr("Town level %d") % lv
		else:
			draw_rect(r, Color(0.03, 0.03, 0.08, 0.32))
			_dashed(r, Color(1, 1, 1, 0.3), 1.5)
			words = tr("Clear the area beside it first")
		# (its label: a small paper pill, as the land office's plots have)
		var fs: int = UiStyle.text_size(9)
		var w: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 16.0
		var pill := Rect2(r.get_center() - Vector2(w / 2.0, fs * 0.9), Vector2(w, fs * 1.8))
		draw_rect(pill, Color(0.08, 0.07, 0.12, 0.78) if not next else Color(0.36, 0.26, 0.08, 0.9))
		draw_rect(pill, Color(1.0, 0.86, 0.55, 0.5), false, 1.0)
		draw_string(font, pill.position + Vector2(8.0, fs * 1.25), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color(1, 0.97, 0.9) if open or next else Color(1, 1, 1, 0.7))
	# (the compass, in a corner over everything)
	var c: Vector2 = Vector2(size.x - 26.0, 26.0)
	draw_circle(c, 17.0, Color(0.08, 0.07, 0.12, 0.75))
	draw_arc(c, 17.0, 0.0, TAU, 24, Color(1.0, 0.86, 0.55, 0.7), 1.5)
	draw_string(font, c + Vector2(-5.0, 6.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.text_size(11), Color(1.0, 0.86, 0.55))
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.82, 0.48, 0.6), false, 2.0)
