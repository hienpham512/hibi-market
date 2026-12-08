class_name CustomerBookDetail
extends Control
## A customer's page in the Customer Book, over the cards: a big portrait card in its tier's colour, its name, tier,
## visits, the favourite goods found, its hint and its story cards (placeholders until the stories are written).
## Before it is met: the silhouette, "???", "Not met yet" and the hint. A click outside or ✕ closes it.

const PANEL_SIZE: Vector2 = Vector2(600, 344)
const PORTRAIT_SIZE: float = 168.0

var profile: CustomerProfile
## CustomerBook.detail_view of it.
var view: Dictionary = {}
var panel: PanelContainer
var portrait: TextureRect
var name_label: Label
var tier_label: Label
var regular_label: Label
var visits_label: Label
var favourites_label: Label
var favourites_row: HFlowContainer
var hint_label: Label
var story_title: Label
var story_row: HBoxContainer
var _card: PanelContainer
var _portrait_slot: CenterContainer
var _tier_plate: PanelContainer
var _regular_plate: PanelContainer
var _card_badge: Label
var _card_name: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.18, 0.1, 0.05, 0.4)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", UiStyle.popup_frame(12.0))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -PANEL_SIZE.x / 2.0
	panel.offset_right = PANEL_SIZE.x / 2.0
	panel.offset_top = -PANEL_SIZE.y / 2.0
	panel.offset_bottom = PANEL_SIZE.y / 2.0
	panel.pivot_offset = PANEL_SIZE / 2.0
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	panel.add_child(row)

	_card = PanelContainer.new()  # the big portrait card
	_card.custom_minimum_size = Vector2(196, 0)
	row.add_child(_card)
	var card_column := VBoxContainer.new()
	card_column.add_theme_constant_override(&"separation", 6)
	card_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(card_column)
	var badge_plate := PanelContainer.new()
	badge_plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge_plate.name = "Badge"
	card_column.add_child(badge_plate)
	_card_badge = UiStyle.label("", 16, UiStyle.WORLD_TEXT)
	_card_badge.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_card_badge.add_theme_constant_override(&"outline_size", 3)
	badge_plate.add_child(_card_badge)
	_portrait_slot = CenterContainer.new()
	card_column.add_child(_portrait_slot)
	var card_name_plate := PanelContainer.new()
	card_name_plate.add_theme_stylebox_override(&"panel", CustomerBook.plate(UiStyle.CREAM, 8, 8.0))
	card_name_plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_column.add_child(card_name_plate)
	_card_name = UiStyle.title("", 13, UiStyle.TEXT)
	_card_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	card_name_plate.add_child(_card_name)

	var info := VBoxContainer.new()  # the words
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override(&"separation", 7)
	row.add_child(info)
	var top := HBoxContainer.new()
	info.add_child(top)
	name_label = UiStyle.title("", 20, UiStyle.TITLE)
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(name_label)
	var close_button: Button = UiStyle.close_button()
	close_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close_button.pressed.connect(hide)
	top.add_child(close_button)
	var plates := HBoxContainer.new()
	plates.add_theme_constant_override(&"separation", 6)
	info.add_child(plates)
	_tier_plate = PanelContainer.new()
	plates.add_child(_tier_plate)
	tier_label = UiStyle.title("", 11, UiStyle.WORLD_TEXT)
	tier_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_tier_plate.add_child(tier_label)
	_regular_plate = PanelContainer.new()
	_regular_plate.add_theme_stylebox_override(&"panel", UiStyle.ribbon(UiStyle.WOOD))
	plates.add_child(_regular_plate)
	regular_label = UiStyle.title("Regular", 11, UiStyle.WORLD_TEXT)
	_regular_plate.add_child(regular_label)
	info.add_child(HSeparator.new())
	visits_label = UiStyle.label("", 12, UiStyle.TEXT)
	visits_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	info.add_child(visits_label)
	favourites_label = UiStyle.label("", 12, UiStyle.TEXT)
	favourites_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	info.add_child(favourites_label)
	favourites_row = HFlowContainer.new()
	favourites_row.add_theme_constant_override(&"h_separation", 5)
	favourites_row.add_theme_constant_override(&"v_separation", 4)
	info.add_child(favourites_row)
	hint_label = UiStyle.label("", 11, UiStyle.MUTED)
	hint_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(hint_label)
	var push := Control.new()
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(push)
	story_title = UiStyle.title("Story cards", 12, UiStyle.TITLE)
	info.add_child(story_title)
	story_row = HBoxContainer.new()
	story_row.add_theme_constant_override(&"separation", 6)
	info.add_child(story_row)


