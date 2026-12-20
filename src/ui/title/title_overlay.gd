class_name TitleOverlay
extends CanvasLayer
## The title screen over the market (a view only): the game's name, Continue (with a save), New game, Settings
## (language, volumes, reduced motion) and Quit. The market turns slowly behind it. It asks; the main scene acts.

signal continue_pressed
signal new_game_pressed
## D557: the developer's test account (debug builds only); `fresh`: built again from scratch.
signal dev_account_pressed(fresh: bool)
signal to_title_pressed
signal achievements_pressed
## A developer tool asked for (Settings, Developer: dev builds only): the game saves, then opens it.
signal dev_scene_pressed(path: String)

## The developer tools in Settings (dev builds only; never in a release): [button, scene].
const DEV_TOOLS: Array[Array] = [
	["Animal Studio", "res://src/features/lookdev/animal_studio.tscn"],
	["Character Studio", "res://src/features/lookdev/studio/character_studio.tscn"],
	["Characters (viewer)", "res://src/features/lookdev/cast_viewer.tscn"],
]

var has_save: bool = false
## The game menu (Esc in play) instead of the title: Resume, Settings, Save and back to the title, Quit.
var in_game: bool = false
var _main: VBoxContainer
var _settings: VBoxContainer
var _settings_scroll: ScrollContainer
var _panel: UiPanel
var _shade: ColorRect
var _back: Button
## D692 (the owner: "a better settings window, with sections"): the section shown, and where its rows go.
var _sec: VBoxContainer
var _into: VBoxContainer
var _tab_buttons: Array[Button] = []
const SECTIONS: Array = [["home", "General"], ["bell", "Sound"], ["eye", "Graphics"], ["star", "Gameplay"], ["settings", "Controls"]]
const _WORDS_SECTIONS: Array = ["General", "Sound", "Graphics", "Gameplay", "Controls"]  # i18n
## D556: the room the panel leaves for the settings list (its title, padding and margins round the screen).
const SETTINGS_SPARE: float = 250.0


