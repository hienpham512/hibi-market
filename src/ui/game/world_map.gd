class_name WorldMap
extends CanvasLayer
## D496 (the owner: "the map button opens a window that doesn't look good at all; maybe a map picture in Japanese style
## with the locations on it"; chose an illustrated ezu map): an old-Japanese painted map (assets/ui/art/map/
## ezu_world.svg: washi paper, ink-wash mountains, the river and lake, the woods, the farm's fields, the market's roofs,
## the sea and its island, gold kasumi clouds) fitted to the screen, a pin on each place: its picture in a round
## lantern and a name plate (You are here / Travel / the Town level it opens at / Later). A pin of an open place travels
## (`on_travel(place)`); ✕, Esc or a click outside closes. The places and their rules are PlaceList's. A view only.

signal closed

## D781 (the owner: "redraw the map: like a real painting by a professional artist"): painted in watercolour and ink
## with the game's own pictures set in (tools/paint/paint_ezu_map.py); the old drawn one is ezu_world.svg.
const ART: String = "res://assets/ui/art/map/ezu_world_painted.png"
const ART_SIZE: Vector2 = Vector2(1600, 1000)
## Where each place is on the map (shares of its width and height).
## (beside their landmarks, never over them: the farmhouse, the roofs, the peaks stay seen)
const PINS: Dictionary = {&"farm": Vector2(0.20, 0.62), &"market": Vector2(0.55, 0.45), &"forest": Vector2(0.12, 0.40),
	&"mountain": Vector2(0.66, 0.14), &"island": Vector2(0.74, 0.87)}
const MARGIN: float = 0.06

var current: StringName = &""
var level: int = 1
var on_travel: Callable
var _map: TextureRect
var _pins: Dictionary = {}  # place -> Control
var _close: Button
var _title: PanelContainer
## D787 (the owner: "the icons on the map float up and down, glowing when highlighted; animate the painting"): each
## pin's resting place, its bob's phase, and the one under the mouse.
var _base: Dictionary = {}   # place -> Vector2
var _hover: StringName = &""
var _t: float = 0.0


func _ready() -> void:
	layer = 36
	set_meta(&"fits_itself", true)  # (D1212: a full screen sized by itself: ModalFit leaves it be)
	ModalGate.join(self)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.08, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			close())
	add_child(shade)
	_map = TextureRect.new()
	_map.texture = load(ART) as Texture2D
	_map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map.stretch_mode = TextureRect.STRETCH_SCALE
	_map.mouse_filter = Control.MOUSE_FILTER_STOP  # (a click on the paper itself does nothing)
	add_child(_map)
	if not UiMotion.is_reduced():  # (D787: the painting breathes: mist, waves, the river's glints, birds)
		var life := MapLife.new()
		life.set_anchors_preset(Control.PRESET_FULL_RECT)
		_map.add_child(life)
	_title = UiPanel.make(&"tag", Vector4(18, 6, 18, 7))
	var t: Label = UiStyle.title(GameLanguage.t("Places"), 15, UiPanel.TEXT)
	_title.add_child(t)
	add_child(_title)
	for id: StringName in PlaceList.PLACES:
		var pin: Control = _make_pin(id)
		_pins[id] = pin
		add_child(pin)
	_close = Icons.round_button("close", GameLanguage.t("Close (Esc)"), 34.0)
	_close.pressed.connect(close)
	add_child(_close)
	get_viewport().size_changed.connect(_layout)
	_layout.call_deferred()
	if not UiMotion.is_reduced():  # (it unrolls: a soft fade and a small rise)
		for c: Node in get_children():
			if c is CanvasItem:
				(c as CanvasItem).modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		for c: Node in get_children():
			if c is CanvasItem:
				tw.tween_property(c, ^"modulate:a", 1.0, 0.3)


