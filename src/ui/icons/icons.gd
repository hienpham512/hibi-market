class_name Icons
extends RefCounted
## The interface's icons in two levels (D76): line icons (assets/ui/icons/line, glowing, everywhere small) and the full
## art (assets/ui/art/items, 256 px, made by icon_capture.gd, where one thing is looked at): every item by its id, the
## currencies (coin, kitsunebi) and the tools (storehouse, shop, build, book, goals, orders, settings, lantern, home,
## person, heart, star, clock, sickle, seed_bag). Missing ones give null, so a button falls back to its words.

## Level 2, the full art (D76): the painted renders, 256 px (assets/ui/art/items, tools/capture_icons.sh).
const FOLDER: String = "res://assets/ui/art/items/"
static var _cache: Dictionary = {}
## Polish-02 #45: item id -> its name (untranslated; tr() when shown), filled when the game's data loads.
static var item_names: Dictionary = {}
## The name under an item icon: this size, two lines at most, the tile this many times the icon wide.
const NAME_SIZE: int = 8
const NAME_WIDTH: float = 1.7


## The item's name in the player's language ("" when the id is not an item: currencies, tools, symbols).
static func name_of(id: String) -> String:
	return String(TranslationServer.translate(String(item_names[id]))) if item_names.has(id) else ""


## D772: things shown with another's picture until they have their own (logged in docs/progress/mountain-clearing.md).
const SAME_PICTURE: Dictionary = {"mountain_permit": "land_deed",
	# D889 (the owner: "the cute chibi animal pictures are the old ones: replace them everywhere"): the creatures that are
	# goods too show their realistic good's picture
	"animal_hare": "hare", "animal_bug_beetle": "kabutomushi", "animal_bug_firefly": "hotaru", "animal_bug_cricket": "suzumushi",
	"animal_bug_swallowtail": "oomurasaki", "animal_bug_butterfly": "oomurasaki",
	# D1045 TEMPORARY: the 21 new shop goods show a sibling's picture until their own full art is rendered (then
	# these lines go)
	"ebi_gyoza": "gyoza", "harumaki": "gyoza", "ichigo_kakigori": "kakigori", "uji_kintoki": "kakigori",
	"furofuki_daikon": "oden", "mochi_kinchaku": "oden", "hiroshimayaki": "okonomiyaki", "monjayaki": "okonomiyaki",
	"ikayaki": "ika", "akashiyaki": "takoyaki", "ebi_tempura": "tempura", "kakiage": "tempura", "hamaya": "ema",
	"sensu": "uchiwa", "maneki_neko": "daruma", "yoyo_balloon": "kingyo_bowl", "toro_nagashi": "chochin_lantern",
	"oni_mask": "hyottoko_mask", "tokkuri": "yunomi", "yuzushu": "umeshu", "higasa": "wagasa"}


## D889: a wild find's picture: its own good's when the good is the creature itself (a stag beetle, a firefly, a wild
## hare: the realistic goods' pictures), else its animal's (from its model), else what it gives.
static func find_picture(find: ForestFindData) -> String:
	var item: String = String(find.item)
	var it: ItemData = load("res://data/items/%s.tres" % item) as ItemData if ResourceLoader.exists("res://data/items/%s.tres" % item) else null
	if it != null and it.display_name == find.display_name and get_icon(item) != null:
		return item
	var art: String = "animal_" + find.model.get_file().get_basename().trim_suffix("_a") if not find.model.is_empty() else ""
	return art if not art.is_empty() and get_icon(art) != null else item


static func get_icon(id: String) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	var path: String = FOLDER + String(SAME_PICTURE.get(id, id)) + ".png"
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_cache[id] = tex
	return tex


## D495 (the owner chose: "line icons for the interface, full art for things; never both in one place"): the ids that
## name a part of the interface (a place to go, an action, a measure) always show their line icon, even where a full
## picture exists; goods, buildings, animals, people, currencies and gifts keep their pictures.
const UI_IDS: Array[String] = ["book", "build", "clock", "goals", "heart", "home", "orders", "person", "settings", "shop",
	"star", "storehouse", "land", "map", "eye", "eye_off", "camera", "news", "medal", "menu", "bell", "close", "rush",
	"category_decor", "farm", "daynight", "scroll", "house_in", "bundle"]


