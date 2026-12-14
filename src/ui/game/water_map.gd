class_name WaterMap
extends LandMap
## D639, D640 (the owner: "the waters' section like the land's: the river, the lake and the sea divided into parts,
## each bought like the land"): the land office's market picture (LandMap's frame and photo) with each part of the
## water (MarketRules.water_plots) painted on it from the terrain's shapes and outlined like a plot: yours in blue, for
## sale in gold, not open yet in grey, the chosen part brighter. A click picks a part (picked(part id)).

const OWNED := Color(0.36, 0.62, 0.96)
const STEP: float = 2.0

var terrain: WorldTerrain
var _parts: Dictionary = {}
var _ids: Array[String] = []
var _codes: PackedInt32Array = PackedInt32Array()  # -1 land, else the part's index in _ids (a cell every STEP metres)
var _w: int = 0
var _h: int = 0
var _layer: Control


func _ready() -> void:
	show_plots = false
	super._ready()
	_sample()
	_layer = Control.new()
	_layer.name = "Waters"
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.draw.connect(_draw_waters)
	add_child(_layer)


func _sample() -> void:
	if terrain == null:
		return
	_parts = MarketRules.water_plots(terrain)
	_ids.clear()
	for id: Variant in _parts:
		_ids.append(String(id))
	var a: Rect2 = LandMap.area()
	_w = int(ceil(a.size.x / STEP))
	_h = int(ceil(a.size.y / STEP))
	_codes.resize(_w * _h)
	for j: int in _h:
		for i: int in _w:
			var id: String = MarketRules.water_plot_at(terrain, a.position.x + (i + 0.5) * STEP, a.position.y + (j + 0.5) * STEP)
			_codes[j * _w + i] = _ids.find(id) if not id.is_empty() else -1


func _colour(id: String) -> Color:
	var water: String = String(_parts[id].water)
	var c: Color
	if game != null and game.water_plots.has(id):
		c = OWNED
	elif game != null and game.level >= int(MarketRules.WATERS[water][0]):
		c = FOR_RENT
	else:
		c = LATER
	c.a = 0.75 if id == selected else 0.4
	return c


func _draw_waters() -> void:
	if _codes.is_empty():
		return
	var a: Rect2 = LandMap.area()
	var colours: Array[Color] = []
	for id: String in _ids:
		colours.append(_colour(id))
	var cell: Vector2 = _to_map(a.position + Vector2(STEP, STEP)) - _to_map(a.position)
	for j: int in _h:
		for i: int in _w:
			var k: int = _codes[j * _w + i]
			if k < 0:
				continue
			_layer.draw_rect(Rect2(_to_map(a.position + Vector2(i * STEP, j * STEP)), cell + Vector2(0.5, 0.5)), colours[k], true)
	for id: String in _ids:  # (each part outlined like a plot of land)
		var r: Rect2 = _parts[id].rect
		var p0: Vector2 = _to_map(r.position)
		var box := Rect2(p0, _to_map(r.end) - p0)
		var line: Color = GOLD if id == selected else Color(1, 1, 1, 0.45)
		var pts: Array[Vector2] = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y), box.position]
		for n: int in 4:
			_layer.draw_dashed_line(pts[n], pts[n + 1], line, 2.0 if id == selected else 1.0, 6.0)


func refresh_waters() -> void:
	if _layer != null:
		_layer.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or _codes.is_empty():
		return
	var a: Rect2 = LandMap.area()
	var origin: Vector2 = _to_map(a.position)
	var per: Vector2 = _to_map(a.position + Vector2(STEP, STEP)) - origin
	var i: int = int(floor((mb.position.x - origin.x) / per.x))
	var j: int = int(floor((mb.position.y - origin.y) / per.y))
	if i < 0 or j < 0 or i >= _w or j >= _h:
		return
	var k: int = _codes[j * _w + i]
	if k < 0:
		return
	selected = _ids[k]
	refresh_waters()
	picked.emit(selected)
	accept_event()
