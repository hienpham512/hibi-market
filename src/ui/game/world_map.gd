class_name WorldMap
extends CanvasLayer
## Polish-03 #38 (the owner: "a world map like Hibi Town with: Farm, Market, Woods, Mountain, Island (locked, later).
## Read Hibi Town's world map and match the flow"): Hibi Town's flow: the Map button (or M) opens the painted map over
## everything (the world takes no input behind it); each place is a marker on it, the one you are in says "You are
## here"; choosing one opens its card (its picture, what is there, and Travel); only Travel goes there (the noren
## curtain, like every place switch). ✕, Esc or a click on the shade never travels. A place not open yet says why
## (the Town level it opens at, or "Later" for the island) and has no Travel.
## A view only: it asks (`travel_requested`); Places switches.

signal travel_requested(place: StringName)
signal closed

const ART: String = "res://assets/ui/art/world_map.png"
## place -> [name, picture id, map position (0..1 of the painting), what is there, the Town level it opens at (0: open;
## -1: later)]
const PLACES: Dictionary = {
	&"farm": ["Farm", "daikon", Vector2(0.30, 0.56), "Your fields, animals, orchard and workshops, and the farmhouse.", 0],
	&"market": ["Market", "shop", Vector2(0.62, 0.56), "The town on the water: stalls, stores and customers by day and night.", 0],
	&"forest": ["Woods", "matsutake", Vector2(0.29, 0.29), "Wood, stone, herbs and little creatures, gathered with tools.", 0],
	&"mountain": ["Mountain", "iron_ore", Vector2(0.53, 0.17), "Rocks, ore, mountain herbs, chestnuts and shy serows: the foothills, the first floor of the mountain.", MarketRules.MOUNTAIN_LEVEL],
	&"island": ["Island", "ship", Vector2(0.88, 0.82), "A green island across the sea. Not open yet: later.", -1],
}
const _WORDS: Array = ["Farm", "Market", "Woods", "Mountain", "Island", "World map", "You are here", "Travel", "Later",  # i18n
	"Your fields, animals, orchard and workshops, and the farmhouse.", "The town on the water: stalls, stores and customers by day and night.",  # i18n
	"Wood, stone, herbs and little creatures, gathered with tools.",  # i18n
	"Rocks, ore, mountain herbs, chestnuts and shy serows: the foothills, the first floor of the mountain.",  # i18n
	"A green island across the sea. Not open yet: later.", "Opens at Town level %d"]  # i18n
## The roads drawn between the places (dotted), and the sea way to the island.
const ROADS: Array = [[&"farm", &"forest"], [&"forest", &"mountain"], [&"farm", &"market"], [&"market", &"island"]]

var current: StringName = &"farm"
var diorama: MapDiorama
var _marks: Control
var town_level: int = 1
var _map: Control
var _card: Control
var _selected: StringName = &""


func _ready() -> void:
	layer = 45
	ModalGate.join(self)
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.05, 0.08, 0.78)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if _card != null:
				_close_card()
			else:
				close())
	add_child(shade)
	_map = Control.new()
	_map.name = "Map"
	_map.set_anchors_preset(Control.PRESET_CENTER)
	add_child(_map)
	# polish-04 #32 (the owner: "redraw the world map in 3D, like Hibi Town's map but 3D, with light animation; rendered
	# only while the map is open"): the living miniature (MapDiorama, its own small world) fills the frame; the markers
	# and roads are drawn over it where its camera sees the places
	var holder := SubViewportContainer.new()
	holder.name = "Art"
	holder.stretch = true
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(holder)
	diorama = MapDiorama.new()
	diorama.name = "Diorama"
	holder.add_child(diorama)
	_marks = Control.new()
	_marks.name = "Marks"
	_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(_marks)
	_marks.draw.connect(_draw_map)
	_map.gui_input.connect(_map_input)
	var title: Label = UiStyle.title(tr("World map"), 18, UiStyle.WORLD_TEXT)
	title.name = "Title"
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_top = 14
	title.offset_left = -200
	title.offset_right = 200
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override(&"outline_size", 8)
	title.add_theme_color_override(&"font_outline_color", UiStyle.OUTLINE)
	add_child(title)
	var x: Control = Icons.close_row(close, 36.0)
	x.name = "Close"
	x.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	x.offset_left = -70
	x.offset_top = 12
	x.offset_right = -18
	add_child(x)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_world_drawn(false)


