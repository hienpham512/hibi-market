class_name AnimalFix
extends Resource
## The owner's own tweaks to one animal or bug, made in the Animal Studio (src/features/lookdev/animal_studio.tscn) and
## used by the game wherever the animal lives (AnimalMotion): its size, how fast its actions play, and turns added to
## any of its bones during an action. Saved to data/animals/fixes/<model id>.tres. Content, not code.

const DIR: String = "res://data/animals/fixes/"
## Every action of an animal (the key a turn kept for every action uses).
const ALL: String = "*"

## How big it is, times its model's size.
@export_range(0.3, 3.0) var size: float = 1.0
## How fast its actions play, times their own pace.
@export_range(0.2, 3.0) var speed: float = 1.0
## "<action>/<bone>" -> the turn added to that bone while that action plays (X, Y, Z degrees); action "*": every action.
@export var bone_turns: Dictionary = {}

static var _cache: Dictionary = {}


## The model id of an animal's scene ("a02_cow" for res://assets/models/animals/a02_cow.glb).
static func id_of(model: Node) -> String:
	return model.scene_file_path.get_file().get_basename() if model != null else ""


## Its saved tweaks, or null (none made).
static func of(id: String) -> AnimalFix:
	if id.is_empty():
		return null
	if not _cache.has(id):
		var path: String = DIR + id + ".tres"
		_cache[id] = load(path) as AnimalFix if ResourceLoader.exists(path) else null
	return _cache[id] as AnimalFix


## Saves them (the Animal Studio); the game uses them from the next time the animal appears.
static func save(id: String, fix: AnimalFix) -> Error:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var err: Error = ResourceSaver.save(fix, DIR + id + ".tres")
	if err == OK:
		_cache[id] = fix
	return err


## The turn (degrees) on `bone` while `action` plays: its own action's, plus the one kept for every action.
func turn_for(action: String, bone: String) -> Vector3:
	return Vector3(bone_turns.get(action + "/" + bone, Vector3.ZERO)) + Vector3(bone_turns.get(ALL + "/" + bone, Vector3.ZERO))


func is_empty() -> bool:
	return is_equal_approx(size, 1.0) and is_equal_approx(speed, 1.0) and bone_turns.is_empty()
