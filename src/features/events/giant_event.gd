class_name GiantEvent
extends Node
## The giant spirits in the market (docs/events.md Phase 2; D1126): what the player sees and does. Every change goes
## through GiantRules as a request; sounds and the reward follow an accepted result (rule 7).
##
## From Town level 3 (D1182) a giant comes every night at a random hour (GiantRules.plan_for: which one, its window, its
## strength; the forecast shows it). At dusk a notice names it, its window and its liked goods with how many the player
## has; 30 game minutes before, a warning with the tip about shrines. In its window, with the player at the market, it
## walks in from the market's edge (about 35 s); no customers come and those near it run (D1151). Its meter over its
## head (GiantMeter) shows how full it is and its time left; the tray (GiantBar) shows its liked goods: a click on one
## throws it (it stands still to eat, D1154), a click on the giant itself counts a little (D1146). Hungry (under 60%),
## it roams the market smashing every building and service it reaches (D1148, D1150); a glowing bell over a shrine or
## the temple it is near pushes it back (D1152). Full in time: it sits, eats, waves and goes, the grand pack; its time
## up at 60% or more: the fine pack; less: the normal pack and a last smash (D1139). The player leaving the market lets
## it go (no loss, no reward). The whole visit is one batch request at its end (giant_end).

enum Phase { NONE, WALK, CENTRE, HAPPY, LEAVING }

const TICK: float = 1.0
const SIZE: float = 2.0  # (D1116: the giants twice their built size)
const HIT_PIXELS: float = 170.0
const RING_SHADER: Shader = preload("res://src/features/events/protection_ring.gdshader")
const _WORDS: Array = ["calm", "normal", "strong"]  # i18n

var play: GamePlay
var phase: Phase = Phase.NONE
var giant: MarketCharacter
var data: GiantData
var cast: CastCharacterData
var bar: CanvasLayer  # (GiantBar)
var meter: Node3D  # (D1138: GiantMeter, over its head)
var _tick: float = 0.0
var _busy: bool = false
var _session_since: int = -1
var _told_dusk: int = -1  # (the game day each notice was given)
var _told_near: int = -1
var _thrown: Dictionary = {}  # item -> how many thrown this visit (taken from the storehouse at the end)
var _meter: float = 0.0
var _centre: Vector3 = Vector3.ZERO
var _edge: Vector3 = Vector3.ZERO
var _at_centre_since: float = -1.0
var _time: float = 0.0
## D1130: the F8 test panel lets a giant come below Town level 8 (debug builds only).
var test_any_level: bool = false
var _grow: float = 1.0  # (D1128: Mikoshi-nyūdō's height now, times its size)
var _landed: String = ""  # (D1128: the stall Ōgama hops to)
var _hopping: bool = false
var _step_in: float = 0.0  # (heavy footsteps: the camera shakes a little)
var _ice: Dictionary = {}  # (D1128: store -> its frost sign, while Yuki-nyūdō's freeze lasts)
var _defs: Array[Dictionary] = []  # (D1131: the defences standing, refreshed each second)
var _hit: Dictionary = {}  # (defence uids that already stopped it this visit)
var _stunned_until: float = -1.0
var _base_pace: float = 1.0
var _defended: bool = false
var _rings: Dictionary = {}  # (build mode: defence uid -> its gold ring)
var _clicks: int = 0  # (D1146: plain clicks on it this visit)
var _hop_tw: Tween
var _last_click: int = 0
var _queue: Array[String] = []  # (D1139: goods caught and not yet eaten: the meter fills as it eats each)
var _eat_in: float = 0.0
var _smash_in: float = 0.0
var _smashing: bool = false
var _wrecks: Dictionary = {}  # (lot -> its wreck node, over the building)
var _fresh: Dictionary = {}  # (D1159: smashed just now: its fall is animated)
var _smashed_now: Array = []  # (D1174: [uid, name] smashed this visit)


var _away: bool = false  # (D1307: the player is away from the market mid-visit: it waits)


func _process(delta: float) -> void:
	_time += delta
	if not _away and (giant == null or giant.is_inside_tree()):  # (D1307: nothing moves while the market is away)
		_animate(delta)
	_tick -= delta
	if _tick > 0.0 or _busy or play == null or play.game == null:
		return
	_tick = TICK
	_step()


func _market() -> MarketBase:
	return play.places.places.get(&"market") as MarketBase if play.places != null else null


## Once a second: tonight's plan, its notices, the arrival, the visit's end.
func _step() -> void:
	var game: GameState = play.game
	var cfg: EventsConfig = ThiefRules.config()
	if not game.giant.is_empty() and giant == null and int(game.giant.get("since", -2)) != _session_since:
		_busy = true  # (a visit from another session: the game was closed: it ends, nothing lost)
		await Backend.submit(BackendRequest.new(&"giant_tidy", {}))
		_busy = false
		return
	_defs = GiantRules.placed_defences(game)  # (D1131: the defences, and in build mode their rings, at any level)
	_show_rings()
	_sync_wrecks()  # (D1139: the smashed buildings, broken until repaired)
	_refresh_bell()
	if game.level < cfg.giant_level and not (test_any_level and OS.is_debug_build()):
		return
	var plan: Dictionary = GiantRules.tonight(game)
	if plan.is_empty():
		_busy = true
		await Backend.submit(BackendRequest.new(&"giant_plan", {}))
		_busy = false
		return
	_festival_view(plan)  # (D1310: its scene while it is on and the player is at the market)
	if bool(plan.get("festival", false)):  # (D1303: the Lantern Festival: no giant to face; its reward once)
		if GiantRules.festival_now(game) and not bool(plan.get("festival_claimed", false)) and not _busy:
			_busy = true
			var fr: BackendResult = await Backend.submit(BackendRequest.new(&"festival_claim", {}))
			_busy = false
			if fr.accepted and play != null and play.hud != null:
				play.hud.toast(tr("The Lantern Festival! Under the full moon the giant spirits come in peace.") + "  " \
					+ Money.t("+%d銭  +%d心付") % [int(fr.data.coins), int(fr.data.kokoro)], Color("ffb347"))
		return
	var g: GiantData = GiantRules.giant_of(String(plan.giant))
	if g == null:
		return
	var day: int = int(plan.day)
	var hour: float = MarketRules.hour_of(game.now())
	if hour >= cfg.giant_dusk_hour and _told_dusk != day:
		_told_dusk = day
		if game.now() < int(plan.from):
			_dusk_notice(g, plan)
		else:  # (D1138: tonight's giant comes after midnight: the next game day's plan, early hours)
			var next: Dictionary = GiantRules.plan_for(game, day + 1)
			var ng: GiantData = GiantRules.giant_of(String(next.get("giant", "")))
			if ng != null and Weather.game_hour(int(next.from)) < cfg.giant_dusk_hour:
				_dusk_notice(ng, next)
	# (a game minute is a real second: MARKET_SECONDS 1440)
	var warn: int = int(cfg.giant_warn_minutes + GiantRules.watch(game).x)  # (D1131: watchtowers warn earlier)
	if game.now() >= int(plan.from) - warn and game.now() < int(plan.from) and _told_near != day:
		_told_near = day
		_near_notice(g)
	var market := _market()
	var at_market: bool = market != null and play.places.current == &"market"
	# D1307 (the owner: "the giant's bar resets when I go to another area and come back; the shrine bell too, and its
	# place"): the player leaving the market no longer ends the visit (it came back fresh: a full bar, the bells anew,
	# from the gate). The visit waits, as it is: its meter, what it ate, the bells' rests, where it stands.
	# D1350 (the owner: "away from the market, the giant's time-out should keep running; now it stops"): its time goes on
	# while the player is away (no giant_pause now; a visit paused before is resumed once); its time up while away, it
	# goes as it would with the player there
	if giant != null and game.giant.has("paused_at"):
		_busy = true
		await Backend.submit(BackendRequest.new(&"giant_resume", {}))
		_busy = false
	if giant != null and not at_market:
		if not _away:
			_away = true
			if bar != null and is_instance_valid(bar):
				bar.set(&"visible", false)  # (its goods bar waits with it)
		if (phase == Phase.WALK or phase == Phase.CENTRE) and not game.giant.is_empty() \
				and game.now() >= int(game.giant.get("until", 0)):
			await _time_up()
		return
	if giant != null and _away:
		_away = false
		if bar != null and is_instance_valid(bar):
			bar.set(&"visible", true)
		_refresh_bar()
	if giant == null and game.giant.is_empty() and at_market and market.layout != null \
			and game.now() >= int(plan.from) and game.now() <= int(plan.to) and not bool(plan.get("came", false)):
		await _arrive(market, g)
	_thaw()
	if giant != null and data != null and data.freeze_seconds > 0 and phase == Phase.WALK:
		await _freeze_near(market)
	# D1139 (the owner: "a time-out for the giant to disappear"): its time up, it goes; what it got decides the pack
	if giant != null and (phase == Phase.WALK or phase == Phase.CENTRE) and not game.giant.is_empty() \
			and game.now() >= int(game.giant.get("until", 0)):
		await _time_up()
		return
	if giant != null and market != null and not game.giant.is_empty():
		_roam(market)  # (D1150: hungry, it goes building to building)
		_flee(market)  # (D1151: everyone near it runs away)


## D1310: the Lantern Festival's scene (sky lanterns, giants strolling in peace) at the market while it is on.
var _festival: FestivalScene


func _festival_view(plan: Dictionary) -> void:
	var market := _market()
	var on: bool = bool(plan.get("festival", false)) and GiantRules.festival_now(play.game) \
		and play.game.now() <= int(plan.get("to", 0)) and market != null and market.layout != null
	if on and (_festival == null or not is_instance_valid(_festival)):
		_festival = FestivalScene.new()
		_festival.name = "LanternFestival"
		_festival.market = market
		_festival.day = int(plan.get("day", 0))
		market.add_child(_festival)
	elif not on and _festival != null and is_instance_valid(_festival):
		_festival.queue_free()
		_festival = null


