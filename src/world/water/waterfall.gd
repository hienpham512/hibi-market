class_name Waterfall
extends Node3D
## A waterfall from a cliff's lip down to a pool (the farm's, world.md 4.1): a gently bowed sheet of falling water,
## a churning foam ring where it lands, and mist drifting up from it.

const SHADER: Shader = preload("res://src/world/water/waterfall.gdshader")

## The lip (top middle) and the foot (where it lands), world positions; its width.
var lip: Vector3 = Vector3.ZERO
var foot: Vector3 = Vector3.ZERO
var width: float = 3.0


func build() -> void:
	var sheet := MeshInstance3D.new()
	sheet.name = "Sheet"
	sheet.mesh = _sheet()
	var material := ShaderMaterial.new()
	material.shader = SHADER
	sheet.material_override = material
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	var pool := MeshInstance3D.new()
	pool.name = "Foam"
	var disc := PlaneMesh.new()
	disc.size = Vector2(width * 2.4, width * 2.0)
	pool.mesh = disc
	var foam := ShaderMaterial.new()
	foam.shader = SHADER
	foam.set_shader_parameter(&"pool", true)
	pool.material_override = foam
	pool.position = foot + Vector3(0, 0.03, 0.4)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	var mist := CPUParticles3D.new()
	mist.name = "Mist"
	mist.amount = 26
	mist.lifetime = 3.5
	mist.position = foot + Vector3(0, 0.3, 0.3)
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(width * 0.6, 0.2, 0.6)
	mist.direction = Vector3(0, 1, 0.3)
	mist.spread = 25.0
	mist.initial_velocity_min = 0.4
	mist.initial_velocity_max = 0.9
	mist.gravity = Vector3(0, 0.05, 0)
	mist.scale_amount_min = 1.2
	mist.scale_amount_max = 2.4
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(0.4, 1.0))
	curve.add_point(Vector2(1, 1.3))
	mist.scale_amount_curve = curve
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var puff := StandardMaterial3D.new()
	puff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	puff.vertex_color_use_as_albedo = true
	puff.albedo_texture = _soft_dot()
	quad.material = puff
	mist.mesh = quad
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.add_point(0.25, Color(1, 1, 1, 0.35))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0.0))
	mist.color_ramp = fade
	add_child(mist)


## The sheet: a strip from the lip to the foot, bowed outward a little (it leaves the lip and falls).
func _sheet() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: int = 12
	var out := Vector3(0, 0, 1) * clampf((foot.z - lip.z) * 0.35, 0.3, 1.6)
	for j: int in rows:
		for pair: Array in [[float(j) / rows, float(j + 1) / rows]]:
			var t0: float = pair[0]
			var t1: float = pair[1]
			var p0: Vector3 = lip.lerp(foot, t0 * t0) + out * sin(t0 * PI * 0.9)
			var p1: Vector3 = lip.lerp(foot, t1 * t1) + out * sin(t1 * PI * 0.9)
			var w0: float = width * (1.0 + 0.25 * t0)
			var w1: float = width * (1.0 + 0.25 * t1)
			var q: Array[Vector3] = [p0 + Vector3(-w0 / 2, 0, 0), p0 + Vector3(w0 / 2, 0, 0), p1 + Vector3(w1 / 2, 0, 0), p1 + Vector3(-w1 / 2, 0, 0)]
			var uv: Array[Vector2] = [Vector2(0, t0), Vector2(1, t0), Vector2(1, t1), Vector2(0, t1)]
			for idx: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(uv[idx])
				st.add_vertex(q[idx])
	st.generate_normals()
	return st.commit()


static func _soft_dot() -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y: int in 32:
		for x: int in 32:
			var d: float = Vector2(x - 15.5, y - 15.5).length() / 15.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 2))
	return ImageTexture.create_from_image(img)
