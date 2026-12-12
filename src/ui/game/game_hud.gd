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
signal bell_pressed  # (D247: the notification list)
signal town_pressed  # (polish-01 item 44: the level badge opens the town overview)
signal achievements_pressed  # (D247: the achievements book)
signal news_pressed  # (D247: the town news board)
signal hint_pressed  # (polish-04 #38: the chapter's hint for the current step)
## D247: Hide UI on (the eye button or H): everything but the notifications is hidden; the world still takes clicks.
signal hidden_ui_changed(hidden: bool)


var game: GameState
var panel: ActionPanel
var bubble: ActionBubble
var atmosphere: int = 0
var _coins: Label
var _fox: Label
var _level: Label
var _skill_dot: Control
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
## Polish-03 #33 (the owner: "chapter card: remove fold/expand; there's a Chapters button now"): the card is never
## folded; the Chapters button shows or hides it.
var _goals_folded: bool = false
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
var _corner: HBoxContainer
var _bell: Button
var _bell_badge: Control
var _eye: Button
var _dock_row: VBoxContainer
var _dock_card: VBoxContainer          # (polish-04 #35: the main buttons in one column, always shown)
const DOCK_BUTTON: float = 50.0
const DOCK_CELL: float = 66.0
var _burger: Button                    # (polish-02 #17)
var _burger_card: UiPanel
var _chapters: Button
var _goals_hidden: bool = false        # (Chapters hides or shows the chapter's goals)
var _customers: HBoxContainer          # (polish-02 #19: customers in town now)
## D247: the interface is hidden (Hide UI): only the notifications and a small eye to bring it back.
var hidden_ui: bool = false
var _show_again: Button


