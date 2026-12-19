class_name MakePicker
extends CanvasLayer
## D757 (the owner: "priority making on the farm for coins: the player puts a quantity and picks how much faster; the
## shorter the time, the more it costs; Instant for coins and kokorozuke"): a sheet over the window that opened it:
## the good and its workshop, how many (− / +), what that takes from the storehouse, then the speeds as cards (25%,
## 50%, 75% faster, Instant) each with its time and price, and Order. `on_pick(count, speed)`: speed 100 is Instant.

var game: GameState
var recipe: RecipeData
var count: int = 1
var speed: int = 100
var on_pick: Callable
var _body: VBoxContainer


static func open(from: Node, state: GameState, rc: RecipeData, picked: Callable) -> void:
	var p := MakePicker.new()
	p.game = state
	p.recipe = rc
	p.count = maxi(1, rc.output_count)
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
	panel.offset_top = -230
	panel.offset_bottom = 230
	add_child(panel)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override(&"separation", 10)
	panel.add_child(_body)
	_fill()


func _fill() -> void:
	for c: Node in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var item: ItemData = game.items.get(recipe.output) as ItemData
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 10)
	var pic := TextureRect.new()
	pic.texture = Icons.best(String(recipe.output))
	pic.custom_minimum_size = Vector2(44, 44)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(pic)
	var t: Label = UiStyle.title(tr("Priority order: %s") % (tr(item.display_name) if item != null else String(recipe.output)), 15)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var x: Button = UiStyle.close_button()
	x.pressed.connect(queue_free)
	head.add_child(x)
	_body.add_child(head)
	_body.add_child(UiStyle.label(tr("It gets a place of its own in the workshop, beside what is making there."), 10, Color(UiPanel.TEXT, 0.8)))
	# how many
	var step: int = maxi(1, recipe.output_count)
	var made: int = PriorityRules.batches(recipe, count) * recipe.output_count
	var qty := HBoxContainer.new()
	qty.add_theme_constant_override(&"separation", 10)
	qty.add_child(UiStyle.label(tr("How many"), 12))
	var minus_sign: String = "−"
	var plus_sign: String = "+"
	var less: Button = UiStyle.button(minus_sign, 13)
	less.custom_minimum_size = Vector2(40, 0)
	less.disabled = count <= step
	less.pressed.connect(func() -> void:
		count = maxi(step, count - step)
		_fill())
	qty.add_child(less)
	var n: Label = UiStyle.title(str(made), 16)
	n.custom_minimum_size = Vector2(48, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qty.add_child(n)
	var more: Button = UiStyle.button(plus_sign, 13)
	more.custom_minimum_size = Vector2(40, 0)
	more.disabled = count + step > PriorityRules.MAX_COUNT
	more.pressed.connect(func() -> void:
		count = mini(PriorityRules.MAX_COUNT, count + step)
		_fill())
	qty.add_child(more)
	# D995 (the owner: "a max button next to the plus"): as many as the storehouse has what it takes for (up to the most)
	var most: int = step
	var c: int = step
	while c <= PriorityRules.MAX_COUNT:
		var enough: bool = true
		var needs: Dictionary = PriorityRules.needs(recipe, c)
		for k: Variant in needs:
			enough = enough and game.count(StringName(String(k))) >= int(needs[k])
		if not enough:
			break
		most = c
		c += step
	var max_b: Button = UiStyle.button(tr("Max"), 12)
	max_b.custom_minimum_size = Vector2(64, 0)
	max_b.tooltip_text = tr("As many as your storehouse has what it takes for")
	max_b.disabled = most == count
	max_b.pressed.connect(func() -> void:
		count = most
		_fill())
	qty.add_child(max_b)
	_body.add_child(qty)
	# what it takes
	var need: Dictionary = PriorityRules.needs(recipe, count)
	var takes := HFlowContainer.new()
	takes.add_theme_constant_override(&"h_separation", 14)
	takes.add_child(UiStyle.label(tr("It takes"), 10, Color(UiPanel.TEXT, 0.75)))
	var have_all: bool = true
	for k: Variant in need:
		var have: int = game.count(StringName(String(k)))
		var ok: bool = have >= int(need[k])
		have_all = have_all and ok
		takes.add_child(Icons.amount(String(k), "%d/%d" % [mini(have, int(need[k])), int(need[k])], 26.0,
			UiStyle.GOOD if ok else Color("ffb070")))
	_body.add_child(takes)
	# D1039 (the owner: "this can be instant, counting the rush for the ingredients as well"): Instant rushes what is short
	var rush_short: bool = not have_all and PriorityRules.short_seconds(game, recipe, count) >= 0
	# how fast
	var speeds := HBoxContainer.new()
	speeds.add_theme_constant_override(&"separation", 8)
	var whole: int = PriorityRules.normal_seconds(game, recipe, count)
	for s: int in [100]:  # (D1206, the owner: "remove the faster ones, keep only Instant")
		var cost: Vector2i = PriorityRules.price(game, recipe, count, s)
		var time_text: String = tr("Instant") if s >= 100 else _time(maxi(5, int(round(whole * (100 - s) / 100.0))))
		var b := Button.new()
		b.custom_minimum_size = Vector2(128, 112 if rush_short else 96)  # (D1066: room for "with what's missing", no overflow)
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
		if s >= 100 and rush_short:
			var with_l: Label = UiStyle.label(tr("with what's missing"), 9, Color(UiPanel.TEXT, 0.75))
			with_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			with_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(with_l)
		if s < 100:
			var tl: Label = UiStyle.label(time_text, 9, Color(UiPanel.TEXT, 0.75))
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(tl)
		var coins: Control = Icons.amount("coin", str(cost.x), 20.0, UiPanel.TEXT if game.coins >= cost.x else Color("ffb070"))
		coins.mouse_filter = Control.MOUSE_FILTER_IGNORE
		coins.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inner.add_child(coins)
		if cost.y > 0:
			var k: Control = Icons.amount("kokorozuke", str(cost.y), 20.0, UiPanel.TEXT if game.fox >= cost.y else Color("ffb070"))
			k.mouse_filter = Control.MOUSE_FILTER_IGNORE
			k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			inner.add_child(k)
		var pick: int = s
		b.pressed.connect(func() -> void:
			speed = pick
			_fill())
		speeds.add_child(b)
	_body.add_child(speeds)
	var cost_now: Vector2i = PriorityRules.price(game, recipe, count, speed)
	var go: Button = UiStyle.button(tr("Order"), 13)
	UiStyle.kind(go, &"primary")
	var can_make: bool = have_all or (speed >= 100 and rush_short)
	go.disabled = not can_make or game.coins < cost_now.x or game.fox < cost_now.y
	if not can_make:
		go.tooltip_text = tr("Not enough in the storehouse to make it") + ("\n" + tr("Instant rushes what's missing too") if rush_short else "")
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func() -> void:
		queue_free()
		on_pick.call(count, speed))
	_body.add_child(go)


## A time: "1:05:00" past an hour, else "5:00".
static func _time(seconds: int) -> String:
	if seconds >= 3600:
		return "%d:%02d:%02d" % [seconds / 3600, (seconds / 60) % 60, seconds % 60]
	return "%d:%02d" % [seconds / 60, seconds % 60]
