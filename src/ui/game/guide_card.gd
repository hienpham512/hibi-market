class_name GuideCard
extends CanvasLayer
## A first-time guide (D267; a view only): its picture, title and a few lines, with a ✕ and "Got it". A key, the ✕,
## the button or a click outside closes it.

signal closed

var icon_id: String = ""
var title_text: String = ""
var lines: PackedStringArray = []


func _ready() -> void:
	# D978 (the owner: "this kind of card may pop up over the current window, with a darker background, without closing
	# it"): it shows over the window it came with (never stacked: the window stays open behind a darker shade)
	set_meta(&"modal_free", true)
	ModalGate.join(self)  # (polish-01 item 34: while open, the world gets no input)
	layer = 40
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	# (D1011, the owner: "a pop-up closes only with its close button or Esc, not a click outside": the shade only
	# blocks the world)
	add_child(shade)
	var card: UiPanel = UiPanel.make(&"sheet", Vector4(26, 16, 26, 22))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(440, 0)
	add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 12)
	col.add_child(head)
	var pic := TextureRect.new()
	pic.texture = Icons.best(icon_id)
	if Icons.is_line(icon_id):
		pic.material = Icons.glow_material(&"active")
	pic.custom_minimum_size = Vector2(56, 56)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(pic)
	var t: Label = UiStyle.title(title_text, 17)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(t)
	var x: Button = Icons.round_button("close", tr("Close (Esc)"), 30.0)
	x.pressed.connect(_close)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(x)
	for line: String in lines:
		var l: Label = UiStyle.label(line, 11, UiPanel.TEXT)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # (translated by GamePlay)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(420, 0)
		col.add_child(l)
	var ok: Button = UiStyle.button(tr("Got it"), 12)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(_close)
	col.add_child(ok)
	UiMotion.pop_in(card, 0.85)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:  # (D1011: Esc only, not any key)
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	closed.emit()
	queue_free()
