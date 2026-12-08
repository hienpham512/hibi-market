class_name MarketVisitors
extends Node
## Demo visitors for the market base (not the Milestone 2 spawn rules): every few seconds someone comes in by the gate,
## a human by day and a spirit by night, picked by their tier's share (rarity.md section 1) with their tier's arrival
## (CustomerRarity); they walk the street to a store, buy, and then maybe sit on a free bench or try another store
## before leaving by the gate. Legendary guests are kept rare.

const MAX_VISITORS: int = 7
const SPAWN_EVERY: Vector2 = Vector2(3.5, 8.0)
const BUY_SECONDS: Vector2 = Vector2(3.0, 5.0)
const SIT_SECONDS: Vector2 = Vector2(6.0, 11.0)
const SIT_CHANCE: float = 0.4
const SECOND_STORE_CHANCE: float = 0.3
const NEAR: float = 0.12
## The places along a store's front where customers stand (metres across), one customer each.
const SPOTS: Array[float] = [-0.6, 0.0, 0.6]
## How far in front of the buy spot a customer lines up before stepping to the counter.
const APPROACH: float = 1.6
var _footprints: Dictionary = {}  # slot id -> its building's footprint (its own x, z)

var market: MarketBase
var profiles: Array[CustomerProfile] = []
## character -> {profile, legs: Array[Vector3], plan: Array[Dictionary], step, wait}
var walking: Dictionary = {}
var rng := RandomNumberGenerator.new()
var _next_in: float = 1.0
var _benches_taken: Dictionary = {}
## "store id:spot index" -> the customer standing there.
var _spots_taken: Dictionary = {}
## Where the visitor being planned will be (plans are made in order: the way to the next stop starts here).
var _last: Vector3 = Vector3.ZERO


func _ready() -> void:
	rng.randomize()
	profiles = RarityTest.load_profiles()


func _process(delta: float) -> void:
	if market == null or market.layout == null:
		return
	_next_in -= delta
	if _next_in <= 0.0:
		_next_in = rng.randf_range(SPAWN_EVERY.x, SPAWN_EVERY.y) / (1.0 + market.atmosphere_cached / 80.0) / _crowd()  # (atmosphere draws more)
		if walking.size() < max_visitors() and not market.layout.buildings.is_empty() and market.layout.walk_points.size() > 1:
			var profile: CustomerProfile = pick_profile(market.is_night())
			if profile != null:
				spawn(profile)
	for c: MarketCharacter in walking.keys():
		if not is_instance_valid(c):
			walking.erase(c)
			continue
		_advance(c, walking[c], delta)


## How many customers walk the town at once: more residents, more customers (game-flow.md section 2).
func max_visitors() -> int:
	if market == null or market.game == null:
		return MAX_VISITORS
	return clampi(2 + market.game.residents.size() + (3 if Extras.is_fair(int(market.game.today.get("day", 0))) else 0), 2, 19)


## Rush hours and fair days bring crowds (D93).
func _crowd() -> float:
	var f: float = 1.0
	if market.lighting != null and Extras.rush(market.lighting.hour()):
		f *= Extras.RUSH_FACTOR
	if market.game != null and Extras.is_fair(int(market.game.today.get("day", 0))):
		f *= Extras.FAIR_FACTOR
	return f


## A customer for now: spirits at night, humans by day, weighted by their tier's base share. By day, mostly the
## town's residents; travellers too, more of them with more atmosphere.
func pick_profile(night: bool) -> CustomerProfile:
	if not night and market != null and market.game != null and not market.game.residents.is_empty() and rng.randf() < 0.7:
		var homes: Array = profiles.filter(func(p: CustomerProfile) -> bool:
			return market.game.residents.has(String(p.id)) and not market.present_ids.has(p.character.id))
		if not homes.is_empty():
			var home: CustomerProfile = homes[rng.randi() % homes.size()]
			if rng.randf() < OrderRules.visit_weight(market.game, home):  # (less while away after a run-out order)
				return home
	var here: Array[CustomerProfile] = []
	for v: Dictionary in walking.values():
		here.append(v.profile)
	_measure()
	var pool: Array[CustomerProfile] = profiles.filter(func(p: CustomerProfile) -> bool:
		return p.night == night and not here.has(p) and (market == null or not market.present_ids.has(p.character.id)))  # (each once)
	var total: float = 0.0
	var boost: float = (market.atmosphere_cached if market != null else 0) / 60.0  # (atmosphere draws rarer guests)
	for p: CustomerProfile in pool:
		total += _weight(p, boost)
	var roll: float = rng.randf() * total
	for p: CustomerProfile in pool:
		roll -= _weight(p, boost)
		if roll <= 0.0:
			return p
	return pool.back() if not pool.is_empty() else null


