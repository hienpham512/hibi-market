class_name DayOverCard
extends CanvasLayer
## D589 (the owner, a picture of the "Day 89 is over…" line: "make it a modal shown to the player"): a market day closed
## (a view only): the day, what it earned, how many goods sold, the wages paid; See the report opens the day's report.
## Got it, its ✕, a click beside it or a key closes it.

signal closed

var _x: Button
signal report_pressed

var day: int = 1
var earned: String = ""  # (money already written with its marks: Money.t)
var sold: int = 0
var wages: String = ""


func _ready() -> void:
	ModalGate.join(self)
	layer = 40
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.07, 0.04, 0.2)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	# (D1011, the owner: "a pop-up closes only with its close button or Esc, not a click outside": the shade only
	# blocks the world)
	add_child(shade)
	var card: UiPanel = UiPanel.make(&"sheet", Vector4(28, 16, 28, 18))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(card)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 10)
	col.custom_minimum_size = Vector2(340, 0)
	card.add_child(col)
	var xrow: HBoxContainer = Icons.close_row(_close)
	col.add_child(xrow)
	_x = xrow.get_node("Close") as Button
	CloseCountdown.lock(_x, 3.0)  # (D1295, the owner: "add the Esc countdown to the daily report": ✕ any time, Esc after 3 s)
	var moon := TextureRect.new()
	moon.texture = Icons.line_texture("moon")
	moon.material = Icons.glow_material(&"active")
	moon.custom_minimum_size = Vector2(52, 52)
	moon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	moon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	col.add_child(moon)
	var title: Label = UiStyle.title(tr("Day %d is over") % day, 20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var facts := HBoxContainer.new()
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_theme_constant_override(&"separation", 26)
	facts.add_child(_fact(tr("Earned"), earned, Color("ffd27a")))
	facts.add_child(_fact(tr("Sold"), str(sold), UiStyle.TEXT))
	facts.add_child(_fact(tr("Wages"), wages, UiStyle.MUTED))
	col.add_child(facts)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 12)
	var see: Button = UiStyle.button(tr("See the report"), 13)
	UiStyle.kind(see, &"primary")
	see.name = "SeeReport"
	see.custom_minimum_size = Vector2(160, 38)
	see.pressed.connect(func() -> void:
		report_pressed.emit()
		_close())
	buttons.add_child(see)
	# (D1025, the owner: "remove Got it: the ✕ closes it")
	col.add_child(buttons)
	UiMotion.pop_in(card, 0.8)


func _fact(label: String, value: String, colour: Color) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	var v: Label = UiStyle.title(value, 18, colour)
	v.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(v)
	var l: Label = UiStyle.label(label, 10, UiStyle.MUTED)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return box


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:  # (D1011: Esc only, not any key)
		get_viewport().set_input_as_handled()
		if CloseCountdown.open(_x):  # (D1295)
			_close()


func _close() -> void:
	closed.emit()
	queue_free()
