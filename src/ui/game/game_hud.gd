class_name GameHud
extends CanvasLayer
## The game's HUD (a view only; game-flow.md section 4): frosted-glass pieces that let the world show through, after
## cozy games' light interfaces. Top left: the level badge and one bar of counters (coins 銭, kitsunebi 狐火, the
## atmosphere lantern). Top right: the clock and the menu button. Left: the chapter's goals on a card that folds away.
## Bottom right: a dock of round picture buttons (storehouse, orders, book, shop, build). Messages on a glass pill;
## the action bubble over what was clicked; the list window (ActionPanel) for long lists.

signal storehouse_pressed
signal shop_pressed
signal build_pressed
signal orders_pressed
signal book_pressed
signal staff_pressed
signal today_pressed
signal menu_pressed
signal photo_pressed
## The market's sign: open the market, or close it (D102).
signal market_pressed
## Turn the view a quarter round (-1 left, +1 right); right-drag or Q / E turn freely, all the way round.
signal turn_pressed(direction: int)
signal tools_pressed  # (D187: the farm's tool bar, on demand)


var game: GameState
var panel: ActionPanel
var bubble: ActionBubble
var atmosphere: int = 0
var _coins: Label
var _fox: Label
var _level: Label
var _xp: ProgressBar
var _atmos: Label
var _clock: Label
var _weather: Label
var _toast: Label
var _toast_pill: UiPanel
var _hint: Label
var _toast_t: float = 0.0
var _goals_card: UiPanel
var _goals: VBoxContainer
var _goals_title: Label
var _goals_folded: bool = true  # (D187: folded to its title until opened: fewer things on the screen)
var _goal_entries: Array = []
var _orders_badge: Control
var _today_badge: Control
var rings: OrderRings
var _dock: Dictionary = {}
var _more_row: GridContainer
var _more_card: UiPanel
var _more_button: Button
var _more_badge: Control
## A scene or a card is over the game (GamePlay sets it): the side pieces step aside.
var overlay_open: bool = false
## Other pop-ups that close when another opens (the Customer Book, the build catalogue…): callables, registered by
## whoever opens them (the owner, 8 Dec: one pop-up at a time).
var closers: Array[Callable] = []
var _market_sign: UiPanel
var _market_text: Label
var _market_button: Button
var _market_ring: TimeRing
var _market_preview: HBoxContainer
var _preview_key: String = ""
var _market_key: String = ""
var _shown_coins: float = -1.0
var _shown_fox: float = -1.0


