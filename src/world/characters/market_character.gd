class_name MarketCharacter
extends Node3D
## A character in the world (D21, D22, D36; docs/asset-pipeline.md Part A): a
## rigged model (for now the CC0 placeholders from
## tools/blender/placeholder_characters.py) with the world's toon materials (no
## outline, D56), a painted face plane whose expression atlas it drives (blinking
## every few seconds), its idle and walk animations blended by an AnimationTree,
## a soft contact shadow under it (plus the sun's shadow), and day/night
## presence: customers by day, spirits by night, appearing with a soft grow
## (and spirits a rise). Paths move it, not the animation (no root motion): give
## it waypoints and it walks them in a loop, pausing at each, turned toward
## `face_point` while it waits (a customer looks at the stall).
##
## Spirits can carry a second, animal form (the legend: a kitsune is a fox that
## takes a half-human shape): `transform_to(true)` turns it into the animal in a
## puff of smoke, and with `walk_as_animal` it walks as the animal and takes its
## human shape when it stops.

## It began to appear (true) or disappear (false) for the time of day (not on snaps); SpiritEffects' sparkles.
signal presence_turned(appearing: bool)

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
## A transformation: the old form shrinks away, then the new one pops in.
const TRANSFORM_SECONDS: float = 0.5
const PUFF_COLOUR: Color = Color(0.98, 0.95, 0.88)
## The face each action shows while it plays (Hibi Town's actions, plus eat and drink).
const ACTION_FACES: Dictionary[StringName, int] = {
	&"wave": FaceExpression.HAPPY, &"clap": FaceExpression.HAPPY, &"dance": FaceExpression.HAPPY,
	&"cheer": FaceExpression.HAPPY, &"laugh": FaceExpression.HAPPY, &"cry": FaceExpression.WORRIED,
	&"pray": FaceExpression.SLEEPY, &"eat": FaceExpression.TALKING_A, &"drink": FaceExpression.SLEEPY,
	&"buy": FaceExpression.HAPPY,
}
## Where the pupils look while an action plays (layered faces only; x right, y down, -1..1).
const ACTION_LOOKS: Dictionary[StringName, Vector2] = {&"look": Vector2(0.0, 0.7)}

@export var model_scene: PackedScene
## D834: the model's colour texture replaced by this one (its own clothes on a shared body), null: the model's own.
var colour_texture: Texture2D
## The animal form (spirits), or null.
@export var animal_scene: PackedScene
@export var shown: Shown = Shown.ALWAYS
## Metres per second; the walk animation's stride is made for about this pace.
@export var walk_speed: float = 0.55
## D402 (the owner 12 Dec: "increase the speed of the NPCs"): people walk 1.5 times their own pace; their walk plays
## that much faster too (the feet keep up). Farm helpers 3 times (set by FarmLife); animals their own pace (1).
const WALK_PACE: float = 1.5
## The stride's playback is sped up at most this much (a helper's ×3 walk would look frantic at ×3 steps).
const MAX_STRIDE_RATE: float = 2.2
## D1122: at this pace or faster a character with a "run" clip runs.
const RUN_PACE: float = 2.4
var pace: float = WALK_PACE
@export var pause_seconds: float = 2.5
## Width of the contact shadow, metres.
@export var shadow_size: float = 0.55
## The models' sizes in the world (placeholders come at their source's scale).
@export var model_scale: float = 1.0
## D538 (the owner: "more animation when helping: moving left and right, since they don't have hands like humans; free
## to decide the rig"): a tsukumo's own motion, the whole model at once: working, it rocks side to side and hops;
## walking, it waddles leaning forward with little hops; standing, a gentle sway. Over the float and bob.
@export var spirit_motion: bool = false
## D575 (the owner: "why are the NPCs still there in build mode?"): every character hidden while either build mode is
## on (GamePlay sets it each frame); they go on with their day unseen.
static var hidden_for_build: bool = false
var _moving_now: bool = false
var _sway: Vector3 = Vector3.ZERO  # (the eased lean x, roll z and hop y)
@export var animal_scale: float = 1.0
## Spirits float (vfx.md): how high above the ground, metres, with a slow bob.
@export var float_height: float = 0.0
## D466 (the owner: "the ducks swim in the pond, not walk"): swimming at this height (in its parent's space) instead of
## standing on the ground: a little low in the water with a slow bob, no shadow on the ground. NAN: walks.
var swim_height: float = NAN
## D1210 (the owner: "Tetsu walks under the water to deliver his fish: make him swim when he reaches water"): the water's
## level where this character swims when the ground under them is deeper (NAN: never): chest-deep at the surface, no
## shadow on the bottom.
var swims_at: float = NAN
var _in_water: bool = false
const SWIM_SINK: float = 0.06
## Walks in animal form and takes its human shape when it stops.
@export var walk_as_animal: bool = false
## Plays the walk standing still (the character viewer's preview).
@export var walk_in_place: bool = false
## The hairstyle it wears (a model's "Hair_<style>" mesh; "" none): Hibi Town's styles (tools/blender/hibi_hair.py).
@export var hair: String = "":
	set(value):
		hair = value
		_dress()
