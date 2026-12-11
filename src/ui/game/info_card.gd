class_name InfoCard
extends CanvasLayer
## Polish-01 items 5, 38 (a view only): the details of one thing (a good, a decoration, a building): its picture and
## name, then lines of facts with pictures (buy price, sell price and any special, grow time and yield, where it is
## made, from what and how long, what it does). Opens over a store window, which stays; ✕ or Esc closes it.

var icon_id: String = ""
var title_text: String = ""
var lines: Array = []  # [icon id, words, value]


func _ready() -> void:
	ModalGate.join(self)
	layer = 44
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.72)  # (over a store window: the window behind fades back)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			queue_free())
	add_child(shade)
	var card: UiPanel = UiPanel.make(&"sheet", Vector4(24, 14, 24, 20))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(420, 0)
	add_child(card)
	var solid := (card.get_theme_stylebox(&"panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	if solid != null:  # (over a window: a solid sheet, so nothing behind shows through the words)
		solid.bg_color.a = 0.97
		card.add_theme_stylebox_override(&"panel", solid)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 12)
	col.add_child(head)
	var pic := TextureRect.new()
	pic.texture = Icons.best(icon_id)
	pic.custom_minimum_size = Vector2(64, 64)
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
	x.pressed.connect(queue_free)
	head.add_child(x)
	for line: Array in lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 10)
		var p := TextureRect.new()
		p.texture = Icons.best(String(line[0]))
		p.custom_minimum_size = Vector2(28, 28)
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if Icons.is_line(String(line[0])):
			p.material = Icons.glow_material(&"default")
		row.add_child(p)
		var w: Label = UiStyle.label(String(line[1]), 11, Color(UiPanel.TEXT, 0.8))
		w.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(w)
		var v: Label = UiStyle.title(String(line[2]), 12, Color("ffd27a"))
		v.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		row.add_child(v)
		col.add_child(row)
	UiMotion.pop_in(card, 0.9)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		get_viewport().set_input_as_handled()
		queue_free()
