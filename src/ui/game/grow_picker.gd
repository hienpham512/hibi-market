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
	panel.offset_left = -300
	panel.offset_right = 300
	panel.offset_top = -210
	panel.offset_bottom = 210
	add_child(panel)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override(&"separation", 10)
	panel.add_child(_body)
	_fill()


func _fill() -> void:
	for c: Node in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var it: ItemData = game.items.get(StringName(item)) as ItemData
	# (D1206: Instant: any number of the good now, growing or not)
	var most: int = PriorityRules.MAX_COUNT
	count = clampi(count, 1, most)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 10)
	var pic := TextureRect.new()
	pic.texture = Icons.best(item)
	pic.custom_minimum_size = Vector2(44, 44)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(pic)
	var t: Label = UiStyle.title(tr("Priority: %s") % (tr(it.display_name) if it != null else item), 15)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var x: Button = UiStyle.close_button()
	x.pressed.connect(queue_free)
	head.add_child(x)
	_body.add_child(head)
	var what: String = PriorityRules.grow_kind(game, item)
	var under: String = tr("plots") if what == "crop" else (tr("trees") if what == "fruit" else tr("animals"))
	_body.add_child(UiStyle.label(tr("Get it now: the time it takes to grow and the seeds to buy, paid in coins (×1.25) and kokorozuke."), 10, Color(UiPanel.TEXT, 0.8)))
	if PriorityRules.instant_price(game, item, 1).x < 0:
		_body.add_child(UiStyle.label(tr("It can't be got on the farm."), 11, Color("ffb070")))
		return
	var minus_sign: String = "−"
	var plus_sign: String = "+"
	var qty := HBoxContainer.new()
	qty.add_theme_constant_override(&"separation", 10)
	qty.add_child(UiStyle.label(tr("How many"), 12))
	var less: Button = UiStyle.button(minus_sign, 13)
	less.custom_minimum_size = Vector2(40, 0)
	less.disabled = count <= 1
	less.pressed.connect(func() -> void:
		count = maxi(1, count - 1)
		_fill())
	qty.add_child(less)
	var n: Label = UiStyle.title(str(count), 16)
	n.custom_minimum_size = Vector2(48, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qty.add_child(n)
	var more: Button = UiStyle.button(plus_sign, 13)
	more.custom_minimum_size = Vector2(40, 0)
	more.disabled = count >= most
	more.pressed.connect(func() -> void:
		count = mini(most, count + 1)
		_fill())
	qty.add_child(more)
	for step: int in [5, 10]:  # (D1206: quick steps)
		var add: Button = UiStyle.button("+%d" % step, 11)
		var st: int = step
		add.disabled = count >= most
		add.pressed.connect(func() -> void:
			count = mini(most, count + st)
			_fill())
		qty.add_child(add)
	_body.add_child(qty)
	var last: int = 0
	var speeds := HBoxContainer.new()
	speeds.add_theme_constant_override(&"separation", 8)
	for s: int in [100]:  # (D1206, the owner: "remove the faster ones, keep only Instant")
		var cost: Vector2i = PriorityRules.grow_price(game, item, count, s)
		var b := Button.new()
		b.custom_minimum_size = Vector2(128, 96)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var chosen: bool = s == speed
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0.32, 0.22, 0.1, 0.85) if chosen else Color(0.1, 0.1, 0.2, 0.6 if state != "hover" else 0.85)
			box.border_color = Color(1.0, 0.82, 0.48, 1.0 if chosen or state == "hover" else 0.25)
			box.set_border_width_all(2 if chosen or state == "hover" else 1)
			box.set_corner_radius_all(10)
			box.draw_center = state != "focus"
			b.add_theme_stylebox_override(state, box)
		var inner := VBoxContainer.new()
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override(&"separation", 3)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(inner)
		var top: Label = UiStyle.label(tr("Instant") if s >= 100 else tr("%d%% faster") % s, 11, Color("ffd27a") if chosen else UiPanel.TEXT)
		top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(top)
		if s < 100:
			var tl: Label = UiStyle.label(tr("all ready in %s") % MakePicker._time(int(round(last * (100 - s) / 100.0))), 9, Color(UiPanel.TEXT, 0.75))
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(tl)
		var coins: Control = Icons.amount("coin", str(cost.x), 20.0, UiPanel.TEXT if game.coins >= cost.x else Color("ffb070"))
		coins.mouse_filter = Control.MOUSE_FILTER_IGNORE
		coins.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inner.add_child(coins)
		if cost.y > 0:
			var k: Control = Icons.amount("kokorozuke", str(cost.y), 20.0, UiPanel.TEXT if game.kokorozuke >= cost.y else Color("ffb070"))
			k.mouse_filter = Control.MOUSE_FILTER_IGNORE
			k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			inner.add_child(k)
		var pick: int = s
		b.pressed.connect(func() -> void:
			speed = pick
			_fill())
		speeds.add_child(b)
	_body.add_child(speeds)
	var cost_now: Vector2i = PriorityRules.grow_price(game, item, count, speed)
	var go: Button = UiStyle.button(tr("Instant"), 13)
	UiStyle.kind(go, &"primary")
	go.disabled = game.coins < cost_now.x or game.kokorozuke < cost_now.y
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func() -> void:
		queue_free()
		on_pick.call(count, speed))
	_body.add_child(go)
