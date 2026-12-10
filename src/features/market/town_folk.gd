class_name TownFolk
extends Node
## The town's crowd (the owner, 7 Dec: "make it a really crowded place, like an ancient town"): townsfolk walk the
## street network (PlaceLayout.walk_points / walk_links) from point to point, pausing to look about, sometimes waving
## to someone; humans by day, spirits by night (each character once in the town at a time, shared with the shop
## visitors). Not customers: later, story characters (named townsfolk with their own places and lines) can join
## this crowd as their own entries (TownFolk keeps their walks; a story system decides who and when).

const DAY_COUNT: int = 20
const NIGHT_COUNT: int = 14
const PAUSE: Vector2 = Vector2(0.0, 5.0)
const NEAR: float = 0.15
## Who walks the streets by day (the townsfolk: the cast's day customers, the sellers off duty, the special guests)
## and by night (the spirits).
const DAY_GROUPS: Array[String] = ["c", "s", "x"]
const NIGHT_GROUPS: Array[String] = ["y"]
const CHARACTERS: String = "res://data/characters"

var market: MarketBase
var rng := RandomNumberGenerator.new()
## character -> {id, at (point index), to (point index), wait}
var folk: Dictionary = {}
var _neighbours: Array[PackedInt32Array] = []
var _day_ids: Array[StringName] = []
var _night_ids: Array[StringName] = []
var _check: float = 0.0


func _ready() -> void:
	rng.randomize()
	_read_network()
	for file: String in ResourceLoader.list_directory(CHARACTERS):
		if not file.ends_with(".tres"):
			continue
		var id := StringName(file.get_basename())
		if DAY_GROUPS.has(String(id).left(1)):
			_day_ids.append(id)
		elif NIGHT_GROUPS.has(String(id).left(1)):
			_night_ids.append(id)


## The streets as they are now (the player builds them: the network changes, D75); everyone steps onto the nearest
## point of the new network.
func _read_network() -> void:
	var layout: PlaceLayout = market.layout
	_network_size = layout.walk_points.size()
	_network_links = layout.walk_links.size()
	_neighbours.clear()
	_neighbours.resize(layout.walk_points.size())
	for i: int in _neighbours.size():
		_neighbours[i] = PackedInt32Array()
	for k: int in range(0, layout.walk_links.size() - 1, 2):
		var a: int = layout.walk_links[k]
		var b: int = layout.walk_links[k + 1]
		if _wet(layout.walk_points[a], layout.walk_points[b]):
			continue  # (D211: never a way across water without a bridge)
		_neighbours[a].append(b)
		_neighbours[b].append(a)
	for c: Variant in folk.keys():
		if is_instance_valid(c) and _network_size > 0:
			var near: int = layout.nearest_point(Vector2((c as Node3D).position.x, (c as Node3D).position.z))
			folk[c].at = near
			folk[c].to = near


var _network_size: int = -1
var _network_links: int = -1


func _process(delta: float) -> void:
	if market.layout == null or market.layout.walk_points.is_empty():
		return
	if market.layout.walk_points.size() != _network_size or market.layout.walk_links.size() != _network_links:
		_read_network()
	_check -= delta
	if _check <= 0.0:
		_check = 1.5
		_top_up()
	for c: MarketCharacter in folk.keys():
		if not is_instance_valid(c):
			folk.erase(c)
			continue
		_walk(c, folk[c], delta)


## Keeps the streets full: a few more walkers each check until the crowd for the hour is out.
func _top_up() -> void:
	var night: bool = market.is_night()
	var wanted: int = NIGHT_COUNT if night else DAY_COUNT
	var out: int = 0
	for c: MarketCharacter in folk.keys():
		if is_instance_valid(c) and c.shown == (MarketCharacter.Shown.NIGHT if night else MarketCharacter.Shown.DAY):
			out += 1
	for i: int in mini(3, wanted - out):
		var pool: Array[StringName] = (_night_ids if night else _day_ids).filter(func(id: StringName) -> bool:
			return not market.present_ids.has(id))
		if pool.is_empty():
			return
		_spawn(pool[rng.randi() % pool.size()], night)


