class_name StallDressing
extends Node3D
## A stall's little charm (D109): two paper lanterns on short posts at its front corners (lit at dusk and night).
## Made for any stall, store or restaurant; a look only. (The owner, 12 Dec: "what is this in front of every stall,
## why does it look weird": the A-frame menu board, two bare boxes leaning together with a small picture of the
## first good, is gone; the stores' own models have a real menu board and the goods show on the shelves.)

var slot: BuildingSlot
var market: MarketBase


func _ready() -> void:
	var wood := _mat("StallWood", Color(0.52, 0.36, 0.24))
	var paper := _mat("StallLantern__glow", Color(0.94, 0.42, 0.28))
	var front: Vector3 = slot.front()
	var right: Vector3 = front.cross(Vector3.UP).normalized()
	var node := market.building_nodes.get(slot.id) as Node3D
	var base: Vector3 = slot.buy_spot(slot.level) - (node.global_position if node != null else slot.position)
	base = base.rotated(Vector3.UP, -(node.global_rotation.y if node != null else 0.0))
	var f: Vector3 = front.rotated(Vector3.UP, -(node.global_rotation.y if node != null else 0.0))
	var r: Vector3 = right.rotated(Vector3.UP, -(node.global_rotation.y if node != null else 0.0))
	var own: int = (market.glow_points.get(node, []) as Array).size() if node != null else 0
	for side: float in ([] if own >= 3 else [-1.0, 1.0]):  # (lantern posts at the front corners, unless it has its own: D111)
		var at: Vector3 = base - f * 0.7 + r * side * 1.25
		_add(_box(Vector3(0.07, 1.7, 0.07), wood), at + Vector3(0, 0.85, 0))
		_add(_box(Vector3(0.36, 0.05, 0.05), wood), at + Vector3(0, 1.66, 0) + f * 0.12)
		var lantern := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.15
		sphere.height = 0.34
		sphere.radial_segments = 10
		sphere.rings = 6
		sphere.material = paper
		lantern.mesh = sphere
		_add(lantern, at + Vector3(0, 1.42, 0) + f * 0.2)
	market.set_glows(self, ToonMaterials.apply(self))  # (the lantern light pool: RichLight)


func _add(n: Node3D, at: Vector3) -> void:
	n.position = at
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


static func _box(size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	mi.mesh = box
	return mi


static func _mat(name: String, colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = name
	m.albedo_color = colour
	return m