## The liked items tonight as words with what the player has: "rice (6), pumpkins (0)".
func _liked_words(g: GiantData) -> String:
	var parts: Array[String] = []
	for id: Variant in GiantRules.liked_now(play.game, g):
		parts.append("%s (%d)%s" % [Icons.name_of(String(id)), play.game.count(StringName(String(id))),
			" ★" if g.favourites.has(String(id)) else ""])
	if parts.is_empty():
		return tr("nothing in season")
	# D1141 (the request: "if the player has none of the liked items, the warning says so and suggests what to make or
	# harvest"): its favourite (else its first liked good), and how to get it
	var liked: Dictionary = GiantRules.liked_now(play.game, g)
	if liked.keys().all(func(k: Variant) -> bool: return play.game.count(StringName(String(k))) <= 0):
		var pick: String = String(g.favourites[0]) if not g.favourites.is_empty() and liked.has(String(g.favourites[0])) else String(liked.keys()[0])
		return ", ".join(parts) + ". " + tr("You have none yet: %s, %s") % [Icons.name_of(pick), play.why_short(pick)]
	return ", ".join(parts)


func _clock(t: int) -> String:
	var h: float = MarketRules.hour_of(t)
	return "%02d:%02d" % [int(h) % 24, int(round((h - floor(h)) * 60.0)) % 60]


## D1183: the notices show this giant's face.
func _face(g: GiantData) -> String:
	if g == null:
		return "moon"
	play.event_faces["giant"] = "portrait:%s" % String(g.character)
	return String(play.event_faces["giant"])


func _dusk_notice(g: GiantData, plan: Dictionary) -> void:
	_face(g)
	play.notify("giant", tr("%s may come tonight between %s and %s (%s). It loves: %s.") % [tr(g.display_name),
		_clock(int(plan.from)), _clock(int(plan.to)), tr(String(GiantRules.STRENGTH_WORDS[int(plan.strength)])), _liked_words(g)],
		null, "", "", "", GiantRules.liked_now(play.game, g).keys())  # (D1189: the goods' pictures)


func _near_notice(g: GiantData) -> void:
	_face(g)
	play.notify("giant", tr("%s is coming soon! Have its favourite goods ready: %s.") % [tr(g.display_name), _liked_words(g)] + " "
		+ tr("Tip: build a shrine or the temple in its way, then ring its bell when the giant is near."),
		func() -> void: play.open_storehouse(), "", "", "", GiantRules.liked_now(play.game, g).keys())  # (D1189)
	if play.places.current != &"market":  # (D1183: elsewhere: in the middle, a click takes the player to the market)
		play.hud.toast(tr("%s is coming soon! Click here to go to the market.") % tr(g.display_name), GIANT_TOAST, _face(g), false,
			func() -> void:
				play.close_all_modals()  # (D1188)
				play.places.switch_to(&"market"))
	play._sound(StringName("%s_warn" % g.id))  # (D1137: its own warning)


