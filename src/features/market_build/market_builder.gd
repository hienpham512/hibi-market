class_name MarketBuilder
extends Node
## The market's build mode (D75, game-flow.md section 9.3): pick a category and a piece from the catalogue, a
## see-through ghost follows the mouse on the grid (green: it can stand there; red, with the reason; blue in blueprint
## mode), R turns it, a click places it (drag to paint paths); click a placed piece to pick it up and move it (free),
## Delete stores it (free); blueprint mode plans without paying, "build" pays for every blueprint at once; undo/redo;
## the overlay shows owned land, water, connected and unconnected paths, and buildings with no path glow red; a
## day/night preview. Every change is a request to the rules (rule 6). A view and a controller: the rules decide.
## Polish-03 #4–9 (the owner: "same build mode for farm, market and farmhouse"): the shared BuildSession and BuildBar:
## only the build bar on screen; Place… shows what the player has (the inventory) and a Shop button (the categories as
## the shop's sections, a quantity pop-up, "Add to cart"); a piece from the cart is set down as an unpaid blueprint
## and built when Done pays for the cart (one request), or taken away with "Don't buy"; the piece in hand stays in
## hand (green while one is left, red when none), its ✕ stops placing; a click on a placed piece: Move, Put back,
## Sell (50%), Destroy; Undo, Redo, Discard, Done (asked first). No grid while building: the farm's soft footprint.

signal changed

const CATEGORIES: Array = [  # [name, line icon, piece categories]
	["You have", "storehouse", [-1]],  # (polish-02 #4: what is in storage first, as the farm's Place window)
	["Paths", "category_ground", [BuildPieceData.Category.GROUND]],
	["Water edge", "pier", [BuildPieceData.Category.WATER_EDGE]],
	["Bridges", "bridge", [BuildPieceData.Category.BRIDGE]],
	# (D725, the owner: "stalls, restaurants and stores in the same section, Shops, with a filter on top")
	["Shops", "shop", [BuildPieceData.Category.STALL, BuildPieceData.Category.STORE, BuildPieceData.Category.RESTAURANT]],
	["Boats", "boat_stall", [BuildPieceData.Category.BOAT]],
	["Homes", "home", [BuildPieceData.Category.HOME]],
	["Services", "category_service", [BuildPieceData.Category.SERVICE]],
	["Decorations", "category_decor", [BuildPieceData.Category.DECORATION]],
	["Land", "land", []],
]
const REASONS: Dictionary = {  # why a piece can't stand there: [line icon, words]
	&"outside_map": ["close", "Outside the map"], &"outside_land": ["land", "Not your land yet"],
	&"water_closed": ["ayu", "This water isn't yours yet: buy it at the land office"],
	&"deep_water": ["fish", "Deep water"], &"not_on_water": ["boat_stall", "Boats go on the water"],
	&"on_slope": ["close", "Too steep"], &"wrong_ground": ["close", "Can't stand here"],
	&"occupied": ["close", "Something is already here"], &"blocks_path": ["dirt_path", "It would block a path"],
	&"no_path": ["dirt_path", "Its front needs a path"], &"bridge_ends": ["bridge", "Both ends on land, water between"],
	&"needs_land_nearby": ["pier", "Must touch the land or a pier"], &"locked": ["lock", "Unlocks at a higher level"],
	&"not_enough_coins": ["coin", "Not enough money"], &"fixed": ["lock", "Part of the old town"],
	&"cant_sit_there": ["close", "It can't sit on that"], &"host_full": ["close", "No more room on that"],
	&"none_left": ["shop", "None left: Buy one more (bottom left)"],
}
const _WORDS_REASONS_3: Array = ["None left: buy more in the Shop"]  # i18n

## (the words of the tables above, for the translation tool)
const _WORDS_CATEGORIES_2: Array = ["Shops"]  # i18n
const _WORDS_CATEGORIES: Array = ["You have", "Paths", "Water edge", "Bridges", "Stalls", "Stores", "Restaurants", "Boats", "Homes", "Services", "Decorations", "Land"]  # i18n
const _WORDS_REASONS: Array = ["This water isn't yours yet: buy it at the land office", "Outside the map", "Not your land yet", "Deep water", "Boats go on the water", "Too steep", "Can't stand here", "Something is already here", "It can't sit on that", "No more room on that"]  # i18n
const _WORDS_REASONS_2: Array = ["It would block a path", "Its front needs a path", "Both ends on land, water between", "Must touch the land or a pier", "Unlocks at a higher level", "Not enough money", "Part of the old town"]  # i18n
const _WORDS_TOOLS: Array = ["Pick up and move (click a piece)", "Turn (R)", "Store (Delete)", "Sell for half", "Blueprint mode (B): plan for free, build later", "Undo (Ctrl+Z)", "Redo (Ctrl+Y)"]  # i18n
const _WORDS_TOOLS_3: Array = ["Pieces (Tab)", "Move: click a piece", "More tools", "Put it back (Esc)", "Close (Esc)", "Build", "Stored: %d",  # i18n
	"Copy", "Paste", "Drag over the pieces to copy · Esc cancel", "Click to paste · Esc cancel", "Moving: free", "Blueprint: paid later",  # i18n
	"Click to place · R turn · Right-click or Esc to put back", "Click a plot on the map to buy it", "Land", "Level %d"]  # i18n
const _WORDS_TOOLS_2: Array = ["Overlay (O): land, water, paths", "Day / night preview (N)", "Done (G)", "Copy (C): drag over pieces", "Paste (V)"]  # i18n

var _route_key: String = ""  # (D1006: the ghost's path to the road, kept while it stays on its cell)
var _route_cache: Array[Vector2i] = []
var play: GamePlay
var hud: GameHud
var game: GameState
var active: bool = false
var blueprint: bool = false
var overlay: bool = false  # (polish-04 #2: the cell overlay never shows by itself: the grid is gone from build mode)
var category: int = 0
var selected: BuildPieceData = null    # the piece being placed
var moving: String = ""                # the uid being moved
var turn: int = 0
## D252: a decoration's turn past its quarter (degrees, 0–89), kept per piece in game.rotations.
var fine: float = 0.0
var _ghost_data: BuildPieceData = null
var _layer: CanvasLayer
var _reason: Label
var _reason_icon: TextureRect
var _reason_box: Control
var _ghost: Node3D
var _ghost_cells: MeshInstance3D
var _overlay_mesh: MeshInstance3D
var _green: ShaderMaterial
var _red: ShaderMaterial
var _blue: ShaderMaterial
var _mouse := Vector2(-1, -1)
var _cell := Vector2i(-999, -999)
var _painting: bool = false
var _undo: Array = []
var _redo: Array = []
var _night_preview: bool = false
## Copy and paste (game-flow 10.3): C, then drag a rectangle to copy what lies inside; V pastes the group.
var copying: bool = false
var pasting: bool = false
var clipboard: Array = []          # [{id, dx, dz, turn}] relative to the rectangle's first corner
var _copy_from := Vector2i(-1, -1)
var _red_glow: ShaderMaterial
## Polish-03: the session (cart, undo/redo), the pieces set down from the cart (unpaid blueprints), the piece the pill
## is over, and sales and removals that happen on Done.
var session := BuildSession.new()
var _cart_uids: Array[String] = []
var chosen: String = ""
var _later: Array = []  # [{kind: "sell" | "destroy", uid, alive}]


func market() -> MarketBase:
	return play.place() as MarketBase


func _ready() -> void:
	_green = _tint(Color(0.45, 1.0, 0.55, 0.38))
	_red = _tint(Color(1.0, 0.35, 0.3, 0.42))
	_blue = _tint(Color(0.5, 0.75, 1.0, 0.38))
	_red_glow = ShaderMaterial.new()
	_red_glow.shader = load("res://src/features/economy/hover_glow.gdshader") as Shader
	_red_glow.set_shader_parameter(&"glow", Color(1.0, 0.3, 0.25, 1.0))
	_build_ui()