func _layout() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var avail := Vector2(vp.x - 80.0, vp.y - 110.0)
	var s: float = minf(avail.x / 1600.0, avail.y / 1000.0)
	_map.size = Vector2(1600.0, 1000.0) * s
	_map.position = (vp - _map.size) * 0.5 + Vector2(0, 22)
	_map.queue_redraw()
	if _marks != null:
		_marks.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and (key.keycode == KEY_ESCAPE or key.keycode == KEY_M):
		get_viewport().set_input_as_handled()
		if _card != null:
			_close_card()
		else:
			close()


func close() -> void:
	_world_drawn(true)
	closed.emit()
	queue_free()


## Polish-04 #32 (keep the cost low): while the map is open the place behind it (under the dark shade) is not drawn.
var _hid_world: bool = false


func _world_drawn(on: bool) -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	if not on and not vp.disable_3d:
		vp.disable_3d = true
		_hid_world = true
	elif on and _hid_world:
		vp.disable_3d = false
		_hid_world = false


func _exit_tree() -> void:
	_world_drawn(true)


static func is_open_place(id: StringName, level: int) -> bool:
	var spec: Array = PLACES[id]
	return int(spec[4]) >= 0 and level >= int(spec[4])


func _at(id: StringName) -> Vector2:
	if diorama != null and diorama.camera != null and MapDiorama.ANCHORS.has(id):
		var vp: Vector2 = Vector2(diorama.size)
		var p: Vector2 = diorama.project(MapDiorama.ANCHORS[id])
		return p * (_map.size / vp) if vp.x > 0.0 else p
	return (PLACES[id][2] as Vector2) * _map.size


func _process(_delta: float) -> void:
	if _marks != null:
		_marks.queue_redraw()  # (the miniature's camera breathes a little: the markers follow it)


