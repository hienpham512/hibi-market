class_name CustomerChat
extends CanvasLayer
## D1184 (the owner: "in the collection, a click shows the customer: they talk to the player, if they are not in the line
## to buy anything; they talk with their model, its animation, its face changing; the chat has a button to open the
## customer's profile: their requests, story…"): a card over the world: the customer's own model on a small lit stage
## (it waves, laughs, claps; its mouth moves while the words come, then the line's face), their name in their tier's
## colour, their words one line at a time (a click, Space or Enter: the next), Profile and Close.
## A view only: the lines come in; `on_profile` opens the profile; ✕ or Esc closes it.

signal closed

## [text, face (MarketCharacter.FaceExpression), action (StringName, &"" none)] per line.
var lines: Array = []
var data: CastCharacterData
var name_text: String = ""
var tier_text: String = ""
var tier_colour: Color = Color("ffd27a")
var hearts: int = 0
## D1220: in the customer collection (hearts filled once): a heart by their name.
var collected: bool = false
## The three steps to collect them: [talked, a request delivered, hearts filled] (Books.customer_steps).
var steps: Array = [false, false, false]
var on_profile: Callable
## D1194: called when the talk ends by its last line (their order or wish then opens); not on ✕ or Esc.
var on_done: Callable

const STAGE: Vector2i = Vector2i(300, 340)
const TYPE_SPEED: float = 42.0  # (letters a second)
const MOUTH_EVERY: float = 0.11

var _at: int = -1
var _text: Label
var _next: Button
var _actor: MarketCharacter
var _typing: float = 0.0
var _mouth_t: float = 0.0
var _mouth_open: bool = false
var _face_after: int = MarketCharacter.FaceExpression.HAPPY
var _cam: Camera3D
var _vp: SubViewport


func _ready() -> void:
	ModalGate.join(self)
	layer = 46
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)  # (D1011: only its ✕ or Esc closes it)
	var card: UiPanel = UiPanel.make(&"sheet", Vector4(16, 14, 18, 16))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(780, 0)
	add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 18)
	card.add_child(row)
	row.add_child(_stage())
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override(&"separation", 10)
	row.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 10)
	col.add_child(top)
	var who: Label = UiStyle.title(name_text, 18)
	who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	who.add_theme_color_override(&"font_color", tier_colour)
	top.add_child(who)
	if collected:
		top.add_child(collected_heart(20.0))
	var sub: Label = UiStyle.label(tier_text, 10, Color(UiPanel.TEXT, 0.65))
	sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sub)
	top.add_child(Icons.amount("heart", "%d" % hearts, 20.0, Color("ff9db0")))
	var x: Button = Icons.round_button("close", tr("Close (Esc)"), 28.0)
	x.pressed.connect(close)
	top.add_child(x)
	var bubble: UiPanel = UiPanel.make(&"tag", Vector4(18, 14, 18, 14))
	bubble.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bubble.custom_minimum_size = Vector2(0, 170)
	col.add_child(bubble)
	_text = UiStyle.label("", 14, UiPanel.TEXT)
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.custom_minimum_size = Vector2(400, 0)
	bubble.add_child(_text)
	# (the three steps to put them in the collection, ticked as they are done)
	var marks := HBoxContainer.new()
	marks.add_theme_constant_override(&"separation", 14)
	col.add_child(marks)
	var words: Array[String] = [tr("Talked"), tr("Request delivered"), tr("Hearts filled")]
	for i: int in 3:
		var done: bool = bool(steps[i]) if i < steps.size() else false
		var m: Label = UiStyle.label(("✓ " if done else "○ ") + words[i], 10, UiStyle.GOOD.lightened(0.35) if done else Color(UiPanel.TEXT, 0.55))
		m.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		marks.add_child(m)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override(&"separation", 10)
	col.add_child(buttons)
	var prof: Button = UiStyle.night_button(tr("Profile"), 12)
	prof.icon = Icons.line_texture("person")
	prof.add_theme_constant_override(&"icon_max_width", 18)
	prof.custom_minimum_size = Vector2(130, 38)
	prof.tooltip_text = tr("Their requests, their story, what they like")
	prof.pressed.connect(func() -> void:
		var go: Callable = on_profile
		close()
		if go.is_valid():
			go.call())
	buttons.add_child(prof)
	_next = UiStyle.button(tr("Next"), 12)
	_next.custom_minimum_size = Vector2(130, 38)
	_next.pressed.connect(_advance)
	buttons.add_child(_next)
	UiMotion.pop_in(card, 0.94)
	_advance.call_deferred()