## It arrives: the visit starts (giant_come), it walks in from the edge toward the market's middle.
func _arrive(market: MarketBase, g: GiantData) -> void:
	_face(g)
	_busy = true
	# (D1230, the owner: "a thief can't come when the giant is there": one in town runs off first, its notice gone
	# before the giant's)
	var thieves: Node = play.get_node_or_null(^"ThiefEvent")
	if thieves != null and thieves.has_method(&"flee_from_giant") and not play.game.thief.is_empty():
		await thieves.call(&"flee_from_giant")
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"giant_come", {}))
	_busy = false
	if not r.accepted:
		return
	_session_since = int(r.data.since)
	data = g
	cast = load("res://data/characters/%s.tres" % String(g.character)) as CastCharacterData
	if cast == null:
		await _end("left")
		return
	_thrown = {}
	_meter = 0.0
	_clicks = 0
	_smashed_now.clear()
	_queue.clear()
	_smash_in = 3.0
	_target = ""
	_centre = _middle(market)
	_landed = ""
	_grow = 1.0
	match String(g.behaviour):
		"from_sea_targets_fish_stalls":  # (D1128: Umibōzu heads for a fish stall first)
			var fish: BuildingSlot = _stall_of(market, "fish")
			if fish != null:
				_centre = fish.buy_spot(fish.level)
		"hops_onto_stalls":  # (D1128: Ōgama hops to the fullest stall and sits on it)
			var full: BuildingSlot = _stall_of(market, "")
			if full != null:
				_landed = String(full.id)
				_centre = full.position
	# (D1158, D1160, the owner: "from the gate: right after the bridge": it comes in, and goes out, on the town side of
	# the bridge nearest the gate)
	_edge = _entry_point(market)
	_hit = {}
	_stunned_until = -1.0
	_defended = ThiefRules.config().giant_defended_ends and int(r.data.get("strength", 1)) == 0 and not g.never_loss \
		and GiantRules.defence_score(play.game, g) >= ThiefRules.config().defended_score
	if _defended:  # (D1131: a calm night in a defended town: it stops at the edge, bows and goes)
		_centre = _edge.lerp(_centre, 0.18)
		_landed = ""
	var c := MarketCharacter.new()
	c.name = "Giant_%s" % g.id
	c.model_scene = cast.model
	c.colour_texture = cast.colour_texture
	c.model_scale = SIZE
	c.lighting = market.lighting
	c.walk_speed = cast.walk_speed_m_s * sqrt(SIZE)
	c.pace = MarketCharacter.WALK_PACE * g.pace
	var path_m: float = Vector2(_edge.x, _edge.z).distance_to(Vector2(_centre.x, _centre.z)) * 1.25
	if c.walk_speed > 0.0:  # (D1139: in about giant_walk_in seconds, near or far: never so slow its time runs out first)
		c.pace = maxf(c.pace, path_m / (ThiefRules.config().giant_walk_in * c.walk_speed))
	_base_pace = c.pace
	c.pause_seconds = 0.0
	c.still_face = cast.still_face
	c.shadow_size = 0.42 * cast.height_m * SIZE
	c.position = _edge
	c.float_height = g.float_m  # (D1128: Bakekujira floats over the town)
	market.add_child(c)
	if g.leave_style == &"sink":  # (it rises out of the water, its "rise" clip playing: D1137)
		c.float_height = -cast.height_m * SIZE
		c.play_action(&"rise")
		c.create_tween().tween_property(c, "float_height", 0.0, 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not cast.effects.is_empty():
		c.add_child(SpiritEffects.from_data(cast))
	# (D1139: its name is on its meter now, no plate under it)
	meter = (load("res://src/features/events/giant_meter.gd") as GDScript).new()  # (D1138: its satisfaction overhead)
	meter.set(&"height", cast.height_m * SIZE * RarityPlate.HEIGHT_FACTOR + RarityPlate.HEIGHT_OFFSET + 0.6 + g.float_m)
	meter.set(&"giant_name", tr(g.display_name))
	meter.set(&"base_float", g.float_m)  # (D1207: it follows the giant's float)
	meter.set(&"strength", int(r.data.get("strength", 1)))
	meter.set(&"almost", ThiefRules.config().giant_almost)
	meter.set(&"show_sprite", false)  # (D1321: the card over its head is GiantBar's: name, time, bar and goods in one)
	c.add_child(meter)
	meter.call(&"set_time_left", int(r.data.get("until", play.game.now())) - play.game.now())
	giant = c
	if g.leave_style == &"sink":  # (D1137: it walks once it has risen)
		var risen := c
		Later.after(self, 2.4).connect(func() -> void:
			if giant == risen and is_instance_valid(risen) and phase == Phase.WALK:
				risen.stop_action()
				_walk_to(_centre))
	elif _landed.is_empty():
		_walk_to(_centre)
	phase = Phase.WALK
	_scare_customers(market)
	_at_centre_since = -1.0
	_show_bar()
	play.notify("giant", tr("%s is coming! Customers are running away!") % tr(g.display_name), func() -> void: _look(true))
	# (D1170; D1183, the owner: "when the giant comes, the same notice as the thief": in the middle, held while it is
	# here, a click finds it)
	play.hud.toast(tr("%s is coming! Customers are running away! Click here to see it.") % tr(g.display_name), GIANT_TOAST, _face(g), true,
		func() -> void: _look(true))
	play._sound(StringName("%s_warn" % g.id))
	_look()


## The market's middle: the stalls' centre (the shops it wanders to).
func _middle(market: MarketBase) -> Vector3:
	var sum := Vector3.ZERO
	var n: int = 0
	for b: BuildingSlot in market.layout.buildings:
		if b.in_menu:
			sum += b.position
			n += 1
	return sum / float(n) if n > 0 else market.layout.gate_point


## A street point far from the middle: where it comes in.
func _far_edge(market: MarketBase, mid: Vector3) -> Vector3:
	var best := market.layout.gate_point
	var far: float = 0.0
	for w: Vector2 in market.layout.walk_points:
		var d: float = w.distance_to(Vector2(mid.x, mid.z))
		if d > far and d < 45.0 + GiantRules.watch(play.game).y:  # (D1131: watchtowers: it comes in farther out)
			far = d
			best = Vector3(w.x, 0, w.y)
	return best


func _walk_to(to: Vector3) -> void:
	var market := _market()
	var pts := PackedVector3Array()
	for p: Vector2 in market.layout.path(Vector2(giant.position.x, giant.position.z), Vector2(to.x, to.z)):
		pts.append(Vector3(p.x, 0, p.y))
	if pts.is_empty():
		pts.append(to)
	giant.walk(pts, true)


func _arrived(to: Vector3) -> bool:
	return Vector2(giant.position.x, giant.position.z).distance_to(Vector2(to.x, to.z)) < 1.2


const GIANT_TOAST: Color = Color(0.72, 0.52, 1.0)
## D1183: the camera's zoom when it finds the giant (a little farther out than for a thief: it is big).
const FOCUS_ZOOM: float = 0.3


func _look(from_notice: bool = false) -> void:
	if from_notice and play != null:
		play.close_all_modals(true)  # (D1188: from its notice: nothing in front of it; D1284: every card)
	var m := _market()
	if giant != null and is_instance_valid(giant) and m != null and play.places.current == &"market":
		m.camera.target_position = Vector3(giant.global_position.x, m.camera.target_position.y, giant.global_position.z)
		m.camera.target_zoom = minf(m.camera.target_zoom, FOCUS_ZOOM)


func _animate(delta: float) -> void:
	if giant == null or not is_instance_valid(giant):
		return
	if data.grow_to > 1.0 and phase == Phase.CENTRE:  # (D1128: Mikoshi-nyūdō grows while it stands)
		_grow = minf(data.grow_to, _grow + delta * (data.grow_to - 1.0) / ThiefRules.config().giant_patience)
		giant.scale = Vector3.ONE * _grow
	if phase == Phase.WALK and data.float_m <= 0.0:
		_step_in -= delta
		if _step_in <= 0.0:
			_step_in = 1.1 if data.behaviour != &"hops_onto_stalls" else 99.0
			if not giant.waypoints.is_empty():  # (D1137: its own footsteps, swish or slosh, while it walks)
				_shake(0.05)
				play._sound(StringName("%s_move" % data.id))
	elif phase == Phase.WALK and data.float_m > 0.0:  # (the whale's slow hum now and then)
		_step_in -= delta
		if _step_in <= 0.0:
			_step_in = 4.0
			play._sound(StringName("%s_move" % data.id))
	_eat(delta)
	if meter != null and is_instance_valid(meter) and not play.game.giant.is_empty():
		meter.call(&"set_time_left", int(play.game.giant.get("until", 0)) - play.game.now())
	if bar != null and is_instance_valid(bar) and not play.game.giant.is_empty():
		bar.call(&"set_time_left", int(play.game.giant.get("until", 0)) - play.game.now())
	if _cd_store != "" and (phase == Phase.WALK or phase == Phase.CENTRE):
		_pound(delta)  # (D1169: at a building, pounding it while its countdown runs)
	if phase == Phase.WALK:
		if _time < _stunned_until:
			return
		if _stunned_until > 0.0:  # (the stop is over: on it goes)
			_stunned_until = -1.0
			giant.stop_action()  # (D1376: its stagger over)
			if _landed.is_empty():
				_walk_to(_centre)
		if _defences_stop():
			return
	match phase:
		Phase.WALK:
			if not _landed.is_empty() and not _hopping and not _arrived(_centre):
				_hop_toward(_centre)
			if _arrived(_centre) and not _hopping and _defended:
				giant.walk(PackedVector3Array())
				giant.play_action(&"wave")  # (it bows and goes)
				phase = Phase.HAPPY
				_end("defended")
				return
			if _arrived(_centre) and not _hopping:
				giant.walk(PackedVector3Array())
				giant.play_action(data.centre_action)  # (D1137: reaching for the fish, looking down…)
				if not _landed.is_empty():  # (Ōgama sits up on its stall's roof)
					giant.float_height = 3.0
				giant.play_action(&"look_around")
				phase = Phase.CENTRE
				_at_centre_since = _time
		Phase.LEAVING:
			if _arrived(_edge) or giant.waypoints.is_empty():
				_clear()


func _show_bar() -> void:
	bar = (load("res://src/ui/game/giant_bar.gd") as GDScript).new()
	add_child(bar)
	var plan: Dictionary = GiantRules.tonight(play.game)
	bar.call(&"set_giant", tr(data.display_name), tr(String(GiantRules.STRENGTH_WORDS[int(plan.get("strength", 1))])),
		CustomerBook.portrait(StringName(String(data.character))), int(plan.get("strength", 1)))
	bar.set(&"anchor", meter)  # (D1321: the card follows the point over its head)
	bar.call(&"set_almost", ThiefRules.config().giant_almost)
	if not play.game.giant.is_empty():
		bar.call(&"set_time_left", int(play.game.giant.get("until", 0)) - play.game.now())
	bar.connect(&"picked", func(id: String) -> void:  # (D1152: a click on a good throws it to the giant)
		if giant != null and (phase == Phase.WALK or phase == Phase.CENTRE) and _left(id) > 0:
			_throw(id))
	_refresh_bar()


## What the player has left of each liked item (the storehouse less what was thrown this visit).
func _left(id: String) -> int:
	return play.game.count(StringName(id)) - int(_thrown.get(id, 0))


func _refresh_bar() -> void:
	if bar == null:
		return
	var list: Array = []
	for id: Variant in GiantRules.liked_now(play.game, data):
		list.append([String(id), _left(String(id)), data.favourites.has(String(id))])
	bar.call(&"set_items", list)
	if meter != null and is_instance_valid(meter):
		meter.call(&"set_value", _meter, float(play.game.giant.get("need", 1.0)))
	bar.call(&"set_value", _meter, float(play.game.giant.get("need", 1.0)))


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or giant == null or bar == null:
		return
	var cam0: Camera3D = get_viewport().get_camera_3d()
	if cam0 != null:  # (D1152: a glowing bell over a shrine or the temple near it: ring it)
		for uid: Variant in _bells:
			var bell := _bells[uid] as Node3D
			if bell != null and is_instance_valid(bell) and bell.visible and not cam0.is_position_behind(bell.global_position) \
					and cam0.unproject_position(bell.global_position).distance_to(mb.position) < 46.0:
				get_viewport().set_input_as_handled()
				_ring_bell(String(uid))
				return
	if phase != Phase.WALK and phase != Phase.CENTRE:
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	var at: Vector3 = giant.global_position + Vector3(0, cast.height_m * SIZE * _grow * 0.5 + data.float_m, 0)
	var feet: Vector3 = giant.global_position
	if data.grow_to > 1.0 and _grow > 1.05 and not cam.is_position_behind(feet) \
			and cam.unproject_position(feet).distance_to(mb.position) < HIT_PIXELS * 0.5:
		get_viewport().set_input_as_handled()  # (D1128: its feet clicked: Mikoshi-nyūdō shrinks back, patience anew)
		_grow = 1.0
		giant.create_tween().tween_property(giant, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK)
		_at_centre_since = _time
		play._sound(&"pop")
		return
	if cam.is_position_behind(at) or cam.unproject_position(at).distance_to(mb.position) > HIT_PIXELS * _grow:
		return
	get_viewport().set_input_as_handled()
	_pat()  # (D1146, D1152: a click on the giant itself calms it a little; goods are given from the tray)


## One thrown: it flies in an arc, it catches and eats it (no push back, D1140); the meter fills (the storehouse is
## settled at the visit's end, in one batch).
func _throw(id: String) -> void:
	_thrown[id] = int(_thrown.get(id, 0)) + 1
	_queue.append(id)  # (its chewing, one after another: a look only)
	# (D1157, the owner: "each good counts 1, at once": the meter fills the moment it is thrown)
	_meter += GiantRules.fill_of(data, id)
	_fly(id)
	# (D1162, the owner: "when throwing it should keep walking forward": it catches and eats on the move; D1154's
	# standing still to eat is undone)
	giant.play_action(&"catch_eat")
	_refresh_bar()
	if _meter >= float(play.game.giant.get("need", INF)):
		var g := giant
		Later.after(self, 0.8).connect(func() -> void:  # (it swallows the last one first)
			if giant == g and is_instance_valid(g) and (phase == Phase.WALK or phase == Phase.CENTRE):
				_queue.clear()
				_end("full"))
	play._sound(&"throw")  # (D1137: a whoosh, then it munches as it catches)
	Later.after(self, 0.45).connect(func() -> void: play._sound(&"munch"))
	# (D1140, the owner: "no push back when throwing at the giant": it catches and eats where it stands; only the temple
	# bell pushes it)
	_refresh_bar()


## A picture of the good flying from the near side of the screen to its hands.
func _fly(id: String) -> void:
	var market := _market()
	var cam: Camera3D = get_viewport().get_camera_3d()
	if market == null or cam == null:
		return
	var sp := Sprite3D.new()
	sp.texture = Icons.best(id)
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.no_depth_test = true
	sp.pixel_size = 0.004
	market.add_child(sp)
	var from: Vector3 = cam.global_position.lerp(giant.global_position, 0.75)
	var to: Vector3 = giant.global_position + Vector3(0, cast.height_m * SIZE * 0.7, 0)
	var tw := sp.create_tween()
	tw.tween_method(func(t: float) -> void: sp.global_position = from.lerp(to, t) + Vector3(0, 2.0 * sin(PI * t), 0), 0.0, 1.0, 0.45)
	tw.tween_property(sp, "scale", Vector3.ZERO, 0.12)
	tw.tween_callback(sp.queue_free)


## The visit's end, one batch (giant_end): every good thrown taken from the storehouse; "full" its reward, "rampage"
## the stalls' loss, "left" nothing more.
func _end(how: String) -> void:
	if _busy:
		return
	_busy = true
	_target = ""
	_end_countdown()  # (D1169: no building left counting down)
	_smash_summary()
	for uid: Variant in _bells.keys():  # (D1152: the bells go with it)
		var bs := _bells[uid] as Node
		if bs != null and is_instance_valid(bs):
			bs.queue_free()
	_bells.clear()
	if meter != null and is_instance_valid(meter):  # (D1139: the visit is over: its meter goes with it)
		var m := meter
		Later.after(self, 1.2 if how == "full" else 0.3).connect(func() -> void:
			if is_instance_valid(m):
				m.queue_free())
		meter = null
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"giant_end", {"items": _thrown.duplicate(), "how": how,
		"store": _landed, "clicks": _clicks}))
	_busy = false
	if not r.accepted:
		if how != "left":  # (refused: let it go rather than leave it standing)
			await Backend.submit(BackendRequest.new(&"giant_end", {"items": {}, "how": "left"}))
		_leave()
		return
	var g_name: String = tr(data.display_name) if data != null else ""
	if int(r.data.get("xp", 0)) > 0:  # (D1355)
		Later.after(self, 3.0).connect(func() -> void: play.hud.toast(tr("+%d XP") % int(r.data.xp)))
	match how:
		"full":
			phase = Phase.HAPPY
			giant.walk(PackedVector3Array())
			play._sound(StringName("%s_happy" % data.id))  # (D1137: its own happy sound, its clips one after another)
			if bar != null and is_instance_valid(bar):  # (the goods are done with: the bar goes, the giant is seen)
				bar.queue_free()
				bar = null
			for act: String in data.happy_actions:
				if giant == null or not is_instance_valid(giant):
					break
				giant.play_action(StringName(act))
				await get_tree().create_timer(data.happy_seconds).timeout
			play.notify("giant", tr("%s ate its fill in time and goes home happy.") % g_name)
			var got: Array = r.data.get("got", [])  # (its reward once it is gone: its going is seen first, D1137)
			var pack: String = String(r.data.get("pack", "grand"))
			Later.after(self, 3.0).connect(func() -> void: _reward_pack(got, g_name, pack))
		"defended":
			if giant != null and is_instance_valid(giant):
				giant.play_action(data.bow_action)
				await get_tree().create_timer(1.6).timeout
			play.notify("giant", tr("%s saw how well the town is guarded, bowed and went home.") % g_name)
			var got2: Array = r.data.get("got", [])
			Later.after(self, 3.0).connect(func() -> void: _reward_pack(got2, g_name, "normal"))
		"timeout":  # (D1139: its time up: almost full, it waves and goes (the fine pack); less, it is cross (normal))
			var pack2: String = String(r.data.get("pack", "normal"))
			var got3: Array = r.data.get("got", [])
			var n: int = 0
			for store: Variant in (r.data.get("lost", {}) as Dictionary):
				for k: Variant in (r.data.lost[store] as Dictionary):
					n += int(r.data.lost[store][k])
			if pack2 == "fine":
				if giant != null and is_instance_valid(giant):
					giant.play_action(&"wave")
				play.notify("giant", tr("%s was almost full when its time ran out: it goes, content enough.") % g_name)
			elif n > 0:
				play.notify("giant", tr("%s was still hungry when its time ran out and knocked the stalls about: %d goods lost.") % [g_name, n])
				play._sound(&"knock")
			else:
				play.notify("giant", tr("%s was still hungry when its time ran out and went away.") % g_name)
			Later.after(self, 3.0).connect(func() -> void: _reward_pack(got3, g_name, pack2))
	_leave()


