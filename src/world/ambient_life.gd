class_name AmbientLife
extends Node3D
## The small life that makes a place feel lived in (D108): butterflies drifting over the fields and gardens by day,
## fireflies blinking low over the grass at night, and steam rising from the stalls, stores and restaurants that cook
## while the market is open. Around where the camera looks, like the weather. A look only; off with reduced motion.

const AREA: Vector3 = Vector3(36.0, 2.2, 36.0)
const BUTTERFLIES_FARM: int = 26
const BUTTERFLIES_MARKET: int = 6
const FIREFLIES: int = 70
## The families of goods that cook (steam rises while the market is open).
const STEAMY: Array[String] = ["sweets", "tea", "tofu", "fish"]

var place: PlaceBase
var _butterflies: GPUParticles3D
var _fireflies: GPUParticles3D
var _steam: Dictionary = {}   # building node -> its steam
var _check: float = 0.0


func _ready() -> void:
	if UiMotion.is_reduced():
		return
	_butterflies = _make_butterflies(BUTTERFLIES_FARM if place is FarmBase else BUTTERFLIES_MARKET)
	_fireflies = _make_fireflies()


func _process(delta: float) -> void:
	if place == null or place.camera == null or _butterflies == null:
		return
	var at: Vector3 = place.camera.target_position
	_butterflies.global_position = at + Vector3(0, 1.4, 0)
	_fireflies.global_position = at + Vector3(0, 1.2, 0)
	_check -= delta
	if _check > 0.0:
		return
	_check = 0.5
	var night: bool = place.is_night()
	_butterflies.emitting = not night
	_fireflies.emitting = night
	_update_steam()


## Steam over the cooking places while the market is open (and over none when it is closed).
func _update_steam() -> void:
	var game: GameState = place.game
	var open: bool = game != null and (game.market_open_at > 0 or game.market_always_open)
	for slot: BuildingSlot in place.layout.buildings if place.layout != null else []:
		var node := place.building_nodes.get(slot.id) as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var cooks: bool = slot.in_menu and game != null and STEAMY.has(game.family_of(String(slot.id)))
		var want: bool = open and cooks
		var steam := _steam.get(node) as GPUParticles3D
		if want and (steam == null or not is_instance_valid(steam)):
			steam = _make_steam()
			node.add_child(steam)
			steam.position = Vector3(0.0, 2.3, 0.0)
			_steam[node] = steam
		elif steam != null and is_instance_valid(steam):
			steam.emitting = want


func _make_butterflies(n: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.visibility_aabb = AABB(-AREA, AREA * 2.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(AREA.x * 0.5, 0.8, AREA.z * 0.5)
	pm.gravity = Vector3.ZERO
	pm.direction = Vector3(1, 0.2, 0.3)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 0.9
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.6
	pm.turbulence_noise_scale = 3.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.95, 0.55))
	ramp.set_color(1, Color(0.98, 0.70, 0.86))
	ramp.add_point(0.5, Color(1.0, 1.0, 1.0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_initial_ramp = gt
	p.process_material = pm
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.28, 0.2)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.4
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = _wings_texture()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = mat
	p.draw_pass_1 = mesh
	add_child(p)
	return p


func _make_fireflies() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = FIREFLIES
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.emitting = false
	p.visibility_aabb = AABB(-AREA, AREA * 2.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(AREA.x * 0.5, 0.9, AREA.z * 0.5)
	pm.gravity = Vector3.ZERO
	pm.spread = 180.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.25
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	var fade := Curve.new()  # (each blinks on and off over its life)
	fade.add_point(Vector2(0.0, 0.0))
	fade.add_point(Vector2(0.3, 1.0))
	fade.add_point(Vector2(0.55, 0.2))
	fade.add_point(Vector2(0.75, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = fade
	pm.alpha_curve = ct
	pm.color = Color(0.85, 1.0, 0.45)
	p.process_material = pm
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.12, 0.12)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = Weather._dot_texture()
	mesh.material = mat
	p.draw_pass_1 = mesh
	add_child(p)
	return p


func _make_steam() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 10
	p.lifetime = 2.6
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.25
	pm.gravity = Vector3(0, 0.25, 0)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 0.6
	pm.scale_min = 0.8
	pm.scale_max = 1.4
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(1.0, 1.6))
	var gc := CurveTexture.new()
	gc.curve = grow
	pm.scale_curve = gc
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 0.0))
	fade.add_point(Vector2(0.2, 0.55))
	fade.add_point(Vector2(1.0, 0.0))
	var ft := CurveTexture.new()
	ft.curve = fade
	pm.alpha_curve = ft
	pm.color = Color(1, 1, 1, 0.8)
	p.process_material = pm
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.5, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = Weather._dot_texture()
	mesh.material = mat
	p.draw_pass_1 = mesh
	return p


static var _wings: Texture2D


## A butterfly seen from above: two pairs of round wings and a thin body (white: tinted per butterfly).
static func _wings_texture() -> Texture2D:
	if _wings == null:
		var img := Image.create(32, 24, false, Image.FORMAT_RGBA8)
		for y: int in 24:
			for x: int in 32:
				var on: bool = false
				for c: Vector2 in [Vector2(9, 8), Vector2(23, 8)]:
					on = on or Vector2(x, y).distance_to(c) < 7.5
				for c: Vector2 in [Vector2(11, 17), Vector2(21, 17)]:
					on = on or Vector2(x, y).distance_to(c) < 5.0
				var body: bool = absf(x - 15.5) < 1.2 and y > 3 and y < 21
				if body:
					img.set_pixel(x, y, Color(0.25, 0.2, 0.2, 1))
				elif on:
					img.set_pixel(x, y, Color(1, 1, 1, 1))
		_wings = ImageTexture.create_from_image(img)
	return _wings