func _ready() -> void:
	layer = 60
	if in_game:  # (D718: the in-game menu is one pop-up too: what was open steps aside and comes back after)
		set_meta(&"fits_itself", true)  # (D1212: a full screen sized by itself: ModalFit leaves it be)
		ModalGate.join(self)
	var shade := ColorRect.new()
	_shade = shade
	shade.color = Color(0.1, 0.08, 0.12, 0.08)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var panel: UiPanel = UiPanel.make(&"sheet", Vector4(30, 24, 30, 26))
	_panel = panel
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -170
	panel.offset_right = 170
	panel.offset_top = -170
	panel.offset_bottom = 170  # (D556: centred: it grows from the middle both ways)
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	panel.add_child(col)
	var title: Label = UiStyle.title("HIBI Market", 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(title)
	var jp: Label = UiStyle.label("ひびの市", 14, UiStyle.MUTED)
	jp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	jp.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	jp.visible = GameLanguage.current() == "ja"  # (the Japanese name only in Japanese)
	col.add_child(jp)
	_main = VBoxContainer.new()
	_main.add_theme_constant_override(&"separation", 6)
	col.add_child(_main)
	_settings = VBoxContainer.new()
	_settings.add_theme_constant_override(&"separation", 6)
	_settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings.visible = false
	# (D556, the owner's screenshot: the settings ran off the screen: they scroll inside the screen's height)
	_settings_scroll = ScrollContainer.new()
	_settings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_settings_scroll.add_child(_settings)
	col.add_child(_settings_scroll)
	_build_main()
	_build_settings()


func _build_main() -> void:
	if in_game:
		_main.add_child(_big(tr("Resume"), func() -> void: queue_free()))
		_main.add_child(_big(tr("Settings"), func() -> void: _show_settings(true)))
		_main.add_child(_big(tr("Achievements"), func() -> void: achievements_pressed.emit()))
		_main.add_child(_big(tr("Save and back to the title"), func() -> void: to_title_pressed.emit()))
		_main.add_child(_big(tr("Quit"), func() -> void:
			get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
			get_tree().quit()))
		return
	if OS.is_debug_build():  # (D557: the owner's test account: never in a release build; not translated)
		var dev := HBoxContainer.new()
		dev.add_theme_constant_override(&"separation", 6)
		for spec: Array in [["Dev account", false], ["Fresh", true]]:
			var fresh: bool = spec[1]
			var b: Button = _big(String(spec[0]), func() -> void: dev_account_pressed.emit(fresh))
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if not fresh else Control.SIZE_SHRINK_END
			if fresh:
				b.custom_minimum_size.x = 84.0
				b.tooltip_text = "Build the dev account again from scratch"
			else:
				b.custom_minimum_size.x = 150.0
			if b.get_parent() != null:
				b.get_parent().remove_child(b)
			dev.add_child(b)
		_main.add_child(dev)
	if has_save:
		_main.add_child(_big(tr("Continue"), func() -> void: continue_pressed.emit()))
	_main.add_child(_big(tr("New game"), func() -> void: new_game_pressed.emit()))
	_main.add_child(_big(tr("Settings"), func() -> void: _show_settings(true)))
	_main.add_child(_big(tr("Quit"), func() -> void: get_tree().quit()))


## D692: the settings in sections: a column of section tabs at the left, the chosen section at the right, Back below.
func _show_settings(on: bool) -> void:
	_main.visible = not on
	_settings.visible = on
	if _panel != null:  # (wider while the settings show: room for the two columns)
		_panel.offset_left = -380 if on else -170
		_panel.offset_right = 380 if on else 170
		# (D710, the owner: "why so much space at the bottom? smaller, never off the screen": as tall as what it holds,
		# centred, growing both ways)
		_panel.offset_top = -10 if on else -170
		_panel.offset_bottom = 10 if on else 170
	_settings_scroll.custom_minimum_size = Vector2.ZERO
	if _panel != null:
		_panel.reset_size()
		_panel.offset_left = -380 if on else -170  # (reset_size moved the right and bottom edges: centred again)
		_panel.offset_right = 380 if on else 170
		_panel.offset_top = -10 if on else -170
		_panel.offset_bottom = 10 if on else 170
	if _back != null:
		_back.visible = on
	if _shade != null:  # (the game behind quieter: nothing reads through the settings)
		_shade.color = Color(0.03, 0.03, 0.06, 0.72 if on else 0.08)


func _build_settings() -> void:
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings.add_child(body)
	var tabs := VBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 6)
	tabs.custom_minimum_size = Vector2(170, 0)
	body.add_child(tabs)
	var sections: Array = SECTIONS.duplicate()
	if OS.is_debug_build():
		sections.append(["build", "Developer"])
	for i: int in sections.size():
		var idx: int = i
		var b: Button = UiStyle.night_button(tr(String(sections[i][1])) if String(sections[i][1]) != "Developer" else "Developer", 11)
		b.icon = Icons.line_texture(String(sections[i][0]))
		b.add_theme_constant_override(&"icon_max_width", 18)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: _section(idx, sections))
		tabs.add_child(b)
		_tab_buttons.append(b)
	var right := ScrollContainer.new()
	right.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.custom_minimum_size = Vector2(460, 0)
	right.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	body.add_child(right)
	_sec = VBoxContainer.new()
	_sec.add_theme_constant_override(&"separation", 8)
	_sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(_sec)
	_back = _big(tr("Back"), func() -> void: _show_settings(false))  # (D692: below the sections, never scrolled away)
	_back.visible = false
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_settings_scroll.get_parent().add_child(_back)
	_section(0, sections)


