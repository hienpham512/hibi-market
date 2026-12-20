class_name Voyages
extends RefCounted
## Polish-05 §5 (D1252–D1255): Grandmother's mothership, the island tickets, the voyages and the crew.
## - **The mothership** (level 10, the only way to Hoshimi-jima): unlocked once for MOTHERSHIP_COST (coins,
##   kokorozuke, materials), at the market's port. Travel: `travel {to: "island"|"mainland"}`; while on the island
##   the mainland can't be touched (the game asks to sail back first; staff keep working).
## - **The ticket office** sells island tickets: its sellers sell by themselves while it has windows
##   (upgrades: windows 1→3, faster sellers, a longer queue, a higher price tier); each passenger waits at the port for
##   the ship (capacity 12 → 24 → 40). A queue too long or passengers waiting too long lower the mood.
## - **A voyage** (`set_sail`): the waiting passengers to the island; their island spending paid on arrival
##   (× onsen 1.5; the lodge doubles the tickets' worth). One random event a voyage (EVENTS: calm, dolphins, a floating
##   crate, fog, pirates). Pirates: hooks to cut in time, or a toll; a failure takes at most 10% of the trip's
##   income; passengers are never harmed.
## - **The crew**: hired once (goods and materials), paid a daily wage at midnight (coins + goods); with a captain the
##   ship sails full trips by itself. An unpaid wage stops the crew and becomes debt that grows 10% a day, capped
##   at +100% of what was owed; paying the debt brings the crew back.
## Saved in GameState.sea: {mothership, on_island, office: {windows, speed, queue, price}, sold_at, queue, waiting,
## waiting_since, cap_level, crew: {role: {hired_at}}, crew_paid_day, crew_stopped, debt: {owed, base, since_day},
## voyage: {event, income, passengers, ends, hooks}, trips}.
## Requests: unlock_mothership · travel {to} · set_sail {ride} · voyage_pirates {cut, toll} · voyage_crate ·
## voyage_end · office_upgrade {what} · hire_crew {role} · pay_debt · voyage_debug {event}.

const OPEN_LEVEL: int = 10
const MOTHERSHIP_COST: Dictionary = {"coins": 88888, "kokoro": 666,
	"items": {"wood": 300, "stone": 200, "bamboo": 100, "rope": 80, "iron_ore": 50}}  # (D1365: no koban: too hard to get; D1262 had 10)
## Tickets: the price by tier (upgrade "price"), seconds a sale takes at each window (upgrade "speed" faster).
const TICKET_PRICE: Array[int] = [60, 90, 130]
const SALE_SECONDS: Array[int] = [40, 28, 18]
const WINDOWS: Array[int] = [1, 2, 3]
const QUEUE_MOST: Array[int] = [8, 14, 22]
const CAPACITY: Array[int] = [12, 24, 40]
## Upgrades' costs: what -> [[coins, {items}] for the 2nd and 3rd level].
const UPGRADES: Dictionary = {
	"windows": [[6000, {"plank": 40, "nail": 20}], [15000, {"plank": 80, "nail": 40, "stone": 40}]],
	"speed": [[5000, {"rope": 20}], [12000, {"rope": 40, "cloth": 10}]],
	"queue": [[4000, {"stone": 30}], [10000, {"stone": 60, "bamboo": 30}]],
	"price": [[8000, {"dyed_cloth": 5}], [20000, {"dyed_cloth": 12, "porcelain": 6}]],
	"capacity": [[12000, {"plank": 60, "rope": 30}], [30000, {"plank": 120, "rope": 60, "iron_ore": 30}]],
}
## Local customers queue for tickets too: a sale every SALE_SECONDS, more often with tourists in port.
const TOURIST_RUSH: float = 2.0
## Passengers waiting longer than this lower the mood (once each time).
const PORT_WAIT_LONG: int = 600
## What each passenger spends on the island (coins), × 1.5 with the onsen; the lodge doubles the tickets' worth.
const ISLAND_SPEND: int = 40
## The voyage: seconds (skippable after the first; fog ×1.5), its events: [id, weight].
const VOYAGE_SECONDS: int = 45
const EVENTS: Array = [["calm", 50], ["dolphins", 15], ["crate", 15], ["fog", 10], ["pirates", 10]]
const PIRATE_HOOKS: int = 5
const PIRATE_LOSS_MOST: float = 0.10
const PIRATE_TOLL: float = 0.05
## The crew: role -> {hire: {items}, wage: [coins, {items}], effect}.
const CREW: Dictionary = {
	"captain": {"hire": {"coins": 5000, "rope": 30, "plank": 30}, "wage": [600, {"rice": 10}]},
	"sailor": {"hire": {"coins": 2000, "rope": 15}, "wage": [250, {"onigiri": 3}]},
	"lookout": {"hire": {"coins": 2500, "glassware": 2}, "wage": [250, {"green_tea": 2}]},
	"cook": {"hire": {"coins": 3000, "porcelain": 2}, "wage": [300, {"rice": 10, "miso": 2}]},
}
const DEBT_INTEREST: float = 0.10
const DEBT_CAP: float = 1.0
const GAME_DAY: int = 1440

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"unlock_mothership", &"travel", &"set_sail", &"voyage_pirates", &"voyage_crate", &"voyage_end",
			&"office_upgrade", &"hire_crew", &"pay_debt", &"voyage_debug", &"voyages_tick"]:
		backend.register(action, Callable(self, "_" + String(action)))


