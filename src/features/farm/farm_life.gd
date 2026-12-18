class_name FarmLife
extends Node
## The farm's ambient life (not gameplay): each farm hand keeps to their own round (cast.md roles), walking from spot
## to spot on the layout and working at each a while; the watering-can helper hops between the fields; the farm cat
## and dog wander the yard. The hands are out by day (Shown.DAY); the animals stay.

const WORK_SECONDS: Vector2 = Vector2(4.0, 8.0)
const NEAR: float = 0.12
## id -> what their round visits: "fields", "paddies", "trees", "workshops", "yard", "debris".
const ROUNDS: Dictionary = {
	&"f01_hiro": "fields", &"f02_ume": "paddies", &"f03_kazu": "trees", &"f04_nana": "yard", &"f05_tama": "workshops",
	&"f06_iwao": "debris", &"h07_wateringcan": "fields", &"a04_cat": "yard", &"a03_shiba": "yard",
}
const CHARACTERS: String = "res://data/characters"

var farm: FarmBase
var rng := RandomNumberGenerator.new()
## character -> {spots: Array[Dictionary], at, wait, working}
var rounds: Dictionary = {}


func _ready() -> void:
	rng.seed = 21
	for id: StringName in ROUNDS:
		if ResourceLoader.exists(STAFF.path_join(String(id) + ".tres")):
			continue  # (polish-02 #29: a hireable hand is on the farm only once hired, doing real work: refresh_staff)
		var data := load(CHARACTERS.path_join(String(id) + ".tres")) as CastCharacterData
		if data == null or data.model == null:
			continue
		var spots: Array[Dictionary] = spots_for(ROUNDS[id])
		if spots.is_empty():
			continue
		var c := MarketCharacter.new()
		c.name = String(id)
		c.model_scene = data.model
		c.colour_texture = data.colour_texture  # (D834)
		c.lighting = farm.lighting
		c.walk_speed = data.walk_speed_m_s * (0.8 if String(id).begins_with("a") else 1.0)
		if String(id).begins_with("a"):
			c.pace = 1.0  # (D402: animals keep their own pace)
		c.pause_seconds = 0.0
		c.still_face = data.still_face
		c.shadow_size = 0.42 * data.height_m
		c.shown = MarketCharacter.Shown.ALWAYS if String(id).begins_with("a") else MarketCharacter.Shown.DAY
		var start: int = rng.randi() % spots.size()
		c.position = (spots[start].go as Vector3) + Vector3(rng.randf_range(-0.3, 0.3), 0, 0.3)
		farm.add_child(c)
		if not data.effects.is_empty():
			c.add_child(SpiritEffects.from_data(data))
		rounds[c] = {"spots": spots, "at": start, "wait": rng.randf_range(0.5, 3.0), "working": true}
		c.face_point = spots[start].face
		c.play_action(spots[start].act)
	BuildBudget.defer(refresh_animals)  # (D462: after the whole build while loading)
	BuildBudget.defer(refresh_pets)
	BuildBudget.defer(refresh_staff)


# --- polish-02 #29: hired helpers, seen doing their real work -------------------------------------------------------------
# The owner: "a hired farm helper walks to the plots/pens and does the work with animations, matching the actual progress
# (no invisible progress)". A hired helper or tsukumogami with a farm job stands about the yard; GamePlay sends them to
# the field, tree, pen or workshop the rules will act on (send), waits for them to arrive and work a moment, then asks
# the rules, then lets them go (release).

const STAFF: String = "res://data/staff"
var helpers: Dictionary = {}  # staff id -> MarketCharacter
const DIRECT: float = 12.0  # (closer than this, a helper walks straight to the work, not round by the paths)


static func farm_job(job: String) -> bool:
	return job in ["fields", "orchard", "animals", "fishing", "factories", "orders"] or job.begins_with("workshop:")


