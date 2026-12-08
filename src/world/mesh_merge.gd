class_name MeshMerge
extends RefCounted
## Fewer draw calls (D110: the market and the farm ran near 30 fps with 2,300–3,700 draw calls; a building is made of
## hundreds of parts): a model's static parts are joined into one mesh per material when it is placed. Kept apart:
## the roof (joined into its own mesh per material, so it still lifts away as one: RoofReveal), the goods a stall shows
## (StockDisplay), a field's crop cards and props, nested groups (moving parts like the water wheel) and camera-facing
## cards. A look-neutral change: the same triangles, the same materials.

const KEEP: Array[String] = ["Daikon", "Rice", "Can", "Spout", "Hoe", "Emblem", "NameSign"]


static func _kept(n: String) -> bool:
	for k: String in KEEP:
		if n.begins_with(k):
			return true
	return StockDisplay.is_good(n)


## Joins `root`'s direct mesh children by (roof or not, material, shadow).
static func merge(root: Node3D) -> void:
	var groups: Dictionary = {}
	for child: Node in root.get_children():
		var mi := child as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.visible or mi.get_child_count() > 0 or mi.extra_cull_margin > 0.0 \
				or mi.mesh.get_surface_count() != 1 or _kept(String(mi.name)):
			continue
		var mat: Material = mi.get_active_material(0)
		var roof: bool = RoofReveal.is_roof(String(mi.name))
		var key: String = "%s|%d|%d" % [roof, mat.get_instance_id() if mat != null else 0, mi.cast_shadow]
		if not groups.has(key):
			groups[key] = {"roof": roof, "mat": mat, "shadow": mi.cast_shadow, "parts": []}
		(groups[key].parts as Array).append(mi)
	var n: int = 0
	for key: String in groups:
		var g: Dictionary = groups[key]
		var parts: Array = g.parts
		if parts.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for mi: MeshInstance3D in parts:
			st.append_from(mi.mesh, 0, mi.transform)
		var merged := MeshInstance3D.new()
		merged.mesh = st.commit()
		merged.name = ("MergedRoof%d" if bool(g.roof) else "Merged%d") % n
		merged.material_override = null
		merged.mesh.surface_set_material(0, g.mat)
		merged.cast_shadow = g.shadow
		n += 1
		for mi: MeshInstance3D in parts:
			root.remove_child(mi)
			mi.queue_free()
		root.add_child(merged)
