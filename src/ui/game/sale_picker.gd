class_name SalePicker
extends CanvasLayer
## D757 (the owner: "a good put first, on sale at least 10% off: the more off, the faster it sells"; a slider 10–90%):
## a small sheet over the window that opened it: the good, a slider for how much off, what it then sells for and how
## much more it draws, Put on sale (or Change) and Take off sale, with a ✕. `on_pick(pct)`: 0 takes it off sale.

var item: ItemData
var price: int = 0           # (what it sells for now, before the sale)
var current: int = 0         # (its sale now, 0: none)
var on_pick: Callable


## Opens the sheet one layer over `from`'s window.
static func open(from: Node, good: ItemData, sells_for: int, now_pct: int, picked: Callable) -> void:
	var p := SalePicker.new()
	p.item = good
	p.price = sells_for
	p.current = now_pct
	p.on_pick = picked
	var host: Node = from
	while host != null and not host is CanvasLayer:
		host = host.get_parent()
	p.layer = maxi(60, (host as CanvasLayer).layer + 1 if host != null else 60)
	from.get_tree().root.add_child(p)


func _ready() -> void:
	ModalGate.join(self)  # (D709: one pop-up at a time)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.08, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var panel: UiPanel = UiPanel.make(&"sheet", Vector4(22, 16, 22, 18))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.offset_left = -220
	panel.offset_right = 220
	panel.offset_top = -150
	panel.offset_bottom = 150
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 12)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 10)
	var pic := TextureRect.new()
	pic.texture = Icons.best(String(item.id))
	pic.custom_minimum_size = Vector2(44, 44)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(pic)
	var t: Label = UiStyle.title(tr("On sale: %s") % tr(item.display_name), 15)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(t)
	var x: Button = UiStyle.close_button()
	x.pressed.connect(queue_free)
	head.add_child(x)
	col.add_child(head)
	col.add_child(UiStyle.label(tr("Customers take it first. The more off, the faster it sells."), 10, Color(UiPanel.TEXT, 0.8)))
	var big: Label = UiStyle.title("", 22)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(big)
	var slider := HSlider.new()
	slider.min_value = PriorityRules.SALE_MIN
	slider.max_value = PriorityRules.SALE_MAX
	slider.step = PriorityRules.SALE_STEP
	slider.value = current if current > 0 else 20
	slider.custom_minimum_size = Vector2(380, 28)
	slider.focus_mode = Control.FOCUS_NONE
	col.add_child(slider)
	var info: Label = UiStyle.label("", 10, Color(UiPanel.TEXT, 0.85))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(info)
	var paint := func(v: float) -> void:
		var pct: int = int(v)
		big.text = "−%d%%" % pct
		info.text = Money.t(tr("Sells for %d銭 (was %d銭)  ·  draws ×%.1f customers")) % [
			maxi(1, int(round(price * (100 - pct) / 100.0))), price, 1.0 + pct / 100.0 * PriorityRules.SALE_DRAW]
	paint.call(slider.value)
	slider.value_changed.connect(paint)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 12)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	if current > 0:
		var off: Button = UiStyle.button(tr("Take off sale"), 12)
		off.pressed.connect(func() -> void:
			queue_free()
			on_pick.call(0))
		buttons.add_child(off)
	var ok: Button = UiStyle.button(tr("Change") if current > 0 else tr("Put on sale"), 12)
	UiStyle.kind(ok, &"primary")
	ok.pressed.connect(func() -> void:
		queue_free()
		on_pick.call(int(slider.value)))
	buttons.add_child(ok)
	col.add_child(buttons)
