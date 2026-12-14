class_name Footprint
extends RefCounted
## The owner (11 Dec): "make the footprint the same for the farm and the market, and not too visible". One look for
## both build modes: soft see-through patches on the ground, green where it fits, red where not, a pale gold for the
## cells in front that need a path. The market draws them per grid cell; the farm (no grid) one rounded patch.

## D577 (the owner: "use the old one (the soft patch); why is it larger than what touches the ground?"): the old soft
## patch, sized to what stands on the ground (object_rect: a tree's trunk, a house's walls, not its crown or eaves).
const OK: Color = Color(0.55, 1.0, 0.62, 0.2)
const BAD: Color = Color(1.0, 0.42, 0.36, 0.26)
## How high above an object's lowest point a part may start and still count as standing on the ground.
const GROUND_REACH: float = 0.5
const FRONT: Color = Color(1.0, 0.86, 0.5, 0.16)
const PICK: Color = Color(1.0, 0.88, 0.5, 0.16)  # (copying: the area chosen)

static var _soft: ImageTexture


## A rounded square with soft edges (white; tinted by the material's colour).
## The outline's colour (D571: green, red, or another).
static func tint(mi: MeshInstance3D, colour: Color) -> void:
	if mi != null and mi.material_override is ShaderMaterial:
		(mi.material_override as ShaderMaterial).set_shader_parameter(&"tint", colour)
	elif mi != null and mi.material_override is StandardMaterial3D:
		(mi.material_override as StandardMaterial3D).albedo_color = colour


## D571, D577: the ground an object stands on, world x/z: its points reaching down to its base (within GROUND_REACH),
## not what hangs over it (a crown, eaves, a sign), read from the meshes' own vertices (models are merged: a tree's
## trunk and crown are one mesh); its ground shade and sign left out. Kept while the object stays where it is.
static func object_rect(node: Node3D) -> Rect2:
	var local: Rect2 = _local_base(node)
	var t: Transform3D = node.global_transform
	var r := Rect2()
	var first: bool = true
	for c: Vector2 in [local.position, Vector2(local.end.x, local.position.y), local.end, Vector2(local.position.x, local.end.y)]:
		var w: Vector3 = t * Vector3(c.x, 0.0, c.y)
		if first:
			r = Rect2(w.x, w.z, 0, 0)
			first = false
		else:
			r = r.expand(Vector2(w.x, w.z))
	return r


## The base in the object's own space, worked out once (it moves and turns every frame while held).
static func _local_base(node: Node3D) -> Rect2:
	var key: int = node.get_child_count()
	if node.has_meta(&"base_key") and int(node.get_meta(&"base_key")) == key:
		return node.get_meta(&"base_rect")
	var inv: Transform3D = node.global_transform.affine_inverse()
	var pts: PackedVector3Array = PackedVector3Array()
	var base: float = INF
	for mi: Node in node.find_children("*", "MeshInstance3D", true, false):
		var top: Node = mi
		while top.get_parent() != node and top.get_parent() != null:
			top = top.get_parent()
		if String(top.name).begins_with("Contact") or String(top.name).begins_with("Emblem") or (mi as MeshInstance3D).mesh == null:
			continue
		var t: Transform3D = inv * (mi as MeshInstance3D).global_transform
		var faces: PackedVector3Array = PlaceBase._faces_of((mi as MeshInstance3D).mesh)
		for i: int in range(0, faces.size(), 3):  # (a point a triangle: enough for its outline)
			var w: Vector3 = t * faces[i]
			pts.append(w)
			base = minf(base, w.y)
	var r := Rect2()
	var first: bool = true
	var reach: float = GROUND_REACH / maxf(node.global_transform.basis.get_scale().y, 0.01)
	for w: Vector3 in pts:
		if w.y > base + reach:
			continue
		if first:
			r = Rect2(w.x, w.z, 0, 0)
			first = false
		else:
			r = r.expand(Vector2(w.x, w.z))
	node.set_meta(&"base_key", key)
	node.set_meta(&"base_rect", r)
	return r


static func soft_texture() -> ImageTexture:
	if _soft != null:
		return _soft
	var n: int = 64
	var image := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var half: float = n / 2.0
	for y: int in n:
		for x: int in n:
			var q := Vector2(absf(x + 0.5 - half), absf(y + 0.5 - half)) - Vector2(half - 14.0, half - 14.0)
			var d: float = Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - 10.0
			image.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - (d + 4.0) / 6.0, 0.0, 1.0)))
	_soft = ImageTexture.create_from_image(image)
	return _soft


## A flat soft patch under a thing (its base: object_rect), scaled to its size; tint() colours it.
static func patch() -> MeshInstance3D:
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = soft_texture()
	m.disable_receive_shadows = true
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