func _leave() -> void:
	if play != null and play.hud != null:
		play.hud.release_toast()  # (D1183: on its way home: its notice lets go)
	if bar != null and is_instance_valid(bar):
		bar.queue_free()
	bar = null
	if giant == null or not is_instance_valid(giant):
		_clear()
		return
	giant.stop_action()
	_landed = ""
	if _grow > 1.0:
		giant.create_tween().tween_property(giant, "scale", Vector3.ONE, 0.6)
		_grow = 1.0
	phase = Phase.LEAVING
	play._sound(StringName("%s_leave" % data.id) if data != null else &"knock")
	# D1137: how it goes: Umibōzu sinks back into the waves, Yuki-nyūdō melts into snow, Bakekujira rises to the moon,
	# the others walk away and fade
	match data.leave_style if data != null else &"fade":
		&"sink", &"melt", &"rise":
			giant.walk(PackedVector3Array())
			_vanish(giant, data.leave_style)
			giant = null
			phase = Phase.NONE
		_:
			_walk_to(_edge)


func _clear() -> void:
	if giant != null and play != null and play.hud != null:
		play.hud.release_toast()  # (D1183: gone: its notice lets go)
	if giant != null and is_instance_valid(giant):
		_vanish(giant, &"fade")
	giant = null
	phase = Phase.NONE
	if bar != null and is_instance_valid(bar):
		bar.queue_free()
	bar = null


## The reward in the reward pack's card (its money, its goods), in the pack's colour (D1139: grand pink in time, fine
## blue almost, normal yellow otherwise).
func _reward_pack(got: Array, g_name: String, pack: String = "grand") -> void:
	var card := PackCard.new()
	card.pack = pack
	card.subtitle = {"grand": tr("%s is full and happy"), "fine": tr("%s was almost full"),
		"normal": tr("%s went away hungry")}.get(pack, tr("%s is full and happy")) % g_name
	var items: Dictionary = {}
	for e: Variant in got:
		var c: Array = e
		match String(c[0]):
			"coins":
				card.coins += int(c[2])
			"kokorozuke":
				card.kokoro += int(c[2])
			_:
				items[String(c[1])] = int(items.get(String(c[1]), 0)) + int(c[2])
	card.items = items
	if data != null:  # (D1189: the giant's face over its pack)
		card.face = CustomerBook.portrait(StringName(String(data.character)))
	play._show_overlay(card, card.closed, true)


## D1128: a stall of a goods family ("" the fullest stall of any): Umibōzu's fish stall, Ōgama's seat.
func _stall_of(market: MarketBase, family: String) -> BuildingSlot:
	var best: BuildingSlot = null
	var most: int = -1
	for b: BuildingSlot in market.layout.buildings:
		var store := String(b.id)
		if not b.in_menu or not play.game.stock.has(store):
			continue
		if not family.is_empty() and play.game.family_of(store) != family:
			continue
		var n: int = play.game.stock_total(StringName(store))
		if n > most:
			most = n
			best = b
	return best


## The customers run off (the request: they flee while a giant visits); no one buys until it goes (sellable).
func _scare_customers(market: MarketBase) -> void:
	if market.visitors == null:
		return
	for c: Variant in market.visitors.walking.keys():
		if is_instance_valid(c):
			(c as MarketCharacter).pace = MarketCharacter.RUN_PACE
	market.visitors.send_home()


## A heavy step or a landing: the camera jolts a little.
func _shake(amount: float) -> void:
	var m := _market()
	if m == null or m.camera == null or m.camera.camera == null or play.places.current != &"market":
		return
	var cam: Camera3D = m.camera.camera
	var tw := cam.create_tween()
	tw.tween_property(cam, "v_offset", amount, 0.05)
	tw.tween_property(cam, "v_offset", -amount * 0.6, 0.07)
	tw.tween_property(cam, "v_offset", 0.0, 0.1)


## D1128: Ōgama's hops: a big jump of up to 4 m toward its stall, a thump on landing.
func _hop_toward(to: Vector3) -> void:
	_hopping = true
	var from: Vector3 = giant.position
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	var land: Vector3 = from + flat.limit_length(4.0)
	giant.walk(PackedVector3Array())
	giant.face_point = to
	giant.play_action(&"hop")  # (D1137: crouch, spring, land: 0.5 s crouched, 0.7 s up)
	var c := giant
	var tw := c.create_tween()
	_hop_tw = tw
	tw.tween_interval(0.5)
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(c):
			c.position = from.lerp(land, t)
			c.float_height = 2.2 * sin(PI * t), 0.0, 1.0, 0.7)
	tw.tween_callback(func() -> void:
		_hopping = false
		_shake(0.09)
		play._sound(StringName("%s_move" % data.id)))


## D1128: Yuki-nyūdō freezes the stalls it passes (giant_freeze): a frost sign over each until it thaws.
func _freeze_near(market: MarketBase) -> void:
	for b: BuildingSlot in market.layout.buildings:
		var store := String(b.id)
		if not b.in_menu or _ice.has(store) or not play.game.stock.has(store):
			continue
		if Vector2(b.position.x, b.position.z).distance_to(Vector2(giant.position.x, giant.position.z)) > 6.0:
			continue
		_busy = true
		var r: BackendResult = await Backend.submit(BackendRequest.new(&"giant_freeze", {"store": store}))
		_busy = false
		if not r.accepted:
			continue
		_pause_for(&"freeze_breath", 1.8)  # (D1137: it stops to breathe the cold out over the stall)
		_frost_sign(market, store, b.position)


## D1149: a frozen stall's sign over it.
func _frost_sign(market: MarketBase, store: String, at: Vector3) -> void:
	# (D1149, the owner: "what is this cold sign?": the bare 氷 said nothing; now a snowflake on a pale-blue disc,
	# "Frozen" and the time until it thaws under it)
	var sign := Node3D.new()
	sign.position = at + Vector3(0, 4.6, 0)
	market.add_child(sign)
	var disc := Sprite3D.new()
	disc.texture = _disc_texture(Color(0.55, 0.8, 1.0, 0.95), Color(0.92, 0.97, 1.0))
	disc.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	disc.no_depth_test = true
	disc.render_priority = 3
	disc.pixel_size = 0.011
	sign.add_child(disc)
	var flake := Sprite3D.new()
	flake.texture = Icons.line_texture("snow")
	flake.modulate = Color(0.12, 0.3, 0.55)
	flake.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	flake.no_depth_test = true
	flake.render_priority = 4
	flake.pixel_size = 0.009
	sign.add_child(flake)
	var words := Label3D.new()
	words.name = "Words"
	words.font = UiStyle.BODY_FONT
	words.font_size = 34
	words.outline_size = 8
	words.outline_modulate = Color(0.06, 0.12, 0.22, 0.95)
	words.modulate = Color(0.88, 0.96, 1.0)
	words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	words.no_depth_test = true
	words.render_priority = 5
	words.pixel_size = 0.0075
	words.position = Vector3(0, -0.75, 0)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sign.add_child(words)
	_ice[store] = sign
	_frost_words(store)


## A frozen stall's words: "Frozen 2:45" (until it thaws).
func _frost_words(store: String) -> void:
	var sign := _ice.get(store) as Node3D
	var words := sign.get_node_or_null(^"Words") as Label3D if sign != null and is_instance_valid(sign) else null
	if words == null:
		return
	var left: int = maxi(0, int(play.game.frozen.get(store, 0)) - play.game.now())
	words.text = tr("Frozen %s") % ("%d:%02d" % [left / 60, left % 60])


## Thawed stalls lose their frost sign; the others count down.
func _thaw() -> void:
	for store: Variant in _ice.keys():
		_frost_words(String(store))
		if not GiantRules.frozen_now(play.game, String(store)) or play.game.damaged.has(String(store)):  # (smashed: no frost sign)
			var sign := _ice[store] as Node
			if sign != null and is_instance_valid(sign):
				sign.queue_free()
			_ice.erase(store)


# --- D1131: the defences -----------------------------------------------------------------------------------------------

## While it walks: a shrine's, a temple's or a rope gate's circle stops it at its edge (it stands there: its patience
## runs, the stalls in the circle are safe); a lantern or a brazier slows it, and one it is weak to stops it a while
## (once each). Bakekujira floats over everything. True when it was stopped now.
func _defences_stop() -> bool:
	if data.never_loss or _defs.is_empty():
		giant.pace = _base_pace
		return false
	var at := Vector2(giant.position.x, giant.position.z)
	var factor: float = 1.0
	for e: Dictionary in _defs:
		var def: DefenceData = e.def
		var d: float = (e.at as Vector2).distance_to(at)
		if def.keep_out and d <= float(e.radius) + 0.8:
			giant.walk(PackedVector3Array())
			giant.play_action(&"look_around")
			_hopping = false
			phase = Phase.CENTRE
			_at_centre_since = _time
			if not _hit.has(String(e.uid)):
				_hit[String(e.uid)] = true
				play.hud.toast(tr("%s stopped at the %s's edge.") % [tr(data.display_name), tr(def.display_name)])
			return true
		if def.guardian and d <= float(e.radius):  # (D1163: in a shrine's or the temple's circle it slows, by its level)
			factor = minf(factor, def.level_slow[clampi(int(e.level), 1, 3) - 1])
			continue
		if def.slow < 1.0 and d <= float(e.radius):
			if data.weaknesses.has(String(def.kind)) and def.stun_seconds > 0.0 and not _hit.has(String(e.uid)):
				_hit[String(e.uid)] = true
				_stunned_until = _time + def.stun_seconds
				giant.walk(PackedVector3Array())
				giant.play_action(data.stun_action)  # (D1137: Yuki-nyūdō flinches from the heat)
				play.hud.toast(tr("The %s dazzles %s: it stops a while.") % [tr(def.display_name), tr(data.display_name)])
				return true
			factor = minf(factor, def.slow)
	giant.pace = _base_pace * factor
	return false