static func _s(state: GameState) -> Dictionary:
	if not state.sea.has("office"):
		state.sea["office"] = {"windows": 0, "speed": 0, "queue": 0, "price": 0, "capacity": 0}
	for k: String in ["crew"]:
		if not state.sea.has(k):
			state.sea[k] = {}
	return state.sea


static func mothership(state: GameState) -> bool:
	return bool(state.sea.get("mothership", false))


static func on_island(state: GameState) -> bool:
	return bool(state.sea.get("on_island", false))


static func up(state: GameState, what: String) -> int:
	return int((_s(state).office as Dictionary).get(what, 0))


static func capacity(state: GameState) -> int:
	return CAPACITY[up(state, "capacity")]


static func ticket_price(state: GameState) -> int:
	return TICKET_PRICE[up(state, "price")] * (2 if IslandRules.restored(state, "lodge") else 1)


static func waiting(state: GameState) -> int:
	return int(state.sea.get("waiting", 0))


static func queue(state: GameState) -> int:
	return int(state.sea.get("queue", 0))


## Tickets on sale: the mothership unlocked and its ticket office standing.
static func selling(state: GameState) -> bool:
	return mothership(state) and office_built(state)


static func office_built(state: GameState) -> bool:
	if state.built_now("ship_ticket_office") > 0:
		return true
	for p: Variant in state.market_pieces:
		if String((p as Dictionary).get("id", "")) == "ship_ticket_office" and not bool((p as Dictionary).get("bp", false)):
			return true
	return false


static func can_unlock(state: GameState) -> String:
	if state.level < OPEN_LEVEL or not SeaTrade.port_ready(state):
		return "locked"
	if mothership(state):
		return "already"
	if state.coins < int(MOTHERSHIP_COST.coins):
		return "not_enough_coins"
	if state.kokorozuke < int(MOTHERSHIP_COST.kokoro):
		return "not_enough_fox"
	for item: Variant in MOTHERSHIP_COST.items:
		if state.count(StringName(String(item))) < int(MOTHERSHIP_COST.items[item]):
			return "not_enough_materials"
	return ""


func _unlock_mothership(_r: BackendRequest) -> BackendResult:
	var why: String = can_unlock(game)
	if not why.is_empty():
		return BackendResult.refuse("", StringName(why))
	game.coins -= int(MOTHERSHIP_COST.coins)
	game.kokorozuke -= int(MOTHERSHIP_COST.kokoro)
	game.spend("mothership", int(MOTHERSHIP_COST.coins), int(MOTHERSHIP_COST.kokoro))
	for item: Variant in MOTHERSHIP_COST.items:
		game.add_item(StringName(String(item)), -int(MOTHERSHIP_COST.items[item]))
	game.sea["mothership"] = true
	game.island["ship"] = true  # (IslandRules.can_go: the island reached by it)
	game.add_xp(500)
	game.record(&"mothership")
	game.notify()
	return BackendResult.accept("", {"mothership": true})