func _weight(p: CustomerProfile, boost: float) -> float:
	var w: float = p.tier.base_share * (1.0 + boost * int(p.tier.tier) * 0.5)
	if market != null and market.game != null:
		w *= OrderRules.visit_weight(market.game, p)
		w *= Attraction.draw(p, _tags, _sets_done)  # (decorations draw who likes them: D91)
		if not _visit_allowed(p):
			w = 0.0
	return w


## The decorations' draw, measured now and then (not each pick).
var _tags: Dictionary = {}
var _sets_done: Array = []
var _measured_at: float = -100.0


func _measure() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _measured_at < 4.0 or market == null or market.game == null:
		return
	_measured_at = now
	_tags = Attraction.tag_counts(market.game)
	_sets_done = Attraction.completed_sets(market.game)


## Rarity's visit limits (rarity.md section 2): Epic once a game day, Mythic once a real day, Legendary once a week.
func _visit_allowed(p: CustomerProfile) -> bool:
	var last: int = int(market.game.last_visit.get(String(p.id), 0))
	if last <= 0:
		return true
	var gap: int = {CustomerProfile.VisitLimit.ONCE_PER_GAME_DAY: 1440, CustomerProfile.VisitLimit.ONCE_PER_REAL_DAY: 86400,
		CustomerProfile.VisitLimit.ONCE_PER_REAL_WEEK: 604800}.get(p.visit_limit, 0)
	return market.game.now() - last >= gap


## Some customers walk in with an order (game-flow.md section 3.1): only when a slot could take it, and never while
## the tutorial runs (it gives its own).
func _maybe_offer(profile: CustomerProfile) -> void:
	var game: GameState = market.game
	if game == null or game.tutorial_active or game.offers.has(String(profile.id)) \
			or (game.rules != null and (game.rules as MarketRules).player_orders() >= game.order_slots and game.staff.is_empty()):
		return
	for o: Variant in game.taken:
		if String((o as Dictionary).who) == String(profile.id):
			return
	if rng.randf() >= OrderRules.OFFER_CHANCE or game.offers.size() >= 3:
		return
	var offer: Dictionary = OrderRules.make(game, profile, rng)
	if not offer.is_empty():
		game.offers[String(profile.id)] = offer


func _forget_offer(c: MarketCharacter) -> void:
	if market.game != null and walking.has(c):
		market.game.offers.erase(String((walking[c].profile as CustomerProfile).id))


