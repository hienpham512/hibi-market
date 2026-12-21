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
	["ruin_temple", 37, 2, 0], ["ruin_temple_gate", 38, 13, 0],  # (polish-04 #26: centred on the north bridge, x 18)
]
const ROAD_CELLS: Array = [[0, 9, 36], [15, 17, 36], [19, 21, 36]]  # (x from, x to, z): the old road's tiles
## The pieces a new player is given to place for free (the first stall, a home, some path).
const STARTER_INVENTORY: Dictionary = {"dirt_path": 30}  # (D962: the stall and the home are bought: chapter 2 shows how)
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
var _grass_cells: Dictionary = {}  # cell -> [Vector2i(tile, instance)] under it
var _grass: MultiMesh  # (the first tile: whether there is grass at all)
var _grass_tiles: Array[MultiMesh] = []  # (polish-03 #25: the grass split into tiles, MultiMeshChunks)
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
	state.town_seeded = false  # (the old town is placed on the market's first load, on the real terrain)


## D462: the first build is under way (while loading it spreads over frames; the market waits for it).
var building: bool = false


func _ready() -> void:
	grid = MarketGrid.new(market.terrain)
	for p: Variant in game.market_pieces.duplicate():  # (polish-03: a build session left unfinished: its unpaid cart goes)
		if bool(p.get("bp", false)) and bool(p.get("cart", false)):
			game.market_pieces.erase(p)
	_blue = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = GHOST_SHADER
	_blue.shader = sh
	BuildBudget.defer(_index_grass)
	building = true
	await rebuild_all()
	if not game.town_seeded:
		_seed_town()
		game.town_seeded = true
		await rebuild_all()
	if game.town_extras < TOWN_EXTRAS:  # (D216: what the town gained later, added once to every game where there is room)
		_seed_extras()
		game.town_extras = TOWN_EXTRAS
		await rebuild_all()
	building = false


# --- the whole market ------------------------------------------------------------------------------------------------

func rebuild_all() -> void:
	for uid: String in nodes.keys():
		_despawn(uid)
	grid.clear_pieces()
	grid.owned = game.land_plots
	grid.waters = game.water_plots  # (D619; D640: the parts bought)
	for p: Variant in game.market_pieces.duplicate():  # (D462: a copy: while loading, the loop pauses between pieces)
		await _spawn(p)
		await BuildBudget.pause()
	refresh_network()


