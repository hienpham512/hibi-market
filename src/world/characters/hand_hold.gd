class_name HandHold
extends SkeletonModifier3D
## D591 (the owner: "a one-hand holding pose for customers who have hands: they hold an umbrella, food or a drink while
## sitting, standing and walking"): over whatever action plays (walk, idle, sit), the right arm is turned to hold
## something before the chest: the upper arm down at the side, the forearm forward. The held thing rides on the right
## hand (a BoneAttachment3D), kept upright and at its own size in the world. A child of the character's Skeleton3D.
## Characters without arm and hand bones (some tsukumo, animals) hold nothing this way: hold() returns false.

const UPPER: String = "upperarm.r"
const LOWER: String = "lowerarm.r"
const HAND: String = "hand.r"
## Where the arm points, in the character's own space (+Z ahead, its right is -X): the upper arm down and a little
## forward, the forearm ahead and a little up; and, for an umbrella, the forearm more up (the grip at the chest).
const UPPER_DIR: Vector3 = Vector3(-0.18, -0.92, 0.34)
const LOWER_DIR: Vector3 = Vector3(0.12, 0.22, 1.0)
const LOWER_DIR_HIGH: Vector3 = Vector3(0.05, 0.75, 0.7)
## How fast the arm goes up to hold and back down (0..1 per second).
const BLEND_SPEED: float = 4.0

var character: Node3D
var high: bool = false  # (an umbrella: the forearm up)
var _amount: float = 0.0
var _want: float = 0.0
var _upper: int = -1
var _lower: int = -1


## The hold of `character`'s model (made the first time); null without a right arm and hand.
static func of(character: Node3D, model: Node3D) -> HandHold:
	if model == null:
		return null
	var skels: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return null
	var skel := skels[0] as Skeleton3D
	if skel.find_bone(UPPER) < 0 or skel.find_bone(LOWER) < 0 or skel.find_bone(HAND) < 0:
		return null
	for c: Node in skel.get_children():
		if c is HandHold:
			return c as HandHold
	var h := HandHold.new()
	h.name = "HandHold"
	h.character = character
	skel.add_child(h)
	return h


## Puts `thing` in the right hand (what was there goes): `world_size` its scale in the world, `offset` from the hand
## in the character's space (metres, before the world's scale).
func hold(thing: Node3D, world_size: float = 1.0, offset: Vector3 = Vector3.ZERO, arm_high: bool = false) -> void:
	release()
	var skel: Skeleton3D = get_skeleton()
	if skel == null:
		return
	var at := BoneAttachment3D.new()
	at.name = "HeldBy"
	at.bone_name = HAND
	skel.add_child(at)
	var keep := HeldUpright.new()
	keep.name = "Held"
	keep.character = character
	keep.world_size = world_size
	keep.offset = offset
	at.add_child(keep)
	keep.add_child(thing)
	high = arm_high
	_want = 1.0


## The hand empty again (the arm comes down).
func release() -> void:
	var skel: Skeleton3D = get_skeleton()
	if skel != null:
		var old: Node = skel.get_node_or_null("HeldBy")
		if old != null:
			skel.remove_child(old)
			old.queue_free()
	_want = 0.0


## What the hand holds now (null: nothing).
func held() -> Node3D:
	var skel: Skeleton3D = get_skeleton()
	var at: Node = skel.get_node_or_null("HeldBy/Held") if skel != null else null
	return at.get_child(0) as Node3D if at != null and at.get_child_count() > 0 else null


func _process_modification_with_delta(delta: float) -> void:
	_amount = move_toward(_amount, _want, delta * BLEND_SPEED)
	var skel: Skeleton3D = get_skeleton()
	if skel == null or _amount <= 0.001 or character == null or not is_instance_valid(character):
		return
	if _upper < 0:
		_upper = skel.find_bone(UPPER)
		_lower = skel.find_bone(LOWER)
	var to_skel: Basis = skel.global_basis.orthonormalized().inverse() * character.global_basis.orthonormalized()
	_aim(skel, _upper, (to_skel * UPPER_DIR).normalized())
	_aim(skel, _lower, (to_skel * (LOWER_DIR_HIGH if high else LOWER_DIR)).normalized())


## Turns `bone` (in the skeleton's space) so it points along `dir` (a bone points along its own +Y), by `_amount`.
func _aim(skel: Skeleton3D, bone: int, dir: Vector3) -> void:
	var g: Transform3D = skel.get_bone_global_pose(bone)
	var now: Vector3 = g.basis.y.normalized()
	if now.is_zero_approx() or dir.is_zero_approx():
		return
	var turn := Quaternion(now, dir)
	turn = Quaternion.IDENTITY.slerp(turn, _amount)
	var want := Transform3D(Basis(turn) * g.basis.orthonormalized(), g.origin)
	var parent: int = skel.get_bone_parent(bone)
	var pg: Transform3D = skel.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
	var local: Basis = (pg.basis.orthonormalized().inverse() * want.basis).orthonormalized()
	skel.set_bone_pose_rotation(bone, local.get_rotation_quaternion())


## Rides on the hand but keeps the character's upright turn and its own size in the world (a bone's turn and the
## model's import scale would tilt and shrink it).
class HeldUpright extends Node3D:
	var character: Node3D
	var world_size: float = 1.0
	var offset: Vector3 = Vector3.ZERO

	func _process(_delta: float) -> void:
		if character == null or not is_instance_valid(character):
			return
		var turn: Basis = character.global_basis.orthonormalized()
		var k: float = world_size * character.global_basis.get_scale().x
		global_basis = turn.scaled(Vector3.ONE * k)
		var parent := get_parent() as Node3D
		if parent != null:
			global_position = parent.global_position + turn * (offset * character.global_basis.get_scale().x)
