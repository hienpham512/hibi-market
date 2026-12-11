class_name StoryScene
extends CanvasLayer
## A story scene (a view only; game-flow.md section 1): the chapter's title on a ribbon, then its lines one at a time
## at the bottom of the screen, each with the speaker's portrait and name; a click, Space or Enter goes on; the
## world stays visible behind a soft shade. Emits finished at the end.

signal finished

const PORTRAITS: String = "res://assets/textures/portraits/"
var title: String = ""
var lines: PackedStringArray = PackedStringArray()
var _at: int = -1
var _portrait: TextureRect
var _name: Label
var _text: Label
var _title: Label
var _shown: float = 0.0


func _ready() -> void:
	layer = 45
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.06, 0.1, 0.18)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)  # (polish-01 item 1: it only catches clicks outside the box, which do nothing)
	var ribbon: UiPanel = UiPanel.make(&"title", Vector4(26, 8, 26, 14))
	ribbon.anchor_left = 0.5
	ribbon.anchor_right = 0.5
	ribbon.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ribbon.offset_top = 90
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ribbon)
	_title = UiStyle.title("", 18, UiPanel.ON_TITLE)
	ribbon.add_child(_title)
	var box: UiPanel = UiPanel.make(&"sheet", Vector4(28, 22, 28, 22))
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = -420
	box.offset_right = 420
	box.offset_top = -200
	box.offset_bottom = -24
	box.mouse_filter = Control.MOUSE_FILTER_STOP  # (polish-01 item 1: a click anywhere inside the box advances or skips)
	box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	box.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_next())
	add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	box.add_child(row)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(140, 140)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override(&"separation", 6)
	row.add_child(col)
	_name = UiStyle.title("", 15)
	col.add_child(_name)
	_text = UiStyle.label("", 13)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_text)
	var more: Label = UiStyle.label("▶", 12, UiStyle.MUTED)
	more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	more.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(more)
	_title.text = tr(title)
	ribbon.visible = not title.is_empty()
	_next()


func _process(delta: float) -> void:
	_shown += delta * 45.0  # (the words appear a few at a time)
	_text.visible_characters = int(_shown)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		_next()


func _next() -> void:
	if _text != null and _text.visible_characters >= 0 and _text.visible_characters < _text.text.length():
		_shown = 9999.0  # (a click first shows the whole line)
		return
	_at += 1
	if _at >= lines.size():
		finished.emit()
		queue_free()
		return
	var parts: PackedStringArray = lines[_at].split("|", true, 1)
	var speaker: String = parts[0] if parts.size() > 1 else ""
	var said: String = parts[parts.size() - 1]
	var data := load("res://data/characters/%s.tres" % speaker) as CastCharacterData if not speaker.is_empty() and ResourceLoader.exists("res://data/characters/%s.tres" % speaker) else null
	_name.text = tr(data.display_name) if data != null else ""
	var pic: String = PORTRAITS + speaker + ".png"
	_portrait.texture = load(pic) as Texture2D if ResourceLoader.exists(pic) else null
	_text.text = tr(said)
	_shown = 0.0
	_text.visible_characters = 0
	UiMotion.pop_in(_portrait)
