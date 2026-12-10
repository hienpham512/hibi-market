class_name TextureBudget
extends RefCounted
## D215 (the owner: "the game is still very laggy because of the high quality HD art; reduce the resolution of the art
## to make it lighter"): in play, the characters' pictures (their painted colours and their face atlases, 1024 px and
## stored uncompressed, 4 MB each, two or three a character) are drawn at the graphics level's size instead:
## 256 px on Low, 512 px on Medium (a sixteenth or a quarter of the memory), full size on High. A character is about a
## hundred pixels tall on screen, so nothing visible is lost. Each picture is shrunk once and shared by every copy.
## Off outside play (the Character Studio and the look-dev tools keep the full pictures).

static var enabled: bool = false
static var _made: Dictionary = {}  # source path (or id) -> its smaller copy; the source itself is not kept, so it can go


## The texture at most `GraphicsQuality.texture_side()` pixels on its longer side (the same one when already small,
## when off, or when it cannot be read).
static func fit(texture: Texture2D) -> Texture2D:
	if not enabled or texture == null:
		return texture
	var side: int = GraphicsQuality.texture_side()
	if maxi(texture.get_width(), texture.get_height()) <= side:
		return texture
	var key: String = texture.resource_path if not texture.resource_path.is_empty() else str(texture.get_instance_id())
	if _made.has(key):
		return _made[key]
	var image: Image = texture.get_image()
	if image == null or image.is_empty():
		return texture
	if image.is_compressed():
		image.decompress()
	var mipmaps: bool = image.has_mipmaps()
	if mipmaps:
		image.clear_mipmaps()
	var f: float = float(side) / float(maxi(image.get_width(), image.get_height()))
	while image.get_width() > roundi(texture.get_width() * f) * 2:  # (halving step by step: a clean box filter)
		image.resize(image.get_width() / 2, image.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	image.resize(maxi(1, roundi(texture.get_width() * f)), maxi(1, roundi(texture.get_height() * f)), Image.INTERPOLATE_BILINEAR)
	if mipmaps:
		image.generate_mipmaps()
	if texture is ImageTexture:  # (a picture inside a model: made smaller in place, so the full one leaves memory)
		(texture as ImageTexture).set_image(image)
		return texture
	var small := ImageTexture.create_from_image(image)
	_made[key] = small
	return small


## Every texture on the node's materials (shader parameters and standard albedo) through fit().
static func fit_node(root: Node) -> void:
	if not enabled:
		return
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			_fit_material(mi.get_active_material(s))
		_fit_material(mi.material_override)


static func _fit_material(material: Material) -> void:
	if material is ShaderMaterial:
		var sm := material as ShaderMaterial
		if sm.shader == null:
			return
		for u: Dictionary in sm.shader.get_shader_uniform_list():
			var v: Variant = sm.get_shader_parameter(u.name)
			if v is Texture2D:
				var small: Texture2D = fit(v)
				if small != v:
					sm.set_shader_parameter(u.name, small)
	elif material is BaseMaterial3D:
		var bm := material as BaseMaterial3D
		if bm.albedo_texture != null:
			bm.albedo_texture = fit(bm.albedo_texture)


## Forgets the copies (the graphics level changed: characters made from now on use the new size).
static func clear() -> void:
	_made.clear()