func _section(i: int, sections: Array) -> void:
	for k: int in _tab_buttons.size():
		_tab_buttons[k].set_pressed_no_signal(k == i)
	for c: Node in _sec.get_children():  # (D843: the old section out at once, never shown under the new one)
		_sec.remove_child(c)
		c.queue_free()
	if _sec.get_parent() is ScrollContainer:
		(_sec.get_parent() as ScrollContainer).scroll_vertical = 0
	_key_buttons.clear()
	_into = _sec
	var head: Label = UiStyle.title(tr(String(sections[i][1])) if String(sections[i][1]) != "Developer" else "Developer", 15)
	_into.add_child(head)
	match String(sections[i][1]):
		"General":
			_into.add_child(UiStyle.label(tr("Language"), 10, UiStyle.MUTED))
			var lang_items: Array = []  # (D559: the game's own picker, not a system dropdown)
			for code: String in GameLanguage.SUPPORTED:
				lang_items.append([String(GameLanguage.NAMES.get(code, code)), ""])
			_into.add_child(CardPicker.button(lang_items, GameLanguage.SUPPORTED.find(GameLanguage.current()),
				func(k: int) -> void: GameLanguage.set_language(GameLanguage.SUPPORTED[k]), tr("Language")))
		"Sound":
			for pair: Array in [[tr("Master volume"), Audio.MASTER], [tr("Music"), Audio.MUSIC], [tr("Sounds"), Audio.SFX]]:
				var row := HBoxContainer.new()
				row.add_theme_constant_override(&"separation", 10)
				var name_l: Label = UiStyle.label(pair[0], 10, UiStyle.TEXT)
				name_l.custom_minimum_size = Vector2(130, 0)
				row.add_child(name_l)
				var sl := HSlider.new()
				sl.min_value = 0.0
				sl.max_value = 1.0
				sl.step = 0.05
				sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var bus: StringName = pair[1]
				sl.value = Audio.get_volume(bus)  # (D692: where the player left it, not the default)
				var pct: Label = UiStyle.label("%d%%" % int(round(sl.value * 100)), 10, UiStyle.MUTED)
				pct.custom_minimum_size = Vector2(44, 0)
				pct.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
				sl.value_changed.connect(func(v: float) -> void:
					Audio.set_volume(bus, v)
					pct.text = "%d%%" % int(round(v * 100)))
				row.add_child(sl)
				row.add_child(pct)
				_into.add_child(row)
		"Graphics":
			_into.add_child(UiStyle.label(tr("Graphics"), 10, UiStyle.MUTED))
			_into.add_child(CardPicker.button([[tr("Low"), ""], [tr("Medium"), ""], [tr("High"), ""]], GraphicsQuality.current(),
				func(k: int) -> void: GraphicsQuality.set_level(k as GraphicsQuality.Level, get_viewport()), tr("Graphics")))
			_check(tr("Reduce motion"), UiMotion.is_reduced(), func(on: bool) -> void: UiMotion.set_reduced(on))
			_check(tr("Festival decorations at the market (kites, flags, lanterns, birds, fireworks)"), MarketTouches.shown(),
				func(on: bool) -> void: MarketTouches.set_shown(on))  # (D1332)
		"Gameplay":
			_check(tr("Relaxed orders (twice the time)"), OrderRules.relaxed(), func(on: bool) -> void: OrderRules.set_relaxed(on))
			_check(tr("Show these tips when the weather changes"), WeatherRules.tips_on(), func(on: bool) -> void: WeatherRules.set_tips_on(on))
			_check(tr("Close the day's record by itself"), DayRecordScroll.auto_close(), func(on: bool) -> void: DayRecordScroll.set_auto_close(on))
		"Controls":
			_build_controls()
		"Developer":
			var tools := HFlowContainer.new()
			_into.add_child(tools)
			for t: Array in DEV_TOOLS:
				var path: String = t[1]
				var b: Button = UiStyle.button(String(t[0]), 9)
				b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
				b.focus_mode = Control.FOCUS_NONE
				b.pressed.connect(func() -> void: open_dev_tool(path))
				tools.add_child(b)
			if in_game:  # (D1143: first, the giants to release)
				_dev_giants()
			_dev_weather_time()


func _check(text: String, on: bool, set_it: Callable) -> void:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = on
	c.toggled.connect(func(v: bool) -> void: set_it.call(v))
	_into.add_child(c)


## D537 (the owner: "a dev-only setting where I can set the weather and the time to test in the game"): in the
## Developer section (debug builds only, not translated, never saved): the weather, the hour and how fast time runs.
const DEV_WEATHER: Array = [["Real", -1, false], ["Clear", 0, false], ["Cloudy", 1, false], ["Rain", 2, false],
	["Heavy rain", 2, true], ["Snow", 3, false], ["Heavy snow", 3, true], ["Petals", 4, false], ["Leaves", 5, false]]
