class_name GameHud
extends CanvasLayer
## The game's HUD (a view only; game-flow.md section 4): frosted-glass pieces that let the world show through, after
## cozy games' light interfaces. Top left: the level badge and one bar of counters (coins 銭, kitsunebi 狐火, the
## atmosphere lantern). Top right: the clock and the menu button. Left: the chapter's goals on a card that folds away.
## Bottom right: a dock of round picture buttons (storehouse, orders, book, shop, build). Messages on a glass pill;
## the action bubble over what was clicked; the list window (ActionPanel) for long lists.

signal storehouse_pressed
signal customers_pressed  # (D1198: the customers' count clicked)
signal mood_pressed  # (polish-05 §6, D1258: the market mood clicked: "Why?")
const MOOD_COLOURS: Array[Color] = [Color("e8806a"), Color("e8b36a"), Color("e8e0cc"), Color("b9e08a"), Color("8fe0a8")]
signal customers_met_pressed  # (D1220: the Toolkit's Customers: who the player has talked to)
signal shop_pressed
signal build_pressed
signal orders_pressed
signal book_pressed
signal staff_pressed
@warning_ignore("unused_signal")
signal today_pressed
signal menu_pressed
signal photo_pressed
## The market's sign: open the market, or close it (D102).
signal market_pressed
## Turn the view a quarter round (-1 left, +1 right); right-drag or Q / E turn freely, all the way round.
@warning_ignore("unused_signal")
signal turn_pressed(direction: int)
signal bell_pressed  # (D247: the notification list)
signal town_pressed  # (polish-01 item 44: the level badge opens the town overview)
signal time_pressed  # (D627: the time card: move the time for coins)
signal achievements_pressed  # (D247: the achievements book)
signal news_pressed  # (D247: the town news board)
signal hint_pressed  # (polish-04 #38: the chapter's hint for the current step)
signal map_pressed  # (D493: the Map, in the bottom bar now)
signal walk_pressed  # (D578: walk as the hero, third person)
signal priority_pressed  # (D757: goods on sale, priority making)
signal places_pressed  # (D898: the player's shops, pens and factories, each opened where the player is)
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
var _mood: Button  # (polish-05 §6: the market mood under the level's bar)
var _atmos: Label
var _clock: Label
var _weather: Label
var _toast: Label
var _toast_pill: UiPanel
var _toast_icon: TextureRect
var _toast_plain: StyleBox  # (D1170: the pill's own look, back after a highlighted notice)
var _toast_high: bool = false
var _hint: Label
var _toast_t: float = 0.0
## D1183: what a click on the notice does (none: the notice lets clicks through to the world).
var _toast_click: Callable = Callable()
var _toast_x: Button  # (D1225: a held notice's ✕)
var _goals_card: UiPanel
var _goals: VBoxContainer
var _goals_title: Label
## Polish-03 #33 (the owner: "chapter card: remove fold/expand; there's a Chapters button now"): the card is never
## folded; the Chapters button shows or hides it.
var _goals_folded: bool = false
## D696 (the owner: "it should scroll when it overflows, never run off the screen"; "the pack reward on top, with its
## claim"): the rows scroll inside the card; the pack's row stays above them.
var _goals_scroll: ScrollContainer
var _goals_top: VBoxContainer
var _goal_entries: Array = []
var _orders_badge: Control
var _today_badge: Control
var rings: OrderRings
var _dock: Dictionary = {}
var _more_row: GridContainer
var _more_card: UiPanel
## A scene or a card is over the game (GamePlay sets it): the side pieces step aside.
var overlay_open: bool = false
## D963 (the owner: "while a tip is on, hide the chapter card until the player has done the tip or hidden it"): the
## Coach is showing a step.
var coaching: bool = false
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
## D469: the day card's second line: today's extras when they don't fit beside the time (a flow, right-aligned).
var _chip_row: HFlowContainer
var _chips_inline: bool = true
## D463: the top's two parts: the left column (status card, Menu and Chapters, the menu or the goals) and the day card.
const EDGE: float = 12.0
var _left: VBoxContainer
var _status_card: UiPanel
var _day_card: UiPanel
var _period: Label
var _day_text: String = ""
var _weather_text: String = ""
var _bell: Button
var _bell_badge: Control
var _eye: Button
var _dock_row: Control
var _dock_card: GridContainer          # (D493: the bottom bar's buttons; D506b: in the toolkit's panel)
var _kit_panel: UiPanel
var _kit: Button                       # (D506: the toolkit button that opens and closes the bar)
var _kit_cells: Array[Control] = []
var _kit_dot: Control
var kit_open: bool = false
var _map_badge: Label
const DOCK_BUTTON: float = 46.0
const DOCK_CELL: float = 70.0
var _burger: Button                    # (polish-02 #17)
var _burger_card: UiPanel
var _chapters: Button
## D594: every chapter done: the Chapters button opens their book.
var story_done: bool = false:
	set(v):
		story_done = v
		_refresh_story_buttons()
signal chapters_book_pressed
## D688: the end game's own book (the days' challenges, their packs).
signal challenges_book_pressed
## D870 (the owner: "keep showing the challenges and the chapters, the player switching any time; a chevron on Chapters
## and Challenges so the player knows they fold and unfold"): what the card shows ("chapter" or "challenges"); each
## button shows its own, or folds the card when it is already showing; its chevron says which (▼ open, ▶ folded).
signal view_changed
var view: String = "chapter"
var view_chosen: bool = false  # (D876: the player picked one this session: kept)
var challenges_open: bool = false:
	set(v):
		if challenges_open == v:
			return
		challenges_open = v
		_refresh_story_buttons()
var _challenges: Button
var _hint_b: Button
var _book_b: Button
var _goals_hidden: bool = false        # (Chapters hides or shows the chapter's goals)
var _customers: HBoxContainer          # (polish-02 #19: customers in town now)
## D247: the interface is hidden (Hide UI): only the notifications and a small eye to bring it back.
var hidden_ui: bool = false
var _show_again: Button


## D1193: the HUD on screen (cards fly their rewards to its counters).
static var current: GameHud

