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
## D461 (the owner, 13 Dec: "the game pauses when I click Continue"): joining a model's parts read each part's mesh back
## from the graphics card (about 0.6 ms each, 14,000 different ones on a grown market and farm: 10 of the 23 seconds of
## building them). Each joined mesh is kept on disk (its shape and levels of detail, not its material), named by its
## parts (their model file, mesh, surface and place): the next start reads it back instead. A changed model file (its
## date), another game version or another CACHE_VERSION makes new names; old versions' folders are removed.
const CACHE_ROOT: String = "user://mesh_cache/"
const CACHE_VERSION: int = 2  # (2, D998: parasols kept out of the merge)
static var disk_cache: bool = true
static var _cache_dir: String = ""
static var _file_times: Dictionary = {}  # model file -> its modified time (asked once a session)
static var _writes: Array[int] = []  # the cache writes still going (waited for before the game closes)

const KEEP: Array[String] = ["Daikon", "Rice", "Can", "Spout", "Hoe", "Emblem", "NameSign", "Anim", "Mascot", "RoofIcon",
	# (D998, the owner: "zoomed out, the umbrella looks broken": a parasol's thin cone, merged, got the merge's own
	# simplified far meshes (generate_lods) and fell into wedges; kept as its own mesh, as before the merge)
	"Parasol", "PaperParasol", "Umbrella", "Wagasa"]  # (polish-04 #22: an animal's moving parts)


static func _kept(n: String) -> bool:
	for k: String in KEEP:
		if n.begins_with(k):
			return true
	return StockDisplay.is_good(n)


## Joins `root`'s direct mesh children by (material, shadow). D456 (the owner 13 Dec: "laggy with many decorations…"):
## also the real plants' meshes (RealGreenery's "Real_" groups: static, their sway is in the shader) and each surface of
## a mesh with several materials: a building was still ~90 meshes (1,750 for the market's buildings).
## D955: `deep` also joins the meshes of plain models nested under `root` (a fence of many pieces: one mesh per material
## for the whole of it), those with no script, animation or hidden group on the way.
## D958: `keep_lone` false: a part alone in its material is joined across colours too (gather spots, no banner).
static func merge(root: Node3D, deep: bool = false, keep_lone: bool = true) -> void:
	var groups: Dictionary = {}
	var by_colour: Dictionary = {}  # (D956) the original material's key -> its parts' box in the model's space
	var taken: Dictionary = {}  # mesh instance -> true when every surface of it went into a group
	var cands: Array[MeshInstance3D] = _deep_candidates(root) if deep else _candidates(root)
	# (D956: what joining by material alone would leave whole (a part alone in its material, often a roof's figure or a
	# fern on a ridge: the banner stands on them) stays whole, out of the colour join too)
	var old_lone: Dictionary = _lone_by_material(cands) if colour_join and keep_lone else {}
	for mi: MeshInstance3D in cands:
		var xf: Transform3D = _to_root(mi, root)
		for surf: int in mi.mesh.get_surface_count():
			var mat: Material = mi.get_active_material(surf)
			var key: String = "%d|%d" % [mat.get_instance_id() if mat != null else 0, mi.cast_shadow]
			var colour: Color = Color.WHITE
			var shared: ShaderMaterial = _coloured(mat) if colour_join and not old_lone.has(mi) else null
			# (D956: every part's box with the others of its own material, as the meshes joined before were)
			var ob: AABB = xf * mi.mesh.get_aabb()  # (the mesh's own box: reading a surface back is slow, D461)
			by_colour[key] = ob if not by_colour.has(key) else (by_colour[key] as AABB).merge(ob)
			if shared != null:  # (D956: a plain soft part: its family's one material, its colour in its vertices)
				var alb: Variant = (mat as ShaderMaterial).get_shader_parameter(&"albedo")
				colour = alb if alb is Color else Color(0.8, 0.6, 0.4)  # (the shader's own default)
				key = "vc%d|%d" % [shared.get_instance_id(), mi.cast_shadow]
				mat = shared
			if not groups.has(key):
				groups[key] = {"mat": mat, "shadow": mi.cast_shadow, "parts": [], "vc": shared != null}
			(groups[key].parts as Array).append([mi, surf, xf, colour])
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
		var colours: String = ""
		for part: Array in parts:
			sig += "|%d.%d@%s" % [(part[0] as MeshInstance3D).mesh.get_instance_id(), int(part[1]), str(part[2])]
			if bool(g.get("vc", false)):
				colours += (part[3] as Color).to_html() + ","
		sig += colours
		var mesh: Mesh = _made.get(sig)
		if mesh == null:
			var disk: String = _disk_name(parts)
			if not disk.is_empty() and not colours.is_empty():
				disk = disk.trim_suffix(".res") + "_c" + colours.md5_text().left(12) + ".res"
			mesh = _merged_mesh(parts, g.mat, disk, bool(g.get("vc", false)))
			_made[sig] = mesh
		var merged := MeshInstance3D.new()
		merged.mesh = mesh
		merged.name = "Merged%d" % n
		merged.material_override = null
		merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if small else g.shadow
		n += 1
		root.add_child(merged)
	# D956: the joined parts' own boxes (in the model's space) kept on it: a joined mesh may run from the ground to the
	# ridge, and what looks for the roof (the name banner) reads the parts as they were
	var boxes: Array = root.get_meta(&"part_boxes", [])
	for k: Variant in by_colour:
		boxes.append(by_colour[k])
	for mi: Variant in taken:
		if not lone.has(mi) and is_instance_valid(mi):
			(mi as Node).get_parent().remove_child(mi)
			(mi as Node).queue_free()
	if not boxes.is_empty():
		root.set_meta(&"part_boxes", boxes)


