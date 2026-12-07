class_name CharacterViewer
extends Node3D
## A small stage for working on one character with the owner (Milestone 1
## look-dev): the character on a pedestal in the day's light, a camera that
## orbits it. Open character_viewer.tscn and press F6.
##
## Keys: Q/E turn around, mouse wheel zoom, W/S camera up/down, Tab next
## character, 1-8 expressions, Space idle/walk, [ ] the hour, P play the day.
## Actions: Z sit, X sit on the ground, C eat, V drink, B clap, N pray, M say hi,
## comma dance, period cheer, slash laugh, K cry, 0 stop. H / Shift+H: next / previous hairstyle. O / Shift+O: outfit.
## Capture: tools/capture_character.sh [name] renders front, three-quarter, side,
## back and a face close-up for each character (or those whose file has [name]).

const CHARACTERS: Array[String] = [
	"res://assets/models/char_body_base.glb",
	"res://assets/models/char_tripo_boy.glb",
	"res://assets/models/char_customer_female.glb",
	"res://assets/models/char_customer_male.glb",
	"res://assets/models/spirit_kitsune.glb",
	"res://assets/models/spirit_kitsune_fox_placeholder.glb",
]
const SKY_SHADER: Shader = preload("res://src/world/lighting/painted_sky.gdshader")
const GROUND_SHADER: Shader = preload("res://src/world/toon/ground.gdshader")
const MODEL_SCALE: float = 0.5
const ACTION_KEYS: Dictionary[int, StringName] = {
	KEY_Z: &"sit", KEY_X: &"sit_ground", KEY_C: &"eat", KEY_V: &"drink", KEY_B: &"clap", KEY_N: &"pray",
	KEY_M: &"wave", KEY_COMMA: &"dance", KEY_PERIOD: &"cheer", KEY_SLASH: &"laugh", KEY_K: &"cry",
}
## [name, camera yaw (degrees, 0 = in front), pitch (degrees down), distance, look-at height]
const VIEWS: Array[Array] = [
	["front", 0.0, 12.0, 3.2, 0.62],
	["three_quarter", 35.0, 16.0, 3.2, 0.62],
	["side", 90.0, 10.0, 3.2, 0.62],
	["back", 180.0, 14.0, 3.2, 0.62],
	["face", 15.0, 6.0, 1.35, 0.86],
]

var character: MarketCharacter
var index: int = 0
var lighting: DayLighting
var camera: Camera3D
var hour: float = 10.0
var playing: bool = false
var cam_yaw: float = 25.0
var cam_pitch: float = 14.0
var cam_distance: float = 3.2
var cam_height: float = 0.62
var _walking: bool = false
var _label: Label
var _stool: MeshInstance3D
var _hair_index: int = 0
var _outfit_index: int = 0


func _ready() -> void:
	_build_stage()
	_show(0)
	var folder: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			folder = arg.trim_prefix("--capture=")
	if not folder.is_empty():
		if "--walk" in OS.get_cmdline_user_args():
			_capture_walk.call_deferred(folder)
		elif "--actions" in OS.get_cmdline_user_args():
			_capture_actions.call_deferred(folder)
		elif "--clothes" in OS.get_cmdline_user_args():
			_capture_clothes.call_deferred(folder)
		elif "--hair" in OS.get_cmdline_user_args():
			_capture_hair.call_deferred(folder)
		else:
			_capture.call_deferred(folder)


