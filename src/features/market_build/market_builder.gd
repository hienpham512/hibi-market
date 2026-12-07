class_name MarketBuilder
extends Node
## The market's build mode (D75, game-flow.md section 9.3): pick a category and a piece from the catalogue, a
## see-through ghost follows the mouse on the grid (green: it can stand there; red, with the reason; blue in blueprint
## mode), R turns it, a click places it (drag to paint paths); click a placed piece to pick it up and move it (free),
## Delete stores it (free); blueprint mode plans without paying, "build" pays for every blueprint at once; undo/redo;
## the overlay shows owned land, water, connected and unconnected paths, and buildings with no path glow red; a
## day/night preview. Every change is a request to the rules (rule 6). A view and a controller: the rules decide.

signal changed

const CATEGORIES: Array = [  # [name, line icon, piece categories]
	["Paths", "category_ground", [BuildPieceData.Category.GROUND]],
	["Water edge", "pier", [BuildPieceData.Category.WATER_EDGE]],
	["Bridges", "bridge", [BuildPieceData.Category.BRIDGE]],
	["Stalls", "shop", [BuildPieceData.Category.STALL]],
	["Stores", "storehouse", [BuildPieceData.Category.STORE]],
	["Restaurants", "category_restaurant", [BuildPieceData.Category.RESTAURANT]],
	["Boats", "boat_stall", [BuildPieceData.Category.BOAT]],
	["Homes", "home", [BuildPieceData.Category.HOME]],
	["Services", "category_service", [BuildPieceData.Category.SERVICE]],
	["Decorations", "category_decor", [BuildPieceData.Category.DECORATION]],
	["Land", "land", []],
]
const REASONS: Dictionary = {  # why a piece can't stand there: [line icon, words]
	&"outside_map": ["close", "Outside the map"], &"outside_land": ["land", "Not your land yet"],
	&"deep_water": ["fish", "Deep water"], &"not_on_water": ["boat_stall", "Boats go on the water"],
	&"on_slope": ["close", "Too steep"], &"wrong_ground": ["close", "Can't stand here"],
	&"occupied": ["close", "Something is already here"], &"blocks_path": ["dirt_path", "It would block a path"],
	&"no_path": ["dirt_path", "Its front needs a path"], &"bridge_ends": ["bridge", "Both ends on land, water between"],
	&"needs_land_nearby": ["pier", "Must touch the land or a pier"], &"locked": ["lock", "Unlocks at a higher level"],
	&"not_enough_coins": ["coin", "Not enough money"], &"fixed": ["lock", "Part of the old town"],
}

## (the words of the tables above, for the translation tool)
const _WORDS_CATEGORIES: Array = ["Paths", "Water edge", "Bridges", "Stalls", "Stores", "Restaurants", "Boats", "Homes", "Services", "Decorations", "Land"]  # i18n
const _WORDS_REASONS: Array = ["Outside the map", "Not your land yet", "Deep water", "Boats go on the water", "Too steep", "Can't stand here", "Something is already here"]  # i18n
const _WORDS_REASONS_2: Array = ["It would block a path", "Its front needs a path", "Both ends on land, water between", "Must touch the land or a pier", "Unlocks at a higher level", "Not enough money", "Part of the old town"]  # i18n
const _WORDS_TOOLS: Array = ["Pick up and move (click a piece)", "Turn (R)", "Store (Delete)", "Blueprint mode (B): plan for free, build later", "Undo (Ctrl+Z)", "Redo (Ctrl+Y)"]  # i18n
const _WORDS_TOOLS_2: Array = ["Overlay (O): land, water, paths", "Day / night preview (N)", "Done (G)", "Copy (C): drag over pieces", "Paste (V)"]  # i18n

