class_name FishCatchCard
extends CanvasLayer
## D665 (the owner: "for the player, fishing like Hibi Town, with an animation celebrating a rare catch or better").
## D693 (the owner: "the rare-catch celebration needs to be our own art, in a Japanese style: redraw it"): the catch on a
## sheet of washi (deckled edges, its fibres), an ink-brushed border (a gold band inside it from rare up), the catch on an
## ink-wash ensō, its name brushed in ink, a red hanko seal with its rarity's kanji (並 良 稀 極 伝) and the rarity's word,
## a green 新 seal beside its name the first time (D988), its price. From rare up the sheet pops in bigger, sakura petals drift down,
## and from epic up gold leaf flecks fall with them. Closes on a click or its ✕ (never by itself); one at a time.

signal closed

const RARITY_COLOURS: Dictionary = {&"common": Color(0.86, 0.86, 0.82), &"uncommon": Color(0.52, 0.86, 0.50),
	&"rare": Color(0.44, 0.70, 1.0), &"epic": Color(0.80, 0.52, 1.0), &"legendary": Color(1.0, 0.80, 0.30)}
const RARITY_NAMES: Dictionary = {&"common": "Common", &"uncommon": "Uncommon", &"rare": "Rare", &"epic": "Epic",
	&"legendary": "Legendary"}
const RARITY_KANJI: Array[String] = ["並", "良", "稀", "極", "伝"]
const KIND_NAMES: Dictionary = {&"fish": "Fish", &"creature": "Creature", &"junk": "Junk"}
const _WORDS: Array = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Fish", "Creature", "Junk", "New!",  # i18n
	"Caught!", "A rare catch!", "An epic catch!", "A legendary catch!"]  # i18n
const PAPER := Color(0.95, 0.91, 0.82)
const INK := Color(0.13, 0.1, 0.09)
const SHU := Color(0.78, 0.18, 0.13)
const GOLD := Color(0.86, 0.68, 0.3)
const MIDORI := Color(0.18, 0.52, 0.32)  # (D988: tokiwa green, the "new" seal's)

var item: ItemData
var count: int = 1
var first: bool = false
var picture: Texture2D

var _sheet: Control
var _t: float = 0.0


