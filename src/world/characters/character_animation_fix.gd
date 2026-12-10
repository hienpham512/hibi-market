class_name CharacterAnimationFix
extends Resource
## D196: the owner's animation fixes for one cast character, made in the Character Studio and saved to
## data/characters/animation_fixes/<id>.tres (CharacterFixes applies them).
##
## clips: { clip name: { "speed": float (1 = as made), "bones": { bone name: {
##     "offset": Vector3 (degrees about the bone's own X, Y, Z, added at every moment),
##     "amount": float (how much of its own motion it keeps: 0 still, 1 as made, 2 twice as much) } } } }

@export var id: StringName
@export var clips: Dictionary = {}


## One clip's speed (1 when not fixed).
func speed(clip: String) -> float:
	return float(clips.get(clip, {}).get("speed", 1.0))


func bone(clip: String, bone_name: String) -> Dictionary:
	return clips.get(clip, {}).get("bones", {}).get(bone_name, {})


func set_speed(clip: String, value: float) -> void:
	var c: Dictionary = clips.get(clip, {})
	c["speed"] = value
	clips[clip] = c


func set_bone(clip: String, bone_name: String, offset: Vector3, amount: float) -> void:
	var c: Dictionary = clips.get(clip, {})
	var bones: Dictionary = c.get("bones", {})
	if offset.is_zero_approx() and is_equal_approx(amount, 1.0):
		bones.erase(bone_name)
	else:
		bones[bone_name] = {"offset": offset, "amount": amount}
	c["bones"] = bones
	clips[clip] = c
