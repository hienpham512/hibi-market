class_name LandMap
extends Control
## D229: the land office's map: the market's land plots seen from above (MarketGrid.PLOTS), each coloured by state:
## yours (green), for rent now (gold), not yet (grey, the level it opens at), with its name; the selected one ringed.
## Clicking a plot selects it (`picked`).

signal picked(plot: String)

var game: GameState
var selected: String = ""
var names: Dictionary = {}
var _area: Rect2


func _ready() -> void:
	custom_minimum_size = Vector2(420, 220)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_area = Rect2()
	var first := true
	for id: String in MarketGrid.PLOTS:
		var r: Rect2 = MarketGrid.PLOTS[id][0]
		_area = r if first else _area.merge(r)
		first = false


func _to_map(p: Vector2) -> Vector2:
	var s: float = minf(size.x / _area.size.x, size.y / _area.size.y)
	var off: Vector2 = (size - _area.size * s) * 0.5
	return off + (p - _area.position) * s


func _plot_rect(id: String) -> Rect2:
	var r: Rect2 = MarketGrid.PLOTS[id][0]
	var a: Vector2 = _to_map(r.position)
	var b: Vector2 = _to_map(r.end)
	return Rect2(a, b - a).grow(-2.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.13, 0.20, 0.85), true)
	var font: Font = get_theme_default_font()
	for id: String in MarketGrid.PLOTS:
		var spec: Array = MarketGrid.PLOTS[id]
		var r: Rect2 = _plot_rect(id)
		var owned: bool = game != null and game.land_plots.has(id)
		var open_now: bool = game != null and game.level >= int(spec[2])
		var fill: Color = Color(0.36, 0.62, 0.36, 0.85) if owned else (Color(0.86, 0.66, 0.30, 0.8) if open_now else Color(0.4, 0.42, 0.48, 0.7))
		draw_rect(r, fill, true)
		draw_rect(r, Color(1, 0.95, 0.85, 0.9) if id == selected else Color(0, 0, 0, 0.5), false, 3.0 if id == selected else 1.0)
		var label: String = String(names.get(id, id))
		draw_string(font, r.position + Vector2(6, 16), label, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, 12, Color.WHITE)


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
