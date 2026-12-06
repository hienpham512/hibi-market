class_name ChibiProportions
extends SkeletonModifier3D
## Placeholder chibi proportions (docs/asset-pipeline.md 4): after the
## animation, scales the head up and the legs down, and lowers the hips by
## what the legs lost so the feet stay on the ground. Only for the CC0
## placeholders, whose proportions are realistic; final characters are made
## chibi and need none of this.

@export var head_bone: StringName = &"Head"
@export var head_scale: float = 1.0
## The top bone of each leg (thighs).
@export var leg_bones: PackedStringArray = PackedStringArray()
@export var leg_scale: float = 1.0
## The bone the legs hang from (lowered with them).
@export var hips_bone: StringName = &""


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null:
		return
	var head: int = skeleton.find_bone(head_bone)
	if head >= 0:
		skeleton.set_bone_pose_scale(head, Vector3.ONE * head_scale)
	if is_equal_approx(leg_scale, 1.0) or leg_bones.is_empty():
		return
	var leg_length: float = 0.0
	for leg_name: String in leg_bones:
		var leg: int = skeleton.find_bone(leg_name)
		if leg < 0:
			continue
		skeleton.set_bone_pose_scale(leg, Vector3.ONE * leg_scale)
		leg_length = maxf(leg_length, skeleton.get_bone_global_rest(leg).origin.y)
	var hips: int = skeleton.find_bone(hips_bone)
	if hips < 0:
		return
	var parent: int = skeleton.get_bone_parent(hips)
	var down := Vector3(0.0, -leg_length * (1.0 - leg_scale), 0.0)  # in the skeleton's space
	if parent >= 0:
		down = skeleton.get_bone_global_pose(parent).basis.inverse() * down
	skeleton.set_bone_pose_position(hips, skeleton.get_bone_pose_position(hips) + down)
