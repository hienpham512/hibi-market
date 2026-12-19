class_name GrowPicker
extends CanvasLayer
## D762 (the owner: "priority on the farm for crops, the orchard and the animals' goods too"): a sheet over the window
## that opened it: the good, how many of the plots, trees or animals under way for it (the soonest first), then the
## speeds as cards (25%, 50%, 75% faster, Instant) with when the last of them will be ready and the price, and Rush.
## `on_pick(count, speed)`: speed 100 is Instant.

var game: GameState
var item: String = ""
var count: int = 1
var speed: int = 100
var on_pick: Callable
var _body: VBoxContainer


static func open(from: Node, state: GameState, good: String, picked: Callable) -> void:
	var p := GrowPicker.new()
	p.game = state
	p.item = good
	p.count = 1
	p.on_pick = picked
	var host: Node = from
	while host != null and not host is CanvasLayer:
		host = host.get_parent()
	p.layer = maxi(60, (host as CanvasLayer).layer + 1 if host != null else 60)
	from.get_tree().root.add_child(p)


func _ready() -> void:
	ModalGate.join(self)  # (D709: one pop-up at a time)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.08, 0.5)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var panel: UiPanel = UiPanel.make(&"sheet", Vector4(26, 20, 26, 22))
	panel.custom_minimum_size = Vector2(520, 0)
	centre.add_child(panel)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override(&"separation", 14)
	panel.add_child(_body)
	_fill()
	UiMotion.pop_in(panel, 0.94)


