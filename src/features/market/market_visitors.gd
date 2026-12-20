class_name MarketVisitors
extends Node
## The market's customers: every few seconds someone comes in, a human by day and a spirit by night, picked by their
## tier's share (rarity.md section 1) with their tier's arrival (CustomerRarity). Customers come only while the market
## is open (game-flow v4, D102: the player opens it, for 24 minutes at most); when it closes, everyone goes home.
## At a place that sells the player's goods (a stall, store or restaurant) they **line up in a queue** on the path in
## front of its counter (game-flow 3.2): the first in line is served by the place's sellers on their own, or by the
## player (clicking a waiting customer, or Serve); served, they pay and go on. Each waits only so long (their
## patience): too slow, and they walk away with a sad face. At the town's other businesses they just drop in. Then
## maybe a bench, maybe a second place, and off home.

const MAX_VISITORS: int = 7
const SPAWN_EVERY: Vector2 = Vector2(2.0, 4.5)  # (seconds between arrivals for a town of pull 12: D219)
const BUY_SECONDS: Vector2 = Vector2(3.0, 5.0)
const SIT_SECONDS: Vector2 = Vector2(6.0, 11.0)
const SIT_CHANCE: float = 0.2
const SECOND_STORE_CHANCE: float = 0.45  # (a market session: shopping more than strolling, D102)
const NEAR: float = 0.12
## The places along a store's front where customers stand (metres across), one customer each.
const SPOTS: Array[float] = [-0.6, 0.0, 0.6]
## How far in front of the buy spot a customer lines up before stepping to the counter.
const APPROACH: float = 1.6
## The queue (D102): the space between people in line, the longest line (more go elsewhere), how long they wait
## (seconds, more for rarer customers), how long paying takes, and a seller's pace (seconds a customer, at level 1).
const QUEUE_GAP: float = 0.9
const MAX_QUEUE: int = 6
const PATIENCE: Vector2 = Vector2(30.0, 45.0)
const PAY_SECONDS: float = 1.4
## D269 (the owner, 11 Dec: "a progress of selling, 4–5 s each customer; upgrading speeds it up; a crowded town needs
## upgraded or more stalls"): each sale takes SALE_SECONDS at a level-1 place, 12% less a level (to 40%); hired sellers
## make it quicker still.
const SALE_SECONDS: float = 5.0
var _serve_total: Dictionary = {}  # store -> this sale's full time
## store id -> the customers in its line, first to last.
var queues: Dictionary = {}
var _serve_in: Dictionary = {}
var _serve_for: Dictionary = {}  # store -> the customer this sale is for (the owner, 12 Dec: the bar was not right)
## A customer walked away from a line (the game counts it): store id.
signal walked_away(store: String, c: MarketCharacter)
## A customer was served at a store's counter (the game sells to them): store slot, profile, character.
signal served(slot: BuildingSlot, profile: CustomerProfile, c: MarketCharacter)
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


## D841: the island's people who come over on the ship as customers, once their place is restored (not in the
## Customer Book: its pages are the town's 24 and the spirits' 24).
const ISLANDERS: String = "res://data/customers_island"


func _ready() -> void:
	rng.randomize()
	profiles = RarityTest.load_profiles()
	profiles.append_array(CustomerBook.load_profiles(ISLANDERS))  # (D841: not in the Book; they come on the ship)


func _process(delta: float) -> void:
	if market == null or market.layout == null:
		return
	var building: bool = market.play != null and market.play.builder != null and market.play.builder.active
	# (build mode: no one is shown or moves: PlaceBase.set_people_shown, the owner 12 Dec; here only no one new comes.
	# The walking ones were stopped here and those that left the walk mid-build, into a queue or a seat, were never
	# started again: they stood frozen after Done.)
	if building:
		return
	_next_in -= delta
	if not is_open():
		if not walking.is_empty():
			send_home()
		_next_in = 1.0
	elif not market.game.giant.is_empty():  # (D1151: while a giant visits, no customer comes)
		_next_in = 1.0
	elif _next_in <= 0.0:
		_next_in = rng.randf_range(SPAWN_EVERY.x, SPAWN_EVERY.y) * 3.0 / (1.0 + pull() / 6.0) / _crowd()  # (v5: a bigger town draws more, more often)
		if walking.size() * 2 < max_visitors():
			_next_in *= 0.5  # (D592: a town far under what it draws fills again sooner)
		if walking.size() < max_visitors() and not market.layout.buildings.is_empty() and market.layout.walk_points.size() > 1:
			var profile: CustomerProfile = pick_profile(market.is_night())
			if profile != null and not market.busy_ids.has(profile.character.id):  # (not one already at work: D293)
				spawn(profile)
	for c: MarketCharacter in walking.keys():
		if not is_instance_valid(c):
			walking.erase(c)
			continue
		_advance(c, walking[c], delta)
	_sellers_serve(delta)


## Is this person in town as a customer now? (Strolling townsfolk can still come shopping: they step out of the
## stroll first.)
func _shopping(id: StringName) -> bool:
	var c := market.present_ids.get(id) as MarketCharacter
	if c != null and is_instance_valid(c) and c.has_meta(&"keeper"):
		return true  # (D216: at work in her shop: she doesn't come shopping meanwhile)
	return c != null and is_instance_valid(c) and walking.has(c)


## Is the market open (customers come)? Without a game (look-dev, captures) it always is.
func is_open() -> bool:
	return market == null or market.game == null or MarketRules.market_open(market.game) \
		or (market.game.tutorial_active and market.game.market_open_at > 0)  # (the tutorial's day runs on past 24 minutes)


## The market closed: everyone still in town fades away home.
func send_home() -> void:
	queues.clear()
	for c: MarketCharacter in walking.keys():
		if is_instance_valid(c):
			c.leaving = true
			_leave_soon(c)


## How many customers walk the town at once: more residents, more customers (game-flow.md section 2).
## v5 (D219, the owner: "the more homes, stalls and decorations, the more customers come"): the town's pull is its
## places to buy (stalls, stores, restaurants), its residents and its atmosphere; the crowd and how often people come
## grow with it.
## D592 (the owner: "the customers in town depend on the stalls, stores, restaurants and attractions, each bringing
## some by its kind: a home's 2 citizens, 2 customers; a level 1 vegetable stall 3, each level +1; at most 48 at once;
## when one is done buying or eating they go, and another comes"): each place to buy brings CUSTOMERS_BY[kind] and
## one more a level above the first, each attraction its share, each citizen one; never more than MAX_IN_TOWN.
## D1079 (the owner: "since people walk anywhere now, the people in town up to 100"): customers up to 80, with the
## townsfolk strolling (TownFolk.DAY_COUNT, 20) at most 100 in all
const MAX_IN_TOWN: int = 100 - TownFolk.DAY_COUNT
const CUSTOMERS_BY: Dictionary = {"stall": 3, "store": 4, "restaurant": 4, "attraction": 2}
const CUSTOMERS_A_LEVEL: int = 1
static var _kind_of_town: Dictionary = {}  # town type id -> "stall" | "store" | "restaurant"


func max_visitors() -> int:
	if market == null or market.game == null:
		return MAX_VISITORS
	return clampi(customers_drawn(), 0, MAX_IN_TOWN)  # (D595: nothing built, no one comes)


## How many customers the town draws now (before the limit): its places, attractions and citizens.
func customers_drawn() -> int:
	var game: GameState = market.game
	if _kind_of_town.is_empty():
		for d: BuildPieceData in MarketGrid.all_pieces():
			if d.town != &"":
				match int(d.category):
					BuildPieceData.Category.STALL: _kind_of_town[d.town] = "stall"
					BuildPieceData.Category.STORE: _kind_of_town[d.town] = "store"
					BuildPieceData.Category.RESTAURANT: _kind_of_town[d.town] = "restaurant"
	var n: int = game.residents.size()
	for slot: BuildingSlot in market.layout.buildings:
		var t: TownBuildingData = game.lot_type(slot.id)
		if t == null or t.kind != TownBuildingData.Kind.SHOP:
			continue
		var kind: String = String(_kind_of_town.get(t.id, "restaurant" if MarketRules.RESTAURANTS.has(String(t.id)) else "stall"))
		n += int(CUSTOMERS_BY[kind]) + CUSTOMERS_A_LEVEL * maxi(0, game.building_level(&"market", slot.id, 1) - 1)
	n += int(CUSTOMERS_BY["attraction"]) * game.built_now("attraction")
	return n


## The town's pull: each place to buy 1.5, each resident 1, each 15 atmosphere 1.
func pull() -> float:
	if market == null or market.game == null or market.layout == null:
		return 5.0
	var shops: int = market.layout.buildings.filter(func(b: BuildingSlot) -> bool: return b.in_menu).size()
	return 1.5 * shops + market.game.residents.size() + market.atmosphere_cached / 15.0


## Rush hours and fair days bring crowds (D93).
func _crowd() -> float:
	var f: float = 1.0
	if market.lighting != null and Extras.rush(market.lighting.hour()):
		f *= Extras.RUSH_FACTOR
	if market.game != null and Extras.is_fair(int(market.game.today.get("day", 0))):
		f *= Extras.FAIR_FACTOR
	if market.game != null and TempleRules.firefly_evening(market.game) and market.lighting != null \
			and market.lighting.current != null and market.lighting.current.lantern_glow > 0.5:
		f *= TempleRules.FIREFLY_CROWD  # (D918: a firefly evening: more come at night)
	if market.game != null:
		f *= MarketMood.effect(market.game, "customers")  # (polish-05 §6, D1246: a grumpy town draws fewer)
		f *= SeaTrade.tourist_crowd(market.game)  # (polish-05 §4, D1250: the liner's tourists while it is in port)
	return f


## A customer for now: spirits at night, humans by day, weighted by their tier's base share. By day, mostly the
## town's residents; travellers too, more of them with more atmosphere.
func pick_profile(night: bool) -> CustomerProfile:
	var shopping: Array[CustomerProfile] = []  # (everyone already in town as a customer: never twice)
	for v: Dictionary in walking.values():
		shopping.append(v.profile)
	if not night and market != null and market.game != null and not market.game.residents.is_empty() and rng.randf() < 0.7:
		var homes: Array = profiles.filter(func(p: CustomerProfile) -> bool:
			return market.game.residents.has(String(p.id)) and not _shopping(p.character.id) and not shopping.has(p))
		if not homes.is_empty():
			var home: CustomerProfile = homes[rng.randi() % homes.size()]
			if rng.randf() < OrderRules.visit_weight(market.game, home):  # (less while away after a run-out order)
				return home
	var here: Array[CustomerProfile] = []
	for v: Dictionary in walking.values():
		here.append(v.profile)
	_measure()
	var pool: Array[CustomerProfile] = profiles.filter(func(p: CustomerProfile) -> bool:
		return p.night == night and not here.has(p) and (market == null or not _shopping(p.character.id)))  # (each once)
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