var play: GamePlay
var hud: GameHud
var game: GameState
var active: bool = false
var blueprint: bool = false
var overlay: bool = true
var category: int = 0
var selected: BuildPieceData = null    # the piece being placed
var moving: String = ""                # the uid being moved
var turn: int = 0
var _layer: CanvasLayer
var _palette: HBoxContainer
var _cats: HBoxContainer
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
var _build_all: Button
var _cat_buttons: Array[Button] = []
## Copy and paste (game-flow 10.3): C, then drag a rectangle to copy what lies inside; V pastes the group.
var copying: bool = false
var pasting: bool = false
var clipboard: Array = []          # [{id, dx, dz, turn}] relative to the rectangle's first corner
var _copy_from := Vector2i(-1, -1)
var _red_glow: ShaderMaterial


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


# --- the interface -----------------------------------------------------------------------------------------------------

func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 16
	add_child(_layer)
	var bottom := VBoxContainer.new()
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = 12
	bottom.offset_right = -170
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -10
	bottom.add_theme_constant_override(&"separation", 6)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(bottom)
	var pal_panel: UiPanel = UiPanel.make(&"small", Vector4(10, 6, 10, 6))
	bottom.add_child(pal_panel)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 86)
	pal_panel.add_child(scroll)
	_palette = HBoxContainer.new()
	_palette.add_theme_constant_override(&"separation", 8)
	scroll.add_child(_palette)
	var cat_panel: UiPanel = UiPanel.make(&"tag", Vector4(10, 6, 10, 6))
	cat_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bottom.add_child(cat_panel)
	_cats = HBoxContainer.new()
	_cats.add_theme_constant_override(&"separation", 6)
	cat_panel.add_child(_cats)
	for i: int in CATEGORIES.size():
		var b: Button = Icons.round_button(String(CATEGORIES[i][1]), tr(String(CATEGORIES[i][0])), 40.0)
		var index: int = i
		b.pressed.connect(func() -> void: _choose_category(index))
		_cat_buttons.append(b)
		_cats.add_child(Icons.captioned(b, tr(String(CATEGORIES[i][0])), 56.0))
	# the tools: two columns on the right, under the top bar
	var tool_panel: UiPanel = UiPanel.make(&"small", Vector4(8, 8, 8, 8))
	tool_panel.anchor_left = 1.0
	tool_panel.anchor_right = 1.0
	tool_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tool_panel.offset_right = -10
	tool_panel.offset_top = 96
	_layer.add_child(tool_panel)
	var tools := GridContainer.new()
	tools.columns = 2
	tools.add_theme_constant_override(&"h_separation", 6)
	tools.add_theme_constant_override(&"v_separation", 4)
	tool_panel.add_child(tools)
	for t: Array in [["move", "Pick up and move (click a piece)", func() -> void: _cancel()],
			["rotate", "Turn (R)", func() -> void: _turn()], ["store_piece", "Store (Delete)", func() -> void: _store_hovered()],
			["blueprint", "Blueprint mode (B): plan for free, build later", func() -> void: _toggle_blueprint()],
			["build", "Build all blueprints", func() -> void: _build_blueprints()],
			["undo", "Undo (Ctrl+Z)", func() -> void: undo()], ["redo", "Redo (Ctrl+Y)", func() -> void: redo()],
			["copy", "Copy (C): drag over pieces", func() -> void: _start_copy()],
			["paste", "Paste (V)", func() -> void: _start_paste()],
			["overlay", "Overlay (O): land, water, paths", func() -> void: _toggle_overlay()],
			["daynight", "Day / night preview (N)", func() -> void: _toggle_night()],
			["check", "Done (G)", func() -> void: toggle()]]:
		var b: Button = Icons.round_button(String(t[0]), tr(String(t[1])), 38.0, &"primary" if t[0] == "check" else &"default")
		b.pressed.connect(t[2])
		if t[0] == "build":
			_build_all = b
		tools.add_child(Icons.captioned(b, tr(String(t[1])).get_slice(" (", 0).get_slice(":", 0), 64.0))
	# why a piece can't stand there, next to the mouse
	var tag: UiPanel = UiPanel.make(&"tag", Vector4(8, 4, 10, 4))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(tag)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	tag.add_child(row)
	_reason_icon = Icons.line("close", 20.0, &"alert")
	row.add_child(_reason_icon)
	_reason = UiStyle.label("", 9, Color("ffd2c4"))
	row.add_child(_reason)
	_reason_box = tag
	tag.visible = false
	_layer.visible = false