## Brings in who was hired for the farm, and sends away who was let go or moved off it.
func refresh_staff() -> void:
	if farm == null or farm.game == null:
		return
	for id: Variant in helpers.keys():
		var c: MarketCharacter = helpers[id]
		var s: Dictionary = farm.game.staff.get(String(id), {})
		if s.is_empty() or not farm_job(String(s.get("job", ""))):
			rounds.erase(c)
			helpers.erase(id)
			if is_instance_valid(c):
				c.queue_free()
	for id: Variant in farm.game.staff:
		if helpers.has(String(id)) or not farm_job(String((farm.game.staff[id] as Dictionary).get("job", ""))):
			continue
		var path: String = CHARACTERS.path_join(GameState.staff_base(String(id)) + ".tres")  # (D406: "<id>#2": the same one)
		var data := load(path) as CastCharacterData if ResourceLoader.exists(path) else null
		if data == null or data.model == null:
			continue
		var spots: Array[Dictionary] = spots_for("yard")
		if spots.is_empty():
			continue
		var c := MarketCharacter.new()
		c.name = String(id)
		c.model_scene = data.model
		c.colour_texture = data.colour_texture  # (D834)
		c.lighting = farm.lighting
		c.walk_speed = data.walk_speed_m_s
		c.pace = GamePlay.HELPER_PACE  # (D402, D404, D446: a farm helper walks 2.5 times their own pace)
		c.pause_seconds = 0.0
		c.still_face = data.still_face
		var k: float = size_of(farm.game.staff_type(String(id)) as StaffData)
		c.shadow_size = 0.42 * data.height_m * k
		# (D527: the day staff by day, the night spirits by night, the tsukumogami always: they come and go with their shift)
		var shift: String = (farm.game.staff_type(String(id)) as StaffData).shift if farm.game.staff_type(String(id)) != null else "all"
		c.shown = MarketCharacter.Shown.DAY if shift == "day" else (MarketCharacter.Shown.NIGHT if shift == "night" else MarketCharacter.Shown.ALWAYS)
		if shift == "night":  # (D531, the owner: "the night helpers float instead of on the floor"; "2.5x bigger")
			c.float_height = NIGHT_FLOAT
			c.model_scale = k  # (D538: the model, not the node, which the world scale resets; the name tag stays its size)
			c.spirit_motion = true
		c.position = (spots[0].go as Vector3)
		farm.add_child(c)
		if not data.effects.is_empty():
			c.add_child(SpiritEffects.from_data(data))
		# (D714, the owner: "at night the helpers' name tags aren't over them": the plate already follows the float (its
		# model's height), so only the bigger model is added, not the float again)
		var tall: float = data.height_m * k if _night_shift(String(id)) else data.height_m  # (D538)
		var plate: RarityPlate = GameState.staff_plate(farm.game, String(id), tall)  # (D423: their name over them)
		if plate != null:
			c.add_child(plate)
		rounds[c] = {"spots": spots, "at": 0, "wait": rng.randf_range(0.5, 3.0), "working": true}
		helpers[String(id)] = c


## Sends a helper to stand at `go` facing `face`; false when they aren't on the farm.
func send(id: String, go: Vector3, face: Vector3) -> bool:
	var c: MarketCharacter = helpers.get(id) as MarketCharacter
	if c == null or not is_instance_valid(c) or not rounds.has(c):
		return false
	var r: Dictionary = rounds[c]
	c.stop_action()
	c.face_point = Vector3.INF
	var straight: bool = Vector2(go.x - c.position.x, go.z - c.position.z).length() < DIRECT \
		and not farm.crosses_water(Vector2(c.position.x, c.position.z), Vector2(go.x, go.z))
	var way: PackedVector3Array = PackedVector3Array([go]) if straight else _route(c.position, go)  # (near: straight there)
	if way.is_empty():
		return false  # (D438: no dry way there: they don't wade across; the work is done from where they are)
	r["job"] = {"go": way[way.size() - 1], "face": face}  # (where the way ends: never across water, D252)
	r["arrived"] = false
	c.walk(way)
	return true


