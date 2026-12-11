class_name Overlap
extends RefCounted
## Polish-01 item 21 (the owner: "placing anything is refused if it overlaps: plots, rice, decorations, buildings,
## trees"): one check for the farm's placing. Each thing's ground footprint is its own model's outline near the ground
## (meshes below 1.2 m, flattened), not a circle round its middle, so small things may stand close and big ones can't
## overlap. Footprints are measured once per model and placed with the node. Path tiles and the ground's own shading
## never count (they are floor). Item 39 will add the allowed "sits on" exceptions here.

const MARGIN: float = 0.05  # (touching edges are not an overlap)


## Polish-01 (the owner: "the footprint is too large: the player can place very few things on the ground"): a thing's
## footprint is where it touches the ground: the points of its model in the bottom CONTACT_HEIGHT (a tree's trunk, a
## bench's legs, a well's base), never its leaves or a roof's overhang, measured in the model's own space (turning it
## doesn't grow the box) and kept per model. Then SHRINK off each side: neighbours may stand close, like Hay Day.
const CONTACT_HEIGHT: float = 0.35
const SHRINK: float = 0.1
const MIN_SIDE: float = 0.3  # (a thin pole still takes a little room)
## Model (scene path) -> its contact rect in its own x, z.
static var _local_cache: Dictionary = {}


## A node's footprint on the ground in world x, z.
static func footprint(n: Node3D) -> Rect2:
	var key: String = "%s|%s|%s" % [n.global_position, n.global_basis.get_euler(), n.scale]
	if n.has_meta(&"foot_key") and String(n.get_meta(&"foot_key")) == key:
		return n.get_meta(&"foot_rect")
	var local: Variant = local_footprint(n)
	var r := Rect2()
	if local == null:  # (only floor parts: it takes no room)
		r = Rect2(n.global_position.x, n.global_position.z, 0, 0)
	else:
		var lr: Rect2 = local
		var first: bool = true
		for c: Vector2 in [lr.position, Vector2(lr.end.x, lr.position.y), lr.end, Vector2(lr.position.x, lr.end.y)]:
			var w: Vector3 = n.global_transform * Vector3(c.x, 0.0, c.y)
			var pt := Rect2(w.x, w.z, 0, 0)
			r = pt if first else r.expand(Vector2(w.x, w.z))
			first = false
	n.set_meta(&"foot_key", key)
	n.set_meta(&"foot_rect", r)
	return r


## Where a node's model touches the ground, in its own x, z (shrunk; at least MIN_SIDE a side); null if it has only
## floor parts. Kept per model.
static func local_footprint(n: Node3D) -> Variant:
	var path: String = n.scene_file_path
	if not path.is_empty() and _local_cache.has(path):
		return _local_cache[path]
	var to_local: Transform3D = n.global_transform.affine_inverse()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var any_mesh: bool = false
	var meshes: Array[Node] = n.find_children("*", "MeshInstance3D", true, false)
	for m: Node in meshes:
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.visible or _floor_part(String(mi.name)):
			continue
		any_mesh = true
		var xf: Transform3D = to_local * mi.global_transform
		for s: int in mi.mesh.get_surface_count():
			var verts: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var step: int = maxi(1, verts.size() / 3000)  # (a sample is enough for an outline)
			for k: int in range(0, verts.size(), step):
				var v: Vector3 = xf * verts[k]
				if v.y > CONTACT_HEIGHT * n.scale.y + 0.0:
					continue
				lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.z))
				hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.z))
	var out: Variant = null
	if lo.x != INF:
		var size: Vector2 = (hi - lo) * (1.0 - 2.0 * SHRINK)
		size = Vector2(maxf(size.x, MIN_SIDE), maxf(size.y, MIN_SIDE))
		out = Rect2((lo + hi) / 2.0 - size / 2.0, size)
	elif meshes.is_empty() or any_mesh:  # (nothing drawn yet, or only parts off the ground: a small square under it)
		out = Rect2(-MIN_SIDE / 2.0, -MIN_SIDE / 2.0, MIN_SIDE, MIN_SIDE)
	# (else only floor parts, a ground shade: it takes no room)
	if not path.is_empty():
		_local_cache[path] = out
	return out


static func _floor_part(part: String) -> bool:
	for k: String in ["Contact", "Shadow", "Yard", "Glow", "Ring", "FootMoss", "FootSoil", "Overgrown"]:
		if part.begins_with(k):
			return true
	return false


## Whether `rect` overlaps any of `nodes` (other than those in `ignore`).
static func rect_hits(rect: Rect2, nodes: Array, ignore: Array = []) -> bool:
	var inner: Rect2 = rect.grow(-MARGIN)
	for n: Variant in nodes:
		var node := n as Node3D
		if node == null or not is_instance_valid(node) or ignore.has(node) or not node.is_visible_in_tree():
			continue
		var foot: Rect2 = footprint(node)
		if foot.has_area() and inner.intersects(foot.grow(-MARGIN)):
			return true
	return false


## Everything on a place that a new thing may not overlap: its buildings, its pieces (not floor tiles), the trees on
## free ground.
static func solids(p: PlaceBase) -> Array:
	var out: Array = []
	for n: Variant in p.building_nodes.values():
		out.append(n)
	if p.layout != null:
		for i: int in p.layout.pieces.size():
			var n: Node3D = p.piece_nodes[i] if i < p.piece_nodes.size() else null
			var piece: PlacePiece = p.layout.pieces[i]
			if n == null or piece.removed or (piece.model != null and piece.model.resource_path.get_file().begins_with("tile_")):
				continue
			out.append(n)
	var trees := p.get_node_or_null("FreeTrees") as Node3D
	if trees != null:
		out.append_array(trees.get_children())
	return out


## Whether a thing with this footprint has room on the place.
static func has_room(p: PlaceBase, rect: Rect2, ignore: Array = []) -> bool:
	return not rect_hits(rect, solids(p), ignore)