func _process(delta: float) -> void:
	if _stool != null and character != null:
		_stool.visible = character.action == &"sit"
	if playing:
		hour = fposmod(hour + delta * 0.5, 24.0)
	lighting.fixed_hour = hour
	lighting.camera_yaw = deg_to_rad(cam_yaw) + MarketCamera.DEFAULT_YAW
	_place_camera()
	if _label != null:
		_label.text = "%s %s %s · %02d:%02d · H hair · O outfit · Tab next · 1-8 faces · Space walk · Z sit X ground C eat V drink B clap N pray M hi , dance . cheer / laugh K cry 0 stop · Q/E turn · wheel · [ ] hour" % [
			CHARACTERS[index].get_file().get_basename(), character.hair if character != null else "", character.outfit if character != null else "", int(hour), int(fmod(hour, 1.0) * 60.0)]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_distance = maxf(0.8, cam_distance * 0.9)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_distance = minf(8.0, cam_distance * 1.1)
	if not (event is InputEventKey and event.pressed):
		return
	var key := (event as InputEventKey).physical_keycode
	match key:
		KEY_Q: cam_yaw -= 15.0
		KEY_E: cam_yaw += 15.0
		KEY_W: cam_pitch = clampf(cam_pitch + 5.0, -10.0, 60.0)
		KEY_S: cam_pitch = clampf(cam_pitch - 5.0, -10.0, 60.0)
		KEY_TAB: _show((index + 1) % CHARACTERS.size())
		KEY_SPACE:
			_walking = not _walking
			character.walk_in_place = _walking
		KEY_BRACKETLEFT: hour = fposmod(hour - 0.5, 24.0)
		KEY_BRACKETRIGHT: hour = fposmod(hour + 0.5, 24.0)
		KEY_P: playing = not playing
		KEY_0: character.stop_action()
		KEY_O:
			var looks: PackedStringArray = character.outfits()
			if not looks.is_empty():
				_outfit_index = posmod(_outfit_index + (-1 if (event as InputEventKey).shift_pressed else 1), looks.size() + 1)
				character.outfit = "" if _outfit_index == looks.size() else looks[_outfit_index]
		KEY_H:
			var styles: PackedStringArray = character.hairstyles()
			if not styles.is_empty():
				_hair_index = posmod(_hair_index + (-1 if (event as InputEventKey).shift_pressed else 1), styles.size() + 1)
				character.hair = "" if _hair_index == styles.size() else styles[_hair_index]
		_:
			if ACTION_KEYS.has(key):
				character.play_action(ACTION_KEYS[key])
			elif key >= KEY_1 and key <= KEY_8:
				character.set_expression(key - KEY_1 as MarketCharacter.FaceExpression)


func _show(which: int) -> void:
	index = which
	if character != null:
		character.queue_free()
	character = MarketCharacter.new()
	character.model_scene = load(CHARACTERS[index]) as PackedScene
	character.model_scale = MODEL_SCALE if not CHARACTERS[index].contains("fox") else 1.0
	add_child(character)
	var styles: PackedStringArray = character.hairstyles()
	if not styles.is_empty():
		character.hair = styles[_hair_index % styles.size()]
	_walking = false


func _place_camera() -> void:
	var yaw: float = deg_to_rad(cam_yaw)
	var pitch: float = deg_to_rad(cam_pitch)
	var target := Vector3(0, cam_height, 0)
	camera.position = target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * cam_distance
	camera.look_at(target, Vector3.UP)


func _build_stage() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ShaderMaterial.new()
	sky.shader = SKY_SHADER
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ssao_enabled = true
	env.ssao_radius = 0.4
	env.adjustment_enabled = true
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	add_child(sun)
	lighting = DayLighting.new()
	lighting.sun = sun
	lighting.environment = world
	add_child(lighting)
	var ground := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.6
	disc.bottom_radius = 1.7
	disc.height = 0.06
	ground.mesh = disc
	var mat := ShaderMaterial.new()
	mat.shader = GROUND_SHADER
	mat.set_shader_parameter(&"plaza", Vector4(0, 0, 1.5, 1.5))
	ground.material_override = mat
	ground.position.y = -0.03
	add_child(ground)
	_stool = MeshInstance3D.new()  # a little stool for sitting (Hibi Town's seat: knees at 6.5 px)
	var seat := CylinderMesh.new()
	seat.top_radius = 0.16
	seat.bottom_radius = 0.18
	seat.height = 6.3 * 2.3 / 36.6 * MODEL_SCALE
	_stool.mesh = seat
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.78, 0.58, 0.38)
	_stool.material_override = wood
	_stool.position = Vector3(0, seat.height / 2.0, 0.07)
	_stool.visible = false
	add_child(_stool)
	camera = Camera3D.new()
	camera.fov = 30.0
	camera.current = true
	add_child(camera)
	UiStyle.install_theme()
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = UiStyle.label("", 11, UiStyle.WORLD_TEXT)
	_label.position = Vector2(12, 10)
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	layer.add_child(_label)


