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
## D556: the room the panel leaves for the settings list (its title, padding and margins round the screen).
const SETTINGS_SPARE: float = 250.0


func _ready() -> void:
	layer = 60
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.08, 0.12, 0.08)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var panel: UiPanel = UiPanel.make(&"sheet", Vector4(30, 24, 30, 26))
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
		_main.add_child(_big(tr("Settings"), func() -> void:
			_main.visible = false
			_settings.visible = true))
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
	_main.add_child(_big(tr("Settings"), func() -> void:
		_main.visible = false
		_settings.visible = true))
	_main.add_child(_big(tr("Quit"), func() -> void: get_tree().quit()))


func _build_settings() -> void:
	_settings.add_child(UiStyle.label(tr("Language"), 10, UiStyle.MUTED))
	var lang_items: Array = []  # (D559: the game's own picker, not a system dropdown)
	for code: String in GameLanguage.SUPPORTED:
		lang_items.append([String(GameLanguage.NAMES.get(code, code)), ""])
	var langs: Button = CardPicker.button(lang_items, GameLanguage.SUPPORTED.find(GameLanguage.current()),
		func(i: int) -> void: GameLanguage.set_language(GameLanguage.SUPPORTED[i]), tr("Language"))
	_settings.add_child(langs)
	for pair: Array in [[tr("Music"), Audio.MUSIC], [tr("Sounds"), Audio.SFX], [tr("Master volume"), Audio.MASTER]]:
		_settings.add_child(UiStyle.label(pair[0], 10, UiStyle.MUTED))
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = Audio.DEFAULT_VOLUMES.get(pair[1], 0.7)
		var bus: StringName = pair[1]
		s.value_changed.connect(func(v: float) -> void: Audio.set_volume(bus, v))
		_settings.add_child(s)
	_settings.add_child(UiStyle.label(tr("Graphics"), 10, UiStyle.MUTED))
	var quality: Button = CardPicker.button([[tr("Low"), ""], [tr("Medium"), ""], [tr("High"), ""]], GraphicsQuality.current(),
		func(i: int) -> void: GraphicsQuality.set_level(i as GraphicsQuality.Level, get_viewport()), tr("Graphics"))
	_settings.add_child(quality)
	var motion := CheckBox.new()
	motion.text = tr("Reduce motion")
	motion.button_pressed = UiMotion.is_reduced()
	motion.toggled.connect(func(on: bool) -> void: UiMotion.set_reduced(on))
	_settings.add_child(motion)
	var relaxed := CheckBox.new()
	relaxed.text = tr("Relaxed orders (twice the time)")
	relaxed.button_pressed = OrderRules.relaxed()
	relaxed.toggled.connect(func(on: bool) -> void: OrderRules.set_relaxed(on))
	_settings.add_child(relaxed)
	var weather_tips := CheckBox.new()  # (polish-02 #39)
	weather_tips.text = tr("Show these tips when the weather changes")
	weather_tips.button_pressed = WeatherRules.tips_on()
	weather_tips.toggled.connect(func(on: bool) -> void: WeatherRules.set_tips_on(on))
	_settings.add_child(weather_tips)
	var scroll_auto := CheckBox.new()
	scroll_auto.text = tr("Close the day's record by itself")
	scroll_auto.button_pressed = DayRecordScroll.auto_close()
	scroll_auto.toggled.connect(func(on: bool) -> void: DayRecordScroll.set_auto_close(on))
	_settings.add_child(scroll_auto)
	_build_controls()
	if OS.is_debug_build():  # (the owner's tools: never in a release build; not translated)
		var dev_word: String = "Developer"  # (not a game text: kept out of the translations)
		var dev: Label = UiStyle.label(dev_word, 10, UiStyle.MUTED)
		dev.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_settings.add_child(dev)
		var tools := HFlowContainer.new()
		_settings.add_child(tools)
		for t: Array in DEV_TOOLS:
			var path: String = t[1]
			var b: Button = UiStyle.button(String(t[0]), 9)
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(func() -> void: open_dev_tool(path))
			tools.add_child(b)
		_dev_weather_time()
	_settings.add_child(_big(tr("Back"), func() -> void:
		_settings.visible = false
		_main.visible = true))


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
		_settings.add_child(head)
		var flow := HFlowContainer.new()
		_settings.add_child(flow)
		for e: Array in row[1]:
			var b: Button = UiStyle.button(String(e[0]), 9)
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.focus_mode = Control.FOCUS_NONE
			var act: Callable = e[1]
			b.pressed.connect(func() -> void:
				act.call()
				show_state.call())
			flow.add_child(b)
	_settings.add_child(state)
	show_state.call()
	_settings.visibility_changed.connect(func() -> void: show_state.call())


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
			_settings.visible = false
			_main.visible = true
		else:
			queue_free()


## D615 (the owner: "control options in Settings so the player can set the shortcuts themselves"): every shortcut by
## its group, its key on a button: click it, press the new key (Esc keeps the old one); Reset brings the default keys.
var _key_buttons: Dictionary = {}  # action -> its button
var _listening: StringName = &""


func _build_controls() -> void:
	_settings.add_child(UiStyle.label(tr("Controls"), 10, UiStyle.MUTED))
	var group: String = ""
	var grid: GridContainer = null
	for a: Array in Controls.ACTIONS:
		if String(a[2]) != group:
			group = String(a[2])
			var g: Label = UiStyle.label(tr(group), 9, Color("ffd27a"))
			_settings.add_child(g)
			grid = GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override(&"h_separation", 12)
			grid.add_theme_constant_override(&"v_separation", 4)
			_settings.add_child(grid)
		var words: Label = UiStyle.label(tr(String(a[1])), 10, UiStyle.TEXT)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	_settings.add_child(reset)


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
		Controls.set_key(_listening, key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	_listening = &""
	_show_keys()


## D556: the settings list as tall as its rows, never taller than the screen allows (it scrolls past that).
func _process(_delta: float) -> void:
	if _settings_scroll == null:
		return
	var want: float = 0.0
	if _settings.visible:
		want = minf(_settings.get_combined_minimum_size().y, get_viewport().get_visible_rect().size.y - SETTINGS_SPARE)
	if not is_equal_approx(_settings_scroll.custom_minimum_size.y, want):
		_settings_scroll.custom_minimum_size.y = want
