class_name CastViewer
extends Node3D
## The cast viewer (a dev tool the owner asked for, 7 Dec): pick any character of the fixed cast (data/characters,
## CastCharacterData), turn around it, zoom from full body to a close-up of its face, and play its animations,
## expressions and the light of morning, golden hour and night. The character is made exactly as in the cast test
## (MarketCharacter with the world's toon materials, its painted face, its SpiritEffects). Not gameplay.
## Open src/features/lookdev/cast_viewer.tscn in the editor and press F6 (Run Current Scene).
##
## Camera: left- or right-drag turns around the character, wheel / pinch / + - zooms, middle-drag or W A S D pans
## (W S up and down, A D sideways), Q E turn, Home resets; the Front / Side / Back / Face / Reset buttons.
## Animations: one button per animation in the model's AnimationPlayer (walk plays in place); Pause, Step (one frame
## while paused), Loop (off: plays once and goes back to idle), speed 0.25x-2x.

const CHARACTERS: String = "res://data/characters"
const SKY_SHADER: Shader = preload("res://src/world/lighting/painted_sky.gdshader")
const GROUND_SHADER: Shader = preload("res://src/world/toon/ground.gdshader")
## The groups by an id's first letter: [letter, list heading, filter chip].
const GROUPS: Array[Array] = [
	["c", "Day customers", "Day"], ["s", "Sellers", "Sellers"], ["f", "Farm workers", "Farm"],
	["x", "Special", "Special"], ["y", "Spirits", "Spirits"], ["h", "Helpers", "Helpers"], ["a", "Animals", "Animals"],
	["e", "Market events", "Events"],  # (D1110: the thieves, guards and giants, docs/events.md)
]
## The shared animations first, in this order; the rest (group ones: serve, call_out, work, ...) alphabetical.
const ANIMATION_ORDER: Array[StringName] = [&"idle", &"walk", &"look", &"buy", &"wave", &"sit", &"special"]
## Morning, golden hour, night (as the cast test).
const LIGHTS: Array[Array] = [["Morning", 8.5], ["Golden", 17.0], ["Night", 21.5]]
const FOV: float = 30.0
const PITCH_LIMITS: Vector2 = Vector2(-10.0, 70.0)
## Zoom: 0 = the whole body, 1 = a close-up of the face (a little past both allowed).
const ZOOM_LIMITS: Vector2 = Vector2(-0.4, 1.2)
const DRAG_DEGREES_PER_PIXEL: float = 0.35
const CAST_TEST_SCENE: String = "res://src/features/lookdev/cast_test.tscn"
const KEY_PAN_M_S: float = 0.6
const KEY_TURN_DEG_S: float = 90.0
const KEY_ZOOM_S: float = 0.9
const SMOOTHING: float = 14.0
const STEP_SECONDS: float = 1.0 / 30.0
## Camera presets: [yaw degrees (0 = in front), pitch degrees, zoom].
const VIEW_RESET: Vector3 = Vector3(25.0, 12.0, 0.0)
const VIEW_FRONT: Vector3 = Vector3(0.0, 6.0, 0.0)
const VIEW_FACE: Vector3 = Vector3(0.0, 4.0, 1.0)

## The groups to load (CastTest.load_cast: id first letters or ids; "" everyone). Tests load a few.
@export var groups: String = ""

## The left panel's heading (the Character Studio has its own).
var heading_text: String = "Cast viewer"
## Every character's data, in id order.
var cast: Array[CastCharacterData] = []
var selected: CastCharacterData
var character: MarketCharacter
var lighting: DayLighting
var camera: Camera3D
## The animations the shown model offers (animation_names) and the one playing.
var animations: PackedStringArray = PackedStringArray()
var animation: StringName = &"idle"
var paused: bool = false
var looping: bool = true
var speed: float = 1.0
var hour: float = 8.5
var query: String = ""
## The group letter the list is narrowed to ("" all).
var group: String = ""

