class_name WelcomeStaffCard
extends CanvasLayer
## D783 (the owner: "after hiring staff and choosing their position, a card of congratulations: where they work, at what
## time, with their character and their role's special"): a card over a soft celebration (OmedetoEffect): their
## portrait in a gold ring, their name and role, where they work (the place's picture and name, or the job), their
## hours (by day, by night, or day and night), their special (★ name and what it does) and Got it. Closes on a click,
## the ✕ or Esc; one at a time (GamePlay._show_overlay).

signal closed

var portrait: Texture2D
var who_name: String = ""
var role_name: String = ""
var work_icon: String = ""
var work_name: String = ""
var hours: String = ""
var special_name: String = ""
var special_words: String = ""
var _t: float = 0.0


func _ready() -> void:
	ModalGate.join(self)
	layer = 45
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.5)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(_on_click)
	add_child(shade)
	var fx := OmedetoEffect.new()
	fx.level = 1
	add_child(fx)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var panel: UiPanel = UiPanel.make(&"sheet", Vector4(28, 18, 28, 22))
	panel.custom_minimum_size = Vector2(440, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	centre.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	panel.add_child(col)
	var top := HBoxContainer.new()
	var sub: Label = UiStyle.label(tr("A new member of staff!"), 10, Color(UiPanel.TEXT, 0.75))
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sub)
	var x: Button = UiStyle.close_button()
	x.pressed.connect(close)
	top.add_child(x)
	col.add_child(top)
	# the portrait in a gold ring
	var ring := Panel.new()
	ring.custom_minimum_size = Vector2(120, 120)
	ring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.16, 0.12, 0.2, 1)
	box.border_color = Color("ffd27a")
	box.set_border_width_all(4)
	box.set_corner_radius_all(60)
	box.shadow_color = Color(1.0, 0.82, 0.48, 0.45)
	box.shadow_size = 14
	ring.add_theme_stylebox_override(&"panel", box)
	var face := TextureRect.new()
	face.texture = portrait
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.offset_left = 8
	face.offset_top = 8
	face.offset_right = -8
	face.offset_bottom = -8
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ring.add_child(face)
	col.add_child(ring)
	var name_l: Label = UiStyle.title(tr("Welcome, %s!") % who_name, 18)
	name_l.add_theme_color_override(&"font_color", Color("ffd27a"))
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_l)
	var role_l: Label = UiStyle.label(role_name, 11, Color(UiPanel.TEXT, 0.8))
	role_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(role_l)
	col.add_child(_line(work_icon if not work_icon.is_empty() else "shop", tr("Works at"), work_name))
	col.add_child(_line("clock", tr("Hours"), hours))
	if not special_name.is_empty():
		col.add_child(_line("star", tr("Special"), "★ " + special_name + ("  ·  " + special_words if not special_words.is_empty() else "")))
	var ok: Button = UiStyle.button(tr("Got it"), 13)
	UiStyle.kind(ok, &"primary")
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(close)
	col.add_child(ok)
	panel.pivot_offset = Vector2(220, 220)
	panel.scale = Vector2.ONE * 0.4
	var pop := panel.create_tween()
	pop.tween_property(panel, "scale", Vector2.ONE * 1.05, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(panel, "scale", Vector2.ONE, 0.16)


func _line(icon_id: String, label: String, value: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var pic := TextureRect.new()
	pic.texture = Icons.best(icon_id)
	if Icons.is_line(icon_id):
		pic.material = Icons.glow_material(&"default")
	pic.custom_minimum_size = Vector2(40, 40)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(pic)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(UiStyle.label(label, 9, Color(UiPanel.TEXT, 0.6)))
	var v: Label = UiStyle.label(value, 12, UiPanel.TEXT)
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.custom_minimum_size = Vector2(300, 0)
	words.add_child(v)
	row.add_child(words)
	return row


func _process(delta: float) -> void:
	_t += delta


func _on_click(e: InputEvent) -> void:
	# (D1011, the owner: "a pop-up closes only with its close button or Esc, not a click": a click does nothing)
	pass


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER] and _t > 0.6:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()