func _ready() -> void:
	layer = 15
	# --- top left: the level badge, the counters
	var top := HBoxContainer.new()
	top.position = Vector2(14, 12)
	top.add_theme_constant_override(&"separation", 10)
	add_child(top)
	var badge: UiPanel = UiPanel.make(&"tag", Vector4(8, 5, 14, 6))
	top.add_child(badge)
	var lv := HBoxContainer.new()
	lv.add_theme_constant_override(&"separation", 6)
	badge.add_child(lv)
	var star := Control.new()
	star.custom_minimum_size = Vector2(34, 34)
	lv.add_child(star)
	var star_pic := TextureRect.new()
	star_pic.texture = Icons.line_texture("star")
	star_pic.material = Icons.glow_material(&"active")
	star_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	star.add_child(star_pic)
	_level = UiStyle.title("", 14, Color("fffaf0"))
	_level.add_theme_constant_override(&"outline_size", 6)
	_level.add_theme_color_override(&"font_outline_color", Color(0.45, 0.25, 0.05))
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_level.set_anchors_preset(Control.PRESET_FULL_RECT)
	_level.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	star.add_child(_level)
	var lv_col := VBoxContainer.new()
	lv_col.alignment = BoxContainer.ALIGNMENT_CENTER
	lv_col.add_theme_constant_override(&"separation", 1)
	lv.add_child(lv_col)
	var lv_name: Label = UiStyle.label(tr("Market level"), 8, Color(UiPanel.TEXT, 0.8))
	lv_col.add_child(lv_name)
	_xp = _bar(84.0)
	lv_col.add_child(_xp)
	var wallet: UiPanel = UiPanel.make(&"tag", Vector4(12, 6, 16, 6))
	var counters := HBoxContainer.new()
	counters.add_theme_constant_override(&"separation", 16)
	wallet.add_child(counters)
	_coins = _counter(counters, "coin", tr("Coins"))
	_fox = _counter(counters, "kitsunebi", tr("Kitsunebi (from spirits at night)"))
	_atmos = _counter(counters, "lantern", tr("Atmosphere: decorations bring more and rarer visitors"))
	# --- top right: the clock, the menu
	var right := HBoxContainer.new()
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -14
	right.offset_top = 12
	right.add_theme_constant_override(&"separation", 8)
	add_child(right)
	right.add_child(wallet)  # (top right: the counters, the clock, the menu)
	var clock_pill: UiPanel = UiPanel.make(&"tag", Vector4(10, 7, 16, 7))
	right.add_child(clock_pill)
	var clock_col := VBoxContainer.new()  # (the clock, and under it the season and weather: D97)
	clock_col.add_theme_constant_override(&"separation", 0)
	clock_pill.add_child(clock_col)
	var clock_row := Icons.amount("clock", "", 26.0)
	clock_col.add_child(clock_row)
	_weather = UiStyle.label("", 9, Color(UiPanel.TEXT, 0.75))
	_weather.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_weather.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_weather.visible = false
	clock_col.add_child(_weather)
	_clock = clock_row.get_child(clock_row.get_child_count() - 1) as Label
	_clock.add_theme_font_size_override(&"font_size", UiStyle.text_size(12))
	_clock.add_theme_color_override(&"font_color", UiPanel.TEXT)
	_today = UiPanel.make(&"tag", Vector4(10, 4, 12, 4))  # (today's special, the fair, a blessing: D93)
	_today.anchor_left = 1.0
	_today.anchor_right = 1.0
	_today.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_today.offset_right = -12
	_today.offset_top = 122  # (under the top-right buttons: clear of the messages)
	_today.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_today)
	_today_row = HBoxContainer.new()
	_today_row.add_theme_constant_override(&"separation", 8)
	_today.add_child(_today_row)
	_today.visible = false
	# (D222, the owner: "too many buttons, not professional, too complicated": the top right keeps only the clock and
	# the weather tip. The view turns with Q / E or a right-drag; Photo and Settings are in the dock's Menu.)
	# --- bottom centre: a slim row of small buttons, nothing behind them
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override(&"separation", 12)
	tools.anchor_left = 0.5
	tools.anchor_right = 0.5
	tools.anchor_top = 1.0
	tools.anchor_bottom = 1.0
	tools.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tools.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tools.offset_bottom = -12
	add_child(tools)
	# (D187, D222: the dock keeps the four main ones; everything else is in one tidy Menu card above it)
	_more_card = UiPanel.make(&"small", Vector4(16, 14, 16, 12))
	_more_card.anchor_left = 0.5
	_more_card.anchor_right = 0.5
	_more_card.anchor_top = 1.0
	_more_card.anchor_bottom = 1.0
	_more_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_more_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_more_card.offset_bottom = -100
	_more_card.visible = false
	add_child(_more_card)
	_more_row = GridContainer.new()
	_more_row.columns = 3
	_more_row.add_theme_constant_override(&"h_separation", 14)
	_more_row.add_theme_constant_override(&"v_separation", 8)
	_more_card.add_child(_more_row)
	for entry: Array in [["hoe", tr("Tools"), tools_pressed, &"default", false],
			["orders", tr("Orders"), orders_pressed, &"default", false],
			["storehouse", tr("Storehouse"), storehouse_pressed, &"default", true],
			["goals", tr("Today"), today_pressed, &"default", true],
			["person", tr("Staff"), staff_pressed, &"default", true],
			["book", tr("Books"), book_pressed, &"default", true],
			["camera", tr("Photo"), photo_pressed, &"default", true],
			["settings", tr("Settings"), menu_pressed, &"default", true],
			["menu", tr("Menu"), Signal(), &"default", false],
			["shop", tr("Shop"), shop_pressed, &"buy", false], ["build", tr("Build (G)"), build_pressed, &"primary", false]]:
		var in_more: bool = entry[4]
		var b: Button = Icons.round_button(entry[0], entry[1], 44.0 if in_more else 50.0, entry[3])
		_dock[String(entry[0])] = b
		if entry[0] == "menu":
			_more_button = b
			b.pressed.connect(func() -> void: _more_card.visible = not _more_card.visible)
		else:
			var sig: Signal = entry[2]
			b.pressed.connect(func() -> void:
				_more_card.visible = false
				sig.emit())
		(_more_row if in_more else tools).add_child(Icons.captioned(b, String(entry[1]).get_slice(" (", 0), 60.0 if in_more else 66.0))
		if entry[0] == "orders":
			_orders_badge = _dot("0")
			b.add_child(_orders_badge)
		if entry[0] == "goals":
			_today_badge = _dot("!")
			b.add_child(_today_badge)
		if entry[0] == "menu":
			_more_badge = _dot("!")  # (something waits inside "More")
			b.add_child(_more_badge)
			_more_badge.visible = false
	# --- the taken orders' patience rings, above the dock
	rings = OrderRings.new()
	rings.anchor_left = 0.5
	rings.anchor_right = 0.5
	rings.anchor_top = 1.0
	rings.anchor_bottom = 1.0
	rings.grow_horizontal = Control.GROW_DIRECTION_BOTH
	rings.grow_vertical = Control.GROW_DIRECTION_BEGIN
	rings.offset_bottom = -104
	rings.alignment = BoxContainer.ALIGNMENT_CENTER
	rings.opened.connect(func() -> void: orders_pressed.emit())
	add_child(rings)
	# --- messages
	_toast_pill = UiPanel.make(&"tag", Vector4(18, 8, 18, 9))
	_toast_pill.anchor_left = 0.5
	_toast_pill.anchor_right = 0.5
	_toast_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_pill.offset_top = 66
	_toast_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_pill)
	_toast = UiStyle.label("", 12, UiPanel.TEXT)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_pill.add_child(_toast)
	_toast_pill.visible = false
	_hint = UiStyle.label("", 11, UiStyle.WORLD_TEXT)
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.offset_left = -300
	_hint.offset_right = 300
	_hint.offset_top = 104
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_constant_override(&"outline_size", 6)
	_hint.add_theme_color_override(&"font_outline_color", UiStyle.OUTLINE)
	add_child(_hint)
	# --- left: the chapter's goals
	_goals_card = UiPanel.make(&"small", Vector4(16, 12, 16, 14))
	_goals_card.position = Vector2(10, 108)
	add_child(_goals_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	_goals_card.add_child(col)
	var head := Button.new()
	head.flat = true
	head.focus_mode = Control.FOCUS_NONE
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	head.tooltip_text = tr("Show or hide the goals")
	head.pressed.connect(func() -> void:
		_goals_folded = not _goals_folded
		_fill_goals())
	col.add_child(head)
	_goals_title = UiStyle.title("", 12, UiPanel.TEXT)
	_goals_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goals_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	head.custom_minimum_size = Vector2(210, 22)
	head.add_child(_goals_title)
	_goals = VBoxContainer.new()
	_goals.add_theme_constant_override(&"separation", 6)
	col.add_child(_goals)
	_goals_card.visible = false
	# --- bottom left: the market's sign (D102): closed → "Open the market"; open → the time left, "Close the market"
	_market_sign = UiPanel.make(&"tag", Vector4(12, 8, 12, 8))
	_market_sign.anchor_top = 1.0
	_market_sign.anchor_bottom = 1.0
	_market_sign.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_market_sign.offset_left = 14
	_market_sign.offset_bottom = -16
	add_child(_market_sign)
	var sign_col := VBoxContainer.new()
	sign_col.add_theme_constant_override(&"separation", 6)
	_market_sign.add_child(sign_col)
	var sign_row := HBoxContainer.new()
	sign_row.add_theme_constant_override(&"separation", 8)
	sign_col.add_child(sign_row)
	_market_ring = TimeRing.new()  # (the time left, a ring that empties: game-flow 3.2)
	_market_ring.custom_minimum_size = Vector2(30, 30)
	sign_row.add_child(_market_ring)
	_market_text = UiStyle.label("", 11, UiPanel.TEXT)
	_market_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_market_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sign_row.add_child(_market_text)
	_market_preview = HBoxContainer.new()  # (who is likely today: game-flow 3.1)
	_market_preview.add_theme_constant_override(&"separation", 4)
	sign_col.add_child(_market_preview)
	_market_button = UiStyle.night_button(tr("Day report"), 12)  # (v5, D219: the market never closes)
	_market_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_market_button.custom_minimum_size = Vector2(150, 32)  # (D187: smaller)
	_market_button.pressed.connect(func() -> void: market_pressed.emit())
	sign_col.add_child(_market_button)
	_market_button.visible = false  # (D222: the sign itself is the button: tap it for the day's report)
	_market_sign.mouse_filter = Control.MOUSE_FILTER_STOP
	_market_sign.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_market_sign.tooltip_text = tr("Day report")
	_market_sign.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			market_pressed.emit())
	_market_sign.visible = false
	bubble = ActionBubble.new()
	add_child(bubble)
	panel = ActionPanel.new()
	add_child(panel)


