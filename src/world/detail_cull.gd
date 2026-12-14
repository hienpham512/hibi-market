class_name DetailCull
extends RefCounted
## D456 (the owner 13 Dec: "really laggy with a lot of decorations, stalls, helpers; optimise, try everything"): small
## meshes are not drawn once they would be under ~3 pixels tall on screen (a pebble past ~25 m, a 15 cm leaf past
## ~75 m): with the 30° camera at 900 px, a thing of radius r is ~1,680·r/d pixels, so it stops at d = 500·r.
## The market had ~12,700 meshes (5,400 draw calls) seen from up to 88 m: most of its tiny parts were drawn as dots.
## Characters and anything given its own range are left alone; big things are never touched.

const PER_METRE: float = 500.0
const ONLY_UNDER: float = 0.2  # (radius in metres: bigger things are drawn at every distance the camera reaches)


## Watches a place: every small mesh in it now and each one added later gets its range.
static func watch(place: Node3D) -> void:
	apply(place)
	# (D557: the place held loosely: after a reload (New game, the dev account) the old place is gone, and holding it
	# directly made every node added afterwards an engine error; the listener lets go of itself then)
	var tree := Engine.get_main_loop() as SceneTree
	var ref: WeakRef = weakref(place)
	var listener: Array = []
	listener.append(func(n: Node) -> void:  # (a place may be built off screen)
		var pl := ref.get_ref() as Node3D
		if pl == null:
			if tree.node_added.is_connected(listener[0]):
				tree.node_added.disconnect(listener[0])
			return
		if n is MeshInstance3D and pl.is_ancestor_of(n):
			_set_range(n as MeshInstance3D))
	tree.node_added.connect(listener[0])


static func apply(root: Node) -> void:
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		_set_range(n as MeshInstance3D)


static func _set_range(mi: MeshInstance3D) -> void:
	if mi.mesh == null or mi.visibility_range_end > 0.0 or mi.skeleton != NodePath("") and mi.get_node_or_null(mi.skeleton) != null:
		return
	for p: Node in [mi.get_parent(), mi.get_parent().get_parent() if mi.get_parent() != null else null]:
		if p is MarketCharacter:
			return
	var s: Vector3 = mi.global_transform.basis.get_scale() if mi.is_inside_tree() else mi.transform.basis.get_scale()
	var r: float = (mi.get_aabb().size * s.abs()).length() * 0.5
	if r <= 0.0 or r >= ONLY_UNDER:
		return
	mi.visibility_range_end = PER_METRE * r
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED  # (a dot vanishing: no fade pass)
