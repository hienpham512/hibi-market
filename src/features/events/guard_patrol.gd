class_name GuardPatrol
extends RefCounted
## D1118 (the owner: "now add the guards"; docs/events.md Phase 1 "Guards"): the hired guards (staff with the guard
## job) in the market (day and night, D1121), each walking a beat of their own spread over the market. A running thief inside a
## guard's reach (EventsConfig.guard_radius) is chased; when enough guards (two for a master thief) get to it they throw
## the net and grab it, and ThiefEvent asks the rules for the catch (thief_caught {by}). A disguised tanuki is
## caught only once the player has found him. Driven by ThiefEvent (its tick and frames); shows only, saves nothing.

const PATROL_PAUSE: float = 1.6
const BEAT_SIZE: float = 7.0
const RETARGET: float = 0.3
const GIVE_UP_DISTANCE: float = 1.6  # (× the radius: a chaser left this far behind goes back to its beat)
const AFTER_CATCH: float = 3.5

var event: Node  # (ThiefEvent)
var guards: Dictionary = {}  # staff key -> MarketCharacter
var homes: Dictionary = {}  # staff key -> Vector3
var chasing: Array[String] = []
var _retarget: float = 0.0
var _resting: float = 0.0


func _init(owner_event: Node) -> void:
	event = owner_event


## Once a second: the guards on screen are the ones hired, at the market (D1121: day and night, so a thief at any
## hour, sent from the F8 panel too, meets them; none when the player is elsewhere).
func sync(market: MarketBase, game: GameState, at_market: bool) -> void:
	var want: Array[String] = []  # (a typed array never through `x if c else y`: the crash of 18 Dec)
	if at_market and market != null and market.layout != null:
		want = ThiefRules.guards(game)
	for who: Variant in guards.keys():
		if not want.has(String(who)):
			var c := guards[who] as MarketCharacter
			if c != null and is_instance_valid(c):
				c.queue_free()
			guards.erase(who)
			homes.erase(who)
			chasing.erase(String(who))
	if want.is_empty():
		return
	var spots: Array[Vector3] = _beats(market, want.size())
	for i: int in want.size():
		var who: String = want[i]
		if guards.has(who) and is_instance_valid(guards[who]):
			continue
		var data := load("res://data/characters/%s.tres" % GameState.staff_base(who)) as CastCharacterData
		if data == null:
			continue
		var c := MarketCharacter.new()
		c.name = "Guard_%s" % who.replace("#", "_")
		c.model_scene = data.model
		c.colour_texture = data.colour_texture
		c.lighting = market.lighting
		c.walk_speed = data.walk_speed_m_s
		c.pause_seconds = PATROL_PAUSE
		c.still_face = data.still_face
		c.shadow_size = 0.42 * data.height_m
		c.position = spots[i]
		c.set_meta(&"staff", who)
		market.add_child(c)
		guards[who] = c
		homes[who] = spots[i]
		_patrol(market, who)


## `count` beats spread over the market's stalls (D1121: in front of the stalls, what thieves rob; a guard's beat
## somewhere far off never met one), evenly round them; the street points when the market has no stalls.
func _beats(market: MarketBase, count: int) -> Array[Vector3]:
	var pts: Array[Vector2] = []
	for b: BuildingSlot in market.layout.buildings:
		if b.in_menu:
			var f: Vector3 = b.position + b.front() * 2.6
			pts.append(Vector2(f.x, f.z))
	if pts.is_empty():
		for w: Vector2 in market.layout.walk_points:
			pts.append(w)
	var out: Array[Vector3] = []
	if pts.is_empty():
		for i: int in count:
			out.append(market.layout.gate_point + Vector3(float(i) * 2.0, 0, 0))
		return out
	var mid := Vector2.ZERO
	for p: Vector2 in pts:
		mid += p
	mid /= float(pts.size())
	pts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return (a - mid).angle() < (b - mid).angle())
	for i: int in count:
		var p: Vector2 = pts[int(floor(float(i) * float(pts.size()) / float(count) + float(pts.size()) / float(2 * count))) % pts.size()]
		out.append(Vector3(p.x, 0, p.y))
	return out


## Walks its beat: its home and a few street points near it, round and round.
func _patrol(market: MarketBase, who: String) -> void:
	var c := guards.get(who) as MarketCharacter
	if c == null or not is_instance_valid(c):
		return
	c.pace = MarketCharacter.WALK_PACE
	c.pause_seconds = PATROL_PAUSE
	c.stop_action()
	var home: Vector3 = homes[who]
	var pts := PackedVector3Array([home])
	for w: Vector2 in market.layout.walk_points:
		if pts.size() >= 4:
			break
		var d: float = w.distance_to(Vector2(home.x, home.z))
		if d > 2.0 and d < BEAT_SIZE:
			pts.append(Vector3(w.x, 0, w.y))
	if pts.size() == 1:
		pts.append(home + Vector3(2.0, 0, 0))
	c.walk(pts, true)


