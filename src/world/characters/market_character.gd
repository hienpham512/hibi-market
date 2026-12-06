class_name MarketCharacter
extends Node3D
## A character in the world (D21, D22; docs/asset-pipeline.md Part A): a rigged
## model (for now the CC0 placeholders from tools/blender/placeholder_characters.py)
## with the world's toon materials and outline, a painted face plane whose
## expression atlas it drives (blinking every few seconds), optional placeholder
## chibi proportions, its idle and walk animations blended by
## an AnimationTree, a soft contact shadow under it (plus the sun's shadow),
## and day/night presence: customers by day, spirits by night, appearing with
## a soft grow (and spirits a rise). Paths move it, not the animation (no root
## motion): give it waypoints and it walks them in a loop, pausing at each,
## turned toward `face_point` while it waits (a customer looks at the stall).

enum Shown { ALWAYS, DAY, NIGHT }
## The expression atlas's cells (asset-pipeline 6.3), in order.
enum FaceExpression { NEUTRAL, BLINK, HAPPY, SURPRISED, SLEEPY, WORRIED, TALKING_A, TALKING_B }

const BLEND_SECONDS: float = 0.2
## How fast it turns toward where it goes (radians per second, eased).
const TURN_RATE: float = 8.0
## Seconds to appear or disappear.
const PRESENCE_SECONDS: float = 0.6
## night_glow above this = night (spirit time), below = day.
const NIGHT_GLOW: float = 0.5
const ARRIVED: float = 0.05
## Blinks every few seconds, with variation (asset-pipeline 6.5).
const BLINK_EVERY: Vector2 = Vector2(3.0, 6.0)
const BLINK_SECONDS: float = 0.12

@export var model_scene: PackedScene
@export var shown: Shown = Shown.ALWAYS
## Metres per second; the walk animation's stride is made for about this pace.
@export var walk_speed: float = 0.55
@export var pause_seconds: float = 2.5
## Width of the contact shadow, metres.
@export var shadow_size: float = 0.55
## The model's size in the world (the placeholders are made at real-life scale).
@export var model_scale: float = 1.0
## Spirits float (vfx.md): how high above the ground, metres, with a slow bob.
@export var float_height: float = 0.0

## Placeholder chibi proportions (set before the character enters the tree).
var proportions: ChibiProportions
## The expression shown between blinks.
var expression: FaceExpression = FaceExpression.NEUTRAL

## Where it reads the time of day from (null: always present).
var lighting: DayLighting
var model: Node3D
var player: AnimationPlayer
var animation_tree: AnimationTree
var waypoints: PackedVector3Array = PackedVector3Array()
## Where it looks while it waits (Vector3.INF: keeps its heading).
var face_point: Vector3 = Vector3.INF
var state: StringName = &"idle"

var _next: int = 0
var _wait: float = 0.0
var _presence: float = 1.0
var _blob: MeshInstance3D
var _faces: Array[MeshInstance3D] = []
var _blink_in: float = 0.0
var _blinking: float = 0.0


func _ready() -> void:
	if model_scene == null:
		return
	model = model_scene.instantiate() as Node3D
	model.name = "Model"
	add_child(model)
	ToonMaterials.apply(model)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		for surface: int in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(surface) as ShaderMaterial
			if material != null and material.shader == ToonMaterials.FACE_SHADER:
				_faces.append(mesh_instance)
				break
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	var skeleton: Skeleton3D = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null
	if proportions != null and skeleton != null:
		skeleton.add_child(proportions)
	_blink_in = randf_range(BLINK_EVERY.x, BLINK_EVERY.y)
	_show_expression(expression)
	player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player != null:
		for animation_name: StringName in player.get_animation_list():
			player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
		_build_animation_tree()
	_blob = _contact_shadow(shadow_size)
	add_child(_blob)
	_wait = pause_seconds
	_presence = 1.0 if _wanted_presence() > 0.5 else 0.0
	_apply_presence()


## Shows an expression (it still blinks over it).
func set_expression(value: FaceExpression) -> void:
	expression = value
	if _blinking <= 0.0:
		_show_expression(value)


func _show_expression(value: FaceExpression) -> void:
	for face: MeshInstance3D in _faces:
		face.set_instance_shader_parameter(&"expression", int(value))


func _update_blink(delta: float) -> void:
	if _faces.is_empty():
		return
	if _blinking > 0.0:
		_blinking -= delta
		if _blinking <= 0.0:
			_show_expression(expression)
		return
	_blink_in -= delta
	if _blink_in <= 0.0 and expression != FaceExpression.SLEEPY:
		_blinking = BLINK_SECONDS
		_blink_in = randf_range(BLINK_EVERY.x, BLINK_EVERY.y)
		_show_expression(FaceExpression.BLINK)


