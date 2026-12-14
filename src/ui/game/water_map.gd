class_name WaterMap
extends LandMap
## D639 (the owner: "the waters' section should be like the land's: the parts of the river, the lake and the sea the
## player can buy, not the fish"): the land office's market picture (LandMap's frame and photo) with each water painted
## over it from the terrain's own shapes (WorldTerrain.water_body): yours in blue, for sale in gold, not open yet in
## grey, the chosen one brighter. A click on a water picks it (picked(water)).

const OWNED := Color(0.36, 0.62, 0.96)
const STEP: float = 2.0

var terrain: WorldTerrain
var _codes: PackedByteArray = PackedByteArray()  # 0 land, 1 river, 2 lake, 3 sea (a cell every STEP metres)
var _w: int = 0
var _h: int = 0
var _layer: Control
const BODIES: Array[String] = ["", "river", "lake", "sea"]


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


## Which water each cell of the map's area is (once).
func _sample() -> void:
	if terrain == null:
		return
	var a: Rect2 = LandMap.area()
	_w = int(ceil(a.size.x / STEP))
	_h = int(ceil(a.size.y / STEP))
	_codes.resize(_w * _h)
	for j: int in _h:
		for i: int in _w:
			var x: float = a.position.x + (i + 0.5) * STEP
			var z: float = a.position.y + (j + 0.5) * STEP
			var code: int = 0
			if terrain.height(x, z) < LookDev.WATER_LEVEL:
				code = maxi(0, BODIES.find(terrain.water_body(x, z)))
			_codes[j * _w + i] = code


func _colour(water: String) -> Color:
	var c: Color
	if game != null and game.waters_open.has(water):
		c = OWNED
	elif game != null and game.level >= int(MarketRules.WATERS[water][0]):
		c = FOR_RENT
	else:
		c = LATER
	c.a = 0.72 if water == selected else 0.42
	return c


func _draw_waters() -> void:
	if _codes.is_empty():
		return
	var a: Rect2 = LandMap.area()
	var colours: Array[Color] = [Color.TRANSPARENT]
	for k: int in range(1, BODIES.size()):
		colours.append(_colour(BODIES[k]))
	var cell: Vector2 = _to_map(a.position + Vector2(STEP, STEP)) - _to_map(a.position)
	for j: int in _h:
		for i: int in _w:
			var code: int = _codes[j * _w + i]
			if code == 0:
				continue
			_layer.draw_rect(Rect2(_to_map(a.position + Vector2(i * STEP, j * STEP)), cell + Vector2(0.5, 0.5)), colours[code], true)


func refresh_waters() -> void:
	if _layer != null:
		_layer.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or _codes.is_empty():
		return
	var a: Rect2 = LandMap.area()
	var origin: Vector2 = _to_map(a.position)
	var per: Vector2 = (_to_map(a.position + Vector2(STEP, STEP)) - origin)
	var i: int = int(floor((mb.position.x - origin.x) / per.x))
	var j: int = int(floor((mb.position.y - origin.y) / per.y))
	if i < 0 or j < 0 or i >= _w or j >= _h:
		return
	var code: int = _codes[j * _w + i]
	if code == 0:
		return
	selected = BODIES[code]
	refresh_waters()
	picked.emit(selected)
	accept_event()
