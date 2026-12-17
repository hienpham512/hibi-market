class_name BuyPopup
extends Control
## D188, the owner: "improve the store, make it like Hibi Town's store modal and buy: details, action buttons (add
## quantity…)". Like Hibi Town's BuyPopup (one way to buy from an item card), in HIBI Market's lantern-night look: a
## shade over the screen and a panel with the item's picture, its name, what it is, how many the player has, how many
## to buy (−, +, Max), the price and the total (red when short of coins), Cancel and Buy. Nothing is bought from the
## card itself; the request goes through GamePlay (the server decides). A view only.
##
## BuyPopup.ask(parent, {icon, title, note, owned, price, unit, most, coins}, on_confirm(quantity)).

signal answered(quantity: int)  # (0: cancelled)

const WIDTH: float = 340.0

var price: int = 0
var most: int = 99
var coins: int = 0
var gain: Callable
var kokoro: bool = false
var count: int = 1
var _done: Callable
var _count: Label
var _total: Label
var _buy: Button
var _less: Button
var _more: Button


static func ask(parent: Node, options: Dictionary, on_confirm: Callable) -> BuyPopup:
	var popup := BuyPopup.new()
	popup.price = int(options.get("price", 0))
	popup.coins = int(options.get("coins", 0))
	popup.kokoro = bool(options.get("kokoro", false))  # (D505: priced in kokorozuke)
	popup.most = maxi(1, int(options.get("most", 99)))
	popup.gain = options.get("gain", Callable())  # (D930: what the player gets for n, shown in place of a price)
	popup._done = on_confirm
	popup._build(options)
	var layer := CanvasLayer.new()  # (its own top layer: always over the store's window)
	layer.layer = 60
	parent.add_child(layer)
	layer.add_child(popup)
	popup.tree_exited.connect(layer.queue_free)
	return popup


func _build(options: Dictionary) -> void:
	ModalGate.join(self)  # (polish-01 item 34)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.08, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			answer(0))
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
	col.add_child(Icons.close_row(func() -> void: answer(0)))  # (11 Dec: every pop-up has its ✕)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 14)
	col.add_child(head)
	var pic := TextureRect.new()
	pic.texture = Icons.best(String(options.get("icon", "")))
	pic.custom_minimum_size = Vector2(84, 84)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(pic)
	var names := VBoxContainer.new()
	names.add_theme_constant_override(&"separation", 4)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	names.add_child(UiStyle.title(String(options.get("title", "")), 16, UiPanel.TEXT))
	var owned := UiStyle.label(tr("You have %d") % int(options.get("owned", 0)), 11, UiPanel.TEXT.darkened(0.15))
	names.add_child(owned)
	var unit := String(options.get("unit", ""))
	if not unit.is_empty():
		names.add_child(UiStyle.label(unit, 11, Color("ffd27a")))
	var note := UiStyle.label(String(options.get("note", "")), 11, UiPanel.TEXT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(WIDTH - 44, 0)
	col.add_child(note)
	# how many: −, the count, +, Max
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 10)
	col.add_child(row)
	_less = UiStyle.night_button("−", 16)
	_less.custom_minimum_size = Vector2(44, 38)
	_less.pressed.connect(func() -> void: set_count(count - 1))
	row.add_child(_less)
	_count = UiStyle.title("", 18, UiPanel.TEXT)
	_count.custom_minimum_size = Vector2(56, 0)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_count)
	_more = UiStyle.night_button("+", 16)
	_more.custom_minimum_size = Vector2(44, 38)
	_more.pressed.connect(func() -> void: set_count(count + 1))
	row.add_child(_more)
	var max_b := UiStyle.night_button(tr("Max"), 12)
	max_b.custom_minimum_size = Vector2(64, 38)
	max_b.pressed.connect(func() -> void: set_count(affordable()))
	row.add_child(max_b)
	_total = UiStyle.label("", 13, Color("ffd27a"))
	_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_total)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 14)
	col.add_child(buttons)
	var cancel := UiStyle.night_button(tr("Cancel"), 13)
	cancel.custom_minimum_size = Vector2(120, 40)
	cancel.pressed.connect(func() -> void: answer(0))
	buttons.add_child(cancel)
	_buy = UiStyle.night_button(String(options.get("buy_text", tr("Buy"))), 13)  # (polish-03 #5: "Add to cart" in build mode)
	_buy.custom_minimum_size = Vector2(140, 40)
	_buy.pressed.connect(func() -> void: answer(count))
	buttons.add_child(_buy)
	_sync()
	UiMotion.pop_in(card)


## How many the player can afford (at least one, at most `most`).
func affordable() -> int:
	if price <= 0:  # (D930, the owner: "Max does nothing": nothing to pay, all of them)
		return most
	return clampi(coins / price, 1, most)


func set_count(value: int) -> void:
	count = clampi(value, 1, most)
	_sync()


func _sync() -> void:
	_count.text = str(count)
	var total: int = price * count
	var short: bool = total > coins
	if gain.is_valid():  # (D930: a gift, not a purchase: what comes back)
		_total.text = String(gain.call(count))
		_total.add_theme_color_override(&"font_color", Color(0.7, 0.85, 1.0))
		_buy.disabled = false
		_less.disabled = count <= 1
		_more.disabled = count >= most
		return
	_total.text = Money.t(tr("Total: %d心付") if kokoro else tr("Total: %d銭")) % total \
		+ ("   " + (tr("(not enough kokorozuke)") if kokoro else tr("(not enough coins)")) if short else "")
	_total.add_theme_color_override(&"font_color", Color("ff8a72") if short else Color("ffd27a"))
	_buy.disabled = short
	_less.disabled = count <= 1
	_more.disabled = count >= most


func answer(quantity: int) -> void:
	answered.emit(quantity)
	if quantity > 0 and _done.is_valid():
		_done.call(quantity)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		answer(0)