# the camera: wanted values and the smoothed ones shown
var yaw: float = VIEW_RESET.x
var pitch: float = VIEW_RESET.y
var zoom: float = VIEW_RESET.z
var pan: Vector2 = Vector2.ZERO
var _yaw: float = VIEW_RESET.x
var _pitch: float = VIEW_RESET.y
var _zoom: float = VIEW_RESET.z
var _pan: Vector2 = Vector2.ZERO
var _dragging: int = 0  # (the mouse button held, 0 none)
var _head_y: float = -1.0
var _frames_shown: int = 0
var _played_seconds: float = 0.0
var _step_once: bool = false

var _stool: MeshInstance3D
var _ui: Control
var _left: PanelContainer
var _right: PanelContainer
var _search: LineEdit
var _tree: Tree
var _count: Label
var _name: Label
var _info: Label
var _clock: Label
var _speed_label: Label
var _animation_box: HFlowContainer
var _chips: Dictionary[String, Button] = {}
var _animation_buttons: Dictionary[StringName, Button] = {}
var _expression_buttons: Array[Button] = []
var _light_buttons: Array[Button] = []
var _pause_button: Button
var _loop_button: Button


func _ready() -> void:
	_build_stage()
	_build_ui()
	cast = in_group_order(CastTest.load_cast(groups))
	_rebuild_list()
	set_hour(hour)
	if not cast.is_empty():
		show_character(cast[0])
	var folder: String = _argument("--viewer-capture=")
	if not folder.is_empty():
		_capture.call_deferred(folder)


