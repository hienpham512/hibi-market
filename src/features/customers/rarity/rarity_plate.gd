class_name RarityPlate
extends Node3D
## A customer's name plate over its head (docs/rarity.md section 1): a small rounded plate in its tier's colour with
## the tier's badge kanji and the customer's name, always facing the camera, drawn over the world (like the cast test's
## name tags, at the same height and size). Mythic's plate has a gold edge; Legendary's glows softly. Common's is cream.
## It follows its character's float and bob, and hides with it.

const FONT_SIZE: int = 28
## Metres per text pixel (the cast test's name tags: 0.0032).
const PIXEL_SIZE: float = 0.0032
const PAD_X: int = 18
const PAD_Y: int = 8
const RADIUS: int = 16
## D247 (the owner: "the plate must fit the text; long names in every language must fit"): the widest the text may be;
## a longer name shrinks a step at a time to MIN_FONT_SIZE, then is cut with an ellipsis.
const MAX_TEXT_PX: float = 420.0
const MIN_FONT_SIZE: int = 20
## Above the head (the name tags' place: height x 1.08 + 0.12).
const HEIGHT_FACTOR: float = 1.08
const HEIGHT_OFFSET: float = 0.12
const GLOW_PERIOD: float = 2.6
## The whole plate's draw priority (over the world; plates among themselves sort by distance).
const PRIORITY: int = 3
## Text on light plates (Common, Legendary) and on dark ones.
const DARK_TEXT: Color = Color(0.35, 0.22, 0.12)
const LIGHT_TEXT: Color = Color(1.0, 0.97, 0.9)

var tier: RarityTier
var display_name: String = ""
var height_m: float = 1.35
var label: Label3D
var back: MeshInstance3D
## Legendary only.
var glow: MeshInstance3D
var character: MarketCharacter
var _time: float = 0.0
var _rest_y: float = 0.0
var _words: String = ""  # (the full text, as first translated)

static var _plates: Dictionary[String, ImageTexture] = {}


## A plate for a tier and name; null without a tier.
static func make(for_tier: RarityTier, guest_name: String, height: float) -> RarityPlate:
	if for_tier == null:
		return null
	var plate := RarityPlate.new()
	plate.tier = for_tier
	plate.display_name = guest_name
	plate.height_m = height
	return plate


## The plate's text: badge and translated name.
func plate_text() -> String:
	return "%s  %s" % [tier.shown_badge(), tr(display_name)] if not tier.shown_badge().is_empty() else tr(display_name)


## The plate's text fitted (D247; polish-04 #4, the owner: "the card must fit any text in all 10 languages: autowrap
## with a max width, the card resized from the real text size"): [text, font size, its size in px]. The words wrap at
## MAX_TEXT_PX into at most MAX_LINES lines, measured with the same shaping, wrapping and fallback fonts a Label3D
## uses; still too long, the size shrinks a step at a time to MIN_FONT_SIZE, then the text is cut with an ellipsis.
const MAX_LINES: int = 2


static func fit_text(text: String, font: Font) -> Array:
	var size: int = FONT_SIZE
	while true:
		var para: Array = _wrapped(text, font, size)
		if int(para[1]) <= MAX_LINES:
			return [text, size, para[0]]
		if size <= MIN_FONT_SIZE:
			break
		size -= 4
	var cut: String = text
	while cut.length() > 1 and int(_wrapped(cut + "…", font, size)[1]) > MAX_LINES:
		cut = cut.left(cut.length() - 1)
	cut = cut.strip_edges() + "…"
	return [cut, size, _wrapped(cut, font, size)[0]]


## [size in px, lines] of `text` wrapped at MAX_TEXT_PX (word-smart, as the Label3D draws it).
static func _wrapped(text: String, font: Font, size: int) -> Array:
	var para := TextParagraph.new()
	para.add_string(text, font, size)
	para.width = MAX_TEXT_PX
	para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var lines: int = para.get_line_count()
	var w: float = 0.0
	for i: int in lines:
		w = maxf(w, para.get_line_width(i))
	var h: float = float(lines) * font.get_height(size)
	return [Vector2(minf(w, MAX_TEXT_PX), h), lines]


static func _shaped(text: String, font: Font, size: int) -> Vector2:
	var line := TextLine.new()
	line.add_string(text, font, size)
	return line.get_size()


## The text colour that reads on the plate's colour.
static func text_colour(plate_colour: Color) -> Color:
	return DARK_TEXT if plate_colour.get_luminance() > 0.55 else LIGHT_TEXT