func _ready() -> void:
	current = self
	layer = 15
	# D463 (the owner, 13 Dec: "these cards are still not looking good, redesign them, make them look better and
	# professional"): the top of the screen in two parts that never cover each other. Left, one column: the status card
	# (the town level and the money), under it Menu and Chapters as two labelled buttons, then the menu or the chapter's
	# goals. Right, the day card: the time, the day and the weather, today's extras, the customers in town, the bell. (In
	# D335's wrapping row the day card dropped onto Menu and Chapters when the screen was narrow.) If the screen is too
	# narrow for both side by side, the day card moves below the status card's line instead (_fit_top).
	_left = VBoxContainer.new()
	_left.name = "LeftColumn"
	_left.position = Vector2(EDGE, EDGE)
	_left.add_theme_constant_override(&"separation", 8)
	_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_left)
	_status_card = UiPanel.make(&"tag", Vector4(4, 3, 6, 3))
	_status_card.name = "StatusCard"
	_status_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_left.add_child(_status_card)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 0)
	_status_card.add_child(top)
	# the town level: the star with its number, its name and the bar to the next level (a tap opens Your town)
	var badge: UiPanel = UiPanel.make(&"tag", Vector4(10, 6, 14, 6))
	top.add_child(badge)
	badge.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	badge.tooltip_text = tr("Your town: citizens, progress, market and farm")
	badge.gui_input.connect(func(e: InputEvent) -> void:  # (polish-01 item 44)
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			town_pressed.emit())
	var lv := HBoxContainer.new()
	lv.add_theme_constant_override(&"separation", 8)
	badge.add_child(lv)
	var star := Control.new()
	star.custom_minimum_size = Vector2(30, 30)
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
	_skill_dot = _dot("!")  # (polish-04 #40: skill points to spend; on the star's corner, clear of its number)
	_skill_dot.name = "SkillDot"
	_skill_dot.tooltip_text = tr("Skill points to spend: Your town → Skills")
	_skill_dot.offset_left = -3
	_skill_dot.offset_top = -9
	star.add_child(_skill_dot)
	_skill_dot.visible = false
	var lv_col := VBoxContainer.new()
	lv_col.alignment = BoxContainer.ALIGNMENT_CENTER
	lv_col.add_theme_constant_override(&"separation", 3)
	lv.add_child(lv_col)
	var lv_name: Label = UiStyle.label(tr("Town level"), 9, Color(UiPanel.TEXT, 0.78))
	lv_col.add_child(lv_name)
	_xp = _bar(78.0)
	lv_col.add_child(_xp)
	_mood = UiStyle.button("", 8)
	_mood.name = "MoodChip"
	_mood.flat = true
	_mood.focus_mode = Control.FOCUS_NONE
	_mood.tooltip_text = tr("Market mood: click to see why")
	_mood.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_mood.add_theme_constant_override(&"h_separation", 3)
	_mood.pressed.connect(func() -> void: mood_pressed.emit())
	lv_col.add_child(_mood)
	# the money: coins, kokorozuke and the market's atmosphere
	var wallet: UiPanel = UiPanel.make(&"tag", Vector4(14, 6, 16, 6))
	top.add_child(wallet)
	var counters := HBoxContainer.new()
	counters.add_theme_constant_override(&"separation", 16)
	wallet.add_child(counters)
	_coins = _counter(counters, "coin", tr("Coins"))
	_fox = _counter(counters, "kokorozuke", tr("Kokorozuke: tips customers leave you"))
	_atmos = _counter(counters, "lantern", tr("Atmosphere: decorations bring more and rarer visitors"))
	# --- right: the day card
	_day_card = UiPanel.make(&"tag", Vector4(4, 3, 8, 3))
	_day_card.name = "DayCard"
	_day_card.anchor_left = 1.0
	_day_card.anchor_right = 1.0
	_day_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_day_card.offset_left = -EDGE
	_day_card.offset_right = -EDGE
	_day_card.offset_top = EDGE
	add_child(_day_card)
	# D469 (the owner: the wrapped card "does not look good at all"): the first line always holds the day ring, the time,
	# the customers and the bell together; today's extras sit between the time and the customers while there is room,
	# else on a second line of chips under them, right-aligned (_fit_top)
	var day_rows := VBoxContainer.new()
	day_rows.add_theme_constant_override(&"separation", 0)
	_day_card.add_child(day_rows)
	_corner = HBoxContainer.new()
	_corner.add_theme_constant_override(&"separation", 0)
	_corner.alignment = BoxContainer.ALIGNMENT_END
	day_rows.add_child(_corner)
	_chip_row = HFlowContainer.new()
	_chip_row.add_theme_constant_override(&"h_separation", 0)
	_chip_row.add_theme_constant_override(&"v_separation", 4)
	_chip_row.alignment = FlowContainer.ALIGNMENT_END
	var chip_pad := MarginContainer.new()  # (a little room under the first line and at the card's right edge)
	chip_pad.add_theme_constant_override(&"margin_top", 2)
	chip_pad.add_theme_constant_override(&"margin_bottom", 4)
	chip_pad.add_theme_constant_override(&"margin_right", 4)
	chip_pad.add_child(_chip_row)
	chip_pad.visible = false  # (shown by _fit_top when today's extras need the second line)
	day_rows.add_child(chip_pad)
	# the time large, the part of the day beside it; under them the day and the weather (its tooltip: the rest, D247)
	var clock_pill: UiPanel = UiPanel.make(&"tag", Vector4(12, 5, 14, 5))
	_clock_pill = clock_pill
	clock_pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND  # (D627: a click moves the time, for coins)
	# (D1134: and the forecast first)
	clock_pill.tooltip_text = tr("Click for the forecast (and to move the time)")
	clock_pill.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			time_pressed.emit())
	_corner.add_child(clock_pill)
	var clock_row := HBoxContainer.new()
	clock_row.add_theme_constant_override(&"separation", 8)
	clock_pill.add_child(clock_row)
	var clock_pic: TextureRect = Icons.line("clock", 22.0)
	clock_pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	clock_row.add_child(clock_pic)
	var clock_col := VBoxContainer.new()
	clock_col.add_theme_constant_override(&"separation", -2)
	clock_col.alignment = BoxContainer.ALIGNMENT_CENTER
	clock_row.add_child(clock_col)
	var time_row := HBoxContainer.new()
	time_row.add_theme_constant_override(&"separation", 6)
	clock_col.add_child(time_row)
	_clock = UiStyle.title("", 13, UiPanel.TEXT)
	_clock.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	time_row.add_child(_clock)
	_period = UiStyle.label("", 10, Color("ffd59a"))
	_period.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_period.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	time_row.add_child(_period)
	_weather = UiStyle.label("", 9, Color(UiPanel.TEXT, 0.72))
	_weather.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	clock_col.add_child(_weather)
	# today's extras (today's special, the fair, a blessing: D93): each a small chip of its own in the flow, after the
	# clock (set_today)
	# the customers in town now (polish-02 #19), and the bell
	_customers = Icons.amount("person", "0", 20.0, UiPanel.TEXT)
	var cust_label := _customers.get_child(_customers.get_child_count() - 1) as Label
	cust_label.add_theme_font_override(&"font", UiStyle.TITLE_FONT)
	cust_label.add_theme_font_size_override(&"font_size", UiStyle.text_size(12))
	var cust_pill: UiPanel = UiPanel.make(&"tag", Vector4(12, 6, 10, 6))
	cust_pill.tooltip_text = tr("Customers in town now") + "\n" + tr("Click to see who is here")
	cust_pill.add_child(_customers)
	# (D1198, the owner: "clicking this shows who is in the market: talk to them or see their profile")
	cust_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	cust_pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cust_pill.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			customers_pressed.emit())
	_corner.add_child(cust_pill)
	var bell_pill: UiPanel = UiPanel.make(&"tag", Vector4(8, 4, 4, 4))
	_corner.add_child(bell_pill)
	_bell = Icons.round_button("bell", tr("Notifications"), 32.0, &"default", "", "", false, true)
	_bell.pressed.connect(func() -> void: bell_pressed.emit())
	bell_pill.add_child(_bell)
	_bell_badge = _dot("0")
	_bell_badge.offset_left = -15
	_bell_badge.offset_top = -3
	_bell.add_child(_bell_badge)
	_bell_badge.visible = false
	# --- under the status card: Menu (everything else, Settings too) and Chapters, as two labelled buttons
	var row2 := HBoxContainer.new()
	row2.name = "MenuRow"
	row2.add_theme_constant_override(&"separation", 6)
	row2.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_left.add_child(row2)
	_burger = _labelled_button("menu", tr("Menu"))
	_burger.tooltip_text = tr("Menu")
	_burger.pressed.connect(func() -> void:
		_burger_card.visible = not _burger_card.visible)
	row2.add_child(_burger)
	_chapters = _labelled_button("book", tr("Chapters"))
	_chapters.tooltip_text = tr("Chapters: this chapter's goals")
	_chapters.pressed.connect(func() -> void:
		_burger_card.visible = false
		if story_done:  # (D594, the owner: "once every chapter is done, Chapters shows the book of chapters")
			chapters_book_pressed.emit()
			return
		_pick_view("chapter"))
	row2.add_child(_chapters)
	# D688 (the owner: "when the chapters are done, show the done check on Chapters; the challenges have their own
	# button like Menu and Chapters"): Challenges shows or hides the day's list
	_challenges = _labelled_button("star", tr("Challenges"))
	_challenges.tooltip_text = tr("The orders of the day")
	_challenges.visible = false
	_challenges.pressed.connect(func() -> void:
		_burger_card.visible = false
		_pick_view("challenges"))
	row2.add_child(_challenges)
	_burger_card = UiPanel.make(&"small", Vector4(14, 12, 14, 10))
	_burger_card.name = "BurgerMenu"
	_burger_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_burger_card.visible = false
	_left.add_child(_burger_card)
	var burger_grid := GridContainer.new()
	burger_grid.add_theme_constant_override(&"h_separation", 12)
	burger_grid.add_theme_constant_override(&"v_separation", 8)
	_burger_card.add_child(burger_grid)
	# polish-04 #34: the burger also holds the Storehouse and the Collection book
	burger_grid.columns = 4
	# (D493: the Storehouse and Staff are in the bottom bar now)
	burger_grid.columns = 3
	for entry: Array in [["settings", tr("Settings"), menu_pressed], ["eye", Controls.with_key(tr("Hide the interface"), &"hibi_hide_ui"), Signal()],
			["book", tr("Collection book"), book_pressed], ["medal", tr("Achievements"), achievements_pressed],
			["camera", Controls.with_key(tr("Photo"), &"hibi_photo"), photo_pressed], ["news", tr("Town news"), news_pressed]]:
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
	# --- D493 (the owner chose: "one lantern-night bar centred at the bottom: Map, Orders, Shop, Build (larger, in the
	# middle), Storehouse, Staff"): the game's core actions together at the bottom; Quests are a tab of the Orders window
	# (their dot on Orders); the Menu keeps the rest
	# D506 (the owner: "why is Build bigger; in the middle it covers the screen: put them all in a toolkit button,
	# small at the bottom right, that opens when clicked"): the bar sits at the bottom right, closed to one round
	# toolkit button; clicking it opens the six buttons, all one size (and closes them again).
	# D506b (the owner: "opened to the side it overlaps the order rings; no card round the toolkit button; open it
	# upwards"): the button alone, no card; it opens a small panel just above it, two buttons a row
	var bar := VBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 8)
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.name = "Dock"
	bar.anchor_left = 1.0
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_right = -12
	bar.offset_bottom = -10
	add_child(bar)
	_dock_row = bar
	_kit_panel = UiPanel.make(&"small", Vector4(12, 10, 12, 6))
	_kit_panel.visible = false
	_kit_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	bar.add_child(_kit_panel)
	_dock_card = GridContainer.new()
	_dock_card.columns = 3  # (D1221, the owner: "make this 3x3": nine buttons, three rows of three)
	_dock_card.add_theme_constant_override(&"h_separation", 8)
	_dock_card.add_theme_constant_override(&"v_separation", 4)
	_kit_panel.add_child(_dock_card)
	_more_card = UiPanel.make(&"small", Vector4(14, 12, 14, 10))  # (kept for the old callers: the burger holds "more")
	_more_card.visible = false
	add_child(_more_card)
	_more_row = GridContainer.new()
	_more_card.add_child(_more_row)
	# D613 (the owner: "put the Map button outside the Toolkit, left of the Toolkit button"; its green count removed)
	for entry: Array in [["orders", tr("Orders"), orders_pressed, &"default", DOCK_BUTTON],
			["shop", tr("Shop"), shop_pressed, &"buy", DOCK_BUTTON],
			["build", Controls.with_key(tr("Build"), &"hibi_build"), build_pressed, &"default", DOCK_BUTTON],
			["storehouse", tr("Storehouse"), storehouse_pressed, &"default", DOCK_BUTTON],
			["person", tr("Staff"), staff_pressed, &"default", DOCK_BUTTON],
			["catalog_stepping_stones_a", Controls.with_key(tr("Walk"), &"hibi_walk"), walk_pressed, &"default", DOCK_BUTTON],  # (D578)
			["coin", tr("Priority"), priority_pressed, &"default", DOCK_BUTTON],  # (D757)
			["town_lot", tr("Your places"), places_pressed, &"default", DOCK_BUTTON],  # (D898)
			["talk", tr("Customers"), customers_met_pressed, &"default", DOCK_BUTTON]]:  # (D1220)
		var b: Button = Icons.round_button(entry[0], entry[1], float(entry[4]), entry[3], "", "", false, true)
		_dock[String(entry[0])] = b
		var sig: Signal = entry[2]
		b.pressed.connect(func() -> void:
			if kit_open:
				toggle_kit()  # (D506b: the panel closes once a button is chosen)
			sig.emit())
		var cap: VBoxContainer = Icons.captioned(b, String(entry[1]).get_slice(" (", 0), DOCK_CELL)
		cap.size_flags_vertical = Control.SIZE_SHRINK_END
		_kit_cells.append(cap)
		_dock_card.add_child(cap)
		if entry[0] == "orders":
			_orders_badge = _dot("0")
			b.add_child(_orders_badge)
	_dock["goals"] = _dock["orders"]  # (D493: the day's tasks are in the Orders window)
	var map_b: Button = Icons.round_button("map", Controls.with_key(tr("Map"), &"hibi_map"), DOCK_BUTTON, &"default", "", "", false, true)
	_dock["map"] = map_b
	map_b.pressed.connect(func() -> void:
		if kit_open:
			toggle_kit()
		map_pressed.emit())
	var map_cap: VBoxContainer = Icons.captioned(map_b, tr("Map"), DOCK_CELL)
	map_cap.size_flags_vertical = Control.SIZE_SHRINK_END
	# (D613b, the owner: "no: the Map on the LEFT of the Toolkit, apart": the two side by side at the bottom; the
	# Toolkit's panel still opens above them)
	var bottom := HBoxContainer.new()
	bottom.name = "MapAndKit"
	bottom.add_theme_constant_override(&"separation", -12)  # (the owner: "put them closer": the cells' spare width overlaps)
	bottom.size_flags_horizontal = Control.SIZE_SHRINK_END
	bottom.add_child(map_cap)
	_dock_row.add_child(bottom)
	_kit = Icons.round_button("bundle", Controls.with_key(tr("Toolkit"), &"hibi_toolkit"), DOCK_BUTTON, &"primary", "", "", false, true)
	_kit.pressed.connect(toggle_kit)
	var kit_cap: VBoxContainer = Icons.captioned(_kit, tr("Toolkit"), DOCK_CELL)
	kit_cap.size_flags_horizontal = Control.SIZE_SHRINK_END
	bottom.add_child(kit_cap)
	_kit_dot = _dot("!")  # (something waits inside: an order to hand over, things ready on the farm)
	_kit_dot.visible = false
	_kit.add_child(_kit_dot)
	# --- the taken orders' patience rings, above the dock
	rings = OrderRings.new()
	rings.anchor_left = 0.5
	rings.anchor_right = 0.5
	rings.anchor_top = 1.0
	rings.anchor_bottom = 1.0
	rings.grow_horizontal = Control.GROW_DIRECTION_BOTH
	rings.grow_vertical = Control.GROW_DIRECTION_BEGIN
	rings.offset_bottom = -14  # (D506: the toolkit is at the bottom right: the rings sit low in the middle)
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
	# D912 (the owner: "this kind of notice needs to be over the window, not under it, so the player knows what is
	# going on"): the messages on a layer of their own over every window and card (windows 35, cards 45–60)
	var toast_layer := CanvasLayer.new()
	toast_layer.name = "ToastLayer"
	toast_layer.layer = 80
	add_child(toast_layer)
	var toast_root := Control.new()
	toast_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	toast_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_layer.add_child(toast_root)
	toast_root.add_child(_toast_pill)
	var toast_row := HBoxContainer.new()  # (D1170: an icon before the words, for the highlighted notices)
	toast_row.add_theme_constant_override(&"separation", 8)
	toast_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_toast_pill.add_child(toast_row)
	_toast_icon = TextureRect.new()
	_toast_icon.custom_minimum_size = Vector2(22, 22)
	_toast_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_toast_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_toast_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_toast_icon.visible = false
	toast_row.add_child(_toast_icon)
	_toast = UiStyle.label("", 12, UiPanel.TEXT)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_row.add_child(_toast)
	# D1225 (the owner: "the thief's and the giant's notice can't be closed, only opened"): a held notice has its ✕
	_toast_x = Icons.round_button("close", tr("Close"), 26.0)
	_toast_x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_toast_x.visible = false
	_toast_x.pressed.connect(func() -> void:
		_toast_t = minf(_toast_t, 0.3)
		_toast_x.visible = false)
	toast_row.add_child(_toast_x)
	_toast_pill.visible = false
	_toast_plain = _toast_pill.get_theme_stylebox(&"panel")
	# D1183 (the owner: "the thief's notice in the middle should be clickable"): a notice with an action takes the click
	_toast_pill.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _toast_click.is_valid():
			_toast_pill.accept_event()
			_toast_click.call())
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
	_goals_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN  # (D463: in the left column, under Menu and Chapters)
	_left.add_child(_goals_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	_goals_card.add_child(col)
	# D474 (the owner's screenshot: a long chapter title ran under the "?"): the title and the hint side by side in a
	# row, the title wrapping onto a second line when long; the "?" keeps its own place at the right
	var head := HBoxContainer.new()  # (the chapter's title: no fold arrow, no click)
	head.add_theme_constant_override(&"separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	_goals_title = UiStyle.title("", 12, UiPanel.TEXT)
	_goals_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goals_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goals_title.custom_minimum_size = Vector2(190, 0)
	_goals_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goals_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_goals_title)
	# polish-04 #38 (the owner: "a chapter hint button: a hint for the current step; it can point at the right building
	# or button"): a small round "?" at the card's top right
	# (D688, the owner: "fix this UI": the three buttons one look: round, a line icon each)
	var hint_b: Button = Icons.round_button("help", tr("Hint: what to do next"), 30.0)
	hint_b.name = "Hint"
	hint_b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hint_b.mouse_filter = Control.MOUSE_FILTER_STOP
	hint_b.pressed.connect(func() -> void: hint_pressed.emit())
	head.add_child(hint_b)
	_hint_b = hint_b
	# D606 (the owner: "clicking Chapters should give the option to view the chapters' book, even before it is done"):
	# a book beside the "?" opens it
	var book_b: Button = Icons.round_button("book", tr("The chapters' book"), 30.0)
	book_b.name = "ChaptersBook"
	book_b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	book_b.mouse_filter = Control.MOUSE_FILTER_STOP
	book_b.pressed.connect(func() -> void:
		if story_done or view == "challenges":  # (D688: the challenges' own book once the story is over; D870: or shown)
			challenges_book_pressed.emit()
		else:
			chapters_book_pressed.emit())
	head.add_child(book_b)
	_book_b = book_b
	# (D696, the owner: "remove this button: the Challenges button folds it": the fold button of D682 is gone)
	_goals_top = VBoxContainer.new()
	_goals_top.add_theme_constant_override(&"separation", 6)
	col.add_child(_goals_top)
	_goals_scroll = ScrollContainer.new()
	_goals_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_goals_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	col.add_child(_goals_scroll)
	var gutter := MarginContainer.new()  # (room at the right for the scroll bar: never over the reward buttons)
	gutter.add_theme_constant_override(&"margin_right", 14)
	gutter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goals_scroll.add_child(gutter)
	_goals = VBoxContainer.new()
	_goals.add_theme_constant_override(&"separation", 6)
	_goals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gutter.add_child(_goals)
	_goals_card.visible = false
	# --- bottom left: the market's sign (D102): closed → "Open the market"; open → the time left, "Close the market"
	_market_sign = UiPanel.make(&"tag", Vector4(10, 6, 12, 6))  # (polish-02 #19: the day, first in the top-right group)
	_corner.add_child(_market_sign)
	_corner.move_child(_market_sign, 0)
	_market_sign.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	# polish-02 #17/#19: the parts of the two top cards are sections of one card each, a faint line between them
	for row: Node in [_status_card.get_child(0), _corner]:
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
	return l


## D463: a button with its line icon and its name side by side (Menu, Chapters), in the lantern-night look.
## D688: the story over: Chapters wears its check (and opens the chapters' book), Challenges appears.
## D876: the card switched by the game (not the player): to `which`, unfolded.
func show_view(which: String) -> void:
	if view == which:
		return
	view = which
	_goals_hidden = false
	_refresh_story_buttons()
	view_changed.emit()


func _refresh_story_buttons() -> void:
	if _chapters == null:
		return
	if story_done:
		view = "challenges"
	elif not challenges_open:
		view = "chapter"
	var open_mark: String = "  ▼"  # (D870: open; folded ▶; the game's fonts have these two, not ▾ ▸)
	var shut_mark: String = "  ▶"
	_chapters.text = tr("Chapters") + ("" if story_done else (open_mark if view == "chapter" and not _goals_hidden else shut_mark))
	_chapters.icon = Icons.line_texture("check" if story_done else "book")
	_challenges.visible = story_done or challenges_open
	_challenges.text = tr("Challenges") + (open_mark if view == "challenges" and not _goals_hidden else shut_mark)
	if _book_b != null:
		_book_b.tooltip_text = tr("The challenges' book") if story_done else tr("The chapters' book")


## Polish-05 §13, D1301: the most urgent challenge marker on the Challenges button (NONE clears it).
func set_challenge_marker(kind: int, words: String = "") -> void:
	if _challenges != null:
		StatusMarker.put(_challenges, kind, words)


## D870: Chapters or Challenges pressed: its own view shown (unfolded), or the card folded when it already shows it.
func _pick_view(which: String) -> void:
	view_chosen = true
	if view == which:
		_goals_hidden = not _goals_hidden
	else:
		view = which
		_goals_hidden = false
		view_changed.emit()
	_refresh_story_buttons()


func _labelled_button(icon_id: String, text: String) -> Button:
	var b: Button = UiStyle.night_button(text, 11)
	b.icon = Icons.line_texture(icon_id)
	b.add_theme_constant_override(&"icon_max_width", 16)
	b.add_theme_constant_override(&"h_separation", 7)
	for c: StringName in [&"icon_normal_color", &"icon_focus_color", &"icon_pressed_color", &"icon_hover_pressed_color"]:
		b.add_theme_color_override(c, Color("ffd59a"))
	b.add_theme_color_override(&"icon_hover_color", Color("ffe2b0"))
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		var box := b.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		box.content_margin_left = 12
		box.content_margin_right = 14
		box.content_margin_top = 5
		box.content_margin_bottom = 6
		b.add_theme_stylebox_override(state, box)
	b.focus_mode = Control.FOCUS_NONE
	return b


## D463: an amount with its thousands grouped the player's way (68,603 · 68.603 · 68 603).
static func grouped(n: int) -> String:
	var digits: String = str(absi(n))
	var lang: String = GameLanguage.current()
	var sep: String = "." if lang in ["de", "es", "it", "vi"] else ("\u202f" if lang in ["fr", "ru"] else ",")
	var out: String = ""
	while digits.length() > 3:
		out = sep + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if n < 0 else "") + digits + out