## D1220 (the owner: "once in the collection, their name has a heart to show it"): that heart, wherever a name is.
static func collected_heart(px: float) -> TextureRect:
	var badge := TextureRect.new()
	badge.texture = Icons.best("heart")
	badge.custom_minimum_size = Vector2(px, px)
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.modulate = Color("ff8fa8")
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.tooltip_text = TranslationServer.translate("In your customer collection")
	return badge


## The customer on a small stage of their own: their model, lit as by day, the camera on them from the front.
func _stage() -> Control:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.custom_minimum_size = Vector2(STAGE)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.size = STAGE
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	_vp = vp
	# (D1186, the owner: "the map behind blinks when this opens": a DayLighting here set the game's global light values
	# (night glow, shadow fill) to its fixed day every frame, against the world's own: the stage has plain lights of its
	# own now, and touches nothing outside)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.84, 0.92)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world.environment = env
	vp.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = false
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.1
	sun.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
	vp.add_child(sun)
	var h: float = data.height_m if data != null else 1.3
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_cam.current = true
	vp.add_child(_cam)
	_frame(Vector3(0.0, h * 0.5, 0.0), h * 0.5)
	if data != null and data.model != null:
		_actor = MarketCharacter.new()
		_actor.model_scene = data.model
		_actor.colour_texture = data.colour_texture
		_actor.pause_seconds = 9999.0
		_actor.shadow_size = 0.0
		_actor.still_face = data.still_face
		if data.float_height_m > 0.0:
			_actor.float_height = data.float_height_m
		vp.add_child(_actor)
		_actor.face_point = Vector3(0.0, 0.0, 5.0)
		if not data.effects.is_empty():
			_actor.add_child(SpiritEffects.from_data(data))
		_fit_later.call_deferred()
	return box


## The camera on a ball of this radius round `centre`, from the front, a little above (set as a transform: it works
## before the stage is in the tree).
func _frame(centre: Vector3, radius: float) -> void:
	var dist: float = radius / tan(deg_to_rad(_cam.fov * 0.5)) * 1.12
	var at: Vector3 = centre + Vector3(0.0, radius * 0.18, dist)
	_cam.transform = Transform3D(Basis(), at).looking_at(centre, Vector3.UP)


## D1186 (the owner: "the customer is too big in the chat"): framed by how big the character is drawn: its listed
## height and float, times the scale the character gives itself (a spirit can be drawn far bigger than its listed
## height). An animated body's box doesn't follow its skeleton, so it can't be measured from the meshes.
func _fit_later() -> void:
	await get_tree().process_frame
	if _actor == null or not is_instance_valid(_actor) or data == null:
		return
	var k: float = _actor.scale.y * (_actor.model.scale.y if _actor.model != null else 1.0)
	var tall: float = data.height_m * k
	var lift: float = maxf(0.0, _actor.float_height) * _actor.scale.y
	_frame(Vector3(0.0, lift + tall * 0.5, 0.0), tall * 0.5 + lift * 0.15)


## The next line (or, the words still coming, all of them at once); after the last, Close.
func _advance() -> void:
	if _text == null:
		return
	if _typing > 0.0 and _text.visible_ratio < 1.0:
		_text.visible_ratio = 1.0
		_typing = 0.0
		_end_mouth()
		return
	_at += 1
	if _at >= lines.size():
		var done: Callable = on_done
		close()
		if done.is_valid():
			done.call()
		return
	var line: Array = lines[_at]
	_text.text = String(line[0])
	_text.visible_ratio = 0.0
	_typing = maxf(0.4, _text.text.length() / TYPE_SPEED)
	_face_after = int(line[1]) if line.size() > 1 else MarketCharacter.FaceExpression.HAPPY
	var act: StringName = StringName(line[2]) if line.size() > 2 else &""
	if _actor != null and is_instance_valid(_actor) and act != &"":
		_actor.play_action(act)
	_next.text = tr("Close") if _at == lines.size() - 1 else tr("Next")


func _process(delta: float) -> void:
	if _typing > 0.0 and _text != null:
		_text.visible_ratio = minf(1.0, _text.visible_ratio + delta / maxf(_typing, 0.01))
		_mouth_t -= delta
		if _mouth_t <= 0.0 and _actor != null and is_instance_valid(_actor):  # (the mouth while the words come)
			_mouth_t = MOUTH_EVERY
			_mouth_open = not _mouth_open
			_actor.set_expression(MarketCharacter.FaceExpression.TALKING_A if _mouth_open else MarketCharacter.FaceExpression.TALKING_B)
		if _text.visible_ratio >= 1.0:
			_typing = 0.0
			_end_mouth()


func _end_mouth() -> void:
	if _actor != null and is_instance_valid(_actor):
		_actor.set_expression(_face_after as MarketCharacter.FaceExpression)


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			close()
		elif key.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			_advance()
