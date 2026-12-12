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


## Joins `root`'s direct mesh children by (material, shadow).
static func merge(root: Node3D) -> void:
	var groups: Dictionary = {}
	for child: Node in root.get_children():
		var mi := child as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.visible or mi.get_child_count() > 0 or mi.extra_cull_margin > 0.0 \
				or mi.mesh.get_surface_count() != 1 or _kept(String(mi.name)):
			continue
		var mat: Material = mi.get_active_material(0)
		var key: String = "%d|%d" % [mat.get_instance_id() if mat != null else 0, mi.cast_shadow]
		if not groups.has(key):
			groups[key] = {"mat": mat, "shadow": mi.cast_shadow, "parts": []}
		(groups[key].parts as Array).append(mi)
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
	var n: int = 0
	for key: String in groups:
		var g: Dictionary = groups[key]
		var parts: Array = g.parts
		if parts.size() < 2:
			continue
		var sig: String = key
		for mi: MeshInstance3D in parts:
			sig += "|%d@%s" % [mi.mesh.get_instance_id(), str(mi.transform)]
		var mesh: Mesh = _made.get(sig)
		if mesh == null:
			mesh = _merged_mesh(parts, g.mat)
			_made[sig] = mesh
		var merged := MeshInstance3D.new()
		merged.mesh = mesh
		merged.name = "Merged%d" % n
		merged.material_override = null
		merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if small else g.shadow
		n += 1
		for mi: MeshInstance3D in parts:
			root.remove_child(mi)
			mi.queue_free()
		root.add_child(merged)


## The parts joined into one mesh, with levels of detail (as the glTF importer makes them).
static func _merged_mesh(parts: Array, mat: Material) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for mi: MeshInstance3D in parts:
		st.append_from(mi.mesh, 0, mi.transform)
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
