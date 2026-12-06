extends Control
## First scene (Milestone 0): applies the saved language and the shared UI
## look, then shows a placeholder title card with the live game clock. It
## proves the autoloads, theme, fonts and translations work together; the
## real title screen (save slots) comes with the core loop (Milestone 2).

var _clock_label: Label
var _tagline: Label


func _ready() -> void:
	GameLanguage.apply_saved()
	UiStyle.install_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	_refresh_clock()
	GameClock.period_changed.connect(func(_period: StringName) -> void: _refresh_clock())
	EventBus.language_changed.connect(func(_code: String) -> void: _refresh_clock())
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_refresh_clock)
	add_child(timer)


func _build() -> void:
	var background := ColorRect.new()
	background.color = UiStyle.CREAM_DEEP
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.name = "TitleCard"
	card.add_theme_stylebox_override(&"panel", UiStyle.window_frame(16.0))
	center.add_child(card)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(column)

	var title := UiStyle.title("HIBI Market", 32)
	title.name = "Title"
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # (the game's name is never translated)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	_tagline = UiStyle.label("A cozy farm and spirit market", 12, UiStyle.MUTED)
	_tagline.name = "Tagline"
	_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_tagline)

	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override(&"panel", UiStyle.ribbon())
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(pill)
	_clock_label = UiStyle.label("", 11, UiStyle.WORLD_TEXT)
	_clock_label.name = "Clock"
	_clock_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # (built with tr() below)
	pill.add_child(_clock_label)


## "Day 3 · Golden hour · 4:12 PM" in the player's language.
func clock_text() -> String:
	var period_name: String = tr(GameClock.PERIOD_NAMES[GameClock.period()])
	var time: String = GameClock.clock_text(GameClock.minute_of_day(), GameLanguage.current())
	return "%s · %s · %s" % [tr("Day %d") % GameClock.day(), period_name, time]


func _refresh_clock() -> void:
	if _clock_label != null:
		_clock_label.text = clock_text()