## The map as large as the screen allows (its own shape kept), the pins on it.
func _layout() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var room: Vector2 = vp * (1.0 - MARGIN * 2.0)
	var k: float = minf(room.x / ART_SIZE.x, room.y / ART_SIZE.y)
	var size: Vector2 = ART_SIZE * k
	_map.size = size
	_map.position = (vp - size) * 0.5
	for id: StringName in _pins:
		var pin := _pins[id] as Control
		var at: Vector2 = _map.position + size * (PINS.get(id, Vector2(0.5, 0.5)) as Vector2)
		pin.reset_size()
		pin.position = at - Vector2(pin.size.x * 0.5, 28.0)
		pin.pivot_offset = Vector2(pin.size.x * 0.5, 28.0)
		_base[id] = pin.position
	_close.position = _map.position + Vector2(size.x - 50.0, 14.0)
	_title.reset_size()
	_title.position = _map.position + Vector2(size.x * 0.5 - _title.size.x * 0.5, -_title.size.y * 0.5 + 10.0)


## A place's pin: its picture in a round lantern, and under it a plate with its name and what you can do.
func _make_pin(id: StringName) -> Control:
	var spec: Array = PlaceList.PLACES[id]
	var open: bool = PlaceList.is_open_place(id, level)
	var here: bool = id == current
	var can_go: bool = open and not here
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b: Button = Icons.round_button(String(spec[1]), GameLanguage.t(String(spec[2])), 56.0,
		&"primary" if here else &"default", "", "", false, true)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.disabled = not open  # (where you are stays lit: it just doesn't travel)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_go else Control.CURSOR_ARROW
	var place: StringName = id
	b.mouse_entered.connect(func() -> void: _lit(place, true))  # (D787: lifted and glowing under the mouse)
	b.mouse_exited.connect(func() -> void: _lit(place, false))
	b.pressed.connect(func() -> void:
		if can_go:
			close()
			if on_travel.is_valid():
				on_travel.call(place))
	col.add_child(b)
	var plate: UiPanel = UiPanel.make(&"tag", Vector4(12, 3, 12, 4))
	if here:  # (you are here: the plate lit)
		var lit: StyleBoxFlat = UiPanel.style(&"tag", Vector4(12, 3, 12, 4))
		lit.border_color = Color(UiPanel.GLOW, 0.95)
		lit.shadow_color = Color(UiPanel.GLOW, 0.45)
		lit.shadow_size = 10
		plate.add_theme_stylebox_override(&"panel", lit)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", -2)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n: Label = UiStyle.title(GameLanguage.t(String(spec[0])), 13, UiPanel.TEXT)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_child(n)
	var line: Label = UiStyle.label(PlaceList.line_for(id, current, level), 9,
		Color("ffd59a") if here or can_go else Color(UiPanel.TEXT, 0.6))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_child(line)
	plate.add_child(words)
	col.add_child(plate)
	if not open:
		col.modulate = Color(0.75, 0.75, 0.8, 0.8)  # (not yet: quieter)
	return col


## D787: a pin under the mouse grows a little and glows gold; back again when it leaves.
func _lit(place: StringName, on: bool) -> void:
	var pin := _pins.get(place) as Control
	if pin == null:
		return
	_hover = place if on else (&"" if _hover == place else _hover)
	var open: bool = PlaceList.is_open_place(place, level)
	var calm: Color = Color.WHITE if open else Color(0.75, 0.75, 0.8, 0.8)
	var tw := pin.create_tween().set_parallel(true)
	tw.tween_property(pin, ^"scale", Vector2.ONE * (1.14 if on else 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pin, ^"modulate", Color(1.3, 1.18, 0.9, 1.0) if on and open else calm, 0.18)


## D787: the pins float, each at its own pace; the one under the mouse rises a little more.
func _process(delta: float) -> void:
	if UiMotion.is_reduced():
		return
	_t += delta
	var k: int = 0
	for id: StringName in _pins:
		k += 1
		if not _base.has(id):
			continue
		var bob: float = sin(_t * 1.7 + k * 1.3) * 4.0 - (6.0 if id == _hover else 0.0)
		(_pins[id] as Control).position = (_base[id] as Vector2) + Vector2(0, bob)


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and (key.keycode == KEY_ESCAPE or Controls.pressed(event, &"hibi_map")):
		get_viewport().set_input_as_handled()
		close()