## Brings the scene in line with the save after a change (cheap: only the pieces that differ are rebuilt).
func sync() -> void:
	grid.owned = game.land_plots
	grid.waters = game.water_plots  # (D619; D640: the parts bought)
	var wanted: Dictionary = {}
	for p: Variant in game.market_pieces:
		wanted[String(p.uid)] = p
	for uid: String in nodes.keys():
		var have: Dictionary = grid.pieces.get(uid, {})
		var want: Variant = wanted.get(uid)
		if want == null or have.is_empty() or Vector2i(int(want.x), int(want.z)) != have.at or int(want.turn) != int(have.turn) \
				or bool(want.get("bp", false)) != bool(have.bp) or int(want.get("q", -1)) != int(have.get("q", -1)) \
				or float(want.get("size", 1.0)) != float(have.get("size", 1.0)) or String(want.get("water", "under")) != String(have.get("water", "under")) \
				or float(want.get("ox", 0.0)) != float(have.get("ox", 0.0)) or float(want.get("oz", 0.0)) != float(have.get("oz", 0.0)):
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
	var host: String = String(p.get("on", ""))
	var surface: String = String(p.get("surface", ""))
	grid.add(uid, d, at, turn, bp, host, surface, int(p.get("q", -1)))
	grid.pieces[uid]["size"] = float(p.get("size", 1.0))  # (D570: what it was built with, for sync())
	grid.pieces[uid]["water"] = String(p.get("water", "under"))
	grid.pieces[uid]["ox"] = float(p.get("ox", 0.0))
	grid.pieces[uid]["oz"] = float(p.get("oz", 0.0))
	var center: Vector3 = grid.piece_center(d, at, turn, int(grid.pieces[uid].q))
	center.x += float(p.get("ox", 0.0))  # (D576: exactly where it was set down)
	center.z += float(p.get("oz", 0.0))
	center.y = _floor_height(d, center, String(p.get("water", "under")))  # (D570: on the water or under it; D576 under by default)
	var size: float = float(p.get("size", 1.0))
	if not host.is_empty():  # (polish-01 item 39: on its host's surface)
		center = _on_surface(host, surface, center)
	var yaw: float = model_yaw(d, turn) - float(game.rotations.get(uid, 0.0))  # (D252: a decoration's free turn)
	var town: TownBuildingData = game.town_types.get(d.town) as TownBuildingData if d.town != &"" else null
	if town != null and not bp:  # (a building of the town: a BuildingSlot the game's systems know)
		var slot := BuildingSlot.new()
		slot.id = StringName(uid)
		slot.display_name = d.display_name
		for path: String in d.models:
			var lv_scene := load(path) as PackedScene
			if lv_scene != null:
				slot.levels.append(lv_scene)
		slot.position = center
		slot.yaw_degrees = yaw
		slot.level = clampi(game.building_level(&"market", StringName(uid), 1), 1, slot.levels.size())
		slot.in_menu = town.kind == TownBuildingData.Kind.SHOP
		slot.level_forward = Array([0.0, 0.0, 0.0, 0.0], TYPE_FLOAT, &"", null)
		var depth: float = float(d.hsize(0).y) * MarketGrid.HALF * 0.5 if d.half() else float(d.size.y) * MarketGrid.CELL * 0.5  # (#1)
		slot.buy_distance = Array([depth + 0.7, depth + 0.7, depth + 0.7, depth + 0.7], TYPE_FLOAT, &"", null)
		slot.set_meta(&"type", town)
		slot.set_meta(&"piece", d)
		slot.set_meta(&"size", size)  # (D570: the player's size)
		market.layout.buildings.append(slot)
		await market._build_building(slot)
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
	model.scale = Vector3.ONE * size * d.model_scale  # (D570: the player's size; D795: the building's own scale)
	var seat_points: Array[Vector3] = Seats.collect(model)  # (D487: its real seats, before MeshMerge joins their meshes)
	if bp and not bool(p.get("cart", false)):  # (polish-03: the cart's pieces look as they will once paid)
		_ghostify(model, _blue)
	else:
		RealGreenery.swap(model)  # (D202: its flat greenery made real)
		market.decks_changed()  # (D211)
		market.set_glows(model, ToonMaterials.apply(model))  # (where the lantern light pool goes: RichLight; #5 its own space)
		MeshMerge.merge(model)  # (fewer draw calls: D110)
		_set_draw_range(model, d)
		if surface in ["deck", "rail", "rim", "water"] and not (market.glow_points[model] as Array).is_empty():
			_add_reflection(model, center)  # (polish-01 item 39: its light on the water at night)
		if d.bridge:
			await market.bank_bridge(model)  # (D218: its ends meet the land)
	nodes[uid] = model
	if not bp and (d.category == BuildPieceData.Category.SERVICE or d.id in [&"ruin_temple", &"inari_shrine"]):
		# (D675: the pharmacy, the guard post, the land office, the temple…: their name and picture over them)
		var banner := NameBanner.make(d.display_name, Icons.best(d.icon) if not d.icon.is_empty() else null,
			NameBanner.Style.ATTRACTION if d.id in [&"ruin_temple", &"inari_shrine"] else NameBanner.Style.SERVICE, String(d.id))
		model.add_child(banner)
		banner.fit_over.call_deferred(model)
	if not bp and (d.category == BuildPieceData.Category.DECORATION or d.category == BuildPieceData.Category.SERVICE or d.id == &"ruin_temple"):
		var piece := PlacePiece.new()  # (atmosphere and benches: the market's pieces list)
		if d.id == &"land_office":
			piece.set_meta(&"land_office", true)
		if d.id == &"bansho" or d.id == &"pharmacy" or d.id == &"ship_ticket_office" or d.id == &"guard_post" \
				or d.id == &"junk_dealer":  # (D258; D832; D1122; D1366)
			piece.set_meta(&"service", String(d.id))
		piece.set_meta(&"uid", uid)  # (D1122: which piece it is: a guard post's guards are placed by it)
		if d.id == &"town_hall":  # (D712: land deeds requested there)
			piece.set_meta(&"service", "town_hall")
		if d.id == &"ruin_temple":  # (D517: the temple, for wishes)
			piece.set_meta(&"service", "temple")
		piece.model = scene
		piece.position = center
		piece.yaw_degrees = yaw
		piece.atmosphere = d.atmosphere
		piece.tags = d.tags  # (polish-02 #39: shelter from the weather: covered, shade, cool)
		piece.kind = PlacePiece.Kind.BENCH if String(d.id).contains("bench") else (PlacePiece.Kind.LANTERN if String(d.id).contains("lantern") else PlacePiece.Kind.DECORATION)
		if not seat_points.is_empty():  # (D487: a chair, a stool, a rest pavilion's benches: places to sit, where they are)
			var seat_at: Array[Vector3] = []
			for sp: Vector3 in seat_points:
				seat_at.append(model.transform * sp)
			piece.set_meta(&"seats", seat_at)
			# (D733, the owner: "they sit on air": the seats were where the piece first stood; moved, it left them behind:
			# kept in the piece's own space too, read from where its model stands now)
			piece.set_meta(&"seats_local", seat_points.duplicate())
			piece.set_meta(&"seats_model", model)
			piece.kind = PlacePiece.Kind.BENCH
		market.layout.pieces.append(piece)
		market.piece_nodes.append(model)
		_pieces[uid] = piece
	if not bp and d.keeper != &"":
		_add_keeper(uid, d, center, yaw)


## Polish-03 #25 (the owner: "LOD and visibility ranges"): a small piece (a pot, a lantern, a bench, a sign) is not
## drawn past SMALL_RANGE from the camera, a middling one (a stall, a tree) past MID_RANGE; buildings always. Their
## meshes' own LODs (made on import) thin them out before that.
const SMALL_RANGE: float = 110.0
const MID_RANGE: float = 170.0


func _set_draw_range(model: Node3D, d: BuildPieceData) -> void:
	var span: float = maxf(d.base.x, d.base.y) if d.base != Vector2.ZERO else float(maxi(d.size.x, d.size.y)) * MarketGrid.CELL
	var reach: float = SMALL_RANGE if span <= 2.5 else (MID_RANGE if span <= 5.0 else 0.0)
	if reach <= 0.0 or d.bridge:
		return
	for g: Node in model.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visibility_range_end = reach
		(g as GeometryInstance3D).visibility_range_end_margin = 12.0


## D216 (the owner: the pharmacy is where the doctor works, "it is the sensei"): a building's keeper stands by its
## front, beside the door and facing the street, by day; she is kept out of the walking crowd while she is there.
var _keepers: Dictionary = {}  # uid -> MarketCharacter