func _choose_category(i: int) -> void:
	category = i
	selected = null
	_clear_ghost()
	_fill_palette()
	for k: int in _cat_buttons.size():  # (the chosen category: its line glows gold)
		var pic: TextureRect = _cat_buttons[k].get_child(0) as TextureRect
		if pic != null:
			pic.material = Icons.glow_material(&"active" if k == i else &"default")


## The catalogue of the chosen category: the full art (level 2) of each piece, its price, the count in the inventory.
func _fill_palette() -> void:
	for c: Node in _palette.get_children():
		_palette.remove_child(c)
		c.queue_free()
	var cat: Array = CATEGORIES[category][2]
	if cat.is_empty():  # (land: the plots, bought on the map)
		var note: Label = UiStyle.label(tr("Click a plot on the map to buy it. The overlay shows their prices."), 10)
		_palette.add_child(note)
		_toggle_overlay(true)
		return
	var list: Array[BuildPieceData] = MarketGrid.all_pieces().filter(func(d: BuildPieceData) -> bool:
		return cat.has(d.category) and not d.fixed)
	list.sort_custom(func(a: BuildPieceData, b: BuildPieceData) -> bool:
		return a.unlock_level < b.unlock_level or (a.unlock_level == b.unlock_level and a.cost < b.cost))
	for d: BuildPieceData in list:
		var have: int = int(game.build_inventory.get(String(d.id), 0))
		var locked: bool = d.unlock_level > game.level
		var art_id: String = d.icon if Icons.get_icon(d.icon) != null else ("catalog_" + String(d.id).trim_prefix("decor_"))
		var badge: String = ("Lv%d" % d.unlock_level) if locked else (("×%d" % have) if have > 0 else str(d.cost))
		var b: Button = Icons.round_button(art_id, "%s · %s" % [tr(d.display_name), _size_text(d)], 48.0, &"default", badge, "", Icons.get_icon(art_id) != null)
		b.disabled = locked
		var piece: BuildPieceData = d
		b.pressed.connect(func() -> void: _select(piece))
		_palette.add_child(Icons.captioned(b, tr(d.display_name), 64.0))


static func _size_text(d: BuildPieceData) -> String:
	return "%d×%d" % [d.size.x, d.size.y]


func _select(d: BuildPieceData) -> void:
	moving = ""
	selected = d
	_make_ghost(d, false)


# --- turning on and off ----------------------------------------------------------------------------------------------

func toggle() -> void:
	var m: MarketBase = market()
	if m == null or m.world == null:
		return
	active = not active
	_layer.visible = active
	hud.overlay_open = active  # (the goals step aside while building)
	hud.bubble.close()
	hud.panel.hide_panel()
	if active:
		_choose_category(category)
		if game.tutorial_active and game.tutorial_step == 0:  # (the tutorial: the vegetable stall, ready to place)
			_choose_category(3)
			_select(MarketGrid.piece_data(&"vegetable_stall"))
		hud.hint(tr("Build: pick a piece, click to place · R turn · click a piece to move it · Delete store · G done"))
		_toggle_overlay(overlay)
	else:
		_cancel()
		_show_overlay(false)
		hud.hint("")
		if _night_preview:
			_toggle_night()
	_set_dock(not active)


func _set_dock(on: bool) -> void:
	for k: String in hud._dock:
		var holder: Control = (hud._dock[k] as Control).get_parent().get_parent() as Control
		holder.get_parent().visible = on
		break


# --- input --------------------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	var m: MarketBase = market()
	if m == null:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.keycode == KEY_G:
			toggle()
			get_viewport().set_input_as_handled()
			return
		if not active:
			return
		match key.keycode:
			KEY_R:
				_turn()
			KEY_B:
				_toggle_blueprint()
			KEY_O:
				_toggle_overlay()
			KEY_N:
				_toggle_night()
			KEY_C:
				_start_copy()
			KEY_V:
				_start_paste()
			KEY_DELETE, KEY_BACKSPACE, KEY_X:
				_store_hovered()
			KEY_ESCAPE:
				if selected != null or moving != "":
					_cancel()
				else:
					toggle()
			KEY_Z:
				if key.ctrl_pressed or key.meta_pressed:
					redo() if key.shift_pressed else undo()
			KEY_Y:
				if key.ctrl_pressed or key.meta_pressed:
					redo()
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
		if mb.pressed:
			_click()
		else:
			_painting = false
		get_viewport().set_input_as_handled()
	elif mb != null and mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and (selected != null or moving != ""):
		_cancel()
		get_viewport().set_input_as_handled()