## D469: the day card keeps to the top right, beside the status card. Today's extras go beside the time while the
## whole line fits the room there, else onto the card's second line (wrapping again only if they are wider than the
## room). The faint line between parts only between neighbours that show.
func _fit_top() -> void:
	if _day_card == null or _status_card == null:
		return
	var width: float = get_viewport().get_visible_rect().size.x
	var room: float = maxf(220.0, width - EDGE * 2.0 - _status_card.size.x - 14.0)
	var pad: float = _day_card.get_theme_stylebox(&"panel").get_minimum_size().x
	var essentials: float = 0.0
	var chips: float = 0.0
	for c: Node in _corner.get_children():
		if c is Control and (c as Control).visible and not _today_chips.has(c):
			essentials += (c as Control).get_combined_minimum_size().x
	for c: Control in _today_chips:
		chips += c.get_combined_minimum_size().x
	var inline: bool = essentials + chips <= room - pad
	if inline != _chips_inline:
		_chips_inline = inline
		_place_chips()
	var flow_w: float = 0.0 if inline else minf(chips, room - pad - 4.0)
	if not is_equal_approx(_chip_row.custom_minimum_size.x, flow_w):
		_chip_row.custom_minimum_size.x = flow_w
	_chip_row.get_parent().visible = not inline and not _today_chips.is_empty()
	var w: float = _day_card.get_combined_minimum_size().x  # (pinned to the right edge: it grows and shrinks leftward)
	if not is_equal_approx(_day_card.offset_left, _day_card.offset_right - w):
		_day_card.offset_left = _day_card.offset_right - w
	# what shows under the top (the notifications, the short messages, the hint) starts below the day card
	var below: float = _day_card.offset_top + _day_card.get_combined_minimum_size().y + 8.0
	for c: Node in get_children():
		if c is NotificationStack and not is_equal_approx((c as Control).offset_top, below):
			(c as Control).offset_top = below
	_toast_pill.offset_top = maxf(70.0, below + 6.0)
	_hint.offset_top = maxf(104.0, below + 40.0)
	var first: bool = true
	for c: Node in _corner.get_children():
		if not (c is Control and (c as Control).visible):
			continue
		if c is UiPanel:
			var st := (c as UiPanel).get_theme_stylebox(&"panel") as StyleBoxFlat
			var line: int = 0 if first else 1
			if st != null and st.border_width_left != line:
				st.border_width_left = line
		first = false


