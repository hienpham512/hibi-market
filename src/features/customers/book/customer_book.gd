class_name CustomerBook
extends Control
## The Customer Book (お客さま図鑑, docs/rarity.md section 6), Phase B mock-up: one card per customer in its tier's
## colour (Mythic with a gold edge, Legendary with a soft glow), its tier badge and name; undiscovered customers show
## a silhouette, "???" and their book hint. Day customers and night customers (spirits) on two tabs, completion per
## tier and overall, and a detail page per customer. A view only: what the player has found comes in as a
## CustomerBookState, the customers from data/customers/.
##
## Open customer_book.tscn and press F6: it shows a demo Book with the debug buttons (Demo, Discover all, Reset).
## From another scene:
##   var book := CustomerBook.create(state)   # (or instantiate SCENE, set `state`, add it)
##   add_child(book)
##   book.closed.connect(...)
## Layout check from a synced copy (never the main folder while the editor is open):
##   godot --path <copy> res://src/features/customers/book/customer_book.tscn -- --book-capture=<folder>
## saves book_day.png, book_night.png, book_detail.png, book_undiscovered.png there and quits.

## The player closed the Book (× or Esc).
signal closed

const SCENE: String = "res://src/features/customers/book/customer_book.tscn"
const PROFILES: String = "res://data/customers"
const PORTRAITS: String = "res://assets/textures/portraits"
## The name of a customer not met yet (a sign, the same in every language).
const UNKNOWN: String = "???"
## Story cards (rarity.md section 2): regulars have a few; Epic+ customers that are not regulars have one.
const REGULAR_STORY_CARDS: int = 3
const COLUMNS: int = 8
const WINDOW_SIZE: Vector2 = Vector2(920, 508)
## Debug buttons (a mock-up's, never translated).
const DEBUG_DEMO: String = "Demo"
const DEBUG_ALL: String = "Discover all"
const DEBUG_RESET: String = "Reset"

## What the player has found; the demo Book when none is given.
var state: CustomerBookState
## Every customer (data/customers), loaded when the Book opens if none are given.
var profiles: Array[CustomerProfile] = []
## The tab shown: night customers (spirits) or day customers.
var night: bool = false
## Show the debug buttons (the mock-up and the look-dev).
@export var debug_tools: bool = true

var cards: Array[CustomerBookCard] = []
var detail: CustomerBookDetail
var _grid: GridContainer
var _scroll: ScrollContainer
var _tiers_row: HFlowContainer
var _total: Label
var _day_tab: Button
var _night_tab: Button
var _built: bool = false


## A Book ready to add to the tree, showing `book_state` (the demo when null).
static func create(book_state: CustomerBookState = null, show_night: bool = false) -> CustomerBook:
	var book := (load(SCENE) as PackedScene).instantiate() as CustomerBook
	book.state = book_state
	book.night = show_night
	return book


func _ready() -> void:
	set_meta(&"fits_itself", true)  # (D1212: a full screen sized by itself: ModalFit leaves it be)
	ModalGate.join(self)  # (polish-01 item 34: while open, the world gets no input)
	UiStyle.install_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if profiles.is_empty():
		profiles = load_profiles()
	if state == null:
		state = CustomerBookState.demo(profiles)
	_build()
	refresh()
	var folder: String = _argument("--book-capture=")
	if not folder.is_empty():
		_capture.call_deferred(folder)


## Shows another state (the Book stays on its tab).
func open(book_state: CustomerBookState) -> void:
	state = book_state
	refresh()


func set_night(value: bool) -> void:
	night = value
	refresh()


func close() -> void:
	closed.emit()
	if get_tree() != null and get_tree().current_scene != self:
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if detail.visible:
			detail.hide()
		else:
			close()


# ---------------------------------------------------------------- what the Book shows (static, tested)

## Every customer profile in a folder, by id.
static func load_profiles(folder: String = PROFILES) -> Array[CustomerProfile]:
	var out: Array[CustomerProfile] = []
	var names: Array = Array(ResourceLoader.list_directory(folder))
	names.sort()
	for file: String in names:
		if file.ends_with(".tres"):
			var profile := load(folder.path_join(file)) as CustomerProfile
			if profile != null and profile.character != null:
				out.append(profile)
	return out


static func tier_of(profile: CustomerProfile) -> int:
	return int(profile.tier.tier) if profile.tier != null else 0


