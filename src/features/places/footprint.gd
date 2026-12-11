class_name Footprint
extends RefCounted
## The owner (11 Dec): "make the footprint the same for the farm and the market, and not too visible". One look for
## both build modes: soft see-through patches on the ground, green where it fits, red where not, a pale gold for the
## cells in front that need a path. The market draws them per grid cell; the farm (no grid) one rounded patch.

const OK: Color = Color(0.55, 1.0, 0.62, 0.2)
const BAD: Color = Color(1.0, 0.42, 0.36, 0.26)
const FRONT: Color = Color(1.0, 0.86, 0.5, 0.16)
const PICK: Color = Color(1.0, 0.88, 0.5, 0.16)  # (copying: the area chosen)

static var _soft: ImageTexture


## A rounded square with soft edges (white; tinted by the material's colour).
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


## A flat patch for the farm's build mode, `size` metres across.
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