## D1235 (the owner: "change every Priority to Make now, and its window"): Make now for a crop, a fruit or an animal's
## good, laid out as MakePicker (D1231): the good large in a ring, Make now, its name, where it comes from; How many
## (− n + +5 +10); what is in the price; one price panel; one button "Make n now".
func _fill() -> void:
	for c: Node in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var it: ItemData = game.items.get(StringName(item)) as ItemData
	var most: int = PriorityRules.MAX_COUNT
	count = clampi(count, 1, most)
	var what: String = PriorityRules.grow_kind(game, item)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 14)
	var ring := PanelContainer.new()
	var rb := StyleBoxFlat.new()
	rb.bg_color = Color(1.0, 0.85, 0.55, 0.1)
	rb.border_color = Color(1.0, 0.82, 0.48, 0.55)
	rb.set_border_width_all(2)
	rb.set_corner_radius_all(40)
	for side: String in ["left", "right", "top", "bottom"]:
		rb.set("content_margin_" + side, 8)
	ring.add_theme_stylebox_override(&"panel", rb)
	var pic := TextureRect.new()
	pic.texture = Icons.best(item)
	pic.custom_minimum_size = Vector2(62, 62)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ring.add_child(pic)
	head.add_child(ring)
	var names := VBoxContainer.new()
	names.add_theme_constant_override(&"separation", 2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_child(UiStyle.label(tr("Make now"), 10, Color("ffd27a")))
	var t: Label = UiStyle.title(tr(it.display_name) if it != null else item, 18)
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	names.add_child(t)
	var from: String = tr("Grown on the farm") if what == "crop" else (tr("From the orchard") if what == "fruit" else tr("From the animals"))
	var sub: Label = UiStyle.label(from + "  ·  " + tr("ready in your storehouse at once"), 10, Color(UiPanel.TEXT, 0.7))
	sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	names.add_child(sub)
	head.add_child(names)
	var x: Button = UiStyle.close_button()
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.pressed.connect(queue_free)
	head.add_child(x)
	_body.add_child(head)
	_body.add_child(_rule())
	if PriorityRules.instant_price(game, item, 1).x < 0:
		var no: Label = UiStyle.label(tr("It can't be got on the farm."), 12, Color("ffb070"))
		no.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_body.add_child(no)
		return
	var minus_sign: String = "−"
	var plus_sign: String = "+"
	var qty := HBoxContainer.new()
	qty.add_theme_constant_override(&"separation", 12)
	qty.alignment = BoxContainer.ALIGNMENT_CENTER
	var how: Label = UiStyle.label(tr("How many"), 12, Color(UiPanel.TEXT, 0.8))
	how.custom_minimum_size = Vector2(96, 0)
	qty.add_child(how)
	var less: Button = UiStyle.button(minus_sign, 14)
	less.custom_minimum_size = Vector2(44, 40)
	less.disabled = count <= 1
	less.pressed.connect(func() -> void:
		count = maxi(1, count - 1)
		_fill())
	qty.add_child(less)
	var n: Label = UiStyle.title(str(count), 20)
	n.custom_minimum_size = Vector2(56, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qty.add_child(n)
	var more: Button = UiStyle.button(plus_sign, 14)
	more.custom_minimum_size = Vector2(44, 40)
	more.disabled = count >= most
	more.pressed.connect(func() -> void:
		count = mini(most, count + 1)
		_fill())
	qty.add_child(more)
	for step: int in [5, 10]:  # (D1206: quick steps)
		var add: Button = UiStyle.button("+%d" % step, 12)
		add.custom_minimum_size = Vector2(54, 40)
		var st: int = step
		add.disabled = count >= most
		add.pressed.connect(func() -> void:
			count = mini(most, count + st)
			_fill())
		qty.add_child(add)
	# (D1236, the owner: "Max by the coins and the night coins"): as many as the money allows
	var can: int = maxi(1, PriorityRules.most_affordable(game, item))
	var max_b: Button = UiStyle.button(tr("Max"), 12)
	max_b.custom_minimum_size = Vector2(70, 40)
	max_b.tooltip_text = tr("As many as your coins and kokorozuke allow")
	max_b.disabled = can == count
	max_b.pressed.connect(func() -> void:
		count = can
		_fill())
	qty.add_child(max_b)
	_body.add_child(qty)
	var note: Label = UiStyle.label(tr("The time it takes to grow and the seeds to buy are in the price.") + "  " + tr("Price ×3."), 10, Color(UiPanel.TEXT, 0.7))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(note)
	_body.add_child(_rule())
	var cost: Vector2i = PriorityRules.grow_price(game, item, count, 100)
	var price := PanelContainer.new()
	var pb := StyleBoxFlat.new()
	pb.bg_color = Color(0.3, 0.2, 0.08, 0.55)
	pb.border_color = Color(1.0, 0.82, 0.48, 0.7)
	pb.set_border_width_all(1)
	pb.set_corner_radius_all(12)
	pb.content_margin_left = 18
	pb.content_margin_right = 18
	pb.content_margin_top = 10
	pb.content_margin_bottom = 10
	price.add_theme_stylebox_override(&"panel", pb)
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override(&"separation", 22)
	prow.alignment = BoxContainer.ALIGNMENT_CENTER
	prow.add_child(UiStyle.label(tr("Price"), 11, Color(UiPanel.TEXT, 0.8)))
	prow.add_child(Icons.amount("coin", str(cost.x), 28.0, UiPanel.TEXT if game.coins >= cost.x else Color("ffb070")))
	if cost.y > 0:
		prow.add_child(Icons.amount("kokorozuke", str(cost.y), 28.0, UiPanel.TEXT if game.kokorozuke >= cost.y else Color("ffb070")))
	price.add_child(prow)
	_body.add_child(price)
	var go: Button = UiStyle.button(tr("Make %d now") % count, 14)
	UiStyle.kind(go, &"primary")
	go.custom_minimum_size = Vector2(220, 46)
	go.disabled = game.coins < cost.x or game.kokorozuke < cost.y
	if go.disabled:
		go.tooltip_text = tr("Not enough coins or kokorozuke")
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func() -> void:
		queue_free()
		on_pick.call(count, 100))
	_body.add_child(go)


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(UiPanel.GLOW, 0.2)
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