func _draw_map() -> void:
	var cv: Control = _marks if _marks != null else _map
	var r := Rect2(Vector2.ZERO, _map.size)
	cv.draw_rect(r.grow(6.0), Color(0.20, 0.11, 0.08), false, 8.0)  # (a lacquered frame with a gold line; the painting is the Art child)
	cv.draw_rect(r.grow(1.0), Color(0.86, 0.66, 0.30), false, 2.0)
	var ink := Color(0.36, 0.24, 0.14, 0.8)
	for road: Array in ROADS:
		var a: Vector2 = _at(road[0])
		var b: Vector2 = _at(road[1])
		var sea: bool = road[1] == &"island"
		cv.draw_dashed_line(a, b, Color(1, 1, 1, 0.7) if sea else ink, 3.0, 10.0 if sea else 7.0)
	var font: Font = UiStyle.BODY_FONT
	for id: StringName in PLACES:
		var spec: Array = PLACES[id]
		var at: Vector2 = _at(id)
		var open: bool = is_open_place(id, town_level)
		var here: bool = id == current
		var rad: float = 30.0 if not here else 34.0
		cv.draw_circle(at + Vector2(2, 3), rad, Color(0, 0, 0, 0.35))
		cv.draw_circle(at, rad, Color(0.98, 0.94, 0.84) if open else Color(0.62, 0.62, 0.64))
		cv.draw_arc(at, rad, 0, TAU, 40, Color(0.80, 0.27, 0.18) if here else Color(0.86, 0.66, 0.30), 4.0 if here else 2.5)
		if id == _selected:
			cv.draw_arc(at, rad + 6.0, 0, TAU, 40, Color(1, 1, 1, 0.9), 2.0)
		var pic: Texture2D = Icons.best(String(spec[1]))
		if pic != null:
			cv.draw_texture_rect(pic, Rect2(at - Vector2(rad, rad) * 0.72, Vector2(rad, rad) * 1.44), false,
				Color.WHITE if open else Color(0.45, 0.45, 0.5))
		if not open:
			var lock: Texture2D = Icons.best("lock")
			if lock != null:
				cv.draw_texture_rect(lock, Rect2(at + Vector2(rad * 0.3, rad * 0.2), Vector2(22, 22)), false)
		var label: String = tr(String(spec[0]))
		var ls: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
		var slip := Rect2(at + Vector2(-ls.x * 0.5 - 10, rad + 6), Vector2(ls.x + 20, 26))
		cv.draw_rect(Rect2(slip.position + Vector2(2, 2), slip.size), Color(0, 0, 0, 0.3), true)
		cv.draw_rect(slip, Color(0.98, 0.94, 0.84) if open else Color(0.80, 0.80, 0.80), true)
		cv.draw_rect(slip, Color(0.36, 0.24, 0.14, 0.5), false, 1.0)
		cv.draw_string(font, slip.position + Vector2(10, 19), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.20, 0.13, 0.08))
		if here:
			var yh: String = tr("You are here")
			var ys: Vector2 = font.get_string_size(yh, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			var tag := Rect2(at + Vector2(-ys.x * 0.5 - 8, rad + 36), Vector2(ys.x + 16, 22))  # (under its name)
			cv.draw_rect(tag, Color(0.80, 0.27, 0.18), true)
			cv.draw_string(font, tag.position + Vector2(8, 16), yh, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.97, 0.9))


func _map_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	for id: StringName in PLACES:
		if _at(id).distance_to(mb.position) < 40.0:
			_map.accept_event()
			choose(id)
			return


## A place chosen on the map: its card (Hibi Town's travel popup).
func choose(id: StringName) -> void:
	_selected = id
	_map.queue_redraw()
	if _marks != null:
		_marks.queue_redraw()
	_close_card()
	var spec: Array = PLACES[id]
	var open: bool = is_open_place(id, town_level)
	var card := PanelContainer.new()
	card.name = "PlaceCard"
	card.add_theme_stylebox_override(&"panel", UiPanel.style(&"sheet"))
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	card.add_child(box)
	box.add_child(Icons.close_row(_close_card, 28.0))
	var pic := TextureRect.new()
	pic.texture = Icons.best(String(spec[1]))
	pic.custom_minimum_size = Vector2(72, 72)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(pic)
	var name_l: Label = UiStyle.title(tr(String(spec[0])), 16, Color("ffd27a"))
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_l)
	var about: Label = UiStyle.label(tr(String(spec[3])), 11, UiPanel.TEXT)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size = Vector2(300, 0)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(about)
	if id == current:
		var here: Label = UiStyle.label(tr("You are here"), 12, Color("ffd27a"))
		here.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(here)
	elif not open:
		var why: Label = UiStyle.label(tr("Later") if int(spec[4]) < 0 else tr("Opens at Town level %d") % int(spec[4]), 12, UiStyle.MUTED)
		why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(why)
	else:
		var go: Button = UiStyle.button(tr("Travel"), 13)
		go.name = "Travel"
		go.pressed.connect(func() -> void:
			travel_requested.emit(id)
			close())
		box.add_child(go)
	add_child(card)
	_card = card
	card.reset_size()
	var at: Vector2 = _map.position + _at(id)
	var vp: Vector2 = get_viewport().get_visible_rect().size
	card.position = Vector2(clampf(at.x + 50.0, 10.0, vp.x - card.size.x - 10.0), clampf(at.y - card.size.y * 0.5, 60.0, vp.y - card.size.y - 10.0))


func _close_card() -> void:
	if _card != null and is_instance_valid(_card):
		_card.queue_free()
	_card = null
