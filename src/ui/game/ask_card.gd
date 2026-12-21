class_name AskCard
extends CanvasLayer
## Polish-05 (D1258): a plain question with two answers ("Leave the island?" → Sail back / Stay), a view only. Closes
## on its buttons, the ✕ or Esc (= no). `decided` gives true for yes.

signal decided(yes: bool)

var icon_id: String = "ship"
var title_text: String = ""
var body_text: String = ""
var yes_text: String = ""
var no_text: String = ""
var _done: bool = false


func _ready() -> void:
	ModalGate.join(self)
	layer = 46
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var card: UiPanel = UiPanel.make(&"sheet", Vector4(24, 14, 24, 20))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(400, 0)
	add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 12)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 12)
	col.add_child(head)
	var pic := TextureRect.new()
	pic.texture = Icons.best(icon_id)
	pic.custom_minimum_size = Vector2(56, 56)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(pic)
	var t: Label = UiStyle.title(title_text, 17)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.add_child(t)
	var x: Button = Icons.round_button("close", tr("Close (Esc)"), 30.0)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.pressed.connect(func() -> void: _answer(false))
	head.add_child(x)
	if not body_text.is_empty():
		var b: Label = UiStyle.label(body_text, 12, Color(UiPanel.TEXT, 0.85))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(360, 0)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		col.add_child(b)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override(&"separation", 10)
	col.add_child(row)
	var no: Button = UiStyle.button(no_text if not no_text.is_empty() else tr("Not now"), 13)
	no.pressed.connect(func() -> void: _answer(false))
	row.add_child(no)
	var yes: Button = UiStyle.button(yes_text if not yes_text.is_empty() else tr("Yes"), 13)
	UiStyle.kind(yes, &"primary")
	yes.pressed.connect(func() -> void: _answer(true))
	row.add_child(yes)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_answer(false)


func _answer(yes: bool) -> void:
	if _done:
		return
	_done = true
	decided.emit(yes)
	queue_free()
