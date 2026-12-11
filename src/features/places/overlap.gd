class_name Overlap
extends RefCounted
## Polish-01 item 21 (the owner: "placing anything is refused if it overlaps: plots, rice, decorations, buildings,
## trees"): one check for the farm's placing. Each thing's ground footprint is its own model's outline near the ground
## (meshes below 1.2 m, flattened), not a circle round its middle, so small things may stand close and big ones can't
## overlap. Footprints are measured once per node and kept until it moves. Path tiles and the ground's own shading
## never count (they are floor). Item 39 will add the allowed "sits on" exceptions here.

const MARGIN: float = 0.05  # (touching edges are not an overlap)


## A node's footprint on the ground in world x, z.
static func footprint(n: Node3D) -> Rect2:
	var key: String = "%s|%s|%s" % [n.global_position, n.global_basis.get_euler(), n.scale]
	if n.has_meta(&"foot_key") and String(n.get_meta(&"foot_key")) == key:
		return n.get_meta(&"foot_rect")
	var r := Rect2()
	var first: bool = true
	var ground: float = n.global_position.y
	var meshes: Array[Node] = n.find_children("*", "MeshInstance3D", true, false)
	for m: Node in meshes:
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.visible or _floor_part(String(mi.name)):
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		if box.position.y > ground + 1.2 or box.size.y < 0.03:  # (high parts and flat decals don't stand on the ground)
			continue
		var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		r = flat if first else r.merge(flat)
		first = false
	if first and meshes.is_empty():  # (nothing drawn yet: a small square where it stands)
		r = Rect2(n.global_position.x - 0.3, n.global_position.z - 0.3, 0.6, 0.6)
	elif first:  # (only floor parts: it takes no room)
		r = Rect2(n.global_position.x, n.global_position.z, 0, 0)
	n.set_meta(&"foot_key", key)
	n.set_meta(&"foot_rect", r)
	return r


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
