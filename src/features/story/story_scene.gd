class_name StoryScene
extends CanvasLayer
## A story scene (a view only; game-flow.md section 1): the chapter's title on a ribbon, then its lines one at a time
## at the bottom of the screen, each with the speaker's portrait and name; a click, Space or Enter goes on; the
## world stays visible behind a soft shade. Emits finished at the end.

signal finished

const PORTRAITS: String = "res://assets/textures/portraits/"
var title: String = ""
var lines: PackedStringArray = PackedStringArray()
## D642 (the owner: "I will record the chapters' voices in Japanese; they play while the text shows in the chosen
## language"): each line's recording, if there is one: VOICE_DIR + voice_prefix + "_NN" (.ogg, .wav or .mp3), NN its
## number from 1 (docs/story_voice_script.md lists them). "" for no voices.
var voice_prefix: String = ""
const VOICE_DIR: String = "res://assets/audio/voice/story/"
var _voice: AudioStreamPlayer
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
	# D478 (the owner, of the red ribbon: "this does not fit the game at all"): the chapter's name in the lantern-night
	# look, as on the loading screen: no box; cream words with a warm lantern glow on a faint night shade, a thin gold
	# line with a diamond above and below; it fades in
	var ribbon := PanelContainer.new()
	ribbon.anchor_left = 0.5
	ribbon.anchor_right = 0.5
	ribbon.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ribbon.offset_top = 64
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade_box := StyleBoxTexture.new()  # (the faint night shade behind the words: a soft round glow, dark)
	shade_box.texture = LoadingScreen.glow_texture()
	shade_box.modulate_color = Color(0.04, 0.05, 0.12, 0.6)
	shade_box.content_margin_left = 70
	shade_box.content_margin_right = 70
	shade_box.content_margin_top = 22
	shade_box.content_margin_bottom = 22
	ribbon.add_theme_stylebox_override(&"panel", shade_box)
	add_child(ribbon)
	var lines_col := VBoxContainer.new()
	lines_col.add_theme_constant_override(&"separation", 6)
	lines_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_child(lines_col)
	lines_col.add_child(_TitleRule.new())
	_title = UiStyle.title("", 22, UiPanel.ON_TITLE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override(&"font_shadow_color", Color(1.0, 0.66, 0.32, 0.5))
	_title.add_theme_constant_override(&"shadow_offset_x", 0)
	_title.add_theme_constant_override(&"shadow_offset_y", 0)
	_title.add_theme_constant_override(&"shadow_outline_size", 14)
	lines_col.add_child(_title)
	lines_col.add_child(_TitleRule.new())
	ribbon.modulate.a = 0.0
	create_tween().tween_property(ribbon, ^"modulate:a", 1.0, 0.6 if not UiMotion.is_reduced() else 0.15)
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
	_play_voice(_at + 1)


## D642: the line's own recording (the one before stops).
func _play_voice(n: int) -> void:
	if _voice != null:
		_voice.stop()
	if voice_prefix.is_empty():
		return
	for ext: String in ["ogg", "wav", "mp3"]:
		var path: String = VOICE_DIR + "%s_%02d.%s" % [voice_prefix, n, ext]
		if ResourceLoader.exists(path):
			if _voice == null:
				_voice = AudioStreamPlayer.new()
				_voice.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
				add_child(_voice)
			_voice.stream = load(path) as AudioStream
			_voice.play()
			return


## D478: a thin gold line fading out to both sides, with a small diamond in the middle (the noren's emblem).
class _TitleRule extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(320, 10)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.y * 0.5)
		var gold := Color(1.0, 0.82, 0.5)
		var half: float = size.x * 0.5 - 4.0
		for side: float in [-1.0, 1.0]:
			draw_polyline_colors(PackedVector2Array([c + Vector2(side * 9.0, 0), c + Vector2(side * half, 0)]),
				PackedColorArray([Color(gold, 0.85), Color(gold, 0.0)]), 1.2, true)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4.5), c + Vector2(4.5, 0), c + Vector2(0, 4.5), c + Vector2(-4.5, 0)]),
			Color(gold, 0.95))