func _spawn(id: StringName, night: bool) -> void:
	var data := load(CHARACTERS.path_join(String(id) + ".tres")) as CastCharacterData
	if data == null or data.model == null:
		return
	var points: PackedVector2Array = market.layout.walk_points
	var at: int = rng.randi() % points.size()
	var c := MarketCharacter.new()
	c.name = "Folk_%s" % id
	c.model_scene = data.model
	c.lighting = market.lighting
	c.walk_speed = data.walk_speed_m_s * rng.randf_range(0.85, 1.05)
	c.pause_seconds = 0.0
	c.still_face = data.still_face
	c.shadow_size = 0.42 * data.height_m
	c.shown = MarketCharacter.Shown.NIGHT if night else MarketCharacter.Shown.DAY
	var p: Vector2 = points[at]
	c.position = Vector3(p.x + rng.randf_range(-0.4, 0.4), 0, p.y + rng.randf_range(-0.4, 0.4))
	market.add_child(c)
	if not data.effects.is_empty():
		c.add_child(SpiritEffects.from_data(data))
	market.present_ids[id] = c
	c.presence_turned.connect(func(appearing: bool) -> void:
		if not appearing:
			_leave(c))
	folk[c] = {"id": id, "at": at, "to": at, "wait": rng.randf_range(0.0, 2.0), "side": rng.randf_range(-0.5, 0.5)}  # (beside the street line, never off it)


func _walk(c: MarketCharacter, f: Dictionary, delta: float) -> void:
	if float(f.wait) > 0.0:
		f.wait = float(f.wait) - delta
		if float(f.wait) <= 0.0:
			c.stop_action()
			var next: PackedInt32Array = _neighbours[int(f.at)]
			if next.is_empty():
				return
			f.to = next[rng.randi() % next.size()]
			c.walk(PackedVector3Array([_beside(market.layout.walk_points[int(f.to)], float(f.side))]))
		return
	var target: Vector3 = _beside(market.layout.walk_points[int(f.to)], float(f.side))
	if Vector2(c.position.x - target.x, c.position.z - target.z).length() <= NEAR:
		f.at = f.to
		c.walk(PackedVector3Array())
		var roll: float = rng.randf()
		f.wait = rng.randf_range(PAUSE.x, PAUSE.y) * (1.0 if roll < 0.35 else 0.1)
		if roll < 0.12:
			c.play_action(&"look")
		elif roll < 0.18:
			c.play_action(&"wave")


func _leave(c: MarketCharacter) -> void:
	if not folk.has(c):
		return
	market.present_ids.erase(folk[c].id)
	folk.erase(c)
	get_tree().create_timer(MarketCharacter.PRESENCE_SECONDS + 0.2).timeout.connect(func() -> void:
		if is_instance_valid(c):
			c.queue_free())



## D211: whether the straight way from a to b crosses water where there is no bridge or pier deck to walk on.
func _wet(a: Vector2, b: Vector2) -> bool:
	if market == null or market.terrain == null:
		return false
	var steps: int = maxi(1, ceili(a.distance_to(b) / 0.5))
	for i: int in steps + 1:
		var p: Vector2 = a.lerp(b, float(i) / float(steps))
		if market.walk_height(p.x, p.y) < LookDev.WATER_LEVEL + 0.02:
			return true
	return false



## A walk point, a little to the folk's own side of the street line; on the line itself where the side would be wet
## (D211: a bank's edge).
func _beside(p: Vector2, side: float) -> Vector3:
	var q := Vector2(p.x + side, p.y + side * 0.6)
	if market != null and market.terrain != null and market.walk_height(q.x, q.y) < LookDev.WATER_LEVEL + 0.05:
		q = p
	return Vector3(q.x, 0, q.y)
