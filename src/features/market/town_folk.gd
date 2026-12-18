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
		_check = 0.5
		_top_up()
	for c: MarketCharacter in folk.keys():
		if not is_instance_valid(c):
			folk.erase(c)
			continue
		_walk(c, folk[c], delta)


## Keeps the streets full: one more walker each check until the crowd for the hour is out. D237 (the owner: "the game
## is laggy"): a walker's model is read from disk on a background thread first, and they step out once it is in, one
## walker built per check. Before, up to three were read and built in one frame: a 60–140 ms stall.
func _top_up() -> void:
	if market.game != null and not market.game.giant.is_empty():
		return  # (D1151: while a giant visits, no one strolls out)
	var night: bool = market.is_night()
	for id: StringName in _loading.keys():
		var path: String = _path_of(id)
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var for_night: bool = bool(_loading[id])
		_loading.erase(id)
		var data := ResourceLoader.load_threaded_get(path) as CastCharacterData if status == ResourceLoader.THREAD_LOAD_LOADED else null
		if data != null and for_night == night and not market.present_ids.has(id) and not market.busy_ids.has(id):
			_spawn(id, night, data)
			return
	var wanted: int = _wanted(night)
	var out: int = _loading.size()
	for c: MarketCharacter in folk.keys():
		if is_instance_valid(c) and c.shown == (MarketCharacter.Shown.NIGHT if night else MarketCharacter.Shown.DAY):
			out += 1
	if out > wanted:  # (D595: more out than the town has citizens for: one goes home, a check at a time)
		for c: MarketCharacter in folk.keys():
			if is_instance_valid(c) and c.shown == (MarketCharacter.Shown.NIGHT if night else MarketCharacter.Shown.DAY):
				c.leaving = true
				_leave(c)
				return
	if out >= wanted:
		return
	var pool: Array[StringName] = (_night_ids if night else _day_ids).filter(func(id: StringName) -> bool:
		return not market.present_ids.has(id) and not market.busy_ids.has(id) and not _loading.has(id))
	if pool.is_empty():
		return
	var pick: StringName = pool[rng.randi() % pool.size()]
	if ResourceLoader.has_cached(_path_of(pick)):
		_spawn(pick, night)
	elif ResourceLoader.load_threaded_request(_path_of(pick), "", true) == OK:
		_loading[pick] = night


## D595 (the owner: "why so many people in town when there are no stalls, stores or homes yet?"): the strolling crowd
## is the town's own: by day one walker a citizen (at most DAY_COUNT), by night half as many spirits (at most
## NIGHT_COUNT); an empty town has no one strolling. Without a game (look-dev, captures) the full crowd.
func _wanted(night: bool) -> int:
	if market == null or market.game == null:
		return NIGHT_COUNT if night else DAY_COUNT
	var citizens: int = market.game.residents.size()
	return mini(NIGHT_COUNT, citizens / 2) if night else mini(DAY_COUNT, citizens)


## walker id -> for the night (their model being read in the background)
var _loading: Dictionary = {}


func _path_of(id: StringName) -> String:
	return CHARACTERS.path_join(String(id) + ".tres")


func _spawn(id: StringName, night: bool, loaded: CastCharacterData = null) -> void:
	var data: CastCharacterData = loaded if loaded != null else load(_path_of(id)) as CastCharacterData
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
	c.position = _beside(p, rng.randf_range(-0.4, 0.4))  # (11 Dec: never started in the water)
	market.add_child(c)
	if not data.effects.is_empty():
		c.add_child(SpiritEffects.from_data(data))
	market.present_ids[id] = c
	c.presence_turned.connect(func(appearing: bool) -> void:
		if not appearing:
			_leave(c))
	folk[c] = {"id": id, "at": at, "to": at, "wait": rng.randf_range(0.0, 2.0), "side": rng.randf_range(-0.5, 0.5)}  # (beside the street line, never off it)


func _walk(c: MarketCharacter, f: Dictionary, delta: float) -> void:
	if f.has("seat"):  # (D225: on the way to a bench, or sitting on it)
		_to_bench(c, f, delta)
		return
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
		if roll < SIT_CHANCE and _sit_down(c, f):
			return
		if roll < SIT_CHANCE + CHAT_CHANCE and _chat(c, f):
			return
		if roll < 0.12:
			c.play_action(&"look")
		elif roll < 0.18:
			c.play_action(&"wave")