## A user argument's value (--name=value), "" without it.
static func _argument(prefix: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return ""


## Checks the layout from a synced copy (never the main folder while the editor is open):
##   godot --path <copy> res://src/features/lookdev/cast_viewer.tscn -- --viewer-capture=<folder>
##     [--viewer-id=y01_kitsune_lady] [--viewer-hour=21.5] [--viewer-view=face] [--viewer-play=walk]
## saves <folder>/cast_viewer_<id>_<view>.png and quits.
func _capture(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var id: String = _argument("--viewer-id=")
	for data: CastCharacterData in cast:
		if String(data.id) == id:
			show_character(data)
	if not _argument("--viewer-hour=").is_empty():
		set_hour(_argument("--viewer-hour=").to_float())
	var view: String = _argument("--viewer-view=")
	set_view(VIEW_FACE if view == "face" else VIEW_FRONT if view == "front" else VIEW_RESET)
	if not _argument("--viewer-play=").is_empty():
		play_animation(StringName(_argument("--viewer-play=")))
	for i: int in 60:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path: String = folder.path_join("cast_viewer_%s_%s.png" % [String(selected.id), view if not view.is_empty() else "reset"])
	get_viewport().get_texture().get_image().save_png(path)
	print("captured ", path)
	get_tree().quit()


# ---------------------------------------------------------------- the list (non-visual parts are static, tested)

## Whether a character matches the search words (all of them, in its name, id, role or class; any case) and the
## group letters ("" any group).
static func matches(data: CastCharacterData, words: String, group_letters: String = "") -> bool:
	var id := String(data.id)
	if not group_letters.is_empty() and not group_letters.contains(id.left(1)):
		return false
	var haystack: String = " ".join([data.display_name, id, data.role, String(data.proportion_class)]).to_lower()
	for word: String in words.to_lower().split(" ", false):
		if not haystack.contains(word):
			return false
	return true


## The characters that match (see matches), in their order.
static func filter_cast(all: Array[CastCharacterData], words: String, group_letters: String = "") -> Array[CastCharacterData]:
	var out: Array[CastCharacterData] = []
	for data: CastCharacterData in all:
		if matches(data, words, group_letters):
			out.append(data)
	return out


## The animations a model offers, from its AnimationPlayer's list: ANIMATION_ORDER first, then the others
## alphabetically; never RESET or hidden ("_") ones.
static func animation_names(list: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for wanted: StringName in ANIMATION_ORDER:
		if list.has(String(wanted)):
			out.append(String(wanted))
	var rest: Array[String] = []
	for name: String in list:
		if name != "RESET" and not name.is_empty() and not name.begins_with("_") and not out.has(name):
			rest.append(name)
	rest.sort()
	out.append_array(PackedStringArray(rest))
	return out


## The characters in the list's order: by group (GROUPS; unknown letters last), then by id.
static func in_group_order(all: Array[CastCharacterData]) -> Array[CastCharacterData]:
	var out: Array[CastCharacterData] = all.duplicate()
	out.sort_custom(func(a: CastCharacterData, b: CastCharacterData) -> bool:
		var rank_a: int = _group_rank(String(a.id).left(1))
		var rank_b: int = _group_rank(String(b.id).left(1))
		return rank_a < rank_b if rank_a != rank_b else String(a.id) < String(b.id))
	return out


static func _group_rank(letter: String) -> int:
	for i: int in GROUPS.size():
		if GROUPS[i][0] == letter:
			return i
	return GROUPS.size()


## The heading of a group letter ("Other" for an unknown one).
static func group_name(letter: String) -> String:
	for entry: Array in GROUPS:
		if entry[0] == letter:
			return entry[1]
	return "Other"


## How many triangles the meshes under `root` have.
static func triangle_count(root: Node) -> int:
	var total: int = 0
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		if mesh == null:
			continue
		for surface: int in mesh.get_surface_count():
			var array_mesh := mesh as ArrayMesh
			if array_mesh != null:
				var indices: int = array_mesh.surface_get_array_index_len(surface)
				total += (indices if indices > 0 else array_mesh.surface_get_array_len(surface)) / 3
			else:
				var arrays: Array = mesh.surface_get_arrays(surface)
				var index_data: Variant = arrays[Mesh.ARRAY_INDEX]
				var vertex_data: Variant = arrays[Mesh.ARRAY_VERTEX]
				total += ((index_data as PackedInt32Array).size() if index_data != null
					else (vertex_data as PackedVector3Array).size()) / 3
	return total


# ---------------------------------------------------------------- showing a character

## Shows this character on the stage (idle, neutral, the camera kept where it is).
func show_character(data: CastCharacterData) -> void:
	if data == null:
		return
	selected = data
	if character != null:
		remove_child(character)
		character.queue_free()
	character = MarketCharacter.new()
	character.name = String(data.id)
	character.model_scene = data.model
	character.lighting = lighting
	character.walk_speed = data.walk_speed_m_s
	if not data.special_face.is_empty():
		character.special_face = MarketCharacter.FaceExpression.get(String(data.special_face),
			MarketCharacter.FaceExpression.HAPPY)
	character.shadow_size = 0.42 * data.height_m
	add_child(character)
	var effects: SpiritEffects = SpiritEffects.from_data(data)
	if effects != null:
		character.add_child(effects)
	if character.animation_tree != null:  # (driven by _process: pause, step and speed)
		character.animation_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animations = animation_names(character.player.get_animation_list()) if character.player != null else PackedStringArray()
	_head_y = -1.0
	_frames_shown = 0
	var seat: float = maxf(data.seat_height_m, 0.02)
	(_stool.mesh as BoxMesh).size = Vector3(0.36, seat, 0.3)
	_stool.position = Vector3(0, seat / 2.0, -0.12)
	_build_animation_buttons()
	play_animation(&"idle")
	_set_expression_lit(MarketCharacter.FaceExpression.NEUTRAL)
	_name.text = tr(data.display_name)
	var details: PackedStringArray = [String(data.id), data.role]
	var body: PackedStringArray = [String(data.proportion_class).replace("_", " "), "%.2f m" % data.height_m,
		"%s tris" % _thousands(triangle_count(character.model))]
	_info.text = "%s\n%s%s" % ["  ·  ".join(details), "  ·  ".join(body),
		("\nSpirit: " + ", ".join(data.effects)) if not data.effects.is_empty() else ""]
	_select_in_list(data)


## Plays one of the model's animations (idle and walk without an action; walk in place).
func play_animation(name: StringName) -> void:
	if character == null:
		return
	var again: bool = name == animation and character.state == name
	animation = name
	_played_seconds = 0.0
	character.walk_in_place = name == &"walk"
	if name == &"idle" or name == &"walk":
		character.stop_action()
	else:
		character.play_action(name)
	_stool.visible = name == &"sit"
	_set_expression_lit(character.expression)  # (an action shows its own face)
	if again and character.animation_tree != null:  # the same button again: from the start
		(character.animation_tree.get(&"parameters/playback") as AnimationNodeStateMachinePlayback).start(name)
	for key: StringName in _animation_buttons:
		_light_up(_animation_buttons[key], key == name)


func set_paused(value: bool) -> void:
	paused = value
	_pause_button.text = "Play" if paused else "Pause"
	_light_up(_pause_button, paused)


func set_speed(value: float) -> void:
	speed = value
	_speed_label.text = "%.2fx" % value


func set_hour(value: float) -> void:
	hour = value
	lighting.fixed_hour = value
	lighting.apply_now()
	for i: int in _light_buttons.size():
		_light_up(_light_buttons[i], is_equal_approx(float(LIGHTS[i][1]), value))


func set_expression(value: MarketCharacter.FaceExpression) -> void:
	if character != null:
		character.set_expression(value)
	_set_expression_lit(value)


## Turns the camera to a preset (VIEW_*), the pan back to the middle.
func set_view(view: Vector3) -> void:
	yaw = view.x
	pitch = view.y
	zoom = view.z
	pan = Vector2.ZERO


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	_frames_shown += 1
	_keys(delta)
	var blend: float = 1.0 - exp(-SMOOTHING * delta)
	_yaw = lerpf(_yaw, yaw, blend)
	_pitch = lerpf(_pitch, pitch, blend)
	_zoom = lerpf(_zoom, zoom, blend)
	_pan = _pan.lerp(pan, blend)
	if character != null:
		_drive_animation(delta)
		if _head_y < 0.0 and _frames_shown >= 3:  # (once its first pose is on)
			var head: Vector3 = character.head_position()
			var height: float = selected.height_m
			_head_y = height * 0.8 if head == Vector3.INF else head.y - character.global_position.y + height * 0.08
	_place_camera()
	lighting.camera_yaw = deg_to_rad(_yaw) + MarketCamera.DEFAULT_YAW


func _drive_animation(delta: float) -> void:
	var tree: AnimationTree = character.animation_tree
	if tree == null:
		return
	var step: float = 0.0 if paused else delta * speed
	if _step_once:
		step = STEP_SECONDS
		_step_once = false
	tree.advance(step)
	var playback := tree.get(&"parameters/playback") as AnimationNodeStateMachinePlayback
	var length: float = playback.get_current_length()
	if playback.get_current_node() == animation:
		_played_seconds += step
		if not looping and animation != &"idle" and length > 0.0 and _played_seconds >= length - 0.02:
			play_animation(&"idle")  # (played once)
	_clock.text = "%s  %.2f / %.2f s" % [playback.get_current_node(), playback.get_current_play_position(), length]


## Where the camera looks and from where: zoom moves it from the whole body to the face (closer and up).
func _place_camera() -> void:
	var height: float = selected.height_m if selected != null else 1.35
	var lift: float = character.float_height if character != null else 0.0
	var half_view: float = tan(deg_to_rad(FOV / 2.0))
	var far: float = (height * 0.62 + lift * 0.5 + 0.15) / half_view
	var near: float = maxf(height * 0.34, 0.1) / half_view  # (a chibi head is big: the face with the hair round it)
	var distance: float = far * pow(near / far, _zoom)
	var head: float = _head_y if _head_y > 0.0 else height * 0.8
	var target_y: float = lerpf(height * 0.5 + lift, head, clampf(_zoom, 0.0, 1.0)) + _pan.y
	var turn: float = deg_to_rad(_yaw)
	var tilt: float = deg_to_rad(_pitch)
	var right := Vector3(cos(turn), 0, -sin(turn))
	var target := Vector3(0, target_y, 0) + right * _pan.x
	camera.position = target + Vector3(sin(turn) * cos(tilt), sin(tilt), cos(turn) * cos(tilt)) * distance
	camera.look_at(target, Vector3.UP)
	# the character in the middle of the space between the panels, not of the window
	var size: Vector2 = get_viewport().get_visible_rect().size
	if _left != null and size.x > 0.0:
		var middle: float = (_left.get_global_rect().end.x + _right.get_global_rect().position.x) / 2.0 / size.x
		var width: float = 2.0 * distance * half_view * size.x / maxf(size.y, 1.0)
		camera.h_offset = (0.5 - middle) * width


func _keys(delta: float) -> void:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var up: float = float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	var side: float = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var height: float = selected.height_m if selected != null else 1.35
	pan += Vector2(side, up) * KEY_PAN_M_S * delta * clampf(height / 1.35, 0.4, 1.2) * lerpf(1.0, 0.35, clampf(zoom, 0.0, 1.0))
	pan = pan.clamp(Vector2(-1.0, -height * 0.7), Vector2(1.0, height * 0.7))
	yaw += (float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))) * KEY_TURN_DEG_S * delta
	var closer: bool = Input.is_physical_key_pressed(KEY_EQUAL) or Input.is_physical_key_pressed(KEY_KP_ADD)
	var further: bool = Input.is_physical_key_pressed(KEY_MINUS) or Input.is_physical_key_pressed(KEY_KP_SUBTRACT)
	_zoom_by((float(closer) - float(further)) * KEY_ZOOM_S * delta)


func _zoom_by(amount: float) -> void:
	zoom = clampf(zoom + amount, ZOOM_LIMITS.x, ZOOM_LIMITS.y)


## Mouse over the stage (not over a panel): drags start here, the wheel and gestures zoom.
func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed:
		match button.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
				_dragging = button.button_index
				get_viewport().gui_release_focus()
			MOUSE_BUTTON_WHEEL_UP:
				_zoom_by(0.08 * maxf(button.factor, 1.0))
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom_by(-0.08 * maxf(button.factor, 1.0))
	elif event is InputEventMagnifyGesture:
		_zoom_by(((event as InputEventMagnifyGesture).factor - 1.0) * 1.5)
	elif event is InputEventPanGesture:  # (two fingers on a trackpad: up and down zoom, sideways turns)
		var gesture := event as InputEventPanGesture
		_zoom_by(-gesture.delta.y * 0.04)
		yaw -= gesture.delta.x * 2.0
	elif event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).physical_keycode == KEY_HOME:
			set_view(VIEW_RESET)
		elif (event as InputEventKey).physical_keycode == KEY_ESCAPE:
			back_to_cast_test()