## One tab's customers (night: spirits), by tier (Common first) and then by id.
static func page(all: Array[CustomerProfile], show_night: bool) -> Array[CustomerProfile]:
	var out: Array[CustomerProfile] = all.filter(func(p: CustomerProfile) -> bool: return p.night == show_night)
	out.sort_custom(func(a: CustomerProfile, b: CustomerProfile) -> bool:
		return tier_of(a) < tier_of(b) if tier_of(a) != tier_of(b) else String(a.id) < String(b.id))
	return out


## How many customers of each tier have been met: {tier (RarityTier.Tier): Vector2i(met, total)}; only the tiers
## that have customers among these.
static func completion(among: Array[CustomerProfile], book_state: CustomerBookState) -> Dictionary[int, Vector2i]:
	var out: Dictionary[int, Vector2i] = {}
	for profile: CustomerProfile in among:
		var tier: int = tier_of(profile)
		var count: Vector2i = out.get(tier, Vector2i.ZERO)
		out[tier] = count + Vector2i(1 if book_state.is_discovered(profile.id) else 0, 1)
	out.sort()
	return out


## Met and total over these customers.
static func total(among: Array[CustomerProfile], book_state: CustomerBookState) -> Vector2i:
	var count := Vector2i.ZERO
	for profile: CustomerProfile in among:
		count += Vector2i(1 if book_state.is_discovered(profile.id) else 0, 1)
	return count


## A tier's completion line: "並 Common 7/11".
static func tier_line(tier: RarityTier, count: Vector2i) -> String:
	return ("%s %s %d/%d" % [tier.shown_badge(), GameLanguage.t(tier.display_name), count.x, count.y]).strip_edges()


## What a card shows: {id, discovered, name ("???" before meeting), hint (only before meeting), tier, badge,
## colour, edge, glow}.
static func card_view(profile: CustomerProfile, book_state: CustomerBookState) -> Dictionary:
	var met: bool = book_state.is_discovered(profile.id)
	var tier: RarityTier = profile.tier
	return {
		&"id": profile.id,
		&"discovered": met,
		&"name": GameLanguage.t(profile.character.display_name) if met else UNKNOWN,
		&"hint": "" if met else GameLanguage.t(profile.book_hint),
		&"tier": tier_of(profile),
		&"badge": (tier.badge if GameLanguage.current() == "ja" else GameLanguage.t(tier.display_name)) if tier != null else "",
		&"colour": tier.colour if tier != null else UiStyle.CREAM_DEEP,
		&"edge": tier.edge if tier != null else Color(0, 0, 0, 0),
		&"glow": tier.glow if tier != null else false,
	}


## How many story cards a customer's page has (rarity.md section 2).
static func story_cards(profile: CustomerProfile) -> int:
	if profile.regular:
		return REGULAR_STORY_CARDS
	return 1 if tier_of(profile) >= RarityTier.Tier.EPIC else 0


## A goods id as words until the goods have their own data ("green_tea": "Green tea").
static func goods_name(goods_id: String) -> String:
	var words: String = goods_id.replace("_", " ")
	return GameLanguage.t(words.left(1).to_upper() + words.substr(1))


## What the detail page shows: the card's view and {tier_name, regular, visits, visits_text, favourites
## ([name, found] each; "???" for the ones not found), favourites_text, hint_text, story_cards}.
static func detail_view(profile: CustomerProfile, book_state: CustomerBookState) -> Dictionary:
	var view: Dictionary = card_view(profile, book_state)
	var met: bool = view[&"discovered"]
	var found: PackedStringArray = book_state.found_favourites(profile.id)
	var favourites: Array[Array] = []
	var found_count: int = 0
	for goods: String in profile.favourite_goods:
		var known: bool = met and found.has(goods)
		found_count += 1 if known else 0
		favourites.append([goods_name(goods) if known else UNKNOWN, known])
	var visits: int = book_state.visits_of(profile.id) if met else 0
	view[&"tier_name"] = GameLanguage.t(profile.tier.display_name) if profile.tier != null else ""
	view[&"regular"] = profile.regular
	view[&"visits"] = visits
	view[&"visits_text"] = (GameLanguage.t("Visits: %d") % visits) if met else GameLanguage.t("Not met yet")
	view[&"favourites"] = favourites
	view[&"favourites_text"] = GameLanguage.t("Favourite goods found: %d/%d") % [found_count, profile.favourite_goods.size()]
	view[&"hint_text"] = GameLanguage.t("Hint: %s") % GameLanguage.t(profile.book_hint)
	var likes: PackedStringArray = []  # (the attraction tags it likes, once met: D91)
	for t: String in profile.likes:
		likes.append(Attraction.tag_name(t))
	view[&"likes_text"] = (GameLanguage.t("Likes: %s") % ", ".join(likes)) if met and not likes.is_empty() else ""
	view[&"story_cards"] = story_cards(profile)
	return view


