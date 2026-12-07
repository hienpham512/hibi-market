class_name GameHud
extends CanvasLayer
## The game's HUD (a view only; game-flow.md section 4, Hibi Town's design system): counters with icons at the top
## left (coins 銭, kitsunebi 狐火, the level badge with its bar, the atmosphere lantern), round picture buttons at the
## bottom right (storehouse, orders, book, shop, build), the current goals as small cards with icons, short messages
## on a pill, the action bubble over what was clicked, and the list window (ActionPanel) for long lists.

signal storehouse_pressed
signal shop_pressed
signal build_pressed
signal orders_pressed
signal book_pressed

var game: GameState
var panel: ActionPanel
var bubble: ActionBubble
var atmosphere: int = 0
var _coins: Label
var _fox: Label
var _level: Label
var _xp: ProgressBar
var _atmos: Label
var _toast: Label
var _toast_pill: PanelContainer
var _hint: Label
var _toast_t: float = 0.0
var _goals: VBoxContainer
var _orders_badge: Control


func _ready() -> void:
	layer = 15
	# --- counters, top left
	var top := HBoxContainer.new()
	top.position = Vector2(12, 40)
	top.add_theme_constant_override(&"separation", 8)
	add_child(top)
	var level_pill := _counter_pill()
	top.add_child(level_pill)
	var level_row := HBoxContainer.new()
	level_row.add_theme_constant_override(&"separation", 4)
	level_pill.add_child(level_row)
	var star := Icons.amount("star", "", 26.0)
	level_row.add_child(star)
	_level = UiStyle.title("", 15)
	_level.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	level_row.add_child(_level)
	_xp = ProgressBar.new()
	_xp.custom_minimum_size = Vector2(70, 12)
	_xp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp.show_percentage = false
	_xp.max_value = 1.0
	level_row.add_child(_xp)
	_coins = _counter(top, "coin")
	_fox = _counter(top, "kitsunebi")
	_atmos = _counter(top, "lantern")
	_atmos.get_parent().get_parent().tooltip_text = tr("Atmosphere: decorations bring more and rarer visitors")
	# --- round buttons, bottom right
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override(&"separation", 10)
	tools.anchor_left = 1.0
	tools.anchor_right = 1.0
	tools.anchor_top = 1.0
	tools.anchor_bottom = 1.0
	tools.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tools.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tools.offset_right = -16
	tools.offset_bottom = -14
	add_child(tools)
	for entry: Array in [["storehouse", tr("Storehouse"), storehouse_pressed, &"default"],
			["orders", tr("Orders"), orders_pressed, &"default"], ["book", tr("Customer Book"), book_pressed, &"default"],
			["shop", tr("Shop"), shop_pressed, &"buy"], ["build", tr("Build (G)"), build_pressed, &"primary"]]:
		var b: Button = Icons.round_button(entry[0], entry[1], 64.0, entry[3])
		var sig: Signal = entry[2]
		b.pressed.connect(func() -> void: sig.emit())
		tools.add_child(b)
		if entry[0] == "orders":
			_orders_badge = Icons.badge_label("0", UiStyle.VERMILION)
			b.add_child(_orders_badge)
	# --- messages
	_toast_pill = PanelContainer.new()
	_toast_pill.add_theme_stylebox_override(&"panel", UiStyle.world_pill())
	_toast_pill.anchor_left = 0.5
	_toast_pill.anchor_right = 0.5
	_toast_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_pill.offset_top = 52
	_toast_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_pill)
	_toast = UiStyle.label("", 12, UiStyle.WORLD_TEXT)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_constant_override(&"outline_size", 5)
	_toast.add_theme_color_override(&"font_outline_color", UiStyle.OUTLINE)
	_toast_pill.add_child(_toast)
	_toast_pill.visible = false
	_hint = UiStyle.label("", 11, UiStyle.WORLD_TEXT)
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.offset_left = -300
	_hint.offset_right = 300
	_hint.offset_top = 92
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_constant_override(&"outline_size", 6)
	_hint.add_theme_color_override(&"font_outline_color", UiStyle.OUTLINE)
	add_child(_hint)
	# --- goals, left
	_goals = VBoxContainer.new()
	_goals.position = Vector2(12, 96)
	_goals.add_theme_constant_override(&"separation", 6)
	add_child(_goals)
	bubble = ActionBubble.new()
	add_child(bubble)
	panel = ActionPanel.new()
	add_child(panel)


