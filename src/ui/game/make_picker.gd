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
## D1231: where it is made (the workshop's name), said under the good's name.
var place_name: String = ""
var _body: VBoxContainer


static func open(from: Node, state: GameState, rc: RecipeData, picked: Callable, where: String = "") -> void:
	var p := MakePicker.new()
	p.game = state
	p.recipe = rc
	p.place_name = where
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


## D1231 (the owner: "change Priority order to a word that fits, and make this window look better"): Make now: the
## good large with its name and workshop; how many (− n + Max); what it uses, each a tile with have/need (what is
## short is made too, said); one price panel; one button with the price on it.
func _fill() -> void:
	for c: Node in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var item: ItemData = game.items.get(recipe.output) as ItemData
	var good_name: String = tr(item.display_name) if item != null else String(recipe.output)
	# the good: its picture large in a soft ring, its name, where it is made
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 14)
	var ring := PanelContainer.new()
	var rb := StyleBoxFlat.new()
	rb.bg_color = Color(1.0, 0.85, 0.55, 0.1)
	rb.border_color = Color(1.0, 0.82, 0.48, 0.55)
	rb.set_border_width_all(2)
	rb.set_corner_radius_all(40)
	rb.content_margin_left = 8
	rb.content_margin_right = 8
	rb.content_margin_top = 8
	rb.content_margin_bottom = 8
	ring.add_theme_stylebox_override(&"panel", rb)
	var pic := TextureRect.new()
	pic.texture = Icons.best(String(recipe.output))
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
	var t: Label = UiStyle.title(good_name, 18)
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	names.add_child(t)
	var sub: Label = UiStyle.label((tr("Made at %s") % place_name + "  ·  " if not place_name.is_empty() else "")
		+ tr("ready in your storehouse at once"), 10, Color(UiPanel.TEXT, 0.7))
	sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	names.add_child(sub)
	head.add_child(names)
	var x: Button = UiStyle.close_button()
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.pressed.connect(queue_free)
	head.add_child(x)
	_body.add_child(head)
	_body.add_child(_rule())
	# how many
	var step: int = maxi(1, recipe.output_count)
	var made: int = PriorityRules.batches(recipe, count) * recipe.output_count
	var qty := HBoxContainer.new()
	qty.add_theme_constant_override(&"separation", 12)
	qty.alignment = BoxContainer.ALIGNMENT_CENTER
	var how: Label = UiStyle.label(tr("How many"), 12, Color(UiPanel.TEXT, 0.8))
	how.custom_minimum_size = Vector2(96, 0)
	qty.add_child(how)
	var minus_sign: String = "−"
	var plus_sign: String = "+"
	var less: Button = UiStyle.button(minus_sign, 14)
	less.custom_minimum_size = Vector2(44, 40)
	less.disabled = count <= step
	less.pressed.connect(func() -> void:
		count = maxi(step, count - step)
		_fill())
	qty.add_child(less)
	var n: Label = UiStyle.title(str(made), 20)
	n.custom_minimum_size = Vector2(56, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qty.add_child(n)
	var more: Button = UiStyle.button(plus_sign, 14)
	more.custom_minimum_size = Vector2(44, 40)
	more.disabled = count + step > PriorityRules.MAX_COUNT
	more.pressed.connect(func() -> void:
		count = mini(PriorityRules.MAX_COUNT, count + step)
		_fill())
	qty.add_child(more)
	# D995 (the owner: "a max button next to the plus"); D1236 ("not by the ingredients only: by the coins and the night
	# coins too"): the most the money allows, what is short made too
	var most: int = maxi(step, PriorityRules.most_affordable(game, String(recipe.output), step))
	var max_b: Button = UiStyle.button(tr("Max"), 12)
	max_b.custom_minimum_size = Vector2(70, 40)
	max_b.tooltip_text = tr("As many as your coins and kokorozuke allow")
	max_b.disabled = most == count
	max_b.pressed.connect(func() -> void:
		count = most
		_fill())
	qty.add_child(max_b)
	_body.add_child(qty)
	# what it uses
	var need: Dictionary = PriorityRules.needs(recipe, count)
	var uses := VBoxContainer.new()
	uses.add_theme_constant_override(&"separation", 6)
	var uses_l: Label = UiStyle.label(tr("It uses"), 10, Color(UiPanel.TEXT, 0.7))
	uses_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	uses.add_child(uses_l)
	var tiles := HFlowContainer.new()
	tiles.alignment = FlowContainer.ALIGNMENT_CENTER
	tiles.add_theme_constant_override(&"h_separation", 18)
	var have_all: bool = true
	for k: Variant in need:
		var have: int = game.count(StringName(String(k)))
		var ok: bool = have >= int(need[k])
		have_all = have_all and ok
		tiles.add_child(Icons.item_tile(String(k), "%d/%d" % [mini(have, int(need[k])), int(need[k])], 44.0,
			UiStyle.GOOD if ok else Color("ffb070")))
	uses.add_child(tiles)
	# D1039 (the owner: "this can be instant, counting the rush for the ingredients as well"): what is short is made too
	var rush_short: bool = not have_all and PriorityRules.short_seconds(game, recipe, count) >= 0
	# (D1236: ×2 with everything in the storehouse, ×3 when what is short is made too: said)
	var note: Label = UiStyle.label(tr("What you don't have is made too, in the price.") + "  " + tr("Price ×3.") if not have_all
		else tr("Everything is in your storehouse.") + "  " + tr("Price ×2."), 9, Color("ffd27a") if not have_all else UiStyle.GOOD.lightened(0.3))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	uses.add_child(note)
	_body.add_child(uses)
	_body.add_child(_rule())
	# the price
	var cost: Vector2i = PriorityRules.price(game, recipe, count, 100)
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
		prow.add_child(Icons.amount("kokorozuke", str(cost.y), 28.0, UiPanel.TEXT if game.fox >= cost.y else Color("ffb070")))
	price.add_child(prow)
	_body.add_child(price)
	# the button
	var can_make: bool = have_all or rush_short
	var go: Button = UiStyle.button(tr("Make %d now") % made, 14)
	UiStyle.kind(go, &"primary")
	go.custom_minimum_size = Vector2(220, 46)
	go.disabled = not can_make or game.coins < cost.x or game.fox < cost.y
	if not can_make:
		go.tooltip_text = tr("Not enough in the storehouse to make it")
	elif game.coins < cost.x or game.fox < cost.y:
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


## A time: "1:05:00" past an hour, else "5:00".
static func _time(seconds: int) -> String:
	if seconds >= 3600:
		return "%d:%02d:%02d" % [seconds / 3600, (seconds / 60) % 60, seconds % 60]
	return "%d:%02d" % [seconds / 60, seconds % 60]
