class_name CharacterFixes
extends RefCounted
## D196: the owner's own fixes to a cast character, made in the Character Studio (tools/studio) and used by every
## MarketCharacter that shows that character:
##   - its face: assets/models/characters/<id>/face_<id>.png (the painted layered atlas, face_layers.gdshader), used
##     instead of the copy embedded in the model, so a repainted face shows without rebuilding the model;
##   - its animation fixes: data/characters/animation_fixes/<id>.tres (CharacterAnimationFix), applied on top of the
##     model's own clips: per clip a speed, and per bone a rotation offset and how much of its own motion it keeps.
## The rig itself is fixed in Blender (tools/blender/rerig_character.py) from the joints the owner places.

const MODELS: String = "res://assets/models/characters/"
const ANIMATION_FIXES: String = "res://data/characters/animation_fixes/"
const ORIGINAL: StringName = &"hibi_original"


## A cast model's id from its scene's path (…/characters/<id>/char_<kind>_<id>.glb), "" for any other scene.
## D1072 (the owner: "fix Ishida: he became tiny?"): a model made shorter than its class (Ishida: 0.92 m drawn where his
## class's adults are 1.04-1.10) drawn this much bigger, wherever it appears.
## D1081: Ishida's was no size but a broken rig (fixed by his model); the table stays for a model really made small.
const SIZE_FIX: Dictionary = {}


static func size_fix(scene: PackedScene) -> float:
	return float(SIZE_FIX.get(id_of(scene), 1.0)) if scene != null else 1.0


static func id_of(scene: PackedScene) -> String:
	if scene == null or not scene.resource_path.begins_with(MODELS):
		return ""
	return scene.resource_path.trim_prefix(MODELS).get_slice("/", 0)


static func face_path(id: String) -> String:
	return MODELS + id + "/face_" + id + ".png"


static func animation_fix_path(id: String) -> String:
	return ANIMATION_FIXES + id + ".tres"


## Its painted face atlas, null when it has none.
static func face(id: String) -> Texture2D:
	var path: String = face_path(id)
	return load(path) as Texture2D if not id.is_empty() and ResourceLoader.exists(path) else null


static func animation_fix(id: String) -> CharacterAnimationFix:
	var path: String = animation_fix_path(id)
	return load(path) as CharacterAnimationFix if not id.is_empty() and ResourceLoader.exists(path) else null


## Sets the model's clips to its own motion with the fix on top. The clips are shared by every copy of the model,
## so each keeps its untouched motion (meta ORIGINAL) and is rebuilt from it: applying again never adds up.
static func apply_animation_fix(player: AnimationPlayer, skeleton: Skeleton3D, fix: CharacterAnimationFix) -> void:
	if player == null:
		return
	for clip_name: StringName in player.get_animation_list():
		var clip: Animation = player.get_animation(clip_name)
		var original: Animation = clip.get_meta(ORIGINAL) if clip.has_meta(ORIGINAL) else null
		var wanted: Dictionary = fix.clips.get(String(clip_name), {}) if fix != null else {}
		if original == null:
			if wanted.is_empty():
				continue
			original = clip.duplicate(true)
			clip.set_meta(ORIGINAL, original)
		_rebuild(clip, original, wanted, skeleton)


static func _rebuild(clip: Animation, original: Animation, wanted: Dictionary, skeleton: Skeleton3D) -> void:
	var speed: float = clampf(float(wanted.get("speed", 1.0)), 0.1, 4.0)
	var bones: Dictionary = wanted.get("bones", {})
	clip.length = original.length / speed
	for track: int in original.get_track_count():
		var path: NodePath = original.track_get_path(track)
		var bone_name: String = String(path.get_concatenated_subnames())
		var bone_fix: Dictionary = bones.get(bone_name, {})
		var amount: float = float(bone_fix.get("amount", 1.0))
		var offset: Vector3 = bone_fix.get("offset", Vector3.ZERO)
		var bone: int = skeleton.find_bone(bone_name) if skeleton != null else -1
		var rest: Transform3D = skeleton.get_bone_rest(bone) if bone >= 0 else Transform3D()
		var type: Animation.TrackType = original.track_get_type(track)
		# (the same track in the clip: same index, same keys; only times and values change)
		for key: int in original.track_get_key_count(track):
			var time: float = original.track_get_key_time(track, key) / speed
			var value: Variant = original.track_get_key_value(track, key)
			if type == Animation.TYPE_ROTATION_3D and not bone_fix.is_empty():  # (rest: the identity without a skeleton)
				value = _rotation(value, rest.basis.get_rotation_quaternion(), amount, offset)
			elif type == Animation.TYPE_POSITION_3D and bone >= 0 and bone_fix.has("amount"):
				value = rest.origin + ((value as Vector3) - rest.origin) * amount
			clip.track_set_key_time(track, key, time)
			clip.track_set_key_value(track, key, value)


## Its own turn away from the rest pose scaled by `amount`, then the offset (degrees, about its own axes).
static func _rotation(q: Quaternion, rest: Quaternion, amount: float, offset: Vector3) -> Quaternion:
	var away: Quaternion = rest.inverse() * q
	var angle: float = away.get_angle()
	if angle > 0.0001 and not is_equal_approx(amount, 1.0):
		away = Quaternion(away.get_axis().normalized(), angle * amount)
	var turn := Quaternion.from_euler(Vector3(deg_to_rad(offset.x), deg_to_rad(offset.y), deg_to_rad(offset.z)))
	return (rest * away * turn).normalized()
