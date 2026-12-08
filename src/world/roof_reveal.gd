class_name RoofReveal
extends Node
## Open roofs (D106, the owner 8 Dec: "all have roofs that are not open: make them open, with the details inside
## visible, beautiful, cute, cozy"): when the camera is close, the roofs of the buildings near the middle of the view
## lift up and fold away like a doll's house lid, showing the counters, shelves, goods and people inside; zoomed out,
## or away from the middle, they come back down. Works on any building whose roof parts are named Roof*, Hisashi*,
## *Roof*, Gable* or Chimney* (the kit's names). A look only.

## Zoom under which roofs may open (0 closest .. 1 farthest), and how near the view's middle (metres).
const OPEN_ZOOM: float = 0.5
const RADIUS: float = 15.0
const LIFT: float = 1.4
const SECONDS: float = 0.35
const CHECK: float = 0.2

var place: PlaceBase
var _parts: Dictionary = {}   # building node -> Array of [MeshInstance3D, original Transform3D]
var _open: Dictionary = {}    # building node -> bool
var _check: float = 0.0
## Off in captures that want the old look, and while something else drives the camera.
var enabled: bool = true


static func is_roof(n: String) -> bool:
	return n.begins_with("Roof") or n.begins_with("Hisashi") or n.contains("Roof") or n.begins_with("Gable") \
		or n.begins_with("Chimney") or n.begins_with("Ridge") or n.begins_with("Eave") or n.begins_with("Upper") \
		or n.begins_with("Balcony") or n.begins_with("GroundCeiling") or n.begins_with("RedEave") or n.begins_with("RedRidge") \
		or n.begins_with("RedBarge") or n.begins_with("EaveLantern")


func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0 or place == null or place.camera == null or not place.is_inside_tree():
		return
	_check = CHECK
	var near: bool = enabled and place.camera.zoom() < OPEN_ZOOM
	var middle: Vector3 = place.camera.target_position
	var nodes: Array = place.building_nodes.values() + place.piece_nodes.filter(func(n: Node3D) -> bool: return n != null and _has_roof(n))
	for v: Variant in nodes:
		var node := v as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var want: bool = near and not _landmark(node) and Vector2(node.global_position.x - middle.x, node.global_position.z - middle.z).length() < RADIUS
		if bool(_open.get(node, false)) != want:
			_set_open(node, want)


var _roofed: Dictionary = {}  # piece node -> whether it has roof parts at all (asked once)


## Landmarks keep their roofs (they are solid inside: the hall, temples, gates, the pagoda, bridges, shrines).
const KEEP: Array[String] = ["hero_", "temple_", "town_hall", "shrine", "gate", "pagoda", "bridge", "torii", "farmhouse", "kura", "hokora"]


func _has_roof(n: Node3D) -> bool:
	if not _roofed.has(n):
		_roofed[n] = not _landmark(n) and not _roof_parts(n).is_empty()
	return bool(_roofed[n])


static func _landmark(n: Node3D) -> bool:
	var path: String = n.scene_file_path
	if path.is_empty() and n.get_child_count() > 0:
		path = n.get_child(0).scene_file_path
	for k: String in KEEP:
		if path.contains(k):
			return true
	return false


func _roof_parts(node: Node3D) -> Array:
	if not _parts.has(node) or (_parts[node] as Array).any(func(e: Array) -> bool: return not is_instance_valid(e[0])):
		var out: Array = []
		for c: Node in node.find_children("*", "MeshInstance3D", true, false):
			var n := String(c.name)
			if is_roof(n):
				out.append([c, (c as Node3D).transform])
		_parts[node] = out
	return _parts[node]


func _set_open(node: Node3D, open: bool) -> void:
	_open[node] = open
	var parts: Array = _roof_parts(node)
	if parts.is_empty():
		return
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK if not open else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if not open else Tween.EASE_IN)
	for e: Array in parts:
		var mi := e[0] as MeshInstance3D
		var t: Transform3D = e[1]
		if open:
			tween.tween_property(mi, ^"position", t.origin + Vector3(0, LIFT, 0), SECONDS)
			tween.tween_property(mi, ^"scale", t.basis.get_scale() * 0.02, SECONDS)
		else:
			mi.visible = true
			tween.tween_property(mi, ^"position", t.origin, SECONDS)
			tween.tween_property(mi, ^"scale", t.basis.get_scale(), SECONDS)
	if open:
		tween.chain().tween_callback(func() -> void:
			for e: Array in parts:
				if is_instance_valid(e[0]) and bool(_open.get(node, false)):
					(e[0] as Node3D).visible = false)


## Every roof back down at once (a level change rebuilds the building).
func reset() -> void:
	_parts.clear()
	_open.clear()