func _bar(width: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(width, 9)
	bar.show_percentage = false
	bar.max_value = 1.0
	var back: StyleBoxFlat = UiStyle.night_bar(false)
	var fill: StyleBoxFlat = UiStyle.night_bar(true)
	bar.add_theme_stylebox_override(&"background", back)
	bar.add_theme_stylebox_override(&"fill", fill)
	return bar


func _counter(parent: Control, icon_id: String, tip: String) -> Label:
	var row := Icons.amount(icon_id, "0", 26.0)
	row.tooltip_text = tip
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(row)
	var l := row.get_child(row.get_child_count() - 1) as Label
	l.add_theme_font_override(&"font", UiStyle.title("", 13).get_theme_font(&"font"))
	l.add_theme_font_size_override(&"font_size", UiStyle.text_size(13))
	l.add_theme_color_override(&"font_color", UiPanel.TEXT)
	l.custom_minimum_size = Vector2(34, 0)
	return l


## A small red dot with a number (things waiting: orders).
static func _dot(text: String) -> Control:
	var pill := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = UiStyle.VERMILION
	box.border_color = Color.WHITE
	box.set_border_width_all(2)
	box.set_corner_radius_all(10)
	box.content_margin_left = 5
	box.content_margin_right = 5
	box.anti_aliasing = true
	pill.add_theme_stylebox_override(&"panel", box)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: Label = UiStyle.label(text, 9, Color.WHITE)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pill.add_child(l)
	pill.anchor_left = 1.0
	pill.anchor_right = 1.0
	pill.offset_left = -18
	pill.offset_top = -4
	return pill


func _process(delta: float) -> void:
	if game != null:
		rings.game = game
		# (the counters roll toward their new value, so a sale is seen arriving)
		_shown_coins = float(game.coins) if _shown_coins < 0.0 else move_toward(_shown_coins, game.coins, maxf(1.0, absf(game.coins - _shown_coins) * delta * 6.0))
		_shown_fox = float(game.fox) if _shown_fox < 0.0 else move_toward(_shown_fox, game.fox, maxf(1.0, absf(game.fox - _shown_fox) * delta * 6.0))
		_coins.text = str(int(round(_shown_coins)))
		_fox.text = str(int(round(_shown_fox)))
		_level.text = str(game.level)
		_xp.value = float(game.xp) / float(GameState.xp_for(game.level))
		_atmos.text = str(atmosphere)
		if _today_badge != null:  # (today's tasks: a dot while one can be claimed, D97)
			var n: int = DailyQuests.claimable(game)
			_today_badge.visible = n > 0
			if _more_badge != null:
				_more_badge.visible = n > 0
			((_today_badge.get_child(0)) as Label).text = str(n)
		if _orders_badge != null:
			# (D226, the owner: "only show the notice when an order is ready to deliver")
			var ready: int = 0
			for o: Variant in game.taken:
				if OrderRules.ready_to_deliver(game, o):
					ready += 1
			for who: Variant in game.requests:
				var ask: Dictionary = game.requests[who]
				if game.count(StringName(String(ask.get("item", "")))) >= int(ask.get("count", 1)):
					ready += 1
			_orders_badge.visible = ready > 0
			((_orders_badge.get_child(0)) as Label).text = str(ready)
	if _goals_card != null:  # (the goals step aside while a window, a bubble or a scene is open: nothing over them)
		_goals_card.visible = not _goal_entries.is_empty() and not panel.visible and not bubble.visible and not overlay_open
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast_pill.modulate.a = clampf(_toast_t * 2.0, 0.0, 1.0)
		_toast_pill.visible = _toast_t > 0.0


## The clock's words (period · time).
var _today: UiPanel
var _today_row: HBoxContainer
var _today_key: String = ""


## The day's extras under the clock: [[icon id, words]] (empty: hidden).
func set_today(entries: Array) -> void:
	var key: String = str(entries)
	if key == _today_key:
		return
	_today_key = key
	for c: Node in _today_row.get_children():
		c.queue_free()
	for e: Array in entries:
		var a: HBoxContainer = Icons.amount(String(e[0]), String(e[1]), 22.0, UiPanel.TEXT)
		_today_row.add_child(a)
	_today.visible = not entries.is_empty()


## The market's sign: open or closed, its words, whether it glows (sold out, nearly over), whether a second press closes.
func set_market(open: bool, text: String, glow: bool, armed: bool, fraction: float = 0.0) -> void:
	if _market_sign == null:
		return
	_market_sign.visible = true
	var key: String = "%s|%s|%s|%s|%.3f" % [open, text, glow, armed, fraction]
	if key == _market_key:
		return
	_market_key = key
	_market_text.text = text
	_market_ring.fraction = fraction
	_market_ring.lit = open
	_market_ring.queue_redraw()
	_market_button.text = tr("Day report")  # (v5, D219: it opens the last day's report; the market never closes)
	_market_button.modulate = Color(1.0, 0.86, 0.55) if glow or not open else Color.WHITE
	_market_text.add_theme_color_override(&"font_color", Color("ffd27a") if glow else UiPanel.TEXT)


## Today's likely visitors under the closed market's sign: [[portrait, met, name, tier colour]] (empty: hidden).
func set_market_preview(entries: Array) -> void:
	if _market_preview == null:
		return
	var key: String = str(entries.map(func(e: Array) -> String: return "%s%s" % [e[2], e[1]]))
	if key == _preview_key:
		return
	_preview_key = key
	for c: Node in _market_preview.get_children():
		c.queue_free()
	if entries.is_empty():
		_market_preview.visible = false
		return
	_market_preview.visible = true
	var words: Label = UiStyle.label(tr("Likely today"), 8, Color(UiPanel.TEXT, 0.7))
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_market_preview.add_child(words)
	for e: Array in entries:
		var frame := PanelContainer.new()
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0, 0, 0, 0.3)
		box.border_color = e[3]
		box.set_border_width_all(2)
		box.set_corner_radius_all(16)
		frame.add_theme_stylebox_override(&"panel", box)
		frame.tooltip_text = String(e[2]) if bool(e[1]) else tr("Someone new…")
		var pic := TextureRect.new()
		pic.texture = e[0]
		pic.custom_minimum_size = Vector2(30, 30)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not bool(e[1]):  # (not met yet: a silhouette, a little mystery)
			pic.modulate = Color(0.08, 0.08, 0.12, 0.9)
		frame.add_child(pic)
		_market_preview.add_child(frame)


