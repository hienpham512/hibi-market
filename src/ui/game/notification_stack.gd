class_name NotificationStack
extends VBoxContainer
## D251: the notifications' view, top right under the bell: at most three small cards (a line icon and short words),
## newest on top, each fading after a few seconds; a click jumps to what it is about. The cards are pooled (made once,
## reused): nothing is allocated per frame. Stays visible while the interface is hidden (Hide UI).

const SHOWN: int = 3
const STAYS: float = 5.0
const WIDTH: float = 250.0

var notes: Notifications
var _cards: Array[UiPanel] = []
var _icons: Array[TextureRect] = []
var _texts: Array[Label] = []
var _held: Array = []  # the note each card shows ({} for none)
var _left: Array[float] = []


func _ready() -> void:
	add_to_group(&"keep_when_hidden")
	anchor_left = 1.0
	anchor_right = 1.0
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -14
	offset_top = 62
	offset_left = -14 - WIDTH
	add_theme_constant_override(&"separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in SHOWN:
		var card: UiPanel = UiPanel.make(&"tag", Vector4(10, 6, 12, 6))
		card.custom_minimum_size = Vector2(WIDTH, 0)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.visible = false
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)
		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(28, 28)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.material = Icons.glow_material(&"active")
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		var words: Label = UiStyle.label("", 10, UiPanel.TEXT)
		words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size = Vector2(WIDTH - 64, 0)
		words.size_flags_horizontal = Control.SIZE_FILL
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(words)
		var at: int = i
		card.gui_input.connect(func(e: InputEvent) -> void:
			var mb := e as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_tapped(at))
		add_child(card)
		_cards.append(card)
		_icons.append(pic)
		_texts.append(words)
		_held.append({})
		_left.append(0.0)


func bind(to: Notifications) -> void:
	notes = to
	notes.posted.connect(show_note)


## A note on top (or, if it is already shown — merged — refreshed in place). D471: only the kinds that pop up
## (Notifications.POP_UP: finds); the rest wait in the bell's list.
func show_note(note: Dictionary) -> void:
	if not Notifications.POP_UP.has(String(note.get("type", ""))):
		return
	for i: int in SHOWN:
		if not (_held[i] as Dictionary).is_empty() and int(_held[i].id) == int(note.id):
			_fill(i, note)
			return
	# shift down: the oldest drops
	for i: int in range(SHOWN - 1, 0, -1):
		_held[i] = _held[i - 1]
		_left[i] = _left[i - 1]
		if not (_held[i] as Dictionary).is_empty():
			_fill(i, _held[i], _left[i])
		else:
			_cards[i].visible = false
	_fill(0, note)


func _fill(i: int, note: Dictionary, left: float = STAYS) -> void:
	_held[i] = note
	_left[i] = left
	var pic: TextureRect = GamePlay.note_picture(String(note.icon), String(note.type)) as TextureRect  # (polish-02 #22)
	_icons[i].texture = pic.texture
	_icons[i].material = null  # (a filled picture or a face: no line-icon glow)
	pic.free()
	_texts[i].text = String(note.text)
	_cards[i].visible = true
	_cards[i].modulate.a = 1.0


func _tapped(i: int) -> void:
	var note: Dictionary = _held[i]
	if note.is_empty():
		return
	_cards[i].visible = false
	_held[i] = {}
	if notes != null:
		notes.open(note)


func _process(delta: float) -> void:
	var hud := get_parent() as GameHud
	visible = hud == null or not hud.build_mode  # (polish-03 #4: only the build bar while building)
	for i: int in SHOWN:
		if not _cards[i].visible:
			continue
		_left[i] -= delta
		_cards[i].modulate.a = clampf(_left[i] * 2.0, 0.0, 1.0)
		if _left[i] <= 0.0:
			_cards[i].visible = false
			_held[i] = {}