## Back to the cast test (Esc, the Back button), the scene that opens this viewer with V.
func back_to_cast_test() -> void:
	get_tree().change_scene_to_file(CAST_TEST_SCENE)


## Drags carry on over the panels (the motion is read here, before the panels take it).
func _input(event: InputEvent) -> void:
	if _dragging == 0:
		return
	var button := event as InputEventMouseButton
	if button != null and not button.pressed and button.button_index == _dragging:
		_dragging = 0
		return
	var motion := event as InputEventMouseMotion
	if motion == null:
		return
	if _dragging == MOUSE_BUTTON_MIDDLE:
		var height: float = selected.height_m if selected != null else 1.35
		var per_pixel: float = height * 0.0035 * lerpf(1.0, 0.3, clampf(zoom, 0.0, 1.0))
		pan += Vector2(-motion.relative.x, motion.relative.y) * per_pixel
		pan = pan.clamp(Vector2(-1.0, -height * 0.7), Vector2(1.0, height * 0.7))
	else:
		yaw -= motion.relative.x * DRAG_DEGREES_PER_PIXEL
		pitch = clampf(pitch + motion.relative.y * DRAG_DEGREES_PER_PIXEL, PITCH_LIMITS.x, PITCH_LIMITS.y)
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- the stage

func _build_stage() -> void:
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ShaderMaterial.new()
	sky.shader = SKY_SHADER
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.95
	env.ssao_enabled = true
	env.ssao_radius = 0.4
	env.ssao_intensity = 1.0
	env.ssao_light_affect = 0.0
	env.adjustment_enabled = true
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()  # (the look-dev world's shadow settings: no specks on the faces)
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	sun.shadow_normal_bias = 2.5
	sun.shadow_bias = 0.04
	sun.directional_shadow_max_distance = 20.0
	sun.light_angular_distance = 1.0
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	add_child(sun)
	lighting = DayLighting.new()
	lighting.name = "DayLighting"
	lighting.sun = sun
	lighting.environment = world
	add_child(lighting)
	lighting.add_lantern(Vector3(1.4, 1.3, 1.5), Color(1.0, 0.64, 0.36), 0.6, 3.6)  # (a warm lantern nearby at night)
	var ground := MeshInstance3D.new()  # grass all round, a round of bare earth to stand on
	ground.name = "Ground"
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var earth := ShaderMaterial.new()
	earth.shader = GROUND_SHADER
	earth.set_shader_parameter(&"plaza", Vector4(0, 0, 1.3, 1.3))
	ground.material_override = earth
	add_child(ground)
	_stool = MeshInstance3D.new()  # a low seat for "sit" (at the character's seat height, as the cast test's bench)
	_stool.name = "Stool"
	_stool.mesh = BoxMesh.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.62, 0.44, 0.28)
	wood.resource_name = "Wood"
	_stool.material_override = ToonMaterials.material_for(ToonMaterials.parse("Wood__grain"), wood)
	_stool.visible = false
	add_child(_stool)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = FOV
	camera.near = 0.03
	camera.current = true
	add_child(camera)