## The outfit it wears (a model's "Outfit_<name>__<hidden body parts>" mesh; "" none): old Japanese dress
## (tools/blender/hibi_clothes.py). An outfit hides the "Body_<part>" meshes it covers; hair hides the scalp.
@export var outfit: String = "":
	set(value):
		outfit = value
		_dress()
## The action playing while it stands (&"" none): sit, sit_ground, eat, drink, clap, pray, wave, dance, cheer, laugh, cry.
var action: StringName = &""

## The expression shown between blinks.
var expression: FaceExpression = FaceExpression.NEUTRAL
## Where it reads the time of day from (null: always present).
var lighting: DayLighting
## The form shown now (its model, animation player and tree).
var model: Node3D
var player: AnimationPlayer
var animation_tree: AnimationTree
## True while in animal form.
var animal: bool = false
var waypoints: PackedVector3Array = PackedVector3Array()
## Where it looks while it waits (Vector3.INF: keeps its heading).
var face_point: Vector3 = Vector3.INF
var state: StringName = &"idle"

var _forms: Array[Form] = []
var _form: int = 0
var _next: int = 0
var _wait: float = 0.0
var _presence: float = 1.0
var _wanted: float = 1.0
## Going home (the market closed: D102): fades away whatever the hour.
var leaving: bool = false
var _blob: MeshInstance3D
var _faces: Array[MeshInstance3D] = []
var _blink_in: float = 0.0
var _blinking: float = 0.0
## 0 = no transformation; counts down from TRANSFORM_SECONDS.
var _morph: float = 0.0
var _puff: CPUParticles3D


## One shape of the character: a model with its animation and its size.
class Form extends RefCounted:
	var model: Node3D
	var player: AnimationPlayer
	var tree: AnimationTree
	var size: float = 1.0


## The game's places show people bigger than real scale next to the buildings (the owner, 7 Dec: "the characters
## are too small compared to the buildings"); the cast viewer and tests keep 1. Walking speeds up with it.
static var world_scale: float = 1.0


func _ready() -> void:
	add_to_group(&"market_character")  # (polish-03 #25: NpcBudget draws only those on screen)
	if not is_equal_approx(world_scale, 1.0):
		scale = Vector3.ONE * world_scale
		walk_speed *= world_scale
	if model_scene == null:
		return
	_forms.append(_build_form(model_scene, model_scale * CharacterFixes.size_fix(model_scene), "Model"))  # (D1072)
	if animal_scene != null:
		_forms.append(_build_form(animal_scene, animal_scale, "Animal"))
		_puff = _make_puff()
		add_child(_puff)
	_use_form(0)
	_blob = _contact_shadow(shadow_size)
	_off_world_layer(self)
	add_child(_blob)
	_blink_in = randf_range(BLINK_EVERY.x, BLINK_EVERY.y)
	_show_expression(expression)
	_wait = pause_seconds
	_presence = 1.0 if _wanted_presence() > 0.5 else 0.0
	_wanted = _presence
	_apply_presence()


## Walks these points in a loop (from the first), pausing at each. Empty: stays. `go_now` (D433): sets off at once,
## not after the pause it is still having where it stands.
func walk(points: PackedVector3Array, go_now: bool = false) -> void:
	waypoints = points
	_next = 0
	if go_now:
		_wait = 0.0


