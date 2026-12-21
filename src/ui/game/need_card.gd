class_name NeedCard
extends CanvasLayer
## D788 (the owner, on "This needs a Saw" as a passing message: "a card saying there is no saw, with its picture, buy it
## or such, opening the right store at the right section"): what is missing (its picture large), why it is needed and
## how many uses one gives, and a button to where it is sold (the store's section, its card blinking), or Not now.
## Closes on a click outside, the ✕ or Esc; one at a time (GamePlay._show_overlay).

signal closed

var icon_id: String = ""
var title_text: String = ""
var body: String = ""
var go_words: String = ""
var on_go: Callable
## D1329: the closing button's words ("" "Not now"): a card that only tells something says "Lovely" instead.
var later_words: String = ""


func _ready() -> void:
	ModalGate.join(self)
	layer = 46
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	# (D1011, the owner: "a pop-up closes only with its close button or Esc, not a click outside": the shade only
	# blocks the world)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var panel: UiPanel = UiPanel.make(&"sheet", Vector4(26, 16, 26, 22))
	panel.custom_minimum_size = Vector2(400, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	centre.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	panel.add_child(col)
	var top := HBoxContainer.new()
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var x: Button = UiStyle.close_button()
	x.pressed.connect(close)
	top.add_child(x)
	col.add_child(top)
	var pic := TextureRect.new()
	pic.texture = Icons.best(icon_id)
	if Icons.is_line(icon_id):
		pic.material = Icons.glow_material(&"default")
	pic.custom_minimum_size = Vector2(110, 110)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic.modulate = Color(1, 1, 1, 0.9)
	if pic.texture != null:  # (D1092: no picture, no empty space for one at the top)
		col.add_child(pic)
	else:
		pic.free()
	var t: Label = UiStyle.title(title_text, 17)
	t.add_theme_color_override(&"font_color", Color("ffd27a"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var b: Label = UiStyle.label(body, 11, Color(UiPanel.TEXT, 0.85))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(340, 0)
	col.add_child(b)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 12)
	var later: Button = UiStyle.button(later_words if not later_words.is_empty() else tr("Not now"), 12)
	if not on_go.is_valid() and not later_words.is_empty():
		UiStyle.kind(later, &"primary")
	later.pressed.connect(close)
	row.add_child(later)
	if on_go.is_valid():
		var go: Button = UiStyle.button(go_words, 13)
		UiStyle.kind(go, &"primary")
		go.icon = Icons.best("shop")
		go.add_theme_constant_override(&"icon_max_width", 22)
		go.pressed.connect(func() -> void:
			close()
			on_go.call())
		row.add_child(go)
	col.add_child(row)
	UiMotion.pop_in(panel, 0.9)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()
