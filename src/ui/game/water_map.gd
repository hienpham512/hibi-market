class_name WaterMap
extends LandMap
## D639, D640 (the owner: "the waters' section like the land's: the river, the lake and the sea divided into parts,
## each bought like the land"): the land office's market picture (LandMap's frame and photo) with each part of the
## water (MarketRules.water_plots) painted on it from the terrain's shapes and outlined like a plot: yours in blue, for
## sale in gold, not open yet in grey, the chosen part brighter. A click picks a part (picked(part id)).

const OWNED := Color(0.36, 0.62, 0.96)
const STEP: float = 2.0

var terrain: WorldTerrain
## D645 (the owner, the farm's waters as cards: "show the parts like the land office"): another place's water: its
## parts (MarketRules.farm_water_plots), the part at a point, and the world rect the map shows. Not set: the market's.
var parts: Dictionary = {}
var part_at: Callable
var map_area: Rect2 = Rect2()
var _parts: Dictionary = {}
var _ids: Array[String] = []
var _codes: PackedInt32Array = PackedInt32Array()  # -1 land, else the part's index in _ids (a cell every STEP metres)
var _w: int = 0
var _h: int = 0
var _layer: Control


func _ready() -> void:
	show_plots = false
	super._ready()
	_layer = Control.new()
	_layer.name = "Waters"
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.draw.connect(_draw_waters)
	_clip.add_child(_layer)
	_top.move_to_front()  # (the compass over the parts)
	if map_area.has_area():
		_area = map_area
		reset_view()
	_sample()
	_place_photo()


## D649: the parts redraw with the map's zoom and pan.
func _redraw_layers() -> void:
	if _layer != null:
		_layer.size = _inner().size
		_layer.queue_redraw()


func _sample() -> void:
	if terrain == null:
		return
	_parts = parts if not parts.is_empty() else MarketRules.water_plots(terrain)
	_ids.clear()
	for id: Variant in _parts:
		_ids.append(String(id))
	var a: Rect2 = _area
	_w = int(ceil(a.size.x / STEP))
	_h = int(ceil(a.size.y / STEP))
	_codes.resize(_w * _h)
	for j: int in _h:
		for i: int in _w:
			var wx: float = a.position.x + (i + 0.5) * STEP
			var wz: float = a.position.y + (j + 0.5) * STEP
			var id: String = String(part_at.call(wx, wz)) if part_at.is_valid() else MarketRules.water_plot_at(terrain, wx, wz)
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
	# (D652, the owner: "the chosen part doesn't really stand out": the others paler, the chosen one bright)
	if id == selected:
		c = c.lightened(0.25)
		c.a = 0.85
	else:
		c.a = 0.3
	return c


func _draw_waters() -> void:
	if _codes.is_empty():
		return
	_layer.draw_set_transform(-_inner().position)
	var a: Rect2 = _area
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
		if id == selected:
			continue  # (drawn last, over its neighbours)
		var pts: Array[Vector2] = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y), box.position]
		for n: int in 4:
			_layer.draw_dashed_line(pts[n], pts[n + 1], Color(1, 1, 1, 0.45), 1.0, 6.0)
	if _parts.has(selected):  # (D652: the chosen part: a dark band and a thick vermilion line, a pin at its middle)
		var r2: Rect2 = _parts[selected].rect
		var q0: Vector2 = _to_map(r2.position)
		var sel := Rect2(q0, _to_map(r2.end) - q0)
		_layer.draw_rect(sel.grow(3.0), Color(0.1, 0.05, 0.03, 0.8), false, 6.0)
		_layer.draw_rect(sel.grow(3.0), VERMILION, false, 3.0)
		_layer.draw_rect(sel.grow(7.0), Color(VERMILION, 0.4), false, 2.0)
		var mid: Vector2 = _to_map(_parts[selected].centre)
		_layer.draw_circle(mid + Vector2(1.5, 2), 9.0, Color(0, 0, 0, 0.35))
		_layer.draw_circle(mid, 9.0, VERMILION)
		_layer.draw_circle(mid, 3.5, SLIP)


func refresh_waters() -> void:
	if _layer != null:
		_layer.queue_redraw()


## D649: a click (not a drag) on the map: the part under it.
func _pick_at(at: Vector2) -> void:
	if _codes.is_empty():
		return
	var world: Vector2 = _from_map(at)
	var w: Vector2 = world - _area.position
	var i: int = int(floor(w.x / STEP))
	var j: int = int(floor(w.y / STEP))
	var k: int = _codes[j * _w + i] if i >= 0 and j >= 0 and i < _w and j < _h else -1
	if k < 0:
		# (D654, the owner: "why do I have to click on the water itself? a click in the part's area should count": the
		# part whose outlined square holds the click, the nearest middle when two squares meet)
		var best_d: float = INF
		for n: int in _ids.size():
			var info: Dictionary = _parts[_ids[n]]
			if (info.rect as Rect2).has_point(world):
				var d: float = world.distance_squared_to(info.centre)
				if d < best_d:
					best_d = d
					k = n
	if k < 0:
		return
	selected = _ids[k]
	refresh_waters()
	picked.emit(selected)


## D645: without a picture of the place, plain washi paper (not the market's painted waters).
func _draw_paper(inner: Rect2) -> void:
	if not map_area.has_area():
		super._draw_paper(inner)
		return
	_cv.draw_rect(inner, Color(0.93, 0.88, 0.76), true)


## D645: the size that fits `area` at this height, with LandMap's frame and legend.
static func size_for_area(area_rect: Rect2, height: float) -> Vector2:
	var inner_h: float = height - FRAME * 2.0 - LEGEND_H
	return Vector2(inner_h * area_rect.size.x / area_rect.size.y + FRAME * 2.0, height)
