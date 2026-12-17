class_name PlaceBase
extends LookDev
## One of the two places (docs/world.md: the farm on the hill, the market on the water), built on the look-dev world
## (sky, sun, grass, lantern light, camera) from a PlaceLayout: its pieces and its buildings at any level.
## MarketBase and FarmBase add what is their own (the river and visitors; the stream and farm life).

## Where the depth fog starts and is full (metres from the camera).
const FOG_BEGIN: float = 70.0
const FOG_END: float = 460.0

## The player's game (set by the main scene before the place is added; null when a place runs on its own).
var game: GameState
## Which place this is (its key in the game's saved changes).
var place_id: StringName = &""
## The node of each layout piece (null where removed), in the layout's order.
var piece_nodes: Array[Node3D] = []
## Polish-03 #1: how many of the layout's pieces are its own (shipped, pre-placed): saved by index; the ones after
## them (the farm's extra plots, then the player's decorations) carry their own save entry (meta "entry").
var own_pieces: int = 0

## The layout's path (set by the place).
var layout_path: String = ""
var camera_limits_path: String = ""
var layout: PlaceLayout
## building id -> its model node.
var building_nodes: Dictionary = {}
var clears_grass: bool = false  # (D166: the farm keeps its full grass off what stands on it)
var _grass_index: Dictionary = {}  # MultiMesh -> {Vector2i cell: PackedInt32Array instances}
var weather: Weather
var ambient: AmbientLife
## Glowing parts of the placed models (node -> world points): where RichLight's lantern lights go.
var glow_points: Dictionary = {}  # node -> its glowing parts, in the node's OWN space (polish-02 #5: they move with it)


## Polish-02 #5: keeps a node's glowing parts (world points from ToonMaterials.apply) in its own space, so the light
## pool and the ground glow follow it when it is moved.
func set_glows(node: Node3D, world_points: Array[Vector3]) -> Array[Vector3]:
	var inv: Transform3D = node.global_transform.affine_inverse()
	var local: Array[Vector3] = []
	for p: Vector3 in world_points:
		local.append(inv * p)
	glow_points[node] = local
	return world_points
var rich_light: RichLight


## The layout as shipped (the place's own `layout` is a copy the player's changes go into).
var _shipped_layout: PlaceLayout
## D462: the place is built (while loading, building is spread over frames: Places waits for this).
var is_built: bool = false