func _add_keeper(uid: String, d: BuildPieceData, center: Vector3, yaw: float) -> void:
	if market.present_ids.has(d.keeper):
		return  # (already out in town: only one of her)
	var data := load("res://data/characters/%s.tres" % String(d.keeper)) as CastCharacterData
	if data == null or data.model == null:
		return
	var front := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(yaw))
	var side: Vector3 = front.cross(Vector3.UP).normalized()
	var depth: float = float(d.size.y) * MarketGrid.CELL * 0.5
	var c := MarketCharacter.new()
	c.name = "Keeper_%s" % String(d.keeper)
	c.model_scene = data.model
	c.colour_texture = data.colour_texture  # (D834)
	c.lighting = market.lighting
	c.pause_seconds = 9999.0
	# (D1071, the owner: "Ishida's bug: he disappears": a keeper was shown by day only and shrank away at nightfall, while
	# the place he keeps (the land office…) stays open at night with no one to take its night shift: he stays, always)
	c.shown = MarketCharacter.Shown.ALWAYS
	c.still_face = data.still_face
	c.shadow_size = 0.42 * data.height_m
	c.position = center + front * (depth + 1.1) + side * 1.2  # (out from under the eave, beside the door)
	c.set_meta(&"keeper", d.keeper)
	market.add_child(c)
	c.face_point = c.position + front * 3.0
	KeeperLife.attach(c)  # (D413: at work in front of the building: calling out, their own special, a wave)
	market.present_ids[d.keeper] = c
	_keepers[uid] = c


## A piece's model turn (degrees) for its grid turn. A bridge's model is long along its X but its footprint is long
## along the grid's Z (its ends on the banks, MarketGrid.check): it is turned a quarter more, so it crosses the water
## its footprint crosses (the owner, 9 Dec: "why do the bridges not cross the river?").
static func model_yaw(d: BuildPieceData, turn: int) -> float:
	return [0.0, -90.0, 180.0, 90.0][turn % 4] + (90.0 if d.bridge else 0.0)


# --- polish-01 item 39: a lantern over the water paints its light on it ----------------------------------------------

const REFLECTION_SHADER: Shader = preload("res://src/world/water/lantern_reflection.gdshader")
var _reflections: Array[MeshInstance3D] = []
var _reflect_wait: float = 0.0


## D857 (the owner: "what is the red line turning on the map? remove it"): what is aimed at the player's camera (the
## lanterns' streaks on the water) is on this layer, which the maps' cameras from above don't draw.
const VIEW_ONLY_LAYER: int = 1 << 18


## A warm streak on the water under a lantern on a deck, a rail, a pond's rim or the water (the look-dev river's cards),
## only where there is water below. It belongs to the lantern (goes when it goes).
func _add_reflection(model: Node3D, center: Vector3) -> void:
	if market.terrain == null or market.terrain.height(center.x, center.z) > LookDev.WATER_LEVEL - 0.05:
		return  # (land below: a pond's own water is part of its model, not lit this way)
	var card := MeshInstance3D.new()
	card.name = "WaterLight"
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.0, 3.6)
	card.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = REFLECTION_SHADER
	material.set_shader_parameter(&"strength", 2.0)
	card.material_override = material
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.layers = VIEW_ONLY_LAYER  # (D857: turned toward the player's camera: a map's camera from above saw red lines turning)
	card.top_level = true  # (on the water, upright whatever the lantern's turn)
	model.add_child(card)
	card.global_position = Vector3(center.x, LookDev.WATER_LEVEL + 0.02, center.z)
	# (D724, the owner: "moving a building in build mode, its water must move right away": the streak keeps its place
	# under the lantern, wherever the piece is moved)
	card.set_meta(&"under", model.global_transform.affine_inverse() * card.global_position)
	_reflections.append(card)
	_aim_reflection(card)


## The streak runs from under the lantern toward the camera (where a real reflection would show).
func _aim_reflection(card: MeshInstance3D) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var to_cam := Vector2(cam.global_position.x - card.global_position.x, cam.global_position.z - card.global_position.z)
	if to_cam.length() < 0.01:
		return
	to_cam = to_cam.normalized()
	var base: Vector3 = card.get_meta(&"base", card.global_position)
	var holder := card.get_parent() as Node3D
	if holder != null and card.has_meta(&"under"):
		base = holder.global_transform * (card.get_meta(&"under") as Vector3)
		base.y = LookDev.WATER_LEVEL + 0.02
	card.set_meta(&"base", base)
	card.global_rotation = Vector3(0, atan2(to_cam.x, to_cam.y), 0)
	card.global_position = base + Vector3(to_cam.x, 0, to_cam.y) * 1.8  # (it starts under the lantern)
	(card.material_override as ShaderMaterial).set_shader_parameter(&"toward_viewer", to_cam)


func _process(delta: float) -> void:
	_reflect_wait -= delta
	for card: MeshInstance3D in _reflections:  # (D724: a moved piece's streak follows it at once)
		if is_instance_valid(card) and card.get_parent() is Node3D and card.has_meta(&"under"):
			var holder := card.get_parent() as Node3D
			var want: Vector3 = holder.global_transform * (card.get_meta(&"under") as Vector3)
			var had: Vector3 = card.get_meta(&"base", want)
			if Vector2(want.x - had.x, want.z - had.z).length() > 0.05:
				_aim_reflection(card)
	if _reflect_wait > 0.0 or _reflections.is_empty():
		return
	_reflect_wait = 0.25  # (the camera turns slowly: four times a second is enough)
	for i: int in range(_reflections.size() - 1, -1, -1):
		var card: MeshInstance3D = _reflections[i]
		if not is_instance_valid(card):
			_reflections.remove_at(i)
			continue
		_aim_reflection(card)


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
		market.unbank_bridge(n)  # (D650: a bridge's ramps go with it; nothing for any other piece)
		n.queue_free()
	nodes.erase(uid)
	var keeper := _keepers.get(uid) as Node3D
	if keeper != null and is_instance_valid(keeper):
		market.present_ids.erase(keeper.get_meta(&"keeper", &""))
		keeper.queue_free()
	_keepers.erase(uid)


