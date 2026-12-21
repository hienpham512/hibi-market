class_name IslandView
extends Node3D
## D832: the island's places where they stand (IslandRules, data/island/places): each its ruin model until restored,
## its restored model after (the lighthouse: the ruin, then repaired, then lit as its three stages are done), and a
## little sign of its state (a hammer while it is being restored, a gold star when it can be finished). `hit(point)`
## tells which place a click is on.

## Where each place stands (x, z, yaw): the landing on the south shore, the village round the bay, the lighthouse on
## its hill.
## Polish-05 §1 (D1257): Hoshimi-jima's nine projects on the old places' spots; the Lantern Shrine is the lighthouse on
## its hill (stage 1 the stone tower, stage 2 the flame).
const SPOTS: Dictionary = {"port_beach": Vector3(0, 58, 0), "onsen": Vector3(-26, 30, 20), "fields": Vector3(-12, 36, 0),
	"sea_cave": Vector3(-52, -6, 90), "reef_pier": Vector3(34, 64, 0), "lodge": Vector3(6, 6, 0), "keeper_house": Vector3(20, -14, -20),
	"lantern_tower": Vector3(36, -36, 0), "lantern_flame": Vector3(36, -36, 0)}
const REACH: float = 4.5

var place: PlaceBase
var game: GameState
var _nodes: Dictionary = {}   # spot key -> [Node3D, model path]
## D834: the island's people living there: each restored place's own (its resident) by it, and the other islanders
## (FOLK) coming back one more for each place restored; each strolls round where they live.
const FOLK: Array[String] = ["i07_kai", "i08_tsuru", "i09_minato", "i10_kaede", "i11_rokuro", "i12_nami"]
var _people: Dictionary = {}  # cast id -> MarketCharacter
var _rng := RandomNumberGenerator.new()
var _stroll_t: float = 0.0
var town: IslandTownView  # (D1378: its shops, tourists and festivals)


## Which model a place shows now ("" none).
func _model_for(id: String) -> String:
	var d: IslandPlaceData = IslandRules.place(id)
	if d == null:
		return ""
	if id.begins_with("lantern"):
		if IslandRules.restored(game, "lantern_flame"):
			return "res://assets/models/world/island_lantern_shrine_lit.glb"
		if IslandRules.restored(game, "lantern_tower"):
			return "res://assets/models/world/island_lantern_shrine_tower.glb"
		return "res://assets/models/world/island_lantern_shrine_ruin.glb"
	if IslandRules.restored(game, id):
		return d.model
	return d.ruin_model


func _key(id: String) -> String:
	return "lighthouse" if id.begins_with("lantern") else id


func sync() -> void:
	if game == null or place == null:
		return
	if town == null:
		town = IslandTownView.new()
		town.name = "Town"
		town.place = place
		town.game = game
		add_child(town)
	town.sync()
	_sync_neglect()
	for id: String in SPOTS:
		var key: String = _key(id)
		if key == "lighthouse" and id != "lantern_tower":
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
		var at: Vector3 = SPOTS[id]
		var y: float = place.terrain.height(at.x, at.y) if place.terrain != null else 0.0
		if id == "reef_pier" or id == "port_beach":
			y = maxf(y, LookDev.WATER_LEVEL)  # (on the water)
		n.position = Vector3(at.x, y, at.y)
		n.rotation_degrees.y = at.z
		n.set_meta(&"tooltip", tr(IslandRules.place(id).display_name) if key != "lighthouse" else tr("The Lantern Shrine"))
		add_child(n)
		ToonMaterials.apply(n)  # (in the tree: its lamps' glow is placed in the world)
		_nodes[key] = [n, path]
	sync_people()


## D834: who lives on the island now: [cast id, where they stay].
func residents() -> Array:
	var out: Array = []
	var done: Array = game.island.get("restored", []) if game != null else []
	for id: Variant in done:
		var d: IslandPlaceData = IslandRules.place(String(id))
		if d != null and d.resident.begins_with("i") and SPOTS.has(String(id)):
			var at: Vector3 = SPOTS[String(id)]
			out.append([d.resident, Vector2(at.x, at.y)])
	for k: int in mini(done.size(), FOLK.size()):
		out.append([FOLK[k], Vector2(-1.0 + (k % 2) * 2.0, 33.0 + k * 2.5)])  # (D1377: on the main street)
	return out


## D1377 (the owner: "the task on the island is restore, make it live again"): the abandoned village: weeds through
## the flagstones, tall grass and storm debris in the streets, fewer with every project restored, gone when all are.
const NEGLECT: int = 70
const NEGLECT_MODELS: Array[String] = ["weed_clump_a", "grass_tall_a", "weed_clump_a", "farm_debris_a", "grass_tall_a",
	"beach_driftwood_a"]