func _ready() -> void:
	# (D1013: the people and animals here keep their room, never walking through each other; loaded by its path, so it
	# never waits on the editor's class list)
	var crowd: Node = (load("res://src/world/characters/crowd.gd") as GDScript).new()
	crowd.name = "Crowd"
	crowd.set(&"place", self)
	add_child(crowd)
	layout = load(layout_path) as PlaceLayout if not layout_path.is_empty() else null
	_shipped_layout = layout
	if layout != null:
		layout = layout.duplicate(true)  # (the player's own copy: their changes never touch the shipped layout)
		for i: int in range(layout.buildings.size() - 1, -1, -1):  # (D253: the counter-food factories are gone)
			if StallKitchen.RETIRED_WORKSHOPS.has(String(layout.buildings[i].id)):
				layout.buildings.remove_at(i)
		_apply_game()
	await BuildBudget.pause()
	await super._ready()
	if game != null and _hud != null:  # (in play the HUD shows the clock on glass)
		(_hud.get_parent() as Control).visible = false
	if game != null and lighting != null and camera != null:  # (seasons and weather: a look only, D97)
		weather = Weather.new()
		weather.name = "Weather"
		weather.lighting = lighting
		weather.camera = camera
		add_child(weather)
	if game != null and camera != null:  # (the lighting upgrade: D111; roofs always stay on)
		rich_light = RichLight.new()
		rich_light.name = "RichLight"
		rich_light.place = self
		add_child(rich_light)
		ambient = AmbientLife.new()  # (butterflies, fireflies, steam: D108)
		ambient.name = "AmbientLife"
		ambient.place = self
		add_child(ambient)
	if game != null and has_method(&"show_name") and not game.town_name.is_empty():  # (the player's name on the sign)
		BuildBudget.defer(Callable(self, &"show_name").bind(game.town_name))
	if layout != null and not layout.streets.is_empty():
		var rects: Array[Vector4] = []
		for r: Rect2 in layout.streets:
			rects.append(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
		ground_material.set_shader_parameter(&"streets", rects)
		ground_material.set_shader_parameter(&"street_count", mini(rects.size(), 32))
		var kinds := PackedInt32Array()
		for i: int in rects.size():
			kinds.append(layout.street_kinds[i] if i < layout.street_kinds.size() else 0)
		ground_material.set_shader_parameter(&"street_kinds", kinds)
		ground_material.set_shader_parameter(&"plaza_kind", layout.plaza_kind)
	_attach_lamps()
	if terrain != null:  # (a big world: clear near, misty mountains far away; the camera over the hills)
		camera.ground_height = terrain.height
		var env: Environment = world_environment.environment
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_depth_begin = FOG_BEGIN
		env.fog_depth_end = FOG_END
		env.fog_depth_curve = 1.3
		lighting.depth_fog = true
		lighting.apply_now()
	@warning_ignore("redundant_await")  # (a place may build over several frames: its override awaits)
	await _finish_build()
	is_built = true


## D462: a place's own last building step (may pause while loading); is_built is set after it.
func _finish_build() -> void:
	pass


## Polish-02 #5 (the owner: "when a lantern is moved, its light and glow must move with it; lights must be children of
## the object"): each lamp the place made at a glowing part becomes a child of the piece or building it lights.
func _attach_lamps() -> void:
	if lighting == null:
		return
	for light: OmniLight3D in lighting.lantern_lights():
		if not is_instance_valid(light):
			continue
		var best: Node3D = null
		var best_d: float = 1.4
		for node: Variant in glow_points:
			if not is_instance_valid(node):
				continue
			var n3 := node as Node3D
			for lp: Vector3 in glow_points[node]:
				var d: float = (n3.global_transform * lp).distance_to(light.global_position)
				if d < best_d:
					best_d = d
					best = n3
		if best != null:
			light.reparent(best, true)


## Pieces kept in the layout (their indices stay, so saves keep their fields) but not built: the owner (11 Dec) took
## the bamboo fence away from round the farm's field.
## Polish-01 item 27: the farm's old gathering spots are gone too (materials come from the Forest now).
## D777 (the owner: "remove all the default decorations in the farm and the market"): the farm layout's own
## decorations, benches, lanterns and trees are left out; what the game uses stays (the farmhouse, the storehouse, the
## well, the order board, the warehouse, the signpost, the bridge and the pier).
const FARM_KEEP: Array[String] = ["farm_farmhouse.glb", "farm_kura_storehouse.glb", "farm_well.glb", "farm_order_board.glb",
	"store_warehouse_tonya.glb", "farm_signpost.glb", "town_stone_bridge.glb", "pier_straight_a.glb"]


func _left_out(piece: PlacePiece) -> bool:
	if not self is FarmBase:
		return false
	# polish-04 #16 (the owner: "pens bring their own fences; remove the old fences around the default cow barn and
	# chicken coop"): the old paddock segments are left out (their places in the list stay: saves use the indices)
	if piece.kind == PlacePiece.Kind.GATHER:
		return true
	if piece.has_meta(&"entry"):
		return false  # (the player's own: kept)
	if piece.kind in [PlacePiece.Kind.DECORATION, PlacePiece.Kind.BENCH, PlacePiece.Kind.LANTERN, PlacePiece.Kind.TREE]:
		var path: String = piece.model.resource_path if piece.model != null else ""
		for keep: String in FARM_KEEP:
			if path.ends_with(keep):
				return false
		return true
	return false


func _build_props() -> Array[Vector3]:
	var glows: Array[Vector3] = []
	# The owner, 12 Dec ("the duplicated object in the market is still there; one in the save, two on the screen"):
	# only the layout's own pieces and buildings are built here. The market's _build_place sets up its MarketWorld,
	# which builds the player's pieces itself and adds them to the layout (for visitors, benches, picking); building
	# them again here drew a second copy of every one under the market, left standing when the first was moved.
	var own_pieces: Array[PlacePiece] = layout.pieces.duplicate() if layout != null else []
	var own_buildings: Array[BuildingSlot] = layout.buildings.duplicate() if layout != null else []
	@warning_ignore("redundant_await")  # (a place may build over several frames: its override awaits)
	glows.append_array(await _build_place())
	await BuildBudget.pause()
	await _grow_forest()
	await BuildBudget.pause()
	_build_backdrop()
	if game != null:
		BuildBudget.defer(DetailCull.watch.bind(self))  # (D456: tiny far things aren't drawn)
	if layout == null:
		push_warning("%s: no layout at %s" % [name, layout_path])
		return glows
	for piece: PlacePiece in own_pieces:
		await BuildBudget.pause()
		if piece.removed or _left_out(piece):
			piece_nodes.append(null)
			continue
		var at: Transform3D = piece.transform()
		if terrain != null and is_zero_approx(piece.position.y):  # (on dry land: its real height; over water, as given:
			var ground: float = terrain.height(at.origin.x, at.origin.z)  # a bridge's middle stands over the canal bed)
			if ground > WATER_LEVEL + 0.3:
				at.origin.y = ground
		glows.append_array(await _place_scene(piece.model, at, "Piece"))
		piece_nodes.append(get_child(get_child_count() - 1) as Node3D)
		apply_look(piece_nodes[-1], "piece:%d" % (piece_nodes.size() - 1))  # (D570: the player's size, on or under water)
		if piece.kind in [PlacePiece.Kind.DECORATION, PlacePiece.Kind.TREE, PlacePiece.Kind.WHEEL, PlacePiece.Kind.GATHER]:
			ground_contact(piece_nodes[-1], piece.model.resource_path if piece.model != null else "")
		if piece_nodes[-1] != null and (piece.kind == PlacePiece.Kind.GATHER or (self is ForestBase
				and piece.kind in [PlacePiece.Kind.TREE, PlacePiece.Kind.DECORATION])):
			# (D958: a gather spot (a tree, a rock, a fern) shown, hidden and sized only as a whole: its nested parts joined
			# too: the forest's ~2,900 pieces)
			MeshMerge.merge(piece_nodes[-1], true, false)
	for slot: BuildingSlot in own_buildings:
		await BuildBudget.pause()
		glows.append_array(await _build_building(slot))
	return glows


## What the place builds before its layout (the market's river, the farm's stream). Returns glowing parts.
func _build_place() -> Array[Vector3]:
	return []


## Far mountain ranges around the place (none without a terrain); the place may open a gap toward its sea.
func _build_backdrop() -> void:
	if terrain == null:
		return
	var backdrop := WorldBackdrop.new()
	backdrop.name = "Backdrop"
	backdrop.centre = terrain.centre
	_shape_backdrop(backdrop)
	add_child(backdrop)
	backdrop.build()


## A place's own touches on its far mountains (its sea gap, its volcano).
func _shape_backdrop(_backdrop: WorldBackdrop) -> void:
	pass


## Forests over the place's terrain (none without one), kept off the layout's areas.
func _grow_forest() -> void:
	if terrain == null:
		return
	var forest := WorldForest.new()
	forest.name = "Forest"
	for r: Rect2 in _no_grass():
		forest.keep_clear.append(r.grow(6.0))
	add_child(forest)
	await forest.grow(terrain, WATER_LEVEL)


func _camera_limits() -> CameraLimits:
	return load(camera_limits_path) as CameraLimits if not camera_limits_path.is_empty() else null


func _camera_start() -> Vector3:
	return layout.camera_start if layout != null else Vector3.ZERO


func _no_grass() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if layout != null:
		if layout.street.has_area():
			out.append(layout.street.grow(0.2))
		out.append_array(layout.no_grass)
	return out


## Shows a building at another level (a preview: upgrades are Milestone 2 gameplay). Returns the level shown.
func set_building_level(id: StringName, at_level: int) -> int:
	var slot: BuildingSlot = layout.building(id) if layout != null else null
	if slot == null:
		return 0
	var was: int = slot.level
	slot.level = clampi(at_level, 1, slot.levels.size())
	if game != null:
		game.building_levels["%s:%s" % [place_id, id]] = slot.level
	var old: Node3D = building_nodes.get(id) as Node3D
	if old != null:
		old.queue_free()
	_build_building(slot)
	if slot.level > was:  # (the upgrade moment: light, sparkles, the building springs up)
		var effect := UpgradeEffect.new()
		effect.building = building_nodes[id] as Node3D
		effect.size = _size_of(effect.building)
		effect.position = effect.building.position
		add_child(effect)
		focus_upgrade(effect.building)  # (D1082)
	return slot.level


const CONTACT_SHADER: Shader = preload("res://src/world/lighting/contact_shadow.gdshader")
const CONTACT_SKIP: Array[String] = ["fence", "bridge", "pier", "boat", "water", "path", "field", "paddy", "railing", "lot_"]
static var _contact_material: ShaderMaterial


## D130: a soft shaded patch of ground under a building or a big prop (not fences, bridges, water things), so it sits
## in the land. A child of the model: it turns and goes with it.
func ground_contact(model: Node3D, path: String) -> void:
	if model == null or model.get_node_or_null("Contact") != null:
		return
	var file: String = path.get_file().to_lower()
	for word: String in CONTACT_SKIP:
		if file.contains(word):
			return
	# D209 (the owner: "the footprint ground of the factories, coop and barn is too big; like Hay Day, only what is
	# needed"): the shade follows the building's own solid body, not its plants or yard
	var box: AABB = RealGreenery._core_box(model)
	var first: bool = box.size == Vector3.ZERO
	if first or maxf(box.size.x, box.size.z) < 0.9 or maxf(box.size.x, box.size.z) > 14.0:
		return
	if _contact_material == null:
		_contact_material = ShaderMaterial.new()
		_contact_material.shader = CONTACT_SHADER
	var disc := MeshInstance3D.new()
	disc.name = "Contact"
	var quad := PlaneMesh.new()
	quad.size = Vector2(box.size.x * 1.08 + 0.25, box.size.z * 1.08 + 0.25)
	disc.mesh = quad
	disc.material_override = _contact_material
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.position = Vector3(box.get_center().x, 0.04, box.get_center().z)
	model.add_child(disc)


## D166: hides the grass patches (and wild flowers) under what stands on the ground: the footprint of each of the
## node's meshes that reach down near the ground (walls, floors, decks, trunks, mounds; not roofs or leaves), grown a
## little so leaning blades stay out of it. The ground-contact shade is left out (it is wider than the thing).
## D573 (the owner: "after moving, the ground stays bare where it stood; the object's edge looks isolated: the ground
## shows in every empty space, the object just on top"): standing things no longer clear the grass (only paths and
## ground tiles replace it, in the market's own pass). Off: the grass grows everywhere, under and round them.
static var objects_clear_grass: bool = false


func clear_grass_under(node: Node3D) -> void:
	if node == null or not objects_clear_grass:
		return
	for mmi_name: String in ["Grass", "WildFlowers", "LongGrass", "Mushrooms"]:
		var g := get_node_or_null(mmi_name) as MultiMeshInstance3D
		if g == null or g.multimesh == null:
			continue
		var mm: MultiMesh = g.multimesh
		if not _grass_index.has(mm):
			var idx: Dictionary = {}
			for i: int in mm.instance_count:
				if i % 1024 == 0:
					await BuildBudget.pause()  # (D462: while loading, the screen keeps its frames)
				var o: Vector3 = mm.get_instance_transform(i).origin
				var c := Vector2i(floori(o.x), floori(o.z))
				if not idx.has(c):
					idx[c] = PackedInt32Array()
				(idx[c] as PackedInt32Array).append(i)
			_grass_index[mm] = idx
		var cells: Dictionary = _grass_index[mm]
		var hidden: Array = node.get_meta(&"grass_hidden", [])
		node.set_meta(&"grass_hidden", hidden)
		# polish-02 #6: only where it touches the ground (its contact footprint), never a merged mesh's whole bounds
		# (a roof's eaves, a tree's crown): the grass grows right up to its base
		node.remove_meta(&"foot_key")
		var foot: Rect2 = Overlap.footprint(node)
		for r: Rect2 in ([foot.grow(0.06)] if foot.has_area() and maxf(foot.size.x, foot.size.y) < 24.0 else []):
			for cx: int in range(floori(r.position.x), floori(r.end.x) + 1):
				for cz: int in range(floori(r.position.y), floori(r.end.y) + 1):
					var list: Variant = cells.get(Vector2i(cx, cz))
					if list == null:
						continue
					for i: int in list as PackedInt32Array:
						var t: Transform3D = mm.get_instance_transform(i)
						if r.has_point(Vector2(t.origin.x, t.origin.z)) and t.basis.get_scale().x > 0.0001:
							hidden.append([mm, i, t])  # (D742: kept, to grow back if it is moved)
							mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), t.origin))


