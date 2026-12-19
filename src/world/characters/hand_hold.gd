class_name HandHold
extends SkeletonModifier3D
## D591 (the owner: "a one-hand holding pose for customers who have hands: they hold an umbrella, food or a drink while
## sitting, standing and walking"): over whatever action plays (walk, idle, sit), an arm is turned to hold something
## before the chest: the upper arm down at the side, the forearm forward. The held thing rides on the hand (a
## BoneAttachment3D), kept upright and at its own size in the world. A child of the character's Skeleton3D.
## D715 (the owner: "redraw the rig for every NPC with hands: both hands empty, the right holds what was bought; the
## right holding an umbrella, the left holds it; food and drink held in the hand; a sitting hold and an eating pose; the
## arms closer to the body while idle and sitting, natural"): one hold a hand ("r" or "l", mirrored); `eating` brings
## the forearm up to the mouth and down again; an empty arm, the character standing or sitting still, rests closer in
## by the body. Characters without arm and hand bones (some tsukumo, animals) hold nothing this way: of() is null.

## Where the arm points, in the character's own space (+Z ahead, its right is -X): the upper arm down and a little
## forward, the forearm ahead and a little up; for an umbrella the forearm more up (the grip at the chest); eating, the
## forearm up toward the mouth. For the left hand the X is mirrored.
const UPPER_DIR: Vector3 = Vector3(-0.18, -0.92, 0.34)
const LOWER_DIR: Vector3 = Vector3(0.12, 0.22, 1.0)
const LOWER_DIR_HIGH: Vector3 = Vector3(0.05, 0.75, 0.7)
const LOWER_DIR_MOUTH: Vector3 = Vector3(0.25, 0.55, 0.8)  # (to the chin: short chibi arms; never over the head)
## The empty arm at rest: down by the body, a little out and a little forward.
const REST_DIR: Vector3 = Vector3(-0.14, -0.98, 0.08)
const REST_AMOUNT: float = 0.5
## How fast the arm goes up to hold and back down (0..1 per second).
const BLEND_SPEED: float = 4.0
const EAT_PERIOD: float = 2.4

var character: Node3D
var side: String = "r"
var high: bool = false  # (an umbrella: the forearm up)
var eating: bool = false
var _amount: float = 0.0
var _want: float = 0.0
var _rest: float = 0.0
var _t: float = 0.0
var _upper: int = -1
var _lower: int = -1


## The hold of `character`'s model for one hand (made the first time); null without that arm and hand.
static func of(character: Node3D, model: Node3D, hand: String = "r") -> HandHold:
	if model == null:
		return null
	var skels: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return null
	var skel := skels[0] as Skeleton3D
	if skel.find_bone("upperarm." + hand) < 0 or skel.find_bone("lowerarm." + hand) < 0 or skel.find_bone("hand." + hand) < 0:
		return null
	for c: Node in skel.get_children():
		if c is HandHold and (c as HandHold).side == hand:
			return c as HandHold
	var h := HandHold.new()
	h.name = "HandHold_" + hand
	h.character = character
	h.side = hand
	skel.add_child(h)
	return h


## Both hands' holds, made for a character as its model is built (so its arms rest naturally even holding nothing).
static func setup(character: Node3D, model: Node3D) -> void:
	of(character, model, "r")
	of(character, model, "l")


func _mirror(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, v.z) if side == "l" else v


## Puts `thing` in this hand (what was there goes): `world_size` its scale in the world, `offset` from the hand in the
## character's space (metres, before the world's scale).
func hold(thing: Node3D, world_size: float = 1.0, offset: Vector3 = Vector3.ZERO, arm_high: bool = false) -> void:
	release()
	var skel: Skeleton3D = get_skeleton()
	if skel == null:
		return
	var at := BoneAttachment3D.new()
	at.name = "HeldBy_" + side
	at.bone_name = "hand." + side
	skel.add_child(at)
	var keep := HeldUpright.new()
	keep.name = "Held"
	keep.character = character
	keep.world_size = world_size
	keep.offset = _mirror(offset)
	at.add_child(keep)
	keep.add_child(thing)
	high = arm_high
	eating = false
	_want = 1.0


## The hand empty again (the arm comes down).
func release() -> void:
	var skel: Skeleton3D = get_skeleton()
	if skel != null:
		var old: Node = skel.get_node_or_null("HeldBy_" + side)
		if old != null:
			skel.remove_child(old)
			old.queue_free()
	_want = 0.0
	eating = false


## What the hand holds now (null: nothing).
func held() -> Node3D:
	var skel: Skeleton3D = get_skeleton()
	var at: Node = skel.get_node_or_null("HeldBy_%s/Held" % side) if skel != null else null
	return at.get_child(0) as Node3D if at != null and at.get_child_count() > 0 else null


func _process_modification_with_delta(delta: float) -> void:
	_t += delta
	_amount = move_toward(_amount, _want, delta * BLEND_SPEED)
	var still: bool = character != null and is_instance_valid(character) and not bool(character.get("_moving_now"))
	_rest = move_toward(_rest, REST_AMOUNT if still and _want <= 0.0 else 0.0, delta * 2.0)
	var skel: Skeleton3D = get_skeleton()
	if skel == null or character == null or not is_instance_valid(character):
		return
	if bool(character.get("_in_water")) and StringName(character.get("state")) == &"swim":
		return  # (D1228: swimming, the arms are the stroke's: no hold, no resting pose over them)
	if _upper < 0:
		_upper = skel.find_bone("upperarm." + side)
		_lower = skel.find_bone("lowerarm." + side)
	var to_skel: Basis = skel.global_basis.orthonormalized().inverse() * character.global_basis.orthonormalized()
	if _amount > 0.001:
		var lower: Vector3 = LOWER_DIR_HIGH if high else LOWER_DIR
		if eating:  # (up to the mouth and down, again and again)
			var k: float = maxf(0.0, sin(_t * TAU / EAT_PERIOD)) ** 2
			lower = LOWER_DIR.lerp(LOWER_DIR_MOUTH, k * 0.7)
		_aim(skel, _upper, (to_skel * _mirror(UPPER_DIR)).normalized(), _amount)
		_aim(skel, _lower, (to_skel * _mirror(lower)).normalized(), _amount)
	elif _rest > 0.001:  # (an empty arm, still: closer in by the body)
		_aim(skel, _upper, (to_skel * _mirror(REST_DIR)).normalized(), _rest)


## Turns `bone` (in the skeleton's space) so it points along `dir` (a bone points along its own +Y), by `amount`.
func _aim(skel: Skeleton3D, bone: int, dir: Vector3, amount: float) -> void:
	var g: Transform3D = skel.get_bone_global_pose(bone)
	var now: Vector3 = g.basis.y.normalized()
	if now.is_zero_approx() or dir.is_zero_approx():
		return
	var turn := Quaternion(now, dir)
	turn = Quaternion.IDENTITY.slerp(turn, amount)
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