## Has the helper reached their work (and begun it)?
func arrived(id: String) -> bool:
	var c: MarketCharacter = helpers.get(id) as MarketCharacter
	return c != null and rounds.has(c) and bool((rounds[c] as Dictionary).get("arrived", false))


## The work is done: back to the yard after a short rest.
func release(id: String) -> void:
	var c: MarketCharacter = helpers.get(id) as MarketCharacter
	if c == null or not rounds.has(c):
		return
	var r: Dictionary = rounds[c]
	r.erase("job")
	r.erase("arrived")
	r.working = true
	r.wait = rng.randf_range(1.5, 3.5)


## The way to a spot along the farm's paths (never across the stream or through a building), then to the spot.
## D252 (the owner: "NPCs walk on water at the farm"): links over water with no bridge are skipped, and a last leg
## that would cross water ends at the path instead.
func _route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var last := Vector2(from.x, from.z)
	if farm.layout != null and not farm.layout.walk_points.is_empty():
		for p: Vector2 in farm.layout.path(Vector2(from.x, from.z), Vector2(to.x, to.z), _wet_link):
			if not farm.crosses_water(last, p):
				out.append(Vector3(p.x, 0, p.y))
				last = p
	elif farm.crosses_water(last, Vector2(to.x, to.z)):
		return out
	if out.size() > 0 and Vector2(out[-1].x, out[-1].z).is_equal_approx(Vector2(to.x, to.z)):
		return out
	if not farm.crosses_water(last, Vector2(to.x, to.z)):
		out.append(to)
	return out


var _wet_links: Dictionary = {}  # (a * n + b) -> crosses water (cached; the farm's water doesn't move)


func _wet_link(a: int, b: int) -> bool:
	var pts: PackedVector2Array = farm.layout.walk_points
	var key: int = mini(a, b) * pts.size() + maxi(a, b)
	if not _wet_links.has(key):
		_wet_links[key] = farm.crosses_water(pts[a], pts[b])
	return bool(_wet_links[key])


## The animals in their pens (once the coop or the barn is built): chickens peck about, cows graze.
const PENS: Dictionary = {"chicken_coop": [&"a01_chicken", 3, Rect2(20.5, -12.5, 3.0, 2.0)],  # (D214: the snug pens)
	"cow_barn": [&"a02_cow", 2, Rect2(22.7, 6.0, 4.6, 2.0)],
	# polish-04 #22: the new pens' animals live too (polish-03 had them as part of the pen's model)
	"duck_house": [&"a05_duck", 3, Rect2(0, 0, 3, 2)], "goat_shed": [&"a07_goat", 2, Rect2(0, 0, 3, 2)],
	"sheep_fold": [&"a08_sheep", 2, Rect2(0, 0, 3, 2)], "rabbit_hutch": [&"a09_rabbit", 3, Rect2(0, 0, 2, 1.5)]}
var _penned: Dictionary = {}  # building id -> [characters]