## D742 (the owner: "moving a thing, everything attached to it moves too"): a building or piece moved in build mode: the
## grass it had cleared grows back, the grass where it stands now is cleared, its pond's hole in the ground follows it.
func moved(node: Node3D) -> void:
	if node == null:
		return
	for e: Variant in (node.get_meta(&"grass_hidden", []) as Array):
		var mm := (e as Array)[0] as MultiMesh
		if mm != null:
			mm.set_instance_transform(int(e[1]), e[2] as Transform3D)
	node.set_meta(&"grass_hidden", [])
	if clears_grass:
		clear_grass_under(node)
	for pl: Node in node.find_children("*", "", true, false):
		if pl is PondLife:
			(pl as PondLife).moved()


static func _in_plant(mi: Node, top: Node) -> bool:
	var p: Node = mi
	while p != null and p != top:
		if String(p.name).begins_with("Real_"):
			return true
		p = p.get_parent()
	return false


## A model's size (its meshes' bounds, world units).
static func _size_of(node: Node3D) -> Vector3:
	var box := AABB()
	var first: bool = true
	for m: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := m as MeshInstance3D
		var b: AABB = mesh.get_aabb()
		b = node.global_transform.affine_inverse() * mesh.global_transform * b
		box = b if first else box.merge(b)
		first = false
	return box.size if not first else Vector3(3, 4, 3)


## D564 (the owner: "after an upgrade the stalls, stores and restaurants get much bigger than their footprint");
## D567 ("the home looks too small for its footprint; the buildings aren't on their footprint: every object lands on the
## centre of its footprint and fits it, every level"): a market building scaled, up or down, so its whole model (props
## too) fills this share of its footprint on both sides (lv1, lv2, lv3+: an upgrade still grows), and moved so the
## model's middle sits on the footprint's middle (many models' bodies are off their origin).
const FOOTPRINT_SHARE: Array[float] = [0.8, 0.9, 1.0, 1.0]


## D570 (the owner: "each object 3-5 sizes; on water, under or upon it; the farm too"): a farm thing drawn at the size
## the player chose (times its own scale) and, when a water choice was made, on the water or set down under it.
## `key`: "building:<id>", "piece:<index>" or a tree's key. Absolute, so it may be applied again after a change.
func apply_look(node: Node3D, key: String) -> void:
	if node == null or game == null or place_id != &"farm":
		return
	if not node.has_meta(&"base_scale"):
		node.set_meta(&"base_scale", node.scale)
	var look: Dictionary = ((game.place_edits(&"farm").get("looks", {}) as Dictionary).get(key, {}) as Dictionary)
	node.scale = (node.get_meta(&"base_scale") as Vector3) * float(look.get("size", 1.0))
	if look.has("water") and terrain != null:
		var bed: float = terrain.height(node.position.x, node.position.z)
		if bed < WATER_LEVEL + 0.3:  # (over water; D576: under it unless set afloat)
			node.position.y = bed if String(look.get("water", "under")) == "under" else WATER_LEVEL


## A model's bounds in its own space (its meshes; the sign and the ground shade come after).
static func _local_box(node: Node3D) -> AABB:
	var box := AABB()
	var first: bool = true
	var inv: Transform3D = node.global_transform.affine_inverse()
	for m: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := m as MeshInstance3D
		var b: AABB = inv * mesh.global_transform * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


static func _fit_to_footprint(model: Node3D, d: BuildPieceData, level: int) -> void:
	if d == null:
		return
	var share: float = FOOTPRINT_SHARE[clampi(level - 1, 0, FOOTPRINT_SHARE.size() - 1)]
	var foot := Vector2(float(d.size.x), float(d.size.y)) * MarketGrid.CELL * share
	var box: AABB = _local_box(model)
	if box.size.x <= 0.0 or box.size.z <= 0.0:
		return
	var s: float = minf(foot.x / box.size.x, foot.y / box.size.z)
	model.scale = Vector3.ONE * s
	var mid := Vector3(box.position.x + box.size.x * 0.5, 0.0, box.position.z + box.size.z * 0.5)
	model.position -= model.basis * mid  # (its middle onto the footprint's middle: the basis turns and scales it)


## D675: the banner a building wears: a market place (not a home) by its kind's name and its goods' picture, a farm
## building by its own name and picture; null for none.
func _banner_for(slot: BuildingSlot) -> NameBanner:
	var t: TownBuildingData = slot.get_meta(&"type") as TownBuildingData if slot.has_meta(&"type") else null
	if t != null:
		if t.kind == TownBuildingData.Kind.HOME and not NameBanner.DESIGNS.has(String(t.id)):  # (D697: the ryokan has its sign)
			return null
		var pic: Texture2D = Icons.get_icon(BuildingEmblem._family_item(game, String(t.sells))) if t.kind == TownBuildingData.Kind.SHOP else null
		if pic == null and not t.icon.is_empty():
			pic = Icons.best(t.icon)
		# (D687: each kind its own sign: a restaurant's noren, an attraction's vermilion frame, a shop's kanban)
		var kind: NameBanner.Style = NameBanner.Style.ATTRACTION if t.kind == TownBuildingData.Kind.ATTRACTION \
			else (NameBanner.Style.RESTAURANT if StallKitchen.is_kitchen(game, t.id) else NameBanner.Style.SHOP)
		return NameBanner.make(t.display_name, pic, kind, String(t.id), t.emblem)  # (D697: its own sign)
	if self is FarmBase and not slot.has_meta(&"site"):
		var base: String = MarketRules.base_of(String(slot.id))
		var title: String = String(GamePlay.FARM_NAMES.get(base, slot.display_name))
		if title.is_empty():
			return null
		var pen: bool = MarketRules.ANIMALS.has(base)
		return NameBanner.make(title, Icons.best(String(GamePlay.FARM_ICONS.get(base, "build"))), NameBanner.Style.WORKSHOP,
			"" if pen else base, "", true)  # (D697: a pen keeps the straw-roped board; each workshop its own shape)
	return null