static func _tint(c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = MarketWorld.GHOST_SHADER
	m.shader = sh
	m.set_shader_parameter(&"tint", c)
	return m


# --- the interface (the owner, 8 Dec: less on the screen, the list as a window) ----------------------------------------
# A slim bar at the bottom (Pieces, Move, Store, Undo, Redo, More, Done); the catalogue is a window with the categories
# as tabs; "More" holds blueprints, copy and paste, the overlay and the night preview; while placing, a small chip
# says what is in hand and how to place it.

const CARD: Vector2 = Vector2(150, 156)  # (polish-02 #43: bigger pictures, four to a row)
var _bar: BuildBar
var _more: UiPanel
var _catalogue: Control
var _grid: GridContainer
var _tabs: Array[Button] = []
var _chip: UiPanel
var _chip_icon: TextureRect
var _chip_name: Label
var _chip_hint: Label
var _chip_draws: HBoxContainer
var _chip_for: String = ""
var _more_rows: Dictionary = {}   # id -> Button (their words change: on / off, the blueprints' cost)


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 16
	add_child(_layer)
	# polish-02 #4: the farm's bar (Place on the left; Cancel and Done on the right), with the market's few extra tools
	_bar = BuildBar.make()  # (polish-03: the bar every place shares)
	_bar.place_pressed.connect(open_catalogue)
	_bar.undo_pressed.connect(func() -> void: session.undo())
	_bar.redo_pressed.connect(func() -> void: session.redo())
	_bar.discard_pressed.connect(ask_discard)
	_bar.done_pressed.connect(ask_done)
	_bar.drop_pressed.connect(_cancel)
	_bar.action_pressed.connect(_on_action)
	_bar.save_pressed.connect(save_now)
	_bar.buy_more_pressed.connect(_buy_one_more)
	_bar.current_pressed.connect(_take_another)
	_bar.remove_placed.connect(_remove_placed)
	_bar.bind(session)
	_bar.show_coins(game)
	_layer.add_child(_bar)
	# More tools: a small list over the bar's right end
	_more = UiPanel.make(&"small", Vector4(10, 8, 10, 8))
	_more.anchor_left = 1.0
	_more.anchor_right = 1.0
	_more.anchor_top = 1.0
	_more.anchor_bottom = 1.0
	_more.offset_right = -24
	_more.offset_bottom = -110
	_more.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_more.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_layer.add_child(_more)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 2)
	_more.add_child(col)
	for t: Array in [["store_piece", func() -> void: _store_hovered()], ["coin", func() -> void: _sell_hovered()],
			["blueprint", func() -> void: _toggle_blueprint()], ["build", func() -> void: _build_blueprints()],
			["copy", func() -> void: _start_copy()], ["paste", func() -> void: _start_paste()],
			["daynight", func() -> void: _toggle_night()],
			["category_decor", func() -> void: play.open_sets()]]:
		var b := Button.new()
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.icon = Icons.line_texture(String(t[0]))
		b.expand_icon = false
		b.add_theme_constant_override(&"icon_max_width", 22)
		b.add_theme_font_size_override(&"font_size", UiStyle.text_size(10))
		b.add_theme_color_override(&"font_color", UiPanel.TEXT)
		b.add_theme_color_override(&"font_hover_color", Color("ffd27a"))
		b.add_theme_color_override(&"icon_normal_color", UiPanel.TEXT)
		b.add_theme_color_override(&"icon_hover_color", Color("ffd27a"))
		var act: Callable = t[1]
		b.pressed.connect(func() -> void:
			_more.visible = false
			act.call())
		col.add_child(b)
		_more_rows[String(t[0])] = b
	_more.visible = false
	# what is in hand while placing
	_chip = UiPanel.make(&"tag", Vector4(10, 5, 8, 5))
	_bottom_centre(_chip, -100)
	_layer.add_child(_chip)
	var chip_row := HBoxContainer.new()
	chip_row.add_theme_constant_override(&"separation", 8)
	_chip.add_child(chip_row)
	_chip_icon = TextureRect.new()
	_chip_icon.custom_minimum_size = Vector2(34, 34)
	_chip_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chip_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chip_row.add_child(_chip_icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	chip_row.add_child(words)
	_chip_name = UiStyle.label("", 11, UiPanel.TEXT)
	_chip_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_child(_chip_name)
	_chip_hint = UiStyle.label("", 8, Color(UiPanel.TEXT, 0.65))
	_chip_hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_child(_chip_hint)
	_chip_draws = HBoxContainer.new()  # (who it draws: their faces with ↑, D91)
	_chip_draws.add_theme_constant_override(&"separation", 3)
	words.add_child(_chip_draws)
	var drop: Button = Icons.round_button("close", tr("Put it back (Esc)"), 28.0)
	drop.pressed.connect(func() -> void: _cancel())
	chip_row.add_child(drop)
	_chip.visible = false
	# why a piece can't stand there, next to the mouse
	var tag: UiPanel = UiPanel.make(&"tag", Vector4(8, 4, 10, 4))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(tag)
	var reason_row := HBoxContainer.new()
	reason_row.add_theme_constant_override(&"separation", 4)
	tag.add_child(reason_row)
	_reason_icon = Icons.line("close", 20.0, &"alert")
	reason_row.add_child(_reason_icon)
	_reason = UiStyle.label("", 9, Color("ffd2c4"))
	reason_row.add_child(_reason)
	_reason_box = tag
	tag.visible = false
	_build_catalogue()
	_layer.visible = false


static func _bottom_centre(c: Control, bottom: float) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN
	c.offset_bottom = bottom


## The catalogue window: the categories as tabs on the left, the pieces as cards (full art, name, price or how many
## are stored, the level that unlocks it). Choosing a piece closes the window and puts it in hand.
func _build_catalogue() -> void:
	var window_layer := CanvasLayer.new()
	window_layer.layer = 35  # (over the HUD and the place switch; under the cards: level up, the day's record)
	add_child(window_layer)
	_catalogue = Control.new()
	_catalogue.set_anchors_preset(Control.PRESET_FULL_RECT)
	window_layer.add_child(_catalogue)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.08, 0.3)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			close_catalogue())
	_catalogue.add_child(shade)
	var sheet: UiPanel = UiPanel.make(&"sheet", Vector4(20, 16, 20, 18))
	sheet.anchor_left = 0.5
	sheet.anchor_right = 0.5
	sheet.anchor_top = 0.5
	sheet.anchor_bottom = 0.5
	sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	sheet.offset_top = 10  # (a little under the middle: the top bar stays readable)
	sheet.offset_bottom = 10
	_catalogue.add_child(sheet)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	sheet.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var title: Label = UiStyle.title(tr("Build"), 16)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var x: Button = Icons.round_button("close", tr("Close (Esc)"), 30.0)
	x.pressed.connect(close_catalogue)
	head.add_child(x)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 14)
	col.add_child(body)
	var tabs := VBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 2)
	body.add_child(tabs)
	for i: int in CATEGORIES.size():
		var b := Button.new()
		b.flat = true
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = tr(String(CATEGORIES[i][0]))
		b.icon = Icons.line_texture(String(CATEGORIES[i][1]))
		b.add_theme_constant_override(&"icon_max_width", 22)
		b.add_theme_constant_override(&"h_separation", 8)
		b.add_theme_font_size_override(&"font_size", UiStyle.text_size(9))
		b.add_theme_color_override(&"font_color", UiPanel.TEXT)
		b.add_theme_color_override(&"font_pressed_color", Color("ffd27a"))
		b.add_theme_color_override(&"font_hover_color", Color("ffe6b0"))
		b.add_theme_color_override(&"icon_normal_color", UiPanel.TEXT)
		b.add_theme_color_override(&"icon_pressed_color", Color("ffd27a"))
		b.custom_minimum_size = Vector2(140, 26)
		var index: int = i
		b.pressed.connect(func() -> void: _choose_category(index))
		tabs.add_child(b)
		_tabs.append(b)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(CARD.x * 4 + 44, CARD.y * 2.4)
	body.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override(&"h_separation", 8)
	_grid.add_theme_constant_override(&"v_separation", 8)
	scroll.add_child(_grid)
	_catalogue.visible = false


## Polish-03 #5: Place…: the pieces the player has (and what the session's cart holds), and the Shop button.
func open_catalogue(highlight: String = "") -> void:
	hud.close_popups()
	_more.visible = false
	_cancel()
	_choose("")
	if not active:
		toggle()
	BuildShop.open_place(play, session, tr("Place"), _owned_entries, func(e: Dictionary) -> void: _select(e.piece), shop_sections(), _place_tab,
		Callable(), highlight)  # (D792, D977: the one asked for, blinking, scrolled to)
	_place_tab = 0


var _place_tab: int = 0  # (the tab Place… opens on: 0 Owned, then the shop's sections)


func close_catalogue() -> void:
	_catalogue.visible = false
	if catalogue_open():
		play.close_window()


func catalogue_open() -> bool:
	return play._window != null and is_instance_valid(play._window) and not play._window.is_queued_for_deletion()


## What the player has to place: the inventory, plus the cart, less what was set down from it.
func _owned_entries() -> Array:
	var out: Array = []
	for d: BuildPieceData in MarketGrid.all_pieces():
		if d.fixed:
			continue
		var key: String = "piece:" + String(d.id)
		var have: int = int(game.build_inventory.get(String(d.id), 0))
		if have > 0 or session.left(key, 0) > 0:
			var e: Dictionary = _entry(d)
			e.owned = have
			out.append(e)
	return out


func _entry(d: BuildPieceData) -> Dictionary:
	var water_closed: bool = not d.needs_water.is_empty() and not game.waters_open.has(d.needs_water)
	var built: int = 0  # (D747, the owner: "a shop's card should say how many the player has": the placed ones too)
	for p: Variant in game.market_pieces:
		if String((p as Dictionary).get("id", "")) == String(d.id) and not bool((p as Dictionary).get("bp", false)):
			built += 1
	return {"key": "piece:" + String(d.id), "name": tr(d.display_name), "icon": _art_id(d), "price": d.cost, "built": built,
		"unlock": d.unlock_level if not water_closed else 999, "owned": int(game.build_inventory.get(String(d.id), 0)),
		"piece": d, "note": tr("Needs: %s") % tr(String(GamePlay.WATER_NAMES.get(d.needs_water, d.needs_water))) if water_closed else "",
		"blocked": _shop_block_words(String(d.id))}


## D778: why another of this shop can't be bought yet, in words ("" when it can).
func _shop_block_words(piece_id: String) -> String:
	match MarketRules.shop_copy_block(game, piece_id):
		&"waiting":
			return tr("Place the one you have first")
		&"upgrade":
			return tr("Upgrade it fully first")
	return ""


## The shop's sections: the market's categories (paths, water edge, bridges, stalls…).
func shop_sections() -> Array:
	var out: Array = []
	for c: Array in CATEGORIES:
		var cats: Array = c[2]
		if cats.is_empty() or cats.has(-1):
			continue
		var list: Array[BuildPieceData] = MarketGrid.all_pieces().filter(func(d: BuildPieceData) -> bool:
			return cats.has(d.category) and not d.fixed and not d.tags.has("gift"))  # (D422: a customer's gift is never sold)
		list.sort_custom(func(a: BuildPieceData, b: BuildPieceData) -> bool:
			return a.unlock_level < b.unlock_level or (a.unlock_level == b.unlock_level and a.cost < b.cost))
		var entries: Array = []
		for d: BuildPieceData in list:
			var e: Dictionary = _entry(d)
			if cats.size() > 1:  # (D725: Shops: each card's kind, for the filter)
				e["group"] = tr(String({BuildPieceData.Category.STALL: "Stalls", BuildPieceData.Category.STORE: "Stores",
					BuildPieceData.Category.RESTAURANT: "Restaurants"}.get(d.category, "Shops")))
			entries.append(e)
		out.append([String(c[1]), tr(String(c[0])), entries])
	return out


## The shop while building: Place… on the shop's section `first` (paid at once, into Owned).
func open_shop(first: int = 0) -> void:
	_place_tab = first + 1
	open_catalogue()


## Polish-03 #10: the market's shop outside build mode: what is bought waits in the inventory.
## D753 (the owner: "it opens the shop but the card doesn't blink": a bathhouse is in Services, not Shops): the
## market shop's section (as shop_sections numbers them) that sells this kind of piece.
static func section_of(category: int) -> int:
	var k: int = 0
	for c: Array in CATEGORIES:
		var cats: Array = c[2]
		if cats.is_empty() or cats.has(-1):
			continue
		if cats.has(category):
			return k
		k += 1
	return 3


## D969 (the owner: "a task's button like this should open the shop in build mode"): Place… on that shop section, in
## build mode (bought, it waits in Owned, placed at once), the card blinking, the filter chosen.
func open_build_shop(first: int = 0, highlight: String = "", group: String = "") -> void:
	_place_tab = first + 1
	open_catalogue(highlight)
	if not group.is_empty() and play._window != null and is_instance_valid(play._window):
		play._window.set_meta(StringName("group_filter_%d" % (first + 1)), group)
		play._window.show_tab(play._window.tab)


func open_shop_direct(first: int = 0, highlight: String = "", group: String = "") -> void:
	BuildShop.open_shop(play, tr("Market shop"), shop_sections(), first, highlight, group)


## D803: the Shops section's filter name for a piece category ("" when the section has no filter).
static func group_of(category: int) -> String:
	return GameLanguage.t(String({BuildPieceData.Category.STALL: "Stalls", BuildPieceData.Category.STORE: "Stores",
		BuildPieceData.Category.RESTAURANT: "Restaurants"}.get(category, "")))


func _toggle_more() -> void:
	pass  # (polish-03 #7: the bar is Undo, Redo, Discard, Done; the extra tools are gone from it)


func _refresh_more() -> void:
	var n: int = 0
	var cost: int = 0
	for p: Variant in game.market_pieces:
		if bool(p.get("bp", false)):
			n += 1
			cost += MarketGrid.piece_data(StringName(p.id)).cost
	(_more_rows["blueprint"] as Button).text = tr("Blueprint mode (B): plan for free, build later") + ("  ✓" if blueprint else "")
	(_more_rows["build"] as Button).text = tr("Build all blueprints") + (Money.t(" · %d銭") % cost if n > 0 else "")
	(_more_rows["build"] as Button).disabled = n == 0
	(_more_rows["copy"] as Button).text = tr("Copy (C): drag over pieces")
	(_more_rows["paste"] as Button).text = tr("Paste (V)")
	(_more_rows["paste"] as Button).disabled = clipboard.is_empty()
	(_more_rows["daynight"] as Button).text = tr("Day / night preview (N)") + ("  ✓" if _night_preview else "")
	(_more_rows["category_decor"] as Button).text = tr("Decoration sets")


