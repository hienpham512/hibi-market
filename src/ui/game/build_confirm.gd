class_name BuildConfirm
extends Control
## Polish-03 #7 (the owner: "Discard and Done open a confirmation modal; if the session includes items bought in the
## shop, the confirmation shows the total cost and a list (item, quantity, price); the player chooses to pay or not"):
## the build mode's question on the way out, in the lantern-night look: a title, a line of what happens, the cart's
## list (picture, name, ×quantity, price) with its total (red when the coins are short), and the choices. A view only.

const WIDTH: float = 420.0

var _done: Callable
## D893 (the owner: "show an icon with how many the player has and how many are needed; the icons not too small"):
## what a choice costs as big pictures, each "have / need" (red when short): [[icon id, have, need]]; any short, the main
## choice ("go" or "pay") is off.
var needs: Array = []


## `lines`: [[icon, name, qty, price each]]; `choices`: [[id, words]] left to right (the last is the main one).
static func open(parent: Node, title_text: String, text: String, lines: Array, total: int, coins: int, choices: Array,
		on_answer: Callable, need_list: Array = []) -> BuildConfirm:
	var popup := BuildConfirm.new()
	popup.name = "BuildConfirm"
	popup._done = on_answer
	popup.needs = need_list
	popup._build(title_text, text, lines, total, coins, choices)
	var layer := CanvasLayer.new()
	layer.layer = 60
	parent.add_child(layer)
	layer.add_child(popup)
	popup.tree_exited.connect(layer.queue_free)
	return popup


func _build(title_text: String, text: String, lines: Array, total: int, coins: int, choices: Array) -> void:
	ModalGate.join(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.08, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var card := UiPanel.make(&"sheet", Vector4(22, 18, 22, 18))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(WIDTH, 0)
	add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	card.add_child(col)
	col.add_child(Icons.close_row(func() -> void: answer("back")))
	var head: Label = UiStyle.title(title_text, 16, UiPanel.TEXT)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var note: Label = UiStyle.label(text, 11, UiPanel.TEXT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(WIDTH - 44, 0)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(note)
	var short_any: bool = false
	if not needs.is_empty():  # (D893: each cost a big picture, have / need under it)
		var flow := HFlowContainer.new()
		flow.alignment = FlowContainer.ALIGNMENT_CENTER
		flow.add_theme_constant_override(&"h_separation", 18)
		flow.add_theme_constant_override(&"v_separation", 10)
		flow.custom_minimum_size = Vector2(WIDTH - 44, 0)
		col.add_child(flow)
		for nd: Array in needs:
			var have: int = int(nd[1])
			var need: int = int(nd[2])
			var short: bool = have < need
			short_any = short_any or short
			var tile := VBoxContainer.new()
			tile.add_theme_constant_override(&"separation", 2)
			tile.alignment = BoxContainer.ALIGNMENT_CENTER
			var pic := TextureRect.new()
			pic.texture = Icons.best(String(nd[0]))
			pic.custom_minimum_size = Vector2(56, 56)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			Icons._clickable(pic, String(nd[0]))  # (D919: its details on a click, its name on hover)
			tile.add_child(pic)
			var n: Label = UiStyle.label("%s / %s" % [_short_num(have), _short_num(need)], 12, Color("ff8a72") if short else Color("9fd88a"))
			n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tile.add_child(n)
			flow.add_child(tile)
	if not lines.is_empty():
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(WIDTH - 44, mini(lines.size(), 5) * 44.0)
		col.add_child(scroll)
		var list := VBoxContainer.new()
		list.name = "CartList"
		list.add_theme_constant_override(&"separation", 4)
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		for line: Array in lines:
			var row := HBoxContainer.new()
			row.add_theme_constant_override(&"separation", 10)
			list.add_child(row)
			var pic := TextureRect.new()
			pic.texture = Icons.best(String(line[0]))
			pic.custom_minimum_size = Vector2(38, 38)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(pic)
			var item_name: Label = UiStyle.label(String(line[1]), 11, UiPanel.TEXT)
			item_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			item_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			item_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			item_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(item_name)
			var qty: Label = UiStyle.label("×%d" % int(line[2]), 11, UiPanel.TEXT)
			qty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			qty.custom_minimum_size = Vector2(44, 0)
			row.add_child(qty)
			var price: Label = UiStyle.label(Money.t("%d銭") % (int(line[2]) * int(line[3])), 11, Color("ffd27a"))
			price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			price.custom_minimum_size = Vector2(80, 0)
			row.add_child(price)
		var short: bool = total > coins
		var sum: Label = UiStyle.label(Money.t(tr("Total: %d銭")) % total + ("   " + tr("(not enough coins)") if short else ""), 13,
			Color("ff8a72") if short else Color("ffd27a"))
		sum.name = "Total"
		sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		col.add_child(sum)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 12)
	col.add_child(buttons)
	for c: Array in choices:
		var b: Button = UiStyle.night_button(String(c[1]), 13)
		b.name = "Choice_" + String(c[0])
		b.custom_minimum_size = Vector2(112, 40)
		var id: String = String(c[0])
		b.pressed.connect(func() -> void: answer(id))
		if id == "pay" and total > coins:
			b.disabled = true
		if id in ["go", "pay"] and short_any:  # (D893: something short)
			b.disabled = true
		buttons.add_child(b)
	UiMotion.pop_in(card)


static func _short_num(n: int) -> String:
	return "%.1fk" % (n / 1000.0) if n >= 10000 else str(n)


func answer(choice: String) -> void:
	if _done.is_valid():
		_done.call(choice)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		answer("back")