## Who is likely today (game-flow 3.1's preview: decorations, the moon and the visit rules decide): the most likely
## day customers and night spirits, by their weight.
func likely(day_count: int, night_count: int) -> Array[CustomerProfile]:
	_measured_at = -100.0
	_measure()
	var boost: float = (market.atmosphere_cached if market != null else 0) / 60.0
	var out: Array[CustomerProfile] = []
	for night: bool in [false, true]:
		var pool: Array[CustomerProfile] = profiles.filter(func(p: CustomerProfile) -> bool: return p.night == night and _weight(p, boost) > 0.0)
		pool.sort_custom(func(a: CustomerProfile, b: CustomerProfile) -> bool:
			var wa: float = _weight(a, boost) * (1.0 + 0.4 * int(a.tier.tier))  # (the rarer ones are the news)
			var wb: float = _weight(b, boost) * (1.0 + 0.4 * int(b.tier.tier))
			return wa > wb if wa != wb else String(a.id) < String(b.id))
		out.append_array(pool.slice(0, night_count if night else day_count))
	return out


func _weight(p: CustomerProfile, boost: float) -> float:
	var w: float = p.tier.base_share * (1.0 + boost * int(p.tier.tier) * 0.5)
	if market != null and market.game != null and int(p.tier.tier) >= 2 and StaffSkills.anyone(market.game, "house_luck"):
		w *= StaffSkills.HOUSE_LUCK  # (D527: Zashiki-warashi brings luck: the rarer ones come more often)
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
	if p.conditions != null and p.conditions.moon == &"full" and not MarketRules.full_moon(int(market.game.today.get("day", 0))):
		return false  # (full moon only: rarity.md)
	if p.conditions != null:  # (D841: an islander comes over on the ship once their place on the island is restored)
		for need: String in p.conditions.needs:
			if need.begins_with("island:") and not IslandRules.restored(market.game, need.trim_prefix("island:")):
				return false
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
			or (game.rules != null and (game.rules as MarketRules).player_orders() >= MarketRules.order_room(game) and game.staff.is_empty()):
		return
	for o: Variant in game.taken:
		if String((o as Dictionary).who) == String(profile.id):
			return
	if game.requests.has(String(profile.id)):  # (D1046, the owner: "one with a neighbour's wish brings no order too")
		return
	if rng.randf() >= OrderRules.OFFER_CHANCE or game.offers.size() >= 3:
		return
	var regular: bool = game.residents.has(String(profile.id))  # (special requests: regulars and rarer customers, v4 4)
	# (D920, the owner: "why do the night customers have no orders?": spirits are never residents, and most are common
	# or uncommon, so the night never asked for anything: every night spirit may bring an order)
	if not regular and not profile.night and (profile.tier == null or int(profile.tier.tier) < 2):
		return
	var offer: Dictionary = OrderRules.make(game, profile, rng)
	if not offer.is_empty():
		offer["told"] = MarketRules.talked(game, String(profile.id))  # (D1194; D1220: talked once, told for good)
		game.offers[String(profile.id)] = offer


func _forget_offer(c: MarketCharacter) -> void:
	if market.game != null and walking.has(c):
		market.game.offers.erase(String((walking[c].profile as CustomerProfile).id))


## Someone comes in by the gate: their plan is a store (or two), maybe a bench, and the way out.
## D766: `to`: the shop they walk to first (a customer coming to ask at the Import shop).
func spawn(profile: CustomerProfile, to: BuildingSlot = null) -> MarketCharacter:
	var data: CastCharacterData = profile.character
	var strolling := market.present_ids.get(data.id) as MarketCharacter
	if strolling != null and is_instance_valid(strolling) and not walking.has(strolling) and market.town_folk != null:
		strolling.leaving = true  # (out of the stroll, into the shops)
		market.town_folk._leave(strolling)
	var layout: PlaceLayout = market.layout
	var c := MarketCharacter.new()
	c.name = "%s_%d" % [data.id, Time.get_ticks_msec()]
	c.set_meta(&"voice_id", data.id)
	c.model_scene = data.model
	c.colour_texture = data.colour_texture  # (D834)
	c.lighting = market.lighting
	c.walk_speed = data.walk_speed_m_s
	c.pause_seconds = 0.0
	c.still_face = data.still_face
	if not data.special_face.is_empty():
		c.special_face = MarketCharacter.FaceExpression.get(String(data.special_face), MarketCharacter.FaceExpression.HAPPY)
	c.shadow_size = 0.42 * data.height_m
	c.shown = MarketCharacter.Shown.NIGHT if profile.night else MarketCharacter.Shown.DAY
	c.set_meta(&"profile_id", String(profile.id))  # (D1029: who it is, for what it may carry)
	c.position = layout.gate_point + Vector3(0, 0, rng.randf_range(-0.6, 0.6))
	market.add_child(c)
	if not data.effects.is_empty():
		c.add_child(SpiritEffects.from_data(data))
	c.presence_turned.connect(func(appearing: bool) -> void:
		if not appearing:
			_leave_soon(c))
	var tourist: bool = market.game != null and TouristLook.picks(market.game, profile.night, rng.randf())
	if tourist:
		TouristLook.dress(c)  # (D1317: one of the liner's tourists, a camera in hand)
	var plan: Array[Dictionary] = []
	# D535 (the owner: "rain or snow: 40% of the town's customers have an umbrella, some stay without, others go and buy
	# one and use it"): their own umbrella, open from the start; of the rest, half go to the umbrella shop first
	# D1029 (the owner: "this NPC needs no umbrella: he is already an umbrella"): the karakasa (an umbrella spirit) never
	# carries one, nor goes to buy one; the rain doesn't trouble him
	var wet: bool = _wet() and not String(profile.id).contains("karakasa")
	var own_umbrella: bool = wet and rng.randf() < RAIN_OWN_UMBRELLA
	var first: BuildingSlot = to if to != null else _choose_store()
	if to == null and tourist and rng.randf() < SOUVENIR_FIRST:  # (D1318: tourists look for souvenirs first)
		var gifts: BuildingSlot = _souvenir_store()
		if gifts != null:
			first = gifts
	if to == null and wet and not own_umbrella and rng.randf() < RAIN_BUY_UMBRELLA:
		var shop: BuildingSlot = _umbrella_shop()
		if shop != null:
			first = shop
	# (they come in from a street near where they are going, not all the way from the gate)
	if not layout.walk_points.is_empty():
		var near: PackedInt32Array = PackedInt32Array()
		var goal := Vector2(first.position.x, first.position.z)
		for i: int in layout.walk_points.size():
			var d: float = layout.walk_points[i].distance_to(goal)
			if d > 6.0 and d < 16.0:
				near.append(i)
		if not near.is_empty():
			var w: Vector2 = layout.walk_points[near[rng.randi() % near.size()]]
			c.position = Vector3(w.x + rng.randf_range(-0.6, 0.6), 0, w.y + rng.randf_range(-0.6, 0.6))
			if market.on_deck(w.x, w.y) or market.on_deck(c.position.x, c.position.z):
				c.position = Vector3(w.x, 0, w.y)  # (polish-02 #16: on a deck, its middle)
	_last = c.position
	plan.append_array(_visit_store(first, c))
	if rng.randf() < SECOND_STORE_CHANCE:
		var other: BuildingSlot = _choose_store()
		if other != first:
			plan.append_array(_visit_store(other, c))
	plan.append_array(_pray_steps(c, profile))  # (D830: now and then to a temple: an offering bought near it, a prayer)
	var carry: bool = own_umbrella or (not wet and rng.randf() < _carry_chance())  # (#39: they brought their own umbrella, fan or hat)
	if own_umbrella:
		var held: Node3D = _held_umbrella(profile.character.height_m)
		var bought := Node3D.new()
		bought.name = "OwnUmbrella"  # (D535: they came with it; D715: a good bought later goes in the other hand)
		bought.add_child(held)
		c.add_child(bought)
		_umbrella_in_hand(c, held, profile.character.height_m)  # (D591)
	if rng.randf() < SIT_CHANCE:  # (#39: in rain or snow, only a sheltered bench unless they brought an umbrella)
		plan.append_array(_sit_on_a_bench(c, not carry and market.game != null and not WeatherRules.open_seats(market.game.now())))
	var out_to := Vector2(layout.gate_point.x, layout.gate_point.z)
	if layout.walk_points.size() > 2:  # (off down a street nearby, as if going home)
		out_to = layout.walk_points[layout.nearest_point(Vector2(_last.x, _last.z) + Vector2(rng.randf_range(-10, 10), rng.randf_range(-10, 10)))]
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
	walking[c] = {"profile": profile, "plan": plan, "step": 0, "wait": 0.0, "acting": false,
		"carry": carry}
	_maybe_offer(profile)
	_present(profile, c)
	_start_step(c, walking[c])
	return c


## Where a customer goes first: in the game, one of the three stores most of the time when it has goods on its
## shelves (that is where the player's goods sell); otherwise any business in town.
## D501: the longest line at a place: one more with Masa's booming voice.
func max_queue(store: String) -> int:
	return MAX_QUEUE + (1 if StaffSkills.at_store(market.game, store, "booming_voice") else 0)


func _choose_store() -> BuildingSlot:
	var layout: PlaceLayout = market.layout
	if market.game != null and rng.randf() < 0.85:  # (most come to buy the player's goods: D102)
		var stocked: Array[BuildingSlot] = layout.buildings.filter(func(b: BuildingSlot) -> bool:
			return b.in_menu and sellable(String(b.id)) and line_length(String(b.id)) < max_queue(String(b.id)))
		# (D798, the owner: "when goods are on sale, customers go to that shop to buy them first: push the sale"): when
		# shops have goods on sale, most customers go to one of them first: 45% at 10% off, up to 85% at 90% off, the
		# one with the most off likelier; the rest choose as before
		var on_sale: Array[BuildingSlot] = stocked.filter(func(b: BuildingSlot) -> bool: return PriorityRules.draw(market.game, String(b.id)) > 1.0)
		if not on_sale.is_empty():
			var most: float = 0.0
			for b: BuildingSlot in on_sale:
				most = maxf(most, PriorityRules.draw(market.game, String(b.id)))
			var off: float = (most - 1.0) / PriorityRules.SALE_DRAW  # (the biggest discount, 0..0.9)
			if rng.randf() < 0.4 + off * 0.5:
				var total_s: float = 0.0
				for b: BuildingSlot in on_sale:
					total_s += PriorityRules.draw(market.game, String(b.id))
				var roll_s: float = rng.randf() * total_s
				for b: BuildingSlot in on_sale:
					roll_s -= PriorityRules.draw(market.game, String(b.id))
					if roll_s <= 0.0:
						return b
				return on_sale.back()
		if not stocked.is_empty():  # (D221: the places holding what the weather calls for draw three times the people)
			var wanted: Array[String] = Demand.wanted(market.game.now())
			var weights: Array[float] = []
			var total: float = 0.0
			for b: BuildingSlot in stocked:
				var shelf: Dictionary = market.game.stock.get(String(b.id), {})
				var w: float = 3.0 if shelf.keys().any(func(k: Variant) -> bool: return wanted.has(String(k))) else 1.0
				# (D530, the owner: "the umbrella shop draws more customers when it rains or snows")
				var lt: TownBuildingData = market.game.lot_type(b.id)
				if lt != null and String(lt.id) == "umbrella" and not WeatherRules.open_seats(market.game.now()):
					w *= UMBRELLA_RAIN_DRAW
				w *= PriorityRules.draw(market.game, String(b.id))  # (D757: a good on sale draws people, the more off the more)
				for skill: String in ["crowd_puller", "booming_voice"]:  # (D501: Ryo and Masa draw more people)
					if StaffSkills.at_store(market.game, String(b.id), skill):
						w *= StaffSkills.CROWD_DRAW
				weights.append(w)
				total += w
			var roll: float = rng.randf() * total
			for i: int in stocked.size():
				roll -= weights[i]
				if roll <= 0.0:
					return stocked[i]
			return stocked.back()
	# (D530, the owner: "customers only buy at stalls, stores, restaurants": never at a home, the inn, a service)
	var selling: Array[BuildingSlot] = layout.buildings.filter(func(b: BuildingSlot) -> bool: return b.in_menu)
	if not selling.is_empty():
		return selling[rng.randi() % selling.size()]
	return layout.buildings[rng.randi() % maxi(1, layout.buildings.size())]