## Someone comes in by the gate: their plan is a store (or two), maybe a bench, and the way out.
func spawn(profile: CustomerProfile) -> MarketCharacter:
	var data: CastCharacterData = profile.character
	var layout: PlaceLayout = market.layout
	var c := MarketCharacter.new()
	c.name = "%s_%d" % [data.id, Time.get_ticks_msec()]
	c.model_scene = data.model
	c.lighting = market.lighting
	c.walk_speed = data.walk_speed_m_s
	c.pause_seconds = 0.0
	c.still_face = data.still_face
	if not data.special_face.is_empty():
		c.special_face = MarketCharacter.FaceExpression.get(String(data.special_face), MarketCharacter.FaceExpression.HAPPY)
	c.shadow_size = 0.42 * data.height_m
	c.shown = MarketCharacter.Shown.NIGHT if profile.night else MarketCharacter.Shown.DAY
	c.position = layout.gate_point + Vector3(0, 0, rng.randf_range(-0.6, 0.6))
	market.add_child(c)
	if not data.effects.is_empty():
		c.add_child(SpiritEffects.from_data(data))
	c.presence_turned.connect(func(appearing: bool) -> void:
		if not appearing:
			_leave_soon(c))
	var plan: Array[Dictionary] = []
	var first: BuildingSlot = _choose_store()
	# (they come in from a street near where they are going, not all the way from the gate)
	if not layout.walk_points.is_empty():
		var near: PackedInt32Array = PackedInt32Array()
		var goal := Vector2(first.position.x, first.position.z)
		for i: int in layout.walk_points.size():
			var d: float = layout.walk_points[i].distance_to(goal)
			if d > 8.0 and d < 26.0:
				near.append(i)
		if not near.is_empty():
			var w: Vector2 = layout.walk_points[near[rng.randi() % near.size()]]
			c.position = Vector3(w.x + rng.randf_range(-0.6, 0.6), 0, w.y + rng.randf_range(-0.6, 0.6))
	_last = c.position
	plan.append_array(_visit_store(first, c))
	if rng.randf() < SECOND_STORE_CHANCE:
		var other: BuildingSlot = layout.buildings[rng.randi() % maxi(1, layout.buildings.size())]
		if other != first:
			plan.append_array(_visit_store(other, c))
	if rng.randf() < SIT_CHANCE:
		plan.append_array(_sit_on_a_bench(c))
	var out_to := Vector2(layout.gate_point.x, layout.gate_point.z)
	if layout.walk_points.size() > 2:  # (off down a street nearby, as if going home)
		out_to = layout.walk_points[layout.nearest_point(Vector2(_last.x, _last.z) + Vector2(rng.randf_range(-18, 18), rng.randf_range(-18, 18)))]
	for p: Vector2 in layout.path(Vector2(_last.x, _last.z), out_to):
		plan.append({"go": Vector3(p.x, 0, p.y)})
	plan.append({"gone": true})
	market.present_ids[data.id] = c
	if market.game != null:  # (the Customer Book: who has come, how often)
		var key := String(profile.id)
		if not market.game.met.has(key):
			market.game.record(&"meet")
			market.game.tally("book_new")
		market.game.tally_in("served", str(int(profile.tier.tier)) if profile.tier != null else "0")
		market.game.met[key] = int(market.game.met.get(key, 0)) + 1
		market.game.last_visit[key] = market.game.now()
	walking[c] = {"profile": profile, "plan": plan, "step": 0, "wait": 0.0, "acting": false}
	_maybe_offer(profile)
	_present(profile, c)
	_start_step(c, walking[c])
	return c


## Where a customer goes first: in the game, one of the three stores most of the time when it has goods on its
## shelves (that is where the player's goods sell); otherwise any business in town.
func _choose_store() -> BuildingSlot:
	var layout: PlaceLayout = market.layout
	if market.game != null and rng.randf() < 0.6:
		var stocked: Array[BuildingSlot] = layout.buildings.filter(func(b: BuildingSlot) -> bool:
			return b.in_menu and market.game.stock_total(b.id) > 0)
		if not stocked.is_empty():
			return stocked[rng.randi() % stocked.size()]
	return layout.buildings[rng.randi() % maxi(1, layout.buildings.size())]


## The legs of a store visit: along the street to the front of the store, to the buy spot, buy, back to the street.
func _visit_store(slot: BuildingSlot, c: MarketCharacter) -> Array[Dictionary]:
	var free: Array[int] = []
	for i: int in SPOTS.size():
		if not _spots_taken.has("%s:%d" % [slot.id, i]):
			free.append(i)
	if free.is_empty():
		return []  # (the store is busy: they walk on)
	var index: int = free[rng.randi() % free.size()]
	var key: String = "%s:%d" % [slot.id, index]
	_spots_taken[key] = c
	var spot: Vector3 = _outside(slot, slot.buy_spot(slot.level, SPOTS[index]))
	var approach: Vector3 = spot + slot.front() * APPROACH  # (straight up to the counter, never in from the side)
	var steps: Array[Dictionary] = []
	for p: Vector2 in market.layout.path(Vector2(_last.x, _last.z), Vector2(approach.x, approach.z)):  # (along the streets)
		steps.append({"go": Vector3(p.x, 0, p.y)})
	steps.append({"go": spot})
	_last = spot
	steps.append({"act": &"buy", "face": spot - slot.front(), "seconds": rng.randf_range(BUY_SECONDS.x, BUY_SECONDS.y), "spot": key, "slot": slot})
	return steps


func _sit_on_a_bench(c: MarketCharacter) -> Array[Dictionary]:
	var free: Array[PlacePiece] = market.layout.pieces_of(PlacePiece.Kind.BENCH).filter(
		func(p: PlacePiece) -> bool: return not _benches_taken.has(p))
	if free.is_empty():
		return []
	var bench: PlacePiece = free[rng.randi() % free.size()]
	_benches_taken[bench] = c
	var front: Vector3 = bench.transform().basis * Vector3.BACK
	var seat: Vector3 = bench.position + bench.transform().basis * Vector3(rng.randf_range(-0.3, 0.3), 0, 0.05)
	var steps: Array[Dictionary] = []
	for p: Vector2 in market.layout.path(Vector2(_last.x, _last.z), Vector2(seat.x + front.x * 0.45, seat.z + front.z * 0.45)):
		steps.append({"go": Vector3(p.x, 0, p.y)})
	_last = seat + front * 0.5
	steps.append({"go": seat})
	steps.append({"act": &"sit", "face": seat + front, "seconds": rng.randf_range(SIT_SECONDS.x, SIT_SECONDS.y), "bench": bench})
	steps.append({"go": seat + front * 0.5})
	return steps