## Jumps to being shown or hidden for the time of day (captures, tests).
## Polish-01 item 14: straight to a spot with a soft fade (it shrinks away and grows back where it lands).
func blink_to(at: Vector3) -> void:
	walk(PackedVector3Array())
	position = at
	_presence = 0.0
	_apply_presence()


func snap_presence() -> void:
	_presence = _wanted_presence()
	_wanted = _presence
	_apply_presence()


## Turns into the animal form (true) or the human form (false), in a puff of
## smoke. `instant` skips the puff (captures, tests, loading).
func transform_to(to_animal: bool, instant: bool = false) -> void:
	if _forms.size() < 2 or to_animal == animal:
		return
	animal = to_animal
	if instant:
		_morph = 0.0
		_use_form(1 if animal else 0)
		_apply_presence()
		return
	_morph = TRANSFORM_SECONDS
	if _puff != null:
		_puff.restart()


## The face of this character's own act, the "special" action (CastCharacterData.special_face).
var special_face: FaceExpression = FaceExpression.HAPPY
## The face never changes with an action (CastCharacterData.still_face: helpers and animals).
var still_face: bool = false


## Plays an action while standing (it ends when the character walks on, or with stop_action()).
func play_action(name: StringName) -> void:
	action = name
	if still_face:
		pass
	elif name == &"special":
		set_expression(special_face)
	elif ACTION_FACES.has(name):
		set_expression(ACTION_FACES[name] as FaceExpression)
	set_look(ACTION_LOOKS.get(name, Vector2.ZERO))


## D1041 (the owner's screenshot: Mother Nekomata sunk through a bench, "NPC sitting weird"): how far under a seat's
## top its root goes when it sits: its own hips' height in its "sit" pose (rig, animation, form size, world scale),
## less HIPS_OVER_SEAT; Seats.POSE_HEIGHT (made for the people's rig) when it can't be read. Worked out once.
const HIPS_OVER_SEAT: float = 0.04
var _sit_drop: float = -1.0


func sit_drop() -> float:
	if _sit_drop >= 0.0:
		return _sit_drop
	_sit_drop = Seats.POSE_HEIGHT
	if _forms.is_empty():
		return _sit_drop
	var form: Form = _forms[0]  # (its person form: a spirit's animal form never sits)
	if form.player == null or not form.player.has_animation(&"sit"):
		return _sit_drop
	var skeleton: Skeleton3D = null
	for n: Node in form.model.find_children("*", "Skeleton3D", true, false):
		skeleton = n as Skeleton3D
		break
	if skeleton == null:
		return _sit_drop
	var bone: int = skeleton.find_bone("hips")
	if bone < 0:
		return _sit_drop
	var anim: Animation = form.player.get_animation(&"sit")
	var pose := Transform3D.IDENTITY
	var b: int = bone
	while b >= 0:  # (the hips up through their parents, each as the sit pose has it at its start, else at rest)
		var local: Transform3D = skeleton.get_bone_rest(b)
		var bname: String = skeleton.get_bone_name(b)
		for t: int in anim.get_track_count():
			if anim.track_get_path(t).get_concatenated_subnames() != bname or anim.track_get_key_count(t) == 0:
				continue
			match anim.track_get_type(t):
				Animation.TYPE_POSITION_3D:
					local.origin = anim.position_track_interpolate(t, 0.0)
				Animation.TYPE_ROTATION_3D:
					local.basis = Basis(anim.rotation_track_interpolate(t, 0.0)).scaled(local.basis.get_scale())
		pose = local * pose
		b = skeleton.get_bone_parent(b)
	var in_model: Transform3D = Transform3D.IDENTITY  # (the skeleton's place in the model: its rig's scale)
	var node: Node = skeleton
	while node != null and node != form.model:
		if node is Node3D:
			in_model = (node as Node3D).transform * in_model
		node = node.get_parent()
	var hips: float = (in_model * pose.origin).y * form.size * world_scale
	if hips > 0.1:
		_sit_drop = maxf(0.05, hips - HIPS_OVER_SEAT)
	return _sit_drop


func stop_action() -> void:
	action = &""
	set_expression(FaceExpression.NEUTRAL)
	set_look(Vector2.ZERO)


