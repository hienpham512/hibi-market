class_name Footprint
extends RefCounted
## The owner (11 Dec): "make the footprint the same for the farm and the market, and not too visible". One look for
## both build modes: soft see-through patches on the ground, green where it fits, red where not, a pale gold for the
## cells in front that need a path. The market draws them per grid cell; the farm (no grid) one rounded patch.

## D571, D576 (the owner: "a thin line round its base"): a thin line tracing the whole object's base (object_rect), no
## fill: green where it may stand, red where not.
const OK: Color = Color(0.45, 1.0, 0.55, 0.95)
const BAD: Color = Color(1.0, 0.36, 0.3, 0.95)
const LINE_M: float = 0.07  # (the line's width, metres: the same however big the thing)
const OUTLINE_SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.45, 1.0, 0.55, 0.95);
uniform float line_m = 0.07;
varying vec2 size_m;
void vertex() {
	size_m = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
}
void fragment() {
	vec2 d2 = min(UV, 1.0 - UV) * size_m;
	float d = min(d2.x, d2.y);
	float line = 1.0 - smoothstep(line_m * 0.6, line_m, d);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * line;
}
"""
static var _outline: Shader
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


## D571: the ground under a whole object (all its meshes but its sign and ground shade), seen from above, world x/z.
static func object_rect(node: Node3D) -> Rect2:
	var r := Rect2()
	var first: bool = true
	for mi: Node in node.find_children("*", "MeshInstance3D", true, false):
		var top: Node = mi
		while top.get_parent() != node and top.get_parent() != null:
			top = top.get_parent()
		if String(top.name).begins_with("Contact") or String(top.name).begins_with("Emblem"):
			continue
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		var br := Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
		r = br if first else r.merge(br)
		first = false
	return r if not first else Rect2(node.global_position.x, node.global_position.z, 0, 0)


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
	if _outline == null:
		_outline = Shader.new()
		_outline.code = OUTLINE_SHADER
	var m := ShaderMaterial.new()
	m.shader = _outline
	m.set_shader_parameter(&"line_m", LINE_M)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
