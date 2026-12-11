class_name TradeCard
extends CanvasLayer
## Polish-01 items 6–7 (a view only): the confirmation before a purchase, a sale or a trade (what goes, what comes, the
## money after; Confirm or Cancel), or the reward card after a claim (everything it gave). Changes come from StateDiff.

signal decided(yes: bool)

var title_text: String = ""
var changes: Array = []        # [kind, id, amount]
var coins_after: int = -1
var reward: bool = false
var names: Callable            # (kind, id) -> String


func _ready() -> void:
	ModalGate.join(self)
	layer = 46
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var card: UiPanel = UiPanel.make(&"sheet", Vector4(26, 14, 26, 20))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(400, 0)
	add_child(card)
	var solid := (card.get_theme_stylebox(&"panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	if solid != null:  # (over a window: a solid sheet, so nothing behind shows through the words)
		solid.bg_color.a = 0.97
		card.add_theme_stylebox_override(&"panel", solid)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	card.add_child(col)
	var head := HBoxContainer.new()
	var t: Label = UiStyle.title(title_text, 17)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.add_child(t)
	var x: Button = Icons.round_button("close", tr("Close (Esc)"), 30.0)
	x.pressed.connect(_answer.bind(false))
	head.add_child(x)
	col.add_child(head)
	for c: Array in changes:
		col.add_child(_line(c))
	if coins_after >= 0 and not reward:
		var after: Label = UiStyle.label(tr("Money after") + "  " + Money.t("%d銭") % coins_after, 11, Color(UiPanel.TEXT, 0.75))
		after.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		col.add_child(after)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 14)
	col.add_child(buttons)
	if reward:
		var ok: Button = UiStyle.button(tr("Got it"), 12)
		UiStyle.kind(ok, &"primary")
		ok.pressed.connect(_answer.bind(true))
		buttons.add_child(ok)
	else:
		var no: Button = UiStyle.button(tr("Cancel"), 12)
		no.pressed.connect(_answer.bind(false))
		buttons.add_child(no)
		var yes: Button = UiStyle.button(tr("Confirm"), 12)
		UiStyle.kind(yes, &"primary")
		yes.pressed.connect(_answer.bind(true))
		buttons.add_child(yes)
	UiMotion.pop_in(card, 0.9)


func _line(c: Array) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	var kind: String = String(c[0])
	var amount: int = int(c[2])
	var icon_id: String = "coin" if kind == "coins" else ("kokorozuke" if kind == "kokorozuke" else String(c[1]))
	var pic := TextureRect.new()
	pic.texture = Icons.best(icon_id) if Icons.best(icon_id) != null else Icons.best("catalog_" + icon_id)
	pic.custom_minimum_size = Vector2(36, 36)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(pic)
	var name_text: String = tr("Coins") if kind == "coins" else (tr("Kokorozuke") if kind == "kokorozuke" else
		(String(names.call(kind, String(c[1]))) if names.is_valid() else String(c[1])))
	var n: Label = UiStyle.label(name_text, 12)
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(n)
	var amt: String = ("+" if amount > 0 else "−") + str(absi(amount))
	if kind == "coins":
		amt = Money.t(("+%d銭" if amount > 0 else "−%d銭")) % absi(amount)
	elif kind == "kokorozuke":
		amt = Money.t(("+%d心付" if amount > 0 else "−%d心付")) % absi(amount)
	var a: Label = UiStyle.title(amt, 13, Color("8fd694") if amount > 0 else Color("ff9a8a"))
	a.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(a)
	return row


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.keycode == KEY_ESCAPE:
			_answer(false)
		elif key.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_answer(true)
		get_viewport().set_input_as_handled()


func _answer(yes: bool) -> void:
	decided.emit(yes)
	queue_free()