## Renders every view of every character (front, three-quarter, side, back, face), by day and at golden hour.
func _capture(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_label.visible = false
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	for which: int in CHARACTERS.size():
		if not only.is_empty() and not CHARACTERS[which].contains(only):
			continue
		_show(which)
		for at_hour: float in [10.0, 17.0]:
			hour = at_hour
			for view: Array in VIEWS:
				cam_yaw = view[1]
				cam_pitch = view[2]
				cam_distance = view[3]
				cam_height = view[4] if not CHARACTERS[which].contains("fox") else 0.35
				for i: int in 10:
					await get_tree().process_frame
				RenderingServer.force_draw(true, 0.0)
				await RenderingServer.frame_post_draw
				var image: Image = get_viewport().get_texture().get_image()
				var name: String = "%s_%s_%02d.png" % [CHARACTERS[which].get_file().get_basename(), view[0], int(at_hour)]
				image.save_png(folder.path_join(name))
				print("captured ", name)
	get_tree().quit()


## Renders the walk: 8 moments of the step cycle (one every 1/16 s) from the side, three-quarter and front.
func _capture_walk(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_label.visible = false
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	for which: int in CHARACTERS.size():
		if not only.is_empty() and not CHARACTERS[which].contains(only):
			continue
		_show(which)
		hour = 10.0
		await get_tree().process_frame
		character.walk_in_place = true
		await get_tree().create_timer(1.0).timeout
		for view: Array in [VIEWS[2], VIEWS[1], VIEWS[0]]:
			cam_yaw = view[1]
			cam_pitch = view[2]
			cam_distance = view[3]
			cam_height = view[4]
			for k: int in 8:
				await get_tree().create_timer(1.0 / 16.0).timeout
				RenderingServer.force_draw(true, 0.0)
				await RenderingServer.frame_post_draw
				var image: Image = get_viewport().get_texture().get_image()
				image.save_png(folder.path_join("%s_walk_%s_%d.png" % [CHARACTERS[which].get_file().get_basename(), view[0], k]))
	get_tree().quit()


## Renders every action: 4 moments of each (0.18 s apart), from the three-quarter view.
func _capture_actions(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_label.visible = false
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	for which: int in CHARACTERS.size():
		if not only.is_empty() and not CHARACTERS[which].contains(only):
			continue
		_show(which)
		hour = 10.0
		var view: Array = VIEWS[1]
		cam_yaw = view[1]
		cam_pitch = view[2]
		cam_distance = view[3]
		cam_height = view[4]
		for arg: String in OS.get_cmdline_user_args():  # --outfit=kimono: the actions in that outfit
			if arg.begins_with("--outfit="):
				character.outfit = arg.trim_prefix("--outfit=")
				character.hair = OUTFIT_HAIR.get(character.outfit, "bob")
		await get_tree().process_frame
		for name: StringName in ACTION_KEYS.values():
			character.play_action(name)
			await get_tree().create_timer(0.5).timeout
			for k: int in 4:
				await get_tree().create_timer(0.18).timeout
				RenderingServer.force_draw(true, 0.0)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(folder.path_join("%s_action_%s_%d.png" % [CHARACTERS[which].get_file().get_basename(), name, k]))
			character.stop_action()
	get_tree().quit()


## Renders every hairstyle: front, three-quarter and back.
func _capture_hair(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_label.visible = false
	_show(0)
	hour = 10.0
	await get_tree().process_frame
	var only_style: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--style="):
			only_style = arg.trim_prefix("--style=")
	for style: String in character.hairstyles():
		if not only_style.is_empty() and style != only_style:
			continue
		character.hair = style
		for view: Array in [VIEWS[0], VIEWS[1], VIEWS[3]]:
			cam_yaw = view[1]
			cam_pitch = view[2]
			cam_distance = 2.2
			cam_height = 0.78
			for i: int in 6:
				await get_tree().process_frame
			RenderingServer.force_draw(true, 0.0)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(folder.path_join("hair_%s_%s.png" % [style, view[0]]))
	get_tree().quit()


## Renders every outfit with a hairstyle that suits it: front, three-quarter, side and back.
const OUTFIT_HAIR: Dictionary = {"kimono": "bun", "hakama": "short", "happi": "spiky"}


func _capture_clothes(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_label.visible = false
	_show(0)
	hour = 10.0
	await get_tree().process_frame
	for look: String in character.outfits():
		character.outfit = look
		character.hair = OUTFIT_HAIR.get(look, "bob")
		for view: Array in [VIEWS[0], VIEWS[1], VIEWS[2], VIEWS[3]]:
			cam_yaw = view[1]
			cam_pitch = view[2]
			var close: bool = "--close" in OS.get_cmdline_user_args()
			cam_distance = 2.0 if close else 3.4
			cam_height = 0.55 if close else 0.62
			for i: int in 6:
				await get_tree().process_frame
			RenderingServer.force_draw(true, 0.0)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(folder.path_join("outfit_%s_%s.png" % [look, view[0]]))
	get_tree().quit()