## A customer's portrait (assets/textures/portraits/<id>.png, from the portrait capture tool); null without one.
static func portrait(id: StringName) -> Texture2D:
	var path: String = PORTRAITS.path_join("%s.png" % id)
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Text that reads on a background of this colour.
static func text_on(colour: Color) -> Color:
	return UiStyle.TEXT if colour.get_luminance() > 0.55 else UiStyle.WORLD_TEXT


## A card's frame in its tier's colour: a darker border, Mythic's gold edge, Legendary's soft glow.
static func card_style(colour: Color, edge: Color, glow: bool, radius: int = 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.border_color = colour.darkened(0.28)
	style.set_border_width_all(2)
	style.border_width_bottom = 4
	if edge.a > 0.0:
		style.border_color = edge
		style.set_border_width_all(3)
		style.border_width_bottom = 5
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	style.shadow_color = Color(0.35, 0.2, 0.08, 0.25)
	style.shadow_size = 2
	style.shadow_offset = Vector2(0, 2)
	if glow:
		style.border_color = colour.lightened(0.35)
		style.shadow_color = Color(1.0, 0.86, 0.45, 0.85)
		style.shadow_size = 7
		style.shadow_offset = Vector2.ZERO
	return style


## A small rounded plate (tier badges, name plates, completion chips).
static func plate(colour: Color, radius: int = 8, side: float = 6.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.set_corner_radius_all(radius)
	style.content_margin_left = side
	style.content_margin_right = side
	style.content_margin_top = 1.0
	style.content_margin_bottom = 2.0
	style.anti_aliasing = true
	return style


# ---------------------------------------------------------------- building and refreshing

func _build() -> void:
	if _built:
		return
	_built = true
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	# (run on its own, F6: a warm wood-dark room behind it; over the game: a soft dim)
	backdrop.color = Color("4a3426") if get_tree().current_scene == self else Color(0.18, 0.1, 0.05, 0.45)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var window := PanelContainer.new()
	window.name = "Window"
	window.add_theme_stylebox_override(&"panel", UiStyle.window_frame(8.0))
	window.set_anchors_preset(Control.PRESET_CENTER)
	window.offset_left = -WINDOW_SIZE.x / 2.0
	window.offset_right = WINDOW_SIZE.x / 2.0
	window.offset_top = -WINDOW_SIZE.y / 2.0
	window.offset_bottom = WINDOW_SIZE.y / 2.0
	add_child(window)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 6)
	window.add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 8)
	column.add_child(header)
	var title_plate := PanelContainer.new()
	title_plate.add_theme_stylebox_override(&"panel", UiStyle.ribbon())
	var title_label: Label = UiStyle.title("Customer Book", 15, UiStyle.WORLD_TEXT)
	title_label.add_theme_color_override(&"font_outline_color", UiStyle.VERMILION.darkened(0.35))
	title_label.add_theme_constant_override(&"outline_size", 3)
	title_plate.add_child(title_label)
	header.add_child(title_plate)
	_day_tab = UiStyle.button("Day customers", 11)
	_day_tab.pressed.connect(set_night.bind(false))
	header.add_child(_day_tab)
	_night_tab = UiStyle.button("Night customers", 11)
	_night_tab.pressed.connect(set_night.bind(true))
	header.add_child(_night_tab)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(gap)
	if debug_tools:
		for entry: Array in [[DEBUG_DEMO, _debug_demo], [DEBUG_ALL, _debug_all], [DEBUG_RESET, _debug_reset]]:
			var debug_button: Button = UiStyle.button(entry[0], 9)
			debug_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			debug_button.pressed.connect(entry[1])
			header.add_child(debug_button)
	var close_button: Button = UiStyle.close_button()
	close_button.pressed.connect(close)
	header.add_child(close_button)

	var summary := HBoxContainer.new()
	summary.add_theme_constant_override(&"separation", 8)
	column.add_child(summary)
	_tiers_row = HFlowContainer.new()
	_tiers_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tiers_row.add_theme_constant_override(&"h_separation", 5)
	_tiers_row.add_theme_constant_override(&"v_separation", 4)
	summary.add_child(_tiers_row)
	_total = UiStyle.title("", 11, UiStyle.TITLE)
	summary.add_child(_total)

	var sheet := PanelContainer.new()  # (the page: deeper cream under the cards)
	sheet.add_theme_stylebox_override(&"panel", UiStyle.panel(UiStyle.CREAM_DEEP, 12, 6.0))
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(sheet)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet.add_child(_scroll)
	var pad := MarginContainer.new()  # (room for Legendary's glow and the cards' hover bump)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 6)
	_scroll.add_child(pad)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override(&"h_separation", 7)
	_grid.add_theme_constant_override(&"v_separation", 8)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pad.add_child(_grid)

	detail = CustomerBookDetail.new()
	detail.name = "Detail"
	detail.hide()
	add_child(detail)


