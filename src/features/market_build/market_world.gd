class_name MarketWorld
extends Node3D
## The market as the player built it (D75): every placed piece of the save (GameState.market_pieces) in the scene.
## Pieces with a town role (shops that sell, homes, attractions) become BuildingSlots of the market's layout, so the
## stores, upgrades, picking and customers keep working; decorations count for atmosphere (and benches are seats);
## blueprints are pale see-through ghosts. After every change the customers' walk network is rebuilt from the
## connected paths (MarketGrid.walk_network) and the grass is hidden under what stands on it.

## What a new save starts with: the story's ruins and the old road from the farm (id, x, z, turn).
const STARTING: Array = [
	["old_bridge", 10, 36, 1], ["ruin_gate", 18, 35, 1], ["ruin_pier", 25, 36, 3],
	["ruin_temple", 36, 2, 0], ["ruin_temple_gate", 37, 13, 0],
]
const ROAD_CELLS: Array = [[0, 9, 36], [15, 17, 36], [19, 21, 36]]  # (x from, x to, z): the old road's tiles
## The pieces a new player is given to place for free (the first stall, a home, some path).
const STARTER_INVENTORY: Dictionary = {"vegetable_stall": 1, "townhouse": 1, "dirt_path": 30}
const GHOST_SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.5, 0.75, 1.0, 0.35);
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = tint.rgb;
	ALPHA = tint.a + rim * 0.35;
}
"""

var market: MarketBase
var game: GameState
var grid: MarketGrid
var nodes: Dictionary = {}       # uid -> Node3D
var _slots: Dictionary = {}      # uid -> BuildingSlot
var _pieces: Dictionary = {}     # uid -> PlacePiece
var _grass_cells: Dictionary = {}  # cell -> [instance indexes] under it
var _grass: MultiMesh
var _grass_saved: Dictionary = {}  # instance -> its transform while hidden
var _blue: ShaderMaterial
var _paths_dirty: bool = true
## The path map's resolution: pixels per grid cell (the coverage is smoothed up from one pixel a cell).
const PATH_PX: int = 6


## A new save's market: the ruins and the road placed, the starter pieces given.
static func seed_new_game(state: GameState) -> void:
	state.market_pieces = []
	state.next_uid = 1
	for s: Array in STARTING:
		state.market_pieces.append({"uid": "f%d" % state.next_uid, "id": s[0], "x": s[1], "z": s[2], "turn": s[3], "bp": false, "paid": 0})
		state.next_uid += 1
	for r: Array in ROAD_CELLS:
		for x: int in range(int(r[0]), int(r[1]) + 1):
			state.market_pieces.append({"uid": "f%d" % state.next_uid, "id": "old_road", "x": x, "z": r[2], "turn": 0, "bp": false, "paid": 0})
			state.next_uid += 1
	state.build_inventory = STARTER_INVENTORY.duplicate()
	state.land_plots = ["west_town"]
	state.lots = {}


func _ready() -> void:
	grid = MarketGrid.new(market.terrain)
	_blue = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = GHOST_SHADER
	_blue.shader = sh
	_index_grass.call_deferred()
	rebuild_all()


# --- the whole market ------------------------------------------------------------------------------------------------

func rebuild_all() -> void:
	for uid: String in nodes.keys():
		_despawn(uid)
	grid.pieces.clear()
	grid.ground_at.clear()
	grid.object_at.clear()
	grid.owned = game.land_plots
	for p: Variant in game.market_pieces:
		_spawn(p)
	refresh_network()


## Brings the scene in line with the save after a change (cheap: only the pieces that differ are rebuilt).
func sync() -> void:
	grid.owned = game.land_plots
	var wanted: Dictionary = {}
	for p: Variant in game.market_pieces:
		wanted[String(p.uid)] = p
	for uid: String in nodes.keys():
		var have: Dictionary = grid.pieces.get(uid, {})
		var want: Variant = wanted.get(uid)
		if want == null or have.is_empty() or Vector2i(int(want.x), int(want.z)) != have.at or int(want.turn) != int(have.turn) \
				or bool(want.get("bp", false)) != bool(have.bp):
			_despawn(uid)
	for uid: String in wanted:
		if not nodes.has(uid):
			_spawn(wanted[uid])
	refresh_network()


func _spawn(p: Dictionary) -> void:
	var d: BuildPieceData = MarketGrid.piece_data(StringName(p.id))
	if d == null or d.models.is_empty():
		return
	var uid := String(p.uid)
	var at := Vector2i(int(p.x), int(p.z))
	var turn: int = int(p.turn)
	var bp: bool = bool(p.get("bp", false))
	grid.add(uid, d, at, turn, bp)
	var center: Vector3 = grid.piece_center(d, at, turn)
	center.y = _floor_height(d, center)
	var yaw: float = [0.0, -90.0, 180.0, 90.0][turn % 4]
	var town: TownBuildingData = game.town_types.get(d.town) as TownBuildingData if d.town != &"" else null
	if town != null and not bp:  # (a building of the town: a BuildingSlot the game's systems know)
		var slot := BuildingSlot.new()
		slot.id = StringName(uid)
		slot.display_name = d.display_name
		for path: String in d.models:
			var scene := load(path) as PackedScene
			if scene != null:
				slot.levels.append(scene)
		slot.position = center
		slot.yaw_degrees = yaw
		slot.level = clampi(game.building_level(&"market", StringName(uid), 1), 1, slot.levels.size())
		slot.in_menu = town.kind == TownBuildingData.Kind.SHOP
		slot.level_forward = Array([0.0, 0.0, 0.0, 0.0], TYPE_FLOAT, &"", null)
		var depth: float = float(d.size.y) * MarketGrid.CELL * 0.5
		slot.buy_distance = Array([depth + 0.7, depth + 0.7, depth + 0.7, depth + 0.7], TYPE_FLOAT, &"", null)
		slot.set_meta(&"type", town)
		slot.set_meta(&"piece", d)
		market.layout.buildings.append(slot)
		market._build_building(slot)
		_slots[uid] = slot
		nodes[uid] = market.building_nodes[slot.id]
		return
	if d.paint != -1:  # (painted into the ground: no model; the path map draws it)
		nodes[uid] = null
		_paths_dirty = true
		return
	var scene := load(d.models[0]) as PackedScene
	if scene == null:
		return
	var model: Node3D = scene.instantiate()
	model.name = "Piece_%s" % uid
	add_child(model)
	model.position = center
	model.rotation_degrees.y = yaw
	if bp:
		_ghostify(model, _blue)
	else:
		ToonMaterials.apply(model)
	nodes[uid] = model
	if not bp and (d.category == BuildPieceData.Category.DECORATION or d.category == BuildPieceData.Category.SERVICE):
		var piece := PlacePiece.new()  # (atmosphere and benches: the market's pieces list)
		piece.model = scene
		piece.position = center
		piece.yaw_degrees = yaw
		piece.atmosphere = d.atmosphere
		piece.kind = PlacePiece.Kind.BENCH if String(d.id).contains("bench") else (PlacePiece.Kind.LANTERN if String(d.id).contains("lantern") else PlacePiece.Kind.DECORATION)
		market.layout.pieces.append(piece)
		market.piece_nodes.append(model)
		_pieces[uid] = piece


func _despawn(uid: String) -> void:
	var gone: Dictionary = grid.pieces.get(uid, {})
	if not gone.is_empty() and (gone.data as BuildPieceData).paint != -1:
		_paths_dirty = true
	grid.remove(uid)
	if _slots.has(uid):
		market.layout.buildings.erase(_slots[uid])
		market.building_nodes.erase(StringName(uid))
		_slots.erase(uid)
	if _pieces.has(uid):
		var i: int = market.layout.pieces.find(_pieces[uid])
		if i >= 0:
			market.layout.pieces.remove_at(i)
			if i < market.piece_nodes.size():
				market.piece_nodes.remove_at(i)
		_pieces.erase(uid)
	var n: Node3D = nodes.get(uid) as Node3D
	if n != null and is_instance_valid(n):
		n.queue_free()
	nodes.erase(uid)


func _floor_height(d: BuildPieceData, center: Vector3) -> float:
	if d.on_water or d.bridge:
		return LookDev.WATER_LEVEL if d.category == BuildPieceData.Category.BOAT or d.id == &"pier" or d.id == &"ruin_pier" or d.id == &"pier_platform" else 0.0
	var h: float = market.terrain.height(center.x, center.z) if market.terrain != null else 0.0
	return maxf(h, LookDev.WATER_LEVEL + 0.05)


## A see-through look for blueprints and the ghost (every mesh drawn with `material`).
static func _ghostify(model: Node, material: Material) -> void:
	for m: Node in model.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = material
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- the customers' paths and the grass ----------------------------------------------------------------------------

func refresh_network() -> void:
	var net: Array = grid.walk_network()
	market.layout.walk_points = net[0]
	market.layout.walk_links = net[1]
	market.layout._links_cache.clear()
	if _paths_dirty:
		_paint_paths()
	if market.town_folk == null and not market.layout.walk_points.is_empty():
		market.town_folk = TownFolk.new()
		market.town_folk.name = "TownFolk"
		market.town_folk.market = market
		market.add_child(market.town_folk)
	_hide_grass()


func _index_grass() -> void:
	var g := market.get_node_or_null("Grass") as MultiMeshInstance3D
	if g == null:
		return
	_grass = g.multimesh
	for i: int in _grass.instance_count:
		var c: Vector2i = grid.cell_of(_grass.get_instance_transform(i).origin)
		if not _grass_cells.has(c):
			_grass_cells[c] = []
		(_grass_cells[c] as Array).append(i)
	_hide_grass()


func _hide_grass() -> void:
	if _grass == null:
		return
	var covered: Dictionary = {}
	for layer: Dictionary in [grid.ground_at, grid.object_at]:
		for c: Vector2i in layer:
			covered[c] = true
	for i: Variant in _grass_saved.keys():  # (grass back where nothing stands now)
		var c: Vector2i = grid.cell_of((_grass_saved[i] as Transform3D).origin)
		if not covered.has(c):
			_grass.set_instance_transform(int(i), _grass_saved[i])
			_grass_saved.erase(i)
	for c: Vector2i in covered:
		for i: Variant in _grass_cells.get(c, []):
			if not _grass_saved.has(i):
				_grass_saved[i] = _grass.get_instance_transform(int(i))
				_grass.set_instance_transform(int(i), Transform3D(Basis().scaled(Vector3.ONE * 0.0001), _grass_saved[i].origin))


## The painted paths: a coverage map (one pixel a cell, smoothed up so the outlines are soft and round) and a kind map
## (one pixel a cell, spread one cell outward so the soft edges know their paving), handed to the ground shader.
func _paint_paths() -> void:
	_paths_dirty = false
	var w: int = MarketGrid.SIZE.x
	var h: int = MarketGrid.SIZE.y
	var cover := Image.create_empty(w, h, false, Image.FORMAT_L8)
	var kinds := Image.create_empty(w, h, false, Image.FORMAT_L8)
	cover.fill(Color.BLACK)
	kinds.fill(Color.BLACK)
	var painted: Dictionary = {}
	for c: Vector2i in grid.ground_at:
		var p: Dictionary = grid.pieces.get(grid.ground_at[c], {})
		if p.is_empty() or bool(p.bp):
			continue
		var k: int = (p.data as BuildPieceData).paint
		if k >= 0:
			painted[c] = k
			cover.set_pixel(c.x, c.y, Color.WHITE)
	for c: Vector2i in painted:  # (the kind, and one ring around it for the soft edges)
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var n: Vector2i = c + Vector2i(dx, dy)
				if grid.inside(n) and (n == c or not painted.has(n)):
					kinds.set_pixel(n.x, n.y, Color8((int(painted[c]) + 1) * 17, 0, 0))
	var smooth: Image = cover.duplicate()
	smooth.resize(w * PATH_PX, h * PATH_PX, Image.INTERPOLATE_CUBIC)
	var softer: Image = smooth.duplicate()  # (once more down and up: rounder corners, softer outlines)
	softer.resize(w * 2, h * 2, Image.INTERPOLATE_BILINEAR)
	softer.resize(w * PATH_PX, h * PATH_PX, Image.INTERPOLATE_CUBIC)
	var mat: ShaderMaterial = market.ground_material
	if mat == null:
		return
	mat.set_shader_parameter(&"use_path_map", true)
	mat.set_shader_parameter(&"path_cover", ImageTexture.create_from_image(softer))
	mat.set_shader_parameter(&"path_kind", ImageTexture.create_from_image(kinds))
	mat.set_shader_parameter(&"path_rect", Vector4(MarketGrid.ORIGIN.x, MarketGrid.ORIGIN.y, w * MarketGrid.CELL, h * MarketGrid.CELL))


## The uid standing on a cell (objects first, then the ground tile), "" if none.
func uid_at(cell: Vector2i) -> String:
	return String(grid.object_at.get(cell, grid.ground_at.get(cell, "")))