# ---------------------------------------------------------------- the panels (a view only)

func _build_ui() -> void:
	UiStyle.install_theme()
	var layer := CanvasLayer.new()
	layer.name = "UI"
	add_child(layer)
	_ui = Control.new()
	_ui.name = "Panels"
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # (a dev tool: English; the names go through tr())
	layer.add_child(_ui)
	_left = _panel(true)
	_right = _panel(false)
	_build_list_panel()
	_build_controls_panel()
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override(&"panel", UiStyle.world_pill())
	pill.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pill.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pill.offset_top = -10.0
	pill.offset_bottom = -10.0
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(pill)
	var help: Label = UiStyle.label("", 9, UiStyle.WORLD_TEXT)
	help.text = "Drag: turn   Wheel / pinch / + -: zoom   Middle-drag / W A S D: pan   Q E: turn   Home: reset"
	pill.add_child(help)


func _panel(left: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", UiStyle.window_frame(6.0))
	var width: float = 232.0
	panel.anchor_left = 0.0 if left else 1.0
	panel.anchor_right = panel.anchor_left
	panel.anchor_bottom = 1.0
	panel.offset_left = 8.0 if left else -8.0 - width
	panel.offset_right = panel.offset_left + width
	panel.offset_top = 8.0
	panel.offset_bottom = -8.0
	_ui.add_child(panel)
	return panel


func _build_list_panel() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 5)
	_left.add_child(box)
	var heading: Label = UiStyle.title("", 14)
	heading.text = heading_text
	box.add_child(heading)
	if get_tree().has_meta(&"dev_return"):  # (opened from the game's Settings: a way back to it)
		var back_word: String = "◀ Back to the game"  # (a dev tool: not a game text)
		var back: Button = UiStyle.button(back_word, 9)
		back.focus_mode = Control.FOCUS_NONE
		back.pressed.connect(func() -> void: get_tree().change_scene_to_file(String(get_tree().get_meta(&"dev_return"))))
		box.add_child(back)
	_search = LineEdit.new()
	_search.placeholder_text = "Search name, id or role"
	_search.clear_button_enabled = true
	_search.add_theme_font_size_override(&"font_size", UiStyle.text_size(10))
	_search.text_changed.connect(func(text: String) -> void:
		query = text
		_rebuild_list())
	box.add_child(_search)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override(&"h_separation", 3)
	chips.add_theme_constant_override(&"v_separation", 3)
	box.add_child(chips)
	for entry: Array in [["", "", "All"]] + GROUPS:
		var letter: String = entry[0]
		var chip: Button = _small_button(entry[2], func() -> void: _set_group(letter))
		chip.tooltip_text = entry[1] if not letter.is_empty() else "Everyone"
		_chips[letter] = chip
		chips.add_child(chip)
	_light_up(_chips[""], true)
	_tree = Tree.new()
	_tree.hide_root = true
	_tree.columns = 2
	_tree.allow_search = false  # (W A S D pan the camera, they don't jump in the list)
	_tree.select_mode = Tree.SELECT_ROW
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.set_column_expand(1, false)
	_tree.set_column_custom_minimum_width(1, 92)
	_tree.set_column_clip_content(0, true)
	_style_tree(_tree)
	_tree.item_selected.connect(func() -> void:
		var item: TreeItem = _tree.get_selected()
		var data: CastCharacterData = item.get_metadata(0) as CastCharacterData if item != null else null
		if data != null and data != selected:
			show_character(data))
	box.add_child(_tree)
	_count = UiStyle.label("", 9, UiStyle.MUTED)
	box.add_child(_count)