## The penned animals, one on the farm for each in the game (D97: more are bought, one at a time).
func refresh_animals() -> void:
	if farm.game == null:
		return
	for id: String in PENS:
		if not farm.game.farm_built.has(id):
			continue
		var want: int = MarketRules.pen(farm.game, id).size()
		var group: Array = _penned.get(id, [])
		if group.size() >= want:
			continue
		var spec: Array = PENS[id]
		var data := load(CHARACTERS.path_join(String(spec[0]) + ".tres")) as CastCharacterData
		if data == null or data.model == null:
			continue
		var area: Rect2 = spec[2]
		var pen_model: Node3D = farm.building_nodes.get(StringName(id)) as Node3D
		if pen_model != null and is_instance_valid(pen_model):  # (polish-04 #16: inside the pen's own fence, wherever it stands)
			area = PenFence.world_yard(pen_model, id)
		for i: int in range(group.size(), want):
			var c := MarketCharacter.new()
			c.name = "%s_%d" % [spec[0], i]
			c.model_scene = data.model
			c.colour_texture = data.colour_texture  # (D834)
			c.lighting = farm.lighting
			c.walk_speed = data.walk_speed_m_s * 0.6
			c.pause_seconds = 0.0
			c.still_face = data.still_face
			c.shadow_size = 0.42 * data.height_m
			c.shown = MarketCharacter.Shown.ALWAYS
			# D1026 (the owner: "the animals of a fenced pen must stay inside its fence"): their spots kept a body's
			# width in from the fence, and the area they may be pushed in (Crowd keeps them in it)
			var inner: Rect2 = area.grow(-clampf(c.shadow_size * 0.6, 0.25, 1.2))
			if inner.size.x <= 0.1 or inner.size.y <= 0.1:
				inner = area
			c.set_meta(&"keep_in", inner)
			var spots: Array[Dictionary] = []
			var pond: Node3D = pen_model.find_child("PondArea", true, false) as Node3D if pen_model != null and is_instance_valid(pen_model) else null
			if id == "duck_house" and pond != null:  # (D466: the ducks swim about their pond: their spots on its water)
				# D477 (the owner: "the ducks either swim, or walk when they are not in the pond"): four spots on the
				# water, three on the yard's grass; over the pond they swim, out of it they walk (_duck_afloat)
				var surface: float = farm.to_local(pond.global_position).y
				c.set_meta(&"pond", pond)
				c.set_meta(&"pond_y", surface)
				for j: int in 4:
					var a: float = rng.randf() * TAU
					var r: float = sqrt(rng.randf()) * 0.8
					var at: Vector3 = farm.to_local(pond.global_transform * Vector3(cos(a) * r, 0.0, sin(a) * r))
					at.y = surface
					spots.append({"go": at, "face": at + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)), "act": &"idle", "pen": true})
				var tries: int = 0
				while spots.size() < 7 and tries < 60:
					tries += 1
					var at := Vector3(rng.randf_range(inner.position.x, inner.end.x), 0, rng.randf_range(inner.position.y, inner.end.y))
					if _in_pond(pond, farm.to_global(at), 1.25):
						continue
					spots.append({"go": at, "face": at + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)), "act": &"idle", "pen": true})
				if rng.randf() < 0.5:  # (some start on the grass)
					spots.push_front(spots.pop_back())
			else:
				for j: int in 6:
					var at := Vector3(rng.randf_range(inner.position.x, inner.end.x), 0, rng.randf_range(inner.position.y, inner.end.y))
					spots.append({"go": at, "face": at + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)), "act": &"idle", "pen": true})
			c.position = spots[0].go
			farm.add_child(c)
			rounds[c] = {"spots": spots, "at": 0, "wait": rng.randf_range(0.5, 4.0), "working": true}
			group.append(c)
		_penned[id] = group


## The farm's cat or dog nearest a ground point (within `reach`): its id, or "".
func pet_at(point: Vector3, reach: float = 1.0) -> String:
	for c: Variant in rounds:
		var ch := c as Node3D
		if ch == null or not MarketRules.PETS.has(String(ch.name)):
			continue
		if Vector2(ch.position.x - point.x, ch.position.z - point.z).length() < reach:
			return String(ch.name)
	return ""


func pet_node(id: String) -> MarketCharacter:
	for c: Variant in rounds:
		if c is MarketCharacter and String((c as Node).name) == id:
			return c as MarketCharacter
	return null


# --- D513 (the owner: "kept, they are like pets running around the farm"): the animals caught in the woods and on the
# mountain and kept, roaming the yard, each its own model and motion.

const PET_SCALE: float = 1.8
const NIGHT_FLOAT: float = 0.35  # (D531: how high the night's tsukumo float)
const NIGHT_SCALE: float = 2.5  # (D531, the owner: "the night helpers are too small: 2.5x")


