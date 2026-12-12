class_name AnimalBoneTurns
extends SkeletonModifier3D
## Adds an AnimalFix's bone turns on top of whatever action the animal's AnimationPlayer is playing (after the
## animation has posed the skeleton, every frame). A child of the animal's Skeleton3D.

var fix: AnimalFix
var player: AnimationPlayer


## Puts one on the animal's skeleton (or finds the one already there); null if it has no skeleton.
static func attach(model: Node, the_fix: AnimalFix, the_player: AnimationPlayer) -> AnimalBoneTurns:
	var skel: Skeleton3D = model.find_children("*", "Skeleton3D", true, false).front() as Skeleton3D \
		if not model.find_children("*", "Skeleton3D", true, false).is_empty() else null
	if skel == null:
		return null
	var turns: AnimalBoneTurns = null
	for c: Node in skel.get_children():
		if c is AnimalBoneTurns:
			turns = c
	if turns == null:
		turns = AnimalBoneTurns.new()
		turns.name = "AnimalBoneTurns"
		skel.add_child(turns)
	turns.fix = the_fix
	turns.player = the_player
	return turns


func _process_modification_with_delta(_delta: float) -> void:
	var skel: Skeleton3D = get_skeleton()
	if skel == null or fix == null or fix.bone_turns.is_empty():
		return
	var action: String = String(player.current_animation) if player != null else ""
	for key: String in fix.bone_turns:
		var parts: PackedStringArray = key.split("/", true, 1)
		if parts.size() != 2 or (parts[0] != AnimalFix.ALL and parts[0] != action):
			continue
		var bone: int = skel.find_bone(parts[1])
		if bone < 0:
			continue
		var deg: Vector3 = fix.bone_turns[key]
		var add := Quaternion.from_euler(Vector3(deg_to_rad(deg.x), deg_to_rad(deg.y), deg_to_rad(deg.z)))
		skel.set_bone_pose_rotation(bone, skel.get_bone_pose_rotation(bone) * add)