func _build_controls_panel() -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_right.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", 4)
	scroll.add_child(box)
	box.add_child(_small_button("< Back to the cast test (Esc)", back_to_cast_test))
	_name = UiStyle.title("", 15)
	box.add_child(_name)
	_info = UiStyle.label("", 9, UiStyle.MUTED)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_info)

	box.add_child(_heading("Animations"))
	_animation_box = _flow()
	box.add_child(_animation_box)
	var row := _flow()
	_pause_button = _small_button("Pause", func() -> void: set_paused(not paused))
	row.add_child(_pause_button)
	row.add_child(_small_button("Step", func() -> void:
		set_paused(true)
		_step_once = true))
	_loop_button = _small_button("Loop", func() -> void:
		looping = not looping
		_light_up(_loop_button, looping))
	_loop_button.tooltip_text = "Off: plays once, then back to idle"
	_light_up(_loop_button, true)
	row.add_child(_loop_button)
	box.add_child(row)
	var speed_row := HBoxContainer.new()
	var speed_name: Label = UiStyle.label("", 9)
	speed_name.text = "Speed"
	speed_row.add_child(speed_name)
	var slider := HSlider.new()
	slider.min_value = 0.25
	slider.max_value = 2.0
	slider.step = 0.05
	slider.value = 1.0
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(set_speed)
	speed_row.add_child(slider)
	_speed_label = UiStyle.label("", 9)
	_speed_label.text = "1.00x"
	_speed_label.custom_minimum_size.x = 34
	speed_row.add_child(_speed_label)
	box.add_child(speed_row)
	_clock = UiStyle.label("", 8, UiStyle.MUTED)
	box.add_child(_clock)

	box.add_child(_heading("Expressions"))
	var faces := _flow()
	for value: int in MarketCharacter.FaceExpression.size():
		var face_name: String = MarketCharacter.FaceExpression.keys()[value]
		var face: Button = _small_button(face_name.capitalize(), func() -> void:
			set_expression(value as MarketCharacter.FaceExpression))
		_expression_buttons.append(face)
		faces.add_child(face)
	box.add_child(faces)

	box.add_child(_heading("Light"))
	var lights := _flow()
	for entry: Array in LIGHTS:
		var at: float = entry[1]
		var light: Button = _small_button(entry[0], func() -> void: set_hour(at))
		_light_buttons.append(light)
		lights.add_child(light)
	box.add_child(lights)

	box.add_child(_heading("Camera"))
	var views := _flow()
	views.add_child(_small_button("Front", func() -> void: set_view(VIEW_FRONT)))
	views.add_child(_small_button("Side", func() -> void: set_view(Vector3(90.0, 6.0, 0.0))))
	views.add_child(_small_button("Back", func() -> void: set_view(Vector3(180.0, 10.0, 0.0))))
	views.add_child(_small_button("Face", func() -> void: set_view(VIEW_FACE)))
	views.add_child(_small_button("Reset", func() -> void: set_view(VIEW_RESET)))
	box.add_child(views)