func _choose_category(i: int) -> void:
	category = i
	selected = null
	_clear_ghost()
	open_shop(maxi(0, i - 1))  # (polish-03: the categories are the shop's sections; "You have" is Place…)

## The chosen category's pieces as cards.
func _fill_palette() -> void:
	for c: Node in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	for k: int in _tabs.size():
		_tabs[k].button_pressed = k == category
	var cat: Array = CATEGORIES[category][2]
	var list: Array[BuildPieceData] = MarketGrid.all_pieces().filter(func(d: BuildPieceData) -> bool:
		if cat.has(-1):
			return not d.fixed and int(game.build_inventory.get(String(d.id), 0)) > 0
		return cat.has(d.category) and not d.fixed and not d.tags.has("gift"))
	list.sort_custom(func(a: BuildPieceData, b: BuildPieceData) -> bool:
		return a.unlock_level < b.unlock_level or (a.unlock_level == b.unlock_level and a.cost < b.cost))
	for d: BuildPieceData in list:
		_grid.add_child(_card(d))
	if list.is_empty() and cat.has(-1):
		var none: Label = UiStyle.label(tr("Nothing in storage yet: pick a category to buy."), 11, Color(UiPanel.TEXT, 0.7))
		_grid.add_child(none)


func _art(d: BuildPieceData) -> Texture2D:
	# (polish-02 #28: its own picture first, then a shared one)
	var art_id: String = "catalog_" + String(d.id).trim_prefix("decor_") if Icons.get_icon("catalog_" + String(d.id).trim_prefix("decor_")) != null else d.icon
	var tex: Texture2D = Icons.get_icon(art_id)
	if tex == null:
		tex = Icons.line_texture(art_id)
	if tex == null:
		tex = Icons.get_icon("catalog_" + String(d.id).replace("_path", "").replace("dirt", "tile_dirt_a"))
	if tex == null:  # (no picture of its own: its category's line icon)
		for c: Array in CATEGORIES:
			if (c[2] as Array).has(d.category):
				tex = Icons.line_texture(String(c[1]))
	return tex


func _card(d: BuildPieceData) -> Button:
	var have: int = int(game.build_inventory.get(String(d.id), 0))
	var water_closed: bool = not d.needs_water.is_empty() and not game.waters_open.has(d.needs_water)
	var locked: bool = d.unlock_level > game.level or water_closed
	var b := Button.new()
	b.custom_minimum_size = CARD
	b.tooltip_text = "%s · %s" % [tr(d.display_name), _size_text(d)]
	b.disabled = locked
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.1, 0.1, 0.2, 0.55 if state != "hover" else 0.8)
		box.border_color = Color(1.0, 0.8, 0.45, 0.85 if state == "hover" else 0.25)
		box.set_border_width_all(2 if state == "hover" else 1)
		box.set_corner_radius_all(12)
		box.draw_center = state != "focus"
		b.add_theme_stylebox_override(state, box)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_top = 6
	col.offset_bottom = -6
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var pic := TextureRect.new()
	pic.texture = _art(d)
	pic.custom_minimum_size = Vector2(0, 88)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if locked:
		pic.modulate = Color(1, 1, 1, 0.35)
	col.add_child(pic)
	var name_label: Label = UiStyle.label(tr(d.display_name), 9, UiPanel.TEXT)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.custom_minimum_size = Vector2(CARD.x - 12, 0)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name_label)
	var price: String = (tr("Level %d") % d.unlock_level) if d.unlock_level > game.level else ((tr("Stored: %d") % have) if have > 0 else (Money.t("%d銭") % d.cost))
	if water_closed:
		price = tr("Needs: %s") % tr(String(GamePlay.WATER_NAMES.get(d.needs_water, d.needs_water)))
	var price_label: Label = UiStyle.label(price, 9, Color("ffd27a") if not locked else Color(UiPanel.TEXT, 0.5))
	price_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(price_label)
	var piece: BuildPieceData = d
	b.pressed.connect(func() -> void: _select(piece))
	var info := Button.new()  # (polish-02 #41: every piece's details, with its model turning: #42)
	info.text = "i"
	info.tooltip_text = tr("Details")
	info.focus_mode = Control.FOCUS_NONE
	info.custom_minimum_size = Vector2(24, 24)
	info.add_theme_font_override(&"font", UiStyle.TITLE_FONT)
	info.add_theme_font_size_override(&"font_size", UiStyle.text_size(11))
	var dot := StyleBoxFlat.new()
	dot.bg_color = Color(0.12, 0.13, 0.25, 0.9)
	dot.border_color = Color(1.0, 0.82, 0.48, 0.8)
	dot.set_border_width_all(1)
	dot.set_corner_radius_all(12)
	for st: String in ["normal", "hover", "pressed"]:
		info.add_theme_stylebox_override(st, dot)
	info.position = Vector2(CARD.x - 30, 6)
	info.z_index = 2
	info.pressed.connect(func() -> void: play.open_info("build:" + String(piece.id)))
	b.add_child(info)
	return b


## The picture id a piece's card shows (for its details card).
static func _art_id(d: BuildPieceData) -> String:
	for id: String in ["catalog_" + String(d.id).trim_prefix("decor_"), d.icon]:
		if not id.is_empty() and Icons.get_icon(id) != null:
			return id
	return "build"


## The customers a decoration draws (its tags, their likes): up to five faces (silhouettes until met) and the tags.
func _show_draws(d: BuildPieceData) -> void:
	if _chip_for == String(d.id):
		return
	_chip_for = String(d.id)
	for c: Node in _chip_draws.get_children():
		c.queue_free()
	if d.tags.is_empty():
		return
	var words: PackedStringArray = []
	for t: String in d.tags:
		words.append(Attraction.tag_name(t))
	var l: Label = UiStyle.label(", ".join(words) + "  ↑", 8, Color("ffd27a"))
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_chip_draws.add_child(l)
	var m: MarketBase = market()
	if m == null or m.visitors == null:
		return
	for pr: CustomerProfile in Attraction.drawn_by(d.tags, m.visitors.profiles).slice(0, 5):
		var face := TextureRect.new()
		var pic := "res://assets/textures/portraits/%s.png" % String(pr.id)
		face.texture = load(pic) as Texture2D if ResourceLoader.exists(pic) else null
		face.custom_minimum_size = Vector2(22, 22)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.modulate = Color.WHITE if game.met.has(String(pr.id)) else Color(0.1, 0.1, 0.15, 0.9)
		face.tooltip_text = tr(pr.character.display_name) if game.met.has(String(pr.id)) else "?"
		_chip_draws.add_child(face)


func _show_chip(icon_id: String, text: String, hint: String, tex: Texture2D = null) -> void:
	_chip_icon.texture = tex if tex != null else Icons.line_texture(icon_id)
	_chip_name.text = text
	_chip_hint.text = hint
	_chip.visible = true


func _update_chip() -> void:
	if CATEGORIES[category][2].is_empty() and selected == null and moving == "":
		return
	var d: BuildPieceData = _held_data()
	if copying:
		_show_chip("copy", tr("Copy"), tr("Drag over the pieces to copy · Esc cancel"))
	elif pasting:
		_show_chip("paste", tr("Paste") + " (%d)" % clipboard.size(), tr("Click to paste · Esc cancel"))
	elif d != null and moving == "":  # (polish-04 #14: the thing in hand beside Place…, and Buy one more)
		_chip.visible = false
		var have: int = int(game.build_inventory.get(String(d.id), 0)) + session.left("piece:" + String(d.id), 0)
		_bar.show_current(_art(d), "%s  ×%d" % [tr(d.display_name), have], d.unlock_level <= game.level, d.cost)
	else:
		_chip.visible = false
		_bar.show_current(null)


static func _size_text(d: BuildPieceData) -> String:
	return "%d×%d" % [d.size.x, d.size.y]


func _select(d: BuildPieceData) -> void:
	close_catalogue()
	moving = ""
	selected = d
	_last = d
	_make_ghost(d, false)
	if _ghost != null:
		_ghost.scale = Vector3.ONE * _ghost_scale() * _new_size  # (D572: the size chosen for what is placed next)
	_update_chip()
	_update_keys_hint()  # (D572: the keys while placing too)


## D572: the size the next new piece is placed at (+ and − while placing).
var _new_size: float = 1.0


## The piece last taken in hand: after it is set down the hand lets go (the owner, 12 Dec: the piece still in hand
## over the one just placed looked like a copy of it); the bar keeps it beside Place… to take another or buy one more.
var _last: BuildPieceData = null


func _show_last() -> void:
	if _last == null or not active:
		_bar.show_current(null)
		return
	var have: int = int(game.build_inventory.get(String(_last.id), 0))
	_bar.show_current(_art(_last), "%s  ×%d" % [tr(_last.display_name), have], _last.unlock_level <= game.level, _last.cost)


## The bar's picture of the last piece clicked: another one in hand (when one is left).
func _take_another() -> void:
	if _last == null or not active or selected != null:
		return
	if int(game.build_inventory.get(String(_last.id), 0)) <= 0:
		hud.toast(tr("None left: buy one more, or buy more in Place…"))
		return
	_choose("")
	_select(_last)


# --- turning on and off ----------------------------------------------------------------------------------------------

## On: build mode opens (Place… first). Off (scripts): Done without asking, nothing in the cart bought.
func toggle() -> void:
	var m: MarketBase = market()
	if m == null or m.world == null:
		return
	if active:
		finish(true, false)
		return
	active = true
	_homes_before = _home_uids()  # (D522: the homes there were before this build)
	_layer.visible = true
	hud.overlay_open = true  # (the goals step aside while building)
	hud.close_popups()
	session.clear()
	_cart_uids.clear()
	_later.clear()
	_undo.clear()
	_redo.clear()
	_set_dock(false)
	_show_overlay(false)  # (polish-03 #9: no grid while building)
	if CATEGORIES[category][2].is_empty():
		category = 0
	if game.tutorial_active and game.tutorial_step == 0:  # (the tutorial: the vegetable stall, ready to place)
		_select(MarketGrid.piece_data(&"vegetable_stall"))
	# (the owner, 12 Dec: "clicking Build only shows that build mode is on, like the farm": Place… opens the window)


## Polish-03 #7: Done: "Keep your changes?", or the cart's list to pay for (or not).
func ask_done() -> void:
	_cancel()
	_choose("")
	if _untouched():  # (D452, the owner 13 Dec: "Done / Discard in build mode with nothing done: no asking")
		finish(true, false)
		return
	BuildBar.ask_done(hud, session, game.coins, func(choice: String) -> void:
		if choice in ["keep", "pay", "skip"]:
			finish(true, choice == "pay"))


func ask_discard() -> void:
	_cancel()
	_choose("")
	if _untouched():
		finish(false, false)
		return
	BuildBar.ask_discard(hud, session, func(choice: String) -> void:
		if choice == "discard":
			finish(false, false))


## D452: nothing placed, moved, sold or put in the cart this session.
func _untouched() -> bool:
	return not session.can_undo() and session.cart.is_empty() and _later.is_empty()