## D696: the goals card never runs off the screen: its rows take what they need, up to the room above the bottom (the
## order rings, the dock); past that they scroll.
func _fit_goals() -> void:
	if _goals_scroll == null or not _goals_card.is_visible_in_tree():
		return
	var inner: Control = _goals.get_parent() as Control
	var want: float = inner.get_combined_minimum_size().y
	var room: float = get_viewport().get_visible_rect().size.y - _goals_scroll.global_position.y - 120.0
	var h: float = clampf(want, 0.0, maxf(140.0, room))
	if not is_equal_approx(_goals_scroll.custom_minimum_size.y, h):
		_goals_scroll.custom_minimum_size.y = h
		_goals_card.reset_size()
	if not is_equal_approx(_goals_scroll.custom_minimum_size.x, inner.get_combined_minimum_size().x):
		_goals_scroll.custom_minimum_size.x = inner.get_combined_minimum_size().x


## Today's chips beside the time (inline) or on the second line.
func _place_chips() -> void:
	var at: int = _clock_pill.get_index() + 1
	for c: Control in _today_chips:
		if c.get_parent() != null:
			c.get_parent().remove_child(c)
		if _chips_inline:
			_corner.add_child(c)
			_corner.move_child(c, at)
			at += 1
		else:
			_chip_row.add_child(c)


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
	_fit_top()
	_fit_goals()
	if game != null:
		rings.game = game
		# (the counters roll toward their new value, so a sale is seen arriving)
		_shown_coins = float(game.coins) if _shown_coins < 0.0 else move_toward(_shown_coins, game.coins, maxf(1.0, absf(game.coins - _shown_coins) * delta * 6.0))
		_shown_fox = float(game.fox) if _shown_fox < 0.0 else move_toward(_shown_fox, game.fox, maxf(1.0, absf(game.fox - _shown_fox) * delta * 6.0))
		_coins.text = grouped(int(round(_shown_coins)))
		_fox.text = grouped(int(round(_shown_fox)))
		_level.text = str(game.level)
		if _skill_dot != null:
			_skill_dot.visible = game.skill_points() > 0
		_xp.value = float(game.xp) / float(GameState.xp_for(game.level) if game.level < LevelTrack.MAX_LEVEL else LevelTrack.GIFT_XP)  # (D820)
		_atmos.text = grouped(atmosphere)
		if _mood != null:  # (polish-05 §6: its tier's name and kanji, coloured by how happy)
			var t: int = MarketMood.tier(game)
			_mood.text = "%s %s" % [MarketMood.TIER_KANJI[t], tr(MarketMood.TIER_NAMES[t])]
			_mood.add_theme_color_override(&"font_color", MOOD_COLOURS[t])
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
			ready += DailyQuests.claimable(game)  # (D493: the day's tasks to claim, in the Orders window now)
			_orders_badge.visible = ready > 0
			_update_kit_dot()
			((_orders_badge.get_child(0)) as Label).text = str(ready)
	if _goals_card != null:  # (the goals step aside while a window, a bubble or a scene is open: nothing over them)
		_goals_card.visible = not _goal_entries.is_empty() and not panel.visible and not bubble.visible and not overlay_open and not hidden_ui \
			and not _goals_hidden and not (_burger_card != null and _burger_card.visible) and not build_mode and not coaching
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast_pill.modulate.a = clampf(_toast_t * 2.0, 0.0, 1.0)
		# D1331 (the owner, from the screenshots: the giant's held notice covered every window's title): a held notice
		# (the giant's, the thief's) steps aside while a pop-up or window is open, and comes back when it closes
		_toast_pill.visible = _toast_t > 0.0 and not hidden_ui and not (_toast_t > 1.0e8 and ModalGate.any_open())