var _neglect: Array[Node3D] = []


func _sync_neglect() -> void:
	if place == null or place.layout == null or game == null:
		return
	var done: int = (game.island.get("restored", []) as Array).size()
	var keep: int = ceili(NEGLECT * (1.0 - float(done) / maxf(1.0, float(IslandRules.places().size()))))
	if _neglect.is_empty() and keep > 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1377
		var streets: Array[Rect2] = place.layout.streets
		for k: int in NEGLECT:
			var r: Rect2 = streets[rng.randi_range(0, streets.size() - 1)] if not streets.is_empty() else Rect2(-20, -20, 40, 40)
			var x: float = rng.randf_range(r.position.x - 1.5, r.end.x + 1.5)
			var z: float = rng.randf_range(r.position.y - 1.5, r.end.y + 1.5)
			var path: String = "res://assets/models/world/%s.glb" % NEGLECT_MODELS[k % NEGLECT_MODELS.size()]
			if not ResourceLoader.exists(path):
				continue
			var n: Node3D = (load(path) as PackedScene).instantiate()
			n.position = Vector3(x, place.terrain.height(x, z) if place.terrain != null else 0.0, z)
			n.rotation_degrees.y = rng.randf_range(0.0, 360.0)
			n.scale = Vector3.ONE * rng.randf_range(0.8, 1.3)
			add_child(n)
			ToonMaterials.apply(n)
			_neglect.append(n)
	for k: int in _neglect.size():  # (the first ones go first: the same ones each time)
		if is_instance_valid(_neglect[k]):
			_neglect[k].visible = k >= _neglect.size() - keep


func sync_people() -> void:
	if place == null or game == null:
		return
	var want: Dictionary = {}
	for r: Array in residents():
		want[String(r[0])] = r[1]
	for id: Variant in _people.keys():
		if not want.has(id):
			if is_instance_valid(_people[id]):
				(_people[id] as Node).queue_free()
			_people.erase(id)
	for id: String in want:
		if _people.has(id) and is_instance_valid(_people[id]):
			continue
		var data := load("res://data/characters/%s.tres" % id) as CastCharacterData if ResourceLoader.exists("res://data/characters/%s.tres" % id) else null
		if data == null or data.model == null:
			continue
		var c := MarketCharacter.new()
		c.name = "Islander_%s" % id
		c.model_scene = data.model
		c.colour_texture = data.colour_texture
		c.lighting = place.lighting
		c.walk_speed = data.walk_speed_m_s
		c.pause_seconds = 6.0
		c.shown = MarketCharacter.Shown.DAY
		c.still_face = data.still_face
		c.shadow_size = 0.42 * data.height_m
		var home: Vector2 = want[id]
		var p := Vector2(home.x + _rng.randf_range(-3.0, 3.0), home.y + _rng.randf_range(2.0, 4.0))
		c.position = Vector3(p.x, place.terrain.height(p.x, p.y) if place.terrain != null else 0.0, p.y)
		c.set_meta(&"home", home)
		c.set_meta(&"tooltip", tr(data.display_name) + " · " + tr(data.role))
		add_child(c)
		_people[id] = c


func _process(delta: float) -> void:
	_stroll_t -= delta
	if _stroll_t > 0.0:
		return
	_stroll_t = 4.0
	for id: Variant in _people:  # (now and then one of them wanders a few steps round their home)
		var c := _people[id] as MarketCharacter
		if c == null or not is_instance_valid(c) or _rng.randf() > 0.35:
			continue
		var home: Vector2 = c.get_meta(&"home", Vector2.ZERO)
		var to := Vector2(home.x + _rng.randf_range(-5.0, 5.0), home.y + _rng.randf_range(1.5, 6.0))
		if place.terrain != null and place.terrain.height(to.x, to.y) < LookDev.WATER_LEVEL + 0.1:
			continue
		c.walk(PackedVector3Array([Vector3(to.x, 0.0, to.y)]))


## The place a click on the ground is on ("" none): the next one to restore, or the one being restored, at that spot.
func hit(point: Vector3) -> String:
	var th: String = town.hit(point) if town != null else ""
	if not th.is_empty():
		return th
	for id: String in SPOTS:
		var at: Vector3 = SPOTS[id]
		if Vector2(point.x - at.x, point.z - at.y).length() > REACH:
			continue
		if _key(id) != "lighthouse":
			return id
		for lid: String in ["lantern_tower", "lantern_flame"]:  # (its next stage)
			if not IslandRules.restored(game, lid):
				return lid
		return "lantern_flame"
	return ""


func node_of(id: String) -> Node3D:
	var have: Array = _nodes.get(_key(id), [])
	return have[0] as Node3D if not have.is_empty() and is_instance_valid(have[0]) else null