## Polish-01 item 39: where a piece sitting on a host stands. A deck: its walking height; a wall: on the ground at
## the host's front face; a rail, a counter, a fence top, a rim or water: on the host's own model just under it (the
## counter: its highest part below 1.5 m, not the roof).
func _on_surface(host: String, surface: String, center: Vector3) -> Vector3:
	var hp: Dictionary = grid.pieces.get(host, {})
	var node := nodes.get(host) as Node3D
	if hp.is_empty():
		return center
	match surface:
		"deck":
			center.y = market.walk_height(center.x, center.z)
			return center
		"wall":
			var front := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(model_yaw(hp.data, int(hp.turn))))
			return center + front * (MarketGrid.CELL * 0.5)
	if node == null or not is_instance_valid(node):
		return center
	var ground: float = center.y
	var best: float = -INF
	for m: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var tri: TriangleMesh = mi.mesh.generate_triangle_mesh()
		var inv: Transform3D = mi.global_transform.affine_inverse()
		var from: Vector3 = inv * Vector3(center.x, ground + 12.0, center.z)
		var dir: Vector3 = (inv.basis * Vector3.DOWN).normalized()
		var hit: Dictionary = tri.intersect_ray(from, dir)
		if hit.is_empty():
			continue
		var y: float = (mi.global_transform * (hit["position"] as Vector3)).y
		if surface == "counter" and y > ground + 1.5:
			continue
		best = maxf(best, y)
	if best > -INF:
		center.y = best
	return center


func _floor_height(d: BuildPieceData, center: Vector3, water: String = "under") -> float:
	if d.on_water or d.bridge:
		return LookDev.WATER_LEVEL if d.category == BuildPieceData.Category.BOAT or d.id == &"pier" or d.id == &"ruin_pier" or d.id == &"pier_platform" else 0.0
	var h: float = market.terrain.height(center.x, center.z) if market.terrain != null else 0.0
	if water == "under":  # (D570: set down on the bed under the water, by the player's choice)
		return h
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
	market.layout.walk_weights = net[2]  # (D1078: the streets the easy way, A*)
	market.layout._astar = null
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
	_grass_tiles.clear()
	for g: MultiMeshInstance3D in MultiMeshChunks.tiles(market, "Grass"):
		_grass_tiles.append(g.multimesh)
	if _grass_tiles.is_empty():
		return
	_grass = _grass_tiles[0]
	for t: int in _grass_tiles.size():
		var mm: MultiMesh = _grass_tiles[t]
		for i: int in mm.instance_count:
			if i % 1024 == 0:
				await BuildBudget.pause()  # (D462: while loading, the screen keeps its frames)
			var c: Vector2i = grid.cell_of(mm.get_instance_transform(i).origin)
			if not _grass_cells.has(c):
				_grass_cells[c] = []
			(_grass_cells[c] as Array).append(Vector2i(t, i))
	await _hide_grass()


## Polish-02 #6 (the owner: "no grass around objects… grass must grow right up to the base"): a ground tile (a path,
## paving) clears its whole cell; anything standing clears only where it touches the ground (its contact footprint,
## Overlap.footprint), never its cell or its bounds.
const GRASS_MARGIN: float = 0.06


func _hide_grass() -> void:
	if _grass == null:
		return
	var hide: Dictionary = {}  # Vector2i(tile, instance) -> true
	for c: Vector2i in grid.ground_at:
		var gp: Dictionary = grid.pieces.get(grid.ground_at[c], {})
		if gp.is_empty() or bool(gp.bp):
			continue
		for k: Variant in _grass_cells.get(c, []):
			hide[k] = true
	for uid: Variant in (nodes if PlaceBase.objects_clear_grass else {}):  # (D573: standing things leave the grass)
		await BuildBudget.pause()
		var node := nodes[uid] as Node3D
		var gp: Dictionary = grid.pieces.get(String(uid), {})
		if node == null or not is_instance_valid(node) or not node.is_inside_tree() or gp.is_empty() or (gp.data as BuildPieceData).ground:
			continue
		node.remove_meta(&"foot_key")
		var r: Rect2 = Overlap.footprint(node).grow(GRASS_MARGIN)
		if not r.has_area():
			continue
		var a: Vector2i = grid.cell_of(Vector3(r.position.x, 0, r.position.y))
		var b: Vector2i = grid.cell_of(Vector3(r.end.x, 0, r.end.y))
		for cx: int in range(a.x, b.x + 1):
			for cz: int in range(a.y, b.y + 1):
				for k: Variant in _grass_cells.get(Vector2i(cx, cz), []):
					var key: Vector2i = k
					var o: Vector3 = (_grass_saved[key] as Transform3D).origin if _grass_saved.has(key) else _grass_tiles[key.x].get_instance_transform(key.y).origin
					if r.has_point(Vector2(o.x, o.z)):
						hide[key] = true
	for k: Variant in _grass_saved.keys():  # (grass back where nothing stands now)
		var key: Vector2i = k
		if not hide.has(key):
			_grass_tiles[key.x].set_instance_transform(key.y, _grass_saved[key])
			_grass_saved.erase(key)
	for k: Variant in hide:
		var key: Vector2i = k
		if not _grass_saved.has(key):
			_grass_saved[key] = _grass_tiles[key.x].get_instance_transform(key.y)
			_grass_tiles[key.x].set_instance_transform(key.y, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), (_grass_saved[key] as Transform3D).origin))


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
			cover.set_pixel(c.x - MarketGrid.MIN.x, c.y - MarketGrid.MIN.y, Color.WHITE)
	# D1038 (the owner: "the tiles should go on under the gate"): a gate's own cells take the path that leads to it (the
	# kind most of the painted cells round it have), so the street runs on through it
	for uid: Variant in grid.pieces:
		var gp: Dictionary = grid.pieces[uid]
		var gd: BuildPieceData = gp.data
		if not (gd.id in [&"ruin_gate", &"ruin_temple_gate"]) or bool(gp.bp):
			continue
		var gate_cells: Array[Vector2i] = grid.cells_of(gd, gp.at, int(gp.turn))
		var votes: Dictionary = {}
		for gc: Vector2i in gate_cells:
			for dy: int in range(-2, 3):
				for dx: int in range(-2, 3):
					var nb: Vector2i = gc + Vector2i(dx, dy)
					if painted.has(nb) and not gate_cells.has(nb):
						votes[painted[nb]] = int(votes.get(painted[nb], 0)) + 1
		if votes.is_empty():
			continue
		var best: Variant = votes.keys()[0]
		for kv: Variant in votes:
			if int(votes[kv]) > int(votes[best]):
				best = kv
		for gc: Vector2i in gate_cells:
			if grid.inside(gc) and not painted.has(gc):
				painted[gc] = best
				cover.set_pixel(gc.x - MarketGrid.MIN.x, gc.y - MarketGrid.MIN.y, Color.WHITE)
	for c: Vector2i in painted:  # (the kind, and one ring around it for the soft edges)
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var n: Vector2i = c + Vector2i(dx, dy)
				if grid.inside(n) and (n == c or not painted.has(n)):
					kinds.set_pixel(n.x - MarketGrid.MIN.x, n.y - MarketGrid.MIN.y, Color8((int(painted[c]) + 1) * 17, 0, 0))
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
	var corner: Vector2 = MarketGrid.ORIGIN + Vector2(MarketGrid.MIN) * MarketGrid.CELL  # (polish-03 #25: from MIN)
	mat.set_shader_parameter(&"path_rect", Vector4(corner.x, corner.y, w * MarketGrid.CELL, h * MarketGrid.CELL))