func _travel(r: BackendRequest) -> BackendResult:
	var to := String(r.payload.get("to", ""))
	if not mothership(game):
		return BackendResult.refuse("", &"locked")
	if to not in ["island", "mainland"] or (to == "island") == on_island(game):
		return BackendResult.refuse("", &"already")
	game.sea["on_island"] = to == "island"
	var first: bool = to == "island" and not bool(game.sea.get("been", false))
	game.sea["been"] = true
	if to == "island":
		game.record(&"island_sail")
	game.notify()
	return BackendResult.accept("", {"to": to, "first": first})


# --- tickets and passengers (the tick) ------------------------------------------------------------------------------

## Tourists from the liner join the ticket queue (from level 10, about half of them).
static func tourists_arrive(state: GameState, n: int) -> void:
	if not selling(state):
		return
	state.sea["queue"] = queue(state) + n / 2
	_queue_check(state)


static func _queue_check(state: GameState) -> void:
	var most: int = QUEUE_MOST[up(state, "queue")]
	if queue(state) > most:
		state.sea["queue"] = most  # (the rest give up and go)
		if state.now() - int(state.sea.get("queue_told", 0)) > 600:
			state.sea["queue_told"] = state.now()
			state.record(&"queue_long")


## The office's sales since it last ran, the crew's wages at midnight, auto voyages. Returns what happened.
static func tick(state: GameState) -> Dictionary:
	var out: Dictionary = {"sold": 0, "wages": {}, "sailed": {}}
	if selling(state):
		var since: int = int(state.sea.get("sold_at", state.now()))
		var every: float = float(SALE_SECONDS[up(state, "speed")]) / float(WINDOWS[up(state, "windows")])
		if SeaTrade.liner_in(state):
			every /= TOURIST_RUSH
		var n: int = int(float(state.now() - since) / every)
		if n > 0:
			state.sea["sold_at"] = since + int(n * every)
			# (local customers come by themselves; tourists queued first: either way a sale needs room on the ship)
			var room: int = capacity(state) - waiting(state)
			var sold: int = mini(n, room)
			if sold > 0:
				var pay: int = sold * ticket_price(state)
				state.coins += pay
				state.earn("tickets", pay)
				if waiting(state) == 0:
					state.sea["waiting_since"] = state.now()
				state.sea["waiting"] = waiting(state) + sold
				state.sea["queue"] = maxi(0, queue(state) - sold)
				state.record(&"ticket_sold", sold)
				out.sold = sold
			if n > room:
				state.sea["queue"] = queue(state) + (n - room)
				_queue_check(state)
		if not state.sea.has("sold_at"):
			state.sea["sold_at"] = state.now()
	if waiting(state) > 0 and state.now() - int(state.sea.get("waiting_since", state.now())) > PORT_WAIT_LONG \
			and not crew_sails(state):
		state.sea["waiting_since"] = state.now()
		state.record(&"port_wait_long")
	out.wages = pay_wages(state)
	if crew_sails(state) and waiting(state) >= capacity(state) and (state.sea.get("voyage", {}) as Dictionary).is_empty():
		out.sailed = auto_voyage(state)
	return out


# --- voyages --------------------------------------------------------------------------------------------------------

static func pick_event(state: GameState, salt: String) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("voyage" + salt)
	var weights: Array = []
	var total: float = 0.0
	for e: Array in EVENTS:
		var w: float = float(e[1])
		if String(e[0]) == "pirates":
			w *= pirate_factor(state)
		weights.append(w)
		total += w
	var roll: float = rng.randf() * total
	for i: int in EVENTS.size():
		roll -= float(weights[i])
		if roll < 0.0:
			return String(EVENTS[i][0])
	return "calm"


## Pirates come less with a lookout (×0.5) and with the ship's guards (the sailors, ×0.8).
static func pirate_factor(state: GameState) -> float:
	var f: float = 1.0
	if crew_working(state, "lookout"):
		f *= 0.5
	if crew_working(state, "sailor"):
		f *= 0.8
	return f


