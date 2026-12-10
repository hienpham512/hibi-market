class_name RealGreenery
extends RefCounted
## D202 (the owner: "objects in the game that are flat and not redrawn in the realistic style, redraw all of them like
## the trees, crops, fish pond"): the buildings and props made before the realistic style wrap themselves in flat
## greenery: crossed picture cards ("Green<i><j>", material Card__<painting>) and card bushes ("Bush<i><j>", a crown
## of leaf cards). When such a model is placed, each is swapped for a realistic plant model at the same spot and size:
##   fern cards -> fern_clump_a; hydrangea -> hydrangea_bush_a; azalea -> azalea_bush_a; cosmos, kiku, iris ->
##   flower_clump_a; grass tufts -> nothing (the real lawn grows there); a card bush -> an azalea or hydrangea bush.
## Before ToonMaterials.apply and MeshMerge.merge, so the plants get the same look and are merged with the rest.
## D208: any plant card in any model is swapped, whatever its node's name (a ridge's ferns, a stall's flower pots,
## a house's garden): the cards of one plant are found by standing at the same spot (a crossed card is two quads).

const WORLD: String = "res://assets/models/world/"
## card painting (start of the name) -> [plant model, the plant's own width in metres at scale 1]
const SWAPS: Array[Array] = [
	["fern", "fern_clump_a", 1.0], ["hydrangea", "hydrangea_bush_a", 1.0], ["azalea", "azalea_bush_a", 0.95],
	["flower", "flower_clump_a", 0.9], ["leaves", "", 0.0], ["grass", "", 0.0],
]
const BUSH_PLANTS: Array[String] = ["azalea_bush_a", "hydrangea_bush_a"]
const BUSH_WIDTH: float = 0.95
## At most this many plants a model (D209; D214: 3, hugging the walls).
const MOST: int = 3

static var _scenes: Dictionary = {}
static var _card_re: RegEx
static var _name_re: RegEx


## The paintings of plants (the rest, like the thatch fringe or a noren, stay cards).
static func _is_plant(kind: String) -> bool:
	for p: String in ["fern", "hydrangea", "azalea", "flower", "leaves", "grass"]:
		if kind.begins_with(p):
			return true
	return false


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
		var kind: String = painting(mi)
		if kind.is_empty() or not _is_plant(kind):
			continue
		var m: RegExMatch = _name_re.search(String(mi.name))
		if m == null and kind.begins_with("leaves"):
			continue  # (loose leaf cards can be a little tree's canopy: only a card bush's go)
		var into: Dictionary = bushes if m != null and m.get_string(1) == "Bush" else greens
		var key: String
		if m != null:
			key = String(mi.get_parent().get_path()) + m.get_string(1) + m.get_string(2)
		else:  # (a card named otherwise: the plant is the cards standing at this spot)
			var at: Vector3 = (_to_model(mi, model) * mi.get_aabb()).get_center()
			key = "%s|%d|%d" % [kind, roundi(at.x * 10.0), roundi(at.z * 10.0)]
		if not into.has(key):
			into[key] = []
		(into[key] as Array).append(mi)
	var added: int = _fringes(model)
	var core: AABB = _core_box(model)  # (D209: the building's own solid body; plants never stand inside it)
	var plans: Array = []  # [plant, at, scale, seed]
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
		if not plant.is_empty():
			plans.append([plant, Vector3(box.get_center().x, box.position.y, box.get_center().z), maxf(box.size.x, box.size.z) / own, hash(key)])
		_drop(cards)
	var n: int = 0
	for key: String in bushes:
		var cards: Array = bushes[key]
		var box: AABB = _box(cards, model)
		var flowering: bool = cards.any(func(c: MeshInstance3D) -> bool: return painting(c).begins_with("azalea"))
		var plant: String = "azalea_bush_a" if flowering else ("hydrangea_bush_a" if n % 2 == 0 else "fern_clump_a")
		n += 1
		plans.append([plant, Vector3(box.get_center().x, box.position.y, box.get_center().z), maxf(box.size.x, box.size.z) / BUSH_WIDTH * 0.8, hash(key)])
		_drop(cards)
	# D209 (the owner: "too many flower bushes next to the buildings and factories, they go through and cover everything"):
	# none inside the building's body, at most MOST a model, a little smaller. D214 (the owner: "the ground of the
	# factories is too large, make it close"): the ones nearest the building, each pulled in to stand against its walls
	var outside: Array = plans.filter(func(pl: Array) -> bool:
		var at: Vector3 = pl[1]
		return core.size == Vector3.ZERO or not core.grow(0.25).has_point(Vector3(at.x, core.get_center().y, at.z)))
	var centre: Vector3 = core.get_center()
	outside.sort_custom(func(a: Array, b: Array) -> bool:
		return Vector2(a[1].x - centre.x, a[1].z - centre.z).length() < Vector2(b[1].x - centre.x, b[1].z - centre.z).length())
	for pl: Array in outside.slice(0, MOST):
		var s: float = clampf(pl[2] * 0.8, 0.35, 1.0)
		var at: Vector3 = _hug(core, pl[1], 0.35 * s) if core.size != Vector3.ZERO else pl[1]
		if _add(model, pl[0], at, s, pl[3]):
			added += 1
	return added


## A point outside the body's box moved in along its way from the middle, to stand `gap` metres out from the box's
## side (D214).
static func _hug(core: AABB, at: Vector3, gap: float) -> Vector3:
	var c: Vector3 = core.get_center()
	var d := Vector2(at.x - c.x, at.z - c.z)
	if d.length() < 0.01:
		return at
	var half := Vector2(core.size.x * 0.5 + gap, core.size.z * 0.5 + gap)
	var t: float = minf(half.x / maxf(absf(d.x), 0.001), half.y / maxf(absf(d.y), 0.001))  # (where the way meets the side)
	t = minf(t, 1.0)
	return Vector3(c.x + d.x * t, at.y, c.z + d.y * t)


## The model's own solid body in its space: its meshes that are not greenery, not flat ground, not tiny.
static func _core_box(model: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var nm := String(mi.name)
		if mi.mesh == null or nm.begins_with("Green") or nm.begins_with("Bush") or nm == "Contact" or not painting(mi).is_empty():
			continue
		var b: AABB = _to_model(mi, model) * mi.get_aabb()
		if b.size.y < 0.15 or b.size.length() < 0.3:
			continue
		box = b if first else box.merge(b)
		first = false
	return box if not first else AABB()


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
	var s: float = clampf(scale, 0.35, 1.35) * rng.randf_range(0.85, 1.1)
	node.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(at.x, maxf(at.y, 0.0), at.z))
	return true


static func _drop(cards: Array) -> void:
	for mi: MeshInstance3D in cards:
		mi.get_parent().remove_child(mi)
		mi.queue_free()


## D208: a thatched eave's painted fringe card -> real hanging straw strands (thatch_fringe_strip, built in a card's own
## frame: the plane X by -Z in the game, up being -Z), at the card's exact place, tilt and size.
static func _fringes(model: Node3D) -> int:
	var scene: PackedScene = _scene("thatch_fringe_strip")
	if scene == null:
		return 0
	var n: int = 0
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if painting(mi) != "thatch_fringe":
			continue
		var box: AABB = mi.get_aabb()
		var strip: Node3D = scene.instantiate()
		strip.name = "Real_fringe"
		model.add_child(strip)
		strip.transform = _to_model(mi, model) * Transform3D(Basis.from_scale(Vector3(box.size.x, 1.0, box.size.z)), box.get_center())
		mi.get_parent().remove_child(mi)
		mi.queue_free()
		n += 1
	return n
