class_name WalkCheck
extends Node
## A check of where the people walk (run with -- --walk-check): the market and the farm run fast for a while; every
## quarter second each character's feet are tested: over water with no bridge near, or inside a building's ground
## area. Prints the count and examples per place and per controller (its parent's name), then quits.

const BRIDGE_REACH: float = 3.5
var places: Places
var _bad: Dictionary = {}     # "place/controller/kind" -> count
var _examples: Dictionary = {}
var _samples: int = 0


func run(on: Places, seconds: float) -> void:
	places = on
	print("WALKCHECK start")
	Engine.time_scale = 4.0
	for key: StringName in [&"market", &"farm"]:
		places.switch_to(key)
		await get_tree().create_timer(2.0, true, false, true).timeout
		var p := places.places[key] as PlaceBase
		var boxes: Array = []  # [node, its own footprint (local x, z), id]
		for id: Variant in p.building_nodes:
			var n := p.building_nodes[id] as Node3D
			if n != null and n.visible:
				var r: Rect2 = footprint(n)
				if r.size != Vector2.ZERO:
					boxes.append([n, r.grow(-0.4), String(id)])
		var bridges: Array[Vector2] = []
		for i: int in p.layout.pieces.size():
			if i < p.piece_nodes.size() and p.piece_nodes[i] != null and p.layout.pieces[i].model != null and p.layout.pieces[i].model.resource_path.contains("bridge"):
				bridges.append(Vector2(p.piece_nodes[i].position.x, p.piece_nodes[i].position.z))
		var people: Array = []
		var started: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - started < int(seconds * 1000.0 / Engine.time_scale):
			await get_tree().create_timer(0.1, true, false, true).timeout
			if people.is_empty() or randf() < 0.1:
				people = p.find_children("*", "MarketCharacter", true, false)
			_scan(p, String(key), boxes, bridges, people)
		print("WALKCHECK %s done: %d buildings, %d bridges, %d samples so far" % [key, boxes.size(), bridges.size(), _samples])
	Engine.time_scale = 1.0
	print("WALKCHECK samples %d" % _samples)
	for k: String in _bad:
		print("WALKCHECK %s: %d  e.g. %s" % [k, _bad[k], _examples[k]])
	if _bad.is_empty():
		print("WALKCHECK clean")
	get_tree().quit()


func _scan(p: PlaceBase, place_name: String, boxes: Array, bridges: Array[Vector2], people: Array) -> void:
	for c: Variant in people:
		if not is_instance_valid(c):
			continue
		var ch := c as Node3D
		if not ch.is_visible_in_tree():
			continue
		_samples += 1
		var at := Vector2(ch.global_position.x, ch.global_position.z)
		var controller := String(ch.name).get_slice("_", 0).rstrip("0123456789@")
		if p.terrain != null and p.terrain.height(at.x, at.y) < LookDev.WATER_LEVEL + 0.05:
			var near_bridge: bool = bridges.any(func(b: Vector2) -> bool: return b.distance_to(at) < BRIDGE_REACH)
			if not near_bridge:
				_hit("%s/%s/water" % [place_name, controller], at)
		for b: Array in boxes:
			var local: Vector3 = (b[0] as Node3D).global_transform.affine_inverse() * ch.global_position
			if (b[1] as Rect2).has_point(Vector2(local.x, local.z)):
				_hit("%s/%s/building %s" % [place_name, controller, b[2]], at)
				break


func _hit(key: String, at: Vector2) -> void:
	_bad[key] = int(_bad.get(key, 0)) + 1
	if not _examples.has(key):
		_examples[key] = []
	if (_examples[key] as Array).size() < 4:
		(_examples[key] as Array).append("(%.1f, %.1f)" % [at.x, at.y])


## A building's footprint in its own space (x, z), from its meshes' bounds below 1.2 m.
static func footprint(n: Node3D) -> Rect2:
	var r := Rect2()
	var first: bool = true
	var to_local: Transform3D = n.global_transform.affine_inverse()
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var box: AABB = (to_local * mi.global_transform) * mi.get_aabb()
		if box.position.y > 1.2:
			continue
		var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		r = flat if first else r.merge(flat)
		first = false
	return r


## A building's ground area: its meshes' world bounds, flattened.
static func _ground_rect(n: Node3D) -> Rect2:
	var r := Rect2()
	var first: bool = true
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var box: AABB = mi.global_transform * mi.get_aabb()
		var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		r = flat if first else r.merge(flat)
		first = false
	return r