## Jumps to being shown or hidden for the time of day (captures, tests).
func snap_presence() -> void:
	_presence = _wanted_presence()
	_apply_presence()


## Walks these points in a loop (from the first), pausing at each. Empty: stays.
func walk(points: PackedVector3Array) -> void:
	waypoints = points
	_next = 0


func _process(delta: float) -> void:
	_presence = move_toward(_presence, _wanted_presence(), delta / PRESENCE_SECONDS)
	_apply_presence()
	_update_blink(delta)
	var moving: bool = false
	if waypoints.size() > 0 and _presence > 0.0:
		var target: Vector3 = waypoints[_next]
		target.y = position.y
		var to_target: Vector3 = target - position
		if _wait > 0.0:
			_wait -= delta
			if face_point != Vector3.INF:
				_turn_toward(face_point - position, delta)
		elif to_target.length() <= ARRIVED:
			position = target
			_wait = pause_seconds
			_next = (_next + 1) % waypoints.size()
		else:
			moving = true
			var step: float = minf(walk_speed * delta, to_target.length())
			position += to_target.normalized() * step
			_turn_toward(to_target, delta)
	_set_state(&"walk" if moving else &"idle")


func _set_state(wanted: StringName) -> void:
	if wanted == state:
		return
	state = wanted
	if animation_tree != null:
		var playback := animation_tree.get(&"parameters/playback") as AnimationNodeStateMachinePlayback
		playback.travel(wanted)


func _turn_toward(direction: Vector3, delta: float) -> void:
	direction.y = 0.0
	if direction.length() < 0.001:
		return
	var yaw: float = atan2(direction.x, direction.z)  # the model's front is +Z
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-TURN_RATE * delta))


func _wanted_presence() -> float:
	if shown == Shown.ALWAYS or lighting == null or lighting.current == null:
		return 1.0
	var night: bool = lighting.current.lantern_glow > NIGHT_GLOW
	return 1.0 if night == (shown == Shown.NIGHT) else 0.0


func _apply_presence() -> void:
	var t: float = smoothstep(0.0, 1.0, _presence)
	visible = _presence > 0.001
	if model != null:
		model.scale = Vector3.ONE * maxf(t, 0.001) * model_scale
		var bob: float = sin(Time.get_ticks_msec() / 1000.0 * 1.6) * 0.04 if float_height > 0.0 else 0.0
		model.position.y = float_height + bob + (1.0 - t) * (0.3 if shown == Shown.NIGHT else 0.0)  # spirits rise as they appear
	if _blob != null:
		_blob.scale = Vector3.ONE * maxf(t, 0.001)


func _build_animation_tree() -> void:
	var machine := AnimationNodeStateMachine.new()
	for animation_name: StringName in [&"idle", &"walk"]:
		if not player.has_animation(animation_name):
			continue
		var node := AnimationNodeAnimation.new()
		node.animation = animation_name
		machine.add_node(animation_name, node)
	if not machine.has_node(&"idle"):
		return
	var start := AnimationNodeStateMachineTransition.new()
	start.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	machine.add_transition(&"Start", &"idle", start)
	if machine.has_node(&"walk"):
		for pair: Array in [[&"idle", &"walk"], [&"walk", &"idle"]]:
			var blend := AnimationNodeStateMachineTransition.new()
			blend.xfade_time = BLEND_SECONDS
			machine.add_transition(pair[0], pair[1], blend)
	animation_tree = AnimationTree.new()
	animation_tree.name = "AnimationTree"
	animation_tree.tree_root = machine
	player.add_sibling(animation_tree)
	animation_tree.anim_player = animation_tree.get_path_to(player)
	animation_tree.active = true


## A soft painted blob under the feet (docs/animation.md: contact shadow).
static func _contact_shadow(width: float) -> MeshInstance3D:
	var blob := MeshInstance3D.new()
	blob.name = "ContactShadow"
	var disc := PlaneMesh.new()
	disc.size = Vector2(width, width * 0.7)
	blob.mesh = disc
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var gradient := GradientTexture2D.new()
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(0.5, 0.5)
	gradient.fill_to = Vector2(0.5, 0.0)
	var colours := Gradient.new()
	colours.set_color(0, Color(0.30, 0.18, 0.24, 0.4))
	colours.set_color(1, Color(0.30, 0.18, 0.24, 0.0))
	gradient.gradient = colours
	shade.albedo_texture = gradient
	blob.material_override = shade
	blob.position = Vector3(0, 0.02, 0)
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return blob