# --- the old town a new market starts with (the owner, 7 Dec: "basic buildings, temple, bridges, trees, some
# decorations that the player can move after: the market empty looks weird") ------------------------------------

## A place by the gate kept free for the tutorial's first stall (cells x0, z0, x1, z1).
const TUTORIAL_SPOT: Rect2i = Rect2i(17, 31, 7, 5)


## Streets, the town hall, a shrine, bridges, trees and decorations, placed through the grid's rules on the real
## terrain (every one movable and storable like the player's own); the temple already stands on its hill.
func _seed_town() -> void:
	var owned_before: Array = grid.owned
	grid.owned = MarketGrid.PLOTS.keys()  # (the old town may stand beyond the land owned so far)
	for line: Array in [["stone_path", Vector2i(21, 26), Vector2i(21, 35)], ["stone_path", Vector2i(21, 37), Vector2i(21, 48)],
			["dirt_path", Vector2i(22, 36), Vector2i(24, 36)], ["cobbles", Vector2i(14, 44), Vector2i(20, 44)],
			["cobbles", Vector2i(22, 28), Vector2i(26, 28)], ["dirt_path", Vector2i(22, 48), Vector2i(30, 48)]]:
		_seed_line(String(line[0]), line[1], line[2])
	for y: int in range(38, 41):
		for x: int in range(22, 25):
			_seed_at("plaza", Vector2i(x, y), 0)
	for entry: Array in [["town_hall", Vector2i(14, 26), 8], ["inari_shrine", Vector2i(16, 47), 6], ["rest_pavilion", Vector2i(25, 44), 6],
			]:
		_seed_near(String(entry[0]), entry[1], int(entry[2]))
	_seed_bridges()
	# (D777, the owner: "remove all the default decorations in the farm and the market": none seeded)
	grid.owned = owned_before


## D216 (the owner: "add more default decorations and buildings to the market, like a pharmacy for the doctor, a
## school… make it beautiful"): the terakoya school on the open ground by the dirt lane, the pharmacy (kusuriya) beside
## the town hall, and more of the old town's life along the streets and round the plaza: lanterns, red tea benches,
## planters and flower pots, banners, wind chimes, a stone basin, a jizo, trees. Each goes to the nearest free spot
## (never on what the player built); what doesn't fit is left out.
const TOWN_EXTRAS: int = 12
## Polish-03 #3: the town's bridges, at the canal's crossings (where it narrows: tools/data/market_town.py BRIDGE_PINS).
const TOWN_BRIDGES: Array = [["arched_bridge", Vector2i(40, 16)], ["stone_bridge", Vector2i(42, 53)], ["stone_bridge", Vector2i(10, 44)]]


func _seed_extras() -> void:
	if game.town_extras < 1:
		_seed_extras_1()
	# (polish-01, the owner: "remove the market obstacles too": none seeded; old saves lose theirs in GameState)
	if game.town_extras < 3:  # (D229: the land office's board on the main street, by the gate)
		var owned_before: Array = grid.owned
		grid.owned = MarketGrid.PLOTS.keys()
		_seed_near("land_office", Vector2i(22, 31), 8)
		grid.owned = owned_before
	if game.town_extras < 4:  # (D258: the guard post, where lost belongings are returned, by the main street)
		var owned_before4: Array = grid.owned
		grid.owned = MarketGrid.PLOTS.keys()
		_seed_near("bansho", Vector2i(27, 33), 10)
		grid.owned = owned_before4
	if game.town_extras < 5:  # (polish-03 #3: every bridge really crosses the canal)
		_fix_bridges()
	if game.town_extras < 6:  # (polish-03 #27: the land office is a real building now, not a board)
		_rebuild_land_office()
	if game.town_extras < 7:  # (polish-04 #26: the temple's gate and hall on the north bridge's middle line)
		_remove_guard_willows()
		_centre_temple()
	if game.town_extras < 8:  # (D777: the town's default decorations go from every save; the player's own stay)
		_remove_default_decor()
	if game.town_extras < 10:  # (D985: the town hall off the main street's first tiles; D1096 again, to its left)
		_town_hall_off_paths()
	if game.town_extras < 12:  # (D1324: the pharmacy by the school)
		_pharmacy_by_school()


