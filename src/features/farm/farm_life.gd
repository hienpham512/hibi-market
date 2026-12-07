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
		var data := load(CHARACTERS.path_join(String(id) + ".tres")) as CastCharacterData
		if data == null or data.model == null:
			continue
		var spots: Array[Dictionary] = spots_for(ROUNDS[id])
		if spots.is_empty():
			continue
		var c := MarketCharacter.new()
		c.name = String(id)
		c.model_scene = data.model
		c.lighting = farm.lighting
		c.walk_speed = data.walk_speed_m_s * (0.8 if String(id).begins_with("a") else 1.0)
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
				for dx: float in [-1.8, 1.8]:
					out.append({"go": p.position + Vector3(dx, 0, 0.2), "face": p.position, "act": &"work"})
		"trees":
			for p: PlacePiece in layout.pieces_of(PlacePiece.Kind.TREE):
				out.append({"go": p.position + Vector3(0.9, 0, 1.0), "face": p.position + Vector3(0, 1.5, 0), "act": &"look"})
		"workshops":
			for slot: BuildingSlot in layout.buildings:
				out.append({"go": slot.buy_spot(slot.level), "face": slot.position, "act": &"work"})
		"debris":
			for p: PlacePiece in layout.pieces_of(PlacePiece.Kind.DECORATION):
				if p.model != null and p.model.resource_path.contains("debris"):
					out.append({"go": p.position + Vector3(0, 0, 1.1), "face": p.position, "act": &"work"})
		"yard":
			for i: int in 5:
				var at := Vector3(rng.randf_range(-5.0, 1.5), 0, rng.randf_range(-4.6, -3.9))
				out.append({"go": at, "face": at + Vector3(rng.randf_range(-1, 1), 0, 1), "act": &"idle"})
	return out


func _process(delta: float) -> void:
	for c: MarketCharacter in rounds.keys():
		if not is_instance_valid(c):
			rounds.erase(c)
			continue
		var r: Dictionary = rounds[c]
		var spots: Array[Dictionary] = r.spots
		var spot: Dictionary = spots[int(r.at)]
		if r.working:
			r.wait = float(r.wait) - delta
			if float(r.wait) <= 0.0:
				r.working = false
				r.at = (int(r.at) + 1 + rng.randi() % maxi(1, spots.size() - 1)) % spots.size()
				c.stop_action()
				c.face_point = Vector3.INF
				c.walk(PackedVector3Array([spots[int(r.at)].go]))
		else:
			var to: Vector3 = spot.go
			if Vector2(c.position.x - to.x, c.position.z - to.z).length() <= NEAR:
				r.working = true
				r.wait = rng.randf_range(WORK_SECONDS.x, WORK_SECONDS.y)
				c.walk(PackedVector3Array())
				c.face_point = spot.face
				if spot.act != &"idle":
					c.play_action(spot.act)