## The clock's words (period · time).
var _clock_pill: UiPanel
var _today_chips: Array[Control] = []  # (D463: today's extras, each a chip in the day card's flow)
var _today_key: String = ""


## The day's extras under the clock: [[icon id, words]] (empty: hidden).
func set_today(entries: Array) -> void:
	var key: String = str(entries)
	if key == _today_key:
		return
	_today_key = key
	for c: Control in _today_chips:
		if c.get_parent() != null:
			c.get_parent().remove_child(c)
		c.queue_free()
	_today_chips.clear()
	for e: Array in entries:
		_today_chips.append(_today_entry(String(e[0]), String(e[1])))
	_place_chips()


## Polish-03 #2 (the owner: "the special text overlaps the icon"): one of the day's extras as its picture on the left
## and its words on the right, side by side, never over each other (an item's id, today's special, used to come out as
## an item tile with the words laid over its corner).
func _today_entry(icon_id: String, words: String) -> Control:
	# D463: each extra a small chip of its own (a faint lit pill), so three of them read as three things
	var chip := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1.0, 0.82, 0.5, 0.07)
	box.border_color = Color(1.0, 0.82, 0.5, 0.18)
	box.set_border_width_all(1)
	box.set_corner_radius_all(10)
	box.content_margin_left = 6
	box.content_margin_right = 9
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	box.anti_aliasing = true
	chip.add_theme_stylebox_override(&"panel", box)
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(row)
	var full: Texture2D = Icons.get_icon(icon_id)
	var pic := TextureRect.new()
	pic.texture = full if full != null else Icons.line_texture(icon_id)
	if full == null:
		pic.material = Icons.glow_material(&"default")
	pic.custom_minimum_size = Vector2(20, 20)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var shown: String = words
	var l: Label = UiStyle.label(shown, 10, UiPanel.TEXT)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	if not Icons.name_of(icon_id).is_empty():  # (today's special: which good, on hover)
		chip.tooltip_text = Icons.name_of(icon_id)
	var cell := MarginContainer.new()  # (a little room on each side in the day card's flow)
	for side: StringName in [&"margin_left", &"margin_right"]:
		cell.add_theme_constant_override(side, 4)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cell.add_child(chip)
	return cell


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
		_weather_text = text.get_slice("\n", 0)
		_show_day_line()
		(_weather.get_parent().get_parent().get_parent() as Control).tooltip_text = text