## A trip's income: the passengers' island spending (× onsen 1.5).
static func trip_income(state: GameState, passengers: int) -> int:
	var spend: float = ISLAND_SPEND * (1.5 if IslandRules.restored(state, "onsen") else 1.0)
	if crew_working(state, "cook"):
		spend *= 1.1
	return int(round(passengers * spend))


func _set_sail(r: BackendRequest) -> BackendResult:
	if not mothership(game):
		return BackendResult.refuse("", &"locked")
	if not (game.sea.get("voyage", {}) as Dictionary).is_empty():
		return BackendResult.refuse("", &"already")
	var p: int = waiting(game)
	var trips: int = int(game.sea.get("trips", 0)) + 1
	var ev: String = pick_event(game, str(trips) + str(game.now()))
	if trips == 1:
		ev = "calm"  # (the first voyage: a calm sea)
	var secs: int = int(VOYAGE_SECONDS * (1.5 if ev == "fog" else 1.0))
	game.sea["trips"] = trips
	game.sea["voyage"] = {"event": ev, "passengers": p, "income": trip_income(game, p), "ends": game.now() + secs,
		"hooks": PIRATE_HOOKS if ev == "pirates" else 0, "ride": bool(r.payload.get("ride", true)), "to_island": not on_island(game)}
	game.sea["waiting"] = 0
	game.notify()
	return BackendResult.accept("", game.sea.voyage)


## Pirates: `cut` hooks cut in time (all of them: they sail off and drop a chest), or `toll` paid (a small share).
func _voyage_pirates(r: BackendRequest) -> BackendResult:
	var v: Dictionary = game.sea.get("voyage", {})
	if String(v.get("event", "")) != "pirates" or v.has("pirates"):
		return BackendResult.refuse("", &"not_ready")
	var cut: int = int(r.payload.get("cut", 0))
	var toll: bool = bool(r.payload.get("toll", false))
	var income: int = int(v.income)
	var out: Dictionary = {}
	if cut >= int(v.hooks):
		v["pirates"] = "won"
		var chest: int = 150 + 10 * int(v.passengers)
		game.coins += chest
		game.earn("voyages", chest)
		out = {"won": true, "chest": chest}
	elif toll:
		v["pirates"] = "toll"
		v["income"] = income - int(round(income * PIRATE_TOLL))
		out = {"toll": income - int(v.income)}
	else:
		v["pirates"] = "lost"
		v["income"] = income - int(round(income * PIRATE_LOSS_MOST))  # (at most 10%; passengers never harmed)
		out = {"lost": income - int(v.income)}
	game.record(StringName("pirates_" + String(v.pirates)))
	return BackendResult.accept("", out)


## A floating crate clicked: bonus materials or a foreign seed.
func _voyage_crate(_r: BackendRequest) -> BackendResult:
	var v: Dictionary = game.sea.get("voyage", {})
	if String(v.get("event", "")) != "crate" or v.has("crate"):
		return BackendResult.refuse("", &"not_ready")
	v["crate"] = true
	var got: Dictionary = {"plank": 6, "rope": 4}
	for k: String in got:
		game.add_item(StringName(k), int(got[k]))
	var rare: Variant = RareSeeds.roll(game, RarityTier.Tier.RARE, true, "voyage_crate" + str(game.sea.get("trips", 0)))
	return BackendResult.accept("", {"got": got, "rare": rare})


## The voyage arrives (its time over, or skipped after the first): income paid, the player where the ship went.
func _voyage_end(r: BackendRequest) -> BackendResult:
	var v: Dictionary = game.sea.get("voyage", {})
	if v.is_empty():
		return BackendResult.refuse("", &"not_ready")
	var skip: bool = bool(r.payload.get("skip", false)) and int(game.sea.get("trips", 0)) > 1
	if game.now() < int(v.ends) and not skip:
		return BackendResult.refuse("", &"not_ready")
	if String(v.event) == "pirates" and not v.has("pirates"):
		v["pirates"] = "lost"  # (left alone: the 10% taken)
		v["income"] = int(v.income) - int(round(int(v.income) * PIRATE_LOSS_MOST))
	var tips: int = 0
	if String(v.event) == "dolphins":
		tips = 2 + int(v.passengers) / 4
		game.kokorozuke += tips
	game.coins += int(v.income)
	game.earn("voyages", int(v.income), tips)
	if bool(v.get("ride", true)):
		game.sea["on_island"] = bool(v.get("to_island", true))
		if bool(v.get("to_island", true)):
			game.record(&"island_sail")
	game.record(&"voyage", 1)
	game.record(&"passengers", int(v.passengers))
	if int(v.passengers) > 0:
		game.record(&"tourists_happy")
	game.sea["voyage"] = {}
	game.notify()
	return BackendResult.accept("", {"income": int(v.income), "tips": tips, "event": String(v.event)})