## The list: a heading per group, a row per character (name, id), narrowed by the search and the group chip.
func _rebuild_list() -> void:
	_tree.clear()
	var root: TreeItem = _tree.create_item()
	var shown: Array[CastCharacterData] = filter_cast(cast, query, group)
	var letters: Array[String] = []
	for entry: Array in GROUPS:
		letters.append(entry[0])
	for data: CastCharacterData in shown:
		if not String(data.id).left(1) in letters:
			letters.append(String(data.id).left(1))
	for letter: String in letters:
		var members: Array[CastCharacterData] = filter_cast(shown, "", letter)
		if members.is_empty():
			continue
		var head: TreeItem = _tree.create_item(root)
		head.set_text(0, "%s  (%d)" % [group_name(letter), members.size()])
		head.set_expand_right(0, true)
		head.set_selectable(0, false)
		head.set_selectable(1, false)
		head.set_custom_color(0, UiStyle.TITLE)
		head.set_custom_font(0, UiStyle.TITLE_FONT)
		for data: CastCharacterData in members:
			var item: TreeItem = _tree.create_item(head)
			item.set_text(0, tr(data.display_name))
			item.set_text(1, String(data.id))
			item.set_custom_color(1, UiStyle.MUTED)
			item.set_tooltip_text(0, "%s (%s)" % [tr(data.display_name), data.role])
			item.set_metadata(0, data)
	_count.text = "%d of %d characters" % [shown.size(), cast.size()]
	if selected != null:
		_select_in_list(selected)