## Polish-04 #13: Save: the cart paid (each was chosen with its quantity) and its blueprints built, what was sold or
## destroyed done; build mode stays open, a new session begins, the piece in hand stays in hand.
func save_now() -> void:
	if not active:
		return
	var again: BuildPieceData = selected
	_cancel()
	_choose("")
	close_catalogue()
	if not session.cart.is_empty():
		var r: BackendResult = await play.ask(&"pay_build_cart", {"items": session.cart_items(), "confirmed": true})
		if not r.accepted:
			hud.toast(tr("Not enough coins for what is in the cart."))
			return
		play._sound(&"coin")
		for uid: String in _cart_uids:
			var b: BackendResult = await Backend.submit(BackendRequest.new(&"build_blueprint", {"uid": uid}))
			if not b.accepted:
				await Backend.submit(BackendRequest.new(&"undo_place", {"uid": uid}))
	for op: Dictionary in _later:
		if bool(op.alive):
			var r2: BackendResult = await play.ask(&"sell_piece" if String(op.kind) == "sell" else &"destroy_piece", {"uid": String(op.uid)})
			if r2.accepted and String(op.kind) == "sell":
				play._sound(&"coin")
	session.clear()
	_cart_uids.clear()
	_later.clear()
	_undo.clear()
	_redo.clear()
	_after_change()
	game.save_game()
	hud.toast(tr("Saved."))
	if again != null and int(game.build_inventory.get(String(again.id), 0)) > 0:
		_select(again)


## Polish-04 #14: one more of the piece in hand (or the last one placed), paid at once (the owner, 12 Dec: no cart);
## then it is in hand.
func _buy_one_more() -> void:
	var d: BuildPieceData = selected if selected != null else _last
	if d == null or d.unlock_level > game.level:
		return
	var r: BackendResult = await play.ask(&"pay_build_cart", {"items": [{"key": "piece:" + String(d.id), "qty": 1}], "confirmed": true})
	if not r.accepted:
		return
	play._sound(&"coin")
	if selected == null:
		_choose("")
		_select(d)
	else:
		_update_chip()


## Polish-04 #10: the pieces set down this session that still stand: uid -> their top on the screen.
func _session_spots() -> Dictionary:
	var out: Dictionary = {}
	var m: MarketBase = market()
	if m == null or m.world == null:
		return out
	for a: Dictionary in _undo:
		if String(a.get("do", "")) == "place" and m.world.grid.pieces.has(String(a.uid)):
			out[String(a.uid)] = _screen_top(String(a.uid))
	return out


## Polish-04 #10: a piece set down this session taken away again (its own goes back to the inventory; one from the
## cart is no longer bought).
func _remove_placed(uid: String) -> void:
	var rec: Dictionary = {}
	for a: Dictionary in _undo:
		if String(a.get("do", "")) == "place" and String(a.uid) == uid:
			rec = a
	if rec.is_empty():
		return
	var r: BackendResult = await play.ask(&"undo_place", {"uid": uid})
	if not r.accepted:
		return
	_undo.erase(rec)
	if bool(rec.get("cart", false)):
		session.give_back("piece:" + String(rec.id))
		_cart_uids.erase(uid)
	_after_change()
	play._sound(&"pop")


## Done (`keep`; `pay`: the cart bought first, in one request, and its blueprints built) or Discard.
func finish(keep: bool, pay: bool) -> void:
	_cancel()
	_choose("")
	close_catalogue()
	if keep and pay and not session.cart.is_empty():
		var r: BackendResult = await play.ask(&"pay_build_cart", {"items": session.cart_items()})
		if not r.accepted:
			hud.toast(tr("Not enough coins for what is in the cart."))
			return
		play._sound(&"coin")
		for uid: String in _cart_uids:
			var b: BackendResult = await Backend.submit(BackendRequest.new(&"build_blueprint", {"uid": uid}))
			if not b.accepted:  # (it can't stand there now: it waits in the inventory, paid)
				await Backend.submit(BackendRequest.new(&"undo_place", {"uid": uid}))
	elif keep:  # (nothing bought: the cart's pieces go)
		for uid: String in _cart_uids:
			await Backend.submit(BackendRequest.new(&"undo_place", {"uid": uid}))
	if keep:
		for op: Dictionary in _later:
			if bool(op.alive):
				var r2: BackendResult = await play.ask(&"sell_piece" if String(op.kind) == "sell" else &"destroy_piece", {"uid": String(op.uid)})
				if r2.accepted and String(op.kind) == "sell":
					play._sound(&"coin")
	else:
		await session.undo_all()
		for uid: String in _cart_uids:  # (whatever undo left behind)
			await Backend.submit(BackendRequest.new(&"undo_place", {"uid": uid}))
	session.clear()
	_cart_uids.clear()
	_later.clear()
	_undo.clear()
	_redo.clear()
	active = false
	_layer.visible = false
	_more.visible = false
	_chip.visible = false
	_bar.clear_session_xs()
	_last = null
	_bar.show_current(null)
	_show_overlay(false)
	if _night_preview:
		_toggle_night()
	_set_dock(true)
	if not play._overlay_busy:
		hud.overlay_open = false
	_after_change()
	game.save_game()
	if keep:  # (D522, the owner: "a home built and Done: a resident moves in at once, waves at its door, walks in")
		var fresh: Array[String] = []
		for uid: String in _home_uids():
			if not _homes_before.has(uid):
				fresh.append(uid)
		if not fresh.is_empty():
			play.welcome_residents(market(), fresh)


## D522: the homes standing in the market now (their uids).
var _homes_before: Array[String] = []


func _home_uids() -> Array[String]:
	var out: Array[String] = []
	for p: Variant in game.market_pieces:
		if bool((p as Dictionary).get("bp", false)):
			continue
		var d: BuildPieceData = MarketGrid.piece_data(StringName(String((p as Dictionary).get("id", ""))))
		if d != null and d.category == BuildPieceData.Category.HOME:
			out.append(String((p as Dictionary).uid))
	return out


## Polish-02 #4 → polish-03 #7: Discard without asking (scripts).
func cancel_session() -> void:
	await finish(false, false)


func _set_dock(on: bool) -> void:
	if market() != null:
		market().set_people_shown(on)  # (the owner, 12 Dec: no NPC while building)
	hud.set_build_mode(not on)  # (polish-03 #4: only the build bar while building)
	hud.set_dock_visible(on)
	if play.places != null and play.places.switch_ui != null:
		play.places.switch_ui.visible = on and not hud.hidden_ui


## A step done (a request): kept for Undo, mirrored in the session (the bar's Undo / Redo).
func _record(a: Dictionary) -> void:
	_undo.append(a)
	_redo.clear()
	session.push(func() -> void: await undo(), func() -> void: await redo())


## Polish-03 #8: the placed piece the pill is over ("" none).
func _choose(uid: String) -> void:
	chosen = uid
	if _bar == null:
		return
	if uid.is_empty():
		_bar.hide_pill()
		if _chosen_patch != null and is_instance_valid(_chosen_patch):
			_chosen_patch.visible = false
		_update_keys_hint()
		return
	var acts: Array = ["x", "move", "size", "sell", "store"]  # (polish-04 #11; D570: its size)
	if _on_water(uid):
		acts.insert(3, "water")  # (D570: on the water or under it)
	_bar.show_pill(_screen_top(uid), acts)
	_update_keys_hint()


## D570: whether a piece stands over water (its middle cell).
func _on_water(uid: String) -> bool:
	var m: MarketBase = market()
	var p: Dictionary = m.world.grid.pieces.get(uid, {}) if m != null and m.world != null else {}
	if p.is_empty():
		return false
	var d: BuildPieceData = p.data
	var cells: Array[Vector2i] = d.footprint(p.at, p.turn)
	return not cells.is_empty() and m.world.grid.kind(cells[cells.size() / 2]) in ["shallow", "deep"]


func _screen_top(uid: String) -> Vector2:
	var m: MarketBase = market()
	var n: Node3D = m.world.nodes.get(uid) as Node3D if m != null and m.world != null else null
	var cam: Camera3D = get_viewport().get_camera_3d()
	if n == null or cam == null:
		return Vector2.INF
	var top: Vector3 = n.global_position + Vector3(0, maxf(PlaceBase._size_of(n).y, 0.6) + 0.2, 0)
	return Vector2.INF if cam.is_position_behind(top) else cam.unproject_position(top)


## D572: picks a placed piece up to move it (the Move button, R on a chosen one, or dragging it): its ghost follows the
## mouse; Sell and Put back over it, nothing else.
func _start_move(uid: String) -> void:
	var m: MarketBase = market()
	var p: Dictionary = m.world.grid.pieces.get(uid, {}) if m != null and m.world != null else {}
	if p.is_empty():
		return
	_choose("")
	moving = uid
	turn = int(p.turn)
	fine = float(game.rotations.get(uid, 0.0))
	# (the owner, 12 Dec: a level 2 stall moved looked like level 1: the ghost is its own level's model)
	_make_ghost(p.data, true, game.building_level(&"market", StringName(uid), 1) - 1)
	if _ghost != null:
		_ghost.scale = Vector3.ONE * _ghost_scale() * float(MarketRules.find_piece(game, uid).get("size", 1.0))
	var n: Node3D = m.world.nodes.get(uid) as Node3D
	if n != null:
		n.visible = false
	_bar.show_pill(_ghost_top(), ["sell", "store"])
	_move_pill = true
	_update_keys_hint()


var _move_pill: bool = false


## D572 (the owner: "tell the player R to turn, Shift+R to turn back, which key resizes; keys to sell and put back"):
## the keys, on the hint line, while a thing is chosen or in hand.
func _update_keys_hint() -> void:
	if not active:
		return
	if moving != "" or selected != null:
		hud.hint(tr("Click to place · %s turn, Shift+%s turn back · %s %s size · %s put back · %s sell · Esc stops") % [Controls.key_text(&"hibi_turn"), Controls.key_text(&"hibi_turn"), Controls.key_text(&"hibi_bigger"), Controls.key_text(&"hibi_smaller"), Controls.key_text(&"hibi_put_back"), Controls.key_text(&"hibi_sell")])  # (D615)
	elif not chosen.is_empty():
		hud.hint(tr("Drag to move · %s turn, Shift+%s turn back · %s %s size · %s put back · %s sell") % [Controls.key_text(&"hibi_turn"), Controls.key_text(&"hibi_turn"), Controls.key_text(&"hibi_bigger"), Controls.key_text(&"hibi_smaller"), Controls.key_text(&"hibi_put_back"), Controls.key_text(&"hibi_sell")])  # (D615: the player's keys)
	else:
		hud.hint("")