func _build_building(slot: BuildingSlot) -> Array[Vector3]:
	var model: Node3D = null
	var glows: Array[Vector3] = await _place_scene(slot.model_for(slot.level), slot.transform_for(slot.level), "Building_%s" % slot.id)
	model = get_child(get_child_count() - 1) as Node3D
	building_nodes[slot.id] = model
	if place_id == &"farm" and slot.has_meta(&"site") and model != null:
		model.scale = Vector3.ONE * FARM_SITE_SCALE  # (D214: a farm building's site only as big as what goes there)
	if model != null and place_id == &"farm" and not slot.has_meta(&"site"):  # (D894: the building's own size)
		var fbd: FarmBuildingData = MarketRules.farm_building(MarketRules.base_of(String(slot.id)))
		if fbd != null and not is_equal_approx(fbd.model_scale, 1.0):
			model.scale = Vector3.ONE * fbd.model_scale
	if model != null and slot.has_meta(&"piece") and slot.get_meta(&"piece") is BuildPieceData:  # (D922: a market piece's
		model.scale = Vector3.ONE * (slot.get_meta(&"piece") as BuildPieceData).model_scale  # own scale, as in hand)
	if model != null and slot.has_meta(&"size"):  # (D570: the player's size; D564/D567's fit to the footprint retired)
		model.scale = model.scale * float(slot.get_meta(&"size"))  # (D894: on the building's own size)
	elif model != null and place_id == &"farm":
		apply_look(model, "building:%s" % slot.id)  # (D570: a farm building's size, on or under water)
	ground_contact(model, "")
	if model != null and game != null and MarketRules.FACTORY_PRICE.has(MarketRules.base_of(String(slot.id))):  # (D190: a workshop at work)
		var life_ws := WorkshopLife.new()
		life_ws.name = "WorkshopLife"
		model.add_child(life_ws)
		life_ws.setup(model, game, String(slot.id))
	if model != null and model.find_child("PondArea", true, false) != null:  # (D181: a real pond's koi and clear water)
		var life := PondLife.new()
		life.name = "PondLife"
		model.add_child(life)
		life.setup(model, ground_material)
	if model != null and self is FarmBase and MarketRules.ANIMALS.has(String(slot.id)) and not slot.has_meta(&"site"):
		PenFence.add_to(model, String(slot.id))  # (polish-04 #16: the pen's own fence: it moves with it)
	if model != null and String(slot.id) == "bee_hives" and model.get_node_or_null("Bees") == null:
		model.add_child(BeeSwarm.make())  # (D488: bees round the hives, no fence)
	if clears_grass:
		clear_grass_under(model)
	if model != null and self is FarmBase:  # (D209, the owner: "remove the banners of the buildings and factories in the farm")
		for banner: Node in model.find_children("BannerPole*", "", true, false):
			banner.queue_free()
		for yard: Node in model.find_children("Yard*", "", true, false):  # (D209: no big earth patch: the grass comes up to it)
			yard.queue_free()
		for edge: Node in model.find_children("EdgeStone*", "", true, false):
			edge.queue_free()
	var signed: bool = false
	if model != null and game != null:  # (D675: its name and picture on a banner over it, glowing at night)
		var banner: NameBanner = _banner_for(slot)
		if banner != null:
			model.add_child(banner)
			banner.fit_over.call_deferred(model)
			signed = true
	if model != null and not (self is FarmBase) and not signed:  # (its own iconic sign: D88; D687: the banner carries it now)
		var emblem: BuildingEmblem = null if model.has_meta(&"own_sign") else BuildingEmblem.for_slot(slot, game)
		if emblem != null:
			emblem.name = "Emblem"
			model.add_child(emblem)
			emblem.fit_to(model)
	return glows


## Places a model with the toon look; returns its glowing parts.
func _place_scene(scene: PackedScene, at: Transform3D, node_name: String) -> Array[Vector3]:
	if scene == null:
		return []
	var model: Node3D = scene.instantiate()
	model.name = node_name
	# (it has its own shop sign: D115; or, D540, its own big signature on the roof: no signboard over it too)
	if model.find_child("Kanban*", true, false) != null or model.find_child("RoofIcon*", true, false) != null:
		model.set_meta(&"own_sign", true)
	add_child(model)
	model.transform = at
	if self is FarmBase:  # (D252: taken off before the parts are merged, else the merge keeps them: grass up to the walls)
		for n: Node in model.find_children("Yard*", "", true, false) + model.find_children("EdgeStone*", "", true, false) \
				+ model.find_children("BannerPole*", "", true, false):
			n.get_parent().remove_child(n)
			n.free()
	RealGreenery.swap(model)  # (D202: its flat greenery made real)
	decks_changed()  # (D211: a new bridge or pier to walk on)
	var glows: Array[Vector3] = ToonMaterials.apply(model)
	# (D734, the owner: "this stall sells food: why don't they sit and eat?": the stools that come with a building's art
	# are its own eating seats: read from their names before the merge joins them, kept in the model's space)
	var own_seats: Array[Vector3] = Seats.collect(model)
	if not own_seats.is_empty():
		model.set_meta(&"own_seats", own_seats)
	MeshMerge.merge(model)  # (fewer draw calls: D110)
	set_glows(model, glows)
	if scene.resource_path.get_file().contains("bridge"):
		await bank_bridge(model)  # (D218: its ends meet the land)
	return glows


## The owner, 12 Dec ("NPCs froze in build mode and stayed frozen after; in build mode, show no NPC"): every
## character of the place (visitors, town folk, keepers, helpers) hidden and stopped while building (`on` false),
## each put back as it was after; one that came in meanwhile is hidden too.
var _people_hidden: Dictionary = {}  # character -> [visible, process_mode]


func set_people_shown(on: bool) -> void:
	if not on:
		for c: Node in get_children():
			if c is MarketCharacter and not _people_hidden.has(c):
				_people_hidden[c] = [(c as Node3D).visible, c.process_mode]
				(c as Node3D).visible = false
				c.process_mode = Node.PROCESS_MODE_DISABLED
		return
	for c: Variant in _people_hidden.keys():
		if is_instance_valid(c):
			var was: Array = _people_hidden[c]
			(c as Node3D).visible = bool(was[0])
			(c as Node).process_mode = Node.PROCESS_MODE_INHERIT  # (characters always run with their place)
	_people_hidden.clear()


func people_hidden() -> bool:
	return not _people_hidden.is_empty()


## Is it night now (spirits at the market, the farm asleep)?
func is_night() -> bool:
	var h: float = lighting.hour()
	return h >= 19.0 or h < 5.0



# --- the player's game in this place --------------------------------------------------------------------------------

## The player's saved changes on the layout: building levels, moved / stored / added pieces, bought stalls.
func _apply_game() -> void:
	if game == null:
		return
	if place_id == &"market":  # (the town's lots: what the player built on each, or a building site)
		for slot: BuildingSlot in layout.buildings:
			configure_lot(slot)
	elif place_id == &"farm":
		# polish-03 #14 (the owner: "factories and animal pens are bought in Tama's store and placed with build mode"):
		# a farm building not built yet is not on the farm at all (no building site); one built stands where it was put
		for i: int in range(layout.buildings.size() - 1, -1, -1):
			var slot: BuildingSlot = layout.buildings[i]
			if MarketRules.FARM_BUILD.has(String(slot.id)) and not game.farm_built.has(String(slot.id)):
				layout.buildings.remove_at(i)
		for id: Variant in game.farm_built:
			if layout.building(StringName(id)) == null and MarketRules.FARM_BUILD.has(String(id)):
				var made: BuildingSlot = farm_building_slot(String(id))
				if made != null:
					layout.buildings.append(made)
	for slot: BuildingSlot in layout.buildings:
		slot.level = clampi(game.building_level(place_id, slot.id, slot.level), 1, maxi(1, slot.levels.size()))
	var e: Dictionary = game.place_edits(place_id)
	own_pieces = layout.pieces.size()
	for key: Variant in e.pieces:
		var i: int = int(key)
		if i < 0 or i >= layout.pieces.size():
			continue
		var v: Array = e.pieces[key]
		layout.pieces[i].position = Vector3(float(v[0]), layout.pieces[i].position.y, float(v[1]))
		layout.pieces[i].yaw_degrees = float(v[2])
		layout.pieces[i].removed = bool(v[3]) if v.size() > 3 else false
	if place_id == &"farm":  # (D216: the old orchard plots go; trees are planted anywhere now, D129. A plot with a tree keeps it)
		for i: int in layout.pieces.size():
			if layout.pieces[i].kind == PlacePiece.Kind.ORCHARD and not game.orchard.has("orchard:%d" % i):
				layout.pieces[i].removed = true
	for a: Variant in e.added:
		var d: Dictionary = a
		var scene := load(String(d.model)) as PackedScene
		if scene == null:
			continue
		var piece := PlacePiece.new()
		piece.model = scene
		piece.kind = int(d.get("kind", PlacePiece.Kind.DECORATION)) as PlacePiece.Kind
		piece.position = Vector3(float(d.x), 0, float(d.z))
		piece.yaw_degrees = float(d.yaw)
		piece.removed = bool(d.get("removed", false))
		piece.atmosphere = int(d.get("atmosphere", -1))
		piece.set_meta(&"entry", d)  # (polish-03 #1: its moves are saved into its own entry, never by index)
		layout.pieces.append(piece)
	for st: Variant in e.stalls:
		var d: Dictionary = st
		var slot := BuildingSlot.new()
		slot.id = StringName(d.id)
		for path: Variant in d.levels:
			var scene := load(String(path)) as PackedScene
			if scene != null:
				slot.levels.append(scene)
		if slot.levels.is_empty():
			continue
		slot.level = clampi(game.building_level(place_id, slot.id, 1), 1, slot.levels.size())
		slot.in_menu = false
		slot.buy_distance = [1.5, 1.8, 2.1, 2.3]
		slot.level_forward = [0.0, 0.0, 0.0, 0.0]
		layout.buildings.append(slot)
	for id: Variant in e.buildings:
		var slot: BuildingSlot = layout.building(StringName(id))
		if slot != null:
			var v: Array = e.buildings[id]
			slot.position = Vector3(float(v[0]), 0, float(v[1]))
			slot.yaw_degrees = float(v[2])


