class_name BuildingEmblem
extends Node3D
## A building's own iconic sign (the owner, 8 Dec: "buildings need their own iconic look, mix Hay Day and ancient
## Japanese styles"; D88): Hay Day's big product sign over the roof, made as a Japanese hanging signboard (kanban) —
## a wooden board under a little tiled roof, a round cream plaque with the goods' painted picture, the kanji brushed
## below in ink, red tassels at its foot, on two thin posts; it sways a little in the wind. Without a picture the kanji
## fills the board (a noodle shop's 麺, a bathhouse's ゆ). Built from simple meshes in the world's toon light.

const WOOD := Color(0.62, 0.42, 0.28)
const WOOD_DARK := Color(0.36, 0.24, 0.18)
const ROOF := Color(0.24, 0.27, 0.34)
const PLAQUE := Color(0.98, 0.93, 0.80)
const INK := Color(0.16, 0.10, 0.08)
const TASSEL := Color(0.86, 0.24, 0.20)
## Farm buildings: their kanji (their picture is their first product).
const FARM: Dictionary = {"sweets_kitchen": "菓", "tea_roaster": "茶", "tofu_press": "豆", "feed_mill": "飼", "grill": "焼", "sushi_bench": "寿", "noodle_stall": "麺", "smokehouse": "燻", "chicken_coop": "卵", "cow_barn": "乳", "fish_pond": "魚",
	"farm_store": "店"}

var _sway: Node3D
var _phase: float = 0.0


## The sign for a building, or null when it has none (homes, the town's ruins).
static func for_slot(slot: BuildingSlot, game: GameState) -> BuildingEmblem:
	var kanji: String = ""
	var icon: Texture2D = null
	var t: TownBuildingData = slot.get_meta(&"type") as TownBuildingData if slot.has_meta(&"type") else null
	if t != null:
		kanji = t.emblem
		if t.kind == TownBuildingData.Kind.SHOP and game != null:
			icon = Icons.get_icon(_family_item(game, String(t.sells)))
	elif FARM.has(String(slot.id)):
		kanji = String(FARM[String(slot.id)])
		if game != null:
			icon = Icons.get_icon("seed_bag" if slot.id == &"farm_store" else _product(game, String(slot.id)))
	if GameLanguage.current() != "ja":  # (no Japanese outside Japanese: the picture alone, or the place's name)
		kanji = "" if icon != null else (GameLanguage.t(t.display_name) if t != null else "")
	if kanji.is_empty() and icon == null:
		return null
	var e := BuildingEmblem.new()
	e._build(icon, kanji)
	return e


## The goods family's best-known item (the cheapest, unlocked first): its picture goes on the plaque.
static func _family_item(game: GameState, family: String) -> String:
	var best: ItemData = null
	for item: ItemData in game.items.values():
		if String(item.store) == family and (best == null or item.unlock_level < best.unlock_level
				or (item.unlock_level == best.unlock_level and String(item.id) < String(best.id))):
			best = item
	return String(best.id) if best != null else ""


static func _product(game: GameState, ws: String) -> String:
	var best: RecipeData = null
	ws = MarketRules.base_of(ws)  # (D510)
	for r: RecipeData in game.recipes.values():
		if String(r.workshop) == ws and (best == null or r.unlock_level < best.unlock_level):
			best = r
	return String(best.output) if best != null else ""


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY if ToonMaterials.soft_world else BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