## D572: + or − on the chosen or moving piece: the next size up or down (through the rules).
func _resize(step: int) -> void:
	var uid: String = moving if moving != "" else chosen
	if uid.is_empty() and selected != null:  # (D572: a new piece in hand: placed at that size)
		var k: int = clampi(MarketRules.PIECE_SIZES.find(_new_size) + step, 0, MarketRules.PIECE_SIZES.size() - 1)
		_new_size = MarketRules.PIECE_SIZES[k]
		if _ghost != null:
			_ghost.scale = Vector3.ONE * _ghost_scale() * _new_size
		hud.toast("%s  ·  %d%%" % [BuildBar.SIZE_NAMES[k], roundi(_new_size * 100.0)])
		return
	if uid.is_empty():
		return
	var entry: Dictionary = MarketRules.find_piece(game, uid)
	var i: int = MarketRules.PIECE_SIZES.find(float(entry.get("size", 1.0)))
	var j: int = clampi((i if i >= 0 else 2) + step, 0, MarketRules.PIECE_SIZES.size() - 1)
	if j == i:
		return
	var r: BackendResult = await play.ask(&"set_piece_look", {"uid": uid, "size": MarketRules.PIECE_SIZES[j]})
	if r.accepted:
		if moving == uid and _ghost != null:
			_ghost.scale = Vector3.ONE * _ghost_scale() * MarketRules.PIECE_SIZES[j]
		else:
			market().world.sync()
		hud.toast("%s  ·  %d%%" % [BuildBar.SIZE_NAMES[j], roundi(MarketRules.PIECE_SIZES[j] * 100.0)])


func _on_action(id: String) -> void:
	var uid: String = chosen
	if uid.is_empty() and moving != "" and id in ["sell", "store"]:  # (D572: from the pill over a piece being moved)
		uid = moving
		if id == "sell":
			_cancel()
	_choose("")
	if uid.is_empty():
		return
	var m: MarketBase = market()
	var p: Dictionary = m.world.grid.pieces.get(uid, {})
	if p.is_empty():
		return
	match id:
		"x":
			pass  # (polish-04 #11: just let go of the choice)
		"size":  # (D570: the player's size for it)
			var entry: Dictionary = MarketRules.find_piece(game, uid)
			BuildBar.pick_size(float(entry.get("size", 1.0)), func(s: float) -> void:
				var r: BackendResult = await play.ask(&"set_piece_look", {"uid": uid, "size": s})
				if r.accepted:
					m.world.sync())
		"water":  # (D570: on the water, or set down under it)
			var entry2: Dictionary = MarketRules.find_piece(game, uid)
			var next: String = "top" if String(entry2.get("water", "under")) == "under" else "under"  # (D576: under by default)
			var r2: BackendResult = await play.ask(&"set_piece_look", {"uid": uid, "water": next})
			if r2.accepted:
				m.world.sync()
				hud.toast(tr("Under the water") if next == "under" else tr("On the water"))
		"move":
			_start_move(uid)
		"store":
			moving = uid
			await _store_hovered()
		"sell":  # (the owner, 12 Dec: at once, after "Sell it?")
			var sd: BuildPieceData = p.data
			var back: int = 0 if bool(p.get("bp", false)) else int(floor(sd.cost * MarketRules.RESELL_SHARE))
			BuildBar.ask_sell(hud, tr(sd.display_name), back, func() -> void:
				var r: BackendResult = await play.ask(&"sell_piece", {"uid": uid, "confirmed": true})
				if r.accepted:
					play._sound(&"coin")  # (rule 7: after the rules took it)
					_after_change())
		"destroy":  # (on Done; until then only out of sight)
			var op: Dictionary = {"kind": id, "uid": uid, "alive": true}
			var show := func(on: bool) -> void:
				var n2: Node3D = m.world.nodes.get(uid) as Node3D
				if n2 != null and is_instance_valid(n2):
					n2.visible = on
			show.call(false)
			_later.append(op)
			session.push(func() -> void:
				op.alive = false
				show.call(true), func() -> void:
				op.alive = true
				show.call(false))
			play._sound(&"pop")


# --- input --------------------------------------------------------------------------------------------------------------

## D572 (the owner: "select an object then drag it: move mode is on"): pressing on the chosen piece and dragging picks
## it up (the camera holds still meanwhile); letting go sets it down there.
var _drag_from: Vector2 = Vector2.INF
var _dragging: bool = false
const DRAG_PX: float = 8.0
## D581: where the left button went down with nothing in hand (a click chooses, a drag pans).
var _press_at: Vector2 = Vector2.INF
const CLICK_PX: float = 6.0


func _input(event: InputEvent) -> void:
	if not active or market() == null or catalogue_open():
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed and not chosen.is_empty() and moving == "" and selected == null and _uid_under(mb.position) == chosen:
			_drag_from = mb.position
		elif not mb.pressed:
			_drag_from = Vector2.INF
			if _dragging:
				_dragging = false
				_mouse = mb.position
				_camera_input(true)
				if moving != "":
					_drop()
				get_viewport().set_input_as_handled()
		return
	var mm := event as InputEventMouseMotion
	if mm != null and _drag_from != Vector2.INF and not _dragging and mm.position.distance_to(_drag_from) > DRAG_PX \
			and mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_dragging = true
		_camera_input(false)
		_start_move(chosen)


func _camera_input(on: bool) -> void:
	var m: MarketBase = market()
	if m != null and m.camera != null:
		m.camera.input_enabled = on
		if not on:
			m.camera.set("_panning", false)


func _unhandled_input(event: InputEvent) -> void:
	var m: MarketBase = market()
	if m == null:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if active and key.keycode in [KEY_ENTER, KEY_KP_ENTER] and not Controls.typing() and not ModalGate.blocking(get_viewport()):
			ask_done()  # (D782, the owner: "in build mode, Enter is Done")
			get_viewport().set_input_as_handled()
			return
		if Controls.pressed(event, &"hibi_build"):  # (D615: the player's keys)
			if active:
				ask_done()
			else:
				toggle()
			get_viewport().set_input_as_handled()
			return
		if not active:
			return
		if key.keycode == KEY_ESCAPE and (catalogue_open() or _more.visible):
			close_catalogue()
			_more.visible = false
			get_viewport().set_input_as_handled()
			return
		if catalogue_open():
			return
		if key.keycode == KEY_ESCAPE:
			if selected != null or moving != "":
				_cancel()
			elif not chosen.is_empty():
				_choose("")
			else:
				ask_discard()
		elif (key.ctrl_pressed or key.meta_pressed) and Controls.pressed(event, &"hibi_undo"):
			if key.shift_pressed:
				session.redo()
			else:
				session.undo()
		elif (key.ctrl_pressed or key.meta_pressed) and Controls.pressed(event, &"hibi_redo"):
			session.redo()
		elif Controls.pressed(event, &"hibi_toolkit"):
			open_catalogue()
		elif Controls.pressed(event, &"hibi_turn"):  # (D572: R turns, Shift+R turns back; a chosen thing is picked up to turn)
			if selected == null and moving == "" and not chosen.is_empty():
				_start_move(chosen)
			_turn(key.shift_pressed)
		elif Controls.pressed(event, &"hibi_bigger"):  # (D572: + and − step through the sizes)
			_resize(1)
		elif Controls.pressed(event, &"hibi_smaller"):
			_resize(-1)
		elif key.keycode == KEY_N:
			_toggle_night()
		elif Controls.pressed(event, &"hibi_put_back"):  # (D572: X puts it back, Delete sells it)
			if not chosen.is_empty() or moving != "":
				_on_action("store")
		elif Controls.pressed(event, &"hibi_sell"):
			if not chosen.is_empty() or moving != "":
				_on_action("sell")
		get_viewport().set_input_as_handled()
		return
	if not active:
		return
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
		if _painting and selected != null and selected.ground:
			_try_place(false)
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and copying:
		var pt: Vector3 = market().ground_point(mb.position)
		if pt != Vector3.INF:
			if mb.pressed:
				_copy_from = market().world.grid.cell_of(pt)
			elif _copy_from.x >= 0:
				_finish_copy(_copy_from, market().world.grid.cell_of(pt))
		get_viewport().set_input_as_handled()
		return
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and pasting and mb.pressed:
		_paste_here()
		get_viewport().set_input_as_handled()
		return
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		# (D581, the owner: "in build mode I can't move the view with the left button"): with nothing in hand the press
		# is left to the camera (a drag pans) and a click (a press and release in place) chooses what is there
		if selected == null and moving == "":
			if mb.pressed:
				_press_at = mb.position
			else:
				if _press_at != Vector2.INF and mb.position.distance_to(_press_at) < CLICK_PX:
					_mouse = mb.position
					_click()
					get_viewport().set_input_as_handled()
				_press_at = Vector2.INF
				_painting = false
			return
		if mb.pressed:
			_click()
		else:
			_painting = false
		get_viewport().set_input_as_handled()
	elif mb != null and mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and (selected != null or moving != ""):
		_cancel()
		get_viewport().set_input_as_handled()
	elif mb != null and mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and not chosen.is_empty():
		_choose("")  # (polish-04 #11: a right click lets go of the choice)
		get_viewport().set_input_as_handled()


func _click() -> void:
	var m: MarketBase = market()
	var point: Vector3 = m.ground_point(_mouse)
	if point == Vector3.INF:
		return
	_more.visible = false
	if CATEGORIES[category][2].is_empty() and selected == null and moving == "":  # (land)
		_buy_plot(m.world.grid.plot_at(point))
		return
	if moving != "":
		_drop()
	elif selected != null:
		_painting = selected.ground
		_try_place(true)
	else:  # (polish-03 #8: what is there, its actions over it)
		var uid: String = _uid_under(_mouse)
		if uid.is_empty():
			_choose("")
			return
		var p: Dictionary = m.world.grid.pieces.get(uid, {})
		if p.is_empty() or (p.data as BuildPieceData).fixed:
			hud.toast(tr("Part of the old town: it stays."))
			return
		_choose(uid)


## The owner, 12 Dec ("in build mode, clicking on the object counts, not its footprint"): the piece whose own model
## the mouse's ray meets first (its meshes' boxes, then their triangles: GamePlay._ray_hits). A piece painted into the
## ground (a path, the plaza) has no model: it is found by its cell, only when no model is under the mouse.
func _uid_under(at: Vector2) -> String:
	var m: MarketBase = market()
	var cam: Camera3D = get_viewport().get_camera_3d()
	if m == null or m.world == null or cam == null:
		return ""
	var gone: Dictionary = {}
	for op: Dictionary in _later:
		if bool(op.alive):
			gone[String(op.uid)] = true  # (sold or destroyed on Done: already gone from sight)
	var from: Vector3 = cam.project_ray_origin(at)
	var dir: Vector3 = cam.project_ray_normal(at)
	var best: String = ""
	var best_d: float = INF
	for uid: String in m.world.nodes:
		var n: Node3D = m.world.nodes[uid] as Node3D
		if n == null or not is_instance_valid(n) or not n.is_visible_in_tree() or gone.has(uid):
			continue
		var d: float = play._ray_hits(n, from, dir)
		if d < best_d:
			best_d = d
			best = uid
	if not best.is_empty():
		return best
	var point: Vector3 = m.ground_point(at)
	var under: String = m.world.grid.uid_at_point(point) if point != Vector3.INF else ""
	if under.is_empty() or gone.has(under) or m.world.nodes.get(under) != null:
		return ""
	return under


func _process(_delta: float) -> void:
	if not active or market() == null:
		return
	if catalogue_open():
		_reason_box.visible = false
		return
	if copying or pasting:
		_update_group_ghost()
	else:
		_update_ghost()
		if selected != null:
			_update_chip()  # (how many are left, kept true: green while one is, red at none)
	if not chosen.is_empty():
		_bar.place_pill(_screen_top(chosen))
	elif moving != "" and _move_pill and not _dragging:  # (D572: Sell and Put back over the piece being moved; D587: not while dragged)
		var top: Vector2 = _ghost_top()
		_bar.place_pill(top - Vector2(0, 44) if top != Vector2.INF else top)
	elif _move_pill:
		_move_pill = false
		_bar.hide_pill()
		_update_keys_hint()
	_outline_chosen()
	_bar.show_x(Vector2.INF if _dragging else _ghost_top())  # (D587, the owner: "while dragging, no Sell, Put back or ✕")
	_bar.show_session_xs(_session_spots())


