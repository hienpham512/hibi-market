class_name GameHud
extends CanvasLayer
## The game's HUD (a view only): the wallet (coins 銭, kitsunebi 狐火), the market level with its progress, the
## market's atmosphere (雰囲気: decorations draw more and rarer visitors), the storehouse, the shop and build mode
## buttons, and short messages. The panel (ActionPanel) opens at the bottom.

signal storehouse_pressed
signal shop_pressed
signal build_pressed
signal orders_pressed
signal book_pressed

var game: GameState
var panel: ActionPanel
var atmosphere: int = 0
var _wallet: Label
var _level: Label
var _xp: ProgressBar
var _atmos: Label
var _toast: Label
var _hint: Label
var _toast_t: float = 0.0
var _goals: PanelContainer


func _ready() -> void:
	layer = 15
	var top := PanelContainer.new()
	top.add_theme_stylebox_override(&"panel", UiStyle.world_pill())
	top.position = Vector2(12, 40)
	add_child(top)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 2)
	top.add_child(col)
	_wallet = UiStyle.label("", 13, UiStyle.WORLD_TEXT)
	_wallet.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(_wallet)
	var lv := HBoxContainer.new()
	col.add_child(lv)
	_level = UiStyle.label("", 10, UiStyle.WORLD_TEXT)
	_level.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lv.add_child(_level)
	_xp = ProgressBar.new()
	_xp.custom_minimum_size = Vector2(110, 10)
	_xp.show_percentage = false
	_xp.max_value = 1.0
	lv.add_child(_xp)
	_atmos = UiStyle.label("", 10, UiStyle.WORLD_TEXT)
	_atmos.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(_atmos)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override(&"separation", 6)
	tools.anchor_top = 1.0
	tools.anchor_bottom = 1.0
	tools.offset_left = 12
	tools.offset_top = -46
	add_child(tools)
	for pair: Array in [[tr("Storehouse"), storehouse_pressed], [tr("Orders"), orders_pressed], [tr("Book"), book_pressed], [tr("Shop"), shop_pressed],
			[tr("Build (G)"), build_pressed]]:
		var b: Button = UiStyle.button(pair[0], 11)
		b.focus_mode = Control.FOCUS_NONE
		var sig: Signal = pair[1]
		b.pressed.connect(func() -> void: sig.emit())
		tools.add_child(b)
	_toast = UiStyle.label("", 12, UiStyle.WORLD_TEXT)
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.offset_left = -260
	_toast.offset_right = 260
	_toast.offset_top = 52
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_constant_override(&"outline_size", 6)
	_toast.add_theme_color_override(&"font_outline_color", UiStyle.OUTLINE)
	add_child(_toast)
	_hint = UiStyle.label("", 11, UiStyle.WORLD_TEXT)
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.offset_left = -300
	_hint.offset_right = 300
	_hint.offset_top = 76
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_constant_override(&"outline_size", 6)
	_hint.add_theme_color_override(&"font_outline_color", UiStyle.OUTLINE)
	add_child(_hint)
	_goals = PanelContainer.new()
	_goals.add_theme_stylebox_override(&"panel", UiStyle.window_frame())
	_goals.position = Vector2(12, 132)
	_goals.custom_minimum_size = Vector2(250, 0)
	add_child(_goals)
	panel = ActionPanel.new()
	add_child(panel)


func _process(delta: float) -> void:
	if game != null:
		_wallet.text = "%d 銭    %d 狐火" % [game.coins, game.fox]
		_level.text = tr("Market level %d") % game.level + "  "
		_xp.value = float(game.xp) / float(GameState.xp_for(game.level))
		_atmos.text = tr("Atmosphere %d") % atmosphere
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast.modulate.a = clampf(_toast_t, 0.0, 1.0)


## A short message at the top (a refusal's reason, a level up).
func toast(text: String) -> void:
	_toast.text = text
	_toast_t = clampf(1.6 + text.length() * 0.06, 2.6, 7.0)  # (long words of welcome stay longer)


## A lasting hint (build mode's keys); empty hides it.
func hint(text: String) -> void:
	_hint.text = text


## The goals list (GamePlay): each {text, have, target, done, claim}.
func show_goals(entries: Array) -> void:
	if _goals == null:
		return
	for c: Node in _goals.get_children():
		c.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 3)
	_goals.add_child(box)
	box.add_child(UiStyle.title(tr("Goals"), 11))
	if entries.is_empty():
		box.add_child(UiStyle.label(tr("All done for now!"), 9, UiStyle.MUTED))
	for e: Dictionary in entries:
		var row := HBoxContainer.new()
		var text: Label = UiStyle.label("%s  %d/%d" % [e.text, e.have, e.target], 9, UiStyle.GOOD if e.done else UiStyle.TEXT)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size = Vector2(170, 0)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		if e.done:
			var b: Button = UiStyle.button(tr("Claim"), 9)
			b.focus_mode = Control.FOCUS_NONE
			var claim: Callable = e.claim
			b.pressed.connect(func() -> void: claim.call())
			row.add_child(b)
		box.add_child(row)