## The temple bell (giant_bell): a strong push away from the middle, a short stop, its patience anew.
func _ring_bell(at: String = "") -> void:
	if giant == null or (phase != Phase.WALK and phase != Phase.CENTRE) or _busy:
		return
	if at.is_empty() or not _near_bells().has(at):
		play.hud.toast(tr("Its bell rings only when the giant is near a shrine or the temple."))
		return
	_busy = true
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"giant_bell", {"at": at}))
	_busy = false
	if not r.accepted:
		_refresh_bell()
		return
	play._sound(&"temple_bell")  # (D1137: the temple's bonshō)
	_shake(0.08)
	var away: Vector3 = giant.position - _centre
	away.y = 0.0
	if away.length() < 0.1:
		away = _edge - _centre
	# (D1376, the owner: "near the building, the bell pushes it away, the countdown resets, it must walk back"): thrown
	# back from the building it was at, its countdown gone; once the stun is over it walks up to it again and starts anew
	if not _cd_store.is_empty() or not _target.is_empty():
		for sp: Array in _targets(_market()):
			if String(sp[0]) == _target:
				away = giant.position - (sp[1] as Vector3)
				away.y = 0.0
		_end_countdown()
		if not _target.is_empty():
			play.hud.toast(tr("%s is thrown back: the building is safe for now.") % tr(data.display_name), GIANT_TOAST)
	giant.walk(PackedVector3Array())
	giant.float_height = data.float_m
	var to: Vector3 = giant.position + away.normalized() * float(r.data.push)
	giant.create_tween().tween_property(giant, "position", to, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	giant.play_action(&"stagger" if giant.player != null and giant.player.has_animation(&"stagger") else &"pushed_back")
	_hopping = false
	phase = Phase.WALK
	_stunned_until = _time + float(r.data.stun) + 0.6
	_at_centre_since = -1.0
	_refresh_bell()


## D1152 (the owner: "the bell only when the giant is near a shrine or the temple: the bell icon on top of it glows"):
## each shrine or temple with a bell the giant is near (its circle and a little more) shows a glowing bell over it
## (the seconds until it can ring again while it rests); click it to ring. The others show none.
var _bells: Dictionary = {}  # uid -> its bell sign


func _near_bells() -> Array[String]:
	var out: Array[String] = []
	if giant == null or not is_instance_valid(giant) or data == null or data.never_loss:
		return out
	var gp := Vector2(giant.position.x, giant.position.z)
	for e: Dictionary in _defs:
		var def: DefenceData = e.def
		if def.bell and (e.at as Vector2).distance_to(gp) <= float(e.radius) + 8.0:
			out.append(String(e.uid))
	return out


func _refresh_bell() -> void:
	var near: Array[String] = _near_bells() if not play.game.giant.is_empty() else ([] as Array[String])
	for uid: Variant in _bells.keys():
		if not near.has(String(uid)):
			var old := _bells[uid] as Node
			if old != null and is_instance_valid(old):
				old.queue_free()
			_bells.erase(uid)
	if near.is_empty():
		return
	var market := _market()
	var cfg: EventsConfig = ThiefRules.config()
	var bells: Dictionary = play.game.giant.get("bells", {})
	for uid: String in near:
		var wait: int = maxi(0, int(bells.get(uid, -cfg.bell_cooldown)) + cfg.bell_cooldown - play.game.now())  # (D1171: its own)
		var sign := _bells.get(uid) as Node3D
		if sign == null or not is_instance_valid(sign):
			sign = _bell_sign()
			var at: Vector2 = Vector2.ZERO
			for e: Dictionary in _defs:
				if String(e.uid) == uid:
					at = e.at
			sign.position = Vector3(at.x, 5.5, at.y)
			market.add_child(sign)
			_bells[uid] = sign
		var words := sign.get_node(^"Words") as Label3D
		words.text = "" if wait <= 0 else "%ds" % wait
		(sign.get_node(^"Glow") as Sprite3D).visible = wait <= 0


## A bell over a shrine: a warm glow behind a gold disc with the bell, pulsing, and its wait under it.
func _bell_sign() -> Node3D:
	var sign := Node3D.new()
	sign.name = "BellSign"
	var glow := Sprite3D.new()
	glow.name = "Glow"
	glow.texture = _disc_texture(Color(1.0, 0.85, 0.4, 0.35), Color(1.0, 0.85, 0.4, 0.0))
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.no_depth_test = true
	glow.render_priority = 2
	glow.pixel_size = 0.02
	sign.add_child(glow)
	var tw := glow.create_tween().set_loops()
	tw.tween_property(glow, "scale", Vector3.ONE * 1.25, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(glow, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	var disc := Sprite3D.new()
	disc.texture = _disc_texture(Color(0.95, 0.72, 0.3, 0.97), Color(1.0, 0.95, 0.8))
	disc.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	disc.no_depth_test = true
	disc.render_priority = 3
	disc.pixel_size = 0.012
	sign.add_child(disc)
	var bell := Sprite3D.new()
	bell.texture = Icons.line_texture("bell")
	bell.modulate = Color(0.35, 0.18, 0.05)
	bell.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bell.no_depth_test = true
	bell.render_priority = 4
	bell.pixel_size = 0.01
	sign.add_child(bell)
	var words := Label3D.new()
	words.name = "Words"
	words.font = UiStyle.BODY_FONT
	words.font_size = 34
	words.outline_size = 8
	words.outline_modulate = Color(0.1, 0.06, 0.02, 0.95)
	words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	words.no_depth_test = true
	words.render_priority = 5
	words.pixel_size = 0.0075
	words.position = Vector3(0, -0.8, 0)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sign.add_child(words)
	return sign


## In build mode, the circles no giant enters (shrines, temples, rope gates) as gold rings on the ground.
## D1183: the shrine, temple or rope gate under the mouse ("" none): its ring shows.
var hover_uid: String = ""


func set_hover(uid: String) -> void:
	if uid == hover_uid:
		return
	hover_uid = uid
	_defs = GiantRules.placed_defences(play.game)
	_show_rings()


func _show_rings() -> void:
	var market := _market()
	# (D1165, the owner: "when the giant comes we can see the ring of protection, with an effect": in build mode, and
	# while a giant is here: each guardian's (and the rope gate's) circle glowing on the ground, sparkles rising round it)
	var visiting: bool = giant != null and is_instance_valid(giant) and phase != Phase.NONE
	var here: bool = market != null and play.places.current == &"market"
	var show: bool = here and (MarketCharacter.hidden_for_build or visiting)
	var want: Dictionary = {}
	for e: Dictionary in _defs:
		# (D1183, the owner: "hovering the shrine, the temple shows its ring": that one, any time)
		if ((e.def as DefenceData).keep_out or (e.def as DefenceData).guardian) and (show or (here and String(e.uid) == hover_uid)):
			want[String(e.uid) + ":%d" % int(e.level)] = e
	for uid: Variant in _rings.keys():
		if not want.has(uid):
			var m := _rings[uid] as Node3D
			if m != null and is_instance_valid(m):
				var fade := m.create_tween()  # (it fades away as the giant goes)
				fade.tween_property(m, "scale", Vector3(1.04, 0.01, 1.04), 0.6)
				fade.tween_callback(m.queue_free)
			_rings.erase(uid)
	var gp := Vector2(giant.position.x, giant.position.z) if visiting else Vector2.INF
	for uid: Variant in want:
		var e: Dictionary = want[uid]
		var ring := _rings.get(uid) as Node3D
		if ring == null or not is_instance_valid(ring):
			ring = _ring_node(e)
			market.add_child(ring)
			_rings[uid] = ring
		# (the giant inside it: brighter, more sparkles)
		var inside: bool = gp != Vector2.INF and (e.at as Vector2).distance_to(gp) <= float(e.radius)
		var band := ring.get_node(^"Band") as MeshInstance3D
		(band.material_override as ShaderMaterial).set_shader_parameter(&"strength", 1.0 if inside else 0.6)
		var sparks := ring.get_node(^"Sparks") as CPUParticles3D
		sparks.speed_scale = 1.8 if inside else 1.0  # (livelier with the giant in it)


## A guardian's ring: a glowing band on the ground (thicker by level; gold, the rope gate's red and white), gently
## breathing, with sparkles rising all round it.
func _ring_node(e: Dictionary) -> Node3D:
	var def: DefenceData = e.def
	var r: float = float(e.radius)
	var lv: int = int(e.level)
	var colour: Color = Color(1.0, 0.8, 0.32) if def.guardian else Color(1.0, 0.45, 0.4)
	var root := Node3D.new()
	var at: Vector2 = e.at
	root.position = Vector3(at.x, 0.14, at.y)
	var band := MeshInstance3D.new()  # (D1168: the ring drawn as an effect: protection_ring.gdshader)
	band.name = "Band"
	var quad := PlaneMesh.new()
	var half: float = r + 3.0
	quad.size = Vector2(half * 2.0, half * 2.0)
	band.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = RING_SHADER
	mat.set_shader_parameter(&"colour", colour)
	mat.set_shader_parameter(&"radius", r)
	mat.set_shader_parameter(&"half_size", half)
	mat.set_shader_parameter(&"width", 0.16 + 0.06 * lv)
	mat.set_shader_parameter(&"level", float(lv))
	mat.set_shader_parameter(&"strength", 0.6)
	band.material_override = mat
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	band.position.y = 0.02
	root.add_child(band)
	var sparks := CPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.amount = clampi(int(r * 4.0), 16, 96)
	sparks.lifetime = 1.8
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparks.emission_ring_axis = Vector3.UP
	sparks.emission_ring_radius = r
	sparks.emission_ring_inner_radius = r - 0.15
	sparks.emission_ring_height = 0.05
	sparks.direction = Vector3.UP
	sparks.spread = 8.0
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_min = 0.5
	sparks.initial_velocity_max = 1.1
	sparks.scale_amount_min = 0.14
	sparks.scale_amount_max = 0.26
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.3))
	fade.add_point(Vector2(0.25, 1.0))
	fade.add_point(Vector2(1, 0.0))
	sparks.scale_amount_curve = fade
	var dot := SphereMesh.new()
	dot.radius = 0.5
	dot.height = 1.0
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm.albedo_color = colour
	dot.material = dm
	sparks.mesh = dot
	root.add_child(sparks)
	return root


## D1137: a giant going for good: "fade" (its own fade, as spirits go), "sink" (its sink clip, down into the water),
## "melt" (squashed into a heap of snow, a puff of flakes), "rise" (up into the night sky, fading toward the moon).
func _vanish(c: MarketCharacter, style: StringName) -> void:
	if c == null or not is_instance_valid(c):
		return
	var tw := c.create_tween()
	match style:
		&"sink":
			c.play_action(&"sink")
			tw.tween_property(c, "float_height", -cast.height_m * SIZE * 1.1, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		&"melt":
			_snow_puff(c)
			tw.tween_property(c, "scale", Vector3(1.4, 0.05, 1.4), 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		&"rise":
			c.play_action(&"wave")
			tw.tween_property(c, "float_height", c.float_height + 28.0, 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(c, "scale", Vector3.ONE * 0.4, 4.5)
		_:
			c.leaving = true  # (its own fade out)
			tw.tween_interval(1.6)
	tw.tween_callback(c.queue_free)


## Yuki-nyūdō's last flakes as it melts: a short burst of snow round its feet.
func _snow_puff(c: MarketCharacter) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 60
	p.lifetime = 1.6
	p.explosiveness = 0.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = cast.height_m * SIZE * 0.4
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -1.2, 0)
	p.scale_amount_min = 0.06
	p.scale_amount_max = 0.14
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.95, 0.97, 1.0)
	mesh.material = mat
	p.mesh = mesh
	var market := _market()
	if market == null:
		return
	market.add_child(p)
	p.global_position = c.global_position + Vector3(0, cast.height_m * SIZE * 0.4, 0)
	p.emitting = true
	Later.after(p, 2.5).connect(p.queue_free)


## D1137: it stops a moment to do something (catch, breathe frost), then walks on where it was going (a character on
## the move always shows its walk, so the clip needs it to stand).
func _pause_for(act: StringName, seconds: float) -> void:
	if giant == null or not is_instance_valid(giant):
		return
	if phase == Phase.WALK and not _hopping:
		giant.walk(PackedVector3Array())
	giant.play_action(act)
	var g := giant
	Later.after(self, seconds).connect(func() -> void:
		if g != giant or not is_instance_valid(g) or _time < _stunned_until:
			return
		g.stop_action()
		if phase == Phase.WALK and _landed.is_empty():
			_walk_to(_centre)
		elif phase == Phase.CENTRE:
			g.play_action(data.centre_action))


# --- D1139: eating in its time, the time limit, smashed buildings ---------------------------------------------------------

## The goods it caught, eaten one by one (EventsConfig.giant_eat_seconds each): the bar fills as it chews; the last
## eaten with the meter full, the visit ends (in time: the grand pack).
func _eat(delta: float) -> void:
	if _queue.is_empty() or (phase != Phase.WALK and phase != Phase.CENTRE) or play.game.giant.is_empty():
		return
	_eat_in -= delta
	if _eat_in > 0.0:
		return
	_eat_in = ThiefRules.config().giant_eat_seconds
	_queue.pop_front()  # (D1157: counted when thrown; here only its chewing)
	play._sound(&"munch")
	if giant != null and is_instance_valid(giant):
		giant.play_action(&"catch_eat" if _queue.is_empty() else &"eat")


## Its time is up: what it ate (and what it was still chewing) decides: almost full, the fine pack; less, a last
## smash of the buildings near it (its night's cap) and the normal pack.
func _time_up() -> void:
	_queue.clear()
	var share: float = _meter / maxf(float(play.game.giant.get("need", 1.0)), 0.001)
	if share < ThiefRules.config().giant_almost and not data.never_loss:
		for _i: int in 24:  # (D1148: everything near it, one after another)
			if not await _smash_near(true):
				break
	await _end("timeout")


## A hungry giant (under half full) smashes a building it walks into (within giant_smash_reach): giant_smash, its cap
## a night; never in a shrine's or temple's circle. `anywhere`: at its time-up, the nearest one whatever the distance
## (within twice the reach). True when one was smashed.
func _smash_near(anywhere: bool = false) -> bool:
	if _smashing or giant == null or play.game.giant.is_empty():
		return false
	# (D1148: it keeps smashing until it is nearly content: giant_almost of its meter)
	if not anywhere and _meter / maxf(float(play.game.giant.get("need", 1.0)), 0.001) >= ThiefRules.config().giant_almost:
		return false
	var market := _market()
	if market == null or market.layout == null:
		return false
	var reach: float = ThiefRules.config().giant_smash_reach * (2.0 if anywhere else 1.0) * _grow
	var best_id: String = ""
	var best_at: Vector3 = Vector3.ZERO
	var best_name: String = ""
	var best_d: float = INF
	for sp: Array in _targets(market):
		var id := String(sp[0])
		var at: Vector3 = sp[1]
		var d: float = Vector2(at.x, at.z).distance_to(Vector2(giant.position.x, giant.position.z))
		if d < reach and d < best_d:
			best_d = d
			best_id = id
			best_at = at
			best_name = String(sp[2])
	if best_id.is_empty():
		return false
	_smashing = true
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"giant_smash", {"store": best_id, "final": anywhere}))
	_smashing = false
	if not r.accepted:
		return false
	_smashed_fx(market, best_id, best_at, best_name)
	return true