func _click() -> void:
	var m: MarketBase = market()
	var point: Vector3 = m.ground_point(_mouse)
	if point == Vector3.INF:
		return
	if CATEGORIES[category][2].is_empty():  # (land)
		_buy_plot(m.world.grid.plot_at(point))
		return
	if moving != "":
		_drop()
	elif selected != null:
		_painting = selected.ground
		_try_place(true)
	else:  # (pick up what is there)
		var uid: String = m.world.uid_at(m.world.grid.cell_of(point))
		if uid.is_empty():
			return
		var p: Dictionary = m.world.grid.pieces.get(uid, {})
		if p.is_empty() or (p.data as BuildPieceData).fixed:
			hud.toast(tr("Part of the old town: it stays."))
			return
		moving = uid
		turn = int(p.turn)
		_make_ghost(p.data, true)
		var n: Node3D = m.world.nodes.get(uid) as Node3D
		if n != null:
			n.visible = false


func _process(_delta: float) -> void:
	if not active:
		return
	if copying or pasting:
		_update_group_ghost()
	else:
		_update_ghost()
	if _build_all != null:
		var cost: int = 0
		var n: int = 0
		for p: Variant in game.market_pieces:
			if bool(p.get("bp", false)):
				n += 1
				cost += MarketGrid.piece_data(StringName(p.id)).cost
		_build_all.disabled = n == 0
		_build_all.tooltip_text = tr("Build all blueprints") + (" · %d銭" % cost if n > 0 else "")


# --- the ghost -------------------------------------------------------------------------------------------------------

func _make_ghost(d: BuildPieceData, keep_turn: bool) -> void:
	_clear_ghost()
	if not keep_turn and d.ground:
		turn = 0
	var scene := load(d.models[0]) as PackedScene if d.paint == -1 else null  # (painted paths: just their cells)
	if scene != null:
		_ghost = scene.instantiate()
		market().add_child(_ghost)
		MarketWorld._ghostify(_ghost, _green)
	_ghost_cells = MeshInstance3D.new()
	_ghost_cells.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	market().add_child(_ghost_cells)
	_cell = Vector2i(-999, -999)


func _clear_ghost() -> void:
	for n: Node in [_ghost, _ghost_cells]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_ghost = null
	_ghost_cells = null
	_reason_box.visible = false


func _update_ghost() -> void:
	var d: BuildPieceData = _held_data()
	if d == null or _ghost_cells == null:
		_reason_box.visible = false
		return
	var m: MarketBase = market()
	var point: Vector3 = m.ground_point(_mouse)
	if point == Vector3.INF:
		return
	var s: Vector2i = d.turned_size(turn)
	var at: Vector2i = m.world.grid.cell_of(point) - Vector2i((s.x - 1) / 2, (s.y - 1) / 2)
	var why: StringName = m.world.grid.check(d, at, turn, moving)
	if blueprint and why == &"no_path":
		why = &""
	_cell = at
	var center: Vector3 = m.world.grid.piece_center(d, at, turn)
	center.y = m.world._floor_height(d, center)
	if _ghost != null:
		_ghost.position = center
		_ghost.rotation_degrees.y = [0.0, -90.0, 180.0, 90.0][turn % 4]
		MarketWorld._ghostify(_ghost, _red if why != &"" else (_blue if blueprint else _green))
	_draw_cells(d.footprint(at, turn), why == &"", d.front_cells(at, turn) if d.needs_path else [])
	_reason_box.visible = why != &""
	if why != &"":
		var r: Array = REASONS.get(why, ["close", String(why)])
		_reason.text = tr(String(r[1]))
		_reason_icon.texture = Icons.line_texture(String(r[0]))
		_reason_box.position = _mouse + Vector2(18, 12)


