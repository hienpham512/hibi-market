class_name CatchCard
extends CanvasLayer
## D512 (the owner: "when the player has caught it, they choose to sell it or keep it on the farm, where pets run
## around"): the animal just caught, its picture, its name and how rare it is, and two choices: Keep as a pet, or Sell
## for its price. ✕ or Esc: later (it waits among the catches). A view only: `on_keep` / `on_sell` ask the rules.

signal closed

var icon_id: String = ""
var title_text: String = ""
var tier_text: String = ""
var tier_colour: Color = Color.WHITE
var price: int = 0
var kokoro: int = 0  # (D1182: what it also brings in kokorozuke)
var on_keep: Callable
var on_sell: Callable


func _ready() -> void:
	ModalGate.join(self)
	layer = 44
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var card: UiPanel = UiPanel.make(&"sheet", Vector4(26, 16, 26, 22))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(380, 0)
	add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	card.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var x: Button = Icons.round_button("close", tr("Later (Esc)"), 30.0)
	x.pressed.connect(close)
	top.add_child(x)
	var pic := TextureRect.new()
	pic.texture = Icons.best(icon_id)
	pic.custom_minimum_size = Vector2(150, 150)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	var t: Label = UiStyle.title(title_text, 18)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(t)
	if not tier_text.is_empty():
		var tl: Label = UiStyle.label(tier_text, 11, tier_colour)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		col.add_child(tl)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 14)
	col.add_child(row)
	var keep: Button = UiStyle.button(tr("Keep as a pet"), 12)
	keep.icon = Icons.best("heart")
	keep.add_theme_constant_override(&"icon_max_width", 20)
	keep.custom_minimum_size = Vector2(160, 42)
	keep.pressed.connect(func() -> void:
		if on_keep.is_valid():
			on_keep.call()
		close())
	row.add_child(keep)
	var sell: Button = UiStyle.night_button(Money.t(tr("Sell · %d銭 +%d心付")) % [price, kokoro], 12)
	sell.custom_minimum_size = Vector2(170, 42)
	sell.pressed.connect(func() -> void:
		if on_sell.is_valid():
			on_sell.call()
		close())
	row.add_child(sell)
	var note: Label = UiStyle.label(tr("A pet lives on the farm: feed it and pet it, and now and then it brings you something."), 9, Color(UiPanel.TEXT, 0.7))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(330, 0)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(note)
	UiMotion.pop_in(card, 0.9)


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