## D985 (the owner: "the town hall still stands on the tiles: put it aside"): the hall was seeded beside the main
## street, its footprint's corner on the street's first two tiles (the grid lets a building stand over a floor tile)
## It moves (its uid kept) to the nearest place where no path tile is under it and the grid takes it (a path at its
## front, as every building); none within 8 cells: it stays.
func _town_hall_off_paths() -> void:
	var uid: String = ""
	for p: Variant in game.market_pieces:
		if String(p.id) == "town_hall":
			uid = String(p.uid)
	if uid.is_empty() or not grid.pieces.has(uid):
		return
	var e: Dictionary = grid.pieces[uid]
	var d: BuildPieceData = e.data
	var turn: int = int(e.turn)
	var floor_cells: Dictionary = {}
	for other: Variant in grid.pieces:
		var oe: Dictionary = grid.pieces[other]
		if String(other) != uid and (oe.data as BuildPieceData).ground:
			for c: Vector2i in grid.cells_of(oe.data, oe.at, int(oe.turn)):
				floor_cells[c] = true
	var clear_of_paths := func(at: Vector2i) -> bool:  # (no path tile under it; its street runs along its front)
		for c: Vector2i in grid.cells_of(d, at, turn):
			if floor_cells.has(c):
				return false
		return true
	if clear_of_paths.call(e.at):
		return
	var owned_before: Array = grid.owned
	grid.owned = MarketGrid.PLOTS.keys()
	grid.town_seeding = true
	var from: Vector2i = e.at
	var found: bool = false
	# (D1096, the owner: "move the town hall to the left so it isn't on the tiles": straight left first (away from the
	# main street), then the nearest place round it)
	var tries: Array[Vector2i] = []
	for dx: int in range(1, 5):
		tries.append(Vector2i(-dx, 0))
	for dist: int in range(1, 9):
		for dy: int in range(-dist, dist + 1):
			for dx: int in range(-dist, dist + 1):
				if maxi(absi(dx), absi(dy)) == dist:
					tries.append(Vector2i(dx, dy))
	for off: Vector2i in tries:
		if found:
			continue
		var at: Vector2i = from + off
		var inside_tutorial: bool = false
		for c: Vector2i in grid.cells_of(d, at, turn):
			inside_tutorial = inside_tutorial or TUTORIAL_SPOT.has_point(c)
		if inside_tutorial or not clear_of_paths.call(at) or grid.check(d, at, turn, uid) != &"":
			continue
		grid.remove(uid)
		grid.add(uid, d, at, turn, false)
		for p: Variant in game.market_pieces:
			if String(p.uid) == uid:
				p["x"] = at.x
				p["z"] = at.y
		found = true
	grid.town_seeding = false
	grid.owned = owned_before


## D1241 (the owner: "put the pharmacy far away from the town hall: the sensei is standing inside the town hall"): the
## pharmacy was seeded beside the hall, facing it, and Midori-sensei stands out from its door: inside the hall. It moves
## (its uid kept) to the nearest place to PHARMACY_AT at least PHARMACY_CLEAR cells from the hall that the grid takes
## (its front on a path), on the player's own land first; none found: it stays.
const PHARMACY_CLEAR: int = 12
## D1324 (the owner: "move the pharmacy somewhere else", by the school): beside the terakoya school's south-west corner,
## its door on the school lane (a dirt tile or two laid to it when needed), in every save and in a new game.
const PHARMACY_AT := Vector2i(29, 50)
const PHARMACY_PATH_MOST: int = 4


func _pharmacy_by_school() -> void:
	var ph: String = ""
	for p: Variant in game.market_pieces:
		if String(p.id) == "pharmacy":
			ph = String(p.uid)
	if ph.is_empty() or not grid.pieces.has(ph):
		return
	var e: Dictionary = grid.pieces[ph]
	var d: BuildPieceData = e.data
	var owned_before: Array = grid.owned
	grid.town_seeding = true
	var spot: Array = []
	for lands: Array in [owned_before, MarketGrid.PLOTS.keys()]:  # (the player's own land first)
		grid.owned = lands
		spot = _spot_with_path(d, PHARMACY_AT, 6, ph)
		if not spot.is_empty():
			break
	if not spot.is_empty():
		var at: Vector2i = spot[0]
		var t: int = int(spot[1])
		grid.remove(ph)
		grid.add(ph, d, at, t, false)
		for q: Variant in game.market_pieces:
			if String(q.uid) == ph:
				q["x"] = at.x
				q["z"] = at.y
				q["turn"] = t
		_lay_town_path(spot[2], ph)
	grid.town_seeding = false
	grid.owned = owned_before