const UMBRELLA_RAIN_DRAW: float = 3.0
## D1318: how often a tourist goes first to a shop with souvenirs on its shelf (when there is one).
const SOUVENIR_FIRST: float = 0.7


## A shop selling the player's goods with a souvenir on its shelf and room in its line (null: none).
func _souvenir_store() -> BuildingSlot:
	var found: Array[BuildingSlot] = market.layout.buildings.filter(func(b: BuildingSlot) -> bool:
		return b.in_menu and line_length(String(b.id)) < max_queue(String(b.id)) and TouristLook.shelf_has_souvenir(market.game, String(b.id)))
	return found[rng.randi() % found.size()] if not found.is_empty() else null


## The legs of a store visit: along the street to the front of the store, to the buy spot, buy, back to the street.
func _visit_store(slot: BuildingSlot, c: MarketCharacter) -> Array[Dictionary]:
	if slot.in_menu and market.game != null:
		return _join_line(slot)
	if market.game != null:
		return []  # (D530: nothing is bought at a place that doesn't sell: they walk on)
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


## The legs of a queue visit (D102): along the street to the front of the place, then into its line.
func _join_line(slot: BuildingSlot) -> Array[Dictionary]:
	var head: Vector3 = queue_spot(slot, 0)
	var tail: Vector3 = queue_spot(slot, MAX_QUEUE)
	var steps: Array[Dictionary] = []
	for p: Vector2 in market.layout.path(Vector2(_last.x, _last.z), Vector2(tail.x, tail.z)):  # (along the streets)
		steps.append({"go": Vector3(p.x, 0, p.y)})
	_last = head + slot.front() * 0.6
	steps.append({"queue": slot})
	return steps


## Where the i-th in a place's line stands: the counter's spot, then back along its front.
## D1185 (the owner: "the customers line up in front of the staff; with no staff in front of the store, as now, so the
## models don't overlap"): a seller at work there (GamePlay sets the slot's "seller_at" while one is shown) heads the
## line: it starts a step in front of them.
const BEFORE_SELLER: float = 0.85


func queue_spot(slot: BuildingSlot, i: int) -> Vector3:
	if slot.has_meta(&"seller_at"):
		var s: Vector3 = slot.get_meta(&"seller_at")
		return _outside(slot, s + slot.front() * BEFORE_SELLER) + slot.front() * (QUEUE_GAP * i)
	return _outside(slot, slot.buy_spot(slot.level)) + slot.front() * (QUEUE_GAP * i)


## How many wait at a place.
func line_length(store: String) -> int:
	return (queues.get(store, []) as Array).size()


## The first in line is served (by the player or a seller): false if nobody is ready at the counter.
## D1139: a building smashed by a giant: everyone waiting in its line gives up and goes.
func close_line(store: String) -> void:
	var line: Array = queues.get(store, [])
	for c: Variant in line.duplicate():
		if is_instance_valid(c) and walking.has(c):
			(c as MarketCharacter).leaving = true
			_leave_soon(c)
	queues.erase(store)


func serve(store: String) -> bool:
	var line: Array = queues.get(store, [])
	if line.is_empty():
		return false
	var c: MarketCharacter = line[0]
	if not is_instance_valid(c) or not walking.has(c):
		line.pop_front()
		return false
	var v: Dictionary = walking[c]
	var step: Dictionary = (v.plan as Array)[int(v.step)]
	if is_restaurant(step.queue):
		return seat_first(store)  # (v5, D220: the player seats them; they eat and pay at their table)
	line.pop_front()
	v["paying"] = PAY_SECONDS
	if is_food_stall(step.queue) or eat_in(step.queue):  # (item 14: they sit down to eat what they bought; D726: drinks too)
		_plan_meal(c, v, step.queue)
	if market.game != null:  # (the Queue tab: how long people waited, game-flow 3.3)
		market.game.tally_in("wait_sum", store, int(Time.get_ticks_msec() / 1000.0 - float(v.get("joined", 0.0))))
		market.game.tally_in("served_at", store)
	c.walk(PackedVector3Array())
	c.face_point = queue_spot(step.queue, 0) - (step.queue as BuildingSlot).front()
	c.play_action(&"buy")
	celebrate(c)
	_reline(store)
	served.emit(step.queue, v.profile, c)
	if market.game != null and market.play != null:
		market.play.customer_bought(market, step.queue, v.profile, c)  # (D534: what they bought is used once the sale is accepted)
	return true


## D534 (the owner: "not enough ingredients for an umbrella, yet the customer buys one and uses it; check the other
## places too"): whether a place has something to sell now: a stall that makes its goods (a restaurant, the umbrella
## shop…) enough materials for at least one; any other its shelf not empty.
func sellable(store: String) -> bool:
	if market.game == null or not market.game.giant.is_empty() or market.game.damaged.has(store):  # (D1126, D1139)
		return false
	var t: TownBuildingData = market.game.lot_type(StringName(store))
	if t != null and StallKitchen.is_kitchen(market.game, t.id):
		return not StallKitchen.servable(market.game, store).is_empty()
	return market.game.stock_total(StringName(store)) > 0


## D534: after the rules accepted the sale: the buyer uses what they bought (GamePlay.customer_bought).
## D536 (the owner: "they hold in hand the exact food or drink they bought"): `item` is the very good sold: a goods
## stall's buyer uses it now; a food buyer holds it while eating (_start_meal).
func use_bought(c: MarketCharacter, slot: BuildingSlot, item: String) -> void:
	if not walking.has(c):
		return
	var t: TownBuildingData = market.game.lot_type(slot.id) if market.game != null else null
	if t != null and t.take_away:
		_open_umbrella(c, walking[c], slot, item)
	elif not item.is_empty():
		walking[c]["meal_item"] = item


## D536: a restaurant's diner eats before paying: the dish is chosen as they sit (one the kitchen can make now), held
## while eating, and the one they pay for (GamePlay.customer_bought takes it first).
func _choose_dish(v: Dictionary, slot: BuildingSlot) -> void:
	if market.game == null:
		return
	var can: Array[RecipeData] = StallKitchen.servable(market.game, String(slot.id))
	if can.is_empty():
		var on: Dictionary = market.game.stock.get(String(slot.id), {})
		var shelf: Array = on.keys().filter(func(k: Variant) -> bool: return int(on[k]) > 0)
		if not shelf.is_empty():
			v["meal_item"] = String(shelf[rng.randi() % shelf.size()])
		return
	v["meal_item"] = String(can[rng.randi() % can.size()].output)


## D530, D531 (the owner: "after buying at these stores, customers use it right away, in many colours, so the player
## sees it in the game"): what a buyer does with it at once: an umbrella opened over their head (ten colours, some a
## bull's-eye ring), a mask worn on the side of the head, a fan waved by the face, the rest carried in the hand (a
## lantern glows by night). What they hold is one of the place's own goods.
## D533 (the owner: "the NPC holds the umbrella: detailed, an old Japanese umbrella, many colours"): the paper and its
## band, in pairs (a janome: a dark paper with a pale ring; plain ones with a ring of their own colour).
const UMBRELLA_COLOURS: Array = [[Color(0.84, 0.24, 0.20), Color(0.96, 0.93, 0.86)], [Color(0.18, 0.24, 0.46), Color(0.95, 0.93, 0.88)],
	[Color(0.12, 0.10, 0.10), Color(0.80, 0.18, 0.16)], [Color(0.86, 0.60, 0.26), Color(0.42, 0.26, 0.14)],
	[Color(0.30, 0.48, 0.32), Color(0.94, 0.90, 0.78)], [Color(0.50, 0.24, 0.46), Color(0.96, 0.92, 0.86)],
	[Color(0.94, 0.62, 0.68), Color(0.98, 0.95, 0.92)], [Color(0.30, 0.52, 0.72), Color(0.86, 0.66, 0.30)],
	[Color(0.88, 0.44, 0.16), Color(0.14, 0.12, 0.12)], [Color(0.22, 0.52, 0.52), Color(0.96, 0.92, 0.80)],
	[Color(0.46, 0.16, 0.24), Color(0.86, 0.70, 0.32)], [Color(0.96, 0.94, 0.88), Color(0.80, 0.18, 0.16)]]
const HELD_UMBRELLA: String = "res://assets/models/world/held_wagasa_a.glb"
static var _two_sided_cache: Dictionary = {}  # (D1208: a shader -> its copy drawn on both sides)


## D1208: the same shader, drawn on both sides of its faces (made once per shader).
static func _two_sided(sh: Shader) -> Shader:
	if _two_sided_cache.has(sh):
		return _two_sided_cache[sh]
	var copy := Shader.new()
	var code: String = sh.code
	var re := RegEx.new()
	re.compile("render_mode([^;]*);")
	var m: RegExMatch = re.search(code)
	if m != null:
		var modes: String = m.get_string(1).replace("cull_back", "").replace("cull_front", "")
		code = code.substr(0, m.get_start()) + "render_mode" + modes + ", cull_disabled;" + code.substr(m.get_end())
	else:
		code = code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;")
	copy.code = code
	_two_sided_cache[sh] = copy
	return copy
static var _umbrella_scene: PackedScene