## Polish-04 #11: a green footprint round the chosen piece, as while placing.
var _chosen_patch: MeshInstance3D


func _outline_chosen() -> void:
	var m: MarketBase = market()
	var p: Dictionary = m.world.grid.pieces.get(chosen, {}) if m != null and m.world != null and not chosen.is_empty() else {}
	if p.is_empty() or selected != null or moving != "":
		if _chosen_patch != null and is_instance_valid(_chosen_patch):
			_chosen_patch.visible = false
		return
	if _chosen_patch == null or not is_instance_valid(_chosen_patch):
		_chosen_patch = Footprint.patch()
		m.add_child(_chosen_patch)
	var d: BuildPieceData = p.data
	var q: int = int(p.get("q", -1))
	var r := Rect2()
	var cells: Array[Vector2i] = d.footprint(Vector2i(p.at), int(p.turn))
	for k: int in cells.size():
		var pos: Vector2 = MarketGrid.ORIGIN + Vector2(cells[k]) * MarketGrid.CELL
		var side: float = MarketGrid.CELL
		if q >= 0:
			side = MarketGrid.CELL / 2.0
			pos += Vector2(side if q % 2 == 1 else 0.0, side if q >= 2 else 0.0)
		r = Rect2(pos, Vector2(side, side)) if k == 0 else r.merge(Rect2(pos, Vector2(side, side)))
	var chosen_node: Node3D = m.world.nodes.get(chosen) as Node3D if m.world != null else null
	if chosen_node != null and is_instance_valid(chosen_node):  # (D571: under the whole thing's base, not its cells)
		r = Footprint.object_rect(chosen_node)
	var c: Vector2 = r.get_center()
	var h: float = maxf(m.terrain.height(c.x, c.y), LookDev.WATER_LEVEL) + 0.12 if m.terrain != null else 0.12
	_chosen_patch.position = Vector3(c.x, h, c.y)
	_chosen_patch.scale = Vector3(maxf(r.size.x, 0.4) + 0.2, 1.0, maxf(r.size.y, 0.4) + 0.2)
	Footprint.tint(_chosen_patch, Footprint.OK)
	_chosen_patch.visible = true


## Polish-03 #6: where the ✕ over the piece in hand goes (INF: nothing in hand).
func _ghost_top() -> Vector2:
	if selected == null and moving == "":
		return Vector2.INF
	var cam: Camera3D = get_viewport().get_camera_3d()
	var top: Vector3
	if _ghost != null and is_instance_valid(_ghost):
		top = _ghost.global_position + Vector3(0, maxf(PlaceBase._size_of(_ghost).y, 0.6) + 0.2, 0)
	elif _ghost_cells != null and is_instance_valid(_ghost_cells):
		top = _ghost_cells.global_position + Vector3(0, 0.8, 0)  # (a painted path: over its patch)
	else:
		return Vector2.INF
	return Vector2.INF if cam == null or cam.is_position_behind(top) else cam.unproject_position(top)


# --- the ghost -------------------------------------------------------------------------------------------------------

func _make_ghost(d: BuildPieceData, keep_turn: bool, level_index: int = 0) -> void:
	_ghost_data = d
	if not keep_turn:
		fine = 0.0
	_clear_ghost()
	if not keep_turn and d.ground:
		turn = 0
	var scene := load(d.models[clampi(level_index, 0, d.models.size() - 1)]) as PackedScene if d.paint == -1 else null  # (painted paths: just their cells)
	if scene != null:  # (polish-03 #9: the piece as it is, over the farm's soft footprint: no grid)
		_ghost = scene.instantiate()
		_ghost.scale = Vector3.ONE * d.model_scale  # (D922: as placed (MarketWorld: size × the piece's own scale))
		market().add_child(_ghost)
		ToonMaterials.apply(_ghost)
	_ghost_cells = Footprint.patch()
	market().add_child(_ghost_cells)
	_cell = Vector2i(-999, -999)


## D922: the piece in hand's own scale (its data's model_scale), so it shows as big as it will stand.
func _ghost_scale() -> float:
	return _ghost_data.model_scale if _ghost_data != null else 1.0


func _clear_ghost() -> void:
	if _lit_host != null and is_instance_valid(_lit_host) and market() != null:
		_glow_host(market(), "")
	for n: Node in [_ghost, _ghost_cells]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_ghost = null
	_ghost_cells = null
	_reason_box.visible = false


## D297: the quarter of the cell the held small piece takes (-1: a whole cell); polish-02 #1: a standing piece's first
## half-cell within its `at` cell.
var _q: int = -1


## Where a piece under the mouse goes: [at, q]. A standing piece is centred on the mouse on the half-cell grid
## (polish-02 #1); a small one takes a free quarter (D297); the rest whole cells.
func _aim(d: BuildPieceData, point: Vector3, ignore: String) -> Array:
	var grid: MarketGrid = market().world.grid
	if d.half() and not d.is_small():
		var hs: Vector2i = d.hsize(turn)
		return MarketGrid.at_q(grid.hcell_of(point) - Vector2i((hs.x - 1) / 2, (hs.y - 1) / 2))
	var s: Vector2i = d.turned_size(turn)
	var at: Vector2i = grid.cell_of(point) - Vector2i((s.x - 1) / 2, (s.y - 1) / 2)
	return [at, grid.free_quarter(d, at, turn, ignore, grid.quarter_of(point))]


func _update_ghost() -> void:
	var d: BuildPieceData = _held_data()
	if d == null or _ghost_cells == null:
		_reason_box.visible = false
		return
	var m: MarketBase = market()
	var point: Vector3 = m.ground_point(_mouse)
	if point == Vector3.INF:
		return
	var aim: Array = _aim(d, point, moving)
	var at: Vector2i = aim[0]
	_q = int(aim[1])
	var spot: Dictionary = m.world.grid.place_check(d, at, turn, moving, _q)  # (polish-01 item 39: or on a host's surface)
	var why: StringName = spot.why
	if why == &"occupied" and moving.is_empty() and not m.world.grid.ground_to_replace(d, at, turn).is_empty():
		why = &""  # (polish-02 #3: painted over the tile there)
	var route: Array[Vector2i] = []
	if why == &"no_path":  # (fine: a free dirt path is laid to the road; shown where it will go)
		if not blueprint:
			# (D1006: looked for again only when the cell, turn or piece changes: not on every mouse move)
			var rkey: String = "%s|%s|%d|%s|%d|%d" % [d.id, at, turn, moving, _q, m.world.grid.pieces.size()]
			if rkey != _route_key:
				_route_key = rkey
				_route_cache = m.world.grid.route_to_road(d, at, turn, MarketRules.ROUTE_REACH, moving, _q)
			route = _route_cache
		why = &""
	_cell = at
	var host_here: bool = not String(spot.get("host", "")).is_empty()
	var center: Vector3 = m.world.grid.piece_center(d, at, turn, -1 if host_here else _q)
	_off = Vector2.ZERO
	if MarketGrid.free_placement and not d.ground and not host_here:  # (D576: exactly under the mouse, not on its cell)
		_off = Vector2(point.x - center.x, point.z - center.z)
		center.x = point.x
		center.z = point.z
	center.y = m.world._floor_height(d, center)
	var host: String = String(spot.get("host", ""))
	if not host.is_empty():  # (it snaps onto the host's surface, and the host glows: green, it fits there)
		center = m.world._on_surface(host, String(spot.surface), center)
	_glow_host(m, host)
	if why == &"" and moving.is_empty() and int(game.build_inventory.get(String(d.id), 0)) <= 0 \
			and session.left("piece:" + String(d.id), 0) <= 0:
		why = &"none_left"  # (polish-03 #6: red when none is left to place)
	if _ghost != null:
		_ghost.position = center
		_ghost.rotation_degrees.y = MarketWorld.model_yaw(d, turn) - fine
	var front: Array = route if not route.is_empty() else (m.world.grid.front_of(d, at, turn, _q) if d.needs_path else [])
	if d.half() and not host_here:  # (polish-02 #1: the half-cells it takes)
		_draw_halves(d.hfoot(m.world.grid.anchor(d, at, turn, _q), turn), why == &"", front)
	else:
		_draw_cells(d.footprint(at, turn), why == &"", front, -1 if host_here else _q)
	_reason_box.visible = why != &""
	if why != &"":
		var r: Array = REASONS.get(why, ["close", String(why)])
		_reason.text = tr(String(r[1]))
		_reason_icon.texture = Icons.line_texture(String(r[0]))
		_reason_box.position = _mouse + Vector2(18, 12)


## D576: how far from its cell's middle the held piece is (metres), sent with the place or the move.
var _off: Vector2 = Vector2.ZERO


## Polish-01 item 39: the host the held piece would sit on, lit while it fits there (one at a time).
var _lit_host: Node3D = null


func _glow_host(m: MarketBase, host: String) -> void:
	var node := m.world.nodes.get(host) as Node3D if not host.is_empty() else null
	if node == _lit_host:
		return
	for n: Node3D in [_lit_host, node]:
		if n == null or not is_instance_valid(n):
			continue
		for mi: Node in n.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = _green if n == node else null
	_lit_host = node


func _held_data() -> BuildPieceData:
	if moving != "":
		var p: Dictionary = market().world.grid.pieces.get(moving, {})
		return p.data if not p.is_empty() else null
	return selected


## Polish-03 #9 (the owner: "no footprint grid in the market in build mode: the same look as the farm"): one soft
## patch under the piece, green where it can stand, red where not (the farm's Footprint), the size of its cells.
func _draw_cells(cells: Array[Vector2i], ok: bool, _front: Array, q: int = -1) -> void:
	var r := Rect2()
	for k: int in cells.size():
		var c: Vector2i = cells[k]
		var p: Vector2 = MarketGrid.ORIGIN + Vector2(c) * MarketGrid.CELL
		var side: float = MarketGrid.CELL
		if q >= 0:
			side = MarketGrid.CELL / 2.0
			p += Vector2(side if q % 2 == 1 else 0.0, side if q >= 2 else 0.0)
		r = Rect2(p, Vector2(side, side)) if k == 0 else r.merge(Rect2(p, Vector2(side, side)))
	_patch(r, ok)


func _draw_halves(halves: Array[Vector2i], ok: bool, _front: Array) -> void:
	var r := Rect2()
	for k: int in halves.size():
		var p: Vector2 = MarketGrid.ORIGIN + Vector2(halves[k]) * MarketGrid.HALF
		r = Rect2(p, Vector2.ONE * MarketGrid.HALF) if k == 0 else r.merge(Rect2(p, Vector2.ONE * MarketGrid.HALF))
	_patch(r, ok)


