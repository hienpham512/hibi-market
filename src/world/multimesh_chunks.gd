class_name MultiMeshChunks
extends RefCounted
## Polish-03 #25 (the owner: "the market ×3 bigger; keep performance: chunk the market, visibility ranges, grass culled
## by distance"): one big MultiMesh (the grass over the whole market, its flowers, its reeds) is drawn whole whenever
## any of it is on screen. Split into square tiles, each tile is its own MultiMeshInstance3D: off-screen tiles are
## culled by the camera, and tiles farther than `range_end` from it are not drawn at all.
## Each tile keeps the original's look (mesh, material, shadows) and is marked with meta "chunk_of" (the original's
## name); the first keeps the original's name, so code that finds it by name still finds a part of it.


static func split(mmi: MultiMeshInstance3D, chunk: float, range_end: float, margin: float = 16.0) -> Array[MultiMeshInstance3D]:
	var out: Array[MultiMeshInstance3D] = []
	var parent: Node = mmi.get_parent()
	var mm: MultiMesh = mmi.multimesh
	if parent == null or mm == null or mm.instance_count == 0:
		return out
	var groups: Dictionary = {}  # Vector2i tile -> PackedInt32Array instances
	for i: int in mm.instance_count:
		var o: Vector3 = mmi.transform * mm.get_instance_transform(i).origin
		var key := Vector2i(floori(o.x / chunk), floori(o.z / chunk))
		if not groups.has(key):
			groups[key] = PackedInt32Array()
		(groups[key] as PackedInt32Array).append(i)
	var base_name: String = String(mmi.name)
	var n: int = 0
	for key: Vector2i in groups:
		var list: PackedInt32Array = groups[key]
		var part := MultiMesh.new()
		part.transform_format = mm.transform_format
		part.use_colors = mm.use_colors
		part.use_custom_data = mm.use_custom_data
		part.mesh = mm.mesh
		part.instance_count = list.size()
		for k: int in list.size():
			part.set_instance_transform(k, mm.get_instance_transform(list[k]))
			if mm.use_colors:
				part.set_instance_color(k, mm.get_instance_color(list[k]))
			if mm.use_custom_data:
				part.set_instance_custom_data(k, mm.get_instance_custom_data(list[k]))
		var node := MultiMeshInstance3D.new()
		node.name = base_name if n == 0 else "%s_%d" % [base_name, n]
		node.multimesh = part
		node.transform = mmi.transform
		node.material_override = mmi.material_override
		node.cast_shadow = mmi.cast_shadow
		node.visibility_range_end = range_end
		node.visibility_range_end_margin = margin
		node.set_meta(&"chunk_of", base_name)
		out.append(node)
		n += 1
	parent.remove_child(mmi)
	mmi.free()
	for node: MultiMeshInstance3D in out:
		parent.add_child(node)
	return out


## Every tile of a split MultiMesh under `parent` (or the one node of that name when it was never split).
static func tiles(parent: Node, base_name: String) -> Array[MultiMeshInstance3D]:
	var out: Array[MultiMeshInstance3D] = []
	for child: Node in parent.get_children():
		var m := child as MultiMeshInstance3D
		if m != null and (String(m.get_meta(&"chunk_of", "")) == base_name or (String(m.name) == base_name and not m.has_meta(&"chunk_of"))):
			out.append(m)
	return out
