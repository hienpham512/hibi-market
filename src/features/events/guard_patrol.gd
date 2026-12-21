class_name GuardPatrol
extends RefCounted
## D1118, D1122 (the owner: "the player can build guard posts; each secures its area and has at most 4 guards; the
## guards go round the market day and night"): the hired guards in the market, each on rounds round their own guard
## post (the town's bansho or one the player built) through the streets of its area, day and night. A running thief
## inside a post's area (EventsConfig.post_radius) or near a guard (guard_radius) is chased by that post's guards near
## enough; when enough of them (two for a master thief) get to it they throw the net and grab it, and ThiefEvent asks
## the rules for the catch (thief_caught {by}). A disguised tanuki is caught only once the player has found him. In
## build mode each post shows the area it secures as a ring on the ground. Driven by ThiefEvent; shows only, saves
## nothing.

const PATROL_PAUSE: float = 1.2
const ROUND_POINTS: int = 6
const RETARGET: float = 0.3
const GIVE_UP_DISTANCE: float = 1.6  # (× the post's radius: a chaser left this far behind goes back to its rounds)
const AFTER_CATCH: float = 3.5
const RING_COLOUR: Color = Color(0.45, 0.66, 1.0, 0.36)  # (D1131: blue for guards, gold for shrines and temples)

var event: Node  # (ThiefEvent)
var guards: Dictionary = {}  # staff key -> MarketCharacter
var post_of: Dictionary = {}  # staff key -> post uid
var post_at: Dictionary = {}  # post uid -> Vector3 (its place in the world)
var chasing: Array[String] = []
var rings: Dictionary = {}  # post uid -> MeshInstance3D
var _retarget: float = 0.0
var _resting: float = 0.0


func _init(owner_event: Node) -> void:
	event = owner_event


## Once a second: the guards on screen are the ones hired on a guard job, at the market (day and night); each knows
## its post. None when the player is elsewhere.
func sync(market: MarketBase, game: GameState, at_market: bool) -> void:
	var want: Array[String] = []  # (a typed array never through `x if c else y`: the crash of 18 Dec)
	if at_market and market != null and market.layout != null:
		want = ThiefRules.guards(game)
		_find_posts(market)
		for who: String in want:  # (D1290: a spirit on its watch is never also a customer)
			market.busy_ids[StringName(GameState.staff_base(who))] = true
	for who: Variant in guards.keys():
		var gone: bool = not want.has(String(who))
		var moved: bool = not gone and String(post_of.get(who, "")) != ThiefRules.post_of(game, String(game.staff[who].job))
		if gone or moved:
			var c := guards[who] as MarketCharacter
			if c != null and is_instance_valid(c):
				c.queue_free()
			guards.erase(who)
			post_of.erase(who)
			chasing.erase(String(who))
	_show_rings(market, at_market)
	if want.is_empty():
		return
	for who: String in want:
		if guards.has(who) and is_instance_valid(guards[who]):
			continue
		var post: String = ThiefRules.post_of(game, String(game.staff[who].job))
		if not post_at.has(post):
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
		var round_pts: PackedVector3Array = _round(market, post, ThiefRules.guards_at(game, post).find(who))
		c.position = round_pts[0] if not round_pts.is_empty() else (post_at[post] as Vector3)
		c.set_meta(&"staff", who)
		market.add_child(c)
		var lv: int = int((game.staff.get(who, {}) as Dictionary).get("level", 1))  # (D1123: their name and level, highlighted)
		c.add_child(ThiefRules.event_plate("%s · %s" % [game.staff_name(who), GameLanguage.t("Lv%d") % lv], ThiefRules.GUARD_PLATE, "番", data.height_m))
		guards[who] = c
		post_of[who] = post
		c.walk(round_pts, true)


## Where every guard post stands (the market's service pieces with a uid).
func _find_posts(market: MarketBase) -> void:
	post_at.clear()
	for piece: PlacePiece in market.layout.pieces:
		var svc: String = String(piece.get_meta(&"service", ""))
		if (svc == ThiefRules.TOWN_POST or svc == ThiefRules.POST_PIECE) and piece.has_meta(&"uid"):
			post_at[String(piece.get_meta(&"uid"))] = piece.position


## A guard's rounds: the street points of its post's area, round the post in order, from a start of its own (the n-th
## guard of a post starts a share of the way round), so a post's guards spread over its area.
func _round(market: MarketBase, post: String, n: int) -> PackedVector3Array:
	var at: Vector3 = post_at.get(post, Vector3.ZERO)
	var r: float = ThiefRules.config().post_radius
	var near: Array[Vector2] = []
	for w: Vector2 in market.layout.walk_points:
		var d: float = w.distance_to(Vector2(at.x, at.z))
		if d > 2.5 and d < r * 0.85:
			near.append(w)
	var centre := Vector2(at.x, at.z)
	near.sort_custom(func(a: Vector2, b: Vector2) -> bool: return (a - centre).angle() < (b - centre).angle())
	var pts := PackedVector3Array()
	if near.is_empty():
		pts.append(at + Vector3(2.5, 0, 0))
		pts.append(at + Vector3(-2.5, 0, 0))
		return pts
	var step: int = maxi(1, near.size() / ROUND_POINTS)
	var picked: Array[Vector2] = []
	for i: int in range(0, near.size(), step):
		picked.append(near[i])
	var start: int = (maxi(0, n) * picked.size()) / maxi(1, ThiefRules.config().guards_per_post)
	for i: int in picked.size():
		var w2: Vector2 = picked[(start + i) % picked.size()]
		pts.append(Vector3(w2.x, 0, w2.y))
	return pts


