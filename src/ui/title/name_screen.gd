class_name NameScreen
extends CanvasLayer
## Starting a new game (game-flow.md v3 section 0): name the market and the farm (one name for both: it goes on the
## market's old gate, the farm's sign, the day record and the market tour), then choose whether to play the tutorial.
## Allowed: letters of every supported language (and spaces, apostrophes, dashes inside), 2 to 16 characters, a gentle
## word filter. A view only: it emits the choice; the main scene sets the game up.

signal chosen(town_name: String, tutorial: bool)

const MIN_LENGTH: int = 2
const MAX_LENGTH: int = 16
## A gentle filter: words a cozy game's sign shouldn't show (whole words or parts, any case).
const BLOCKED: Array[String] = ["fuck", "shit", "bitch", "cunt", "dick", "piss", "nazi", "rape", "whore", "slut", "kill"]

const _SIGNS: Array = ["%s Market", "%s Farm"]  # i18n
const _WORDS: Array = ["At least 2 letters", "At most 16 letters", "Letters only, please", "Please choose a kinder name"]  # i18n

var _edit: LineEdit
var _preview: Label
var _note: Label
var _ok: Button
var _step: Control
var _ask: Control


static func check(text: String) -> StringName:
	var t: String = text.strip_edges()
	if t.length() < MIN_LENGTH:
		return &"too_short"
	if t.length() > MAX_LENGTH:
		return &"too_long"
	for i: int in t.length():
		var ch: String = t[i]
		var code: int = ch.unicode_at(0)
		var letter: bool = ch.to_upper() != ch.to_lower() or code >= 0x3040  # (scripts with and without case: kana, kanji, hangul…)
		if not letter and not (ch in [" ", "'", "-", "·"] and i > 0 and i < t.length() - 1) and not ch.is_valid_int():
			return &"letters_only"
	var low: String = t.to_lower()
	for w: String in BLOCKED:
		if low.contains(w):
			return &"not_allowed"
	return &""


func _ready() -> void:
	layer = 61
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.05, 0.1, 0.25)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_step = _card()
	var col: VBoxContainer = _step.get_child(0) as VBoxContainer
	col.add_child(_centred(UiStyle.title(tr("Name your market and farm"), 18)))
	col.add_child(_centred(UiStyle.label(tr("One name for both: it goes on the market gate and the farm sign."), 10, UiStyle.MUTED)))
	_edit = LineEdit.new()
	_edit.max_length = MAX_LENGTH
	_edit.placeholder_text = tr("Hibi")
	_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit.custom_minimum_size = Vector2(300, 40)
	_edit.add_theme_font_size_override(&"font_size", UiStyle.text_size(16))
	_edit.text_changed.connect(func(_t: String) -> void: _refresh())
	_edit.text_submitted.connect(func(_t: String) -> void: _confirm())
	col.add_child(_edit)
	var signs := HBoxContainer.new()
	signs.alignment = BoxContainer.ALIGNMENT_CENTER
	signs.add_theme_constant_override(&"separation", 16)
	col.add_child(signs)
	signs.add_child(Icons.line("lantern", 28.0, &"active"))
	_preview = UiStyle.title("", 14)
	signs.add_child(_preview)
	signs.add_child(Icons.line("farm", 28.0, &"active"))
	_note = _centred(UiStyle.label("", 9, UiStyle.ERROR))
	col.add_child(_note)
	_ok = UiStyle.night_button(tr("This is our name"), 13)
	_ok.custom_minimum_size = Vector2(240, 42)
	_ok.pressed.connect(_confirm)
	col.add_child(_centred_control(_ok))
	_ask = _card()
	_ask.visible = false
	var col2: VBoxContainer = _ask.get_child(0) as VBoxContainer
	col2.add_child(_centred(UiStyle.title(tr("Play the tutorial?"), 18)))
	col2.add_child(_centred(UiStyle.label(tr("About ten minutes with Village head Kuroda. You can replay it from the menu."), 10, UiStyle.MUTED)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 14)
	col2.add_child(row)
	var yes: Button = UiStyle.night_button(tr("Yes, show me"), 13)
	yes.custom_minimum_size = Vector2(170, 42)
	yes.pressed.connect(func() -> void: _finish(true))
	row.add_child(yes)
	var skip: Button = UiStyle.night_button(tr("Skip"), 13)
	skip.custom_minimum_size = Vector2(120, 42)
	skip.pressed.connect(func() -> void: _finish(false))
	row.add_child(skip)
	_refresh()
	_edit.grab_focus.call_deferred()


func _card() -> Control:
	var panel: UiPanel = UiPanel.make(&"sheet", Vector4(34, 26, 34, 28))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	panel.add_child(col)
	return panel


static func _centred(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func _centred_control(c: Control) -> Control:
	var holder := CenterContainer.new()
	holder.add_child(c)
	return holder


## The two signs' words for a name (the market's and the farm's).
static func sign_texts(town_name: String) -> Array[String]:
	return [TranslationServer.translate("%s Market") % town_name, TranslationServer.translate("%s Farm") % town_name]


func _refresh() -> void:
	var t: String = _edit.text.strip_edges()
	var shown: String = t if not t.is_empty() else tr("Hibi")
	var s: Array[String] = sign_texts(shown)
	_preview.text = "%s  ·  %s" % [s[0], s[1]]
	var why: StringName = check(t)
	_note.text = "" if t.is_empty() or why == &"" else tr({&"too_short": "At least 2 letters", &"too_long": "At most 16 letters",
		&"letters_only": "Letters only, please", &"not_allowed": "Please choose a kinder name"}.get(why, ""))
	_ok.disabled = why != &""


func _confirm() -> void:
	if check(_edit.text) != &"":
		return
	_step.visible = false
	_ask.visible = true


func _finish(tutorial: bool) -> void:
	chosen.emit(_edit.text.strip_edges(), tutorial)
	queue_free()