## Each frame of a chase: the guards that see the thief run at it; returns the keys of those who caught it (enough of
## them within reach), [] while it runs on.
func chase(delta: float, market: MarketBase, thief: Vector3, kind: ThiefData, found: bool) -> Array[String]:
	var none: Array[String] = []
	if not found or guards.is_empty() or _resting > 0.0:
		_resting = maxf(0.0, _resting - delta)
		return none
	var cfg: EventsConfig = ThiefRules.config()
	var need: int = 2 if kind.needs_two_guards else 1
	var seeing: Array[String] = []
	for who: Variant in guards:  # (D1121: a guard covers the circle round their post, wherever on the beat they are)
		var c := guards[who] as MarketCharacter
		if c != null and is_instance_valid(c) and _near(String(who), c, thief) <= cfg.guard_radius:
			seeing.append(String(who))
	for who: String in chasing.duplicate():  # (left far behind: back to the beat)
		var c := guards.get(who) as MarketCharacter
		if c == null or not is_instance_valid(c) or _near(who, c, thief) > cfg.guard_radius * GIVE_UP_DISTANCE:
			chasing.erase(who)
			_patrol(market, who)
	var together: Dictionary = {}  # (enough of them, chasing or seeing, before any sets off: two for a master thief)
	for who: String in chasing + seeing:
		together[who] = true
	for who: String in seeing:
		if not chasing.has(who) and together.size() >= need:
			chasing.append(who)
			(guards[who] as MarketCharacter).play_action(&"alert")
	if chasing.is_empty():
		return none
	_retarget -= delta
	if _retarget <= 0.0:
		_retarget = RETARGET
		for who: String in chasing:
			var c := guards[who] as MarketCharacter
			c.pause_seconds = 0.0
			c.pace = MarketCharacter.WALK_PACE * cfg.guard_run_pace
			c.stop_action()
			c.walk(PackedVector3Array([thief]), true)
	var close: Array[String] = []
	for who: String in chasing:
		var gp: Vector3 = (guards[who] as MarketCharacter).position
		if Vector2(gp.x, gp.z).distance_to(Vector2(thief.x, thief.z)) <= cfg.guard_reach:
			close.append(who)
	if close.size() >= need:  # (typed arrays returned plainly, never through `x if c else y`)
		return close
	return none


## How near a thief is to a guard's cover: the nearer of the guard and their post.
func _near(who: String, c: MarketCharacter, thief: Vector3) -> float:
	var home: Vector3 = homes.get(who, c.position)
	return minf(Vector2(c.position.x, c.position.z).distance_to(Vector2(thief.x, thief.z)),
		Vector2(home.x, home.z).distance_to(Vector2(thief.x, thief.z)))


## The catch accepted: the catchers throw the net and grab, then go back to their beats.
func caught(market: MarketBase, by: Array, thief: Vector3) -> void:
	_resting = AFTER_CATCH
	for w: Variant in by:
		var c := guards.get(String(w)) as MarketCharacter
		if c == null or not is_instance_valid(c):
			continue
		c.walk(PackedVector3Array())
		c.face_point = thief
		c.play_action(&"net_throw")
	var tree: SceneTree = market.get_tree()
	await tree.create_timer(1.1).timeout
	for w: Variant in by:
		var c := guards.get(String(w)) as MarketCharacter
		if c != null and is_instance_valid(c):
			c.play_action(&"grab")
	await tree.create_timer(1.4).timeout
	for w: Variant in by:
		var c := guards.get(String(w)) as MarketCharacter
		if c != null and is_instance_valid(c):
			c.play_action(&"salute")
	await tree.create_timer(1.2).timeout
	stop(market)


## The chase is over (caught, gone): everyone back to their beat.
func stop(market: MarketBase) -> void:
	for who: String in chasing.duplicate():
		_patrol(market, who)
	chasing.clear()
	for who: Variant in guards:
		var c := guards[who] as MarketCharacter
		if c != null and is_instance_valid(c):
			c.face_point = Vector3.INF
			if c.waypoints.is_empty():
				_patrol(market, String(who))


## Leaving: no guards left in the world.
func clear() -> void:
	for who: Variant in guards:
		var c := guards[who] as MarketCharacter
		if c != null and is_instance_valid(c):
			c.queue_free()
	guards.clear()
	homes.clear()
	chasing.clear()