## "Day 2 · Night · 2:20 AM": D463 shows the time large, the part of the day beside it, and the day under them with the
## weather.
func set_clock(text: String) -> void:
	if _clock == null:
		return
	var parts: PackedStringArray = text.split(" · ")
	_clock.text = parts[parts.size() - 1]
	_period.text = parts[1] if parts.size() >= 3 else ""
	_period.visible = not _period.text.is_empty()
	_day_text = parts[0] if parts.size() >= 2 else ""
	_show_day_line()


func _show_day_line() -> void:
	var bits: Array[String] = []
	for b: String in [_day_text, _weather_text]:
		if not b.is_empty():
			bits.append(b)
	_weather.text = " · ".join(bits)
	_weather.visible = not bits.is_empty()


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
var _tip: PanelContainer
var _tip_text: Label


func world_tip(text: String) -> void:
	if _tip == null:  # (D824: the same paper note as every tooltip)
		_tip = PanelContainer.new()
		_tip.add_theme_stylebox_override(&"panel", UiStyle.note_box())
		_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tip.z_index = 50
		add_child(_tip)
		_tip_text = UiStyle.note_label("", 10)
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


## D1170 (the owner: "put the thief notice, highlighted, in the middle of the screen like the other notices"):
## `highlight` (its alpha above 0) gives it that colour's edge and glow, `icon` a picture before it; it pops a little
## and stays longer.
func toast(text: String, highlight: Color = Color(0, 0, 0, 0), icon: String = "", hold: bool = false,
		on_click: Callable = Callable()) -> void:
	if highlight.a <= 0.0 and _toast_high and _toast_pill.visible and _toast_t > 0.0:
		return  # (D1171: a highlighted notice stays up until its time; a plain one never covers it)
	_toast_high = highlight.a > 0.0
	_toast_click = on_click  # (D1183: a click on it does this; a pointing hand over it)
	_toast_pill.mouse_filter = Control.MOUSE_FILTER_STOP if on_click.is_valid() else Control.MOUSE_FILTER_IGNORE
	_toast_pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on_click.is_valid() else Control.CURSOR_ARROW
	_toast.text = text
	_toast_pill.visible = true
	_toast_t = clampf(1.6 + text.length() * 0.06, 2.6, 7.0)  # (long words of welcome stay longer)
	_toast_icon.visible = not icon.is_empty()
	if not icon.is_empty():
		_toast_icon.texture = Icons.best(icon)
	_toast_x.visible = hold and highlight.a > 0.0  # (D1225)
	if highlight.a <= 0.0:
		_toast_pill.add_theme_stylebox_override(&"panel", _toast_plain)
		_toast.add_theme_color_override(&"font_color", UiPanel.TEXT)
		return
	var box := (_toast_plain as StyleBoxFlat).duplicate() as StyleBoxFlat if _toast_plain is StyleBoxFlat else StyleBoxFlat.new()
	box.border_color = highlight
	box.set_border_width_all(2)
	box.shadow_color = Color(highlight, 0.55)
	box.shadow_size = 12
	box.bg_color = Color(0.16, 0.06, 0.06, 0.94)
	_toast_pill.add_theme_stylebox_override(&"panel", box)
	_toast.add_theme_color_override(&"font_color", Color(1.0, 0.92, 0.86))
	_toast_t += 2.0
	if hold:  # (D1172: held until release_toast(): the thief's notice stays while it is about)
		_toast_t = 1.0e9
	_toast_pill.pivot_offset = _toast_pill.size * 0.5
	_toast_pill.scale = Vector2.ONE * 1.12
	_toast_pill.create_tween().tween_property(_toast_pill, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)


