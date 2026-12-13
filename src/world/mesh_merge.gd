class_name MeshMerge
extends RefCounted
## Fewer draw calls (D110: the market and the farm ran near 30 fps with 2,300–3,700 draw calls; a building is made of
## hundreds of parts): a model's static parts are joined into one mesh per material when it is placed. Kept apart:
## the goods a stall shows (StockDisplay), a field's crop cards and props, nested groups (moving parts like the water wheel) and camera-facing
## cards. A look-neutral change: the same triangles, the same materials.
## D201 (the owner: "the game is so laggy now… the new realistic art is too heavy"): each merged mesh gets its levels of
## detail again (merging threw away the ones the importer made), so a plant far away or small on the screen draws
## fewer triangles (the viewport's mesh_lod_threshold, GraphicsQuality). The same model placed many times merges once:
## its merged meshes are kept and shared.

## (the parts' meshes and places) -> the merged mesh with its levels of detail, shared by every copy of the model
static var _made: Dictionary = {}

const KEEP: Array[String] = ["Daikon", "Rice", "Can", "Spout", "Hoe", "Emblem", "NameSign", "Anim"]  # (polish-04 #22: an animal's moving parts)


static func _kept(n: String) -> bool:
	for k: String in KEEP:
		if n.begins_with(k):
			return true
	return StockDisplay.is_good(n)


## Joins `root`'s direct mesh children by (material, shadow). D456 (the owner 13 Dec: "laggy with many decorations…"):
## also the real plants' meshes (RealGreenery's "Real_" groups: static, their sway is in the shader) and each surface of
## a mesh with several materials: a building was still ~90 meshes (1,750 for the market's buildings).
static func merge(root: Node3D, deep: bool = false) -> void:
	var groups: Dictionary = {}
	var taken: Dictionary = {}  # mesh instance -> true when every surface of it went into a group
	for mi: MeshInstance3D in (_deep_candidates(root) if deep else _candidates(root)):
		var xf: Transform3D = _to_root(mi, root)
		for surf: int in mi.mesh.get_surface_count():
			var mat: Material = mi.get_active_material(surf)
			var key: String = "%d|%d" % [mat.get_instance_id() if mat != null else 0, mi.cast_shadow]
			if not groups.has(key):
				groups[key] = {"mat": mat, "shadow": mi.cast_shadow, "parts": []}
			(groups[key].parts as Array).append([mi, surf, xf])
		taken[mi] = true
	# D201: a small thing (a bush, a flower, a crop) casts no shadow of its own below High (from above its shadow is a
	# few pixels; drawing it into the shadow maps cost as much as drawing it)
	var small: bool = false
	if not GraphicsQuality.small_shadows():
		var box := AABB()
		var first := true
		for child: Node in root.get_children():
			var mi := child as MeshInstance3D
			if mi != null and mi.mesh != null:
				var b: AABB = mi.transform * mi.get_aabb()
				box = b if first else box.merge(b)
				first = false
		var s: Vector3 = root.global_transform.basis.get_scale() if root.is_inside_tree() else Vector3.ONE
		small = not first and maxf(box.size.x * s.x, maxf(box.size.y * s.y, box.size.z * s.z)) < 1.6
	# (a mesh is taken apart only when it is worth it: a group of one part stays as it was, so a mesh with a surface in
	# such a group stays whole)
	var n: int = 0
	var lone: Dictionary = {}
	var again: bool = true
	while again:  # (a mesh kept whole leaves its other groups smaller: until every group left has two parts or more)
		again = false
		for key: String in groups:
			var left: Array = (groups[key].parts as Array).filter(func(part: Array) -> bool: return not lone.has(part[0]))
			if left.size() == 1:
				lone[left[0][0]] = true
				again = true
	for key: String in groups:
		var g: Dictionary = groups[key]
		var parts: Array = (g.parts as Array).filter(func(part: Array) -> bool: return not lone.has(part[0]))
		if parts.size() < 2:
			continue
		var sig: String = key
		for part: Array in parts:
			sig += "|%d.%d@%s" % [(part[0] as MeshInstance3D).mesh.get_instance_id(), int(part[1]), str(part[2])]
		var mesh: Mesh = null if deep else _made.get(sig)
		if mesh == null:
			mesh = _merged_mesh(parts, g.mat)
			if not deep:  # (D457: a deep merge's parts are placed at random (crops): never shared, never kept)
				_made[sig] = mesh
		var merged := MeshInstance3D.new()
		merged.mesh = mesh
		merged.name = "Merged%d" % n
		merged.material_override = null
		merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if small else g.shadow
		n += 1
		root.add_child(merged)
	for mi: Variant in taken:
		if not lone.has(mi) and is_instance_valid(mi):
			(mi as Node).get_parent().remove_child(mi)
			(mi as Node).queue_free()


## D456: the meshes that may be joined: the model's direct mesh children, and those inside its real plants.
static func _candidates(root: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child: Node in root.get_children():
		var mi := child as MeshInstance3D
		if mi != null:
			if _joinable(mi):
				out.append(mi)
		elif child is Node3D and String(child.name).begins_with("Real_") and child.get_script() == null:
			for sub: Node in child.find_children("*", "MeshInstance3D", true, false):
				if _joinable(sub as MeshInstance3D) and _plain_path(sub, child):
					out.append(sub as MeshInstance3D)
	return out


## D457: every static mesh under `root` (a plot's crop plants: 12 models of several meshes each).
static func _deep_candidates(root: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for sub: Node in root.find_children("*", "MeshInstance3D", true, false):
		if _joinable(sub as MeshInstance3D) and _plain_path(sub, root):
			out.append(sub as MeshInstance3D)
	return out


static func _joinable(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or not mi.visible or mi.get_child_count() > 0 or mi.extra_cull_margin > 0.0 or _kept(String(mi.name)):
		return false
	return mi.skeleton == NodePath("") or mi.get_node_or_null(mi.skeleton) == null  # (skinned meshes move: kept)


## No script, animation or hidden group between the mesh and the plant's root.
static func _plain_path(mi: Node, top: Node) -> bool:
	var p: Node = mi.get_parent()
	while p != null and p != top:
		if p.get_script() != null or p is AnimationPlayer or (p is Node3D and not (p as Node3D).visible):
			return false
		p = p.get_parent()
	return true


## A mesh's transform in the model's space.
static func _to_root(mi: Node3D, root: Node3D) -> Transform3D:
	var xf: Transform3D = mi.transform
	var p: Node = mi.get_parent()
	while p != null and p != root:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


## The parts joined into one mesh, with levels of detail (as the glTF importer makes them).
static func _merged_mesh(parts: Array, mat: Material) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in parts:  # ([mesh instance, surface, its transform in the model])
		st.append_from((part[0] as MeshInstance3D).mesh, int(part[1]), part[2])
	st.index()
	var arrays: Array = st.commit_to_arrays()
	if (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() < 300:  # (small: not worth it)
		var plain: ArrayMesh = st.commit()
		plain.surface_set_material(0, mat)
		return plain
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mat)
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()