const DEV_HOURS: Array = [0.0, 3.0, 5.0, 6.0, 9.0, 12.0, 15.0, 17.0, 18.0, 19.0, 21.0]
const DEV_SPEEDS: Array = [1.0, 10.0, 60.0, 300.0]


func _dev_weather_time() -> void:
	var state: Label = UiStyle.label("", 9, UiStyle.MUTED)
	state.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var show_state := func() -> void:
		var w: String = "real" if Weather.dev_kind < 0 else "%s%s" % ["heavy " if Weather.dev_heavy else "", String(Weather.NAMES[Weather.dev_kind]).to_lower()]
		state.text = "Now %02d:%02d · weather %s · time ×%s" % [int(GameClock.hour()), int(GameClock.minute_of_day()) % 60, w,
			String.num(GameClock.speed)]
	var rows: Array = [["Weather", DEV_WEATHER.map(func(e: Array) -> Array:
			return [String(e[0]), func() -> void: Weather.set_dev(get_tree(), int(e[1]), bool(e[2]))])],
		["Hour", DEV_HOURS.map(func(h: float) -> Array:
			return ["%02d:00" % int(h), func() -> void: GameClock.set_dev_hour(h)]) + [["Real", func() -> void: GameClock.clear_dev_time()]]],
		["Time speed", DEV_SPEEDS.map(func(k: float) -> Array:
			return ["×%s" % String.num(k), func() -> void: GameClock.set_dev_speed(k)])]]
	for row: Array in rows:
		var head: Label = UiStyle.label(String(row[0]), 9, UiStyle.MUTED)
		head.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_into.add_child(head)
		var flow := HFlowContainer.new()
		_into.add_child(flow)
		for e: Array in row[1]:
			var b: Button = UiStyle.button(String(e[0]), 9)
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.focus_mode = Control.FOCUS_NONE
			var act: Callable = e[1]
			b.pressed.connect(func() -> void:
				act.call()
				show_state.call())
			flow.add_child(b)
	_into.add_child(state)
	show_state.call()
	_sec.visibility_changed.connect(func() -> void: show_state.call())


## D1143 (the owner: "an option in dev mode to release the giant to test"): in the game, the Developer section can
## release any giant now at the market (at a strength), give its liked goods and end its time; the menu closes so the
## giant is seen. Uses the game's EventTest (debug builds).
func _dev_giants() -> void:
	var tester: Node = get_tree().root.find_child("EventTest", true, false)
	if tester == null:
		return
	var said: Label = UiStyle.label("", 9, UiStyle.MUTED)
	said.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var head: Label = UiStyle.label("Giant spirits: release one now at the market", 9, UiStyle.MUTED)
	head.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_into.add_child(head)
	var strength := OptionButton.new()
	for word: String in ["Tonight's strength", "Calm", "Normal", "Strong"]:
		strength.add_item(word)
	strength.focus_mode = Control.FOCUS_NONE
	_into.add_child(strength)
	var flow := HFlowContainer.new()
	_into.add_child(flow)
	var ids: Array = GiantRules.giants().keys()
	ids.sort()
	var specs: Array = [["Tonight's giant", ""]]
	for id: Variant in ids:
		specs.append([GiantRules.giant_of(String(id)).display_name, String(id)])
	for spec: Array in specs:
		var gid: String = String(spec[1])
		var b: Button = UiStyle.button(String(spec[0]), 9)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void:
			said.text = String(await tester.call(&"release_giant", gid, strength.selected - 1))
			queue_free())  # (the menu closes, as Resume does: the giant is seen coming)
		flow.add_child(b)
	var more := HFlowContainer.new()
	_into.add_child(more)
	for spec2: Array in [["+ its liked goods", &"giant_goods"], ["Its time is up now", &"giant_time_up"]]:
		var method: StringName = spec2[1]
		var b2: Button = UiStyle.button(String(spec2[0]), 9)
		b2.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b2.focus_mode = Control.FOCUS_NONE
		b2.pressed.connect(func() -> void: said.text = String(await tester.call(method)))
		more.add_child(b2)
	_into.add_child(said)