func _counter_pill() -> PanelContainer:
	var pill := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(UiStyle.CREAM, 0.95)
	box.border_color = UiStyle.WOOD
	box.set_border_width_all(3)
	box.border_width_bottom = 5
	box.set_corner_radius_all(18)
	box.content_margin_left = 8
	box.content_margin_right = 12
	box.content_margin_top = 2
	box.content_margin_bottom = 3
	box.anti_aliasing = true
	pill.add_theme_stylebox_override(&"panel", box)
	return pill


func _counter(parent: Control, icon_id: String) -> Label:
	var pill := _counter_pill()
	parent.add_child(pill)
	var row := Icons.amount(icon_id, "0", 28.0)
	pill.add_child(row)
	var l := row.get_child(row.get_child_count() - 1) as Label
	l.add_theme_font_override(&"font", UiStyle.title("", 15).get_theme_font(&"font"))
	l.add_theme_font_size_override(&"font_size", UiStyle.text_size(15))
	l.add_theme_color_override(&"font_color", UiStyle.TITLE)
	return l


func _process(delta: float) -> void:
	if game != null:
		_coins.text = str(game.coins)
		_fox.text = str(game.fox)
		_level.text = str(game.level)
		_xp.value = float(game.xp) / float(GameState.xp_for(game.level))
		_atmos.text = str(atmosphere)
		if _orders_badge != null:
			_orders_badge.visible = not game.orders.is_empty()
			((_orders_badge.get_child(0)) as Label).text = str(game.orders.size())
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast_pill.modulate.a = clampf(_toast_t * 2.0, 0.0, 1.0)
		_toast_pill.visible = _toast_t > 0.0


## A short message at the top (a refusal's reason, a level up).
func toast(text: String) -> void:
	_toast.text = text
	_toast_pill.visible = true
	_toast_t = clampf(1.6 + text.length() * 0.06, 2.6, 7.0)  # (long words of welcome stay longer)


## A lasting hint (build mode's keys); empty hides it.
func hint(text: String) -> void:
	_hint.text = text


## The goals as small cards (GamePlay): each {icon, text, have, target, done, claim}. A finished one shows a green
## round claim button with the reward's icon.
func show_goals(entries: Array) -> void:
	if _goals == null:
		return
	for c: Node in _goals.get_children():
		c.queue_free()
	for e: Dictionary in entries:
		var card := PanelContainer.new()
		var box := StyleBoxFlat.new()
		box.bg_color = Color(UiStyle.CREAM, 0.9) if not e.done else Color("e8f6d0")
		box.border_color = UiStyle.WOOD if not e.done else UiStyle.GOOD
		box.set_border_width_all(2)
		box.border_width_bottom = 4
		box.set_corner_radius_all(14)
		box.content_margin_left = 6
		box.content_margin_right = 8
		box.content_margin_top = 3
		box.content_margin_bottom = 4
		box.anti_aliasing = true
		card.add_theme_stylebox_override(&"panel", box)
		card.tooltip_text = String(e.text)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 6)
		card.add_child(row)
		var pic := TextureRect.new()
		pic.texture = Icons.get_icon(String(e.get("icon", "goals")))
		pic.custom_minimum_size = Vector2(34, 34)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(pic)
		var col := VBoxContainer.new()
		col.add_theme_constant_override(&"separation", 0)
		row.add_child(col)
		var text: Label = UiStyle.label(String(e.text), 9)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size = Vector2(150, 0)
		col.add_child(text)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(150, 8)
		bar.show_percentage = false
		bar.max_value = float(e.target)
		bar.value = float(e.have)
		col.add_child(bar)
		if e.done:
			var claim: Callable = e.claim
			var b: Button = Icons.round_button("coin", tr("Claim"), 40.0, &"primary")
			b.pressed.connect(func() -> void: claim.call())
			row.add_child(b)
		_goals.add_child(card)
