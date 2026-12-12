class_name PenFence
extends RefCounted
## Polish-04 #16 (the owner: "pens bring their own fences; fences are part of each pen model and move with it"): a
## paddock of short wooden fence segments in front of a pen building, with a 2 m gate in its far side, as a child of
## the building's model (so it turns and moves with it). The animals stay inside its yard (FarmLife asks `yard_of`).

const FENCE: String = "res://assets/models/world/fence_wood_short_a.glb"
const SEGMENT: float = 1.0
## Each pen's yard in the building's own space (metres: x across, z forward from the building's centre).
const YARDS: Dictionary = {
	"chicken_coop": Rect2(-2.0, 2.0, 4.0, 3.0), "cow_barn": Rect2(-3.0, 2.5, 6.0, 3.0),
	"goat_shed": Rect2(-2.5, 2.2, 5.0, 3.0), "sheep_fold": Rect2(-3.0, 2.5, 6.0, 3.0),
	"duck_house": Rect2(-3.0, -2.0, 6.0, 5.2), "rabbit_hutch": Rect2(-1.5, 1.6, 3.0, 2.0),  # (D428: the duck house's
	# yard goes round its house, ramp and pond: the ducks with their water, not in a bare yard beside it)
}
const DEFAULT_YARD: Rect2 = Rect2(-2.0, 2.0, 4.0, 3.0)


static func yard_of(id: String) -> Rect2:
	return YARDS.get(id, DEFAULT_YARD)


## The yard's inside in world space (for the animals): a rectangle round its four corners, a little inside the fence.
static func world_yard(model: Node3D, id: String) -> Rect2:
	var y: Rect2 = yard_of(id).grow(-0.4)
	var r := Rect2()
	var first: bool = true
	for c: Vector2 in [y.position, Vector2(y.end.x, y.position.y), y.end, Vector2(y.position.x, y.end.y)]:
		var g: Vector3 = model.global_transform * Vector3(c.x, 0, c.y) if model.is_inside_tree() else model.transform * Vector3(c.x, 0, c.y)
		if first:
			r = Rect2(Vector2(g.x, g.z), Vector2.ZERO)
			first = false
		else:
			r = r.expand(Vector2(g.x, g.z))
	return r


static func add_to(model: Node3D, id: String) -> void:
	if model == null or model.get_node_or_null("PenFence") != null:
		return
	var scene := load(FENCE) as PackedScene
	if scene == null:
		return
	var root := Node3D.new()
	root.name = "PenFence"
	model.add_child(root)
	_pond_water(model)
	var y: Rect2 = yard_of(id)
	var inv: Vector3 = Vector3.ONE / model.scale if model.scale != Vector3.ZERO else Vector3.ONE
	root.scale = inv  # (a model drawn at another scale: the fence keeps its real size)
	var x: float = y.position.x + SEGMENT / 2.0
	while x < y.end.x:
		_segment(root, scene, Vector3(x, 0, y.position.y), 0.0)
		if absf(x - y.get_center().x) > SEGMENT:  # (the gate: the far side's middle is open)
			_segment(root, scene, Vector3(x, 0, y.end.y), 0.0)
		x += SEGMENT
	var z: float = y.position.y + SEGMENT / 2.0
	while z < y.end.y:
		_segment(root, scene, Vector3(y.position.x, 0, z), 90.0)
		_segment(root, scene, Vector3(y.end.x, 0, z), 90.0)
		z += SEGMENT


static func _segment(root: Node3D, scene: PackedScene, at: Vector3, yaw: float) -> void:
	var n: Node3D = scene.instantiate()
	n.position = at
	n.rotation_degrees.y = yaw
	root.add_child(n)
	ToonMaterials.apply(n)


## D428 (the owner 12 Dec: the duck pond was a grey slab): a pen's own pond (material "PondWater") gets the clear pond
## water: shiny, a little over the ground.
static func _pond_water(model: Node3D) -> void:
	for mi: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for k: int in mesh.get_surface_count():
			var m: Material = mesh.surface_get_material(k)
			if m != null and m.resource_name == "PondWater":
				var water := StandardMaterial3D.new()  # (a still, shiny duck pond: the see-through pond water needs a
				water.albedo_color = Color(0.16, 0.36, 0.42)  # hole in the ground, which a pen moved about doesn't have)
				water.roughness = 0.06
				water.metallic = 0.25
				water.metallic_specular = 0.9
				(mi as MeshInstance3D).set_surface_override_material(k, water)
				(mi as MeshInstance3D).position.y += 0.03  # (it lay at the ground's own height: the grass hid it)
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