## The best picture for an id: the interface's line icon for UI_IDS (D495), else the full art when there is one (D87),
## else the line icon (null if neither).
static func best(id: String) -> Texture2D:
	if UI_IDS.has(id) and line_texture(id) != null:
		return line_texture(id)
	var tex: Texture2D = get_icon(id)
	return tex if tex != null else line_texture(id)


## Is this id drawn as a line icon (no full art, or an interface id: D495)? Line icons take the glow material; full art
## never does.
static func is_line(id: String) -> bool:
	if UI_IDS.has(id) and line_texture(id) != null:
		return true
	return get_icon(id) == null and line_texture(id) != null


## A row with the round ✕ at its right end, to put first in a card (the owner, 11 Dec: "all modals need a close
## button"): the same close as the catalogue windows'.
static func close_row(on_close: Callable, size: float = 30.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x: Button = round_button("close", TranslationServer.translate("Close (Esc)"), size)
	x.name = "Close"
	x.pressed.connect(on_close)
	row.add_child(x)
	return row


## A round picture button (D74, lantern night): an icon in a dark see-through circle whose ring glows (warm, red-orange
## for the main action, gold for buying), an optional small badge (a price, a count, a time) at its foot;
## its name only as a tooltip. Falls back to `fallback` words when the icon is missing.
static func round_button(id: String, tip: String, size: float = 54.0, button_kind: StringName = &"default",
		badge: String = "", fallback: String = "", art: bool = false, line_only: bool = false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(size, size)
	# (D740, the owner: "fix this UI": a ✕ in a tall title row stretched into an oval: a round button keeps its circle,
	# centred in whatever row holds it)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var colours: Array = UiStyle.KINDS.get(button_kind, UiStyle.KINDS[&"default"])
	# (a dark see-through circle whose ring glows warm: lantern-night look, D74; the kind sets the glow's colour)
	var glow: Color = {&"primary": Color(1.0, 0.45, 0.3), &"buy": Color(1.0, 0.82, 0.4)}.get(button_kind, UiPanel.GLOW)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(int(size))
		box.anti_aliasing = true
		box.bg_color = Color(UiPanel.NIGHT, 0.6)
		box.border_color = Color(glow, 0.6)
		box.set_border_width_all(2)
		box.shadow_color = Color(glow, 0.22)
		box.shadow_size = 7
		match state:
			&"hover":
				box.bg_color = Color(UiPanel.NIGHT, 0.72)
				box.border_color = Color(glow, 0.95)
				box.shadow_color = Color(glow, 0.5)
				box.shadow_size = 13
			&"pressed", &"hover_pressed":
				box.bg_color = Color(UiPanel.NIGHT, 0.85)
				box.shadow_size = 4
			&"disabled":
				box.bg_color = Color(UiPanel.NIGHT, 0.35)
				box.border_color = Color(1, 1, 1, 0.18)
				box.shadow_size = 0
			&"focus":
				box.draw_center = false
				box.shadow_size = 0
		b.add_theme_stylebox_override(state, box)
	# (the full art first, everywhere it exists: the owner, 8 Dec, D87; the glowing line icon for the controls that have
	# no picture: undo, turn, close…)
	var tex: Texture2D = null if line_only and line_texture(id) != null else get_icon(id)  # (D247: the HUD in line icons)
	art = tex != null
	if tex == null:
		tex = line_texture(id)
	if tex != null:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		if art:
			b.draw.connect(func() -> void: pic.modulate = Color(1, 1, 1, 0.45) if b.disabled else Color.WHITE)
		else:  # (the line's state follows the button's: hover brighter, disabled dim)
			var restyle := func(hovered: bool) -> void:
				pic.material = glow_material(&"disabled" if b.disabled else (&"hover" if hovered else &"default"))
			restyle.call(false)
			b.mouse_entered.connect(restyle.bind(true))
			b.mouse_exited.connect(restyle.bind(false))
			b.draw.connect(func() -> void:
				if b.disabled and pic.material != glow_material(&"disabled"):
					pic.material = glow_material(&"disabled"))
		var inset: float = size * (0.14 if art else 0.2)
		pic.offset_left = inset
		pic.offset_top = inset * 0.95
		pic.offset_right = -inset
		pic.offset_bottom = -inset * 1.15
		b.add_child(pic)
	else:
		b.text = fallback if not fallback.is_empty() else tip
		b.add_theme_font_size_override(&"font_size", UiStyle.text_size(9))
		b.add_theme_color_override(&"font_color", colours[2])
	if not badge.is_empty():
		b.add_child(badge_label(badge))
	return b


## A small cream pill with a number on it (prices, counts, times), at the foot of a round button.
static func badge_label(text: String, colour: Color = UiStyle.TEXT) -> Control:
	var pill := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(UiPanel.NIGHT, 0.85)
	box.border_color = Color(UiPanel.GLOW, 0.6)
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	box.content_margin_left = 5
	box.content_margin_right = 5
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	box.anti_aliasing = true
	pill.add_theme_stylebox_override(&"panel", box)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: Label = UiStyle.label(text, 9, UiPanel.TEXT if colour == UiStyle.TEXT else colour)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(l)
	pill.anchor_left = 0.5
	pill.anchor_right = 0.5
	pill.anchor_top = 1.0
	pill.anchor_bottom = 1.0
	pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pill.grow_vertical = Control.GROW_DIRECTION_BOTH
	pill.offset_top = -9  # (sitting on the button's foot)
	pill.offset_bottom = 5
	return pill


## An icon and a number side by side (a counter, an ingredient: "[icon] 3/5").
static func amount(id: String, text: String, size: float = 22.0, colour: Color = UiStyle.TEXT, _art: bool = false) -> HBoxContainer:
	# (D505: a tile's corner badge holds a count ("×3", "2/5", "12"); a sentence beside a good's picture stays a
	# sentence, never squeezed into the badge)
	# (the owner's screenshot: "Woollen cloth" beside its picture while "Bamboo" sat under its own: a good's name, or a
	# count, is a tile; only a sentence ("Best seller: Daikon (13)") sits beside the picture)
	# (D588, the owner's picture: "450 · 12 a day" beside a big coin tile: money is a mark before its amount, never a tile)
	if not name_of(id).is_empty() and not text.contains(": ") and text.length() <= 24 and not id in ["coin", "kokorozuke", "fox"]:
		return item_tile(id, text, size, colour)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if id in ["coin", "kokorozuke", "fox"] and (text.contains(CurrencyGlyphs.COIN) or text.contains(CurrencyGlyphs.TIP)):
		var only: Label = UiStyle.label(text, 10 if size < 26.0 else 13, colour)  # (D588: the mark is in the text already)
		only.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		row.add_child(only)
		return row
	var full: Texture2D = null if is_line(id) else get_icon(id)  # (the full art first: D87; an interface id's line: D495)
	var line_tex: Texture2D = null if full != null else line_texture(id)
	var tex: Texture2D = full if full != null else line_tex
	if tex != null:
		var pic := TextureRect.new()
		pic.texture = tex
		if line_tex != null:
			pic.material = glow_material(&"default")
		# (D765: a good's full picture beside a sentence is never under 32 px; a line icon keeps the size asked)
		var side: float = size if line_tex != null else maxf(size, PICTURE_MIN)
		pic.custom_minimum_size = Vector2(side, side)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		_clickable(pic, id)  # (D806)
	var l: Label = UiStyle.label(text, 10, colour)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(l)
	return row


## Polish-02 #45: an item as a tile: its picture, the amount tucked on its corner (×3, 2/5), its name under it in the
## player's language, wrapping to two lines and never wider than the tile. Every item icon of the game goes through
## here (orders, ingredients, recipes, rewards, storehouse, stalls, notes, tasks, ships, land and pens).
## D765 (the owner: "icon too small; I don't want to see this kind of UI error again"): a good's tile is never drawn
## smaller than this, whatever a caller asks (its count badge sits on the picture's corner and hid a 26 px picture).
const TILE_MIN: float = 44.0
const PICTURE_MIN: float = 32.0
## D806 (the owner: "once more: every item in every window clickable, to show its details"): the game sets these
## (GamePlay: open_info): whether an id has a details card, and opening it. Every good's tile and picture uses them.
static var has_info: Callable
static var show_info: Callable


## D806: a good's picture clickable to its details card, unless it sits in a button (an order, a recipe card: that
## click keeps its own job). A pointing hand and "Details" while it can.
static func _clickable(c: Control, id: String) -> void:  # (D919: used by every window's pictures)
	if not has_info.is_valid() or not show_info.is_valid() or id.is_empty() or id in ["coin", "kokorozuke", "fox", "xp"]:
		return
	if not is_instance_id_valid(has_info.get_object_id()):  # (D975: a game left for the title: its links gone)
		return
	if not bool(has_info.call(id)):
		return
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.ready.connect(func() -> void:
		if not _in_button(c):
			c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			if c.tooltip_text.is_empty():  # (D919: what it is, and that a click shows its details)
				c.tooltip_text = name_of(id) + "\n" + GameLanguage.t("Click to see details")
	, CONNECT_ONE_SHOT)
	c.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _in_button(c):
			c.accept_event()
			show_info.call(id))


static func _in_button(c: Node) -> bool:
	var n: Node = c.get_parent()
	while n != null:
		if n is BaseButton:
			return true
		n = n.get_parent()
	return false


static func item_tile(id: String, text: String, size: float = 36.0, colour: Color = UiStyle.TEXT, name_text: String = "") -> HBoxContainer:
	size = maxf(size, TILE_MIN)
	var row := HBoxContainer.new()
	row.name = "ItemTile"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 1)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(size, size)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(holder)
	_clickable(holder, id)  # (D806)
	var tex: Texture2D = get_icon(id)
	if tex == null:
		tex = line_texture(id)
	if tex != null:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(pic)
	# (the owner, 12 Dec: "duplicated text in the stall's sell section": a caller gave the item's name as the amount,
	# "Green tea ×2", drawn on the picture and again under it: the name is written once, under it; the rest stays)
	var own_name: String = name_of(id)
	if not own_name.is_empty() and text.begins_with(own_name):
		text = text.substr(own_name.length()).strip_edges()
	if not text.is_empty():  # (the amount on the picture's corner)
		var badge := badge_label(text, colour)
		badge.name = "Amount"
		holder.add_child(badge)
		badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)  # (tucked on the corner, over the picture's edge)
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
		badge.offset_left = 0
		badge.offset_top = 0
		badge.offset_right = size * 0.22
		badge.offset_bottom = 2
	var label: Label = UiStyle.label(name_text if not name_text.is_empty() else name_of(id), NAME_SIZE, UiStyle.TEXT)
	label.name = "ItemName"
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.max_lines_visible = 2
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.custom_minimum_size = Vector2(maxf(size * NAME_WIDTH, 52.0), 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(label)
	return row


## A button with its name in small words under it (the owner, 7 Dec: "buttons have no small words, I don't
## understand"): the name is the part of `text` before " · " (the rest stays in the tooltip).
static func captioned(button: Control, text: String, width: float = 64.0) -> VBoxContainer:
	# Polish-04 #5 (the owner: "Hide the interface wraps to two lines and pushes its icon up; this must never happen"):
	# every captioned button is a fixed cell: the button at the top at a fixed place, under it a label area two lines
	# high, its words from the top; a longer label shrinks a step at a time, then is cut. It never moves the button.
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 3)
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var holder := CenterContainer.new()
	holder.add_child(button)
	col.add_child(holder)
	var words: String = text.get_slice(" · ", 0).get_slice(" (", 0)
	var caption: Label = UiStyle.label(words, 8, UiStyle.TEXT)
	caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_constant_override(&"outline_size", 4)
	caption.add_theme_color_override(&"font_outline_color", Color(0.04, 0.04, 0.1, 0.8))
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fit_caption(caption, width)
	col.add_child(caption)
	col.custom_minimum_size = Vector2(width, 0)
	return col


