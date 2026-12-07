class_name CustomerBookCard
extends Button
## One customer's card in the Customer Book: its tier's colour and badge, its portrait in a cream round and its name
## on a plate; before it is met, the portrait as a dark silhouette, "???" and its book hint. Press: its detail page.

const SIZE: Vector2 = Vector2(104, 126)
const PORTRAIT_SIZE: float = 60.0
## A hint longer than this many characters gets the smaller size (three lines fit under the name).
const LONG_HINT: int = 42
const SILHOUETTE: Shader = preload("res://src/features/customers/book/portrait_silhouette.gdshader")

var profile: CustomerProfile
## CustomerBook.card_view of it.
var view: Dictionary = {}
var portrait: TextureRect
var name_label: Label
var hint_label: Label
var badge_label: Label


func setup(customer: CustomerProfile, card_view: Dictionary, picture: Texture2D) -> void:
	profile = customer
	view = card_view
	name = String(card_view[&"id"])
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var colour: Color = card_view[&"colour"]
	var style: StyleBoxFlat = CustomerBook.card_style(colour, card_view[&"edge"], card_view[&"glow"])
	add_theme_stylebox_override(&"normal", style)
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = colour.lightened(0.1)
	add_theme_stylebox_override(&"hover", hover)
	add_theme_stylebox_override(&"pressed", hover)
	add_theme_stylebox_override(&"hover_pressed", hover)
	add_theme_stylebox_override(&"focus", UiStyle.focus_ring())
	UiMotion.attach_button(self)
	var met: bool = card_view[&"discovered"]

	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 5
	column.offset_right = -5
	column.offset_top = 5
	column.offset_bottom = -5
	column.add_theme_constant_override(&"separation", 3)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	column.add_child(make_portrait(picture, met, PORTRAIT_SIZE, String(card_view[&"name"])))
	portrait = column.get_child(0).get_meta(&"picture") as TextureRect

	var name_plate := PanelContainer.new()
	name_plate.add_theme_stylebox_override(&"panel", CustomerBook.plate(UiStyle.CREAM, 7, 4.0))
	name_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(name_plate)
	name_label = UiStyle.label(card_view[&"name"], 9, UiStyle.TEXT if met else UiStyle.MUTED)
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # (already translated, or "???")
	name_label.add_theme_font_override(&"font", UiStyle.TITLE_FONT)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_constant_override(&"line_spacing", -5)
	name_plate.add_child(name_label)

	var hint: String = card_view[&"hint"]
	hint_label = UiStyle.label(hint, 7 if hint.length() > LONG_HINT else 8, CustomerBook.text_on(colour))
	hint_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.add_theme_constant_override(&"line_spacing", -2)
	hint_label.visible = not met
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(hint_label)
	tooltip_text = String(card_view[&"hint"]) if not met else ""

	var badge := PanelContainer.new()  # the tier badge, a little stamp over the top-left corner
	badge.add_theme_stylebox_override(&"panel", badge_style(colour))
	badge.position = Vector2(-3, -4)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(badge)
	badge_label = UiStyle.label(card_view[&"badge"], 11, UiStyle.WORLD_TEXT)
	badge_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	badge_label.add_theme_color_override(&"font_outline_color", Color(colour.darkened(0.55), 0.8))
	badge_label.add_theme_constant_override(&"outline_size", 2)
	badge.add_child(badge_label)


## The tier badge: a round stamp a shade darker than the card, a cream ring.
static func badge_style(colour: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = CustomerBook.plate(colour.darkened(0.5 if colour.get_luminance() > 0.55 else 0.3), 10, 4.0)
	style.border_color = UiStyle.CREAM
	style.set_border_width_all(2)
	style.content_margin_top = 0.0
	style.content_margin_bottom = 1.0
	return style


## A portrait in a cream round: the picture (a dark silhouette when `met` is false); without a picture, the
## name's first letter (or "?"). The TextureRect is in the round's meta "picture".
static func make_portrait(picture: Texture2D, met: bool, size: float, shown_name: String) -> Control:
	var round := Panel.new()
	round.custom_minimum_size = Vector2(size, size)
	round.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	round.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = UiStyle.CREAM if met else UiStyle.CREAM_DEEP.darkened(0.06)
	style.border_color = UiStyle.HONEY
	style.set_border_width_all(2)
	style.set_corner_radius_all(int(size / 2.0))
	style.anti_aliasing = true
	round.add_theme_stylebox_override(&"panel", style)
	var rect := TextureRect.new()
	rect.texture = picture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not met:
		var silhouette := ShaderMaterial.new()
		silhouette.shader = SILHOUETTE
		rect.material = silhouette
	round.add_child(rect)
	round.set_meta(&"picture", rect)
	if picture == null:
		var letter: Label = UiStyle.title(shown_name.left(1) if met else "?", int(size * 0.42), UiStyle.MUTED)
		letter.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		letter.set_anchors_preset(Control.PRESET_FULL_RECT)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		round.add_child(letter)
	return round