const LOT_MODEL: String = "res://assets/models/world/town_lot.glb"
## D214 (the owner: "the ground of the factories is too large, make it close"): the market's lot (5 x 4.4 m) drawn at
## this size as a farm building's site (3 x 2.6 m), about the building's own body.
const FARM_SITE_SCALE: float = 0.6


## A market slot as the player has it: the town building they chose there (its models, name, a store if it is a
## shop), or an empty lot (a building site). Slots remember they are lots (meta "lot").
func configure_lot(slot: BuildingSlot) -> void:
	slot.set_meta(&"lot", true)
	var t: TownBuildingData = game.lot_type(slot.id)
	slot.levels.clear()
	if t == null:
		slot.levels.append(load(LOT_MODEL) as PackedScene)
		slot.display_name = "Empty lot"
		slot.in_menu = false
		slot.level = 1
		slot.level_forward = Array([0.0, 0.0, 0.0, 0.0], TYPE_FLOAT, &"", null)
		slot.set_meta(&"type", null)
		return
	for path: String in t.levels:
		var scene := load(path) as PackedScene
		if scene != null:
			slot.levels.append(scene)
	slot.display_name = t.display_name
	slot.in_menu = t.kind == TownBuildingData.Kind.SHOP
	var forward: Array = [1.6, 1.2, 0.3, 0.0] if String(t.levels[0]).contains("/store_") else [0.0, 0.0, 0.0, 0.0]
	slot.level_forward = Array(forward, TYPE_FLOAT, &"", null)
	slot.buy_distance = Array([1.6, 1.8, 2.45, 2.65], TYPE_FLOAT, &"", null)
	slot.set_meta(&"type", t)


## Polish-03 #14: a farm building's slot made from its data (data/farm_buildings), standing where it was put (its
## saved place; else where the farm's first layout had it).
func farm_building_slot(id: String) -> BuildingSlot:
	var d: FarmBuildingData = MarketRules.farm_building(id)
	if d == null:
		return null
	var slot := BuildingSlot.new()
	slot.id = StringName(id)
	slot.display_name = d.display_name
	if MarketRules.copy_number(id) > 1:  # (D510: a copy, the same name)
		MarketRules.register_copy(id)
	for path: String in d.models:
		var scene := load(path) as PackedScene
		if scene != null:
			slot.levels.append(scene)
	if slot.levels.is_empty():
		return null
	slot.in_menu = false
	slot.buy_distance = [1.5, 1.8, 2.1, 2.3]
	slot.level_forward = [0.0, 0.0, 0.0, 0.0]
	slot.level = clampi(game.building_level(place_id, slot.id, 1), 1, slot.levels.size()) if game != null else 1
	# (D462: the shipped layout kept from _ready: loading it again here read the whole file from disk for every farm
	# building, 3 s at the start on a grown farm: the place's own copy is a duplicate, so the file was not kept)
	if _shipped_layout == null and not layout_path.is_empty():
		_shipped_layout = load(layout_path) as PlaceLayout
	var shipped: BuildingSlot = _shipped_layout.building(StringName(id)) if _shipped_layout != null else null
	if shipped != null:
		slot.position = shipped.position
		slot.yaw_degrees = shipped.yaw_degrees
		slot.buy_distance = shipped.buy_distance
		slot.level_forward = shipped.level_forward
	var e: Dictionary = game.place_edits(place_id) if game != null else {}
	if (e.get("buildings", {}) as Dictionary).has(id):
		var v: Array = e.buildings[id]
		slot.position = Vector3(float(v[0]), 0, float(v[1]))
		slot.yaw_degrees = float(v[2])
	return slot


## D860: a farm building sold (after the request was accepted): gone from the farm.
func remove_farm_building(id: String) -> void:
	var slot: BuildingSlot = layout.building(StringName(id))
	if slot != null:
		layout.buildings.erase(slot)
	var node := building_nodes.get(StringName(id)) as Node3D
	if node != null and is_instance_valid(node):
		node.queue_free()
	building_nodes.erase(StringName(id))


## Polish-03 #14: a farm building set down from build mode (after the request was accepted): on the farm, with the
## light moment.
func add_farm_building(id: String) -> void:
	if layout.building(StringName(id)) != null:
		return
	var slot: BuildingSlot = farm_building_slot(id)
	if slot == null:
		return
	layout.buildings.append(slot)
	_build_building(slot)
	var effect := UpgradeEffect.new()
	effect.building = building_nodes[slot.id] as Node3D
	effect.size = _size_of(effect.building)
	effect.position = effect.building.position
	add_child(effect)
	focus_upgrade(effect.building)  # (D1082)


## A farm building site built (after the request was accepted): its real models back, the light moment.
func build_on_site(slot_id: StringName) -> void:
	var slot: BuildingSlot = layout.building(slot_id)
	if slot == null or not slot.has_meta(&"site"):
		return
	slot.levels.clear()
	for scene: PackedScene in slot.get_meta(&"site"):
		slot.levels.append(scene)
	slot.remove_meta(&"site")
	slot.level = 1
	var old: Node3D = building_nodes.get(slot_id) as Node3D
	if old != null:
		old.queue_free()
	_build_building(slot)
	var effect := UpgradeEffect.new()
	effect.building = building_nodes[slot_id] as Node3D
	effect.size = _size_of(effect.building)
	effect.position = effect.building.position
	add_child(effect)
	focus_upgrade(effect.building)  # (D1082)


## Builds on a lot (after the request was accepted): the new building springs up with the light moment.
func build_on_lot(slot_id: StringName) -> void:
	var slot: BuildingSlot = layout.building(slot_id)
	if slot == null:
		return
	configure_lot(slot)
	slot.level = 1
	var old: Node3D = building_nodes.get(slot_id) as Node3D
	if old != null:
		old.queue_free()
	_build_building(slot)
	var effect := UpgradeEffect.new()
	effect.building = building_nodes[slot_id] as Node3D
	effect.size = _size_of(effect.building)
	effect.position = effect.building.position
	add_child(effect)
	focus_upgrade(effect.building)  # (D1082)


## D1082 (the owner: "when something is upgraded, the camera zooms in"): the camera glides to it and in close, so its
## light moment is seen (it stays there; the player moves on from it).
func focus_upgrade(node: Node3D) -> void:
	if node == null or not is_instance_valid(node) or camera == null or not is_inside_tree():
		return
	var at: Vector3 = node.global_position
	camera.target_position = Vector3(at.x, camera.target_position.y, at.z)
	# (D1084, the owner: "too close: zoom out more so the whole place is seen"): framed whole, a big one further out
	var big: float = _size_of(node).length()
	camera.target_zoom = clampf(0.28 + big * 0.008, 0.3, 0.45)


## Where the mouse points on the land (the terrain, or the ground plane), INF if at the sky.
func ground_point(screen: Vector2) -> Vector3:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return Vector3.INF
	var from: Vector3 = cam.project_ray_origin(screen)
	var dir: Vector3 = cam.project_ray_normal(screen)
	if terrain == null:
		if absf(dir.y) < 0.001:
			return Vector3.INF
		var t: float = -from.y / dir.y
		return from + dir * t if t > 0.0 else Vector3.INF
	var step: float = 0.5
	var prev: Vector3 = from
	for i: int in 900:
		var p: Vector3 = from + dir * (step * i)
		var h: float = maxf(terrain.height(p.x, p.z), WATER_LEVEL)
		if p.y <= h:
			return prev.lerp(p, 0.5)
		prev = p
	return Vector3.INF