const CAPTION_LINES: int = 2
const CAPTION_MIN_SIZE: int = 9


## A caption fitted into `width` x two lines (polish-04 #5): its font size steps down until the words take at most two
## lines; still too long, the second line ends with an ellipsis. The label's own height is always two lines.
static func fit_caption(caption: Label, width: float) -> void:
	var font: Font = caption.get_theme_font(&"font")
	var size: int = caption.get_theme_font_size(&"font_size")
	while size > CAPTION_MIN_SIZE and caption_lines(caption.text, font, size, width) > CAPTION_LINES:
		size -= 1
	caption.add_theme_font_size_override(&"font_size", size)
	caption.max_lines_visible = CAPTION_LINES
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var spacing: int = caption.get_theme_constant(&"line_spacing")
	caption.custom_minimum_size = Vector2(width, ceilf(font.get_height(size) * CAPTION_LINES + spacing * (CAPTION_LINES - 1) + 4.0))
	caption.size_flags_vertical = Control.SIZE_SHRINK_BEGIN


## How many lines `text` takes at `width` (word-smart wrapping, as a Label draws it).
static func caption_lines(text: String, font: Font, size: int, width: float) -> int:
	var para := TextParagraph.new()
	para.add_string(text, font, size)
	para.width = width
	para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	return para.get_line_count()