static func _box(size: Vector3, at: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = at
	mi.material_override = _mat(c)
	return mi


func _build(icon: Texture2D, kanji: String) -> void:
	_phase = randf() * TAU
	_sway = Node3D.new()  # (D117: a kakekanban hanging from the eave on two cords, not a sign on posts over the roof)
	add_child(_sway)
	var h: float = 1.25 if icon != null else 0.9
	_sway.add_child(_box(Vector3(1.0, h, 0.09), Vector3(0, h / 2.0, 0), WOOD))  # (the board)
	_sway.add_child(_box(Vector3(1.08, 0.06, 0.13), Vector3(0, 0.03, 0), WOOD_DARK))  # (its foot rail)
	var roof := MeshInstance3D.new()  # (a little tiled roof over it)
	var prism := PrismMesh.new()
	prism.size = Vector3(1.3, 0.26, 0.34)
	roof.mesh = prism
	roof.position = Vector3(0, h + 0.13, 0)
	roof.material_override = _mat(ROOF)
	_sway.add_child(roof)
	for side: int in 2:  # (both faces painted: it reads from any side the camera turns to)
		var face := Node3D.new()
		face.rotation_degrees = Vector3(0, 180.0 * side, 0)
		_sway.add_child(face)
		var word_y: float = h * 0.5
		if icon != null:
			var plaque := MeshInstance3D.new()  # (a round cream plaque with the goods' picture)
			var disc := CylinderMesh.new()
			disc.top_radius = 0.36
			disc.bottom_radius = 0.36
			disc.height = 0.04
			disc.radial_segments = 28
			plaque.mesh = disc
			plaque.rotation_degrees = Vector3(90, 0, 0)
			plaque.position = Vector3(0, h - 0.42, 0.06)
			plaque.material_override = _mat(PLAQUE)
			face.add_child(plaque)
			var pic := Sprite3D.new()
			pic.texture = icon
			pic.pixel_size = 0.56 / maxf(1.0, float(icon.get_width()))
			pic.position = Vector3(0, h - 0.42, 0.085)
			pic.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			pic.shaded = false
			pic.double_sided = false
			face.add_child(pic)
			word_y = 0.24
		if not kanji.is_empty():
			var word := Label3D.new()
			word.text = kanji
			word.font_size = 96 if icon != null else 150
			word.pixel_size = 0.0034 if kanji.length() == 1 else (0.0022 if kanji.length() <= 3 else clampf(0.0066 / kanji.length(), 0.0008, 0.0016))
			word.modulate = INK
			word.outline_size = 0
			word.position = Vector3(0, word_y if icon != null else h * 0.5, 0.05)
			word.double_sided = false
			face.add_child(word)

	for x: float in [-0.44, 0.44]:  # (red tassels at the foot)
		_sway.add_child(_box(Vector3(0.05, 0.2, 0.05), Vector3(x, -0.1, 0.02), TASSEL))
	var drop: float = h + 0.26 + 0.34  # (everything hangs below the pivot: the cords' top)
	for c: Node in _sway.get_children():
		(c as Node3D).position.y -= drop
	for x: float in [-0.34, 0.34]:  # (the two cords up to the eave)
		_sway.add_child(_box(Vector3(0.025, 0.36, 0.025), Vector3(x, -0.18, 0), WOOD_DARK))


## On a building's front, hanging from under its eave to one side of the way in (an old shop's kakekanban, D117).
func fit_to(model: Node3D) -> void:
	var box := AABB()
	var first: bool = true
	var to_local: Transform3D = model.global_transform.affine_inverse() if model.is_inside_tree() else Transform3D.IDENTITY
	for mi: Node in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.get_parent() == self or is_ancestor_of(m):
			continue
		var local: Transform3D = (to_local * m.global_transform) if model.is_inside_tree() else _relative(model, m)
		var b: AABB = local * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	var s: float = clampf(box.size.x / 6.0, 0.45, 0.6)  # (a shop sign's size: readable, never over the roof)
	scale = Vector3.ONE * s
	var top: float = minf(box.position.y + 2.35, box.position.y + box.size.y * 0.62)  # (just under a ground-floor eave)
	position = Vector3(box.get_center().x - box.size.x * 0.3, top, box.end.z - box.size.z * 0.12)


static func _relative(root: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


func _process(delta: float) -> void:
	_phase += delta
	if _sway != null:
		_sway.rotation.x = sin(_phase * 1.3) * 0.035