# --- D225 (the owner: "characters sit down where there are chairs, do some random things, interact with each other") ---
const SIT_CHANCE: float = 0.2
const CHAT_CHANCE: float = 0.18
const BENCH_REACH: float = 40.0
const SIT_SECONDS: Vector2 = Vector2(8.0, 18.0)
const CHAT_SECONDS: Vector2 = Vector2(3.0, 6.0)


## A free bench near by: they walk over and sit a while (benches are shared with the shoppers: MarketVisitors).
func _sit_down(c: MarketCharacter, f: Dictionary) -> bool:
	if market.visitors == null:
		return false
	var taken: Dictionary = market.visitors._benches_taken
	var best: PlacePiece = null
	for bench: PlacePiece in market.layout.pieces_of(PlacePiece.Kind.BENCH):
		if taken.has(bench) or bench.removed or market.walk_height(bench.position.x, bench.position.z) < LookDev.WATER_LEVEL + 0.05:
			continue  # (11 Dec: a bench at the water's edge is not sat on: they'd stand in the water)
		var d: float = Vector2(bench.position.x - c.position.x, bench.position.z - c.position.z).length()
		if d < BENCH_REACH and (best == null or d < Vector2(best.position.x - c.position.x, best.position.z - c.position.z).length()):
			best = bench
	if best == null:
		return false
	taken[best] = c
	var front: Vector3 = best.transform().basis * Vector3.BACK
	var seat: Vector3 = best.position + best.transform().basis * Vector3(rng.randf_range(-0.3, 0.3), 0, 0.05)
	var route := PackedVector3Array()
	for p: Vector2 in market.layout.path(Vector2(c.position.x, c.position.z), Vector2(seat.x + front.x * 0.45, seat.z + front.z * 0.45)):
		route.append(Vector3(p.x, 0, p.y))
	route.append(seat)
	f["seat"] = seat
	f["front"] = front
	f["bench"] = best
	f["sitting"] = -1.0
	c.walk(route)
	return true


func _to_bench(c: MarketCharacter, f: Dictionary, delta: float) -> void:
	var seat: Vector3 = f.seat
	if float(f.sitting) < 0.0:  # (walking over)
		if Vector2(c.position.x - seat.x, c.position.z - seat.z).length() <= 0.2:
			c.walk(PackedVector3Array())
			c.face_point = seat + (f.front as Vector3) * 2.0
			c.play_action(&"sit")
			f.sitting = rng.randf_range(SIT_SECONDS.x, SIT_SECONDS.y)
		return
	f.sitting = float(f.sitting) - delta
	if float(f.sitting) <= 0.0:  # (up again, back onto the street)
		c.stop_action()
		if market.visitors != null:
			market.visitors._benches_taken.erase(f.bench)
		f.erase("seat")
		f.erase("bench")
		f.erase("front")
		f.erase("sitting")
		f.at = market.layout.nearest_point(Vector2(c.position.x, c.position.z))
		f.to = f.at
		f.wait = 0.01


## Someone else standing about near by: they turn to each other, wave and chat a moment.
func _chat(c: MarketCharacter, f: Dictionary) -> bool:
	for other: Variant in folk.keys():
		if other == c or not is_instance_valid(other):
			continue
		var o := other as MarketCharacter
		var of: Dictionary = folk[o]
		if of.has("seat") or float(of.wait) <= 0.0 or not o.visible:
			continue
		if Vector2(o.position.x - c.position.x, o.position.z - c.position.z).length() > 2.6:
			continue
		var t: float = rng.randf_range(CHAT_SECONDS.x, CHAT_SECONDS.y)
		f.wait = t
		of.wait = maxf(float(of.wait), t)
		c.face_point = o.position
		o.face_point = c.position
		c.play_action(&"wave")
		o.play_action(&"look" if rng.randf() < 0.5 else &"wave")
		if market.play != null and market.play.audio != null:  # (D234: こんにちは！)
			market.play.audio.say(c, StringName(String(f.id)), "hello")
		return true
	return false


func _leave(c: MarketCharacter) -> void:
	if not folk.has(c):
		return
	if (folk[c] as Dictionary).has("bench") and market.visitors != null:  # (D225: the bench frees)
		market.visitors._benches_taken.erase(folk[c].bench)
	market.present_ids.erase(folk[c].id)
	folk.erase(c)
	Later.after(c, MarketCharacter.PRESENCE_SECONDS + 0.2).connect(func() -> void:  # (D561: the wait is the character's own)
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
	if market != null and (market.on_deck(p.x, p.y) or market.on_deck(q.x, q.y)):
		q = p  # (polish-02 #16: on a bridge or a pier, the middle of its deck: never along a rail)
	return Vector3(q.x, 0, q.y)