## D533: the detailed wagasa, held in the right hand (its grip at the hand, tilted a little back over the head),
## its paper and band in one of the colour pairs.
func _held_umbrella(tall: float) -> Node3D:
	if _umbrella_scene == null:
		_umbrella_scene = load(HELD_UMBRELLA) as PackedScene
	var u: Node3D = _umbrella_scene.instantiate() as Node3D
	var pair: Array = UMBRELLA_COLOURS[rng.randi() % UMBRELLA_COLOURS.size()]
	for n: Node in u.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		# (D1195, the owner: "zoomed out, the umbrella turns into this: keep its shape when zoomed out"): its import's
		# simpler LODs flattened it to a disc of spokes from afar; always its full shape (a small mesh: cheap)
		mi.lod_bias = 100.0
		for i: int in mi.mesh.get_surface_count() if mi.mesh != null else 0:
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m == null:
				continue
			var nm: String = String(m.resource_name)
			if nm.begins_with("WagasaPaper") or nm.begins_with("WagasaBand"):
				var dup: BaseMaterial3D = m.duplicate() as BaseMaterial3D
				dup.albedo_color = pair[0] if nm.begins_with("WagasaPaper") else pair[1]
				mi.set_surface_override_material(i, dup)
	ToonMaterials.apply(u)
	# (D1208, the owner: "zoomed out, the umbrellas still look weird, not full like the original": the toon shader
	# draws front faces only, and the paper's panels are single sheets: from above, the paper vanished and only its
	# band showed): the umbrella's toon materials drawn on both sides
	for n2: Node in u.find_children("*", "MeshInstance3D", true, false):
		var mi2 := n2 as MeshInstance3D
		for i2: int in mi2.mesh.get_surface_count() if mi2.mesh != null else 0:
			var sm := mi2.get_active_material(i2) as ShaderMaterial
			if sm != null and sm.shader != null and not sm.shader.code.contains("cull_disabled"):
				var two := sm.duplicate() as ShaderMaterial
				two.shader = _two_sided(sm.shader)
				mi2.set_surface_override_material(i2, two)
	MeshMerge.merge(u, true)  # (D955: its 166 parts (panels, ribs, spokes) one mesh per material: ~11)
	var k: float = maxf(0.9, tall * 0.95)
	u.scale = Vector3.ONE * k
	u.position = Vector3(0.2, tall * 0.55 - 0.09 * k, 0.1)  # (the grip in the hand, the canopy clear of the head)
	u.rotation = Vector3(-0.18, 0.0, -0.12)  # (tilted back, a little out from the head)
	return u
const USE_STYLE: Dictionary = {"umbrella": "umbrella", "masks": "mask", "fans_kites": "fan"}  # (else carried)