## The market sign's button (the tutorial points at it).
func market_button() -> Control:
	return _market_sign  # (D222, D236: the day sign is the button now)


func set_weather(text: String) -> void:
	if _weather != null:
		_weather.text = text
		_weather.visible = not text.is_empty()


func set_clock(text: String) -> void:
	if _clock != null:
		_clock.text = text


## Where a counter is on the screen (rewards fly to it): "coin", "kitsunebi", "storehouse".
func counter_spot(id: String) -> Vector2:
	match id:
		"coin":
			return _coins.get_global_rect().get_center() + Vector2(-26, 0)
		"kitsunebi":
			return _fox.get_global_rect().get_center() + Vector2(-26, 0)
	if _dock.has(id):
		return (_dock[id] as Control).get_global_rect().get_center()
	return Vector2(get_viewport().get_visible_rect().size.x - 300, get_viewport().get_visible_rect().size.y - 40)


## A short message at the top (a refusal's reason, a level up).
## Close every pop-up (the bubble, the window and the registered others), except `keep`.
func close_popups(keep: Object = null) -> void:
	if _more_card != null and _more_card != keep:
		_more_card.visible = false
	if bubble != null and bubble != keep:
		bubble.close()
	if panel != null and panel != keep and not panel.sticky:
		panel.hide_panel()
	for c: Callable in closers.duplicate():
		if c.is_valid():
			c.call()
	closers.clear()