func _ready() -> void:
	name = "RarityPlate"
	character = get_parent() as MarketCharacter
	_rest_y = height_m * HEIGHT_FACTOR + HEIGHT_OFFSET
	position = Vector3(0, _rest_y, 0)
	label = Label3D.new()
	label.name = "Label"
	_words = plate_text()
	var fit: Array = fit_text(_words, UiStyle.BODY_FONT)
	label.text = String(fit[0])
	label.font = UiStyle.BODY_FONT  # (has the CJK fallbacks for the badge)
	label.font_size = int(fit[1])
	label.pixel_size = PIXEL_SIZE
	label.outline_size = 0
	label.modulate = text_colour(tier.colour)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	# polish-01 item 42 (the owner: "the text over NPCs spills outside its background"): the text drew at a higher
	# priority than every plate's background, so where two plates overlapped the farther plate's words showed through
	# the nearer one. One priority for the whole plate; it sorts by distance as one piece, its words just in front of
	# its own background (sorting_offset), so a nearer plate covers a farther one, words and all.
	label.render_priority = PRIORITY
	label.sorting_offset = 0.03
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # (translated in plate_text)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # (polish-04 #4: long names wrap inside the plate)
	label.width = MAX_TEXT_PX
	_size_plate(fit[2])
	add_child(label)
	_refit.call_deferred()  # (once the fonts and fallbacks are loaded: the plate from the real text size)


## The plate behind the words: its size from the text's real size in px (+ padding).
func plate_size_px(text_px: Vector2) -> Vector2i:
	return Vector2i(int(ceil(text_px.x)) + PAD_X * 2, int(ceil(maxf(text_px.y, label.font_size * 1.2))) + PAD_Y * 2)


func _size_plate(text_px: Vector2) -> void:
	var size_px: Vector2i = plate_size_px(text_px)
	var edge: Color = tier.edge if tier.edge.a > 0.0 else tier.colour.darkened(0.22)
	var edge_px: int = 4 if tier.edge.a > 0.0 else 2
	if back == null:
		back = _quad("Back", Vector2(size_px) * PIXEL_SIZE, plate_texture(size_px, tier.colour, edge, edge_px), Color.WHITE, PRIORITY)
		back.sorting_offset = 0.0
	else:
		(back.mesh as QuadMesh).size = Vector2(size_px) * PIXEL_SIZE
		((back.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture = plate_texture(size_px, tier.colour, edge, edge_px)
	if tier.glow:
		var gs := Vector2(size_px.x + 70, size_px.y + 60) * PIXEL_SIZE
		if glow == null:
			glow = _quad("Glow", gs, SpiritEffects.soft_disc(), Color(tier.colour.lightened(0.15), 0.55), PRIORITY)
			glow.sorting_offset = -0.03
		else:
			(glow.mesh as QuadMesh).size = gs


## The words measured again once the fonts are in (the first measure can run before a fallback font has loaded).
func _refit() -> void:
	if label == null or not is_instance_valid(label):
		return
	var font: Font = label.font if label.font != null else UiStyle.BODY_FONT
	var fit: Array = fit_text(_words, font)
	label.text = String(fit[0])
	label.font_size = int(fit[1])
	_size_plate(fit[2])


func _process(delta: float) -> void:
	_time += delta
	if character != null and character.model != null:
		position.y = _rest_y + character.model.position.y  # follows the float, the bob and the rise
	if glow != null:
		var mat := glow.mesh.surface_get_material(0) as StandardMaterial3D
		mat.albedo_color.a = 0.42 + 0.18 * sin(_time * TAU / GLOW_PERIOD)


func _quad(node_name: String, size: Vector2, texture: Texture2D, tint: Color, priority: int) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	shade.no_depth_test = true
	shade.render_priority = priority
	shade.albedo_texture = texture
	shade.albedo_color = tint
	shade.disable_receive_shadows = true
	quad.material = shade
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	mesh.mesh = quad
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	return mesh


## A rounded plate with an edge, painted at its size (made once per size and colours).
static func plate_texture(size_px: Vector2i, fill: Color, edge: Color, edge_px: int) -> ImageTexture:
	var key: String = "%s|%s|%s|%d" % [size_px, fill.to_html(), edge.to_html(), edge_px]
	if _plates.has(key):
		return _plates[key]
	var image := Image.create_empty(size_px.x, size_px.y, false, Image.FORMAT_RGBA8)
	var half := Vector2(size_px) / 2.0
	var radius: float = minf(RADIUS, half.y)
	for y: int in size_px.y:
		for x: int in size_px.x:
			var p: Vector2 = (Vector2(x + 0.5, y + 0.5) - half).abs() - (half - Vector2(radius, radius))
			var d: float = Vector2(maxf(p.x, 0.0), maxf(p.y, 0.0)).length() + minf(maxf(p.x, p.y), 0.0) - radius
			var alpha: float = clampf(0.5 - d, 0.0, 1.0)
			var on_edge: float = clampf(d + edge_px + 0.5, 0.0, 1.0)
			# a touch lighter at the top: painted, not flat
			var body: Color = fill.lightened(0.08 * (1.0 - float(y) / size_px.y))
			var colour: Color = body.lerp(edge, on_edge)
			colour.a = alpha * 0.96
			image.set_pixel(x, y, colour)
	var texture := ImageTexture.create_from_image(image)
	_plates[key] = texture
	return texture