func _start_step(c: MarketCharacter, v: Dictionary) -> void:
	var plan: Array[Dictionary] = v.plan
	if int(v.step) >= plan.size():
		return
	var step: Dictionary = plan[int(v.step)]
	if step.has("go"):
		c.stop_action()
		c.face_point = Vector3.INF
		c.walk(PackedVector3Array([step.go]))
	elif step.has("act"):
		c.walk(PackedVector3Array())
		c.face_point = step.face
		c.play_action(step.act)
		v.wait = float(step.seconds)
	elif step.has("gone"):
		_forget_offer(c)
		market.present_ids.erase((walking[c].profile as CustomerProfile).character.id)
		walking.erase(c)
		for key: String in _spots_taken.keys():
			if _spots_taken[key] == c:
				_spots_taken.erase(key)
		c.queue_free()


func _advance(c: MarketCharacter, v: Dictionary, delta: float) -> void:
	var plan: Array[Dictionary] = v.plan
	if int(v.step) >= plan.size():
		return
	var step: Dictionary = plan[int(v.step)]
	var done: bool = false
	if step.has("go"):
		var to: Vector3 = step.go
		done = Vector2(c.position.x - to.x, c.position.z - to.z).length() <= NEAR
	elif step.has("act"):
		if step.act == &"sit":
			c.position = c.position.move_toward(Vector3(c.position.x, 0, c.position.z), delta)
		v.wait = float(v.wait) - delta
		done = float(v.wait) <= 0.0
		if done and step.has("bench"):
			_benches_taken.erase(step.bench)
		if done and step.has("spot"):
			_spots_taken.erase(step.spot)
			if step.has("slot") and market.game != null and market.play != null:
				market.play.customer_bought(market, step.slot, v.profile, c)
	if done:
		v.step = int(v.step) + 1
		_start_step(c, v)


## Gone with the time of day (a spirit at dawn, a human at dusk): leaves after fading out.
func _leave_soon(c: MarketCharacter) -> void:
	if not walking.has(c):
		return
	for bench: PlacePiece in _benches_taken.keys():
		if _benches_taken[bench] == c:
			_benches_taken.erase(bench)
	for key: String in _spots_taken.keys():
		if _spots_taken[key] == c:
			_spots_taken.erase(key)
	_forget_offer(c)
	market.present_ids.erase((walking[c].profile as CustomerProfile).character.id)
	walking.erase(c)
	get_tree().create_timer(MarketCharacter.PRESENCE_SECONDS + 0.2).timeout.connect(func() -> void:
		if is_instance_valid(c):
			c.queue_free())


## The tier's look and arrival on a customer (rarity Phase B).
func _present(profile: CustomerProfile, c: MarketCharacter) -> void:
	var crowd: Array[MarketCharacter] = []
	for other: MarketCharacter in walking.keys():
		if is_instance_valid(other) and other != c:
			crowd.append(other)
	var ctx := ArrivalContext.for_profile(profile, crowd, market.lighting, market.camera)
	ctx.ui_parent = market.menu.layer if market.menu != null else null
	CustomerRarity.present(profile, c, ctx)


## A buy spot moved out in front of the building's footprint when it lies inside it (bigger levels, wide counters).
func _outside(slot: BuildingSlot, spot: Vector3) -> Vector3:
	var node := market.building_nodes.get(slot.id) as Node3D
	if node == null:
		return spot
	if not _footprints.has(slot.id) or _footprints[slot.id][0] != slot.level:
		var foot: Rect2 = WalkCheck.footprint(node)
		_footprints[slot.id] = [slot.level, foot.grow(-0.4) if foot.size.x > 1.0 and foot.size.y > 1.0 else foot]
	var rect: Rect2 = _footprints[slot.id][1]
	var to_local: Transform3D = node.global_transform.affine_inverse()
	for i: int in 12:
		var local: Vector3 = to_local * spot
		if not rect.has_point(Vector2(local.x, local.z)):
			break
		spot += slot.front() * 0.25
	return spot