## A crewed trip by itself: resolved at once (the lookout sees pirates off; otherwise the 10% taken).
static func auto_voyage(state: GameState) -> Dictionary:
	var p: int = waiting(state)
	var trips: int = int(state.sea.get("trips", 0)) + 1
	var ev: String = pick_event(state, "auto" + str(trips))
	var income: int = trip_income(state, p)
	if ev == "pirates" and not crew_working(state, "lookout"):
		income -= int(round(income * PIRATE_LOSS_MOST))
	state.sea["trips"] = trips
	state.sea["waiting"] = 0
	state.coins += income
	state.earn("voyages", income)
	state.record(&"voyage", 1)
	state.record(&"passengers", p)
	return {"income": income, "event": ev, "passengers": p}


# --- the ticket office's upgrades -----------------------------------------------------------------------------------

func _office_upgrade(r: BackendRequest) -> BackendResult:
	var what := String(r.payload.get("what", ""))
	if not UPGRADES.has(what) or not mothership(game):
		return BackendResult.refuse("", &"bad_request")
	var lv: int = up(game, what)
	if lv >= 2:
		return BackendResult.refuse("", &"already")
	var cost: Array = UPGRADES[what][lv]
	if game.coins < int(cost[0]):
		return BackendResult.refuse("", &"not_enough_coins")
	for item: Variant in cost[1]:
		if game.count(StringName(String(item))) < int(cost[1][item]):
			return BackendResult.refuse("", &"not_enough_materials")
	game.coins -= int(cost[0])
	game.spend("ticket_office", int(cost[0]))
	for item: Variant in cost[1]:
		game.add_item(StringName(String(item)), -int(cost[1][item]))
	(_s(game).office as Dictionary)[what] = lv + 1
	game.record(&"upgrade")
	game.notify()
	return BackendResult.accept("", {"what": what, "level": lv + 1})


# --- the crew -------------------------------------------------------------------------------------------------------

static func crew_hired(state: GameState, role: String) -> bool:
	return (_s(state).crew as Dictionary).has(role)


static func crew_working(state: GameState, role: String) -> bool:
	return crew_hired(state, role) and not bool(state.sea.get("crew_stopped", false))


static func crew_sails(state: GameState) -> bool:
	return crew_working(state, "captain")


static func day_of(unix: int) -> int:
	return floori(float(unix) / GAME_DAY)


## The crew's daily wage: [coins, {items}].
static func wage(state: GameState) -> Array:
	var coins: int = 0
	var items: Dictionary = {}
	for role: Variant in _s(state).crew:
		var w: Array = CREW[String(role)].wage
		coins += int(w[0])
		for k: Variant in w[1]:
			items[String(k)] = int(items.get(String(k), 0)) + int(w[1][k])
	return [coins, items]


## The debt now: what was owed plus 10% a game day since, capped at +100%.
static func debt(state: GameState) -> int:
	var d: Dictionary = state.sea.get("debt", {})
	if d.is_empty():
		return 0
	var days: int = maxi(0, day_of(state.now()) - int(d.since_day))
	var grown: float = minf(DEBT_CAP, DEBT_INTEREST * days)
	return int(round(float(d.owed) * (1.0 + grown)))