func _ready() -> void:
	ModalGate.join(self)
	layer = 45
	var rank: int = CatchRoll.rank(item)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.04, 0.55 if rank >= 2 else 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(_on_outside)  # (D1043: a click outside the card closes it)
	add_child(shade)
	if rank >= 2:  # (sakura petals drifting down the whole screen; gold leaf with them from epic up)
		_fall(_petal_texture(), Color(1.0, 0.82, 0.86), 30 + rank * 8, 3.0)
		if rank >= 3:
			_fall(_fleck_texture(), GOLD.lightened(0.2), 18 + rank * 6, 2.0)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var sheet := _Washi.new()
	sheet.rank = rank
	sheet.custom_minimum_size = Vector2(360, 460)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.gui_input.connect(_on_click)
	centre.add_child(sheet)
	_sheet = sheet
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 34
	col.offset_right = -34
	col.offset_top = 26
	col.offset_bottom = -26
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(col)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head: Label = _ink(tr(["Caught!", "Caught!", "A rare catch!", "An epic catch!", "A legendary catch!"][rank]), 15, SHU if rank >= 2 else INK)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	var x := Button.new()
	x.text = "✕"
	x.flat = true
	x.focus_mode = Control.FOCUS_NONE
	x.add_theme_color_override(&"font_color", INK)
	x.add_theme_color_override(&"font_hover_color", SHU)
	x.pressed.connect(close)
	top.add_child(x)
	col.add_child(top)
	# (D698, the owner: "the catch in the middle of the circle; the heading never over it": the ensō is drawn round the
	# picture itself, under the heading)
	var enso := _Enso.new()
	enso.custom_minimum_size = Vector2(196, 196)
	enso.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	enso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(enso)
	var pic := TextureRect.new()
	pic.texture = picture
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 30
	pic.offset_top = 30
	pic.offset_right = -30
	pic.offset_bottom = -30
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enso.add_child(pic)
	var name_l: Label = _ink(tr(item.display_name) + ("  ×%d" % count if count > 1 else ""), 18, INK)
	# D988 (the owner: "a catch never caught before: a Japanese-style 'new' mark in green next to it"): a green seal
	# with 新 beside its name, set a little crooked like a hand-pressed stamp (it was a red "New!" under the price)
	if first:
		var name_row := HBoxContainer.new()
		name_row.alignment = BoxContainer.ALIGNMENT_CENTER
		name_row.add_theme_constant_override(&"separation", 10)
		name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fs: int = name_l.get_theme_font_size(&"font_size")
		var wide: float = name_l.get_theme_font(&"font").get_string_size(name_l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if wide > 230.0:  # (a long name, in some languages: it wraps beside the seal, inside the sheet)
			name_l.custom_minimum_size = Vector2(230, 0)
		else:
			name_l.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_row.add_child(name_l)
		var fresh := _Hanko.new()
		fresh.text = "新"
		fresh.colour = MIDORI
		fresh.tooltip_text = tr("New!")
		fresh.custom_minimum_size = Vector2(32, 32)
		fresh.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fresh.pivot_offset = Vector2(16, 16)
		fresh.rotation = 0.14
		fresh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_row.add_child(fresh)
		col.add_child(name_row)
	else:
		col.add_child(name_l)
	var seal_row := HBoxContainer.new()
	seal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	seal_row.add_theme_constant_override(&"separation", 10)
	seal_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seal := _Hanko.new()  # (the rarity's seal)
	seal.text = RARITY_KANJI[rank]
	seal.custom_minimum_size = Vector2(38, 38)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal_row.add_child(seal)
	var rarity_l: Label = _ink(tr(String(RARITY_NAMES.get(item.rarity, "Common"))) + "  ·  " + tr(String(KIND_NAMES.get(item.catch_kind, "Fish"))),
		12, INK)
	rarity_l.autowrap_mode = TextServer.AUTOWRAP_OFF  # (one line beside its seal)
	seal_row.add_child(rarity_l)
	col.add_child(seal_row)
	var worth: HBoxContainer = Icons.amount("coin", Money.t("%d銭") % item.price, 22.0, Color(0.36, 0.26, 0.12))
	worth.alignment = BoxContainer.ALIGNMENT_CENTER
	worth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(worth)
	sheet.pivot_offset = Vector2(180, 230)
	sheet.scale = Vector2.ONE * (0.35 if rank >= 2 else 0.75)
	sheet.rotation = -0.05
	var t := sheet.create_tween()
	t.tween_property(sheet, "scale", Vector2.ONE * (1.1 if rank >= 3 else 1.04), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(sheet, "rotation", 0.0, 0.3)
	t.tween_property(sheet, "scale", Vector2.ONE, 0.18)


func _ink(text: String, size: int, colour: Color) -> Label:
	var l: Label = UiStyle.title(text, size)
	l.add_theme_color_override(&"font_color", colour)
	l.add_theme_constant_override(&"outline_size", 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _process(delta: float) -> void:
	_t += delta


func _on_click(e: InputEvent) -> void:
	# (D1011, the owner: "a pop-up closes only with its close button or Esc, not a click": a click does nothing)
	pass


## D1043 (the owner: "this pop-up can close by a click outside"): the catch card (only it, not the other pop-ups,
## D1011) closes on a click on the shade around it, after a moment (no closing by the click that reeled the fish in).
func _on_outside(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _t > 0.4:
		get_viewport().set_input_as_handled()
		close()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_E] and _t > 0.4:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()


## Things drifting down the screen, turning as they fall (petals, gold leaf).
func _fall(tex: Texture2D, colour: Color, n: int, life: float) -> void:
	var p := CPUParticles2D.new()
	p.texture = tex
	p.amount = n
	p.lifetime = life * 1.6
	p.preprocess = life
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	var view: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1600, 900)
	p.emission_rect_extents = Vector2(view.x * 0.5, 10)
	p.position = Vector2(view.x * 0.5, -20)
	p.direction = Vector2(0.3, 1)
	p.spread = 25.0
	p.gravity = Vector2(10, 60)
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 70.0
	p.angular_velocity_min = -120.0
	p.angular_velocity_max = 120.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.1
	p.color = colour
	add_child(p)


static var _petal_tex: ImageTexture
static var _fleck_tex: ImageTexture


static func _petal_texture() -> ImageTexture:
	if _petal_tex != null:
		return _petal_tex
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	for y: int in 24:
		for x: int in 24:
			var u := Vector2((x - 11.5) / 11.5, (y - 11.5) / 11.5)
			var inside: bool = (u.x * u.x) / 0.45 + (u.y * u.y) / 1.0 < 1.0 and not (u.y < -0.6 and absf(u.x) < 0.18)  # (its notch)
			img.set_pixel(x, y, Color(1, 1, 1, 0.95 if inside else 0.0))
	_petal_tex = ImageTexture.create_from_image(img)
	return _petal_tex


static func _fleck_texture() -> ImageTexture:
	if _fleck_tex != null:
		return _fleck_tex
	var img := Image.create(10, 10, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for y: int in 10:
		for x: int in 10:
			var inside: bool = absf(x - 4.5) + absf(y - 4.5) * 0.8 < 4.0 + rng.randf() * 0.8
			img.set_pixel(x, y, Color(1, 1, 1, 1.0 if inside else 0.0))
	_fleck_tex = ImageTexture.create_from_image(img)
	return _fleck_tex


## The sheet of washi: deckled edges, fibres, a brushed ink border (a gold band inside from rare up), an ink-wash ensō.
class _Washi extends Control:
	var rank: int = 0

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var pts := PackedVector2Array()
		var n: int = 64
		for i: int in n:  # (deckled: the edge never straight)
			var t: float = float(i) / n
			var p: Vector2
			if t < 0.25:
				p = Vector2(r.size.x * t * 4.0, 0)
			elif t < 0.5:
				p = Vector2(r.size.x, r.size.y * (t - 0.25) * 4.0)
			elif t < 0.75:
				p = Vector2(r.size.x * (1.0 - (t - 0.5) * 4.0), r.size.y)
			else:
				p = Vector2(0, r.size.y * (1.0 - (t - 0.75) * 4.0))
			var inward: Vector2 = (r.get_center() - p).normalized()
			pts.append(p + inward * rng.randf_range(0.0, 5.0))
		draw_colored_polygon(PackedVector2Array(Array(pts).map(func(q: Vector2) -> Vector2: return q + Vector2(5, 7))), Color(0, 0, 0, 0.35))
		draw_colored_polygon(pts, FishCatchCard.PAPER)
		for i: int in 160:  # (its fibres)
			var a := Vector2(rng.randf_range(8, r.size.x - 8), rng.randf_range(8, r.size.y - 8))
			draw_line(a, a + Vector2(rng.randf_range(-9, 9), rng.randf_range(-3, 3)), Color(0.72, 0.64, 0.5, 0.25), 1.0)
		var inner: Rect2 = r.grow(-14.0)
		for k: int in 3:  # (the ink border, brushed: a few passes, uneven)
			draw_rect(inner.grow(rng.randf_range(-1.0, 1.0)), Color(FishCatchCard.INK, 0.55 - k * 0.12), false, 3.0 - k)
		if rank >= 2:
			draw_rect(inner.grow(-7.0), FishCatchCard.GOLD, false, 2.0)



## The ensō round the catch: one brush stroke, open at the top right, centred on the picture.
class _Enso extends Control:
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.45
		for k: int in 3:
			draw_arc(c, r + k * 1.6, -1.2, TAU - 1.6, 64, Color(FishCatchCard.INK, 0.16 - k * 0.04), 9.0 - k * 3.0, true)


## A red hanko seal: a square of vermilion, a pale rim, the kanji in the middle.
class _Hanko extends Control:
	var text: String = ""
	var colour: Color = FishCatchCard.SHU

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, colour, true)
		draw_rect(r.grow(-3.0), Color(1, 0.92, 0.86, 0.85), false, 1.5)
		var font: Font = UiStyle.TITLE_FONT
		var fs: int = int(size.y * 0.62)
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2((size.x - tw) * 0.5, size.y * 0.5 + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.94, 0.9))