## Shows this customer's page (view: CustomerBook.detail_view; picture: its portrait or null).
func show_profile(customer: CustomerProfile, detail_view: Dictionary, picture: Texture2D) -> void:
	profile = customer
	view = detail_view
	var met: bool = detail_view[&"discovered"]
	var colour: Color = detail_view[&"colour"]
	_card.add_theme_stylebox_override(&"panel", _card_style(colour, detail_view[&"edge"], detail_view[&"glow"]))
	var badge_plate := _card_badge.get_parent() as PanelContainer
	badge_plate.add_theme_stylebox_override(&"panel", CustomerBookCard.badge_style(colour))
	_card_badge.text = detail_view[&"badge"]
	_card_badge.add_theme_color_override(&"font_outline_color", Color(colour.darkened(0.55), 0.8))
	for old: Node in _portrait_slot.get_children():
		old.queue_free()
	var round: Control = CustomerBookCard.make_portrait(picture, met, PORTRAIT_SIZE, String(detail_view[&"name"]))
	_portrait_slot.add_child(round)
	portrait = round.get_meta(&"picture") as TextureRect
	_card_name.text = detail_view[&"name"]
	_card_name.add_theme_color_override(&"font_color", UiStyle.TEXT if met else UiStyle.MUTED)

	name_label.text = detail_view[&"name"]
	_tier_plate.add_theme_stylebox_override(&"panel", UiStyle.ribbon(colour if colour.get_luminance() < 0.8
		else colour.darkened(0.1)))
	tier_label.text = "%s  %s" % [detail_view[&"badge"], detail_view[&"tier_name"]]
	tier_label.add_theme_color_override(&"font_color", CustomerBook.text_on(colour))
	_regular_plate.visible = detail_view[&"regular"]
	visits_label.text = detail_view[&"visits_text"]
	favourites_label.text = detail_view[&"favourites_text"]
	for old: Node in favourites_row.get_children():
		old.queue_free()
	for entry: Array in detail_view[&"favourites"]:
		favourites_row.add_child(_goods_chip(entry[0], entry[1]))
	hint_label.text = detail_view[&"hint_text"]
	if not String(detail_view.get(&"likes_text", "")).is_empty():
		hint_label.text = String(detail_view[&"likes_text"]) + "\n" + hint_label.text
	var stories: int = detail_view[&"story_cards"]
	story_title.visible = stories > 0
	story_row.visible = stories > 0
	for old: Node in story_row.get_children():
		old.queue_free()
	for i: int in stories:
		story_row.add_child(_story_card(i + 1))
	if stories > 0:
		var later: Label = UiStyle.label("Coming soon", 10, UiStyle.MUTED)
		later.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		story_row.add_child(later)


func _on_dim_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		hide()


static func _card_style(colour: Color, edge: Color, glow: bool) -> StyleBoxFlat:
	var style: StyleBoxFlat = CustomerBook.card_style(colour, edge, glow, 16)
	style.set_content_margin_all(12)
	return style


## A favourite good: found, its name on cream with a green edge; not found, "???" on deeper cream.
static func _goods_chip(text: String, found: bool) -> PanelContainer:
	var chip := PanelContainer.new()
	var style: StyleBoxFlat = CustomerBook.plate(UiStyle.CREAM if found else UiStyle.CREAM_DEEP, 9, 8.0)
	style.border_color = UiStyle.GOOD if found else UiStyle.HONEY
	style.set_border_width_all(2)
	chip.add_theme_stylebox_override(&"panel", style)
	var chip_label: Label = UiStyle.label(text, 10, UiStyle.TEXT if found else UiStyle.MUTED)
	chip_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	chip.add_child(chip_label)
	return chip


## A story card not written yet: a small folded paper with its number.
static func _story_card(number: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(44, 56)
	var style: StyleBoxFlat = UiStyle.panel(UiStyle.CREAM_DEEP, 6, 4.0)
	style.border_color = UiStyle.WOOD_LIGHT
	card.add_theme_stylebox_override(&"panel", style)
	var mark: Label = UiStyle.title(str(number), 16, UiStyle.HONEY.darkened(0.1))
	mark.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.add_child(mark)
	return card