## Where the head bone starts (the neck) in the world, INF without a skeleton: a close-up camera looks a little
## above it.
func head_position() -> Vector3:
	var skeleton := find_child("*", true, false) as Skeleton3D
	for node: Node in find_children("*", "Skeleton3D", true, false):
		skeleton = node as Skeleton3D
		break
	if skeleton == null:
		return Vector3.INF
	var bone: int = skeleton.find_bone("head")
	if bone < 0:
		return Vector3.INF
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin


## Turns the pupils (layered faces; x right, y down, -1..1).
func set_look(direction: Vector2) -> void:
	for face: MeshInstance3D in _faces:
		var material := face.get_active_material(0) as ShaderMaterial
		if material != null and material.shader == ToonMaterials.FACE_LAYERS_SHADER:
			face.set_instance_shader_parameter(&"look", direction)


## Shows an expression (it still blinks over it).
func set_expression(value: FaceExpression) -> void:
	expression = value
	if _blinking <= 0.0:
		_show_expression(value)


func _process(delta: float) -> void:
	if _wanted_presence() != _wanted:
		_wanted = _wanted_presence()
		presence_turned.emit(_wanted > 0.5)
	_presence = move_toward(_presence, _wanted, delta / PRESENCE_SECONDS)
	_update_morph(delta)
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
			var step: float = minf(walk_speed * pace * delta, to_target.length())
			position += to_target.normalized() * step
			if is_nan(swim_height):
				_stand_on_ground(delta)
			else:
				position.y = swim_height
			_turn_toward(to_target, delta)
	elif waypoints.is_empty() and face_point != Vector3.INF and _presence > 0.0:  # (D225: standing still: turn to look)
		_turn_toward(face_point - position, delta)
	_moving_now = moving
	if walk_as_animal and _morph <= 0.0:
		transform_to(moving)
	if _in_water and player != null and player.has_animation(&"swim"):
		_set_state(&"swim")  # (D1228: in the water, a character with a swim clip paddles, moving or not)
	elif moving or walk_in_place:
		# D1122 (the owner: "the running animation does not look like running"): fast enough, its own run clip (the
		# thieves and guards: tools/blender/add_run_clip.py), else the walk
		_set_state(&"run" if moving and pace >= RUN_PACE and player != null and player.has_animation(&"run") else &"walk")
	elif action != &"" and animation_tree != null and player != null and player.has_animation(action):
		_set_state(action)
	else:
		_set_state(&"idle")


## D591 (the owner: "customers with hands hold the umbrella, food or drink in one hand, sitting, standing and
## walking"): `thing`, inside `container` (the old placement by the body, kept for those without hands), goes into the
## right hand instead when the character has one (HandHold), the arm raised to hold it; when `container` goes, the hand
## lets go. `size`: its scale in the world; `offset` from the hand; `high`: the forearm up (an umbrella).
## D715: `hand` "" picks one: the right when it is free, else the left (an umbrella in the right: the good in the left).
func hold_item(container: Node3D, thing: Node3D, size: float = 1.0, offset: Vector3 = Vector3.ZERO, high: bool = false,
		hand: String = "") -> HandHold:
	if not is_node_ready():
		ready.connect(func() -> void: hold_item(container, thing, size, offset, high, hand), CONNECT_ONE_SHOT)
		return null
	if not is_instance_valid(container) or not is_instance_valid(thing):
		return null
	var side: String = hand
	if side.is_empty():
		var right: HandHold = HandHold.of(self, model, "r")
		side = "l" if right != null and right.held() != null and HandHold.of(self, model, "l") != null else "r"
	var h: HandHold = HandHold.of(self, model, side)
	if h == null:
		return null  # (no hands: it stays where it was put)
	var keep_turn: Vector3 = thing.rotation
	if thing.get_parent() != null:
		thing.get_parent().remove_child(thing)
	thing.scale = Vector3.ONE
	thing.rotation = keep_turn
	h.hold(thing, size, offset, high)
	container.tree_exiting.connect(func() -> void:
		if is_instance_valid(h) and h.held() == thing:
			h.release())
	return h