func _patch(r: Rect2, ok: bool) -> void:
	if _ghost_cells == null or not _ghost_cells.mesh is PlaneMesh:
		return
	var m: MarketBase = market()
	if _ghost != null and is_instance_valid(_ghost):  # (D571: under the whole thing's base, not its cells)
		r = Footprint.object_rect(_ghost)
	var c: Vector2 = r.get_center()
	var h: float = maxf(m.terrain.height(c.x, c.y), LookDev.WATER_LEVEL) + 0.12 if m.terrain != null else 0.12
	_ghost_cells.position = Vector3(c.x, h, c.y)
	_ghost_cells.scale = Vector3(maxf(r.size.x, 0.4) + 0.2, 1.0, maxf(r.size.y, 0.4) + 0.2)
	Footprint.tint(_ghost_cells, Footprint.OK if ok else Footprint.BAD)


static func _hquad(mesh: ImmediateMesh, m: MarketBase, hc: Vector2i, col: Color, inset: float) -> void:
	var p: Vector2 = MarketGrid.ORIGIN + Vector2(hc) * MarketGrid.HALF
	var side: float = MarketGrid.HALF
	var h: float = maxf(m.terrain.height(p.x + 0.5, p.y + 0.5), LookDev.WATER_LEVEL) + 0.2 if m.terrain != null else 0.2
	var a := Vector3(p.x + inset, h, p.y + inset)
	var b := Vector3(p.x + side - inset, h, p.y + inset)
	var cc := Vector3(p.x + side - inset, h, p.y + side - inset)
	var d := Vector3(p.x + inset, h, p.y + side - inset)
	for v: Vector3 in [a, b, cc, a, cc, d]:
		mesh.surface_set_color(col)
		mesh.surface_add_vertex(v)


static func _quad(mesh: ImmediateMesh, m: MarketBase, c: Vector2i, col: Color, inset: float, q: int = -1) -> void:
	var p: Vector2 = MarketGrid.ORIGIN + Vector2(c) * MarketGrid.CELL
	var h: float = maxf(m.terrain.height(p.x + 1.0, p.y + 1.0), LookDev.WATER_LEVEL) + 0.2 if m.terrain != null else 0.2  # (above the thickest tiles)
	var side: float = MarketGrid.CELL
	if q >= 0:  # (D297: a small thing's quarter of the cell)
		side = MarketGrid.CELL / 2.0
		p += Vector2(side if q % 2 == 1 else 0.0, side if q >= 2 else 0.0)
		inset *= 0.5
	var a := Vector3(p.x + inset, h, p.y + inset)
	var b := Vector3(p.x + side - inset, h, p.y + inset)
	var cc := Vector3(p.x + side - inset, h, p.y + side - inset)
	var d := Vector3(p.x + inset, h, p.y + side - inset)
	for v: Vector3 in [a, b, cc, a, cc, d]:
		mesh.surface_set_color(col)
		mesh.surface_add_vertex(v)


static var _vmat: StandardMaterial3D


static func _vertex_material() -> StandardMaterial3D:
	if _vmat == null:
		_vmat = StandardMaterial3D.new()
		_vmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_vmat.vertex_color_use_as_albedo = true
		_vmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_vmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_vmat.no_depth_test = false
		_vmat.render_priority = -10  # (D857: drawn first: the footprint and the ghost always show over it)
	return _vmat


# --- actions (each a request; undo and redo replay them) -----------------------------------------------------------

func _try_place(from_click: bool) -> void:
	if selected == null:
		return
	var m: MarketBase = market()
	var point: Vector3 = m.ground_point(_mouse)
	if point == Vector3.INF:
		return
	var aim: Array = _aim(selected, point, "")
	var at: Vector2i = aim[0]
	var q: int = int(aim[1])
	var can: StringName = m.world.grid.place_check(selected, at, turn, "", q).why
	if can == &"occupied" and not m.world.grid.ground_to_replace(selected, at, turn).is_empty():
		can = &""  # (polish-02 #3: repainting a tile)
	if not from_click and can != &"":
		return  # (painting paths: silently skip cells that can't take one)
	# polish-03 #5–6: what the player has first (never paid here); then what the cart holds, set down as an unpaid
	# blueprint until Done pays for the cart; with neither, it waits (red)
	var key: String = "piece:" + String(selected.id)
	var own: bool = int(game.build_inventory.get(String(selected.id), 0)) > 0
	if not own and session.left(key, 0) <= 0:
		if from_click:
			hud.toast(tr("None left: Buy one more (bottom left)"))
		return
	var r: BackendResult = await play.ask(&"place_piece", {"id": String(selected.id), "x": at.x, "z": at.y, "turn": turn,
		"blueprint": not own, "owned_only": own, "cart": not own, "q": q, "confirmed": true, "ox": _off.x, "oz": _off.y})  # (D576)  # (polish-04: one's own, or the cart's: nothing paid now, no card)
	if r.accepted:
		await _keep_fine(String(r.data.uid))
		if _new_size != 1.0:  # (D572: placed at the size chosen in hand)
			await play.ask(&"set_piece_look", {"uid": String(r.data.uid), "size": _new_size})
			market().world.sync()
		if not own:
			session.take(key, 0)
			_cart_uids.append(String(r.data.uid))
		if not (r.data.get("path", []) as Array).is_empty():
			play.hud.toast(tr("A path to the road was laid for it"))
		var town_t: TownBuildingData = game.town_types.get(selected.town) as TownBuildingData if selected.town != &"" else null
		if town_t != null and town_t.kind == TownBuildingData.Kind.HOME and game.housing_built() > GameState.MAX_CITIZENS:
			# (D592, the owner: "when more homes are built, tell the player if the citizens are full")
			play.hud.toast(tr("Your town is full: %d citizens at most. This home brings no one new.") % GameState.MAX_CITIZENS)
		_record({"do": "place", "uid": String(r.data.uid), "id": String(selected.id), "x": at.x, "z": at.y, "turn": turn, "bp": not own, "q": q,
			"replaced": r.data.get("replaced", {}), "cart": not own})
		_after_change()
		play._sound(&"knock")
		_update_chip()  # (the owner, 12 Dec: it stays in hand to place more; red when none is left: Buy one more)


func _drop() -> void:
	var m: MarketBase = market()
	var uid: String = moving
	var p: Dictionary = m.world.grid.pieces.get(uid, {})
	if p.is_empty():
		_cancel()
		return
	var from := Vector2i(p.at)
	var from_turn: int = int(p.turn)
	var from_q: int = int(p.get("q", -1))
	# the owner, 12 Dec ("where it can't stand, just don't allow it and keep it selected"): the rules decide (a spot
	# with no path yet is fine: they lay one, as the green footprint says); refused, the piece stays in hand
	var r: BackendResult = await play.ask(&"move_piece", {"uid": uid, "x": _cell.x, "z": _cell.y, "turn": turn, "q": _q,
		"ox": _off.x, "oz": _off.y})  # (D576: exactly where the mouse is)
	if not r.accepted:
		return
	var shown: Node3D = m.world.nodes.get(uid) as Node3D
	if shown != null and is_instance_valid(shown):
		shown.visible = true  # (set down on its own spot nothing is rebuilt: it was hidden while moving; "it disappeared")
	if r.accepted:
		await _keep_fine(uid)
		_record({"do": "move", "uid": uid, "from": from, "from_turn": from_turn, "from_q": from_q, "to": _cell, "turn": turn, "q": _q})
		play._sound(&"knock")
	moving = ""
	_clear_ghost()
	_after_change()


## D252: the decoration's turn past its quarter, saved for the piece and shown on its model.
func _keep_fine(uid: String) -> void:
	if is_zero_approx(fine) and not game.rotations.has(uid):
		return
	await play.ask(&"rotate_piece", {"key": uid, "degrees": fine})
	var m: MarketBase = market()
	var n: Node3D = m.world.nodes.get(uid) as Node3D if m != null else null
	var p: Dictionary = m.world.grid.pieces.get(uid, {}) if m != null else {}
	if n != null and not p.is_empty():
		n.rotation_degrees.y = MarketWorld.model_yaw(p.data, int(p.turn)) - fine


func _store_hovered() -> void:
	var m: MarketBase = market()
	var uid: String = moving
	if uid.is_empty():
		uid = _uid_under(_mouse)
	if uid.is_empty():
		hud.toast(tr("Pick a piece up first (click it), then Store."))
		return
	var p: Dictionary = m.world.grid.pieces.get(uid, {})
	var r: BackendResult = await play.ask(&"store_piece", {"uid": uid})
	if r.accepted:
		_record({"do": "store", "id": String((p.data as BuildPieceData).id), "x": p.at.x, "z": p.at.y, "turn": int(p.turn), "bp": bool(p.bp),
			"q": int(p.get("q", -1)), "uid": uid})
		moving = ""
		_clear_ghost()
		_after_change()
		if selected == null:
			_fill_palette()


## Polish-01 item 16: the piece under the mouse (or the one being moved) sold back for half its price, after a
## confirmation; its goods go back to the storehouse. It can't be undone (the money is paid).
func _sell_hovered() -> void:
	var m: MarketBase = market()
	var uid: String = moving
	if uid.is_empty():
		uid = _uid_under(_mouse)
	if uid.is_empty():
		hud.toast(tr("Point at a piece first, then Sell for half."))
		return
	var p: Dictionary = m.world.grid.pieces.get(uid, {})
	var r: BackendResult = await play.ask(&"sell_piece", {"uid": uid, "show_piece": String((p.data as BuildPieceData).id) if not p.is_empty() else ""})
	if r.accepted:
		play._sound(&"coin")
		moving = ""
		_clear_ghost()
		_after_change()
		if selected == null:
			_fill_palette()


func _build_blueprints() -> void:
	var built: int = 0
	for p: Variant in game.market_pieces.duplicate():
		if bool(p.get("bp", false)):
			var r: BackendResult = await Backend.submit(BackendRequest.new(&"build_blueprint", {"uid": String(p.uid)}))
			if r.accepted:
				built += 1
	_after_change()
	hud.toast(tr("%d blueprints built") % built if built > 0 else tr("Nothing could be built yet (money, or a path missing)."))
	if built > 0:
		play._sound(&"chime")


func _buy_plot(id: String) -> void:
	if id.is_empty() or game.land_plots.has(id):
		return
	var r: BackendResult = await play.ask(&"buy_plot", {"plot": id})
	if r.accepted:
		play._sound(&"chime")
		hud.toast(tr("New land! The market can grow here."))
		_after_change()
		if market() != null and market().land_signs != null:
			market().land_signs.refresh()  # (D216: its notice board goes)


func undo() -> void:
	if _undo.is_empty():
		return
	var a: Dictionary = _undo.pop_back()
	var ok: bool = false
	match String(a.do):
		"place":
			ok = (await play.ask(&"undo_place", {"uid": a.uid})).accepted
			if ok and bool(a.get("cart", false)):
				session.give_back("piece:" + String(a.id))
				_cart_uids.erase(String(a.uid))
			var was: Dictionary = a.get("replaced", {})
			if ok and not was.is_empty():  # (polish-02 #3: the tile it painted over comes back, from storage)
				await play.ask(&"place_piece", {"id": was.id, "x": was.x, "z": was.z, "turn": was.turn, "confirmed": true})
		"move":
			ok = (await play.ask(&"move_piece", {"uid": a.uid, "x": a.from.x, "z": a.from.y, "turn": a.from_turn, "q": int(a.get("from_q", -1))})).accepted
		"store":
			var r: BackendResult = await play.ask(&"place_piece", {"id": a.id, "x": a.x, "z": a.z, "turn": a.turn, "blueprint": a.bp, "q": int(a.get("q", -1)), "confirmed": true})
			ok = r.accepted
			if ok:
				a.uid = String(r.data.uid)
	if ok:
		_redo.append(a)
	_after_change()