## What is at a point on the land: the nearest building, field or piece within reach.
## Returns {type: "building", slot} or {type: "piece", index, piece} or {}.
func pick_at(point: Vector3, pieces_too: bool = true, reach: float = 2.6) -> Dictionary:
	if point == Vector3.INF or layout == null:
		return {}
	var best: Dictionary = {}
	var best_d: float = INF
	var flat := Vector2(point.x, point.z)
	for slot: BuildingSlot in layout.buildings:
		var node: Node3D = building_nodes.get(slot.id) as Node3D
		if node == null:
			continue
		var d: float = flat.distance_to(Vector2(node.position.x, node.position.z))
		if d < reach + 0.6 and d < best_d:
			best_d = d
			best = {"type": "building", "slot": slot}
	for i: int in layout.pieces.size():
		var piece: PlacePiece = layout.pieces[i]
		if piece.removed or i >= piece_nodes.size() or piece_nodes[i] == null:
			continue
		var field: bool = piece.kind == PlacePiece.Kind.FIELD or piece.kind == PlacePiece.Kind.PADDY
		if not field and not pieces_too:
			continue
		var d: float = flat.distance_to(Vector2(piece_nodes[i].position.x, piece_nodes[i].position.z))
		var r: float = 1.7 if field else 1.3
		if d < r and d < best_d:
			best_d = d
			best = {"type": "piece", "index": i, "piece": piece}
	return best


## The place's atmosphere: what its decorations, trees, lanterns and benches add up to.
func atmosphere() -> int:
	var total: int = 0
	if layout != null:
		for piece: PlacePiece in layout.pieces:
			if not piece.removed:
				total += piece.atmosphere_value()
	if game != null and place_id == &"market":  # (the broom and lantern spirits' work: D90)
		total += game.staff_bonus("atmosphere") + Attraction.set_bonus(game)  # (and complete decoration sets: D91)
		if lighting != null and lighting.current != null and lighting.current.lantern_glow > 0.3:
			for p: Variant in game.market_pieces:  # (polish-01 item 39: a lantern on a deck, rail, rim or water: light on water at night)
				if String((p as Dictionary).get("surface", "")) in ["deck", "rail", "rim", "water"] \
						and (String(p.id).contains("lantern") or String(p.id).contains("andon") or String(p.id).contains("toro")):
					total += 1
	return total


## D247 (the owner: "remove all floating text over objects, it looks bad"): what a harvest, a sale or a tip gives pops
## up as its picture with a small number beside it (no words), rising and fading (after an accepted answer: rule 7).
## `amount` may be "" (the picture alone).
func float_pop(at: Vector3, icon_id: String, amount: String = "", colour: Color = Color(1.0, 0.95, 0.85)) -> void:
	var tex: Texture2D = Icons.best(icon_id)
	if tex == null:
		if not amount.is_empty():
			float_text(at, amount, colour)
		return
	var pop := Node3D.new()
	add_child(pop)
	pop.position = at
	var pic := Sprite3D.new()
	pic.texture = tex
	pic.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pic.no_depth_test = true
	pic.render_priority = 4
	pic.pixel_size = 0.55 / maxf(1.0, float(tex.get_width()))
	if Icons.is_line(icon_id):
		pic.modulate = Color("fff1d6")
	pop.add_child(pic)
	if not amount.is_empty():
		var num := Label3D.new()
		num.text = amount
		num.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		num.font = UiStyle.TITLE_FONT  # (polish-01 item 3: the interface's number face (Hibi Town's), smaller)
		num.pixel_size = 0.0045
		num.font_size = 32
		num.outline_size = 9
		num.modulate = colour
		num.outline_modulate = Color(0.25, 0.14, 0.08)
		num.no_depth_test = true
		num.render_priority = 5
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		num.offset = Vector2(58, -4)
		pop.add_child(num)
	var t := create_tween().set_parallel()
	t.tween_property(pop, ^"position:y", at.y + 1.2, 1.3).set_ease(Tween.EASE_OUT)
	t.tween_property(pic, ^"modulate:a", 0.0, 0.9).set_delay(0.5)
	for n: Node in pop.get_children():
		if n is Label3D:
			t.tween_property(n, ^"modulate:a", 0.0, 0.9).set_delay(0.5)
	t.chain().tween_callback(pop.queue_free)


## A floating mark over something (a number, ♪, ♥, …): never words (D247), rising and fading.
func float_text(at: Vector3, text: String, colour: Color = Color(1.0, 0.92, 0.55)) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.006
	label.font_size = 44
	label.outline_size = 12
	label.modulate = colour
	label.outline_modulate = Color(0.25, 0.14, 0.08)
	label.no_depth_test = true
	add_child(label)
	label.position = at
	var t := create_tween().set_parallel()
	t.tween_property(label, ^"position:y", at.y + 1.4, 1.4).set_ease(Tween.EASE_OUT)
	t.tween_property(label, ^"modulate:a", 0.0, 1.4).set_delay(0.4)
	t.chain().tween_callback(label.queue_free)


## The player's name for the market and the farm on this place's sign (game-flow v3 section 0), over `at` (the market's
## old gate, the farm's signpost). D210 (the owner: "the market's name on the gate should be a design attached to the
## art, in a Japanese-style font"): a carved wooden signboard (kanban) hung under the beam by two cords: a dark
## lacquered board in a wooden frame, the name brushed on it in gold (Yuji Syuku, a brush font; other scripts fall back
## to the body font), readable from both sides.
const SIGN_FONT: String = "res://assets/fonts/sign/YujiSyuku-Regular.ttf"
const SIGN_FONT_SIZE: int = 72
const SIGN_PIXEL: float = 0.0062


func show_sign(sign_text: String, at: Node3D, height: float, forward: float = 0.0) -> void:
	if at == null or not is_instance_valid(at) or sign_text.strip_edges().is_empty():
		return
	var old: Node = at.get_node_or_null("NameSign")
	if old != null:
		old.free()
	var sign := Node3D.new()
	sign.name = "NameSign"
	at.add_child(sign)
	sign.position = Vector3(0, height, forward)
	var font: Font = _sign_font()
	var size: Vector2 = font.get_multiline_string_size(sign_text, HORIZONTAL_ALIGNMENT_CENTER, -1, SIGN_FONT_SIZE)
	var w: float = size.x * SIGN_PIXEL + 0.5
	var h: float = size.y * SIGN_PIXEL + 0.34
	var lacquer: Material = _sign_material("PlankSignLacquer__grain", Color(0.24, 0.15, 0.11))
	var frame: Material = _sign_material("BeamSignFrame__grain", Color(0.52, 0.36, 0.22))
	_sign_box(sign, Vector3(w, h, 0.07), Vector3.ZERO, lacquer)
	for sy: float in [-1.0, 1.0]:
		_sign_box(sign, Vector3(w + 0.14, 0.09, 0.11), Vector3(0, sy * (h / 2.0 + 0.02), 0), frame)
	for sx: float in [-1.0, 1.0]:
		_sign_box(sign, Vector3(0.09, h + 0.14, 0.11), Vector3(sx * (w / 2.0 + 0.02), 0, 0), frame)
		_sign_box(sign, Vector3(0.025, 0.45, 0.025), Vector3(sx * (w / 2.0 - 0.15), h / 2.0 + 0.27, 0), _sign_material("RopeSign", Color(0.70, 0.56, 0.36)))
	for side: float in [1.0, -1.0]:  # (brushed in gold on both faces)
		var label := Label3D.new()
		label.text = sign_text
		label.font = font
		label.font_size = SIGN_FONT_SIZE
		label.pixel_size = SIGN_PIXEL
		label.modulate = Color(0.98, 0.84, 0.50)
		label.outline_size = 0
		label.shaded = false
		label.double_sided = false
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector3(0, 0, side * 0.04)
		label.rotation.y = 0.0 if side > 0 else PI
		sign.add_child(label)


static var _font_cache: Font = null


static func _sign_font() -> Font:
	if _font_cache == null:
		var f := load(SIGN_FONT) as FontFile
		var body := load("res://assets/fonts/ui/nunito.ttf") as FontFile
		var v := FontVariation.new()
		v.base_font = f
		if body != null:
			v.fallbacks = [CurrencyGlyphs.font(), body]  # (polish-01 item 41: prices on signs show the coin)
		_font_cache = v
	return _font_cache


func _sign_material(name_with_look: String, colour: Color) -> Material:
	var src := StandardMaterial3D.new()
	src.albedo_color = colour
	return ToonMaterials.material_for(ToonMaterials.parse(name_with_look), src)


func _sign_box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)