func _select_in_list(data: CastCharacterData) -> void:
	var root: TreeItem = _tree.get_root()
	if root == null:
		return
	for head: TreeItem in root.get_children():
		for item: TreeItem in head.get_children():
			if item.get_metadata(0) == data:
				if not item.is_selected(0):
					item.select(0)
				_tree.scroll_to_item(item)
				return


func _set_group(letter: String) -> void:
	group = letter
	for key: String in _chips:
		_light_up(_chips[key], key == letter)
	_rebuild_list()


func _build_animation_buttons() -> void:
	for child: Node in _animation_box.get_children():
		child.queue_free()
	_animation_buttons.clear()
	for name: String in animations:
		var key := StringName(name)
		var button: Button = _small_button(name.replace("_", " "), func() -> void: play_animation(key))
		_animation_buttons[key] = button
		_animation_box.add_child(button)


func _set_expression_lit(value: int) -> void:
	for i: int in _expression_buttons.size():
		_light_up(_expression_buttons[i], i == value)


func _heading(text: String) -> Control:
	var ribbon := PanelContainer.new()
	var style: StyleBoxFlat = UiStyle.ribbon()
	style.content_margin_top = 0.0
	style.content_margin_bottom = 2.0
	ribbon.add_theme_stylebox_override(&"panel", style)
	ribbon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var label: Label = UiStyle.title("", 10, UiStyle.WORLD_TEXT)
	label.text = text
	ribbon.add_child(label)
	var spaced := MarginContainer.new()
	spaced.add_theme_constant_override(&"margin_top", 4)
	spaced.add_child(ribbon)
	return spaced


static func _flow() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 3)
	flow.add_theme_constant_override(&"v_separation", 3)
	return flow


## A small pill button in the game's look that never takes the keyboard (W A S D stay the camera's).
static func _small_button(text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override(&"font_size", UiStyle.text_size(9))
	UiStyle.style_button(button, 2.0)
	UiMotion.attach_button(button)
	button.pressed.connect(on_press)
	return button


## Lit (green) or not: the animation playing, the face shown, the chosen light and group.
static func _light_up(button: Button, lit: bool) -> void:
	UiStyle.style_button(button, 2.0, &"primary" if lit else &"default")


func _style_tree(tree: Tree) -> void:
	var back: StyleBoxFlat = UiStyle.panel(UiStyle.CREAM, 8, 4)
	back.shadow_size = 0
	tree.add_theme_stylebox_override(&"panel", back)
	tree.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	var picked: StyleBoxFlat = UiStyle.panel(UiStyle.HONEY, 6, 2)
	picked.shadow_size = 0
	picked.border_color = UiStyle.WOOD_LIGHT
	for state: StringName in [&"selected", &"selected_focus"]:
		tree.add_theme_stylebox_override(state, picked)
	var hover: StyleBoxFlat = UiStyle.panel(UiStyle.CREAM_DEEP, 6, 2)
	hover.shadow_size = 0
	hover.set_border_width_all(0)
	tree.add_theme_stylebox_override(&"hovered", hover)
	for state: StringName in [&"cursor", &"cursor_unfocused"]:
		tree.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for colour: StringName in [&"font_color", &"font_selected_color", &"font_hovered_color"]:
		tree.add_theme_color_override(colour, UiStyle.TEXT)
	tree.add_theme_color_override(&"guide_color", Color(0, 0, 0, 0))
	tree.add_theme_font_size_override(&"font_size", UiStyle.text_size(10))
	tree.add_theme_constant_override(&"v_separation", 2)
	tree.add_theme_constant_override(&"item_margin", 10)
	tree.add_theme_constant_override(&"draw_relationship_lines", 0)
	tree.add_theme_constant_override(&"draw_guides", 0)


static func _thousands(value: int) -> String:
	var digits := str(value)
	var out: String = ""
	for i: int in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += ","
		out += digits[i]
	return out