## Opens a developer tool; its Back button returns to the game (the main scene).
func open_dev_tool(path: String) -> void:
	get_tree().set_meta(&"dev_return", String(ProjectSettings.get_setting("application/run/main_scene")))
	if in_game and dev_scene_pressed.get_connections().size() > 0:
		dev_scene_pressed.emit(path)
	else:
		get_tree().change_scene_to_file(path)


func _big(text: String, action: Callable) -> Button:
	var b: Button = UiStyle.night_button(text, 13)
	b.custom_minimum_size = Vector2(240, 42)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(action)
	return b


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if in_game and key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _settings.visible:
			_show_settings(false)
			_main.visible = true
		else:
			queue_free()


## D615 (the owner: "control options in Settings so the player can set the shortcuts themselves"): every shortcut by
## its group, its key on a button: click it, press the new key (Esc keeps the old one); Reset brings the default keys.
var _key_buttons: Dictionary = {}  # action -> its button
var _listening: StringName = &""


func _build_controls() -> void:
	var group: String = ""
	var grid: GridContainer = null
	for a: Array in Controls.ACTIONS:
		if String(a[2]) != group:
			group = String(a[2])
			var g: Label = UiStyle.label(tr(group), 9, Color("ffd27a"))
			_into.add_child(g)
			grid = GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override(&"h_separation", 12)
			grid.add_theme_constant_override(&"v_separation", 4)
			_into.add_child(grid)
		var words: Label = UiStyle.label(tr(String(a[1])), 10, UiStyle.TEXT)
		words.custom_minimum_size = Vector2(250, 0)  # (D692: the key right beside its action)
		grid.add_child(words)
		var action: StringName = a[0]
		var b: Button = UiStyle.button(Controls.key_text(action), 10)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.custom_minimum_size = Vector2(110, 28)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: _listen(action))
		grid.add_child(b)
		_key_buttons[action] = b
	var reset: Button = UiStyle.button(tr("Reset to the default keys"), 10)
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(func() -> void:
		Controls.reset()
		_listening = &""
		_show_keys())
	_into.add_child(reset)


func _listen(action: StringName) -> void:
	_listening = action
	_show_keys()


func _show_keys() -> void:
	for action: Variant in _key_buttons:
		var b: Button = _key_buttons[action]
		if is_instance_valid(b):
			b.text = tr("Press a key…") if action == _listening else Controls.key_text(action)


func _input(event: InputEvent) -> void:
	if _listening == &"":
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	get_viewport().set_input_as_handled()  # (the key is the new shortcut, not a command)
	if key.keycode != KEY_ESCAPE:
		Controls.set_key(_listening, key.keycode if key.keycode != KEY_NONE else key.physical_keycode)
	_listening = &""
	_show_keys()


## D556: the settings list as tall as its rows, never taller than the screen allows (it scrolls past that).
func _process(_delta: float) -> void:
	if _settings_scroll == null:
		return
	var want: float = 0.0
	if _settings.visible:
		want = minf(_settings.get_combined_minimum_size().y, get_viewport().get_visible_rect().size.y - SETTINGS_SPARE)
	# (D718, the owner: "after Back in Settings the menu is cut off": the fit is for the settings only; the menu keeps its
	# own size, restored by _show_settings)
	var loose: bool = _settings.visible and _panel != null and _panel.size.y > _panel.get_combined_minimum_size().y + 1.0
	if not is_equal_approx(_settings_scroll.custom_minimum_size.y, want) or loose:
		_settings_scroll.custom_minimum_size.y = want
		if _panel != null and _settings.visible:
			_panel.reset_size()  # (D710: it shrinks back to what it holds too)
			_panel.offset_top = -_panel.size.y * 0.5
			_panel.offset_bottom = _panel.size.y * 0.5
			_panel.offset_left = -_panel.size.x * 0.5
			_panel.offset_right = _panel.size.x * 0.5