## D1172: a held highlighted notice lets go (it fades out in a moment).
func release_toast() -> void:
	if _toast_high and _toast_t > 1.0:
		_toast_t = 0.6


## A lasting hint (build mode's keys); empty hides it.
func hint(text: String) -> void:
	_hint.text = text


## The chapter's goals (GamePlay): each {icon, text, have, target, done, claim}; the card's title is the chapter's.
func show_goals(entries: Array, title: String = "") -> void:
	_goal_entries = entries
	if _goals_title != null:
		_goals_title.text = title
	_fill_goals()


## D671: only the card's title (the time left on the orders of the day), its rows as they are.
func set_goals_title(title: String) -> void:
	if _goals_title != null:
		_goals_title.text = title


func _fill_goals() -> void:
	if _goals == null:
		return
	for box: VBoxContainer in [_goals, _goals_top]:
		for c: Node in box.get_children():  # (removed at once: never two lists for a frame)
			box.remove_child(c)
			c.queue_free()
	_goals.visible = not _goals_folded
	for e: Dictionary in _goal_entries:
		var row: HBoxContainer = _goal_row(e)
		if bool(e.get("pack", false)):  # (D696: the day's pack on top, a faint line under it)
			if e.has("claim"):  # (D1188, the owner: "the reward pack should be highlighted when ready": a warm band)
				var band := PanelContainer.new()
				var box := StyleBoxFlat.new()
				box.bg_color = Color(1.0, 0.78, 0.35, 0.16)
				box.border_color = Color(1.0, 0.82, 0.45, 0.85)
				box.set_border_width_all(2)
				box.set_corner_radius_all(10)
				box.shadow_color = Color(1.0, 0.75, 0.3, 0.35)
				box.shadow_size = 8
				box.content_margin_left = 6
				box.content_margin_right = 6
				box.content_margin_top = 2
				box.content_margin_bottom = 2
				band.add_theme_stylebox_override(&"panel", box)
				band.add_child(row)
				_goals_top.add_child(band)
				var glow := band.create_tween().set_loops()
				glow.tween_property(box, ^"bg_color:a", 0.3, 0.7).set_trans(Tween.TRANS_SINE)
				glow.tween_property(box, ^"bg_color:a", 0.1, 0.7).set_trans(Tween.TRANS_SINE)
				var sep0 := HSeparator.new()
				sep0.add_theme_constant_override(&"separation", 4)
				sep0.modulate = Color(1, 1, 1, 0.35)
				_goals_top.add_child(sep0)
				continue
			_goals_top.add_child(row)
			var sep := HSeparator.new()
			sep.add_theme_constant_override(&"separation", 4)
			sep.modulate = Color(1, 1, 1, 0.35)
			_goals_top.add_child(sep)
		else:
			_goals.add_child(row)
	_goals_top.visible = _goals_top.get_child_count() > 0
	_goals_scroll.custom_minimum_size = Vector2.ZERO
	_fit_goals.call_deferred()