## Back on their rounds.
func _patrol(market: MarketBase, who: String) -> void:
	var c := guards.get(who) as MarketCharacter
	if c == null or not is_instance_valid(c):
		return
	c.pace = MarketCharacter.WALK_PACE
	c.pause_seconds = PATROL_PAUSE
	c.stop_action()
	c.face_point = Vector3.INF
	var game: GameState = (event.get(&"play") as GamePlay).game
	var post: String = String(post_of.get(who, ""))
	c.walk(_round(market, post, ThiefRules.guards_at(game, post).find(who)), true)


## How far a thief is from a guard's cover: 0 inside its post's area, else its distance from the guard in guard_radius
## (1 at the edge of the guard's own sight).
func _cover(who: String, c: MarketCharacter, thief: Vector3) -> float:
	var cfg: EventsConfig = ThiefRules.config()
	var at: Vector3 = post_at.get(String(post_of.get(who, "")), c.position)
	var to_post: float = Vector2(at.x, at.z).distance_to(Vector2(thief.x, thief.z))
	if to_post <= cfg.post_radius:
		return 0.0
	return Vector2(c.position.x, c.position.z).distance_to(Vector2(thief.x, thief.z)) / cfg.guard_radius


## Each frame of a chase: the guards whose area the thief is in (or who see it) run at it; returns the keys of those who
## caught it (enough of them within reach), [] while it runs on.
func chase(delta: float, market: MarketBase, thief: Vector3, kind: ThiefData, found: bool) -> Array[String]:
	var none: Array[String] = []
	if not found or guards.is_empty() or _resting > 0.0:
		_resting = maxf(0.0, _resting - delta)
		return none
	var cfg: EventsConfig = ThiefRules.config()
	var need: int = 2 if kind.needs_two_guards else 1
	var seeing: Array[String] = []
	for who: Variant in guards:
		var c := guards[who] as MarketCharacter
		if c != null and is_instance_valid(c) and _cover(String(who), c, thief) <= 1.0:
			seeing.append(String(who))
	for who: String in chasing.duplicate():  # (left far behind: back to the rounds)
		var c := guards.get(who) as MarketCharacter
		if c == null or not is_instance_valid(c) or _cover(who, c, thief) > GIVE_UP_DISTANCE:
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


## The catch accepted: the catchers throw the net and grab, then go back to their rounds.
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


## The chase is over (caught, gone): everyone back to their rounds.
func stop(market: MarketBase) -> void:
	for who: String in chasing.duplicate():
		_patrol(market, who)
	chasing.clear()


## D1122: in build mode, each guard post's area as a soft ring on the ground (the coverage the request asks for).
## D1183 (the owner: "hovering the guard post shows its ring"): the post under the mouse ("" none).
var hover_uid: String = ""


func show_rings(market: MarketBase, at_market: bool) -> void:
	_show_rings(market, at_market)


func _show_rings(market: MarketBase, at_market: bool) -> void:
	var build: bool = at_market and market != null and MarketCharacter.hidden_for_build
	var show: bool = build or (at_market and market != null and post_at.has(hover_uid))
	for uid: Variant in rings.keys():
		if not show or not post_at.has(uid) or (not build and String(uid) != hover_uid):
			var m := rings[uid] as MeshInstance3D
			if m != null and is_instance_valid(m):
				m.queue_free()
			rings.erase(uid)
	if not show:
		return
	for uid: Variant in post_at:
		if not build and String(uid) != hover_uid:
			continue
		if rings.has(uid) and is_instance_valid(rings[uid]):
			continue
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		var r: float = ThiefRules.config().post_radius
		torus.inner_radius = r - 0.25
		torus.outer_radius = r + 0.25
		torus.rings = 64
		torus.ring_segments = 6
		ring.mesh = torus
		ring.scale = Vector3(1.0, 0.15, 1.0)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = RING_COLOUR
		mat.no_depth_test = false  # (D1183: on the ground, behind the models standing on it)
		ring.material_override = mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = (post_at[uid] as Vector3) + Vector3(0, 0.12, 0)
		market.add_child(ring)
		rings[uid] = ring


## Leaving: no guards or rings left in the world.
func clear() -> void:
	for who: Variant in guards:
		var c := guards[who] as MarketCharacter
		if c != null and is_instance_valid(c):
			c.queue_free()
	for uid: Variant in rings:
		var m := rings[uid] as MeshInstance3D
		if m != null and is_instance_valid(m):
			m.queue_free()
	guards.clear()
	post_of.clear()
	rings.clear()
	chasing.clear()