func _build_form(scene: PackedScene, size: float, form_name: String) -> Form:
	var form := Form.new()
	form.model = scene.instantiate() as Node3D
	form.model.name = form_name
	form.size = size
	add_child(form.model)
	if colour_texture != null:  # (D834: repainted before the toon look is made from it)
		for node0: Node in form.model.find_children("*", "MeshInstance3D", true, false):
			var mi0 := node0 as MeshInstance3D
			for surface0: int in mi0.mesh.get_surface_count():
				var m0 := mi0.get_active_material(surface0) as BaseMaterial3D
				if m0 != null and m0.albedo_texture != null and not String(m0.resource_name).to_lower().contains("face"):
					var copy0 := m0.duplicate() as BaseMaterial3D
					copy0.albedo_texture = colour_texture
					mi0.set_surface_override_material(surface0, copy0)
	ToonMaterials.apply(form.model, false)
	var id: String = CharacterFixes.id_of(scene)
	var own_face: Texture2D = CharacterFixes.face(id)  # (D196: the face as painted in the Character Studio)
	for node: Node in form.model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		for surface: int in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(surface) as ShaderMaterial
			if material != null and material.shader in [ToonMaterials.FACE_SHADER, ToonMaterials.FACE_LAYERS_SHADER]:
				if own_face != null and material.shader == ToonMaterials.FACE_LAYERS_SHADER:
					material.set_shader_parameter(&"atlas", own_face)
				_faces.append(mesh_instance)
				break
	_dress(form.model)
	HandHold.setup(self, form.model)  # (D715: both arms rest naturally, ready to hold)
	TextureBudget.fit_node(form.model)
	if AnimalMotion.has_parts(form.model):  # (polish-04 #22: a realistic animal: its legs, head and tail move)
		var motion := AnimalMotion.new()
		motion.name = "AnimalMotion"
		motion.setup(form.model, self)
		add_child(motion)  # (D215: its pictures at the graphics level's size)
	form.player = form.model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if AnimalMotion.player_of(form.model) != null:  # (the owner, 12 Dec: a skinned animal's own actions: AnimalMotion plays them)
		form.player = null
	if form.player != null:
		for animation_name: StringName in form.player.get_animation_list():
			form.player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
		var fix: CharacterAnimationFix = CharacterFixes.animation_fix(id)  # (D196: the Character Studio's fixes)
		var skeletons: Array[Node] = form.model.find_children("*", "Skeleton3D", true, false)
		CharacterFixes.apply_animation_fix(form.player, skeletons[0] as Skeleton3D if not skeletons.is_empty() else null, fix)
		if fix != null and form_name == "Model":
			walk_speed *= fix.speed("walk")  # (a slower walk steps slower: the feet stay planted)
		form.tree = _build_animation_tree(form.player, minf(pace, MAX_STRIDE_RATE))
	return form


## The hairstyles a model carries ("Hair_<style>" meshes).
func hairstyles() -> PackedStringArray:
	var out := PackedStringArray()
	if _forms.is_empty():
		return out
	for node: Node in _forms[0].model.find_children("Hair_*", "MeshInstance3D", true, false):
		out.append(node.name.trim_prefix("Hair_"))
	out.sort()
	return out


## The outfits a model carries.
func outfits() -> PackedStringArray:
	var out := PackedStringArray()
	if _forms.is_empty():
		return out
	for node: Node in _forms[0].model.find_children("Outfit_*", "MeshInstance3D", true, false):
		out.append(String(node.name).trim_prefix("Outfit_").get_slice("__", 0))
	out.sort()
	return out


