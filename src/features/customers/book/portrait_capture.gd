extends Node
## Writes every customer's Customer Book portrait: assets/textures/portraits/<id>.png, 256 px, transparent, the head
## and a little of the shoulders in a 3/4 view, made exactly as in the cast viewer (MarketCharacter with the world's
## toon materials, its painted face and its SpiritEffects) under a fixed morning light. A dev tool, not gameplay.
##
## Pictures instead of live viewports: the Book then opens at once (48 small textures, no 3D), its tests need no GPU,
## and the pictures can be looked over and committed. Run it again after a character's model or face changes.
##
## From a synced copy only (never the main folder while the editor is open; CLAUDE.md workflow 6), windowed (it needs
## the GPU):
##   godot --path <copy> res://src/features/customers/book/portrait_capture.tscn -- [--portrait-out=<folder>]
##     [--portrait-only=c01_hana,y24_nurarihyon] [--portrait-hour=10.5]
## then copy the pictures (and their .import files) back into assets/textures/portraits/.

const SKY_SHADER: Shader = preload("res://src/world/lighting/painted_sky.gdshader")
const OUT: String = "res://assets/textures/portraits"
const SIZE: int = 256
## The picture rendered before the head is cut out of it.
const RENDER_SIZE: int = 1024
## The smallest square cut (render pixels): the typical head's cut (Kenta, Sakura, Akane: ~330).
const MIN_SIDE: float = 320.0
const FOV: float = 30.0
## The 3/4 view: degrees round from the front (as the viewer's default view) and from above.
const YAW_DEG: float = 28.0
const PITCH_DEG: float = 6.0
const HOUR: float = 10.5
## The face every portrait shows.
const EXPRESSION: MarketCharacter.FaceExpression = MarketCharacter.FaceExpression.HAPPY
## Frames for the first pose (and the face) to settle before the picture.
const SETTLE_FRAMES: int = 10

var _viewport: SubViewport
var _camera: Camera3D
var _lighting: DayLighting
var _preview: TextureRect


func _ready() -> void:
	_build()
	_run.call_deferred()


func _build() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(RENDER_SIZE, RENDER_SIZE)
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR  # (transparent: the viewport's transparent_bg)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.adjustment_enabled = true
	world.environment = env
	_viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	sun.shadow_normal_bias = 2.5
	sun.shadow_bias = 0.04
	sun.directional_shadow_max_distance = 10.0
	_viewport.add_child(sun)
	_lighting = DayLighting.new()
	_lighting.sun = sun
	_lighting.environment = world
	_lighting.fixed_hour = HOUR
	_lighting.camera_yaw = deg_to_rad(YAW_DEG) + MarketCamera.DEFAULT_YAW  # (the key light at the top left)
	_viewport.add_child(_lighting)
	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.current = true
	_viewport.add_child(_camera)
	var back := ColorRect.new()  # (the window: the last picture on the Book's cream, to watch it go)
	back.color = UiStyle.CREAM
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_preview = TextureRect.new()
	_preview.set_anchors_preset(Control.PRESET_CENTER)
	_preview.custom_minimum_size = Vector2(SIZE, SIZE)
	_preview.position = Vector2(-SIZE / 2.0, -SIZE / 2.0)
	add_child(_preview)