## A building falling to the giant: the jolt, its line going home, the notice, and its fall (D1159).
func _smashed_fx(market: MarketBase, best_id: String, best_at: Vector3, best_name: String) -> void:
	if giant != null and is_instance_valid(giant):
		giant.face_point = best_at
	_shake(0.14)
	play._sound(&"knock")
	if market.visitors != null:  # (its line gives up and goes)
		market.visitors.close_line(best_id)
	var where: String = String(play._place_names().get(best_id, tr(best_name)))
	var at: String = best_id
	play.notify("giant", tr("%s smashed %s! Repair it to open it again.") % [tr(data.display_name), where],
		func() -> void: play.open_repair(at))
	_fresh[best_id] = true  # (D1159: this one breaks before your eyes)
	_smashed_now.append([best_id, where])  # (D1174: for the visit's summary)
	_sync_wrecks()


## Each smashed building, broken: leaning, sunk a little, darkened planks strewn round it, a wisp of dust, and a saw
## marker over it (click: repair); repaired, it stands again.
func _sync_wrecks() -> void:
	var market := _market()
	if market == null or market.world == null:
		return
	for lot: Variant in _wrecks.keys():
		var w := _wrecks[lot] as Node3D
		if not play.game.damaged.has(String(lot)) or w == null or not is_instance_valid(w):
			if w != null and is_instance_valid(w):
				var house := w.get_parent() as Node3D
				if house != null and house.has_meta(&"wreck_basis"):
					house.basis = house.get_meta(&"wreck_basis")
					house.position.y = float(house.get_meta(&"wreck_y"))
					house.remove_meta(&"wreck_basis")
				w.queue_free()
			_wrecks.erase(lot)
	for lot: Variant in play.game.damaged:
		if _wrecks.has(lot):
			continue
		var house := market.world.nodes.get(String(lot)) as Node3D
		if house == null or not is_instance_valid(house):
			continue
		_wrecks[lot] = _wreck(house, String(lot), _fresh.has(lot))
		_fresh.erase(lot)


func _wreck(house: Node3D, lot: String, animate: bool = false) -> Node3D:
	if not house.has_meta(&"wreck_basis"):
		house.set_meta(&"wreck_basis", house.basis)
		house.set_meta(&"wreck_y", house.position.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(lot)
	var lean: float = deg_to_rad(rng.randf_range(9.0, 12.0) * (1.0 if rng.randf() < 0.5 else -1.0))
	var start_basis: Basis = house.get_meta(&"wreck_basis")
	var start_y: float = float(house.get_meta(&"wreck_y"))
	var end_basis: Basis = start_basis * Basis(Vector3(0, 0, 1), lean)
	if animate:  # (D1159, the owner: "an animation when it destroys a building": it shakes, then lurches and sinks)
		var tw := house.create_tween()
		for k: int in 6:
			var wob: float = deg_to_rad(3.5) * (1.0 if k % 2 == 0 else -1.0) * (1.0 - k / 7.0)
			tw.tween_property(house, "basis", start_basis * Basis(Vector3(0, 0, 1), wob), 0.06)
		tw.tween_method(func(t: float) -> void:
			if is_instance_valid(house):
				house.basis = start_basis * Basis(Vector3(0, 0, 1), lean * ease(t, 0.4))
				house.position.y = start_y - 0.35 * t, 0.0, 1.0, 0.5)
		_smash_burst(house)
	else:
		house.basis = end_basis
		house.position.y = start_y - 0.35
	var w := Node3D.new()
	w.name = "Wreck"
	house.add_child(w)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.32, 0.24, 0.18)
	for i: int in 18:  # (broken planks and roof boards strewn round it)
		var plank := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(rng.randf_range(0.8, 2.0), 0.08, rng.randf_range(0.15, 0.3))
		box.material = wood
		plank.mesh = box
		var a: float = rng.randf() * TAU
		var d: float = rng.randf_range(1.2, 3.2)
		var land := Vector3(cos(a) * d, 0.05 + rng.randf() * 0.25, sin(a) * d)
		var spin := Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))
		w.add_child(plank)
		if animate:  # (each board flies out of the building in an arc and lands)
			var from := Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(2.0, 3.5), rng.randf_range(-0.6, 0.6))
			var up: float = rng.randf_range(1.0, 2.2)
			var delay: float = 0.3 + rng.randf() * 0.25
			plank.position = from
			plank.visible = false
			var pt := plank.create_tween()
			pt.tween_interval(delay)
			pt.tween_callback(func() -> void: plank.visible = true)
			pt.tween_method(func(t: float) -> void:
				if is_instance_valid(plank):
					plank.position = from.lerp(land, t) + Vector3(0, up * sin(PI * t), 0)
					plank.rotation = spin * t * 2.0, 0.0, 1.0, rng.randf_range(0.5, 0.8))
			pt.tween_property(plank, "rotation", spin, 0.1)
		else:
			plank.position = land
			plank.rotation = spin
	var dust := CPUParticles3D.new()  # (a slow wisp of dust)
	dust.amount = 18
	dust.lifetime = 3.0
	dust.direction = Vector3.UP
	dust.spread = 25.0
	dust.initial_velocity_min = 0.2
	dust.initial_velocity_max = 0.5
	dust.gravity = Vector3.ZERO
	dust.scale_amount_min = 0.4
	dust.scale_amount_max = 0.9
	var puff := SphereMesh.new()
	puff.radius = 0.5
	puff.height = 1.0
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(0.55, 0.5, 0.45, 0.25)
	puff.material = dm
	dust.mesh = puff
	dust.position = Vector3(0, 1.0, 0)
	w.add_child(dust)
	var mark := Node3D.new()  # (a red round sign with the saw over it: it wants repairing)
	mark.position = Vector3(0, 5.0, 0)
	w.add_child(mark)
	var disc := Sprite3D.new()
	disc.texture = _disc_texture()
	disc.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	disc.no_depth_test = true
	disc.render_priority = 3
	disc.pixel_size = 0.012
	mark.add_child(disc)
	var saw := Sprite3D.new()
	saw.texture = Icons.line_texture("saw")
	saw.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	saw.no_depth_test = true
	saw.render_priority = 4
	saw.pixel_size = 0.012
	mark.add_child(saw)
	var tw := mark.create_tween().set_loops()
	tw.tween_property(mark, "position:y", 5.4, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(mark, "position:y", 5.0, 0.8).set_trans(Tween.TRANS_SINE)
	return w


static var _discs: Dictionary = {}


## A disc with a rim (the smashed building's red sign under its saw; the frozen stall's pale blue one).
static func _disc_texture(fill: Color = Color(0.82, 0.24, 0.2, 0.95), rim: Color = Color(1.0, 0.82, 0.55)) -> ImageTexture:
	var key: String = fill.to_html() + rim.to_html()
	if _discs.has(key):
		return _discs[key]
	var n: int = 96
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y: int in n:
		for x: int in n:
			var d: float = Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5).length()
			if d <= n * 0.5 - 1:
				img.set_pixel(x, y, rim if d > n * 0.5 - 6 else fill)
	var tex := ImageTexture.create_from_image(img)
	_discs[key] = tex
	return tex