func redo() -> void:
	if _redo.is_empty():
		return
	var a: Dictionary = _redo.pop_back()
	var ok: bool = false
	match String(a.do):
		"place":
			var cart: bool = bool(a.get("cart", false))
			var r: BackendResult = await play.ask(&"place_piece", {"id": a.id, "x": a.x, "z": a.z, "turn": a.turn, "blueprint": a.bp, "q": int(a.get("q", -1)),
				"owned_only": not cart, "cart": cart, "confirmed": true})
			ok = r.accepted
			if ok:
				a.uid = String(r.data.uid)
				if cart:
					session.take("piece:" + String(a.id), 0)
					_cart_uids.append(a.uid)
		"move":
			ok = (await play.ask(&"move_piece", {"uid": a.uid, "x": a.to.x, "z": a.to.y, "turn": a.turn, "q": int(a.get("q", -1))})).accepted
		"store":
			ok = (await play.ask(&"store_piece", {"uid": a.get("uid", "")})).accepted
	if ok:
		_undo.append(a)
	_after_change()


# --- copy and paste ---------------------------------------------------------------------------------------------------

func _start_copy() -> void:
	_cancel()
	copying = true
	_copy_from = Vector2i(-1, -1)
	_ghost_cells = MeshInstance3D.new()
	_ghost_cells.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	market().add_child(_ghost_cells)
	hud.toast(tr("Copy: drag over the pieces to copy"))


## Everything (not fixed) lying wholly inside the rectangle from `a` to `b` goes to the clipboard.
func _finish_copy(a: Vector2i, b: Vector2i) -> void:
	var lo := Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	var hi := Vector2i(maxi(a.x, b.x), maxi(a.y, b.y))
	var grid: MarketGrid = market().world.grid
	clipboard.clear()
	for uid: String in grid.pieces:
		var p: Dictionary = grid.pieces[uid]
		var d: BuildPieceData = p.data
		if d.fixed or bool(p.bp):
			continue
		var inside: bool = true
		for c: Vector2i in grid.cells_of(d, p.at, p.turn, int(p.get("q", -1))):
			inside = inside and c.x >= lo.x and c.y >= lo.y and c.x <= hi.x and c.y <= hi.y
		if inside:
			clipboard.append({"id": String(d.id), "dx": (p.at as Vector2i).x - lo.x, "dz": (p.at as Vector2i).y - lo.y, "turn": int(p.turn),
				"q": int(p.get("q", -1))})
	copying = false
	_clear_ghost()
	hud.toast(tr("%d pieces copied: V to paste") % clipboard.size())


func _start_paste() -> void:
	if clipboard.is_empty():
		hud.toast(tr("Nothing copied yet: C, then drag over pieces"))
		return
	_cancel()
	pasting = true
	_ghost_cells = MeshInstance3D.new()
	_ghost_cells.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	market().add_child(_ghost_cells)


## The copy's outline while copying, or the pasted group's cells (green where a piece fits, red where not).
func _update_group_ghost() -> void:
	var m: MarketBase = market()
	var point: Vector3 = m.ground_point(_mouse)
	if point == Vector3.INF or _ghost_cells == null:
		return
	var here: Vector2i = m.world.grid.cell_of(point)
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if copying:
		var a: Vector2i = _copy_from if _copy_from.x >= 0 else here
		for y: int in range(mini(a.y, here.y), maxi(a.y, here.y) + 1):
			for x: int in range(mini(a.x, here.x), maxi(a.x, here.x) + 1):
				_quad(mesh, m, Vector2i(x, y), Footprint.PICK, 0.1)
	else:
		for e: Dictionary in clipboard:
			var d: BuildPieceData = MarketGrid.piece_data(StringName(e.id))
			var at: Vector2i = here + Vector2i(int(e.dx), int(e.dz))
			var eq: int = int(e.get("q", -1)) if d.half() else -1
			var ok: bool = m.world.grid.check(d, at, int(e.turn), "", eq) in [&"", &"no_path"]
			if d.half():
				for hc: Vector2i in d.hfoot(m.world.grid.anchor(d, at, int(e.turn), eq), int(e.turn)):
					_hquad(mesh, m, hc, Footprint.OK if ok else Footprint.BAD, 0.06)
			else:
				for c: Vector2i in d.footprint(at, int(e.turn)):
					_quad(mesh, m, c, Footprint.OK if ok else Footprint.BAD, 0.12, eq)
	mesh.surface_end()
	_ghost_cells.mesh = mesh
	_ghost_cells.material_override = _vertex_material()


## The group placed here: paths first (so the stalls find their path), each piece bought or a blueprint; the ones that
## can't stand here are skipped (and counted).
func _paste_here() -> void:
	var m: MarketBase = market()
	var point: Vector3 = m.ground_point(_mouse)
	if point == Vector3.INF:
		return
	var here: Vector2i = m.world.grid.cell_of(point)
	var order: Array = clipboard.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return MarketGrid.piece_data(StringName(a.id)).ground and not MarketGrid.piece_data(StringName(b.id)).ground)
	var placed: int = 0
	for e: Dictionary in order:
		var at: Vector2i = here + Vector2i(int(e.dx), int(e.dz))
		var r: BackendResult = await Backend.submit(BackendRequest.new(&"place_piece", {"id": e.id, "x": at.x, "z": at.y,
			"turn": int(e.turn), "blueprint": blueprint, "q": int(e.get("q", -1))}))
		if r.accepted:
			placed += 1
			_undo.append({"do": "place", "uid": String(r.data.uid), "id": e.id, "x": at.x, "z": at.y, "turn": int(e.turn), "bp": blueprint,
				"q": int(e.get("q", -1))})
	_redo.clear()
	_after_change()
	play._sound(&"knock")
	hud.toast(tr("%d of %d pasted") % [placed, clipboard.size()])


func _cancel() -> void:
	copying = false
	pasting = false
	var m: MarketBase = market()
	if moving != "" and m != null and m.world != null:
		var n: Node3D = m.world.nodes.get(moving) as Node3D
		if n != null:
			n.visible = true
	moving = ""
	selected = null
	_painting = false
	_clear_ghost()
	_update_keys_hint()
	if _chip != null:
		_chip.visible = false
	if _bar != null:
		_bar.show_current(null)
	if CATEGORIES[category][2].is_empty():  # (out of land buying)
		category = 0


func _turn(fine_step: bool = false) -> void:
	# D252 (the owner: "every decoration and tree can turn 360° when placing, 15° steps, free with a modifier"): a
	# decoration turns 15° a press (1° with Shift) within its quarter, then on to the next quarter; others a quarter.
	# D435 (the owner 13 Dec: "stalls, houses, restaurants, buildings, bridges, everything turn 360°, not just four
	# ways"): every piece but the ground (paths, roads: their tiles must meet) turns the same way; its cells follow its
	# quarter, the model the full angle.
	# D572 (the owner: "R to turn, Shift+R to turn back"): Shift turns the other way (it was a 1° step)
	var back: bool = fine_step
	if _ghost_data != null and not _ghost_data.ground:
		fine += -15.0 if back else 15.0
		if fine >= 89.9:
			fine = 0.0
			turn = (turn + 1) % 4
		elif fine < -0.1:
			fine = 75.0
			turn = (turn + 3) % 4
		return
	fine = 0.0
	turn = (turn + 3) % 4 if back else (turn + 1) % 4


func _toggle_blueprint() -> void:
	blueprint = not blueprint
	hud.toast(tr("Blueprint mode: plan for free, then build") if blueprint else tr("Blueprint mode off"))


func _toggle_night() -> void:
	_night_preview = not _night_preview
	var m: MarketBase = market()
	if m != null:
		if _night_preview:
			m.set_hour(21.0)
		else:
			m.preview_hour = -1.0


func _after_change() -> void:
	var m: MarketBase = market()
	if m == null or m.world == null:
		return
	m.world.sync()
	if active:
		m.set_people_shown(false)  # (a keeper that came with a stall set down: hidden too)
	if overlay and active:
		_show_overlay(true)
	else:  # (polish-04 #2: still, buildings with no path lose a red glow left from before)
		_show_overlay(false)
	hud.atmosphere = m.atmosphere()
	changed.emit()
	if selected != null and int(game.build_inventory.get(String(selected.id), -1)) == 0:
		_fill_palette()


# --- the overlay -----------------------------------------------------------------------------------------------------

func _toggle_overlay(force: Variant = null) -> void:
	overlay = (not overlay) if force == null else bool(force)
	_show_overlay(overlay and active)


## Land you own (faint), land to buy (darker, with its price on the map), water, connected paths (green), paths not
## reaching the road (orange); buildings with no path to the road glow red.
func _show_overlay(on: bool) -> void:
	var m: MarketBase = market()
	if m == null or m.world == null:
		return
	if _overlay_mesh != null and is_instance_valid(_overlay_mesh):
		_overlay_mesh.queue_free()
		_overlay_mesh = null
	for c: Node in m.get_children():
		if c.name.begins_with("PlotPrice"):
			c.queue_free()
	var grid: MarketGrid = m.world.grid
	var net: Dictionary = grid.connected()
	for uid: String in m.world.nodes:  # (no path to the road: a red glow)
		var n: Node3D = m.world.nodes[uid] as Node3D
		if n == null or not is_instance_valid(n):
			continue
		var bad: bool = on and not grid.reaches_road(uid, net) and not bool(grid.pieces[uid].bp)
		for mi: Node in n.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = _red_glow if bad else null
	if not on:
		return
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for y: int in MarketGrid.SIZE.y:
		for x: int in MarketGrid.SIZE.x:
			var c := Vector2i(x, y) + MarketGrid.MIN
			var col := Color(0, 0, 0, 0)
			var k: String = grid.kind(c)
			if not grid.owned_cell(c):
				# (D857, the owner: "the dark thing over the water covers the footprint: remove it from all the water"):
				# water not yet bought is left as it is; only land not owned is darkened
				col = Color(0, 0, 0, 0) if k in ["shallow", "deep"] else Color(0.04, 0.04, 0.1, 0.42)
			elif grid.walkable(c):
				col = Color(0.35, 1.0, 0.5, 0.6) if net.has(c) else Color(1.0, 0.55, 0.2, 0.7)
			elif k == "shallow" or k == "deep":
				col = Color(0.35, 0.65, 1.0, 0.22 if k == "deep" else 0.34)
			elif k == "slope":
				col = Color(0.95, 0.45, 0.25, 0.3)
			else:
				col = Color(1.0, 0.96, 0.86, 0.16)
			if col.a > 0.0:
				_quad(mesh, m, c, col, 0.14)
	mesh.surface_end()
	_overlay_mesh = MeshInstance3D.new()
	_overlay_mesh.mesh = mesh
	_overlay_mesh.material_override = _vertex_material()
	_overlay_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(_overlay_mesh)
	# (D247: no floating prices over land: the 貸地 boards and the land office show them)