static func _argument(prefix: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return ""


func _run() -> void:
	var folder: String = _argument("--portrait-out=")
	if folder.is_empty():
		folder = ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(folder)
	if not _argument("--portrait-hour=").is_empty():
		_lighting.fixed_hour = _argument("--portrait-hour=").to_float()
	_lighting.apply_now()
	var cast: PackedStringArray = _argument("--portrait-cast=").split(",", false)
	if not cast.is_empty():  # (the story's speakers, by cast id: data/characters/<id>.tres)
		for id: String in cast:
			var data := load("res://data/characters/%s.tres" % id) as CastCharacterData
			if data == null or data.model == null:
				continue
			var picture: Image = await _portrait(data)
			if picture != null:
				picture.save_png(folder.path_join("%s.png" % id))
				print("captured ", id)
		get_tree().quit()
		return
	var only: PackedStringArray = _argument("--portrait-only=").split(",", false)
	for profile: CustomerProfile in CustomerBook.load_profiles():
		if profile.character == null or (not only.is_empty() and not only.has(String(profile.id))):
			continue
		var image: Image = await _portrait(profile.character)
		if image == null:
			push_warning("no portrait for %s" % profile.id)
			continue
		var path: String = folder.path_join("%s.png" % profile.id)
		image.save_png(path)
		_preview.texture = ImageTexture.create_from_image(image)
		print("captured ", path)
	get_tree().quit()


## One character's portrait: rendered from the front-left, then cut to its head (from the top of its hair, hat or ears
## to just under its chin) so hats and big heads all fit.
func _portrait(data: CastCharacterData) -> Image:
	var character := MarketCharacter.new()
	character.model_scene = data.model
	character.colour_texture = data.colour_texture  # (D834)
	character.lighting = _lighting
	character.shadow_size = 0.0
	if not data.special_face.is_empty():
		character.special_face = MarketCharacter.FaceExpression.get(String(data.special_face),
			MarketCharacter.FaceExpression.HAPPY)
	_viewport.add_child(character)
	character.set_process(false)  # (no blinking, no bobbing: a still picture)
	if not data.still_face:
		character.set_expression(EXPRESSION)
	var effects: SpiritEffects = SpiritEffects.from_data(_portrait_data(data))
	if effects != null:
		character.add_child(effects)
	for i: int in SETTLE_FRAMES:
		await get_tree().process_frame
	var height: float = data.height_m
	var neck: Vector3 = character.head_position()
	if neck == Vector3.INF:
		neck = Vector3(0, height * 0.55, 0)
	# a generous first frame: the whole upper body and room above for hats and ears
	var target := Vector3(0, neck.y + height * 0.15, 0)
	var half_view: float = tan(deg_to_rad(FOV / 2.0))
	var distance: float = (height * 0.7) / half_view
	var yaw: float = deg_to_rad(YAW_DEG)
	var pitch: float = deg_to_rad(PITCH_DEG)
	_camera.position = target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	_camera.look_at(target, Vector3.UP)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var shot: Image = _viewport.get_texture().get_image()
	var chin: float = _camera.unproject_position(neck).y
	_viewport.remove_child(character)
	character.queue_free()
	shot.convert(Image.FORMAT_RGBA8)
	return crop_head(shot, chin)


## Its data with the effects a still picture keeps: not the circling fox fire (on a transparent picture it is only
## a blurred blob beside the head).
static func _portrait_data(data: CastCharacterData) -> CastCharacterData:
	if not data.effects.has("foxfire"):
		return data
	var copy := data.duplicate() as CastCharacterData
	var kept := PackedStringArray()
	for effect: String in data.effects:
		if effect != "foxfire":
			kept.append(effect)
	copy.effects = kept
	return copy


## Cuts a square round the head: everything opaque above `chin_y` (the head bone's start, in pixels), a margin round
## it, a little of the shoulders below; transparent where the square leaves the picture. SIZE px.
static func crop_head(shot: Image, chin_y: float) -> Image:
	var bottom: int = clampi(roundi(chin_y), 1, shot.get_height())
	var top: int = -1
	var left: int = shot.get_width()
	var right: int = -1
	for y: int in bottom:
		for x: int in shot.get_width():
			if shot.get_pixel(x, y).a > 0.2:
				if top < 0:
					top = y
				left = mini(left, x)
				right = maxi(right, x)
	if top < 0:
		return null
	var head: float = float(bottom - top)
	var base: float = maxf(head * 1.4, float(right - left) * 1.18)
	# (the owner's screenshot: Shun's small bald head filled his picture beside Kenta's: a small head is never zoomed
	# in past MIN_SIDE, the room it gains split above and below, so faces read one size)
	var side: int = roundi(maxf(base, MIN_SIDE))
	var centre: float = (left + right) / 2.0
	var corner := Vector2i(roundi(centre - side / 2.0), roundi(top - side * 0.09 - (side - base) * 0.35))
	var square := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	square.fill(Color(0, 0, 0, 0))
	var from := Rect2i(corner, Vector2i(side, side)).intersection(Rect2i(Vector2i.ZERO, shot.get_size()))
	square.blit_rect(shot, from, from.position - corner)
	square.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	return square