## The nearest place to `near` (within `radius`) where a building fits, its door on a path or a short dirt path
## (at most PHARMACY_PATH_MOST tiles) laid to it: [at, turn, route]; [] none.
func _spot_with_path(d: BuildPieceData, near: Vector2i, radius: int, ignore_uid: String = "") -> Array:
	for dist: int in radius + 1:
		for dy: int in range(-dist, dist + 1):
			for dx: int in range(-dist, dist + 1):
				if maxi(absi(dx), absi(dy)) != dist:
					continue
				var at: Vector2i = near + Vector2i(dx, dy)
				var best: Array = []  # (the turn needing the fewest path tiles here)
				for t: int in 4:
					var bad: bool = false
					for c: Vector2i in grid.cells_of(d, at, t):
						bad = bad or TUTORIAL_SPOT.has_point(c)
					if bad:
						continue
					var why: StringName = grid.check(d, at, t, ignore_uid)
					if why == &"":
						return [at, t, [] as Array[Vector2i]]
					if why == &"no_path":
						var route: Array[Vector2i] = grid.route_to_road(d, at, t, PHARMACY_PATH_MOST, ignore_uid)
						if not route.is_empty() and (best.is_empty() or route.size() < (best[2] as Array).size()):
							best = [at, t, route]
				if not best.is_empty():
					return best
	return []


## The town's own dirt path tiles (laid for `for_uid`, as a placed building's: D605).
func _lay_town_path(route: Array, for_uid: String) -> void:
	var path_d: BuildPieceData = MarketGrid.piece_data(&"dirt_path")
	for c: Variant in route:
		var uid := "s%d" % game.next_uid
		game.next_uid += 1
		game.market_pieces.append({"uid": uid, "id": "dirt_path", "x": int(c.x), "z": int(c.y), "turn": 0, "bp": false, "paid": 0, "laid_for": for_uid})
		grid.add(uid, path_d, c, 0, false)


func _pharmacy_away() -> void:
	var ph: String = ""
	var hall := Vector2i(-1000, -1000)
	for p: Variant in game.market_pieces:
		if String(p.id) == "pharmacy":
			ph = String(p.uid)
		elif String(p.id) == "town_hall":
			hall = Vector2i(int(p.x), int(p.z))
	if ph.is_empty() or not grid.pieces.has(ph):
		return
	var e: Dictionary = grid.pieces[ph]
	var at0: Vector2i = e.at
	if maxi(absi(at0.x - hall.x), absi(at0.y - hall.y)) >= PHARMACY_CLEAR:
		return  # (already well away)
	var d: BuildPieceData = e.data
	var owned_before: Array = grid.owned
	grid.town_seeding = true
	var done: bool = false
	for lands: Array in [owned_before, MarketGrid.PLOTS.keys()]:  # (the player's own land first)
		if done:
			break
		grid.owned = lands
		for dist: int in 15:
			if done:
				break
			for dy: int in range(-dist, dist + 1):
				for dx: int in range(-dist, dist + 1):
					if done or maxi(absi(dx), absi(dy)) != dist:
						continue
					var at: Vector2i = PHARMACY_AT + Vector2i(dx, dy)
					if maxi(absi(at.x - hall.x), absi(at.y - hall.y)) < PHARMACY_CLEAR:
						continue
					for t: int in 4:
						if done:
							break
						var bad: bool = false
						for c: Vector2i in grid.cells_of(d, at, t):
							bad = bad or TUTORIAL_SPOT.has_point(c)
						if bad or grid.check(d, at, t, ph) != &"":
							continue
						grid.remove(ph)
						grid.add(ph, d, at, t, false)
						for q: Variant in game.market_pieces:
							if String(q.uid) == ph:
								q["x"] = at.x
								q["z"] = at.y
								q["turn"] = t
						done = true
	grid.town_seeding = false
	grid.owned = owned_before


## D777 (the owner: "remove all the default decorations in the farm and the market"): the decorations the town seeded
## (their uids start "s"; the player's own never do) are taken away.
func _remove_default_decor() -> void:
	for p: Variant in game.market_pieces.duplicate():
		var d: Dictionary = p
		if String(d.get("uid", "")).begins_with("s") and String(d.get("id", "")).begins_with("decor_"):
			game.market_pieces.erase(d)


## Polish-04 #23 (the owner: "remove the willow trees under the guard post"): the town's own willows near it go.
func _remove_guard_willows() -> void:
	var post := Vector2i(27, 33)
	for p: Variant in game.market_pieces:
		if String(p.id) == "bansho":
			post = Vector2i(int(p.x), int(p.z))
	for p: Variant in game.market_pieces.duplicate():
		if String(p.id) == "decor_willow" and Vector2i(int(p.x), int(p.z)).distance_to(post) <= 8.0:
			game.market_pieces.erase(p)
			grid.remove(String(p.uid))


## Polish-04 #26 (the owner: "the bridge to the temple lines up with the middle of the temple gate"): the north bridge
## stands on cells 40–41 (its middle at x 18 m); an older save's temple and its gate were a metre west. They move one
## cell east when that is free (else they stay).
func _centre_temple() -> void:
	for p: Variant in game.market_pieces:
		var want: Dictionary = {"ruin_temple_gate": Vector2i(37, 13), "ruin_temple": Vector2i(36, 2)}
		var id: String = String(p.id)
		if want.has(id) and Vector2i(int(p.x), int(p.z)) == want[id]:
			p.x = int(p.x) + 1
	rebuild_all()


## Polish-03 #27: an older save's land office was a notice board (2 × 1); it is taken away and the office building
## (3 × 3) is set down as near its place as there is room, by the main street.
func _rebuild_land_office() -> void:
	var near := Vector2i(22, 31)
	for p: Variant in game.market_pieces.duplicate():
		if String(p.id) == "land_office":
			near = Vector2i(int(p.x), int(p.z))
			game.market_pieces.erase(p)
			grid.remove(String(p.uid))
	var owned_before: Array = grid.owned
	grid.owned = MarketGrid.PLOTS.keys()
	grid.town_seeding = true
	_seed_near("land_office", near, 12)
	grid.town_seeding = false
	grid.owned = owned_before