# --- level 1: the simple glowing line icons (D76) ---------------------------------------------------------------------

const LINE_DIR: String = "res://assets/ui/icons/line/"
const GLOW: Shader = preload("res://src/ui/icons/icon_glow.gdshader")
## state -> [line colour, glow colour, pulse]. Night panels: cream lines with a warm gold glow (ui-localization.md).
const STATES: Dictionary = {
	&"default": [Color("f4ecda"), Color(1.0, 0.76, 0.4, 0.35), 0.0],
	&"hover": [Color("fff6e4"), Color(1.0, 0.8, 0.45, 0.7), 0.0],
	&"active": [Color("ffcf6a"), Color(1.0, 0.75, 0.3, 0.85), 0.0],
	&"disabled": [Color(0.96, 0.93, 0.86, 0.4), Color(0, 0, 0, 0), 0.0],
	&"alert": [Color("ff8a6a"), Color(1.0, 0.4, 0.28, 0.75), 1.0],
	&"ink": [Color("4a382e"), Color(1.0, 0.8, 0.5, 0.35), 0.0],
	&"common": [Color("e8e2d4"), Color(0.9, 0.88, 0.82, 0.4), 0.0],
	&"uncommon": [Color("9fd88a"), Color(0.6, 0.9, 0.5, 0.5), 0.0],
	&"rare": [Color("8ac4f0"), Color(0.5, 0.75, 1.0, 0.55), 0.0],
	&"epic": [Color("c9a0f0"), Color(0.75, 0.55, 1.0, 0.6), 0.0],
	&"mythic": [Color("ffb070"), Color(1.0, 0.6, 0.3, 0.8), 0.0],
	&"legendary": [Color("ffe080"), Color(1.0, 0.88, 0.4, 0.95), 1.0],
}
static var _line_cache: Dictionary = {}
static var _materials: Dictionary = {}


## A line icon's texture (null if the id has none: callers fall back to the full art or words).
static func line_texture(id: String) -> Texture2D:
	if _line_cache.has(id):
		return _line_cache[id]
	var path: String = LINE_DIR + String(SAME_PICTURE.get(id, id)) + ".svg"
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_line_cache[id] = tex
	return tex


## The shared material of a state (colour and glow; Icons.STATES).
static func glow_material(state: StringName = &"default") -> ShaderMaterial:
	if _materials.has(state):
		return _materials[state]
	var spec: Array = STATES.get(state, STATES[&"default"])
	var m := ShaderMaterial.new()
	m.shader = GLOW
	m.set_shader_parameter(&"line_color", spec[0])
	m.set_shader_parameter(&"glow_color", spec[1])
	m.set_shader_parameter(&"pulse", 0.0 if UiMotion.is_reduced() else float(spec[2]))
	_materials[state] = m
	return m


## A line icon ready to place: a TextureRect of `size` px with its state's glow.
static func line(id: String, size: float = 32.0, state: StringName = &"default") -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = best(id)  # (the full art when there is one: D87)
	pic.custom_minimum_size = Vector2(size, size)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_line(id):
		pic.material = glow_material(state)
	return pic