func _held_data() -> BuildPieceData:
	if moving != "":
		var p: Dictionary = market().world.grid.pieces.get(moving, {})
		return p.data if not p.is_empty() else null
	return selected


## The footprint's cells on the ground (green or red) and its front cells (a soft gold) where a path must be.
func _draw_cells(cells: Array[Vector2i], ok: bool, front: Array) -> void:
	var mesh := ImmediateMesh.new()
	var m: MarketBase = market()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2i in cells:
		_quad(mesh, m, c, Color(0.4, 1.0, 0.5, 0.45) if ok else Color(1.0, 0.3, 0.25, 0.5), 0.12)
	for c: Variant in front:
		_quad(mesh, m, c, Color(1.0, 0.82, 0.4, 0.4), 0.3)
	mesh.surface_end()
	_ghost_cells.mesh = mesh
	_ghost_cells.material_override = _vertex_material()


static func _quad(mesh: ImmediateMesh, m: MarketBase, c: Vector2i, col: Color, inset: float) -> void:
	var p: Vector2 = MarketGrid.ORIGIN + Vector2(c) * MarketGrid.CELL
	var h: float = maxf(m.terrain.height(p.x + 1.0, p.y + 1.0), LookDev.WATER_LEVEL) + 0.2 if m.terrain != null else 0.2  # (above the thickest tiles)
	var a := Vector3(p.x + inset, h, p.y + inset)
	var b := Vector3(p.x + MarketGrid.CELL - inset, h, p.y + inset)
	var cc := Vector3(p.x + MarketGrid.CELL - inset, h, p.y + MarketGrid.CELL - inset)
	var d := Vector3(p.x + inset, h, p.y + MarketGrid.CELL - inset)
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
	return _vmat


# --- actions (each a request; undo and redo replay them) -----------------------------------------------------------

func _try_place(from_click: bool) -> void:
	if selected == null:
		return
	var m: MarketBase = market()
	var point: Vector3 = m.ground_point(_mouse)
	if point == Vector3.INF:
		return
	var s: Vector2i = selected.turned_size(turn)
	var at: Vector2i = m.world.grid.cell_of(point) - Vector2i((s.x - 1) / 2, (s.y - 1) / 2)
	if not from_click and m.world.grid.check(selected, at, turn) != &"":
		return  # (painting paths: silently skip cells that can't take one)
	var r: BackendResult = await play.ask(&"place_piece", {"id": String(selected.id), "x": at.x, "z": at.y, "turn": turn,
		"blueprint": blueprint})
	if r.accepted:
		_undo.append({"do": "place", "uid": String(r.data.uid), "id": String(selected.id), "x": at.x, "z": at.y, "turn": turn, "bp": blueprint})
		_redo.clear()
		_after_change()
		play._sound(&"knock")
		if selected != null and not selected.ground and int(game.build_inventory.get(String(selected.id), 0)) <= 0 and from_click:
			pass  # (keep placing more of the same; Esc or right-click to stop)


func _drop() -> void:
	var m: MarketBase = market()
	var uid: String = moving
	var p: Dictionary = m.world.grid.pieces.get(uid, {})
	if p.is_empty():
		_cancel()
		return
	var from := Vector2i(p.at)
	var from_turn: int = int(p.turn)
	var r: BackendResult = await play.ask(&"move_piece", {"uid": uid, "x": _cell.x, "z": _cell.y, "turn": turn})
	if r.accepted:
		_undo.append({"do": "move", "uid": uid, "from": from, "from_turn": from_turn, "to": _cell, "turn": turn})
		_redo.clear()
		play._sound(&"knock")
	moving = ""
	_clear_ghost()
	_after_change()