## D1146 (the owner: "a plain click on the giant counts too, but very slowly: fair when the player has no food"):
## each click (at most giant_click_rate a second) fills a sliver of its meter, a soft sound and a small bounce; the
## clicks go with the visit's batch (giant_end) and the rules count them, capped by the visit's length.
func _pat() -> void:
	var cfg: EventsConfig = ThiefRules.config()
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_click < int(1000.0 / cfg.giant_click_rate):
		return
	_last_click = now_ms
	_clicks += 1
	var need: float = float(play.game.giant.get("need", 1.0))
	_meter += need * cfg.giant_click_share
	play._sound(&"click")
	if meter != null and is_instance_valid(meter):
		meter.call(&"set_value", _meter, need)
	if bar != null and is_instance_valid(bar):
		bar.call(&"set_value", _meter, need)
		bar.call(&"bounce")
	if _meter >= need and _queue.is_empty():
		_end("full")


## The build piece id of a market piece by its uid ("" none).
func _piece_id(uid: String) -> String:
	for p: Variant in play.game.market_pieces:
		if String((p as Dictionary).get("uid", "")) == uid:
			return String((p as Dictionary).get("id", ""))
	return ""


## D1148: what it can still smash, anywhere in the market: [[uid, position, name]] (every building on a lot and every
## service piece: shops, homes, the bansho, the temple…; not one smashed already, not one in a shrine's circle).
func _targets(market: MarketBase) -> Array:
	var spots: Array = []  # ([id, middle, name, half its width (metres)])
	for b: BuildingSlot in market.layout.buildings:
		spots.append([String(b.id), b.position, b.display_name, 2.0])
	for piece: PlacePiece in market.layout.pieces:
		if piece.has_meta(&"uid"):
			var pd: BuildPieceData = MarketGrid.piece_data(StringName(_piece_id(String(piece.get_meta(&"uid")))))
			var half: float = float(mini(pd.size.x, pd.size.y)) * MarketGrid.CELL * 0.5 if pd != null else 2.0
			spots.append([String(piece.get_meta(&"uid")), piece.position, pd.display_name if pd != null else "", half])
	return spots.filter(func(sp: Array) -> bool:
		var id := String(sp[0])
		return not play.game.damaged.has(id) and GiantRules.smashable(play.game, id) and GiantRules.hits_needed(play.game, id) > 0)


## D1150 (the owner: "the giant keeps on smashing buildings, any one in the market"): while it is hungry (under
## giant_almost) it goes from building to building over the whole market, the nearest one not yet smashed each time
## (Ōgama hops onto it), smashing each as it reaches it; fed enough, it stops and stands where it is. Once a second.
var _target: String = ""


func _roam(market: MarketBase) -> void:
	if giant == null or data == null or data.never_loss or _defended or _smashing or _time < _stunned_until:
		return
	if phase != Phase.WALK and phase != Phase.CENTRE:
		return
	var need: float = maxf(float(play.game.giant.get("need", 1.0)), 0.001)
	if _meter / need >= ThiefRules.config().giant_almost:
		if not _target.is_empty() or not _cd_store.is_empty():
			_target = ""  # (content enough: no more smashing)
			_end_countdown()
		_stroll(market)  # (D1376: it keeps strolling about the market, not standing still)
		return
	if _unstick():
		return
	if not _target.is_empty() and not play.game.damaged.has(_target):
		await _at_target(market)  # (D1169: on its way there, or at it: its countdown)
		return
	var best: Array = []
	var best_d: float = INF
	for sp: Array in _targets(market):
		var at: Vector3 = sp[1]
		var d: float = Vector2(at.x, at.z).distance_to(Vector2(giant.position.x, giant.position.z))
		if d < best_d:
			best_d = d
			best = sp
	if best.is_empty():
		_target = ""
		return
	_target = String(best[0])
	var at2: Vector3 = best[1]
	if data.behaviour == &"hops_onto_stalls":  # (Ōgama: hops onto it)
		_landed = _target
		_centre = at2
		giant.float_height = 0.0
	else:  # (D1376, the owner: "the giant needs to go close to the building": right up to its wall)
		var from := Vector3(giant.position.x, 0, giant.position.z)
		var stand: float = float(best[3]) + STAND_OFF * _grow
		_centre = at2 + (from - at2).normalized() * stand if from.distance_to(at2) > stand else from
		_walk_to(_centre)
	phase = Phase.WALK


## D1322 (the owner's screenshot: "Yuki is stuck here"): a stun, or a frost breath that ended during a stun, stopped
## its walk and nothing sent it on again: it stood among the stalls till its time ran out. Each second, if it should be
## walking (not at its stop, not counting down at a building, not stunned, not hopping) but stands still, it sets off
## again; still not moving after STUCK_GIVE_UP seconds, it lets that target go and picks another. True: it was sent on.
const STUCK_GIVE_UP: int = 6
var _still: int = 0


func _unstick() -> bool:
	if giant == null or phase != Phase.WALK or not _landed.is_empty() or _hopping or _time < _stunned_until \
			or (not _target.is_empty() and _cd_store == _target) or bool(giant.get(&"_moving_now")) or _arrived(_centre):
		_still = 0
		return false
	_still += 1
	if _still < 2:
		return false
	if _still >= STUCK_GIVE_UP:
		_still = 0
		_target = ""
		_end_countdown()
		return false  # (a new target this same second)
	giant.stop_action()
	_walk_to(_centre)
	return true


## D1151 (the owner: "the customers run away from the giant"): every second, the customers and the strolling
## townsfolk within FLEE_METRES of it turn and run away from it, and leave (fading as they go). None come meanwhile
## (MarketVisitors, TownFolk).
const FLEE_METRES: float = 14.0


func _flee(market: MarketBase) -> void:
	if giant == null or not is_instance_valid(giant):
		return
	var gp := Vector2(giant.position.x, giant.position.z)
	var reach: float = FLEE_METRES * _grow
	if market.visitors != null:
		for c: Variant in market.visitors.walking.keys():
			var ch := c as MarketCharacter
			if ch == null or not is_instance_valid(ch) or ch.leaving:
				continue
			if Vector2(ch.position.x, ch.position.z).distance_to(gp) > reach:
				continue
			_run_off(ch, gp)
			market.visitors._leave_soon(ch)
	var folk: TownFolk = market.get(&"town_folk") as TownFolk
	if folk != null:
		for c2: Variant in folk.folk.keys():
			var f := c2 as MarketCharacter
			if f == null or not is_instance_valid(f) or Vector2(f.position.x, f.position.z).distance_to(gp) > reach:
				continue
			_run_off(f, gp)
			folk._leave(f)


## Off at a run, straight away from the giant, fading as it goes.
func _run_off(c: MarketCharacter, from: Vector2) -> void:
	var away := Vector2(c.position.x, c.position.z) - from
	if away.length() < 0.1:
		away = Vector2(1, 0)
	var to: Vector2 = Vector2(c.position.x, c.position.z) + away.normalized() * 12.0
	c.stop_action()
	c.pace = MarketCharacter.RUN_PACE
	c.walk(PackedVector3Array([Vector3(to.x, 0, to.y)]), true)
	c.leaving = true


## D1159: the smash itself: a burst of dust and splinters bursting out of the building's base.
func _smash_burst(house: Node3D) -> void:
	var market := _market()
	if market == null:
		return
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.amount = 48
	burst.lifetime = 1.6
	burst.explosiveness = 0.9
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = 1.6
	burst.direction = Vector3.UP
	burst.spread = 80.0
	burst.initial_velocity_min = 2.0
	burst.initial_velocity_max = 5.0
	burst.gravity = Vector3(0, -2.5, 0)
	burst.damping_min = 1.5
	burst.damping_max = 3.0
	burst.scale_amount_min = 0.5
	burst.scale_amount_max = 1.4
	var curve := Curve.new()  # (each puff swells, then thins away)
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1, 0.0))
	burst.scale_amount_curve = curve
	var puff := SphereMesh.new()
	puff.radius = 0.5
	puff.height = 1.0
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.albedo_color = Color(0.62, 0.56, 0.5, 0.5)
	puff.material = pm
	burst.mesh = puff
	market.add_child(burst)
	burst.global_position = house.global_position + Vector3(0, 0.8, 0)
	burst.emitting = true
	Later.after(burst, 2.5).connect(burst.queue_free)