## D956: the meshes joining by material alone keeps whole (as merge() decides them: a mesh with a surface alone in
## its material, until every group left has two parts or more).
static func _lone_by_material(cands: Array[MeshInstance3D]) -> Dictionary:
	var groups: Dictionary = {}
	for mi: MeshInstance3D in cands:
		for surf: int in mi.mesh.get_surface_count():
			var mat: Material = mi.get_active_material(surf)
			var key: String = "%d|%d" % [mat.get_instance_id() if mat != null else 0, mi.cast_shadow]
			if not groups.has(key):
				groups[key] = []
			(groups[key] as Array).append(mi)
	var lone: Dictionary = {}
	var again: bool = true
	while again:
		again = false
		for key: String in groups:
			var left: Array = (groups[key] as Array).filter(func(m: Variant) -> bool: return not lone.has(m))
			if left.size() == 1:
				lone[left[0]] = true
				again = true
	return lone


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


## The parts joined into one mesh, with levels of detail (as the glTF importer makes them); read from the disk cache
## when it was joined before (`disk_name`: its file there, empty when it cannot be kept).
## D956 (the owner: "continue" the merging): a building's plain parts were one draw call a colour (a market shop ~100,
## its hundreds of colours); parts of one soft family (wood, plaster, tile…, the same in all but their colour) are now
## one mesh, each part's colour in its vertices, drawn with the family's one shared material (albedo white). Off: as
## before (one mesh a material).
static var colour_join: bool = true
static var _vc_materials: Dictionary = {}  # family signature -> its shared vertex-colour material
const _NOT_IN_SIG: Array[StringName] = [&"albedo", &"use_vertex_colour"]


## The shared vertex-colour material for a plain soft material (null: not one: textured, toon, a face…).
static func _coloured(mat: Material) -> ShaderMaterial:
	var sm := mat as ShaderMaterial
	if sm == null or sm.get_shader_parameter(&"use_vertex_colour") == true:
		return null
	if sm.shader == ToonMaterials.TOON_SHADER:  # (D958: a plain toon part too: no picture, no card, no colours of its own)
		if sm.get_shader_parameter(&"use_texture") == true or sm.get_shader_parameter(&"billboard_cards") == true \
				or sm.get_shader_parameter(&"use_pattern") == true:
			return null
	elif sm.shader != ToonMaterials.SOFT_SHADER:
		return null
	if sm.get_meta(&"vc_sig", "") == "":
		var sig: String = ""
		for u: Dictionary in sm.shader.get_shader_uniform_list():
			var nm: StringName = StringName(String(u.name))
			if _NOT_IN_SIG.has(nm):
				continue
			var v: Variant = sm.get_shader_parameter(nm)
			sig += "%s=%s;" % [nm, str(v.get_instance_id()) if v is Object else str(v)]
		sm.set_meta(&"vc_sig", sig)
	var key: String = String(sm.get_meta(&"vc_sig"))
	if not _vc_materials.has(key):
		var shared := sm.duplicate() as ShaderMaterial
		shared.resource_name = "SoftJoined"
		shared.set_shader_parameter(&"albedo", Color.WHITE)
		shared.set_shader_parameter(&"use_vertex_colour", true)
		_vc_materials[key] = shared
	return _vc_materials[key]