func toast(text: String) -> void:
	_toast.text = text
	_toast_pill.visible = true
	_toast_t = clampf(1.6 + text.length() * 0.06, 2.6, 7.0)  # (long words of welcome stay longer)


## A lasting hint (build mode's keys); empty hides it.
func hint(text: String) -> void:
	_hint.text = text


## The chapter's goals (GamePlay): each {icon, text, have, target, done, claim}; the card's title is the chapter's.
func show_goals(entries: Array, title: String = "") -> void:
	_goal_entries = entries
	if _goals_title != null:
		_goals_title.text = ("▸  " if _goals_folded else "▾  ") + title
	_fill_goals()


func _fill_goals() -> void:
	if _goals == null:
		return
	_goals_title.text = ("▸  " if _goals_folded else "▾  ") + _goals_title.text.substr(3)
	for c: Node in _goals.get_children():  # (removed at once: never two lists for a frame)
		_goals.remove_child(c)
		c.queue_free()
	_goals.visible = not _goals_folded
	for e: Dictionary in _goal_entries:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		row.tooltip_text = String(e.text) + "\n" + tr("Click to see how")
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if e.has("guide"):
			var guide: Callable = e.guide
			row.gui_input.connect(func(ev: InputEvent) -> void:
				var mb := ev as InputEventMouseButton
				if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					guide.call())
		var pic := TextureRect.new()
		pic.texture = Icons.best(String(e.get("icon", "goals")))
		if Icons.is_line(String(e.get("icon", "goals"))):
			pic.material = Icons.glow_material(&"active" if e.done else &"default")
		pic.custom_minimum_size = Vector2(32, 32)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(pic)
		var col := VBoxContainer.new()
		col.add_theme_constant_override(&"separation", 2)
		row.add_child(col)
		var text: Label = UiStyle.label(String(e.text), 9, UiStyle.GOOD if e.done else UiStyle.TEXT)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size = Vector2(150, 0)
		col.add_child(text)
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 6)
		col.add_child(line)
		var bar := _bar(110.0)
		bar.max_value = float(e.target)
		bar.value = float(e.have)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(bar)
		var count: Label = UiStyle.label("%d/%d" % [e.have, e.target], 8, UiStyle.MUTED)
		count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.add_child(count)
		if e.done:
			var claim: Callable = e.claim
			var b: Button = Icons.round_button("coin", tr("Claim"), 38.0, &"primary")
			b.pressed.connect(func() -> void: claim.call())
			row.add_child(b)
		for n: Node in row.find_children("*", "Control", true, false):  # (a click anywhere on the row opens its guide)
			if not n is Button:
				(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
		_goals.add_child(row)


## A reward flying to its counter (a picture only, after the accepted answer: rule 7): `icon_id` from `from` (screen)
## to the counter `to` ("coin", "kitsunebi", "storehouse"), a few at a time; the counter pops when they land.
func fly(icon_id: String, from: Vector2, to: String, count: int = 3) -> void:
	if UiMotion.is_reduced():
		return
	var target: Vector2 = counter_spot(to)
	for i: int in clampi(count, 1, 6):
		var pic := TextureRect.new()
		pic.texture = Icons.best(icon_id)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(30, 30)
		pic.size = Vector2(30, 30)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.position = from + Vector2(randf_range(-18, 18), randf_range(-12, 12)) - Vector2(15, 15)
		add_child(pic)
		var mid: Vector2 = pic.position + Vector2(randf_range(-40, 40), -70.0 - randf() * 40.0)
		var t := create_tween()
		t.tween_interval(i * 0.07)
		t.tween_property(pic, ^"position", mid, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(pic, ^"position", target - Vector2(15, 15), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(pic, ^"scale", Vector2(0.7, 0.7), 0.45)
		t.tween_callback(pic.queue_free)


## The market session's clock ring (D102): a warm ring that empties as the 24 minutes run; a lantern dot when closed.
class TimeRing extends Control:
	var fraction: float = 0.0
	var lit: bool = false

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		var r: float = minf(size.x, size.y) / 2.0 - 3.0
		draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.18), 4.0, true)
		if lit:
			draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * clampf(fraction, 0.0, 1.0), 40,
				Color("ffd27a") if fraction > 0.1 else Color("ff8a6a"), 4.0, true)
		draw_circle(c, r * 0.42, Color("ffd27a") if lit else Color(1, 1, 1, 0.35))


## D209 (the owner: "what is only available in the farm or the market, only show its button there, e.g. the tools"):
## the dock's buttons for one place shown only in that place.
const ONLY_IN: Dictionary = {"hoe": &"farm"}


func set_place(place: StringName) -> void:
	for icon: String in ONLY_IN:
		if not _dock.has(icon):
			continue
		var b: Control = _dock[icon]
		var column: Control = b.get_parent().get_parent() as Control if b.get_parent() != null else null  # (captioned: column > centre > button)
		(column if column != null else b).visible = ONLY_IN[icon] == place