# --- D211: where people stand ----------------------------------------------------------------------------------------
## The owner: "fix the bugs: characters walk on the water or under the ground; they must walk on the ground, and on the
## bridges instead of going through them (except the spirits that don't walk)". The height of the walkable surface at
## (x, z): the ground, or a bridge's, pier's or boardwalk's deck where one is (their upward faces, gathered into a grid).

const DECK_WORDS: Array[String] = ["bridge", "pier", "boardwalk", "deck", "jetty", "quay"]
const DECK_CELL: float = 0.25
var _decks: Dictionary = {}  # Vector2i cell -> deck height
var _decks_dirty: bool = true


func walk_height(x: float, z: float) -> float:
	_ensure_decks()
	var ground: float = terrain.height(x, z) if terrain != null else 0.0
	var cell := Vector2i(floori(x / DECK_CELL), floori(z / DECK_CELL))
	var deck: Variant = _decks.get(cell)
	return maxf(ground, float(deck)) if deck != null else ground


## Polish-02 #16: whether (x, z) is on a bridge's or pier's deck (walkers keep to its middle there: never on a rail).
func on_deck(x: float, z: float) -> bool:
	_ensure_decks()
	var ground: float = terrain.height(x, z) if terrain != null else 0.0
	var deck: Variant = _decks.get(Vector2i(floori(x / DECK_CELL), floori(z / DECK_CELL)))
	return deck != null and float(deck) > ground + 0.15


## D211, D252: whether the straight way from a to b (x, z) crosses water with no bridge or pier deck over it.
func crosses_water(a: Vector2, b: Vector2) -> bool:
	if terrain == null:
		return false
	var steps: int = maxi(1, ceili(a.distance_to(b) / 0.5))
	for i: int in steps + 1:
		var p: Vector2 = a.lerp(b, float(i) / float(steps))
		if walk_height(p.x, p.y) < LookDev.WATER_LEVEL + 0.02:
			return true
	return false


## D438 (the owner 13 Dec: "why are helpers walking under the water? they should walk like the NPCs"): the way from
## one spot to another along the place's paths, never across water without a bridge or deck (FarmLife's D252 way, for
## any place); the last leg is left out when it would cross water. Empty when no dry way is found.
func dry_route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var last := Vector2(from.x, from.z)
	if not crosses_water(last, Vector2(to.x, to.z)):
		out.append(to)  # (straight there is dry)
		return out
	if layout != null and not layout.walk_points.is_empty():
		for p: Vector2 in layout.path(last, Vector2(to.x, to.z), _wet_link):
			if not crosses_water(last, p):
				out.append(Vector3(p.x, 0, p.y))
				last = p
	if not crosses_water(last, Vector2(to.x, to.z)):
		out.append(to)
	return out


var _wet_links: Dictionary = {}  # (a * n + b) -> crosses water (cached; dropped when decks change)


func _wet_link(a: int, b: int) -> bool:
	var pts: PackedVector2Array = layout.walk_points
	var key: int = mini(a, b) * pts.size() + maxi(a, b)
	if not _wet_links.has(key):
		_wet_links[key] = crosses_water(pts[a], pts[b])
	return bool(_wet_links[key])


## Something was placed or removed: the decks are gathered again when next asked.
func decks_changed() -> void:
	_decks_dirty = true
	_wet_links.clear()  # (D438: a new bridge may open a way)
	if weather != null and weather.shelter != null:
		weather.shelter.mark_dirty()  # (D213: and what is under a roof)


## D462: each mesh's faces, read once (get_faces reads the mesh back from the graphics card: every bridge placed rebuilt
## the decks, 0.3 s each on a grown market). Meshes are shared and never change once made.
static var _faces: Dictionary = {}  # Mesh -> PackedVector3Array


static func _faces_of(mesh: Mesh) -> PackedVector3Array:
	if not _faces.has(mesh):
		_faces[mesh] = mesh.get_faces()
	return _faces[mesh]


func _build_decks() -> void:
	_build_decks_in(false)  # (never pauses: done at once)


## D575 (the owner: "every action in build mode is laggy": the decks were rebuilt at once after every change, 0.3-0.7
## s): the first map is built at once; after a change the old map keeps serving while a new one is built over the next
## frames (MESHES_A_FRAME a frame), then takes its place. A change meanwhile builds again after.
const MESHES_A_FRAME: int = 40
var _deck_building: bool = false
var _decks_built_once: bool = false


func _ensure_decks() -> void:
	if not _decks_dirty:
		return
	if not _decks_built_once or not is_inside_tree():
		_build_decks()
		return
	if not _deck_building:
		_rebuild_decks_later()


func _rebuild_decks_later() -> void:
	_deck_building = true
	_decks_dirty = false
	_deck_memo.clear()
	var layers: Dictionary = {}
	var seen_keys: Dictionary = {}
	var k: int = 0
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		k += 1
		if k % MESHES_A_FRAME == 0:
			await get_tree().process_frame
			if not is_inside_tree():
				_deck_building = false
				return
		if not is_instance_valid(node):
			continue
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or not _is_deck(mi):
			continue
		var cached: Dictionary = _deck_points(mi)
		seen_keys[mi.get_instance_id()] = true
		for e: Array in cached.pts:
			_add_layer_to(layers, e[0], float(e[1]))
	for key: Variant in _deck_cache.keys():
		if not seen_keys.has(key):
			_deck_cache.erase(key)
	var decks: Dictionary = {}
	await _resolve_into(layers, decks, true)
	if not is_inside_tree():
		_deck_building = false
		return
	_layers = layers
	_decks = decks
	_wet_links.clear()
	_deck_building = false
	if _decks_dirty:  # (changed again meanwhile)
		_rebuild_decks_later()


## A deck mesh's [cell, height] pairs, from the cache while its place and mesh are the same.
func _deck_points(mi: MeshInstance3D) -> Dictionary:
	var t: Transform3D = mi.global_transform
	var key: int = mi.get_instance_id()
	var cached: Dictionary = _deck_cache.get(key, {})
	if cached.is_empty() or cached.xf != t or cached.mesh != mi.mesh:
		var pts: Array = []
		var faces: PackedVector3Array = _faces_of(mi.mesh)
		for i: int in range(0, faces.size(), 3):
			var a: Vector3 = t * faces[i]
			var b: Vector3 = t * faces[i + 1]
			var c: Vector3 = t * faces[i + 2]
			var n: Vector3 = (b - a).cross(c - a)
			if n.length() < 0.00001 or absf(n.normalized().y) < 0.6:
				continue  # (only the walkable, near-level faces)
			_rasterise(a, b, c, pts)
		cached = {"xf": t, "mesh": mi.mesh, "pts": pts}
		_deck_cache[key] = cached
	return cached


## D462: the decks rebuilt; `pausing` (a bridge placed while loading) gives the loading screen its frames.
func _build_decks_in(pausing: bool) -> void:
	_decks_dirty = false
	_decks.clear()
	_layers.clear()
	_deck_memo.clear()  # (D575: worked out afresh each rebuild, once a node)
	var seen_keys: Dictionary = {}
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		if pausing:
			await BuildBudget.pause()
			if not is_inside_tree() or not is_instance_valid(node):
				if not is_inside_tree():
					return  # (the game reloaded meanwhile: this place is gone)
				continue  # (that part was freed while waiting)
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or not _is_deck(mi):
			continue
		# (D575: each deck's cells kept while it stays where it is: setting one thing down took 0.7 s, rasterising all
		# 145,000 deck triangles again; now only what moved or is new)
		var key: int = mi.get_instance_id()
		var cached: Dictionary = _deck_points(mi)
		seen_keys[key] = true
		for e: Array in cached.pts:
			_add_layer(e[0], float(e[1]))
	for key: Variant in _deck_cache.keys():  # (the gone ones let go)
		if not seen_keys.has(key):
			_deck_cache.erase(key)
	_resolve_layers()
	_decks_built_once = true


## Polish-02 #16 (the owner: "NPCs walk on the bridge railings"): every level surface found over a spot is kept; the
## deck is the one that carries on across its neighbours (a deck runs wide; a rail's top, a post's cap, a lantern's
## roof are narrow lines and dots above it), so walkers never step up onto a railing.
var _layers: Dictionary = {}  # Vector2i cell -> PackedFloat32Array of surface heights there


