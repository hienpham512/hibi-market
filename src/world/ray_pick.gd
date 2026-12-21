class_name RayPick
extends RefCounted
## D1344 (the owner: "fix the hover to the exact object in the forest and the mountain"): how far along a ray (from the
## camera through the mouse) it first meets a node's own meshes, INF if it misses: boxes first, then triangles for the
## near ones (the game's own picking, shared by the mountain's objects and the woods' finds).


static func distance(node: Node3D, from: Vector3, dir: Vector3) -> float:
	var best: float = INF
	for m: Node in [node] + node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.is_visible_in_tree() or mi.name == "Contact":
			continue
		var gt: Transform3D = mi.global_transform
		var box: AABB = gt * mi.get_aabb()
		if box.intersects_ray(from, dir) == null:
			continue
		var tri: TriangleMesh = mi.get_meta(&"tri") if mi.has_meta(&"tri") else null
		if tri == null:
			tri = mi.mesh.generate_triangle_mesh()
			mi.set_meta(&"tri", tri)
		var inv: Transform3D = gt.affine_inverse()
		var hit: Dictionary = tri.intersect_ray(inv * from, (inv.basis * dir).normalized())
		if hit.is_empty():
			continue
		best = minf(best, from.distance_to(gt * (hit["position"] as Vector3)))
	return best