func _ready() -> void:
	layer = 15
	# --- top left: the level badge, the counters
	# polish-02 #17 (the owner: "together" means one card): the level and the money share one card
	# polish-02 (the owner: "make them smaller, they can wrap, never overlap"): both top cards in one wrapping row:
	# the level-and-money card at its left, the day-and-time card pushed to its right; when the screen is too narrow
	# for both, the right one drops to a second line instead of covering the other
	var top_row := HFlowContainer.new()
	top_row.name = "TopRow"
	top_row.anchor_right = 1.0
	top_row.offset_left = 14
	top_row.offset_right = -14
	top_row.offset_top = 10
	top_row.add_theme_constant_override(&"h_separation", 10)
	top_row.add_theme_constant_override(&"v_separation", 6)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_row)
	var top_card: UiPanel = UiPanel.make(&"tag", Vector4(4, 2, 4, 2))
	top_row.add_child(top_card)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 0)
	top_card.add_child(top)
	var badge: UiPanel = UiPanel.make(&"tag", Vector4(8, 5, 14, 6))
	top.add_child(badge)
	badge.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	badge.tooltip_text = tr("Your town: citizens, progress, market and farm")
	badge.gui_input.connect(func(e: InputEvent) -> void:  # (polish-01 item 44)
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			town_pressed.emit())
	var lv := HBoxContainer.new()
	lv.add_theme_constant_override(&"separation", 6)
	badge.add_child(lv)
	var star := Control.new()
	star.custom_minimum_size = Vector2(28, 28)
	lv.add_child(star)
	var star_pic := TextureRect.new()
	star_pic.texture = Icons.line_texture("star")
	star_pic.material = Icons.glow_material(&"active")
	star_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	star.add_child(star_pic)
	_level = UiStyle.title("", 12, Color("fffaf0"))
	_level.add_theme_constant_override(&"outline_size", 6)
	_level.add_theme_color_override(&"font_outline_color", Color(0.45, 0.25, 0.05))
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_level.set_anchors_preset(Control.PRESET_FULL_RECT)
	_level.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	star.add_child(_level)
	_skill_dot = _dot("!")  # (polish-04 #40: skill points to spend)
	_skill_dot.name = "SkillDot"
	_skill_dot.tooltip_text = tr("Skill points to spend: Your town → Skills")
	star.add_child(_skill_dot)
	_skill_dot.visible = false
	var lv_col := VBoxContainer.new()
	lv_col.alignment = BoxContainer.ALIGNMENT_CENTER
	lv_col.add_theme_constant_override(&"separation", 1)
	lv.add_child(lv_col)
	var lv_name: Label = UiStyle.label(tr("Town level"), 8, Color(UiPanel.TEXT, 0.8))
	lv_col.add_child(lv_name)
	_xp = _bar(70.0)
	lv_col.add_child(_xp)
	# D247 (the owner: "fix the HUD buttons so they make sense and take less screen"): the counters and the clock in
	# one compact strip top left; the bell, Hide UI and Settings top right; one small row of line icons at the bottom.
	var wallet: UiPanel = UiPanel.make(&"tag", Vector4(12, 6, 16, 6))
	top.add_child(wallet)
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	var counters := HBoxContainer.new()
	counters.add_theme_constant_override(&"separation", 10)
	wallet.add_child(counters)
	_coins = _counter(counters, "coin", tr("Coins"))
	_fox = _counter(counters, "kokorozuke", tr("Kokorozuke: tips customers leave you"))
	_atmos = _counter(counters, "lantern", tr("Atmosphere: decorations bring more and rarer visitors"))
	var clock_pill: UiPanel = UiPanel.make(&"tag", Vector4(10, 7, 16, 7))  # (polish-02 #19: in the top-right group)
	var clock_col := VBoxContainer.new()  # (the clock, and under it the season and weather: D97)
	clock_col.add_theme_constant_override(&"separation", 0)
	clock_pill.add_child(clock_col)
	var clock_row := Icons.amount("clock", "", 22.0)
	clock_col.add_child(clock_row)
	_weather = UiStyle.label("", 8, Color(UiPanel.TEXT, 0.75))
	_weather.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_weather.visible = false
	clock_col.add_child(_weather)
	_clock = clock_row.get_child(clock_row.get_child_count() - 1) as Label
	_clock.add_theme_font_size_override(&"font_size", UiStyle.text_size(11))
	_clock.add_theme_color_override(&"font_color", UiPanel.TEXT)
	# --- top right: the notification bell, Hide UI, Settings
	var corner_card: UiPanel = UiPanel.make(&"tag", Vector4(4, 2, 6, 2))  # (polish-02 #19: one card, its parts inside)
	var push := Control.new()  # (takes the room between the cards: the right card stays right, on whichever line)
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(push)
	top_row.add_child(corner_card)
	_corner = HBoxContainer.new()
	_corner.add_theme_constant_override(&"separation", 0)
	_corner.alignment = BoxContainer.ALIGNMENT_CENTER
	corner_card.add_child(_corner)
	# polish-02 #19 (Hibi Town's way): time and day, today's special, weather and temperature, the customers in town
	# now and the notifications together, top right
	_corner.add_child(clock_pill)
	_customers = Icons.amount("person", "0", 20.0, UiPanel.TEXT)
	var cust_pill: UiPanel = UiPanel.make(&"tag", Vector4(10, 7, 12, 7))
	cust_pill.tooltip_text = tr("Customers in town now")
	cust_pill.add_child(_customers)
	_corner.add_child(cust_pill)
	_bell = Icons.round_button("bell", tr("Notifications"), 34.0, &"default", "", "", false, true)
	_bell.pressed.connect(func() -> void: bell_pressed.emit())
	_corner.add_child(_bell)
	_bell_badge = _dot("0")
	_bell.add_child(_bell_badge)
	_bell_badge.visible = false
	for c: Node in _corner.get_children():
		(c as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_today = UiPanel.make(&"tag", Vector4(10, 4, 12, 4))  # (today's special, the fair, a blessing: D93)
	_today.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Node in top.get_children():  # (each piece its own height: the strip stays one slim line)
		(c as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_today_row = HBoxContainer.new()
	_today_row.add_theme_constant_override(&"separation", 8)
	_today.add_child(_today_row)
	_today.visible = false
	_corner.add_child(_today)
	_corner.move_child(_today, 1)  # (after the clock)
	_today.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	# --- polish-02 #17: under the top-left cards, the burger (everything else, Settings too) and Chapters
	var row2 := HBoxContainer.new()
	row2.name = "MenuRow"
	row2.position = Vector2(14, 62)
	row2.add_theme_constant_override(&"separation", 8)
	add_child(row2)
	_burger = Icons.round_button("menu", tr("Menu"), 40.0, &"default", "", "", false, true)
	_burger.pressed.connect(func() -> void:
		_burger_card.visible = not _burger_card.visible)
	row2.add_child(Icons.captioned(_burger, tr("Menu"), 58.0))
	_chapters = Icons.round_button("book", tr("Chapters: this chapter's goals"), 40.0, &"default", "", "", false, true)
	_chapters.pressed.connect(func() -> void:
		_goals_hidden = not _goals_hidden
		_burger_card.visible = false)
	row2.add_child(Icons.captioned(_chapters, tr("Chapters"), 58.0))
	_burger_card = UiPanel.make(&"small", Vector4(14, 12, 14, 10))
	_burger_card.name = "BurgerMenu"
	_burger_card.position = Vector2(14, 124)
	_burger_card.visible = false
	add_child(_burger_card)
	var burger_grid := GridContainer.new()
	burger_grid.columns = 3
	burger_grid.add_theme_constant_override(&"h_separation", 12)
	burger_grid.add_theme_constant_override(&"v_separation", 8)
	_burger_card.add_child(burger_grid)
	# polish-04 #34: the burger also holds the Storehouse and the Collection book
	burger_grid.columns = 4
	for entry: Array in [["settings", tr("Settings"), menu_pressed], ["eye", tr("Hide the interface (H)"), Signal()],
			["storehouse", tr("Storehouse"), storehouse_pressed], ["book", tr("Collection book"), book_pressed],
			["person", tr("Staff"), staff_pressed], ["medal", tr("Achievements"), achievements_pressed],
			["camera", tr("Photo"), photo_pressed], ["news", tr("Town news"), news_pressed]]:
		var b: Button = Icons.round_button(String(entry[0]), String(entry[1]), 42.0, &"default", "", "", false, true)
		_dock[String(entry[0])] = b
		var sig: Signal = entry[2]
		var id: String = String(entry[0])
		b.pressed.connect(func() -> void:
			_burger_card.visible = false  # (it folds once one is picked: Hibi Town's menu)
			if id == "eye":
				set_hidden_ui(true)
			elif id == "settings":
				close_popups()
				sig.emit()
			else:
				sig.emit())
		burger_grid.add_child(Icons.captioned(b, String(entry[1]).get_slice(" (", 0), 64.0))
	_eye = _dock["eye"] as Button
	# --- polish-02 #18: the main buttons in one button bottom right that expands (a column above it, folding again once
	# one is picked); their badges show on it while folded
	var tools := VBoxContainer.new()
	tools.name = "Dock"
	tools.anchor_left = 1.0
	tools.anchor_right = 1.0
	tools.anchor_top = 1.0
	tools.anchor_bottom = 1.0
	tools.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tools.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tools.offset_right = -16
	tools.offset_bottom = -16
	tools.alignment = BoxContainer.ALIGNMENT_END
	tools.add_theme_constant_override(&"separation", 6)
	add_child(tools)
	_dock_row = tools
	# polish-04 #35 (the owner: "remove the + button; stack the remaining buttons vertically: Orders, Quests, Shop,
	# Build (Build last); all the same fixed size"): always shown, one column bottom right
	_dock_card = VBoxContainer.new()
	_dock_card.add_theme_constant_override(&"separation", 4)
	tools.add_child(_dock_card)
	_more_card = UiPanel.make(&"small", Vector4(14, 12, 14, 10))  # (kept for the old callers: the burger holds "more")
	_more_card.visible = false
	add_child(_more_card)
	_more_row = GridContainer.new()
	_more_card.add_child(_more_row)
	for entry: Array in [["orders", tr("Orders"), orders_pressed, &"default"],
			["goals", tr("Quests"), today_pressed, &"default"],
			["shop", tr("Shop"), shop_pressed, &"buy"],
			["build", tr("Build (G)"), build_pressed, &"primary"]]:
		var b: Button = Icons.round_button(entry[0], entry[1], DOCK_BUTTON, entry[3], "", "", false, true)
		_dock[String(entry[0])] = b
		var sig: Signal = entry[2]
		b.pressed.connect(func() -> void: sig.emit())
		var cap: VBoxContainer = Icons.captioned(b, String(entry[1]).get_slice(" (", 0), DOCK_CELL)
		cap.size_flags_horizontal = Control.SIZE_SHRINK_END
		_dock_card.add_child(cap)
		if entry[0] == "orders":
			_orders_badge = _dot("0")
			b.add_child(_orders_badge)
		if entry[0] == "goals":
			_today_badge = _dot("!")
			b.add_child(_today_badge)
	# --- the taken orders' patience rings, above the dock
	rings = OrderRings.new()
	rings.anchor_left = 0.5
	rings.anchor_right = 0.5
	rings.anchor_top = 1.0
	rings.anchor_bottom = 1.0
	rings.grow_horizontal = Control.GROW_DIRECTION_BOTH
	rings.grow_vertical = Control.GROW_DIRECTION_BEGIN
	rings.offset_bottom = -70
	rings.alignment = BoxContainer.ALIGNMENT_CENTER
	rings.opened.connect(func() -> void: orders_pressed.emit())
	add_child(rings)
	# --- messages
	_toast_pill = UiPanel.make(&"tag", Vector4(18, 8, 18, 9))
	_toast_pill.anchor_left = 0.5
	_toast_pill.anchor_right = 0.5
	_toast_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_pill.offset_top = 70
	_toast_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_pill.add_to_group(&"build_ui")  # (polish-03 #4: what build mode says still shows)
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
	_hint.add_to_group(&"build_ui")
	add_child(_hint)
	# --- left: the chapter's goals
	_goals_card = UiPanel.make(&"small", Vector4(16, 12, 16, 14))
	_goals_card.position = Vector2(10, 128)  # (polish-02 #17: under the burger and Chapters)
	add_child(_goals_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	_goals_card.add_child(col)
	var head := Control.new()  # (the chapter's title: no fold arrow, no click)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	_goals_title = UiStyle.title("", 12, UiPanel.TEXT)
	_goals_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goals_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	head.custom_minimum_size = Vector2(210, 26)
	head.add_child(_goals_title)
	_goals_title.offset_right = -30
	# polish-04 #38 (the owner: "a chapter hint button: a hint for the current step; it can point at the right building
	# or button"): a small round "?" at the card's top right
	var hint_b: Button = UiStyle.button("?", 12)
	hint_b.name = "Hint"
	hint_b.tooltip_text = tr("Hint: what to do next")
	hint_b.custom_minimum_size = Vector2(26, 26)
	hint_b.anchor_left = 1.0
	hint_b.anchor_right = 1.0
	hint_b.offset_left = -26
	hint_b.offset_right = 0
	hint_b.offset_bottom = 26
	hint_b.mouse_filter = Control.MOUSE_FILTER_STOP
	hint_b.pressed.connect(func() -> void: hint_pressed.emit())
	head.add_child(hint_b)
	_goals = VBoxContainer.new()
	_goals.add_theme_constant_override(&"separation", 6)
	col.add_child(_goals)
	_goals_card.visible = false
	# --- bottom left: the market's sign (D102): closed → "Open the market"; open → the time left, "Close the market"
	_market_sign = UiPanel.make(&"tag", Vector4(10, 6, 12, 6))  # (polish-02 #19: the day, first in the top-right group)
	_corner.add_child(_market_sign)
	_corner.move_child(_market_sign, 0)
	_market_sign.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	# polish-02 #17/#19: the parts of the two top cards are sections of one card each, a faint line between them
	for row: Node in [top, _corner]:
		var first: bool = true
		for c: Node in row.get_children():
			if c is UiPanel:
				_as_section(c as UiPanel, not first)
				(c as Control).size_flags_vertical = Control.SIZE_FILL
			elif c is Control:
				(c as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
			first = false
	var sign_col := VBoxContainer.new()
	sign_col.add_theme_constant_override(&"separation", 6)
	_market_sign.add_child(sign_col)
	var sign_row := HBoxContainer.new()
	sign_row.add_theme_constant_override(&"separation", 8)
	sign_col.add_child(sign_row)
	_market_ring = TimeRing.new()  # (the time left, a ring that empties: game-flow 3.2)
	_market_ring.custom_minimum_size = Vector2(24, 24)
	sign_row.add_child(_market_ring)
	_market_text = UiStyle.label("", 10, UiPanel.TEXT)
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
	var row := Icons.amount(icon_id, "0", 22.0)
	row.tooltip_text = tip
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(row)
	var l := row.get_child(row.get_child_count() - 1) as Label
	l.add_theme_font_override(&"font", UiStyle.title("", 12).get_theme_font(&"font"))
	l.add_theme_font_size_override(&"font_size", UiStyle.text_size(12))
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


## A part of a shared card: no card of its own, the same inner margins, a faint line on its left (but the first).
static func _as_section(p: UiPanel, line: bool) -> void:
	var old := p.get_theme_stylebox(&"panel")
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0)
	st.content_margin_left = maxf(6.0, (old.content_margin_left if old != null else 10.0) - 2.0)
	st.content_margin_right = maxf(6.0, (old.content_margin_right if old != null else 10.0) - 4.0)
	st.content_margin_top = old.content_margin_top if old != null else 6.0
	st.content_margin_bottom = old.content_margin_bottom if old != null else 6.0
	if line:
		st.border_width_left = 1
		st.border_color = Color(1.0, 0.82, 0.48, 0.25)
	p.add_theme_stylebox_override(&"panel", st)


func _process(delta: float) -> void:
	if game != null:
		rings.game = game
		# (the counters roll toward their new value, so a sale is seen arriving)
		_shown_coins = float(game.coins) if _shown_coins < 0.0 else move_toward(_shown_coins, game.coins, maxf(1.0, absf(game.coins - _shown_coins) * delta * 6.0))
		_shown_fox = float(game.fox) if _shown_fox < 0.0 else move_toward(_shown_fox, game.fox, maxf(1.0, absf(game.fox - _shown_fox) * delta * 6.0))
		_coins.text = str(int(round(_shown_coins)))
		_fox.text = str(int(round(_shown_fox)))
		_level.text = str(game.level)
		if _skill_dot != null:
			_skill_dot.visible = game.skill_points() > 0
		_xp.value = float(game.xp) / float(GameState.xp_for(game.level))
		_atmos.text = str(atmosphere)
		if _today_badge != null:  # (today's tasks: a dot while one can be claimed, D97)
			var n: int = DailyQuests.claimable(game)
			_today_badge.visible = n > 0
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
			ready += GamePlay.board_ready(game)  # (polish-02 #47: the board's orders and ship crates that can be filled, a ship in port)
			_orders_badge.visible = ready > 0
			((_orders_badge.get_child(0)) as Label).text = str(ready)
	if _goals_card != null:  # (the goals step aside while a window, a bubble or a scene is open: nothing over them)
		_goals_card.visible = not _goal_entries.is_empty() and not panel.visible and not bubble.visible and not overlay_open and not hidden_ui \
			and not _goals_hidden and not (_burger_card != null and _burger_card.visible) and not build_mode
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast_pill.modulate.a = clampf(_toast_t * 2.0, 0.0, 1.0)
		_toast_pill.visible = _toast_t > 0.0 and not hidden_ui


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
		_today_row.add_child(_today_entry(String(e[0]), String(e[1])))
	_today.visible = not entries.is_empty() and not hidden_ui


## Polish-03 #2 (the owner: "the special text overlaps the icon"): one of the day's extras as its picture on the left
## and its words on the right, side by side, never over each other (an item's id, today's special, used to come out as
## an item tile with the words laid over its corner).
func _today_entry(icon_id: String, words: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var full: Texture2D = Icons.get_icon(icon_id)
	var pic := TextureRect.new()
	pic.texture = full if full != null else Icons.line_texture(icon_id)
	if full == null:
		pic.material = Icons.glow_material(&"default")
	pic.custom_minimum_size = Vector2(22, 22)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var l: Label = UiStyle.label(words, 10, UiPanel.TEXT)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	if not Icons.name_of(icon_id).is_empty():  # (today's special: which good, on hover)
		row.tooltip_text = Icons.name_of(icon_id)
	return row


## The market's sign: open or closed, its words, whether it glows (sold out, nearly over), whether a second press closes.
func set_market(open: bool, text: String, glow: bool, armed: bool, fraction: float = 0.0) -> void:
	if _market_sign == null:
		return
	_market_sign.visible = not hidden_ui
	var key: String = "%s|%s|%s|%s|%.3f" % [open, text, glow, armed, fraction]
	if key == _market_key:
		return
	_market_key = key
	_market_text.text = text
	_market_text.visible = not text.is_empty()  # (polish-03 #32: only "Sold out"; the day is beside the time)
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
	if _weather != null:  # (D247: one line under the clock; the rest, the wanted goods and the next hour, as its tooltip)
		_weather.text = text.get_slice("\n", 0)
		_weather.visible = not text.is_empty()
		(_weather.get_parent().get_parent() as Control).tooltip_text = text


func set_clock(text: String) -> void:
	if _clock != null:
		_clock.text = text


## Where a counter is on the screen (rewards fly to it): "coin", "kitsunebi", "storehouse".
func counter_spot(id: String) -> Vector2:
	match id:
		"coin":
			return _coins.get_global_rect().get_center() + Vector2(-26, 0)
		"kitsunebi", "kokorozuke":
			return _fox.get_global_rect().get_center() + Vector2(-26, 0)
	if _dock.has(id):
		var target: Control = dock_target(id)
		return target.get_global_rect().get_center()
	return Vector2(get_viewport().get_visible_rect().size.x - 300, get_viewport().get_visible_rect().size.y - 40)


## A short message at the top (a refusal's reason, a level up).
## Close every pop-up (the bubble, the window and the registered others), except `keep`.
func close_popups(keep: Object = null) -> void:
	if _more_card != null and _more_card != keep:
		_more_card.visible = false
	if _burger_card != null and _burger_card != keep:
		_burger_card.visible = false
	if bubble != null and bubble != keep:
		bubble.close()
	if panel != null and panel != keep and not panel.sticky:
		panel.hide_panel()
	for c: Callable in closers.duplicate():
		if c.is_valid():
			c.call()
	closers.clear()


## D247: a small tooltip by the mouse naming what it is over in the world ("" hides it). Words live here, never
## floating over objects.
var _tip: UiPanel
var _tip_text: Label


func world_tip(text: String) -> void:
	if _tip == null:
		_tip = UiPanel.make(&"tag", Vector4(10, 4, 10, 5))
		_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_tip)
		_tip_text = UiStyle.label("", 10, UiPanel.TEXT)
		_tip_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_tip.add_child(_tip_text)
	_tip.visible = not text.is_empty() and not hidden_ui
	if _tip.visible:
		if _tip_text.text != text:
			# (the owner, 12 Dec: "the name still spills out of the NPC's background": the tag took the size of the
			# words before ("Kotaro") when a longer name ("Grandpa Genzo") came in the same frame; measured again
			# now, and once more after the frame, when the fonts have shaped it)
			_tip_text.text = text
			_tip_text.update_minimum_size()
			_tip.update_minimum_size()
			_tip.size = Vector2.ZERO
			_tip.reset_size()
			_tip.reset_size.call_deferred()
		_tip.position = get_viewport().get_mouse_position() + Vector2(18, 14)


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
		_goals_title.text = title
	_fill_goals()


func _fill_goals() -> void:
	if _goals == null:
		return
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
const ONLY_IN: Dictionary = {}


func set_place(place: StringName) -> void:
	for icon: String in ONLY_IN:
		if _dock.has(icon):
			(_dock[icon] as Control).visible = ONLY_IN[icon] == place
	# polish-04 #15 (the owner: "build mode only exists in the farm and the market"): no Build button elsewhere
	if _dock.has("build"):
		var cell: Control = (_dock["build"] as Control).get_parent().get_parent() as Control
		if cell != null:
			cell.visible = place in [&"farm", &"market"]


## D247 Hide UI: hides everything but the notifications (and a faint eye to bring it back); H toggles it. Clicks on the
## world keep working.
func set_hidden_ui(on: bool) -> void:
	if hidden_ui == on:
		return
	hidden_ui = on
	close_popups()
	for c: Node in get_children():
		if c is Control and c != _show_again and not c.is_in_group(&"keep_when_hidden"):
			if on:
				c.set_meta(&"was_visible", (c as Control).visible)
				(c as Control).visible = false
			elif c.has_meta(&"was_visible"):
				(c as Control).visible = bool(c.get_meta(&"was_visible"))
				c.remove_meta(&"was_visible")
	if _show_again == null:
		_show_again = Icons.round_button("eye_off", tr("Show the interface (H)"), 34.0, &"default", "", "", false, true)
		_show_again.anchor_left = 1.0
		_show_again.anchor_right = 1.0
		_show_again.offset_left = -48
		_show_again.offset_top = 12
		_show_again.modulate.a = 0.55
		_show_again.pressed.connect(func() -> void: set_hidden_ui(false))
		add_child(_show_again)
	_show_again.visible = on
	hidden_ui_changed.emit(on)


## Polish-03 #4 (the owner: "entering build mode: only the build-mode UI is on screen; hide all other HUD"): every
## part of the HUD steps aside but the build bar (group build_ui) and the short notes (group keep_when_hidden: what
## the build mode says); all come back as they were.
var build_mode: bool = false


func set_build_mode(on: bool) -> void:
	if build_mode == on:
		return
	build_mode = on
	close_popups()
	for c: Node in get_children():
		if not c is Control or c == _show_again or c.is_in_group(&"build_ui") or c.is_in_group(&"keep_when_hidden"):
			continue
		if on:
			c.set_meta(&"before_build", (c as Control).visible)
			(c as Control).visible = false
		elif c.has_meta(&"before_build"):
			(c as Control).visible = bool(c.get_meta(&"before_build")) and not hidden_ui
			c.remove_meta(&"before_build")


## The bottom row shown or hidden (build mode hides it).
## Polish-02 #18: a main button if it shows, else the button that unfolds them (the tutorial points there first;
## rewards fly there).
func dock_target(id: String) -> Control:
	var b := _dock.get(id) as Control
	if b != null and b.is_visible_in_tree():
		return b
	if b != null and _burger_card != null and _burger_card.is_ancestor_of(b):
		return _burger
	return b


## Polish-02 #19: how many customers are in town now.
func set_customers(n: int) -> void:
	if _customers != null:
		(_customers.get_child(_customers.get_child_count() - 1) as Label).text = str(n)


func set_dock_visible(on: bool) -> void:
	if _dock_row != null:
		_dock_row.visible = on and not hidden_ui
	if not on and _more_card != null:
		_more_card.visible = false


## The bell's badge: how many notifications wait unread (0 hides it).
func set_unread(n: int) -> void:
	if _bell_badge != null:
		_bell_badge.visible = n > 0
		((_bell_badge.get_child(0)) as Label).text = str(mini(n, 99))


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_H and not k.ctrl_pressed and not k.meta_pressed:
		set_hidden_ui(not hidden_ui)
		get_viewport().set_input_as_handled()


## Polish-04 #38: a gentle pointer at a button or card for a few seconds: a gold arrow bobbing over it and a soft glow
## ring round it. A view only; nothing is clicked for the player.
const POINT_SECONDS: float = 6.0
var _pointer: Control


func point_at(target: Control) -> void:
	if _pointer != null and is_instance_valid(_pointer):
		_pointer.queue_free()
	if target == null or not target.is_visible_in_tree():
		return
	_pointer = HintPointer.new()
	_pointer.target = target
	_pointer.seconds = POINT_SECONDS
	add_child(_pointer)


## Whether a pointer is showing now.
func pointing() -> bool:
	return _pointer != null and is_instance_valid(_pointer) and not _pointer.is_queued_for_deletion()

