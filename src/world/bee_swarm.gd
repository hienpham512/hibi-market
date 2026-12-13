class_name BeeSwarm
extends RefCounted
## D488 (the owner, of the bee hives' fence: "it should have bees flying around, not fences"): a few small bees, amber
## with a dark band, darting and hovering round the hives at flower height. Particles (one draw call), no shadow.

const AMOUNT: int = 22


static func make() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Bees"
	p.amount = AMOUNT
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.position = Vector3(0, 0.9, 0)
	p.visibility_aabb = AABB(Vector3(-3, -1.5, -3), Vector3(6, 3, 6))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.4
	pm.gravity = Vector3.ZERO
	pm.direction = Vector3(1, 0.1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.1
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 3.0
	pm.turbulence_noise_scale = 1.6
	pm.turbulence_noise_speed = Vector3(0.6, 0.4, 0.6)
	var fade := Curve.new()  # (each bee appears and goes softly)
	fade.add_point(Vector2(0.0, 0.0))
	fade.add_point(Vector2(0.15, 1.0))
	fade.add_point(Vector2(0.85, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = fade
	pm.scale_curve = ct
	p.process_material = pm
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.18, 0.14)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.4
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = _bee_texture()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = mat
	p.draw_pass_1 = mesh
	return p


## A bee seen from the side: an amber body with a dark band, two pale wings over it.
static func _bee_texture() -> ImageTexture:
	var w: int = 24
	var h: int = 18
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y: int in h:
		for x: int in w:
			var body: float = pow((x - 12.0) / 8.0, 2.0) + pow((y - 11.0) / 5.0, 2.0)
			if body <= 1.0:
				var band: bool = (x >= 11 and x <= 13) or (x >= 6 and x <= 7)
				img.set_pixel(x, y, Color(0.18, 0.12, 0.06) if band else Color(0.98, 0.72, 0.18))
				continue
			for wx: float in [9.0, 14.0]:
				var wing: float = pow((x - wx) / 4.0, 2.0) + pow((y - 5.0) / 4.0, 2.0)
				if wing <= 1.0:
					img.set_pixel(x, y, Color(0.92, 0.96, 1.0, 0.9))
	return ImageTexture.create_from_image(img)