## Polish-03 #3 (the owner: "the bridge must cross the river fully, bank to bank"): an older save's bridges were set
## down where the canal was before it wound and widened (one beside the eastern river's pool, on dry land). Each that
## does not cross (MarketGrid.crossing) moves to the nearest real crossing; with none near, it goes back to the
## inventory. Then the town's bridges are set at the crossings where none stands yet.
func _fix_bridges() -> void:
	var owned_before: Array = grid.owned
	grid.owned = MarketGrid.PLOTS.keys()
	grid.town_seeding = true
	for p: Variant in game.market_pieces.duplicate():
		var d: BuildPieceData = MarketGrid.piece_data(StringName(p.id))
		if d == null or not d.bridge or bool(p.get("bp", false)):
			continue
		var uid := String(p.uid)
		var at := Vector2i(int(p.x), int(p.z))
		if grid.check(d, at, int(p.turn), uid) == &"":
			continue
		var spot: Vector3i = _nearest_crossing(d, at, uid, 14)
		if spot.z < 0:
			game.market_pieces.erase(p)
			grid.remove(uid)
			game.build_inventory[String(d.id)] = int(game.build_inventory.get(String(d.id), 0)) + 1
			continue
		p.x = spot.x
		p.z = spot.y
		p.turn = spot.z
		grid.remove(uid)
		grid.add(uid, d, Vector2i(spot.x, spot.y), spot.z, false)
	grid.town_seeding = false
	grid.owned = owned_before
	_seed_bridges()


## The town's bridges at their crossings, where no bridge stands within a few cells yet.
func _seed_bridges() -> void:
	var owned_before: Array = grid.owned
	grid.owned = MarketGrid.PLOTS.keys()
	grid.town_seeding = true
	for entry: Array in TOWN_BRIDGES:
		var near: Vector2i = entry[1]
		var taken: bool = false
		for uid: String in grid.pieces:
			var gp: Dictionary = grid.pieces[uid]
			if (gp.data as BuildPieceData).bridge and Vector2(gp.at).distance_to(Vector2(near)) <= 6.0:
				taken = true
		if not taken:
			_seed_near(String(entry[0]), near, 4)
	grid.town_seeding = false
	grid.owned = owned_before


## The nearest cell and turn where the bridge crosses (x, z, turn; turn -1: none within `radius`).
func _nearest_crossing(d: BuildPieceData, near: Vector2i, uid: String, radius: int) -> Vector3i:
	for dist: int in radius + 1:
		for dy: int in range(-dist, dist + 1):
			for dx: int in range(-dist, dist + 1):
				if maxi(absi(dx), absi(dy)) != dist:
					continue
				for t: int in 4:
					if grid.check(d, near + Vector2i(dx, dy), t, uid) == &"":
						return Vector3i(near.x + dx, near.y + dy, t)
	return Vector3i(0, 0, -1)


func _seed_extras_1() -> void:
	var owned_before: Array = grid.owned
	grid.owned = MarketGrid.PLOTS.keys()
	_seed_near("school", Vector2i(30, 45), 3)  # (the open ground by the dirt lane, its front on the lane)
	var ph_spot: Array = _spot_with_path(MarketGrid.piece_data(&"pharmacy"), PHARMACY_AT, 6)  # (D1324: by the school)
	if not ph_spot.is_empty():
		_seed_put("pharmacy", ph_spot[0], int(ph_spot[1]))
		var ph_uid: String = ""
		for q: Variant in game.market_pieces:
			if String(q.id) == "pharmacy":
				ph_uid = String(q.uid)
		_lay_town_path(ph_spot[2], ph_uid)
	# (D777: no default decorations)
	grid.owned = owned_before


func _seed_put(id: String, at: Vector2i, turn: int) -> void:
	var uid := "s%d" % game.next_uid
	game.next_uid += 1
	game.market_pieces.append({"uid": uid, "id": id, "x": at.x, "z": at.y, "turn": turn, "bp": false, "paid": 0})
	grid.add(uid, MarketGrid.piece_data(StringName(id)), at, turn, false)


func _seed_at(id: String, at: Vector2i, turn: int) -> bool:
	var d: BuildPieceData = MarketGrid.piece_data(StringName(id))
	if d == null or grid.check(d, at, turn) != &"":
		return false
	_seed_put(id, at, turn)
	return true


func _seed_line(id: String, a: Vector2i, b: Vector2i) -> void:
	var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	var c: Vector2i = a
	while true:
		_seed_at(id, c, 0)
		if c == b:
			break
		c += step


## The nearest spot to `near` where the piece can stand (any turn, its front on a path if it needs one), kept off the
## tutorial's spot by the gate.
func _seed_near(id: String, near: Vector2i, radius: int) -> bool:
	var d: BuildPieceData = MarketGrid.piece_data(StringName(id))
	if d == null:
		return false
	for dist: int in radius + 1:
		for dy: int in range(-dist, dist + 1):
			for dx: int in range(-dist, dist + 1):
				if maxi(absi(dx), absi(dy)) != dist:
					continue
				for t: int in 4:
					var at: Vector2i = near + Vector2i(dx, dy)
					var clear: bool = true
					for c: Vector2i in grid.cells_of(d, at, t):
						if TUTORIAL_SPOT.has_point(c):
							clear = false
					if clear and grid.check(d, at, t) == &"":
						_seed_put(id, at, t)
						return true
	return false


## The uid standing on a cell (objects first, then the ground tile), "" if none.
func uid_at(cell: Vector2i) -> String:
	return grid.uid_at_point(Vector3(grid.center(cell).x, 0.0, grid.center(cell).y))