## Shows the hair and outfit it wears, and only the body parts they leave bare.
func _dress(root: Node = null) -> void:
	var roots: Array[Node] = []
	if root != null:
		roots.append(root)
	else:
		for form: Form in _forms:
			roots.append(form.model)
	# The body is always there, whole: hair and clothes are worn over it, like real clothes, so an opening
	# (a sleeve's end, a gap between locks) shows skin, never the background (the owner, 6 Dec). Any outfit
	# works on any body without knowing which parts it covers.
	for r: Node in roots:
		for node: Node in r.find_children("Hair_*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).visible = node.name == "Hair_" + hair
		for node: Node in r.find_children("Outfit_*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).visible = String(node.name).trim_prefix("Outfit_").get_slice("__", 0) == outfit


func _use_form(index: int) -> void:
	_form = index
	for i: int in _forms.size():
		_forms[i].model.visible = i == index
	var form: Form = _forms[index]
	model = form.model
	player = form.player
	animation_tree = form.tree
	if animation_tree != null:
		var playback := animation_tree.get(&"parameters/playback") as AnimationNodeStateMachinePlayback
		playback.start(state)


func _update_morph(delta: float) -> void:
	if _morph <= 0.0:
		return
	var half: float = TRANSFORM_SECONDS / 2.0
	var before: float = _morph
	_morph = maxf(_morph - delta, 0.0)
	if before > half and _morph <= half:
		_use_form(1 if animal else 0)  # the old form has shrunk away: swap


## The size multiplier of the shown form during a transformation: the old form
## shrinks to nothing, the new one pops in with a little overshoot.
func _morph_scale() -> float:
	if _morph <= 0.0:
		return 1.0
	var half: float = TRANSFORM_SECONDS / 2.0
	if _morph > half:
		return clampf((_morph - half) / half, 0.001, 1.0)
	var t: float = 1.0 - _morph / half
	return maxf(sin(t * PI * 0.5) + sin(t * PI) * 0.15, 0.001)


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
	if leaving:
		return 0.0
	if shown == Shown.ALWAYS or lighting == null or lighting.current == null:
		return 1.0
	var night: bool = lighting.current.lantern_glow > NIGHT_GLOW
	return 1.0 if night == (shown == Shown.NIGHT) else 0.0


func _apply_presence() -> void:
	var t: float = smoothstep(0.0, 1.0, _presence)
	visible = _presence > 0.001 and not hidden_for_build  # (D575: nobody in the way while building)
	if model != null:
		model.scale = Vector3.ONE * maxf(t, 0.001) * _forms[_form].size * _morph_scale()
		# (D531: a high floater, a night tsukumo, bobs more: plainly afloat)
		var bob: float = sin(Time.get_ticks_msec() / 1000.0 * 1.6 + float(get_instance_id() % 11)) * (0.1 if float_height >= 0.25 else 0.04) if float_height > 0.0 else 0.0
		if not is_nan(swim_height):  # (D466: afloat, rocking gently)
			bob = sin(Time.get_ticks_msec() / 1000.0 * 1.2 + float(get_instance_id() % 7)) * 0.012 - SWIM_SINK
		model.position.y = float_height + bob + (1.0 - t) * (0.3 if shown == Shown.NIGHT else 0.0)  # spirits rise as they appear
		if spirit_motion:
			_spirit_motion()
	if _blob != null:
		_blob.scale = Vector3.ONE * maxf(t, 0.001)
		_blob.visible = is_nan(swim_height) and not _in_water


## D538: the tsukumo's rock, waddle and hop (see spirit_motion), eased between them.
func _spirit_motion() -> void:
	var s: float = Time.get_ticks_msec() / 1000.0 + float(get_instance_id() % 13) * 0.37
	var k: float = model_scale
	var want := Vector3.ZERO  # (lean forward, side shift, roll)
	var hop: float = 0.0
	if action != &"" and not _moving_now:  # (at work: rocking left and right, a hop on each swing)
		want = Vector3(0.12, sin(s * 7.0) * 0.12 * k, sin(s * 7.0) * 0.32)
		hop = absf(sin(s * 7.0)) * 0.12 * k
	elif _moving_now:  # (on the move: a waddle, leaning into it)
		want = Vector3(0.18, 0.0, sin(s * 11.0) * 0.16)
		hop = absf(sin(s * 11.0)) * 0.07 * k
	else:  # (standing: a slow sway)
		want = Vector3(0.0, 0.0, sin(s * 1.4) * 0.07)
	var e: float = 0.2
	_sway = _sway.lerp(Vector3(want.x, hop, want.z), e)
	model.rotation.x = _sway.x
	model.rotation.z = _sway.z
	model.position.x = lerpf(model.position.x, want.y, e)
	model.position.y += _sway.y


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


static func _build_animation_tree(anim_player: AnimationPlayer, walk_rate: float = 1.0) -> AnimationTree:
	var machine := AnimationNodeStateMachine.new()
	for animation_name: StringName in anim_player.get_animation_list():
		if animation_name == &"RESET":
			continue
		var node := AnimationNodeAnimation.new()
		node.animation = animation_name
		if animation_name == &"walk" and not is_equal_approx(walk_rate, 1.0):  # (D402: the stride as fast as the pace)
			node.use_custom_timeline = true
			node.timeline_length = anim_player.get_animation(animation_name).length / walk_rate
			node.stretch_time_scale = true
			node.loop_mode = Animation.LOOP_LINEAR
		machine.add_node(animation_name, node)
	if not machine.has_node(&"idle"):
		return null
	var start := AnimationNodeStateMachineTransition.new()
	start.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	machine.add_transition(&"Start", &"idle", start)
	for animation_name: StringName in anim_player.get_animation_list():  # every animation to and from idle (and walk)
		if animation_name in [&"RESET", &"idle"]:
			continue
		var pairs: Array = [[&"idle", animation_name], [animation_name, &"idle"]] + ([[animation_name, &"walk"]] if animation_name != &"walk" and machine.has_node(&"walk") else [])
		if animation_name in [&"run", &"swim"] and machine.has_node(&"walk"):
			pairs.append([&"walk", animation_name])  # (D1228: straight from the walk into the water, no stop between)
		for pair: Array in pairs:
			var blend := AnimationNodeStateMachineTransition.new()
			blend.xfade_time = BLEND_SECONDS
			machine.add_transition(pair[0], pair[1], blend)
	var tree := AnimationTree.new()
	tree.name = "AnimationTree"
	tree.tree_root = machine
	anim_player.add_sibling(tree)
	tree.anim_player = tree.get_path_to(anim_player)
	tree.active = true
	return tree


## A soft puff of smoke for a transformation (vfx.md: soft, painterly).
static func _make_puff() -> CPUParticles3D:
	var puff := CPUParticles3D.new()
	puff.name = "Puff"
	puff.emitting = false
	puff.one_shot = true
	puff.amount = 16
	puff.lifetime = 0.7
	puff.explosiveness = 0.9
	puff.position = Vector3(0, 0.4, 0)
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 0.25
	puff.direction = Vector3.UP
	puff.spread = 70.0
	puff.initial_velocity_min = 0.4
	puff.initial_velocity_max = 0.9
	puff.gravity = Vector3(0, 0.6, 0)
	puff.damping_min = 1.5
	puff.damping_max = 2.5
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.5))
	grow.add_point(Vector2(0.4, 1.0))
	grow.add_point(Vector2(1, 0.2))
	puff.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, PUFF_COLOUR)
	fade.set_color(1, Color(PUFF_COLOUR, 0.0))
	puff.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(0.32, 0.32)
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	shade.vertex_color_use_as_albedo = true
	var disc := GradientTexture2D.new()
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(0.5, 0.0)
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 1))
	soft.set_color(1, Color(1, 1, 1, 0))
	disc.gradient = soft
	shade.albedo_texture = disc
	quad.material = shade
	puff.mesh = quad
	return puff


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