static func _merged_mesh(parts: Array, mat: Material, disk_name: String = "", coloured: bool = false) -> Mesh:
	var im: ImporterMesh = null
	if not disk_name.is_empty() and FileAccess.file_exists(disk_name):
		im = ResourceLoader.load(disk_name, "ImporterMesh", ResourceLoader.CACHE_MODE_IGNORE) as ImporterMesh
		if im != null and im.get_surface_count() != 1:
			im = null  # (a broken file: joined again and written over)
	var write: bool = im == null and not disk_name.is_empty()
	if im == null:
		im = _join_coloured(parts) if coloured else _join(parts)
	var mesh: ArrayMesh = im.get_mesh()  # (made before the shape goes to be written: the writer only reads it)
	mesh.surface_set_material(0, mat)
	if write:
		var keep: ImporterMesh = im
		_writes.append(WorkerThreadPool.add_task(func() -> void: _write(keep, disk_name), false, "mesh cache"))
		if _writes.size() > 64:  # (the finished ones forgotten)
			_writes = _writes.filter(func(id: int) -> bool: return not WorkerThreadPool.is_task_completed(id))
	return mesh


## The parts' shape joined (no material), with levels of detail when it is big enough to be worth them.
static func _join(parts: Array) -> ImporterMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in parts:  # ([mesh instance, surface, its transform in the model])
		st.append_from((part[0] as MeshInstance3D).mesh, int(part[1]), part[2])
	st.index()
	var arrays: Array = st.commit_to_arrays()
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null)
	if (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() >= 300:  # (small: not worth it)
		im.generate_lods(25.0, 60.0, [])
	return im


## D956: the parts joined with each one's colour in its vertices (linear, as the shader takes it): positions, normals,
## colours and indices (the soft shader needs no UVs: its detail is projected in the model's space).
static func _join_coloured(parts: Array) -> ImporterMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for part: Array in parts:  # ([mesh instance, surface, its transform in the model, its colour])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from((part[0] as MeshInstance3D).mesh, int(part[1]), part[2])
		st.index()
		var a: Array = st.commit_to_arrays()
		var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var pn: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var pi: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var base: int = verts.size()
		var c: Color = (part[3] as Color).srgb_to_linear()
		verts.append_array(pv)
		if pn.size() == pv.size():
			norms.append_array(pn)
		else:
			for _k: int in pv.size():
				norms.append(Vector3.UP)
		for _k: int in pv.size():
			cols.append(c)
		if pi.is_empty():
			for k: int in pv.size():
				idx.append(base + k)
		else:
			for k: int in pi:
				idx.append(base + k)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null)
	if verts.size() >= 300:
		im.generate_lods(25.0, 60.0, [])
	return im


## Waits for the cache writes still going (before the game closes: they must finish while the renderer is there).
static func finish_writes() -> void:
	for id: int in _writes:
		WorkerThreadPool.wait_for_task_completion(id)
	_writes.clear()


## (on a worker thread) The joined shape kept on disk; written under another name first, so a game closed halfway
## never leaves half a file.
static func _write(im: ImporterMesh, path: String) -> void:
	var temp: String = path + ".tmp.res"
	if ResourceSaver.save(im, temp, ResourceSaver.FLAG_COMPRESS) == OK:
		DirAccess.rename_absolute(temp, path)


## The disk cache's file for these parts (empty: not kept, e.g. a mesh made in code, with no model file).
static func _disk_name(parts: Array) -> String:
	if not disk_cache:
		return ""
	if _cache_dir.is_empty():
		_cache_dir = _open_cache()
		if _cache_dir.is_empty():
			disk_cache = false
			return ""
	var sig: String = ""
	for part: Array in parts:
		var path: String = (part[0] as MeshInstance3D).mesh.resource_path
		var file: String = path.get_slice("::", 0)
		if path.is_empty() or file == path:  # (no model file behind it, or a mesh saved on its own: kept out)
			return ""
		if not _file_times.has(file):
			_file_times[file] = FileAccess.get_modified_time(file)
		sig += "%s#%d@%d@%s|" % [path, int(part[1]), int(_file_times[file]), str(part[2])]
	return _cache_dir + sig.md5_text() + ".res"


## This version's cache folder (made if needed); other versions' folders are removed.
static func _open_cache() -> String:
	var version: String = "v%d_%s" % [CACHE_VERSION, String(ProjectSettings.get_setting("application/config/version", "0"))]
	var dir: String = CACHE_ROOT + version.validate_filename() + "/"
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		return ""
	for old: String in DirAccess.get_directories_at(CACHE_ROOT):
		if old != version.validate_filename():
			_remove_tree(CACHE_ROOT + old)
	return dir


static func _remove_tree(dir: String) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		_remove_tree(dir + "/" + sub)
	for f: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir)