## Wages at each midnight passed since the last: paid from coins and the storehouse; unpaid → the crew stops and the
## wage (its goods at their price) goes onto the debt.
static func pay_wages(state: GameState) -> Dictionary:
	if (_s(state).crew as Dictionary).is_empty():
		return {}
	var today: int = day_of(state.now())
	var last: int = int(state.sea.get("crew_paid_day", today))
	state.sea["crew_paid_day"] = today
	var out: Dictionary = {"paid": 0, "unpaid": 0}
	for day: int in range(last + 1, today + 1):
		var w: Array = wage(state)
		var ok: bool = not bool(state.sea.get("crew_stopped", false)) and state.coins >= int(w[0])
		for k: Variant in w[1]:
			ok = ok and state.count(StringName(String(k))) >= int(w[1][k])
		if ok:
			state.coins -= int(w[0])
			for k: Variant in w[1]:
				state.add_item(StringName(String(k)), -int(w[1][k]))
			state.spend("wages", int(w[0]))
			out.paid = int(out.paid) + int(w[0])
		elif not bool(state.sea.get("crew_stopped", false)):
			var owed: int = int(w[0])
			for k: Variant in w[1]:
				var it: ItemData = state.items.get(StringName(String(k))) as ItemData
				owed += (it.price if it != null else 5) * int(w[1][k])
			state.sea["crew_stopped"] = true
			state.sea["debt"] = {"owed": owed, "since_day": day}
			out.unpaid = owed
			state.record(&"crew_unpaid")
	return out


func _hire_crew(r: BackendRequest) -> BackendResult:
	var role := String(r.payload.get("role", ""))
	if not CREW.has(role) or not mothership(game):
		return BackendResult.refuse("", &"bad_request")
	if crew_hired(game, role):
		return BackendResult.refuse("", &"already")
	if role != "captain" and not crew_hired(game, "captain"):
		return BackendResult.refuse("", &"not_ready")  # (a captain first)
	var cost: Dictionary = CREW[role].hire
	if game.coins < int(cost.get("coins", 0)):
		return BackendResult.refuse("", &"not_enough_coins")
	for item: Variant in cost:
		if String(item) != "coins" and game.count(StringName(String(item))) < int(cost[item]):
			return BackendResult.refuse("", &"not_enough_materials")
	game.coins -= int(cost.get("coins", 0))
	game.spend("crew", int(cost.get("coins", 0)))
	for item: Variant in cost:
		if String(item) != "coins":
			game.add_item(StringName(String(item)), -int(cost[item]))
	(_s(game).crew as Dictionary)[role] = {"hired_at": game.now()}
	if not game.sea.has("crew_paid_day"):
		game.sea["crew_paid_day"] = day_of(game.now())
	game.record(&"hire_crew")
	game.notify()
	return BackendResult.accept("", {"role": role})


func _pay_debt(_r: BackendRequest) -> BackendResult:
	var owed: int = debt(game)
	if owed <= 0:
		return BackendResult.refuse("", &"already")
	if game.coins < owed:
		return BackendResult.refuse("", &"not_enough_coins")
	game.coins -= owed
	game.spend("wages", owed)
	game.sea.erase("debt")
	game.sea["crew_stopped"] = false
	game.sea["crew_paid_day"] = day_of(game.now())
	game.notify()
	return BackendResult.accept("", {"paid": owed})


func _voyages_tick(_r: BackendRequest) -> BackendResult:
	var out: Dictionary = tick(game)
	if int(out.sold) > 0 or not (out.wages as Dictionary).is_empty() or not (out.sailed as Dictionary).is_empty():
		game.notify()
	return BackendResult.accept("", out)


## Debug: the next voyage's event forced (pirates…), or debt added.
func _voyage_debug(r: BackendRequest) -> BackendResult:
	if r.payload.has("debt"):
		game.sea["crew_stopped"] = true
		game.sea["debt"] = {"owed": int(r.payload.debt), "since_day": day_of(game.now())}
		return BackendResult.accept("", {"debt": debt(game)})
	var v: Dictionary = game.sea.get("voyage", {})
	if v.is_empty():
		return BackendResult.refuse("", &"not_ready")
	v["event"] = String(r.payload.get("event", "pirates"))
	v["hooks"] = PIRATE_HOOKS if String(v.event) == "pirates" else 0
	return BackendResult.accept("", v)