func _goal_row(e: Dictionary) -> HBoxContainer:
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
	pic.custom_minimum_size = Vector2(36, 36) if bool(e.get("pack", false)) else Vector2(32, 32)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pic)
	if int(e.get("marker", 0)) != 0:  # (polish-05 §13, D1301: the challenge's status)
		StatusMarker.put(pic, int(e.marker), String(e.get("marker_text", "")))
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	var text: Label = UiStyle.label(String(e.text), 9, UiStyle.GOOD if e.done else UiStyle.TEXT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(160, 0)
	col.add_child(text)
	if bool(e.get("note", false)):  # (D593: a line of words only: the story's end)
		text.add_theme_color_override(&"font_color", UiStyle.TEXT)
		if e.has("action"):  # (D890: and a button of its own: a new list of challenges)
			var act: Callable = e.action
			var ab: Button = UiStyle.button(String(e.get("action_text", "")), 10)
			UiStyle.kind(ab, &"primary")
			ab.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			ab.pressed.connect(func() -> void: act.call())
			col.add_child(ab)
			return row
		_pass_clicks(row)
		return row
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
	if int(e.get("xp", 0)) > 0:  # (D1352: the experience it gives when claimed)
		var xp_tag: Label = UiStyle.label(tr("+%d XP") % int(e.xp), 8, Color("ffd27a") if not bool(e.get("claimed", false)) else UiStyle.MUTED)
		xp_tag.tooltip_text = tr("Experience when its reward is claimed")
		xp_tag.mouse_filter = Control.MOUSE_FILTER_PASS
		line.add_child(xp_tag)
	if e.has("reward_icon"):  # (D696: what it gives, a clear picture at the right: lit and clicked to claim when done)
		row.add_child(_reward_button(e))
	elif e.done and e.has("claim"):  # (a chapter's goal: its coins)
		var claim: Callable = e.claim
		var b: Button = Icons.round_button("coin", tr("Claim"), 38.0, &"primary")
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS  # (D1238)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func() -> void: claim.call())
		row.add_child(b)
	_pass_clicks(row)
	return row


## D696 (the owner: "each task's reward a clear icon, at the right, clicked to claim like the coins in the chapters"):
## its picture with "+n" on it; done: lit, and a click claims it; not yet: dim (its tooltip says what it is); claimed: a
## tick.
func _reward_button(e: Dictionary) -> Button:
	var claimed: bool = bool(e.get("claimed", false))
	var ready: bool = e.has("claim") and not claimed
	var tip: String = String(e.get("reward_tip", ""))
	var pic_id: String = String(e.reward_icon) if Icons.best(String(e.reward_icon)) != null else "bundle"  # (never a words pill)
	var b: Button = Icons.round_button("check" if claimed else pic_id,
		(tr("Claim") + ": " + tip) if ready else (tr("Claimed") if claimed else tip), 40.0, &"primary" if ready else &"default")
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ready:
		var claim: Callable = e.claim
		# (D1238, the owner: "the pack's button: sometimes it takes several clicks"): it hops (scale) while ready; a
		# release after the hop moved it away was lost: it fires on the press now
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		b.pressed.connect(func() -> void: claim.call())
		var pulse := b.create_tween().set_loops()
		pulse.tween_property(b, ^"modulate", Color(1.4, 1.25, 0.85), 0.5)
		pulse.tween_property(b, ^"modulate", Color.WHITE, 0.5)
		# (D1188: ready: a gold ring glowing behind it and a little bounce, plainly to be clicked)
		var ring := Panel.new()
		var rb := StyleBoxFlat.new()
		rb.bg_color = Color(1.0, 0.8, 0.35, 0.22)
		rb.border_color = Color(1.0, 0.85, 0.45)
		rb.set_border_width_all(2)
		rb.set_corner_radius_all(30)
		rb.shadow_color = Color(1.0, 0.78, 0.3, 0.6)
		rb.shadow_size = 10
		ring.add_theme_stylebox_override(&"panel", rb)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.show_behind_parent = true
		ring.set_anchors_preset(Control.PRESET_FULL_RECT)
		ring.offset_left = -4
		ring.offset_top = -4
		ring.offset_right = 4
		ring.offset_bottom = 4
		b.add_child(ring)
		b.pivot_offset = Vector2(20, 20)
		var hop := b.create_tween().set_loops()
		hop.tween_property(b, ^"scale", Vector2.ONE * 1.12, 0.35).set_trans(Tween.TRANS_SINE)
		hop.tween_property(b, ^"scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_SINE)
		hop.tween_interval(0.6)
	elif e.has("info"):  # (the pack before it is earned: a click shows what it holds)
		var info: Callable = e.info
		b.pressed.connect(func() -> void: info.call())
	else:
		b.modulate = Color(1, 1, 1, 0.75) if not claimed else Color.WHITE
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
		b.disabled = claimed  # (D707, the owner: "the ✓ shouldn't look clickable once done": no glow, no hover)
	var n: int = int(e.get("reward_n", 0))
	if n > 1 and not claimed:
		var tag: Label = UiStyle.label("+%d" % n, 8, Color("ffd27a"))
		tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tag.add_theme_constant_override(&"outline_size", 5)
		tag.add_theme_color_override(&"font_outline_color", UiStyle.OUTLINE)
		tag.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		tag.offset_left = -26
		tag.offset_top = -16
		tag.offset_right = 2
		tag.offset_bottom = 2
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tag)
	return b


## (a click anywhere on the row opens its guide; its buttons keep their own)
static func _pass_clicks(row: Control) -> void:
	for n: Node in row.find_children("*", "Control", true, false):
		if not n is Button and not (n.get_parent() is Button):
			(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS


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
		if bubble != null and bubble.get_parent() == self:  # (D588, the owner's picture: coins flew over an open bubble)
			move_child(pic, bubble.get_index())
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
var _build_here: bool = true


func set_place(place: StringName) -> void:
	for icon: String in ONLY_IN:
		if _dock.has(icon):
			(_dock[icon] as Control).visible = ONLY_IN[icon] == place
	# polish-04 #15 (the owner: "build mode only exists in the farm and the market"): no Build button elsewhere
	if _dock.has("build"):
		_build_here = place in [&"farm", &"market", &"island"]  # (D1319: the island too, once its keeper's house is repaired)
		var cell: Control = (_dock["build"] as Control).get_parent().get_parent() as Control
		if cell != null:
			cell.visible = _build_here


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
		_show_again = Icons.round_button("eye_off", Controls.with_key(tr("Show the interface"), &"hibi_hide_ui"), 34.0, &"default", "", "", false, true)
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
	if b != null and _kit != null and _dock_card != null and _dock_card.is_ancestor_of(b) and not kit_open:
		return _kit  # (D506: closed in the toolkit: the tutorial points, and rewards fly, to the toolkit)
	return b


## D493: how many things wait on the farm, on the bottom bar's Map (0 hides it).
func set_map_badge(n: int) -> void:
	if _map_badge == null:
		return
	_map_badge.visible = n > 0 and not hidden_ui
	_update_kit_dot()
	_map_badge.text = str(n) if n < 100 else "99+"


## Polish-02 #19: how many customers are in town now.
func set_customers(n: int) -> void:
	if _customers != null:
		(_customers.get_child(_customers.get_child_count() - 1) as Label).text = str(n)


## D506: opens or closes the toolkit (its button, or Tab).
func toggle_kit() -> void:
	kit_open = not kit_open
	if _kit_panel != null:
		_kit_panel.visible = kit_open
	for c: Control in _kit_cells:
		if c == null:
			continue
		var is_build: bool = _dock.has("build") and c.is_ancestor_of(_dock["build"] as Control)
		c.visible = not is_build or _build_here
	_update_kit_dot()


## D802 (the owner: "achievements to collect, town news, a collection book to claim: a notice dot on the Menu button"):
## {button id: how many} — a dot on each such button in the Menu, and one on Menu itself while any waits.
var _menu_dots: Dictionary = {}
var _menu_dot: Control


## D902 (the owner: "when there are goods on priority, a green dot"): the Priority button's green dot, how many
## priorities there are (goods on sale, the helpers' first goods, the workshops' priority jobs); none: no dot.
var _priority_dot: Control


func set_priority_dot(n: int) -> void:
	var b: Button = _dock.get("coin") as Button
	if b == null:
		return
	if _priority_dot == null:
		_priority_dot = _dot("0")
		_priority_dot.name = "PriorityDot"
		var box := (_priority_dot.get_theme_stylebox(&"panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
		box.bg_color = UiStyle.GOOD.darkened(0.15)
		_priority_dot.add_theme_stylebox_override(&"panel", box)
		b.add_child(_priority_dot)
	_priority_dot.visible = n > 0
	(_priority_dot.get_child(0) as Label).text = str(n)


func set_menu_waiting(waiting: Dictionary) -> void:
	if _burger == null:
		return
	if _menu_dot == null:
		_menu_dot = _dot("!")
		_menu_dot.name = "MenuDot"
		_burger.add_child(_menu_dot)
	var any: bool = false
	for id: Variant in waiting:
		var n: int = int(waiting[id])
		any = any or n > 0
		var b := _dock.get(String(id)) as Control
		if b == null:
			continue
		if not _menu_dots.has(id):
			var d: Control = _dot("0")
			d.name = "MenuItemDot"
			b.add_child(d)
			_menu_dots[id] = d
		var dot: Control = _menu_dots[id]
		dot.visible = n > 0
		(dot.get_child(0) as Label).text = str(n) if n < 100 else "99+"
	_menu_dot.visible = any and not hidden_ui
	_menu_dot.tooltip_text = tr("Something waits in the Menu")


## D506: the closed toolkit shows a dot when one of its buttons has a badge lit.
func _update_kit_dot() -> void:
	if _kit_dot == null:
		return
	var lit: bool = (_orders_badge != null and _orders_badge.visible) or (_map_badge != null and _map_badge.visible)
	_kit_dot.visible = lit and not kit_open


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
	if Controls.pressed(event, &"hibi_hide_ui") and not k.ctrl_pressed and not k.meta_pressed:  # (D615: the player's key)
		set_hidden_ui(not hidden_ui)
		get_viewport().set_input_as_handled()
	elif Controls.pressed(event, &"hibi_toolkit") and _dock_row != null and _dock_row.visible:
		toggle_kit()  # (D506)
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

