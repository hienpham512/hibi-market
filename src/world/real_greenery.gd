class_name RealGreenery
extends RefCounted
## D202 (the owner: "objects in the game that are flat and not redrawn in the realistic style, redraw all of them like
## the trees, crops, fish pond"): the buildings and props made before the realistic style wrap themselves in flat
## greenery: crossed picture cards ("Green<i><j>", material Card__<painting>) and card bushes ("Bush<i><j>", a crown
## of leaf cards). When such a model is placed, each is swapped for a realistic plant model at the same spot and size:
##   fern cards -> fern_clump_a; hydrangea -> hydrangea_bush_a; azalea -> azalea_bush_a; cosmos, kiku, iris ->
##   flower_clump_a; grass tufts -> nothing (the real lawn grows there); a card bush -> an azalea or hydrangea bush.
## Before ToonMaterials.apply and MeshMerge.merge, so the plants get the same look and are merged with the rest.

const WORLD: String = "res://assets/models/world/"
## card painting (start of the name) -> [plant model, the plant's own width in metres at scale 1]
const SWAPS: Array[Array] = [
	["fern", "fern_clump_a", 1.0], ["hydrangea", "hydrangea_bush_a", 1.0], ["azalea", "azalea_bush_a", 0.95],
	["flower", "flower_clump_a", 0.9], ["leaves", "", 0.0], ["grass", "", 0.0],
]
const BUSH_PLANTS: Array[String] = ["azalea_bush_a", "hydrangea_bush_a"]
const BUSH_WIDTH: float = 0.95

static var _scenes: Dictionary = {}
static var _card_re: RegEx
static var _name_re: RegEx


static func _scene(id: String) -> PackedScene:
	if not _scenes.has(id):
		var path: String = WORLD + id + ".glb"
		_scenes[id] = load(path) as PackedScene if ResourceLoader.exists(path) else null
	return _scenes[id]


## The painting a card shows ("fern_a" from "Card__fern_a__noshadow"), "" for anything else.
static func painting(mi: MeshInstance3D) -> String:
	if _card_re == null:
		_card_re = RegEx.create_from_string("^Card__([a-z_]+?)(__|$)")
	var mat: Material = mi.get_active_material(0) if mi.mesh != null and mi.mesh.get_surface_count() > 0 else null
	if mat == null:
		return ""
	var m: RegExMatch = _card_re.search(mat.resource_name)
	return m.get_string(1) if m != null else ""


## Swaps the model's flat greenery for realistic plants; returns how many plants it put in.
static func swap(model: Node3D) -> int:
	if model == null:
		return 0
	if _name_re == null:
		_name_re = RegEx.create_from_string("^(Green|Bush)(\\d)\\d*$")
	var greens: Dictionary = {}  # group -> [cards]
	var bushes: Dictionary = {}
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var m: RegExMatch = _name_re.search(String(mi.name))
		if m == null or painting(mi).is_empty():
			continue
		var into: Dictionary = greens if m.get_string(1) == "Green" else bushes
		var key: String = String(mi.get_parent().get_path()) + m.get_string(2)
		if not into.has(key):
			into[key] = []
		(into[key] as Array).append(mi)
	var added: int = 0
	var inv: Transform3D = model.global_transform.affine_inverse() if model.is_inside_tree() else Transform3D()
	for key: String in greens:
		var cards: Array = greens[key]
		var box: AABB = _box(cards, model)
		var kind: String = painting(cards[0])
		var plant: String = ""
		var own: float = 1.0
		for s: Array in SWAPS:
			if kind.begins_with(s[0]):
				plant = s[1]
				own = s[2]
				break
		if not plant.is_empty() and _add(model, plant, Vector3(box.get_center().x, box.position.y, box.get_center().z),
				maxf(box.size.x, box.size.z) / own, hash(key)):
			added += 1
		_drop(cards)
	var n: int = 0
	for key: String in bushes:
		var cards: Array = bushes[key]
		var box: AABB = _box(cards, model)
		var flowering: bool = cards.any(func(c: MeshInstance3D) -> bool: return painting(c).begins_with("azalea"))
		var plant: String = "azalea_bush_a" if flowering or n % 2 == 0 else "hydrangea_bush_a"
		n += 1
		if _add(model, plant, Vector3(box.get_center().x, box.position.y, box.get_center().z),
				maxf(box.size.x, box.size.z) / BUSH_WIDTH, hash(key)):
			added += 1
		_drop(cards)
	return added


## The cards' box in the model's own space.
static func _box(cards: Array, model: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in cards:
		var t: Transform3D = _to_model(mi, model)
		var b: AABB = t * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


static func _to_model(node: Node3D, model: Node3D) -> Transform3D:
	var t: Transform3D = node.transform
	var p: Node = node.get_parent()
	while p != null and p != model:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


static func _add(model: Node3D, plant: String, at: Vector3, scale: float, seed_value: int) -> bool:
	var scene: PackedScene = _scene(plant)
	if scene == null:
		return false
	var node: Node3D = scene.instantiate()
	node.name = "Real_" + plant
	model.add_child(node)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var s: float = clampf(scale, 0.35, 1.8) * rng.randf_range(0.9, 1.1)
	node.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(at.x, maxf(at.y, 0.0), at.z))
	return true


static func _drop(cards: Array) -> void:
	for mi: MeshInstance3D in cards:
		mi.get_parent().remove_child(mi)
		mi.queue_free()