func _resolve_layers() -> void:
	_resolve_into(_layers, _decks, false)


## Each cell's walkable height: of its layers, the one most of its neighbours share (a bridge's deck, not its rail).
## `pausing`: a few thousand cells a frame (the rebuild in the background).
func _resolve_into(layers: Dictionary, decks: Dictionary, pausing: bool) -> void:
	var k: int = 0
	for cell: Vector2i in layers:
		k += 1
		if pausing and k % 4000 == 0:
			await get_tree().process_frame
			if not is_inside_tree():
				return
		var hs: PackedFloat32Array = layers[cell]
		var best: float = hs[0]
		var best_score: int = -1
		for h: float in hs:
			var score: int = 0
			for dx: int in range(-2, 3):
				for dz: int in range(-2, 3):
					if dx == 0 and dz == 0:
						continue
					var other: Variant = layers.get(cell + Vector2i(dx, dz))
					if other == null:
						continue
					for h2: float in other:
						if absf(h2 - h) < 0.12:
							score += 1
							break
			if score > best_score or (score == best_score and h < best):
				best = h
				best_score = score
		decks[cell] = best


func _is_deck(mi: MeshInstance3D) -> bool:
	return _deck_node(mi)


## D575 (the owner: "every build action is laggy": setting a thing down took 0.7 s, 0.48 s of it here): whether a node
## or any of its parents is a deck, each node worked out once per rebuild (thousands of meshes share their parents).
var _deck_memo: Dictionary = {}


func _deck_node(p: Node) -> bool:
	if p == null or p == self:
		return false
	var id: int = p.get_instance_id()
	if _deck_memo.has(id):
		return bool(_deck_memo[id])
	var n: String = String(p.name).to_lower()
	var path: String = p.scene_file_path.to_lower() if p.scene_file_path != "" else ""
	var deck: bool = false
	for w: String in DECK_WORDS:
		if n.contains(w) or path.contains(w):
			deck = true
			break
	if not deck:
		deck = _deck_node(p.get_parent())
	_deck_memo[id] = deck
	return deck


## D575: each deck mesh's [cell, height] pairs, by its instance, while its place and mesh stay the same.
var _deck_cache: Dictionary = {}


## A cell's height added to its layers (heights within 4 cm are one).
func _add_layer(cell: Vector2i, y: float) -> void:
	_add_layer_to(_layers, cell, y)


func _add_layer_to(layers: Dictionary, cell: Vector2i, y: float) -> void:
	var hs: PackedFloat32Array = layers.get(cell, PackedFloat32Array())
	for h: float in hs:
		if absf(h - y) < 0.04:
			return
	hs.append(y)
	layers[cell] = hs


func _rasterise(a: Vector3, b: Vector3, c: Vector3, out: Array) -> void:
	var lo := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.z, minf(b.z, c.z)))
	var hi := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.z, maxf(b.z, c.z)))
	for cx: int in range(floori(lo.x / DECK_CELL), floori(hi.x / DECK_CELL) + 1):
		for cz: int in range(floori(lo.y / DECK_CELL), floori(hi.y / DECK_CELL) + 1):
			var px: float = (cx + 0.5) * DECK_CELL
			var pz: float = (cz + 0.5) * DECK_CELL
			var y: Variant = _height_in(a, b, c, px, pz)
			if y == null:
				continue
			out.append([Vector2i(cx, cz), float(y)])


## The triangle's height at (x, z), null outside it.
static func _height_in(a: Vector3, b: Vector3, c: Vector3, x: float, z: float) -> Variant:
	var d: float = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
	if absf(d) < 0.000001:
		return null
	var l1: float = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d
	var l2: float = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d
	var l3: float = 1.0 - l1 - l2
	if l1 < -0.05 or l2 < -0.05 or l3 < -0.05:
		return null
	return l1 * a.y + l2 * b.y + l3 * c.y


# --- D218: bridges meet the land ----------------------------------------------------------------------------------
## The owner: "fix the land at the bridge's two ends: make it look connected, like a real bridge". At each end of a
## bridge whose deck stands above the land there, the bank is built up: the land itself rises to the deck's end along a
## strip as wide as the bridge and a few metres long, easing back into the ground round it (WorldTerrain.banks), so
## grass and paths run right up onto the bridge. The land is redrawn once after the bridges are in.
const BANK_LENGTH: float = 3.0
var _land_dirty: bool = false


func bank_bridge(model: Node3D) -> void:
	if model == null or terrain == null:
		return
	var inv: Transform3D = model.global_transform.affine_inverse()
	var box := AABB()
	var first := true
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.name == "Contact":
			continue
		var b: AABB = inv * mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	decks_changed()
	if BuildBudget.active:  # (D462: while loading, the decks rebuilt over several frames)
		await _build_decks_in(true)
	var half_width: float = box.size.z * 0.5 + 0.3
	for sx: float in [-1.0, 1.0]:
		# where the deck really ends (the model's box also holds its end stones and piers): walk out from the middle
		# while there is deck above the land
		var centre := Vector3(box.get_center().x, 0.0, box.get_center().z)
		var last: float = -1.0
		var deck: float = 0.0
		var d: float = 0.0
		while d <= box.size.x * 0.5 + 0.5:
			var p: Vector3 = model.global_transform * (centre + Vector3(sx * d, 0, 0))
			var h: float = _deck_at(p.x, p.z)
			if h - terrain.height_without_banks(p.x, p.z) > 0.06:
				last = d
				deck = h
			elif last >= 0.0 and d - last > 0.6:
				break
			d += 0.25
		if last < 0.0:
			continue
		var end_world: Vector3 = model.global_transform * (centre + Vector3(sx * last, 0, 0))
		var key: String = "%d:%d:%d" % [roundi(model.global_position.x * 10.0), roundi(model.global_position.z * 10.0), int(sx)]
		terrain.banks.erase(key)
		_land_dirty = true
		if deck - terrain.height_without_banks(end_world.x, end_world.z) < 0.08:
			continue  # (already on the land)
		var out_dir: Vector3 = (model.global_transform.basis * Vector3(sx, 0, 0)).normalized()
		var a := Vector2(end_world.x, end_world.z) - Vector2(out_dir.x, out_dir.z) * 0.4
		var b := Vector2(end_world.x, end_world.z) + Vector2(out_dir.x, out_dir.z) * BANK_LENGTH
		if terrain.height_without_banks(b.x, b.y) < LookDev.WATER_LEVEL:
			continue  # (D650: no land beyond this end, only water: no ramp of earth standing in it)
		terrain.banks[key] = [a, b, half_width, deck - 0.04]
	if _land_dirty:
		decks_changed()
		# (D462: while loading, once after the whole build: the bridges are placed over several frames, and each
		# frame's redraw rebuilt all the land, 0.3-0.6 s a bridge)
		BuildBudget.defer(_redraw_land)


## D650 (the owner: "what is this on the water, over the bridge's footprint? remove it"): a bridge moved or taken away
## takes its banks (the land raised to meet its ends) with it; before, the old ramp stayed standing in the water.
func unbank_bridge(model: Node3D) -> void:
	if model == null or terrain == null:
		return
	var prefix: String = "%d:%d:" % [roundi(model.global_position.x * 10.0), roundi(model.global_position.z * 10.0)]
	var gone: bool = false
	for key: Variant in terrain.banks.keys():
		if String(key).begins_with(prefix):
			terrain.banks.erase(key)
			gone = true
	if gone:
		_land_dirty = true
		decks_changed()
		_redraw_land()


## The deck's own height at (x, z) (a bridge's, pier's or boardwalk's walkable top), -INF where there is none.
func _deck_at(x: float, z: float) -> float:
	_ensure_decks()
	var deck: Variant = _decks.get(Vector2i(floori(x / DECK_CELL), floori(z / DECK_CELL)))
	return float(deck) if deck != null else -INF


## D462: the land is being redrawn (while loading, over several frames: Places waits for it).
var land_busy: bool = false


func _redraw_land() -> void:
	if not _land_dirty:
		return
	_land_dirty = false
	var land := get_node_or_null("Terrain") as MeshInstance3D
	if land != null and terrain != null:
		land_busy = true
		land.mesh = await terrain.build_mesh()
		land_busy = false
