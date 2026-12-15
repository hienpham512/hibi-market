class_name IslandView
extends Node3D
## D832: the island's places where they stand (IslandRules, data/island/places): each its ruin model until restored,
## its restored model after (the lighthouse: the ruin, then repaired, then lit as its three stages are done), and a
## little sign of its state (a hammer while it is being restored, a gold star when it can be finished). `hit(point)`
## tells which place a click is on.

## Where each place stands (x, z, yaw): the landing on the south shore, the village round the bay, the lighthouse on
## its hill.
const SPOTS: Dictionary = {"landing": Vector3(0, 58, 0), "salt_house": Vector3(-26, 30, 20), "drying_racks": Vector3(-12, 36, 0),
	"islet_shrine": Vector3(-52, -6, 90), "pearl_beds": Vector3(34, 64, 0), "kitchen": Vector3(6, 6, 0), "keeper_house": Vector3(20, -14, -20),
	"lighthouse_stair": Vector3(36, -36, 0), "lighthouse_room": Vector3(36, -36, 0), "lighthouse_lamp": Vector3(36, -36, 0)}
const REACH: float = 4.5

var place: PlaceBase
var game: GameState
var _nodes: Dictionary = {}   # spot key -> [Node3D, model path]


## Which model a place shows now ("" none).
func _model_for(id: String) -> String:
	var d: IslandPlaceData = IslandRules.place(id)
	if d == null:
		return ""
	if id.begins_with("lighthouse"):
		if IslandRules.restored(game, "lighthouse_lamp"):
			return "res://assets/models/world/island_lighthouse_lit.glb"
		if IslandRules.restored(game, "lighthouse_stair"):
			return "res://assets/models/world/island_lighthouse_repaired.glb"
		return "res://assets/models/world/island_lighthouse_ruin.glb"
	if IslandRules.restored(game, id):
		return d.model
	return d.ruin_model


func _key(id: String) -> String:
	return "lighthouse" if id.begins_with("lighthouse") else id


func sync() -> void:
	if game == null or place == null:
		return
	for id: String in SPOTS:
		var key: String = _key(id)
		if key == "lighthouse" and id != "lighthouse_stair":
			continue
		var path: String = _model_for(id)
		var have: Array = _nodes.get(key, [])
		if not have.is_empty() and String(have[1]) == path:
			continue
		if not have.is_empty() and is_instance_valid(have[0]):
			(have[0] as Node3D).queue_free()
		_nodes.erase(key)
		if path.is_empty() or not ResourceLoader.exists(path):
			continue
		var scene := load(path) as PackedScene
		var n: Node3D = scene.instantiate()
		ToonMaterials.apply(n)
		var at: Vector3 = SPOTS[id]
		var y: float = place.terrain.height(at.x, at.y) if place.terrain != null else 0.0
		if id == "pearl_beds" or id == "landing":
			y = maxf(y, LookDev.WATER_LEVEL)  # (on the water)
		n.position = Vector3(at.x, y, at.y)
		n.rotation_degrees.y = at.z
		n.set_meta(&"tooltip", tr(IslandRules.place(id).display_name) if key != "lighthouse" else tr("The lighthouse"))
		add_child(n)
		_nodes[key] = [n, path]


## The place a click on the ground is on ("" none): the next one to restore, or the one being restored, at that spot.
func hit(point: Vector3) -> String:
	for id: String in SPOTS:
		var at: Vector3 = SPOTS[id]
		if Vector2(point.x - at.x, point.z - at.y).length() > REACH:
			continue
		if _key(id) != "lighthouse":
			return id
		for lid: String in ["lighthouse_stair", "lighthouse_room", "lighthouse_lamp"]:  # (its next stage)
			if not IslandRules.restored(game, lid):
				return lid
		return "lighthouse_lamp"
	return ""


func node_of(id: String) -> Node3D:
	var have: Array = _nodes.get(_key(id), [])
	return have[0] as Node3D if not have.is_empty() and is_instance_valid(have[0]) else null