## Builds the tab's cards and completion line again from the state.
func refresh() -> void:
	if not _built:
		return
	UiStyle.kind(_day_tab, &"buy" if not night else &"default")
	UiStyle.kind(_night_tab, &"info" if night else &"default")
	for card: CustomerBookCard in cards:
		card.queue_free()
	cards.clear()
	var shown: Array[CustomerProfile] = page(profiles, night)
	for profile: CustomerProfile in shown:
		var card := CustomerBookCard.new()
		card.setup(profile, card_view(profile, state), portrait(profile.id))
		card.pressed.connect(show_detail.bind(profile))
		_grid.add_child(card)
		cards.append(card)
	for chip: Node in _tiers_row.get_children():
		chip.queue_free()
	var counts: Dictionary[int, Vector2i] = completion(shown, state)
	for tier_value: int in counts:
		var tier: RarityTier = _tier_resource(shown, tier_value)
		var chip := PanelContainer.new()
		var chip_style: StyleBoxFlat = plate(tier.colour, 8, 7.0)
		chip_style.border_color = tier.colour.darkened(0.25)
		chip_style.set_border_width_all(1)
		chip.add_theme_stylebox_override(&"panel", chip_style)
		var count: Vector2i = counts[tier_value]
		var chip_label: Label = UiStyle.label(tier_line(tier, count), 9, text_on(tier.colour))
		chip_label.add_theme_font_override(&"font", UiStyle.TITLE_FONT)
		chip.add_child(chip_label)
		if count.x == count.y:  # (a full tier: a tick)
			chip_label.text += "  ✓"
		_tiers_row.add_child(chip)
	var everyone: Vector2i = total(profiles, state)
	_total.text = tr("All customers %d/%d") % [everyone.x, everyone.y]
	_scroll.scroll_vertical = 0
	if detail.visible and detail.profile != null:
		detail.show_profile(detail.profile, detail_view(detail.profile, state), portrait(detail.profile.id))


func show_detail(profile: CustomerProfile) -> void:
	detail.show_profile(profile, detail_view(profile, state), portrait(profile.id))
	detail.show()
	UiMotion.pop_in(detail.panel)


func _tier_resource(among: Array[CustomerProfile], tier_value: int) -> RarityTier:
	for profile: CustomerProfile in among:
		if tier_of(profile) == tier_value:
			return profile.tier
	return null


func _debug_demo() -> void:
	open(CustomerBookState.demo(profiles))


func _debug_all() -> void:
	open(CustomerBookState.everyone(profiles))


func _debug_reset() -> void:
	open(CustomerBookState.new())


# ---------------------------------------------------------------- layout check

static func _argument(prefix: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return ""


func _capture(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	await _shot(folder, "book_day")
	set_night(true)
	await _shot(folder, "book_night")
	set_night(false)
	for profile: CustomerProfile in page(profiles, false):  # a met regular with story cards
		if state.is_discovered(profile.id) and profile.regular:
			show_detail(profile)
			break
	await _shot(folder, "book_detail")
	detail.hide()
	set_night(true)
	var hidden: Array[CustomerProfile] = page(profiles, true).filter(
		func(p: CustomerProfile) -> bool: return not state.is_discovered(p.id))
	if not hidden.is_empty():
		show_detail(hidden[hidden.size() - 1])
	await _shot(folder, "book_undiscovered")
	get_tree().quit()


func _shot(folder: String, shot_name: String) -> void:
	for i: int in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path: String = folder.path_join(shot_name + ".png")
	get_viewport().get_texture().get_image().save_png(path)
	print("captured ", path)
