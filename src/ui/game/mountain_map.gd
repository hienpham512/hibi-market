class_name MountainMap
extends Control
## D1075 (the owner: "make the mountain's areas a map like the land office's"): the mountain seen from straight above
## (a photo taken while the player was there, north at the top) with its 3 x 3 areas over it: open ones washed green with
## how much is cleared, those that can open next edged in gold ("Open with a permit", or the level it waits for), the
## rest dimmed with a lock ("Clear the area beside it first"). A click on a gold one calls `on_pick(area)`. Before any
## photo, a plain ground of greens stands in.

var game: GameState
var photo: Texture2D
var on_pick: Callable
var _hover: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var t: Rect2 = MountainClear.TERRACE
	custom_minimum_size = Vector2(480.0, 480.0 * t.size.y / t.size.x)


## The map's own space (pixels) for a point of the mountain (x, z).
func _to_map(p: Vector2) -> Vector2:
	var t: Rect2 = MountainClear.TERRACE
	return Vector2((p.x - t.position.x) / t.size.x * size.x, (p.y - t.position.y) / t.size.y * size.y)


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


func _gui_input(event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	if mm != null:
		var h: int = _area_under(mm.position)
		if h != _hover:
			_hover = h
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h >= 0 and MountainClear.openable(game).has(h) else Control.CURSOR_ARROW
			queue_redraw()
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var a: int = _area_under(mb.position)
		if a >= 0 and MountainClear.openable(game).has(a) and on_pick.is_valid():
			accept_event()
			on_pick.call(a)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = -1
		queue_redraw()


func _draw() -> void:
	var whole := Rect2(Vector2.ZERO, size)
	if photo != null:
		draw_texture_rect(photo, whole, false)
	else:  # (no photo yet: a soft ground of greens, a little varied by area)
		draw_rect(whole, Color(0.32, 0.45, 0.26))
		for a: int in MountainClear.GRID.x * MountainClear.GRID.y:
			draw_rect(_area_rect(a), Color(0.3 + 0.02 * (a % 3), 0.44 + 0.02 * (a / 3), 0.25))
	var font: Font = get_theme_default_font()
	var nexts: Array[int] = MountainClear.openable(game)
	var lv: int = MountainClear.level_for_next(game)
	for a: int in MountainClear.GRID.x * MountainClear.GRID.y:
		var r: Rect2 = _area_rect(a).grow(-2.0)
		var open: bool = MountainClear.is_open(game, a)
		var next: bool = nexts.has(a)
		var words: String
		var fill: Color
		var edge: Color
		if open:
			var done: float = MountainClear.progress(game, a)
			fill = Color(0.3, 0.75, 0.35, 0.18)
			edge = Color(0.6, 0.95, 0.6, 0.95)
			words = tr("Open") + "\n" + (tr("cleared") if done >= 1.0 else tr("%d%% cleared") % int(round(done * 100.0)))
		elif next:
			fill = Color(1.0, 0.8, 0.35, 0.22 if _hover == a else 0.12)
			edge = Color(1.0, 0.82, 0.45, 1.0)
			words = tr("Open it with a permit") if game.level >= lv else tr("Town level %d") % lv
		else:
			fill = Color(0.04, 0.04, 0.1, 0.55)
			edge = Color(1, 1, 1, 0.18)
			words = tr("Clear the area beside it first")
		draw_rect(r, fill)
		draw_rect(r, edge, false, 3.0 if next and _hover == a else 2.0)
		if open:  # (how much is cleared, a bar along its foot)
			var bar := Rect2(r.position + Vector2(10, r.size.y - 14), Vector2(r.size.x - 20, 6))
			draw_rect(bar, Color(0, 0, 0, 0.45))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * MountainClear.progress(game, a), bar.size.y)), Color(0.6, 0.95, 0.6))
		var fs: int = UiStyle.text_size(10)
		var lines: PackedStringArray = words.split("\n")
		var y: float = r.get_center().y - (lines.size() - 1) * fs * 0.6
		for line: String in lines:
			var wdt: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var at := Vector2(r.get_center().x - wdt / 2.0, y + fs * 0.35)
			draw_string_outline(font, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0.05, 0.04, 0.08, 0.9))
			draw_string(font, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.97, 0.9) if open or next else Color(1, 1, 1, 0.6))
			y += fs * 1.2
	draw_rect(whole, Color(1.0, 0.82, 0.48, 0.6), false, 2.0)
