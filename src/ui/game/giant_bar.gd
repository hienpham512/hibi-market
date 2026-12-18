class_name GiantBar
extends CanvasLayer
## D1126 (docs/events.md Phase 2): while a giant spirit visits, its banner at the top (its picture, name, the night's
## strength, the satisfaction meter) and, at the bottom, the liked items the player has (picture, name, how many, a
## star on favourites): pick one, then click the giant to throw it; Feed gives enough at once. A view only: GiantEvent
## owns the rules side.

signal picked(item: String)
signal feed_pressed
signal bell_pressed  # (D1131: the temple bell)

const COLOUR: Color = Color(0.62, 0.46, 0.84)

var _meter: ProgressBar
var _meter_text: Label
var _items: HBoxContainer
var _feed: Button
var _selected: String = ""
var _title: Label
var _bell: Button


func _ready() -> void:
	layer = 18
	var top := CenterContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 96
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var banner: UiPanel = UiPanel.make(&"sheet", Vector4(16, 8, 16, 10))
	banner.custom_minimum_size = Vector2(380, 0)
	top.add_child(banner)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	banner.add_child(row)
	var pic := TextureRect.new()
	pic.name = "Portrait"
	pic.custom_minimum_size = Vector2(52, 52)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	_title = UiStyle.label("", 13, Color("e0c8ff"))
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(_title)
	_meter = ProgressBar.new()
	_meter.custom_minimum_size = Vector2(260, 16)
	_meter.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("ffb36a")
	fill.set_corner_radius_all(8)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.35)
	back.set_corner_radius_all(8)
	_meter.add_theme_stylebox_override(&"fill", fill)
	_meter.add_theme_stylebox_override(&"background", back)
	col.add_child(_meter)
	_meter_text = UiStyle.label("", 9, Color(UiPanel.TEXT, 0.75))
	_meter_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(_meter_text)
	var bottom := CenterContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -250  # (D1134: above the bottom bar, never over it)
	bottom.offset_bottom = -132
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom)
	var tray: UiPanel = UiPanel.make(&"sheet", Vector4(12, 8, 12, 8))
	tray.mouse_filter = Control.MOUSE_FILTER_STOP
	bottom.add_child(tray)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override(&"separation", 10)
	tray.add_child(trow)
	var hint: Label = UiStyle.label(tr("Pick, then click the giant"), 9, Color(UiPanel.TEXT, 0.7))
	hint.custom_minimum_size = Vector2(90, 0)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trow.add_child(hint)
	_items = HBoxContainer.new()
	_items.add_theme_constant_override(&"separation", 8)
	trow.add_child(_items)
	_feed = UiStyle.button(tr("Feed"), 12)
	UiStyle.kind(_feed, &"primary")
	_feed.focus_mode = Control.FOCUS_NONE
	_feed.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_feed.tooltip_text = tr("Give it enough at once (favourites first)")
	_feed.pressed.connect(func() -> void: feed_pressed.emit())
	trow.add_child(_feed)
	_bell = UiStyle.button(tr("Ring the bell"), 12)  # (D1131: a temple standing: a strong push, a long cooldown)
	_bell.focus_mode = Control.FOCUS_NONE
	_bell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bell.icon = Icons.best("bell")
	_bell.add_theme_constant_override(&"icon_max_width", 24)  # (D1134: the bell was drawn huge)
	_bell.tooltip_text = tr("The temple bell pushes the giant back (it does not fill its meter)")
	_bell.pressed.connect(func() -> void: bell_pressed.emit())
	_bell.visible = false
	trow.add_child(_bell)


## Its picture, its name and the night's strength.
func set_giant(name_text: String, strength_text: String, portrait: Texture2D) -> void:
	_title.text = "%s  ·  %s" % [name_text, strength_text]
	(find_child("Portrait", true, false) as TextureRect).texture = portrait


func set_meter(value: float, need: float) -> void:
	_meter.max_value = need
	_meter.value = minf(value, need)
	_meter_text.text = tr("Satisfied %d%%") % int(round(100.0 * clampf(value / maxf(need, 0.001), 0.0, 1.0)))


## The liked items: [[id, have, favourite]]; the picked one lit.
func set_items(list: Array) -> void:
	for c: Node in _items.get_children():
		c.queue_free()
	for e: Array in list:
		var id: String = String(e[0])
		var have: int = int(e[1])
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.button_pressed = id == _selected
		b.disabled = have <= 0
		b.icon = Icons.best(id)  # (D1134: the good's picture over its count, each tile the same size)
		b.add_theme_constant_override(&"icon_max_width", 40)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(68, 70)
		b.text = ("★ " if bool(e[2]) else "") + "×%d" % have
		if b.button_pressed:  # (the picked one lit)
			b.modulate = Color(1.15, 1.05, 0.8)
		b.tooltip_text = Icons.name_of(id) + ("  ·  " + tr("Favourite") if bool(e[2]) else "")
		b.add_theme_font_size_override(&"font_size", 11)
		b.pressed.connect(func() -> void:
			_selected = id
			picked.emit(id))
		_items.add_child(b)
	_feed.disabled = list.all(func(e: Array) -> bool: return int(e[1]) <= 0)


## D1131: the bell's button: shown when a temple stands; its wait in seconds (0 ready).
func set_bell(shown: bool, wait: int) -> void:
	_bell.visible = shown
	_bell.disabled = wait > 0
	_bell.text = tr("Ring the bell") if wait <= 0 else tr("Bell in %ds") % wait


func selected() -> String:
	return _selected