## D211: a walker stands on what is under it (the ground, or a bridge's deck: PlaceBase.walk_height); a spirit that
## floats keeps its hover on top. In local space of the place the character walks in.
var _place_ref: Node = null


func _stand_on_ground(delta: float) -> void:
	if _place_ref == null or not is_instance_valid(_place_ref):
		_place_ref = get_parent()
		while _place_ref != null and not _place_ref.has_method("walk_height"):
			_place_ref = _place_ref.get_parent()
		if _place_ref == null:
			return
	var world: Vector3 = global_position
	var h: float = _place_ref.call("walk_height", world.x, world.z)
	_in_water = not is_nan(swims_at) and h < swims_at - 0.25
	if _in_water:  # (D1210: swimming: chest-deep at the surface)
		var tall: float = shadow_size / 0.42 if shadow_size > 0.0 else 1.2
		h = swims_at - tall * 0.45
	var local_y: float = (get_parent() as Node3D).to_local(Vector3(world.x, h, world.z)).y if get_parent() is Node3D else h
	position.y = lerpf(position.y, local_y, minf(1.0, delta * 12.0))



## D213: characters are drawn on layer 2 (every camera sees it), so the weather's views of the world from above (what is
## under a roof, where rain lands) leave out whoever happens to be standing there.
static func _off_world_layer(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = 2
	for c: Node in n.get_children():
		_off_world_layer(c)