func _store_hovered() -> void:
	var m: MarketBase = market()
	var uid: String = moving
	if uid.is_empty():
		var point: Vector3 = m.ground_point(_mouse)
		if point == Vector3.INF:
			return
		uid = m.world.uid_at(m.world.grid.cell_of(point))
	if uid.is_empty():
		return
	var p: Dictionary = m.world.grid.pieces.get(uid, {})
	var r: BackendResult = await play.ask(&"store_piece", {"uid": uid})
	if r.accepted:
		_undo.append({"do": "store", "id": String((p.data as BuildPieceData).id), "x": p.at.x, "z": p.at.y, "turn": int(p.turn), "bp": bool(p.bp)})
		_redo.clear()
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


func undo() -> void:
	if _undo.is_empty():
		return
	var a: Dictionary = _undo.pop_back()
	var ok: bool = false
	match String(a.do):
		"place":
			ok = (await play.ask(&"undo_place", {"uid": a.uid})).accepted
		"move":
			ok = (await play.ask(&"move_piece", {"uid": a.uid, "x": a.from.x, "z": a.from.y, "turn": a.from_turn})).accepted
		"store":
			var r: BackendResult = await play.ask(&"place_piece", {"id": a.id, "x": a.x, "z": a.z, "turn": a.turn, "blueprint": a.bp})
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
			var r: BackendResult = await play.ask(&"place_piece", {"id": a.id, "x": a.x, "z": a.z, "turn": a.turn, "blueprint": a.bp})
			ok = r.accepted
			if ok:
				a.uid = String(r.data.uid)
		"move":
			ok = (await play.ask(&"move_piece", {"uid": a.uid, "x": a.to.x, "z": a.to.y, "turn": a.turn})).accepted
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
		for c: Vector2i in d.footprint(p.at, p.turn):
			inside = inside and c.x >= lo.x and c.y >= lo.y and c.x <= hi.x and c.y <= hi.y
		if inside:
			clipboard.append({"id": String(d.id), "dx": (p.at as Vector2i).x - lo.x, "dz": (p.at as Vector2i).y - lo.y, "turn": int(p.turn)})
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
				_quad(mesh, m, Vector2i(x, y), Color(1.0, 0.85, 0.45, 0.32), 0.1)
	else:
		for e: Dictionary in clipboard:
			var d: BuildPieceData = MarketGrid.piece_data(StringName(e.id))
			var at: Vector2i = here + Vector2i(int(e.dx), int(e.dz))
			var ok: bool = m.world.grid.check(d, at, int(e.turn)) in [&"", &"no_path"]
			for c: Vector2i in d.footprint(at, int(e.turn)):
				_quad(mesh, m, c, Color(0.4, 1.0, 0.5, 0.45) if ok else Color(1.0, 0.3, 0.25, 0.5), 0.12)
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
			"turn": int(e.turn), "blueprint": blueprint}))
		if r.accepted:
			placed += 1
			_undo.append({"do": "place", "uid": String(r.data.uid), "id": e.id, "x": at.x, "z": at.y, "turn": int(e.turn), "bp": blueprint})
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


func _turn() -> void:
	turn = (turn + 1) % 4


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
	if overlay:
		_show_overlay(true)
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
			var c := Vector2i(x, y)
			var col := Color(0, 0, 0, 0)
			var k: String = grid.kind(c)
			if not grid.owned_cell(c):
				col = Color(0.04, 0.04, 0.1, 0.42)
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
	for id: String in MarketGrid.PLOTS:  # (land to buy: its price over its middle)
		if game.land_plots.has(id):
			continue
		var spec: Array = MarketGrid.PLOTS[id]
		var r: Rect2 = spec[0]
		var label := Label3D.new()
		label.name = "PlotPrice_%s" % id
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.fixed_size = true
		label.pixel_size = 0.0009
		label.font_size = 28
		label.outline_size = 8
		label.no_depth_test = true
		label.modulate = Color("ffe2a0")
		label.outline_modulate = Color(0.1, 0.06, 0.03)
		label.text = ("%d銭" % int(spec[1])) if game.level >= int(spec[2]) else (tr("Level %d") % int(spec[2]))
		var mid: Vector2 = r.get_center()
		label.position = Vector3(mid.x, 3.0, mid.y)
		m.add_child(label)
