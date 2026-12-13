class_name Seats
extends RefCounted
## D487 (the owner: "characters sometimes sit on the air; with chair decorations, the rest places and the stores'
## seats, they should go to an empty one to sit; if none is left, wait for the others to finish"): where a model's
## real seats are (its stools, bench seats and boards, chairs), read from its meshes' names before MeshMerge joins them
## (and the names are gone). A sitter's root goes POSE_HEIGHT under the seat's top: the sitting pose's hips over it.

const POSE_HEIGHT: float = 0.42
const NAMES: Array[String] = ["StoolSeat", "BenchSeat", "BenchBoard", "Stool", "Bench", "ChairSeat", "Seat"]
## A seat longer than this (metres) seats two.
const LONG: float = 1.0
## Seat points closer than this are one seat (a bench's boards, a stool's top on its body).
const SAME: float = 0.4


## The model's seats: the top middle of each seat mesh in the model's own space (two along a long bench).
static func collect(model: Node3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if model == null:
		return out
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not _is_seat(String(mi.name)):
			continue
		var box: AABB = _to_model(mi, model) * mi.get_aabb()
		var c: Vector3 = box.get_center()
		var top := Vector3(c.x, box.end.y, c.z)
		var points: Array[Vector3] = [top]
		if box.size.x > LONG and box.size.x >= box.size.z:
			points = [top + Vector3(box.size.x * 0.25, 0, 0), top - Vector3(box.size.x * 0.25, 0, 0)]
		elif box.size.z > LONG:
			points = [top + Vector3(0, 0, box.size.z * 0.25), top - Vector3(0, 0, box.size.z * 0.25)]
		for p: Vector3 in points:
			var merged: bool = false
			for i: int in out.size():
				if Vector2(out[i].x - p.x, out[i].z - p.z).length() < SAME:
					out[i].y = maxf(out[i].y, p.y)  # (a stool's seat on its body: the higher top)
					merged = true
					break
			if not merged:
				out.append(p)
	return out


## "BenchSeat", "BenchSeat2", "Stool@3"… but never "StoolLeg" or "BenchSupport".
static func _is_seat(node_name: String) -> bool:
	var base: String = node_name.get_slice("@", 0)
	while not base.is_empty() and base[base.length() - 1] >= "0" and base[base.length() - 1] <= "9":
		base = base.substr(0, base.length() - 1)
	return NAMES.has(base)


static func _to_model(n: Node3D, model: Node3D) -> Transform3D:
	var xf: Transform3D = n.transform
	var p: Node = n.get_parent()
	while p != null and p != model:
		if p is Node3D:
			xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf
