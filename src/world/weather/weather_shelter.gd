class_name WeatherShelter
extends Node3D
## D213 (the owner: "keep the stall goods clean from snow… the weather needs to look real: players will walk the market
## and the farm in third person later"): snow and rain land only where the sky is open. Once, and again after anything
## is built or moved, the place is drawn from straight above for one frame and its depth turned into the height of the
## highest thing at each spot (weather_shelter.gdshader). The world's shaders read it (weather_cover.gdshaderinc,
## open_sky): a surface well under a roof, an eave, a parasol or a tree stays dry and clean.
## Characters and animals (layer 2) and the weather itself are not drawn into it.

## The square drawn, centred on the place (metres), and its pixels (about 16 cm each).
const SIZE: float = 240.0
const PIXELS: int = 1536
const BASE: float = -5.0
const RANGE: float = 60.0
## The layer only this pass's quad is on (every place camera leaves it out).
const PASS_LAYER: int = 1 << 19
const PASS_SHADER: Shader = preload("res://src/world/weather/weather_shelter.gdshader")

var texture: ImageTexture
var _dirty: bool = true
var _busy: bool = false
var _rect: Vector4 = Vector4.ZERO


## Something was built, moved or removed: draw it again (a moment later, once it stands).
func mark_dirty() -> void:
	_dirty = true


func _enter_tree() -> void:
	_publish()


func _process(_delta: float) -> void:
	if _dirty and not _busy and is_inside_tree():
		_render()


func _render() -> void:
	_dirty = false
	_busy = true
	var place := get_parent() as Node3D
	while place != null and not place is PlaceBase:
		place = place.get_parent() as Node3D
	var centre: Vector3 = place.global_position if place != null else Vector3.ZERO
	var vp := SubViewport.new()
	vp.size = Vector2i(PIXELS, PIXELS)
	vp.use_hdr_2d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.positional_shadow_atlas_size = 0
	add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = SIZE
	cam.near = 0.5
	cam.far = RANGE + 1.0
	cam.cull_mask = 1 | PASS_LAYER
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam.environment = env
	vp.add_child(cam)
	# (looking straight down: image right = +x, image down = +z)
	cam.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(centre.x, BASE + RANGE, centre.z))
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = PASS_SHADER
	mat.set_shader_parameter(&"base", BASE)
	mat.set_shader_parameter(&"range", RANGE)
	mesh.material = mat
	quad.mesh = mesh
	quad.layers = PASS_LAYER
	quad.extra_cull_margin = 16384.0
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(quad)
	quad.position = Vector3(0, 0, -1.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return
	var img: Image = vp.get_texture().get_image()
	vp.queue_free()
	_busy = false
	if img == null or img.is_empty():
		return
	img.convert(Image.FORMAT_RH)
	if texture == null or texture.get_size() != Vector2(img.get_size()):
		texture = ImageTexture.create_from_image(img)
	else:
		texture.update(img)
	_rect = Vector4(centre.x - SIZE * 0.5, centre.z - SIZE * 0.5, SIZE, 0.0)
	_publish()


func _publish() -> void:
	if texture == null:
		RenderingServer.global_shader_parameter_set(&"shelter_rect", Vector4.ZERO)
		return
	RenderingServer.global_shader_parameter_set(&"shelter_map", texture)
	RenderingServer.global_shader_parameter_set(&"shelter_rect", _rect)
	RenderingServer.global_shader_parameter_set(&"shelter_level", Vector4(BASE, RANGE, 0.0, 0.0))


## The height of the highest thing above (x, z), or -INF where nothing was drawn (for tests and the walkers).
func top_at(x: float, z: float) -> float:
	if texture == null or _rect.z <= 0.0:
		return -INF
	var img: Image = texture.get_image()
	var px := Vector2i(int((x - _rect.x) / _rect.z * img.get_width()), int((z - _rect.y) / _rect.z * img.get_height()))
	if px.x < 0 or px.y < 0 or px.x >= img.get_width() or px.y >= img.get_height():
		return -INF
	return img.get_pixelv(px).r * RANGE + BASE