## D554: how big a staff member is drawn: their own size, else their shift's.
static func size_of(sd: StaffData) -> float:
	if sd != null and sd.size > 0.0:
		return sd.size
	return NIGHT_SCALE if sd != null and sd.shift == "night" else 1.0


func _night_shift(id: String) -> bool:
	var sd: StaffData = farm.game.staff_type(id) as StaffData
	return sd != null and sd.shift == "night"
const PET_ROAM: float = 5.0
var wild: Dictionary = {}  # pet id ("wild_<n>") -> Node3D


func refresh_pets() -> void:
	if farm == null or farm.game == null:
		return
	for id: Variant in wild.keys():
		if not farm.game.pets.has(String(id)):
			(wild[id] as Node3D).queue_free()
			wild.erase(id)
	var spots: Array[Dictionary] = spots_for("yard")
	for id: Variant in farm.game.pets:
		if not String(id).begins_with("wild_") or wild.has(id):
			continue
		var kind: String = String((farm.game.pets[id] as Dictionary).get("kind", ""))
		var model: String = ""
		for f: ForestFindData in MarketRules.all_finds():
			if String(f.id) == kind:
				model = f.model
		var scene := load(model) as PackedScene if not model.is_empty() else null
		if scene == null:
			continue
		var holder := Node3D.new()
		holder.name = String(id)
		var body := scene.instantiate() as Node3D
		holder.add_child(body)
		holder.scale = Vector3.ONE * PET_SCALE
		var at: Vector3 = (spots[rng.randi() % spots.size()].go as Vector3) if not spots.is_empty() else Vector3.ZERO
		holder.position = at + Vector3(rng.randf_range(-2.0, 2.0), 0, rng.randf_range(-2.0, 2.0))
		if farm.terrain != null:
			holder.position.y = farm.terrain.height(holder.position.x, holder.position.z)
		farm.add_child(holder)
		ToonMaterials.apply(holder)
		var motion := AnimalMotion.new()
		motion.name = "AnimalMotion"
		motion.setup(body)
		motion.roam = PET_ROAM
		motion.walk_speed = 0.6
		var terrain: WorldTerrain = farm.terrain
		motion.ground = func(x: float, z: float) -> float: return terrain.height(x, z) if terrain != null else 0.0
		holder.add_child(motion)
		wild[id] = holder


## A pen's animal (its index in the game's list), or null.
func animal(id: String, index: int) -> Node3D:
	var group: Array = _penned.get(id, [])
	return group[index] as Node3D if index >= 0 and index < group.size() else null


## The animal nearest a ground point (within `reach` metres): [pen id, index], or [] for none.
func animal_at(point: Vector3, reach: float = 1.1) -> Array:
	var best: Array = []
	var best_d: float = reach
	for id: String in _penned:
		var group: Array = _penned[id]
		for i: int in group.size():
			var c := group[i] as Node3D
			var d: float = Vector2(c.position.x - point.x, c.position.z - point.z).length()
			if d < best_d:
				best_d = d
				best = [id, i]
	return best