func _open_umbrella(c: MarketCharacter, v: Dictionary, slot: BuildingSlot, item: String) -> void:
	if String(c.name).to_lower().contains("karakasa") or String(c.get_meta(&"profile_id", "")).contains("karakasa"):
		return  # (D1029: an umbrella himself: none in hand)
	var t: TownBuildingData = market.game.lot_type(slot.id) if market.game != null else null
	if t == null or c.get_node_or_null("Bought") != null:
		return
	var style0: String = String(USE_STYLE.get(String(t.id), "carry"))
	if style0 == "umbrella" and c.get_node_or_null("OwnUmbrella") != null:
		return  # (an umbrella already in hand: not a second)
	if item.is_empty() or Icons.get_icon(item) == null:
		return  # (D536: the very good they bought, or nothing)
	var style: String = String(USE_STYLE.get(String(t.id), "carry"))
	var tall: float = (v.profile as CustomerProfile).character.height_m if v.has("profile") else 1.0
	var u := Node3D.new()
	u.name = "Bought"
	var in_hand: Node3D = null  # (D591: the umbrella or the carried good goes in the hand)
	if style == "umbrella":
		v["carry"] = true  # (sheltered: they may sit out in the rain)
		in_hand = _held_umbrella(tall)
		u.add_child(in_hand)
	else:
		var sp := Sprite3D.new()
		sp.texture = Icons.get_icon(item)
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.shaded = false
		var size: float = 0.38 if style == "carry" else 0.32
		sp.pixel_size = size / 256.0
		match style:
			"mask":  # (worn on the side of the head, festival style)
				sp.position = Vector3(-0.16, tall * 0.9, 0.12)
			"fan":  # (by the face, fanning)
				sp.position = Vector3(0.22, tall * 0.75, 0.14)
				var t2 := sp.create_tween().set_loops()
				t2.tween_property(sp, ^"position:x", 0.3, 0.18).set_trans(Tween.TRANS_SINE)
				t2.tween_property(sp, ^"position:x", 0.22, 0.18).set_trans(Tween.TRANS_SINE)
			_:  # (in the hand)
				sp.position = Vector3(0.3, tall * 0.45, 0.12)
				in_hand = sp
		if String(t.id) == "lantern_shop" and market.lighting != null and market.lighting.current != null and market.lighting.current.lantern_glow > 0.3:
			sp.modulate = Color(1.4, 1.2, 0.9)  # (lit by night)
		u.add_child(sp)
	c.add_child(u)
	u.scale = Vector3.ONE * 0.05
	u.create_tween().tween_property(u, ^"scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if in_hand != null and style == "umbrella":
		_umbrella_in_hand(c, in_hand, tall)
	elif in_hand != null:
		in_hand.position = Vector3(0.0, 0.1, 0.06)  # (the good just above the fist)
		var hand: HandHold = c.hold_item(u, in_hand, 1.0)
		# (D715, the owner: "food and drink are held in the hand, not a box like the vegetable store's": in a hand, no
		# paper bag at the hip)
		var it: ItemData = market.game.items.get(StringName(item)) as ItemData if market.game != null else null
		if hand != null and it != null and it.kind == ItemData.Kind.PRODUCT:
			var bag: Node = c.get_node_or_null("ShoppingBag")
			if bag != null:
				bag.queue_free()


## D591: the wagasa in the hand: its grip in the fist, the forearm up, the canopy over the head.
## D1201 (the owner: "after the umbrella went over the head its stick is no longer in the hand: keep it in the hand of
## each character, their hands and heights differ"): the grip stays in the hand (D1198's lift up the shaft is gone);
## once the arm is up, the umbrella is sized to that character: its canopy's lower edge HEAD_CLEAR over the top of
## their head (never smaller than it was, at most UMBRELLA_GROW_MOST times).
const HEAD_CLEAR: float = 0.06
const UMBRELLA_GROW_MOST: float = 2.0


func _umbrella_in_hand(c: MarketCharacter, umbrella: Node3D, tall: float) -> void:
	var k: float = maxf(0.9, tall * 0.95)
	umbrella.position = Vector3(0.0, -0.09, 0.0)  # (the grip in the hand)
	c.hold_item(umbrella.get_parent() as Node3D, umbrella, k, Vector3.ZERO, true)
	_fit_umbrella(c, umbrella, tall)


## D1201: the held umbrella sized so its canopy clears this character's head (measured in the world once the arm is up).
func _fit_umbrella(c: MarketCharacter, umbrella: Node3D, tall: float) -> void:
	await get_tree().create_timer(1.5).timeout  # (the arm up, the character grown in)
	if not is_instance_valid(c) or not is_instance_valid(umbrella):
		return
	var held := umbrella.get_parent() as Node3D
	if held == null or not (&"world_size" in held):
		return  # (no hands: it stays where it was put)
	var hand_y: float = held.global_position.y
	var bottom: float = INF
	for n: Node in umbrella.find_children("Canopy*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var box: AABB = mi.global_transform * mi.get_aabb()
		bottom = minf(bottom, box.position.y)
	if bottom == INF or bottom <= hand_y + 0.01:
		return
	var model_k: float = c.model.scale.y if c.model != null else 1.0
	var head_top: float = c.global_position.y + (tall * model_k + maxf(0.0, c.float_height)) * c.global_basis.get_scale().y
	var want: float = head_top + HEAD_CLEAR
	if bottom >= want:
		return
	var ws: float = float(held.get(&"world_size"))
	var grow: float = minf(UMBRELLA_GROW_MOST, (want - hand_y) / (bottom - hand_y))
	held.set(&"world_size", ws * grow)


## A happy purchase (D106): a little hop, a smile, a note floating up, and a paper bag carried off.
func celebrate(c: MarketCharacter) -> void:
	if not is_instance_valid(c):
		return
	c.set_expression(MarketCharacter.FaceExpression.HAPPY)
	var hop := c.create_tween()
	hop.tween_property(c, ^"position:y", 0.26, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(c, ^"position:y", 0.0, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if market != null:
		market.float_text(c.position + Vector3(0, 2.0, 0), "♪", Color(1.0, 0.72, 0.8))
	if c.get_node_or_null("ShoppingBag") == null:
		var height: float = c.shadow_size / 0.42 if c.shadow_size > 0.0 else 1.2
		var bag := Node3D.new()
		bag.name = "ShoppingBag"
		bag.position = Vector3(0.24, height * 0.36, 0.04)
		bag.add_child(_bag_part(Vector3(0.17, 0.19, 0.1), Vector3.ZERO, Color(0.86, 0.70, 0.48)))
		bag.add_child(_bag_part(Vector3(0.175, 0.035, 0.105), Vector3(0, 0.04, 0), Color(0.82, 0.26, 0.22)))
		bag.add_child(_bag_part(Vector3(0.1, 0.06, 0.012), Vector3(0, 0.12, 0), Color(0.62, 0.46, 0.30)))
		bag.scale = Vector3.ONE * 0.1
		c.add_child(bag)
		bag.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(bag, ^"scale", Vector3.ONE, 0.3)
	Later.after(c, 2.5).connect(func() -> void:  # (D561: the wait is the character's own)
		if is_instance_valid(c):
			c.set_expression(MarketCharacter.FaceExpression.NEUTRAL))


## A seated customer eats: a red lacquer bowl with something steaming in it, a smile, two little notes; the bowl goes
## when the meal is done.
func _start_meal(c: MarketCharacter, seconds: float) -> void:
	var height: float = c.shadow_size / 0.42 if c.shadow_size > 0.0 else 1.2
	var bowl := Node3D.new()
	bowl.name = "MealBowl"
	bowl.position = Vector3(0.0, height * 0.42, 0.24)
	var item: String = String((walking[c] as Dictionary).get("meal_item", "")) if walking.has(c) else ""
	var dish := Node3D.new()  # (D591: what they eat or drink, in the hand when they have one)
	dish.name = "Dish"
	bowl.add_child(dish)
	if not item.is_empty() and Icons.get_icon(item) != null:  # (D536: the very dish or drink they bought, in hand)
		var sp := Sprite3D.new()
		sp.texture = Icons.get_icon(item)
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.shaded = false
		sp.pixel_size = 0.2 / 256.0  # (D715: a cup or a dish the size of a hand)
		dish.add_child(sp)
	else:
		var cup := MeshInstance3D.new()
		var shape := CylinderMesh.new()
		shape.top_radius = 0.11
		shape.bottom_radius = 0.07
		shape.height = 0.08
		cup.mesh = shape
		cup.material_override = _bowl_mat(Color(0.70, 0.18, 0.16))
		dish.add_child(cup)
		var food := MeshInstance3D.new()
		var top := CylinderMesh.new()
		top.top_radius = 0.095
		top.bottom_radius = 0.095
		top.height = 0.01
		food.mesh = top
		food.position = Vector3(0, 0.04, 0)
		food.material_override = _bowl_mat(Color(0.96, 0.90, 0.74))
		dish.add_child(food)
	c.add_child(bowl)
	dish.position = Vector3(0.0, 0.08, 0.05)
	var eat_hand: HandHold = c.hold_item(bowl, dish, 1.0)
	if eat_hand != null:  # (D715: seated, the bowl or cup goes up to the mouth and down)
		eat_hand.eating = true
	c.set_expression(MarketCharacter.FaceExpression.HAPPY)
	var bob := bowl.create_tween().set_loops(int(seconds / 0.8))  # (bowl up to the mouth and down)
	bob.tween_property(bowl, ^"position:y", height * 0.5, 0.4).set_trans(Tween.TRANS_SINE)
	bob.tween_property(bowl, ^"position:y", height * 0.42, 0.4).set_trans(Tween.TRANS_SINE)
	for k: int in 2:
		Later.after(c, seconds * (0.3 + 0.4 * k)).connect(func() -> void:
			if is_instance_valid(c) and market != null:
				market.float_text(c.position + Vector3(0, 1.8, 0), "♪", Color(1.0, 0.8, 0.6)))
	Later.after(bowl, seconds).connect(func() -> void:
		if is_instance_valid(bowl):
			bowl.queue_free())


func _bowl_mat(colour: Color) -> StandardMaterial3D:
	if not _bag_mats.has(colour):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colour
		mat.roughness = 0.6
		_bag_mats[colour] = mat
	return _bag_mats[colour]


static var _bag_mats: Dictionary = {}


func _bag_part(size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.position = at
	if not _bag_mats.has(colour):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colour
		mat.roughness = 1.0
		_bag_mats[colour] = mat
	mi.material_override = _bag_mats[colour]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Which store's line a customer is standing in ("" if none).
func line_of(c: MarketCharacter) -> String:
	for store: Variant in queues:
		if (queues[store] as Array).has(c):
			return String(store)
	return ""


## Everyone still in line is served (the market ends: they finish their purchase, game-flow 3.4).
func serve_everyone() -> void:
	for store: Variant in queues.keys():
		var line: Array = queues.get(store, [])
		var guard: int = 0
		while not line.is_empty() and guard < 50:
			guard += 1
			var c: MarketCharacter = line[0]
			if is_instance_valid(c) and walking.has(c):
				var step: Dictionary = (walking[c].plan as Array)[int(walking[c].step)]
				if step.has("queue") and is_restaurant(step.queue):  # (a restaurant's line: a quick bite to go)
					line.pop_front()
					if market.play != null:
						market.play.customer_bought(market, step.queue, walking[c].profile, c)
					continue
			if not serve(String(store)):
				if not line.is_empty() and line[0] == c:
					line.pop_front()


## The others step up after someone leaves the line.
func _reline(store: String) -> void:
	var line: Array = queues.get(store, [])
	for i: int in line.size():
		var c: MarketCharacter = line[i]
		if is_instance_valid(c) and walking.has(c):
			if (walking[c] as Dictionary).has("line_seat"):
				continue  # (D503: waiting on a seat: they stay sat until their turn)
			var step: Dictionary = (walking[c].plan as Array)[int(walking[c].step)]
			c.walk(PackedVector3Array([queue_spot(step.queue, i)]))


## A place's sellers serve its line on their own, faster with more and better sellers.
## Restaurants (game-flow 3.2): the first in line takes a free seat by the place, sits and eats, then pays; nobody
## serves at a counter. Seats: 2 + the place's level.
const RESTAURANTS: Array[String] = MarketRules.RESTAURANTS
const EAT_SECONDS: Vector2 = Vector2(6.0, 10.0)
## Polish-01 items 13–14: each seat a stall bought adds this much patience to its line; a food buyer eats this long
## on a seat, or this long at a rest spot (a bench, or standing) when every seat is taken.
const SEAT_PATIENCE: float = 6.0
## D730 (the owner: "the time to eat or drink ×1.25; an upgrade of the shop makes it shorter"): see consume_time.
const EAT_ON_SEAT: Vector2 = Vector2(6.0, 8.0) * 1.25
const EAT_RESTING: Vector2 = Vector2(10.0, 12.0) * 1.25


## D730: an upgraded shop's buyers finish sooner: 8% less a level after the first (to 60%).
static func consume_time(slot: BuildingSlot) -> float:
	return maxf(0.6, 1.0 - 0.08 * float(maxi(0, (slot.level if slot != null else 1) - 1)))
var _seats: Dictionary = {}  # "store:i" -> the customer sitting there


## A stall that cooks food (its kind has stall recipes, D253): its buyers sit down to eat (polish-01 item 14).
func is_food_stall(slot: BuildingSlot) -> bool:
	if market.game == null or is_restaurant(slot):
		return false
	var t: TownBuildingData = market.game.lot_type(slot.id)
	# (D536: a goods stall's buyers carry their umbrella or mask away: they never sit down to eat)
	return t != null and not t.take_away and not StallKitchen.recipes_for(market.game, t.id).is_empty()


## D726 (the owner: "shops for eating and drinking have seats: after buying, the customer sits there and eats or drinks
## what they bought; all full, they go somewhere else with a seat; never two in one spot"): a shop (not a take-away one)
## whose shelf holds food or drink (made goods), or that has seats of its own: its buyers sit down with it.
## D735: the kinds of goods eaten or drunk where they are bought (a shop's own kind, never what its shelf holds now).
const EAT_FAMILIES: Array[String] = ["sweets", "tea", "sake", "gyoza", "noodle", "oden", "okonomiyaki", "takoyaki", "tempura",
	"grill", "kakigori"]


func eat_in(slot: BuildingSlot) -> bool:
	if market.game == null or is_restaurant(slot):
		return false
	var t: TownBuildingData = market.game.lot_type(slot.id)
	if t == null or t.take_away:
		return false
	return EAT_FAMILIES.has(String(t.sells))


## D726: where each held seat is, so no seat is given that stands in the same spot as a taken one.
var _taken_at: Dictionary = {}  # seat key -> its place


func _spot_taken(at: Vector3) -> bool:
	for key: Variant in _taken_at.keys():
		if not _seats.has(key) and not _benches_taken.has(key):
			_taken_at.erase(key)
			continue
		var p: Vector3 = _taken_at[key]
		if Vector2(p.x - at.x, p.z - at.z).length() < 0.6:
			return true
	return false


## D730 (the owner: "the seats for waiting and for eating separate, in the art and the code: those waiting sit to wait,
## those who bought sit to eat"): a shop with seats has a waiting bench beside its line, as many places as its seats
## (at least two), apart from the eating seats.
## D735 (the owner: "the vegetable shop should only have waiting seats: it doesn't sell food or drink; only food and
## drink shops have eating seats"): a shop that is not for eating or drinking has its seats as waiting seats only.
func wait_seats(slot: BuildingSlot) -> int:
	var n: int = StallKitchen.seats(market.game, String(slot.id)) if market.game != null else 0
	if not consumes(slot):
		return n
	return maxi(2, n) if n > 0 else 0


## D735: a shop whose buyers eat or drink there: one that cooks, or whose shelf holds food or drink.
func consumes(slot: BuildingSlot) -> bool:
	return is_food_stall(slot) or eat_in(slot)


## D735: the eating seats a shop has: its bought seats, only when it is for eating or drinking.
func eat_seats(slot: BuildingSlot) -> int:
	return StallKitchen.seats(market.game, String(slot.id)) if market.game != null and consumes(slot) else 0


## Where waiting place `k` is: beside the line, a step to its side, from the second in line back.
func wait_seat_spot(slot: BuildingSlot, k: int) -> Vector3:
	var right: Vector3 = slot.front().cross(Vector3.UP).normalized()
	return queue_spot(slot, k + 1) - right * 1.1


## Where seat `i` beside a stall is: out to the sides of its line, facing the stall.
func stall_seat_spot(slot: BuildingSlot, i: int) -> Vector3:
	var right: Vector3 = slot.front().cross(Vector3.UP).normalized()
	var side: float = (1.0 if i % 2 == 0 else -1.0) * (1.9 + 1.0 * float(i / 2))
	return _outside(slot, slot.buy_spot(slot.level)) + right * side + slot.front() * 0.8


## D487: a food buyer waits this long (seconds) for a seat to free before eating standing.
const SEAT_WAIT: float = 8.0
## D503 (the owner: "for eating, find a place to sit"): how far (metres) a food buyer looks for a free seat.
const MEAL_SEAT_REACH: float = 14.0


## D503: the nearest free seat for someone eating near `slot`: the stall's own seats, any bench, chair or rest seat
## within MEAL_SEAT_REACH (in rain or snow only sheltered ones, unless they carry an umbrella). {} when none.
func _find_meal_seat(c: MarketCharacter, slot: BuildingSlot, open_ok: bool, sheltered_only: bool) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = INF
	# (D726: their own shop's seats first; all full, any shop's seats and any bench in the market, the nearest)
	for other: BuildingSlot in market.layout.buildings:
		var store := String(other.id)
		var own: bool = other == slot
		# (D734: the stools of the shop's own art, where its model stands now)
		var node := market.building_nodes.get(other.id) as Node3D
		# (D735: only a food or drink shop's; D745, the owner: "why do they sit on the art instead of the eating seat?": a
		# shop's own stools only when it has no eating seats of its own)
		if open_ok and node != null and is_instance_valid(node) and node.has_meta(&"own_seats") and consumes(other) and eat_seats(other) == 0:
			var to_place: Transform3D = market.global_transform.affine_inverse() * node.global_transform
			var locals: Array = node.get_meta(&"own_seats")
			for i: int in locals.size():
				var key: String = "own:%s:%d" % [store, i]
				var top: Vector3 = to_place * (locals[i] as Vector3)
				var spot := Vector3(top.x, 0, top.z)
				if _seats.has(key) or not _dry(spot) or _spot_taken(spot):
					continue
				var d: float = Vector2(top.x - c.position.x, top.z - c.position.z).length() - (100.0 if own else 0.0)
				if d < best_d:
					best_d = d
					best = {"kind": "stall", "key": key, "at": spot, "face": spot + other.front() * 2.0, "sit_y": top.y - c.sit_drop()}  # (D736: facing out; D1041: its own hips)
		for i: int in (eat_seats(other) if open_ok else 0):  # (D735: a food or drink shop's eating seats only)
			var key: String = "seat:%s:%d" % [store, i]
			var seat: Vector3 = stall_seat_spot(other, i)
			if _seats.has(key) or not _dry(seat) or _spot_taken(seat):
				continue
			var d: float = Vector2(seat.x - c.position.x, seat.z - c.position.z).length() - (100.0 if own else 0.0)
			if d < best_d:
				best_d = d
				best = {"kind": "stall", "key": key, "at": seat, "face": seat + other.front() * 2.0, "sit_y": market.walk_height(seat.x, seat.z)}  # (D736: facing out)
	for b: PlacePiece in market.layout.pieces_of(PlacePiece.Kind.BENCH):
		if Vector2(b.position.x - slot.position.x, b.position.z - slot.position.z).length() > MEAL_SEAT_REACH * 4.0:
			continue
		if sheltered_only and not sheltered_bench(b):
			continue
		var seats: Array = _bench_seats(b)
		for i: int in seats.size():
			var key: String = "%d:%d" % [b.get_instance_id(), i]
			var top: Vector3 = seats[i]
			if _benches_taken.has(key) or not _dry(top) or _spot_taken(top):
				continue
			var d: float = Vector2(top.x - c.position.x, top.z - c.position.z).length()
			if d < best_d:
				best_d = d
				var front: Vector3 = b.transform().basis * Vector3.BACK
				if b.has_meta(&"seats") and seats.size() > 1:
					var out := Vector3(top.x - b.position.x, 0, top.z - b.position.z)
					if out.length() > 0.2:
						front = out.normalized()
				best = {"kind": "bench", "key": key, "at": Vector3(top.x, 0, top.z), "face": Vector3(top.x, 0, top.z) + front,
					"sit_y": top.y - c.sit_drop(), "piece": b}  # (D1041)
	return best


## D503: the steps to a found seat, taken: walk there (along the paths), sit and eat.
func _meal_steps(c: MarketCharacter, seat: Dictionary, eat: float) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	var at: Vector3 = seat.at
	for p: Vector2 in market.layout.path(Vector2(c.position.x, c.position.z), Vector2(at.x, at.z)):
		steps.append({"go": Vector3(p.x, 0, p.y)})
	steps.append({"go": at})
	var sit: Dictionary = {"act": &"sit", "face": seat.face, "meal": true, "sit_y": float(seat.sit_y)}
	_taken_at[String(seat.key)] = seat.at  # (D726: no one else in this spot)
	if String(seat.kind) == "stall":
		_seats[String(seat.key)] = c
		sit["seat"] = seat.key
		sit["seconds"] = rng.randf_range(EAT_ON_SEAT.x, EAT_ON_SEAT.y) * eat
	else:
		_benches_taken[String(seat.key)] = c
		sit["bench"] = seat.key
		sit["bench_piece"] = seat.piece
		sit["seconds"] = rng.randf_range(EAT_RESTING.x, EAT_RESTING.y) * (1.0 if sheltered_bench(seat.piece as PlacePiece) else eat)
	steps.append(sit)
	return steps


## A free seat near a food stall taken: its steps put into the plan at `at` (true), or none free (false).
func _take_stall_seat(c: MarketCharacter, plan: Array, at: int, slot: BuildingSlot, eat: float, open_ok: bool) -> bool:
	eat *= consume_time(slot)  # (D730)
	var now: int = market.game.now()
	var seat: Dictionary = _find_meal_seat(c, slot, open_ok, not WeatherRules.open_seats(now))
	if seat.is_empty():
		return false
	var steps: Array[Dictionary] = _meal_steps(c, seat, eat)
	for k: int in steps.size():
		plan.insert(at + k, steps[k])
	return true


## After paying: D503 (the owner: "for eating, find a place to sit"): to the nearest free seat (the stall's, a bench,
## a chair, a rest pavilion's) to eat sitting; none free: they wait a little for one (SEAT_WAIT), then eat standing aside.
func _plan_meal(c: MarketCharacter, v: Dictionary, slot: BuildingSlot) -> void:
	var plan: Array = v.plan
	var at: int = int(v.step) + 1
	var now: int = market.game.now()
	var carry: bool = bool(v.get("carry", false))
	# #39: the stall's open-air stools: not in the rain or snow (unless they brought an umbrella), never in the wind
	var open_ok: bool = WeatherRules.light_seats(now) and (carry or WeatherRules.open_seats(now))
	var eat: float = 1.0 if carry else WeatherRules.eat_time(now)
	if _take_stall_seat(c, plan, at, slot, eat, open_ok):
		return
	plan.insert(at, {"wait_seat": slot, "seconds": SEAT_WAIT, "eat": eat})


# --- polish-02 #39: the weather and where customers eat (data/weather_rules) ---------------------------------------------

var _shelter_key: String = ""
var _sheltered: Dictionary = {}  # bench PlacePiece -> true


const RAIN_OWN_UMBRELLA: float = 0.4
const RAIN_BUY_UMBRELLA: float = 0.5


## D535: rain or snow falling now.
func _wet() -> bool:
	if market.game == null:
		return false
	var kind: int = int(Weather.draw(market.game.now())[0])
	return kind == Weather.Kind.RAIN or kind == Weather.Kind.SNOW


## D535: the market's umbrella shop, if one stands and can make an umbrella now (null else).
func _umbrella_shop() -> BuildingSlot:
	for b: BuildingSlot in market.layout.buildings:
		var t: TownBuildingData = market.game.lot_type(b.id)
		if t != null and String(t.id) == "umbrella" and b.in_menu and sellable(String(b.id)) and line_length(String(b.id)) < max_queue(String(b.id)):
			return b
	return null


func _carry_chance() -> float:
	if market.game == null:
		return 1.0
	var built: Dictionary = {}
	for slot_id: Variant in market.game.lots:
		built[String(market.game.lots[slot_id])] = true
	return WeatherRules.carry_chance(market.game.now(), func(id: String) -> bool: return built.has(id))


## Is this bench sheltered from the weather now (its own tags, or a covering, shading or cooling piece beside it)?
func sheltered_bench(bench: PlacePiece) -> bool:
	var now: int = market.game.now() if market.game != null else 0
	var key: String = "%s|%d" % [WeatherRules.signature(now), market.layout.pieces.size()]
	if key != _shelter_key:  # (worked out again when the weather or the pieces change)
		_shelter_key = key
		_sheltered.clear()
		var tags: PackedStringArray = WeatherRules.shelter_tags(now)
		var reach: float = 3.5
		for r: WeatherRuleData in WeatherRules.active(now):
			reach = maxf(reach, r.shelter_reach)
		if not tags.is_empty():
			var covers: Array[PlacePiece] = []
			for p: PlacePiece in market.layout.pieces:
				for t: String in p.tags:
					if tags.has(t):
						covers.append(p)
						break
			for b: PlacePiece in market.layout.pieces_of(PlacePiece.Kind.BENCH):
				for p: PlacePiece in covers:
					if p == b or Vector2(p.position.x - b.position.x, p.position.z - b.position.z).length() <= reach:
						_sheltered[b] = true
						break
	return _sheltered.has(bench)


## A line's patience factor: 1 with shelter or their own, else the weather's (#39).
func weather_patience(v: Dictionary, slot: BuildingSlot) -> float:
	if market.game == null or bool(v.get("carry", false)) or is_restaurant(slot):
		return 1.0
	var f: float = WeatherRules.patience(market.game.now())
	if f >= 1.0:
		return 1.0
	for b: PlacePiece in market.layout.pieces_of(PlacePiece.Kind.BENCH):  # (a sheltered bench near the stall: they wait)
		if sheltered_bench(b) and Vector2(b.position.x - slot.position.x, b.position.z - slot.position.z).length() <= 12.0:
			return 1.0
	return f


static func is_restaurant(slot: BuildingSlot) -> bool:
	var t := slot.get_meta(&"type") as TownBuildingData if slot.has_meta(&"type") else null
	return t != null and RESTAURANTS.has(String(t.id))


func seats_of(slot: BuildingSlot) -> int:
	return 2 + slot.level


## Where seat `i` of a restaurant is: beside its front, facing it, in two little rows.
func seat_spot(slot: BuildingSlot, i: int) -> Vector3:
	var right: Vector3 = slot.front().cross(Vector3.UP).normalized()
	var side: float = (1.0 if i % 2 == 0 else -1.0) * (1.4 + 0.8 * float(i / 2))
	return _outside(slot, slot.buy_spot(slot.level)) + right * side - slot.front() * 0.2


## D224 (the owner: "the stall sells itself, no need to sell by hand"): restaurants seat their guests by themselves.
func _seat_restaurants() -> void:
	for store: Variant in queues:
		seat_first(String(store))


## The first in a restaurant's line takes a free seat (true), or there is none free / nobody at the counter (false).
func seat_first(store: String) -> bool:
	var line: Array = queues.get(store, [])
	if line.is_empty() or not _at_counter(line[0]):
		return false
	var c: MarketCharacter = line[0]
	var v: Dictionary = walking[c]
	var slot: BuildingSlot = ((v.plan as Array)[int(v.step)] as Dictionary).queue
	if not is_restaurant(slot):
		return false
	var free: int = -1
	for i: int in seats_of(slot):
		if not _seats.has("%s:%d" % [store, i]) and _dry(seat_spot(slot, i)):  # (D487: only where its bench stands)
			free = i
			break
	if free < 0:
		return false
	var key: String = "%s:%d" % [store, free]
	_seats[key] = c
	line.pop_front()
	_reline(store)
	_choose_dish(v, slot)
	var seat: Vector3 = seat_spot(slot, free)
	var plan: Array = v.plan
	plan.insert(int(v.step) + 1, {"go": seat})
	plan.insert(int(v.step) + 2, {"act": &"sit", "face": seat + slot.front() * 2.0,
		"seconds": rng.randf_range(EAT_SECONDS.x, EAT_SECONDS.y), "eat_store": slot, "seat": key,  # (D536: their dish, chosen now)
		"sit_y": market.walk_height(seat.x, seat.z)})  # (D487: its bench is full height: the root on the ground)
	if market.game != null:
		market.game.tally_in("wait_sum", store, int(Time.get_ticks_msec() / 1000.0 - float(v.get("joined", 0.0))))
		market.game.tally_in("served_at", store)
	return true


func _sellers_serve(delta: float) -> void:
	if market.game == null:
		return
	_seat_restaurants()
	for store: Variant in queues:
		var line: Array = queues[store]
		# (the owner, 12 Dec: "the serving bar is not right"): a sale is for the one at the counter; when the line
		# empties or someone else stands there (the first walked off, was seated), it starts again from nothing.
		# Before, the half-done time stayed and the next customer's bar began part-way.
		if line.is_empty() or _serve_for.get(store) != line[0]:
			_serve_in.erase(store)
			_serve_for.erase(store)
		if line.is_empty():
			continue
		# D224 (the owner: "the stall sells itself"): every place serves its line by itself at SELF_SERVE_SECONDS a
		# customer; hired sellers make it quicker (and restock: D90; orders are taken by hand only: D232)
		if not _at_counter(line[0]):  # (the clock runs only while someone is at the counter)
			continue
		var at: BuildingSlot = market.layout.building(StringName(String(store))) if market.layout != null else null
		if at != null and is_restaurant(at):
			continue  # (a restaurant seats them as a seat frees: _seat_restaurants; its bar is the meal. Its counter clock
			# ran to 100% with every seat taken, served no one and began again: a bar going round for nothing)
		if not _serve_in.has(store):
			_serve_total[store] = sale_time(String(store))
			_serve_in[store] = _serve_total[store]
			_serve_for[store] = line[0]
		_serve_in[store] = float(_serve_in[store]) - delta
		if float(_serve_in[store]) > 0.0:
			continue
		_serve_in.erase(store)
		_serve_for.erase(store)
		serve(String(store))


## How long one sale takes at this place now (D269): its level, then its hired sellers.
func sale_time(store: String) -> float:
	var slot: BuildingSlot = market.layout.building(StringName(store)) if market.layout != null else null
	var sellers: Array[String] = market.game.sellers_at(store) if market.game != null else []
	var levels: float = 0.0
	for who: String in sellers:
		levels += float(int((market.game.staff[who] as Dictionary).get("level", 1)))
	var quick: float = StaffSkills.QUICK_SERVE if (StaffSkills.at_store(market.game, store, "quick_hands") or StaffSkills.at_store(market.game, store, "cats_eyes")) else 1.0  # (D501: Benji)
	return sale_seconds(slot.level if slot != null else 1, sellers.size(), levels) / (1.0 + MarketRules.skill_bonus(market.game, "serve_speed")) / quick


const SELLER_SPEED: float = 0.8


static func sale_seconds(level: int, sellers: int, seller_levels: float) -> float:
	var s: float = SALE_SECONDS * maxf(0.4, 1.0 - 0.12 * float(level - 1))
	if sellers > 0:  # (D411, the owner: "sellers sell faster": each seller 0.8, was 0.35)
		s /= 1.0 + SELLER_SPEED * float(sellers) + 0.1 * maxf(0.0, seller_levels - float(sellers))
	return s


## The sale under way at this place (0..1), -1 when no one is at the counter.
func sale_progress(store: String) -> float:
	if _serve_in.has(store):
		return clampf(1.0 - float(_serve_in[store]) / maxf(float(_serve_total.get(store, SALE_SECONDS)), 0.01), 0.0, 1.0)
	# (the owner, 12 Dec: "the tea stall's bar is not right"): a restaurant (the tea house) seats the one at the counter
	# and is paid when the meal is eaten, so its counter clock never ran: its bar sat at 0%. While people wait there,
	# its bar is the meal nearest its end (the next seat to free up).
	var slot: BuildingSlot = market.layout.building(StringName(store)) if market.layout != null else null
	if slot == null or not is_restaurant(slot):
		return -1.0
	var best: float = -1.0
	for key: String in _seats:
		if not key.begins_with(store + ":"):
			continue
		var c: MarketCharacter = _seats[key]
		if not is_instance_valid(c) or not walking.has(c):
			continue
		var v: Dictionary = walking[c]
		var plan: Array = v.plan
		if int(v.step) >= plan.size():
			continue
		var step: Dictionary = plan[int(v.step)]
		if String(step.get("seat", "")) == key and step.has("eat_store") and v.has("wait"):
			best = maxf(best, clampf(1.0 - float(v.wait) / maxf(float(step.seconds), 0.01), 0.0, 1.0))
	return best


## Is this customer standing at the counter (first in line and arrived)?
func _at_counter(c: MarketCharacter) -> bool:
	if not is_instance_valid(c) or not walking.has(c):
		return false
	return bool(walking[c].get("ready", false))


## D487: a bench's (or chair's, or rest pavilion's) seats: where its model's seat meshes are (their tops), or for a
## plain bench piece its middle at sitting height.
func _bench_seats(b: PlacePiece) -> Array:
	if b.has_meta(&"seats_local"):  # (D733: where its model stands now: moved in build mode, its seats move with it)
		var node := b.get_meta(&"seats_model") as Node3D if is_instance_valid(b.get_meta(&"seats_model")) else null
		if node != null and node.is_inside_tree():
			var out: Array = []
			var to_place: Transform3D = market.global_transform.affine_inverse() * node.global_transform
			for sp: Variant in (b.get_meta(&"seats_local") as Array):
				out.append(to_place * (sp as Vector3))
			return out
	if b.has_meta(&"seats"):
		return b.get_meta(&"seats")
	var at: Vector3 = b.position + b.transform().basis * Vector3(0, 0, 0.05)
	at.y = market.walk_height(at.x, at.z) + Seats.POSE_HEIGHT
	return [at]


func _free_bench_seat(b: PlacePiece) -> int:
	var seats: Array = _bench_seats(b)
	for i: int in seats.size():
		var key: String = "%d:%d" % [b.get_instance_id(), i]
		if not _benches_taken.has(key) and _dry(seats[i] as Vector3) and not _spot_taken(seats[i] as Vector3):
			return i
	return -1


func _sit_on_a_bench(c: MarketCharacter, sheltered_only: bool = false) -> Array[Dictionary]:
	var free: Array[PlacePiece] = market.layout.pieces_of(PlacePiece.Kind.BENCH).filter(
		func(p: PlacePiece) -> bool: return _free_bench_seat(p) >= 0 and (not sheltered_only or sheltered_bench(p)))
	if free.is_empty():
		return []
	var bench: PlacePiece = free[rng.randi() % free.size()]
	var i: int = _free_bench_seat(bench)
	var key: String = "%d:%d" % [bench.get_instance_id(), i]
	_benches_taken[key] = c  # (D487: one sitter a seat: a full bench sends them elsewhere)
	var top: Vector3 = _bench_seats(bench)[i]
	_taken_at[key] = top  # (D726: no one else in this spot)
	var front: Vector3 = bench.transform().basis * Vector3.BACK
	if bench.has_meta(&"seats") and (bench.get_meta(&"seats") as Array).size() > 1:  # (round a pavilion: facing out)
		var out := Vector3(top.x - bench.position.x, 0, top.z - bench.position.z)
		if out.length() > 0.2:
			front = out.normalized()
	var seat := Vector3(top.x, 0, top.z)
	var steps: Array[Dictionary] = []
	for p: Vector2 in market.layout.path(Vector2(_last.x, _last.z), Vector2(seat.x + front.x * 0.45, seat.z + front.z * 0.45)):
		steps.append({"go": Vector3(p.x, 0, p.y)})
	_last = seat + front * 0.5
	steps.append({"go": seat})
	steps.append({"act": &"sit", "face": seat + front, "seconds": rng.randf_range(SIT_SECONDS.x, SIT_SECONDS.y), "bench": key,
		"bench_piece": bench, "sit_y": top.y - c.sit_drop()})  # (D1041: its own hips on the seat)
	steps.append({"go": seat + front * 0.5})
	return steps


func _start_step(c: MarketCharacter, v: Dictionary) -> void:
	var plan: Array[Dictionary] = v.plan
	if int(v.step) >= plan.size():
		return
	var step: Dictionary = plan[int(v.step)]
	if step.has("queue"):
		var slot: BuildingSlot = step.queue
		var line: Array = queues.get(String(slot.id), [])
		if line.size() >= max_queue(String(slot.id)) or market.game == null or not sellable(String(slot.id)):
			v.step = int(v.step) + 1  # (too long a line, or nothing left: they walk on)
			_start_step(c, v)
			return
		if not _dry(queue_spot(slot, line.size())):  # (11 Dec: a line by the shore ends where the water begins)
			v.step = int(v.step) + 1
			_start_step(c, v)
			return
		line.append(c)
		queues[String(slot.id)] = line
		var tier: int = int((v.profile as CustomerProfile).tier.tier) if (v.profile as CustomerProfile).tier != null else 0
		v["patience"] = (rng.randf_range(PATIENCE.x, PATIENCE.y) + 6.0 * tier \
			+ SEAT_PATIENCE * float(StallKitchen.seats(market.game, String(slot.id)))) \
			* weather_patience(v, slot) \
			* (StaffSkills.CALM_PATIENCE if StaffSkills.at_store(market.game, String(slot.id), "calm") else 1.0) \
			* (1.0 + MarketRules.skill_bonus(market.game, "patience")) \
			* (1.0 + 0.1 * float(maxi(0, slot.level - 1)))  # (item 13: seats; #39: weather; polish-03 #24: Market skills; D730: an upgraded shop: longer)
		v["joined"] = Time.get_ticks_msec() / 1000.0
		v["ready"] = false
		v.erase("paying")
		c.stop_action()
		c.face_point = Vector3.INF
		c.walk(PackedVector3Array([queue_spot(slot, line.size() - 1)]))
	elif step.has("go"):
		var to: Vector3 = step.go
		if not _dry(to) or market.crosses_water(Vector2(c.position.x, c.position.z), Vector2(to.x, to.z)):
			v.step = int(v.step) + 1  # (11 Dec: never into the water: a spot in it, or a straight way over it, is skipped)
			_start_step(c, v)
			return
		c.stop_action()
		c.face_point = Vector3.INF
		c.walk(PackedVector3Array([to]))
	elif step.has("blink"):  # (item 14: straight to the seat with a soft fade)
		c.blink_to(step.blink)
		v.step = int(v.step) + 1
		_start_step(c, v)
		return
	elif step.has("wait_seat"):  # (D487: standing by, waiting for a seat to free)
		c.walk(PackedVector3Array())
		c.face_point = (step.wait_seat as BuildingSlot).position
		v.wait = float(step.seconds)
	elif step.has("act"):
		c.walk(PackedVector3Array())
		c.face_point = step.face
		c.play_action(step.act)
		v.wait = float(step.seconds)
		if step.has("meal"):
			_start_meal(c, float(step.seconds))
		if step.has("eat_store"):  # (a meal: a bowl in hand, a happy face, a note now and then: D109)
			_start_meal(c, float(step.seconds))
	elif step.has("gone"):
		_drop_from_lines(c)
		_forget_offer(c)
		market.present_ids.erase((walking[c].profile as CustomerProfile).character.id)
		walking.erase(c)
		for key: String in _spots_taken.keys():
			if _spots_taken[key] == c:
				_spots_taken.erase(key)
		c.queue_free()


## D830: the temples and shrines standing in the market: [[uid, where it stands, the spot before it]].
func temples() -> Array:
	var out: Array = []
	if market.world == null or market.world.grid == null:
		return out
	for uid: Variant in market.world.grid.pieces:
		var e: Dictionary = market.world.grid.pieces[uid]
		var d: BuildPieceData = e.data
		if d == null or bool(e.get("bp", false)) or not TempleRules.TEMPLES.has(String(d.id)):
			continue
		var node := market.world.nodes.get(uid) as Node3D
		if node == null or not is_instance_valid(node) or not node.is_inside_tree():  # (the market away: on another place)
			continue
		var reach: float = float(maxi(d.size.x, d.size.y)) * MarketGrid.CELL * 0.5 + 0.9
		var front: Vector3 = node.global_position + node.global_transform.basis.z.normalized() * reach
		front.y = 0.0
		if not _dry(front):
			front = node.global_position - node.global_transform.basis.z.normalized() * reach
			front.y = 0.0
		if _dry(front):
			out.append([String(uid), node.global_position, front])
	return out


## D830: now and then a customer goes to pray: to the temple nearest where they are, an offering first from the shop
## nearest it that has goods (their own bought good, put in the temple), a prayer before it, then their donation.
func _pray_steps(c: MarketCharacter, profile: CustomerProfile) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var chance: float = TempleRules.PRAY_CHANCE_NIGHT if profile.night else TempleRules.PRAY_CHANCE_DAY
	if market.game == null or rng.randf() >= chance:
		return out
	var list: Array = temples()
	if list.is_empty():
		return out
	var best: Array = list[0]
	for t: Array in list:
		if (t[1] as Vector3).distance_to(_last) < (best[1] as Vector3).distance_to(_last):
			best = t
	var near_shop: BuildingSlot = null
	if market.layout != null:
		for slot: BuildingSlot in market.layout.buildings:
			if not sellable(String(slot.id)):
				continue
			if near_shop == null or slot.position.distance_to(best[1]) < near_shop.position.distance_to(best[1]):
				near_shop = slot
	if near_shop != null and near_shop.position.distance_to(best[1]) < 30.0:
		out.append_array(_visit_store(near_shop, c))  # (the offering)
	var front: Vector3 = best[2]
	if market.layout != null and not market.layout.walk_points.is_empty():
		for p: Vector2 in market.layout.path(Vector2(_last.x, _last.z), Vector2(front.x, front.z)):
			out.append({"go": Vector3(p.x, 0, p.y)})
	out.append({"go": front})
	_last = front
	out.append({"act": &"pray", "face": best[1], "seconds": rng.randf_range(3.0, 4.5), "offer": String(best[0])})
	return out


## Dry ground (or a bridge or deck) at this spot.
func _dry(at: Vector3) -> bool:
	return market.walk_height(at.x, at.z) >= LookDev.WATER_LEVEL + 0.05


func _advance(c: MarketCharacter, v: Dictionary, delta: float) -> void:
	var plan: Array[Dictionary] = v.plan
	if int(v.step) >= plan.size():
		return
	var step: Dictionary = plan[int(v.step)]
	var done: bool = false
	if step.has("queue"):
		done = _wait_in_line(c, v, step.queue, delta)
	elif step.has("go"):
		var to: Vector3 = step.go
		done = Vector2(c.position.x - to.x, c.position.z - to.z).length() <= NEAR
	elif step.has("wait_seat"):  # (D487: a seat frees: they take it; too long: they eat standing)
		var wslot: BuildingSlot = step.wait_seat
		var wplan: Array = v.plan
		var next: int = int(v.step) + 1
		if _take_stall_seat(c, wplan, next, wslot, float(step.eat), true):
			done = true
		else:
			v.wait = float(v.wait) - delta
			if float(v.wait) <= 0.0:
				var aside: Vector3 = c.position + wslot.front().cross(Vector3.UP).normalized() * rng.randf_range(-2.4, 2.4) + wslot.front() * 1.6
				if _dry(aside):
					wplan.insert(next, {"go": aside})
					next += 1
				wplan.insert(next, {"act": &"idle", "face": c.position - wslot.front(), "seconds": rng.randf_range(EAT_RESTING.x, EAT_RESTING.y) * float(step.eat), "meal": true})
				done = true
	elif step.has("act"):
		if step.act == &"sit":  # (D487: down onto the seat's real height, never a fixed 0: no sitting on the air)
			var sit_y: float = float(step.get("sit_y", market.walk_height(c.position.x, c.position.z)))
			c.position = c.position.move_toward(Vector3(c.position.x, sit_y, c.position.z), delta * 2.0)
		v.wait = float(v.wait) - delta
		done = float(v.wait) <= 0.0
		if done and step.has("bench"):
			_benches_taken.erase(step.bench)
		if done and step.has("meal") and step.has("seat"):  # (item 14: the stall's seat frees)
			_seats.erase(step.seat)
		if done and step.has("eat_store"):  # (a restaurant meal eaten: they pay, the seat frees)
			_seats.erase(step.seat)
			if market.game != null and market.play != null:
				market.play.customer_bought(market, step.eat_store, v.profile, c)
				celebrate(c)
		if done and step.has("offer") and market.game != null and market.play != null:  # (D830: the prayer said)
			market.play.customer_prayed(market, String(step.offer), v.profile, c)
		if done and step.has("spot"):
			_spots_taken.erase(step.spot)
			if step.has("slot") and market.game != null and market.play != null:
				market.play.customer_bought(market, step.slot, v.profile, c)
	if done:
		v.step = int(v.step) + 1
		_start_step(c, v)


## A customer in a line: steps up, waits at the counter, pays when served; walks away when out of patience (or when
## the place has nothing left). True when done here.
func _wait_in_line(c: MarketCharacter, v: Dictionary, slot: BuildingSlot, delta: float) -> bool:
	if v.has("paying"):
		v.paying = float(v.paying) - delta
		return float(v.paying) <= 0.0
	var store := String(slot.id)
	var line: Array = queues.get(store, [])
	var i: int = line.find(c)
	if i < 0:
		return true
	# D503 (the owner: "while waiting, sit on the store's seats"): further back in a stall's line, a free seat of the
	# stall is taken to wait on; at their turn they get up and go to the counter
	if i >= 1 and not v.has("line_seat") and WeatherRules.open_seats(market.game.now() if market.game != null else 0):
		# (D730: the waiting bench by the line, never the eating seats; D735: a shop not for eating or drinking waits on
		# its own stools too)
		var spots: Array = []
		var own_node := market.building_nodes.get(slot.id) as Node3D
		if not consumes(slot) and own_node != null and own_node.has_meta(&"own_seats"):
			var to_place: Transform3D = market.global_transform.affine_inverse() * own_node.global_transform
			var locals: Array = own_node.get_meta(&"own_seats")
			for j: int in locals.size():
				var top: Vector3 = to_place * (locals[j] as Vector3)
				spots.append(["own:%s:%d" % [store, j], Vector3(top.x, 0, top.z)])
		for k: int in wait_seats(slot):
			spots.append(["wait:%s:%d" % [store, k], wait_seat_spot(slot, k)])
		for spot: Array in spots:
			var key: String = String(spot[0])
			var at: Vector3 = spot[1]
			if not _seats.has(key) and _dry(at):
				_seats[key] = c
				v["line_seat"] = key
				v["line_seat_at"] = at
				c.walk(PackedVector3Array([at]))
				break
	if v.has("line_seat"):
		var at: Vector3 = v.line_seat_at
		if i == 0:  # (their turn: up from the seat, to the counter)
			_seats.erase(String(v.line_seat))
			v.erase("line_seat")
			v.erase("line_seat_at")
			c.stop_action()
			c.walk(PackedVector3Array([queue_spot(slot, 0)]))
		else:
			if Vector2(c.position.x - at.x, c.position.z - at.z).length() <= NEAR and c.action != &"sit":
				c.walk(PackedVector3Array())
				c.face_point = at + slot.front() * 2.0  # (D736, the owner: "they sit facing outside")
				c.play_action(&"sit")
			v.patience = float(v.patience) - delta
			var sold_out: bool = market.game != null and not sellable(String(slot.id))
			if float(v.patience) <= 0.0 or sold_out:  # (out of patience, or nothing left: they leave the seat)
				_seats.erase(String(v.line_seat))
				v.erase("line_seat")
				line.remove_at(i)
				_reline(store)
				c.stop_action()
				c.play_action(&"cry")
				c.set_expression(MarketCharacter.FaceExpression.WORRIED)
				walked_away.emit(store, c)
				if market.play != null:
					market.play.customer_walked_away(market, store, c)
				return true
			return false
	var spot: Vector3 = queue_spot(slot, i)
	var here: bool = Vector2(c.position.x - spot.x, c.position.z - spot.z).length() <= NEAR * 2.0
	if here:
		c.face_point = spot - slot.front()
	if here and i == 0 and not bool(v.get("ready", false)) and market.play != null and market.play.audio != null \
			and rng.randf() < 0.35:  # (D231: at the counter: これください！)
		market.play.audio.say(c, StringName(String(c.get_meta(&"voice_id", ""))), "buy")
	v.ready = here and i == 0
	# (D730, the owner: "the waiting time is the time in line until their turn; when it comes, waiting no longer matters
	# for them: then the serving time, then they eat or drink"): patience runs only while they are behind someone
	if i >= 1:
		v.patience = float(v.patience) - delta
	var empty: bool = market.game != null and not sellable(String(slot.id))
	if float(v.patience) <= 0.0 or (empty and here):
		line.remove_at(i)
		_reline(store)
		c.play_action(&"cry")
		c.set_expression(MarketCharacter.FaceExpression.WORRIED)
		walked_away.emit(store, c)
		if market.play != null:
			market.play.customer_walked_away(market, store, c)
		return true
	return false


## Gone with the time of day (a spirit at dawn, a human at dusk): leaves after fading out.
func _leave_soon(c: MarketCharacter) -> void:
	if not walking.has(c):
		return
	_drop_from_lines(c)
	for bench: Variant in _benches_taken.keys():
		if _benches_taken[bench] == c:
			_benches_taken.erase(bench)
	for key: String in _spots_taken.keys():
		if _spots_taken[key] == c:
			_spots_taken.erase(key)
	for key: Variant in _seats.keys():  # (D503: a seat they waited or ate on is free again)
		if _seats[key] == c:
			_seats.erase(key)
	_forget_offer(c)
	market.present_ids.erase((walking[c].profile as CustomerProfile).character.id)
	walking.erase(c)
	Later.after(c, MarketCharacter.PRESENCE_SECONDS + 0.2).connect(func() -> void:
		if is_instance_valid(c):
			c.queue_free())


func _drop_from_lines(c: MarketCharacter) -> void:
	for key: Variant in _seats.keys():
		if _seats[key] == c:
			_seats.erase(key)
	for store: Variant in queues:
		var line: Array = queues[store]
		if line.has(c):
			line.erase(c)
			_reline(String(store))


## The tier's look and arrival on a customer (rarity Phase B).
func _present(profile: CustomerProfile, c: MarketCharacter) -> void:
	var crowd: Array[MarketCharacter] = []
	for other: MarketCharacter in walking.keys():
		if is_instance_valid(other) and other != c:
			crowd.append(other)
	var ctx := ArrivalContext.for_profile(profile, crowd, market.lighting, market.camera)
	ctx.ui_parent = market.menu.layer if market.menu != null else null
	CustomerRarity.present(profile, c, ctx)
	if market.play != null and profile.tier != null and int(profile.tier.tier) >= RarityTier.Tier.RARE:  # (D251)
		market.play.rare_arrived(profile, c)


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