## D1160: where a giant comes in: the street point just past the bridge nearest the market's gate (on the town side);
## no bridge near the gate: the gate itself.
func _entry_point(market: MarketBase) -> Vector3:
	var gate: Vector3 = market.layout.gate_point
	var g2 := Vector2(gate.x, gate.z)
	var bridge := Vector2.INF
	var half: float = 0.0
	for p: Variant in play.game.market_pieces:
		var d: Dictionary = p
		var pd: BuildPieceData = MarketGrid.piece_data(StringName(String(d.get("id", ""))))
		if pd == null or pd.category != BuildPieceData.Category.BRIDGE or bool(d.get("bp", false)):
			continue
		var at: Vector2 = GiantRules.piece_world(d)
		if at.distance_to(g2) < 45.0 and (bridge == Vector2.INF or at.distance_to(g2) < bridge.distance_to(g2)):
			bridge = at
			half = float(maxi(pd.size.x, pd.size.y)) * MarketGrid.CELL * 0.5
	if bridge == Vector2.INF:
		return gate
	var into: Vector2 = (bridge - g2).normalized()
	var want: Vector2 = bridge + into * (half + 3.0)
	var best: Vector2 = want
	var best_d: float = INF
	for w: Vector2 in market.layout.walk_points:  # (the street point there, on the town side of the bridge)
		if (w - bridge).dot(into) < half * 0.6:
			continue
		var dd: float = w.distance_to(want)
		if dd < best_d:
			best_d = dd
			best = w
	return Vector3(best.x, 0, best.y)


# --- D1169 (the owner: "the countdown starts when it reaches the building") -----------------------------------------
var _cd_store: String = ""
var _cd_end: int = 0  # (UTC: when it falls)
var _cd_sign: Node3D
var _pound_in: float = 0.0


## At its target (within a few metres): the countdown starts (giant_smash_start), shown over the building; it stands
## and pounds; at its end the building falls (giant_smash). Pushed away (the bell), it starts again on arrival.
func _at_target(market: MarketBase) -> void:
	var at: Vector3 = Vector3.INF
	var name_text: String = ""
	var half: float = 2.0
	for sp: Array in _targets(market):
		if String(sp[0]) == _target:
			at = sp[1]
			name_text = String(sp[2])
			half = float(sp[3])
	if at == Vector3.INF:
		_target = ""
		_end_countdown()
		return
	# (D1376: the countdown starts only once it stands at the wall, not as it passes a few metres off)
	var near: bool = Vector2(at.x, at.z).distance_to(Vector2(giant.position.x, giant.position.z)) <= half + (STAND_OFF + 1.6) * _grow
	if not near:
		if _cd_store == _target:
			_end_countdown()  # (pushed off: it begins again when it is back)
		# (D1376: thrown back and its stun over, standing: it walks up to the wall again)
		if _time >= _stunned_until and not _hopping and _landed.is_empty() and not bool(giant.get(&"_moving_now")):
			phase = Phase.WALK
			giant.stop_action()
			_walk_to(_centre)
		return
	if _cd_store != _target:
		_smashing = true
		var r: BackendResult = await Backend.submit(BackendRequest.new(&"giant_smash_start", {"store": _target}))
		_smashing = false
		if not r.accepted:
			_target = ""
			return
		_cd_store = _target
		_cd_end = int(r.data.at) + int(r.data.seconds)
		giant.walk(PackedVector3Array())
		giant.face_point = at
		_countdown_sign(market, at)
		_smash_t0 = _time  # (D1376: the smash clip from its start: the blows land in time with it)
		_hit_done = false
		giant.play_action(_smash_clip())
		return
	if play.game.now() >= _cd_end:
		var store: String = _cd_store
		_smashing = true
		var r2: BackendResult = await Backend.submit(BackendRequest.new(&"giant_smash", {"store": store}))
		_smashing = false
		_end_countdown()
		if r2.accepted:
			_smashed_fx(market, store, at, name_text)
		_target = ""


## D1376 (the owner: "the destroy animation"): while it counts down at a building it plays its smash clip (fists up,
## slammed down: SMASH_SECONDS a blow); as each blow lands (SMASH_HIT into it) a jolt, a knock, dust at the wall and
## the building shudders. A giant without the clip pounds with its pushed_back one, as before.
const SMASH_SECONDS: float = 40.0 / 24.0
const SMASH_HIT: float = 18.0 / 24.0
const STAND_OFF: float = 1.4  # (metres from a building's wall where it stands to smash it, times its growth)
var _smash_t0: float = 0.0
var _hit_done: bool = false


func _smash_clip() -> StringName:
	return &"smash" if giant != null and giant.player != null and giant.player.has_animation(&"smash") else &"pushed_back"


func _pound(_delta: float) -> void:
	if giant == null or not is_instance_valid(giant):
		return
	if _cd_sign != null and is_instance_valid(_cd_sign):
		var left: int = maxi(0, _cd_end - play.game.now())
		(_cd_sign.get_node(^"Words") as Label3D).text = "%d:%02d" % [left / 60, left % 60]
	if giant.action != _smash_clip():
		giant.play_action(_smash_clip())
		_smash_t0 = _time
		_hit_done = false
	var into: float = fmod(_time - _smash_t0, SMASH_SECONDS)
	if into < SMASH_HIT:
		_hit_done = false
		return
	if _hit_done:
		return
	_hit_done = true
	_shake(0.09)
	play._sound(&"knock")
	var market := _market()
	var house := market.world.nodes.get(_cd_store) as Node3D if market != null and market.world != null else null
	if house != null and is_instance_valid(house) and not house.has_meta(&"wreck_basis"):
		var b0: Basis = house.basis
		var tw := house.create_tween()
		for k: int in 4:
			tw.tween_property(house, "basis", b0 * Basis(Vector3(0, 0, 1), deg_to_rad(2.5 * (1.0 if k % 2 == 0 else -1.0))), 0.05)
		tw.tween_property(house, "basis", b0, 0.06)
		_blow_dust(house.global_position.lerp(Vector3(giant.global_position.x, house.global_position.y, giant.global_position.z), 0.45))


## A small puff of dust where a blow lands.
func _blow_dust(at: Vector3) -> void:
	var market := _market()
	if market == null:
		return
	var puff := CPUParticles3D.new()
	puff.one_shot = true
	puff.amount = 14
	puff.lifetime = 0.9
	puff.explosiveness = 1.0
	puff.direction = Vector3.UP
	puff.spread = 70.0
	puff.initial_velocity_min = 1.0
	puff.initial_velocity_max = 2.6
	puff.gravity = Vector3(0, -2.0, 0)
	puff.scale_amount_min = 0.4
	puff.scale_amount_max = 0.9
	var m := SphereMesh.new()
	m.radius = 0.35
	m.height = 0.7
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.albedo_color = Color(0.66, 0.6, 0.52, 0.45)
	m.material = pm
	puff.mesh = m
	market.add_child(puff)
	puff.global_position = at + Vector3(0, 0.4, 0)
	puff.emitting = true
	Later.after(puff, 1.6).connect(puff.queue_free)


# --- D1376 (the owner: "after it passes the blue safe bar, the giant keeps moving around the market, not standing") -
var _stroll_wait: float = 0.0


## Fed into the blue: no more smashing; it strolls from street point to street point over the market (8–30 m a walk),
## stopping a few seconds at each to look about, until its time is up or it is full. Not while it eats.
func _stroll(market: MarketBase) -> void:
	if giant == null or not _queue.is_empty() or not _landed.is_empty() or _hopping or market.layout == null:
		return
	if bool(giant.get(&"_moving_now")) and not _arrived(_centre):
		return
	if _stroll_wait <= 0.0:
		_stroll_wait = _time + randf_range(2.5, 5.0)  # (arrived: a look about first)
		giant.play_action(&"look_around")
		return
	if _time < _stroll_wait:
		return
	_stroll_wait = 0.0
	var gp := Vector2(giant.position.x, giant.position.z)
	var picks: Array[Vector2] = []
	for w: Vector2 in market.layout.walk_points:
		var d: float = w.distance_to(gp)
		if d >= 8.0 and d <= 30.0:
			picks.append(w)
	if picks.is_empty():
		return
	var to: Vector2 = picks[randi() % picks.size()]
	_centre = Vector3(to.x, 0, to.y)
	giant.stop_action()
	phase = Phase.WALK
	_walk_to(_centre)


## Over the building: a red warning disc with "!", pulsing, and the seconds until it falls.
func _countdown_sign(market: MarketBase, at: Vector3) -> void:
	_end_countdown_sign()
	var sign := Node3D.new()
	sign.position = at + Vector3(0, 5.2, 0)
	market.add_child(sign)
	var disc := Sprite3D.new()
	disc.texture = _disc_texture(Color(0.85, 0.22, 0.18, 0.95), Color(1.0, 0.85, 0.55))
	disc.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	disc.no_depth_test = true
	disc.render_priority = 3
	disc.pixel_size = 0.012
	sign.add_child(disc)
	var mark := Label3D.new()
	mark.text = "!"
	mark.font = UiStyle.TITLE_FONT
	mark.font_size = 64
	mark.modulate = Color(1, 0.96, 0.9)
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.render_priority = 4
	mark.pixel_size = 0.01
	mark.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sign.add_child(mark)
	var words := Label3D.new()
	words.name = "Words"
	words.font = UiStyle.TITLE_FONT
	words.font_size = 40
	words.outline_size = 9
	words.outline_modulate = Color(0.25, 0.05, 0.04, 0.95)
	words.modulate = Color(1.0, 0.9, 0.75)
	words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	words.no_depth_test = true
	words.render_priority = 5
	words.pixel_size = 0.0085
	words.position = Vector3(0, -0.85, 0)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sign.add_child(words)
	var bob := disc.create_tween().set_loops()
	bob.tween_property(disc, "scale", Vector3.ONE * 1.12, 0.35).set_trans(Tween.TRANS_SINE)
	bob.tween_property(disc, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_SINE)
	_cd_sign = sign


func _end_countdown_sign() -> void:
	if _cd_sign != null and is_instance_valid(_cd_sign):
		_cd_sign.queue_free()
	_cd_sign = null


func _end_countdown() -> void:
	_cd_store = ""
	_end_countdown_sign()
	if giant != null and is_instance_valid(giant):
		giant.stop_action()
		if phase == Phase.WALK and _landed.is_empty() and not _target.is_empty():
			_walk_to(_centre)


## D1174 (the owner: "how many buildings the giant destroyed should be in the notification list, so the player knows"):
## when it goes, one notice with how many it smashed this visit and which; a click opens the first one's repair.
func _smash_summary() -> void:
	if _smashed_now.is_empty() or data == null:
		return
	var names: Array = _smashed_now.map(func(e: Array) -> String: return String(e[1]))
	var first: String = String(_smashed_now[0][0])
	play.notify("giant", tr("%s smashed %d buildings: %s. Click each to repair it.") % [tr(data.display_name), _smashed_now.size(),
		", ".join(names)], func() -> void: play.open_repair(first))
	_smashed_now.clear()