## The spots of a round: where to stand, what to face, what to do there.
func spots_for(round_name: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var layout: PlaceLayout = farm.layout
	if layout == null:
		return out
	match round_name:
		"fields":
			for p: PlacePiece in layout.pieces_of(PlacePiece.Kind.FIELD):
				out.append({"go": p.position + Vector3(rng.randf_range(-0.8, 0.8), 0, 1.25), "face": p.position, "act": &"work"})
		"paddies":
			for p: PlacePiece in layout.pieces_of(PlacePiece.Kind.PADDY):
				for dz: float in [-1.05, 1.05]:  # (on the banks in front and behind: the paddies share their side banks, D155)
					out.append({"go": p.position + Vector3(0.3, 0, dz), "face": p.position, "act": &"work"})
		"trees":
			for p: PlacePiece in layout.pieces_of(PlacePiece.Kind.TREE):
				out.append({"go": p.position + Vector3(0.9, 0, 1.0), "face": p.position + Vector3(0, 1.5, 0), "act": &"look"})
		"workshops":
			for slot: BuildingSlot in layout.buildings:
				out.append({"go": slot.buy_spot(slot.level), "face": slot.position, "act": &"work"})
		"debris":
			for p: PlacePiece in layout.pieces_of(PlacePiece.Kind.DECORATION) + layout.pieces_of(PlacePiece.Kind.GATHER):
				if p.model != null and (p.model.resource_path.contains("debris") or p.kind == PlacePiece.Kind.GATHER):
					out.append({"go": p.position + Vector3(0, 0, 1.1), "face": p.position, "act": &"work"})
		"yard":  # (in front of the farmhouse)
			for i: int in 5:
				var at := Vector3(rng.randf_range(-20.0, -6.0), 0, rng.randf_range(-15.5, -13.0))
				out.append({"go": at, "face": at + Vector3(rng.randf_range(-1, 1), 0, 1), "act": &"idle"})
	var dry: Array[Dictionary] = []
	for s: Dictionary in out:  # (D252: never a spot standing in water)
		var g: Vector3 = s.go
		if s.has("pen") or farm.walk_height(g.x, g.z) >= LookDev.WATER_LEVEL + 0.05:
			dry.append(s)
	return dry


## D477: whether a world point is on the pond (its PondArea: an ellipse of half sizes its scale; `grow` > 1 a margin).
static func _in_pond(pond: Node3D, world: Vector3, grow: float = 1.0) -> bool:
	if pond == null or not is_instance_valid(pond):
		return false
	var local: Vector3 = pond.global_transform.affine_inverse() * world
	return Vector2(local.x, local.z).length() <= grow


## D477: a duck swims over the pond's water and walks on the grass.
func _duck_afloat(c: MarketCharacter) -> void:
	var pond := c.get_meta(&"pond", null) as Node3D
	if pond == null:
		return
	var on_water: bool = _in_pond(pond, c.global_position, 1.15)  # (the water reaches about 1.2 of the swimming area)
	if on_water and is_nan(c.swim_height):
		c.swim_height = float(c.get_meta(&"pond_y", 0.0))
	elif not on_water and not is_nan(c.swim_height):
		c.swim_height = NAN


func _process(delta: float) -> void:
	for c: MarketCharacter in rounds.keys():
		if not is_instance_valid(c):
			rounds.erase(c)
			continue
		if c.has_meta(&"pond"):
			_duck_afloat(c)
		var r: Dictionary = rounds[c]
		if r.has("job"):  # (#29: on their way to real work, then at it until released)
			if not bool(r.arrived):
				var goal: Vector3 = r.job.go
				if Vector2(c.position.x - goal.x, c.position.z - goal.z).length() <= NEAR * 3.0:
					r.arrived = true
					c.walk(PackedVector3Array())
					c.face_point = r.job.face
					c.play_action(&"work")
			continue
		var spots: Array[Dictionary] = r.spots
		var spot: Dictionary = spots[int(r.at)]
		if r.working:
			r.wait = float(r.wait) - delta
			if float(r.wait) <= 0.0:
				r.working = false
				r.at = (int(r.at) + 1 + rng.randi() % maxi(1, spots.size() - 1)) % spots.size()
				c.stop_action()
				c.face_point = Vector3.INF
				c.walk(PackedVector3Array([spots[int(r.at)].go]) if spots[int(r.at)].has("pen") else _route(c.position, spots[int(r.at)].go))
		else:
			var to: Vector3 = spot.go
			if Vector2(c.position.x - to.x, c.position.z - to.z).length() <= NEAR:
				r.working = true
				r.wait = rng.randf_range(WORK_SECONDS.x, WORK_SECONDS.y)
				c.walk(PackedVector3Array())
				c.face_point = spot.face
				if spot.act != &"idle":
					c.play_action(spot.act)
