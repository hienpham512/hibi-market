class_name ThiefEvent
extends Node
## The market events' thieves in the market (docs/events.md Phase 1; D1117): what the player sees and clicks. Every
## change goes through ThiefRules as a request; sounds and the reward card follow an accepted result (rule 7).
##
## A planned thief (ThiefRules.thief_plan, 3–6 a game day in the day hours) comes while the player is at the market:
## it walks the streets to a stocked stall and steals (a shaking "!" over the stall, a pop-up alert), then runs with
## a little dust trail, the catch meter and its time over its head; after 15 s an arrow at the edge of the screen
## points to it. Each click fills the meter and makes it dodge; full, it gives up (hands up), drops the bag (the goods
## back and its loot: the reward card) and runs off. Time up, it gets away with what it took (that stall only,
## capped). The tanuki trickster looks like a customer after the theft: the first click finds him (a smoke puff).
## Leaving the market lets a thief go; a game closed mid-chase gives the goods back (ThiefRules.thief_tidy).

enum Phase { NONE, APPROACH, STEAL, CHASE, CAUGHT, AWAY }

const TICK: float = 1.0
const ARROW_AFTER: float = 15.0
const STEAL_SECONDS: float = 1.6
const GIVE_UP_SECONDS: float = 2.2
const HIT_PIXELS: float = 70.0
const DUST_COLOUR: Color = Color(0.82, 0.74, 0.6, 0.55)

var play: GamePlay
var phase: Phase = Phase.NONE
var thief: MarketCharacter
var kind: ThiefData
var data: CastCharacterData
var slot: BuildingSlot
var _tick: float = 0.0
var _busy: bool = false
var _phase_time: float = 0.0
var _chase_time: float = 0.0
var _route_end: Vector3 = Vector3.INF
var _alarm: Sprite3D
var _on_roof: bool = false
var _hop: Tween
var _ground_y: float = 0.0
const ROOF_CHANCE: float = 0.55
var _alarm_time: float = 0.0
var _dust: CPUParticles3D
var _arrow: ThiefArrow
var _layer: CanvasLayer
## D1118: the guards (GuardPatrol, loaded by path).
const GUARD_PATROL: GDScript = preload("res://src/features/events/guard_patrol.gd")
var patrol: RefCounted
## A thief sent from the F8 panel (debug builds): comes at the next tick, at any hour.
var debug_sent: bool = false
## D1123: the thief this session started (its "since"): a record from another session is stale (the game was closed).
var _session_since: int = -1
## D1123: the notice clicked from elsewhere: the camera finds the thief once it is back in the market.
var _focus_on_spawn: bool = false
const THIEF_TOAST: Color = Color(1.0, 0.45, 0.35)
## D1183 (the owner: "make the thief highlighted so the player can see it; the camera zooms in on it the first time
## they get to the market"): a glowing ring under it and a red light on it; the camera's zoom when it finds the thief.
const FOCUS_ZOOM: float = 0.14
var _glow: Node3D
## The thief (its "since") the camera already found on arriving at the market: once each thief.
var _focused_since: int = -2
const AWAY_GUARD_SECONDS: float = 6.0


func _ready() -> void:
	patrol = GUARD_PATROL.new(self)
	_layer = CanvasLayer.new()
	_layer.layer = 20
	add_child(_layer)
	_arrow = ThiefArrow.new()
	_arrow.visible = false
	_layer.add_child(_arrow)


func _process(delta: float) -> void:
	_phase_time += delta
	_animate(delta)
	_tick -= delta
	if _tick > 0.0 or _busy or play == null or play.game == null:
		return
	_tick = TICK
	_step()


## Debug builds (the F8 panel): a thief of this kind comes now.
func send_now(kind_id: String) -> String:
	if not OS.is_debug_build() or play == null:
		return "Debug builds only."
	await _tidy_stale()
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"thief_debug", {"kind": kind_id}))
	if not r.accepted:
		return "A thief is already here." if r.error == &"busy" else "Could not send it."
	debug_sent = true
	_tick = 0.0
	return "Sent: it comes to a stocked stall." if play.places.current == &"market" else "Sent: it robs a stall while you are away."


## D1121: a thief on record with none in the world is left from before (the game closed or the scene changed
## mid-event; the save loads after this node's first tick): its goods go back (no offline loss) and the next can come.
## It blocked every thief ("busy") on the owner's save.
func _tidy_stale() -> bool:
	if play.game.thief.is_empty() or thief != null or phase != Phase.NONE:
		return false
	if int(play.game.thief.get("since", -2)) == _session_since:  # (D1123: this session's, the player away: not stale)
		return false
	_busy = true
	await Backend.submit(BackendRequest.new(&"thief_tidy", {}))
	_busy = false
	return true


## Once a second: start, follow and end the thief.
func _step() -> void:
	var game: GameState = play.game
	if await _tidy_stale():
		return
	var market := _market()
	var at_market: bool = market != null and play.places.current == &"market"
	patrol.call(&"sync", market, game, at_market)  # (D1118)
	if thief != null and not at_market:  # (D1123: the player left: the thief stays on record, shown again on return)
		_drop_node()
		return
	var stolen: bool = not game.thief.is_empty() and int(game.thief.get("until", 0)) > 0
	if stolen and thief == null:  # (D1123: a theft going on with no thief shown: the player is away, or just back)
		if game.now() > int(game.thief.until):
			await _escaped()
		elif at_market and market.layout != null:
			await _show_returning(market)
		return
	match phase:
		Phase.NONE:
			await _maybe_start(market, at_market)
		Phase.CHASE:
			if game.now() > int(game.thief.get("until", 0)):
				await _escaped()


func _market() -> MarketBase:
	return play.places.places.get(&"market") as MarketBase if play.places != null else null


func _maybe_start(market: MarketBase, at_market: bool) -> void:
	var game: GameState = play.game
	if not game.thief.is_empty() or not game.giant.is_empty():  # (D1183: no thief while a giant is in town)
		return
	if not at_market:  # (D1123: the player elsewhere: the thief comes all the same)
		await _away_theft(market)
		return
	if market == null or market.layout == null:
		return
	if not ThiefRules.open_now(game) and not debug_sent:
		return
	_busy = true
	if int(game.thief_day.get("day", -1)) != MarketRules.game_day(game.now()) and not debug_sent:
		await Backend.submit(BackendRequest.new(&"thief_plan", {}))
	if ThiefRules.due_index(game) < 0:
		_busy = false
		return
	var stalls: Array[BuildingSlot] = market.layout.buildings.filter(func(b: BuildingSlot) -> bool:
		return b.in_menu and game.stock_total(b.id) > 0 and market.building_nodes.has(b.id))
	if stalls.is_empty():
		_busy = false
		return
	var target: BuildingSlot = stalls[randi() % stalls.size()]
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"thief_come", {"store": String(target.id)}))
	_busy = false
	debug_sent = false
	if not r.accepted:
		return
	_session_since = int(r.data.since)
	kind = ThiefRules.kind_of(String(r.data.kind))
	_face(kind)
	data = load("res://data/characters/%s.tres" % String(kind.character)) as CastCharacterData if kind != null else null
	if data == null:
		await Backend.submit(BackendRequest.new(&"thief_escaped", {"left": true}))
		return
	slot = target
	_spawn(market)


func _spawn(market: MarketBase) -> void:
	var layout: PlaceLayout = market.layout
	var front: Vector3 = slot.position + slot.front() * 1.7  # (at its counter)
	var c: MarketCharacter = _make_thief(market, _street_near(layout, front))
	c.pace = MarketCharacter.WALK_PACE * 1.3  # (a brisk sneak to the stall)
	_route(c.position, front)
	_set_phase(Phase.APPROACH)


## A street point 6–12 m from `at` (in from a street nearby, as the customers do); the gate when there is none.
func _street_near(layout: PlaceLayout, at: Vector3) -> Vector3:
	var near: Array[Vector2] = []
	for w: Vector2 in layout.walk_points:
		var d: float = w.distance_to(Vector2(at.x, at.z))
		if d > 6.0 and d < 12.0:  # (D1121: near, so the theft comes soon after the alert's plan)
			near.append(w)
	if near.is_empty():
		return layout.gate_point
	var w2: Vector2 = near[randi() % near.size()]
	return Vector3(w2.x, 0, w2.y)


## The thief's character at `start` in the market (its effects, its dust).
func _make_thief(market: MarketBase, start: Vector3) -> MarketCharacter:
	var c := MarketCharacter.new()
	c.name = "Thief_%s" % kind.id
	c.model_scene = data.model
	c.colour_texture = data.colour_texture
	c.lighting = market.lighting
	c.walk_speed = data.walk_speed_m_s
	c.pause_seconds = 0.0
	c.still_face = data.still_face
	c.shadow_size = 0.42 * data.height_m
	c.position = start
	market.add_child(c)
	if not data.effects.is_empty():
		c.add_child(SpiritEffects.from_data(data))
	thief = c
	_glow = _make_glow(c, data.height_m)  # (D1183)
	_glow.visible = bool(play.game.thief.get("found", true))
	_dust = _make_dust()
	c.add_child(_dust)
	var plate: RarityPlate = ThiefRules.event_plate(kind.display_name, ThiefRules.THIEF_PLATE, "盗", data.height_m)  # (D1123)
	plate.visible = bool(play.game.thief.get("found", true))  # (the tanuki's disguise: no plate until found)
	c.add_child(plate)
	return c


## D1123: the player is back at the market while a theft goes on: the thief is there, running, near the stall it
## robbed; its time starts now if it was waiting (thief_arrive). The camera finds it when the notice brought the
## player here.
func _show_returning(market: MarketBase) -> void:
	var game: GameState = play.game
	kind = ThiefRules.kind_of(String(game.thief.kind))
	_face(kind)
	data = load("res://data/characters/%s.tres" % String(kind.character)) as CastCharacterData if kind != null else null
	slot = market.layout.building(StringName(String(game.thief.store)))
	if data == null or slot == null:
		return
	if bool(game.thief.get("away", false)):
		_busy = true
		await Backend.submit(BackendRequest.new(&"thief_arrive", {}))
		_busy = false
	if thief != null or game.thief.is_empty():
		return
	var c: MarketCharacter = _make_thief(market, _street_near(market.layout, slot.position + slot.front() * 1.7))
	c.pace = MarketCharacter.WALK_PACE * kind.run_pace
	_chase_time = 0.0
	_set_phase(Phase.CHASE)
	_run_on()
	# (D1183: the first time the player gets to the market while this thief is about, the camera finds it and zooms in,
	# whether the notice brought them or not)
	if _focus_on_spawn or _focused_since != _session_since:
		_focus_on_spawn = false
		_focused_since = _session_since
		await get_tree().process_frame
		_look_at_thief()
		var where: String = String(play._place_names().get(String(slot.id), tr(slot.display_name)))
		_thief_toast(where)  # (now at the market: its words say so)


## D1123: a theft while the player is elsewhere: a planned thief robs a stocked stall all the same (it waits for the
## player a while: ThiefRules.AWAY_WAIT); the notice takes the player to the market. Guards of posts round that stall
## catch it by themselves a little later.
func _away_theft(market: MarketBase) -> void:
	var game: GameState = play.game
	if not ThiefRules.open_now(game) and not debug_sent:
		return
	_busy = true
	if int(game.thief_day.get("day", -1)) != MarketRules.game_day(game.now()) and not debug_sent:
		await Backend.submit(BackendRequest.new(&"thief_plan", {}))
	if ThiefRules.due_index(game) < 0:
		_busy = false
		return
	var stores: Array[String] = []
	if market != null and market.layout != null:
		for b: BuildingSlot in market.layout.buildings:
			if b.in_menu and game.stock_total(b.id) > 0:
				stores.append(String(b.id))
	else:
		for k: Variant in game.stock:
			if not (game.stock[k] as Dictionary).is_empty():
				stores.append(String(k))
	if stores.is_empty():
		_busy = false
		return
	var store: String = stores[randi() % stores.size()]
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"thief_come", {"store": store}))
	debug_sent = false
	if not r.accepted:
		_busy = false
		return
	_session_since = int(r.data.since)
	var st: BackendResult = await Backend.submit(BackendRequest.new(&"thief_steal", {"away": true}))
	_busy = false
	if not st.accepted:
		return
	var k: ThiefData = ThiefRules.kind_of(String(r.data.kind))
	_face(k)
	var where: String = String(play._place_names().get(store, tr("a stall")))
	play.notify("thief", tr("A thief is stealing from %s! Go to the market and catch them!") % where, func() -> void: _go_to_thief())
	_thief_toast(where)
	play._sound(&"thief_alert")  # (D1137)
	var by: Array[String] = ThiefRules.covering_guards(game, store)
	if k != null and by.size() >= (2 if k.needs_two_guards else 1):
		await get_tree().create_timer(AWAY_GUARD_SECONDS).timeout
		if thief == null and not game.thief.is_empty() and int(game.thief.get("since", -1)) == _session_since:
			await _away_guard_catch(by)


## D1123: the guards of posts round the robbed stall caught the thief while the player was away.
func _away_guard_catch(by: Array[String]) -> void:
	var k: ThiefData = ThiefRules.kind_of(String(play.game.thief.kind))
	_busy = true
	var r: BackendResult = await play.ask(&"thief_caught", {"by": by, "away": true})
	_busy = false
	if not r.accepted:
		return
	_xp_told(r)
	play._sound(&"fanfare")
	_told_bag_at_post(by, r.data.bag as Dictionary, k)


## D1124: the player caught it: the bag pops up to be opened (one pop-up at a time); closed unopened, it waits at the
## town's guard post.
func _bag_card(bag_id: String, thief_name: String) -> void:
	play.open_thief_bag(bag_id, thief_name, play.post_name(ThiefRules.post_of(play.game, "guard")))


## D1124: guards caught it: its bag waits at their post; the notice opens that post's window.
func _told_bag_at_post(by: Array, bag: Dictionary, k: ThiefData) -> void:
	var names: Array[String] = []
	for w: Variant in by:
		names.append(play.game.staff_name(String(w)))
	var post: String = String(bag.get("post", ""))
	play.notify("thief", tr("%s caught the %s! Its bag is at %s.") % [", ".join(names), tr(k.display_name) if k != null else "",
		play.post_name(post)], func() -> void: play.open_post(post))


## D1123: the player left the market mid-chase: the thief is no longer shown (it stays on record and runs on).
func _drop_node() -> void:
	_end_hop()
	if thief != null and is_instance_valid(thief):
		thief.queue_free()
	thief = null
	_arrow.visible = false
	_route_end = Vector3.INF
	_set_phase(Phase.NONE)


## Walks the streets from `a` to `b` (one way: the last point ends it).
func _route(a: Vector3, b: Vector3) -> void:
	var pts := PackedVector3Array()
	var market := _market()
	for p: Vector2 in market.layout.path(Vector2(a.x, a.z), Vector2(b.x, b.z)):
		pts.append(Vector3(p.x, 0, p.y))
	if pts.is_empty():
		pts.append(b)
	_route_end = pts[pts.size() - 1]
	thief.walk(pts, true)


func _arrived() -> bool:
	if thief == null or _route_end == Vector3.INF:
		return false
	return Vector2(thief.position.x, thief.position.z).distance_to(Vector2(_route_end.x, _route_end.z)) < 0.35


func _set_phase(p: Phase) -> void:
	phase = p
	_phase_time = 0.0
	if _glow != null and is_instance_valid(_glow) and p != Phase.CHASE:
		_glow.visible = false  # (D1183: caught or gone: no more glow)
	# (D1172: caught or gone: its notice lets go; D1186, the owner: "the notice says a thief is stealing, I click and
	# don't see him": it stayed up ~12 s after the thief got away (AWAY): now it lets go then too)
	if (p == Phase.NONE or p == Phase.CAUGHT or p == Phase.AWAY) and play != null and play.hud != null:
		play.hud.release_toast()


## Every frame: the approach, the theft, running from street to street, the meter and the alarm.
func _animate(delta: float) -> void:
	if _alarm != null and is_instance_valid(_alarm):
		_alarm_time += delta
		_alarm.position.x = sin(_alarm_time * 40.0) * 0.12  # (shaking)
		if _alarm_time > 4.0:
			_alarm.queue_free()
			_alarm = null
	if thief == null or not is_instance_valid(thief):
		_arrow.visible = false
		return
	match phase:
		Phase.APPROACH:
			if _arrived():
				thief.walk(PackedVector3Array())
				thief.face_point = slot.position
				thief.play_action(&"steal")
				_set_phase(Phase.STEAL)
		Phase.STEAL:
			if _phase_time >= STEAL_SECONDS and not _busy:
				_steal()
		Phase.CHASE:
			_chase_time += delta
			if not _on_roof and (_arrived() or thief.waypoints.is_empty()):
				_run_on()
			_show_meter()
			if not _busy and not _on_roof:  # (D1118: guards near it give chase; enough of them at it: caught)
				var by: Array = patrol.call(&"chase", delta, _market(), thief.position, kind, bool(play.game.thief.get("found", true)))
				if not by.is_empty():
					_caught_by(by)
			_dust.emitting = bool(play.game.thief.get("found", true)) and thief.waypoints.size() > 0
			_point_arrow()
		Phase.CAUGHT, Phase.AWAY:
			_dust.emitting = phase == Phase.AWAY
			_arrow.visible = false
			if (_phase_time > GIVE_UP_SECONDS and phase == Phase.CAUGHT and thief.waypoints.is_empty()):
				thief.stop_action()
				thief.pace = MarketCharacter.WALK_PACE * maxf(kind.run_pace, 1.8)
				_route(thief.position, _market().layout.gate_point)
			if (phase == Phase.AWAY or (phase == Phase.CAUGHT and _phase_time > GIVE_UP_SECONDS)) \
					and (_arrived() or _phase_time > 12.0):
				_clear()


func _steal() -> void:
	_busy = true
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"thief_steal", {}))
	_busy = false
	if thief == null:
		return
	if not r.accepted:  # (the shelf emptied before it got there: it wanders off)
		await Backend.submit(BackendRequest.new(&"thief_escaped", {"left": true}))
		_go_away()
		return
	thief.stop_action()
	var market := _market()
	var node: Node3D = market.building_nodes.get(slot.id) as Node3D
	if node != null:  # (the stall shows a shaking "!")
		# (D1122, the owner: "the icon on top of the thief is too large: make it like the order icon"): a ringing bell
		# the game's marker size, shaking over the stall
		_alarm = Sprite3D.new()
		_alarm.texture = Icons.line_texture("bell")
		_alarm.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_alarm.fixed_size = false
		_alarm.pixel_size = 0.00028 * GamePlay.MARKER_AT
		_alarm.no_depth_test = true
		_alarm.render_priority = 2
		_alarm.modulate = Color(1.0, 0.55, 0.42)
		_alarm.position = Vector3(0, maxf(3.2, float(node.get_meta(&"marker_top", 3.6))) + 0.4, 0)
		node.add_child(_alarm)
		_alarm_time = 0.0
	var where: String = String(play._place_names().get(String(slot.id), tr(slot.display_name)))
	play.notify("thief", tr("A thief is stealing from %s! Catch them!") % where, func() -> void: _go_to_thief())
	_thief_toast(where)
	play._sound(&"thief_alert")  # (D1137)
	_chase_time = 0.0
	_set_phase(Phase.CHASE)
	_run_on()


## Off down another street, away from where it is (its pace by kind; the disguised tanuki strolls).
func _run_on() -> void:
	var market := _market()
	var found: bool = bool(play.game.thief.get("found", true))
	if kind.roof_jumps and found and randf() < ROOF_CHANCE and _roof_hop(market):
		return
	thief.pace = MarketCharacter.WALK_PACE * (kind.run_pace if found else 1.0)
	var here := Vector2(thief.position.x, thief.position.z)
	var pts: Array[Vector2] = []
	for w: Vector2 in market.layout.walk_points:
		var d: float = w.distance_to(here)
		if d > 6.0 and d < 18.0:
			pts.append(w)
	var to: Vector3 = market.layout.gate_point
	if not pts.is_empty():
		var w2: Vector2 = pts[randi() % pts.size()]
		to = Vector3(w2.x, 0, w2.y)
	_route(thief.position, to)


## D1122 (the owner: "the cat thief can jump onto the roofs of the shops, or walk"): a building 3–11 m away, not too
## tall: a leap up onto its roof, a run across it, a jump down the far side, then on through the streets. False when
## there is none near (it runs the streets).
func _roof_hop(market: MarketBase) -> bool:
	var here: Vector3 = thief.position
	var best: Node3D = null
	var best_d: float = INF
	for k: Variant in market.building_nodes:
		var n := market.building_nodes[k] as Node3D
		if n == null or not is_instance_valid(n) or not n.visible:
			continue
		var d: float = Vector2(n.global_position.x, n.global_position.z).distance_to(Vector2(here.x, here.z))
		if d > 3.0 and d < 11.0 and d < best_d:
			best = n
			best_d = d
	if best == null:
		return false
	var size: Vector3 = PlaceBase._size_of(best)
	if size.y < 1.5 or size.y > 10.0:  # (a shop measures 7-8 m with its sign and banners: D1122's run)
		return false
	var centre: Vector3 = best.global_position
	var top: float = centre.y + size.y * 0.62  # (about the roof's slope: its measure includes the sign above it)
	var across: Vector3 = (centre - here)
	across.y = 0.0
	across = across.normalized()
	var half: float = maxf(size.x, size.z) * 0.5
	var up_at := Vector3(centre.x - across.x * half * 0.35, top, centre.z - across.z * half * 0.35)
	var over_at := Vector3(centre.x + across.x * half * 0.35, top, centre.z + across.z * half * 0.35)
	var down_at: Vector3 = centre + across * (half + 1.6)
	down_at.y = here.y
	_on_roof = true
	_ground_y = here.y
	thief.walk(PackedVector3Array())
	thief.face_point = over_at
	var tw := thief.create_tween()
	_hop = tw
	tw.tween_callback(func() -> void: thief.play_action(&"jump"))
	tw.tween_method(func(t: float) -> void: thief.position = _arc(here, up_at, t, 1.2), 0.0, 1.0, 0.55)
	tw.tween_callback(func() -> void: thief.play_action(&"run" if thief.player != null and thief.player.has_animation(&"run") else &"walk"))
	tw.tween_property(thief, "position", over_at, maxf(0.4, up_at.distance_to(over_at) / (data.walk_speed_m_s * MarketCharacter.WALK_PACE * kind.run_pace)))
	tw.tween_callback(func() -> void: thief.play_action(&"jump"))
	tw.tween_method(func(t: float) -> void: thief.position = _arc(over_at, down_at, t, 0.6), 0.0, 1.0, 0.5)
	tw.tween_callback(func() -> void:
		_on_roof = false
		if thief != null and is_instance_valid(thief) and phase == Phase.CHASE:
			thief.stop_action()
			thief.face_point = Vector3.INF
			_run_on())
	return true


## Caught, gone or out of time mid-hop: the hop stops and it comes down from the roof where it is.
func _end_hop() -> void:
	if _hop != null and _hop.is_valid():
		_hop.kill()
	_hop = null
	if _on_roof and thief != null and is_instance_valid(thief):
		var down := Vector3(thief.position.x, _ground_y, thief.position.z)
		thief.create_tween().tween_method(func(t: float) -> void: thief.position = _arc(thief.position, down, t, 0.3), 0.0, 1.0, 0.35)
	_on_roof = false


## A jump from a to b with a hop of `lift` metres over the straight line.
static func _arc(a: Vector3, b: Vector3, t: float, lift: float) -> Vector3:
	return a.lerp(b, t) + Vector3(0, 4.0 * lift * t * (1.0 - t), 0)


## D1122 (the owner: "make it like the order icon"): over the running thief, the game's own marker (as the order
## bubble over a customer): a small bundle, half size, bouncing, the clicks still needed on its corner badge. None over
## the disguised tanuki until he is found.
func _show_meter() -> void:
	var t: Dictionary = play.game.thief
	var plate := thief.get_node_or_null(^"RarityPlate") as Node3D
	if plate != null:
		plate.visible = bool(t.get("found", true))
	if _glow != null and is_instance_valid(_glow):
		_glow.visible = bool(t.get("found", true)) and phase == Phase.CHASE
	if not bool(t.get("found", true)):
		_hide_icon()
		return
	var left: int = maxi(0, int(t.get("need", 1)) - int(t.get("clicks", 0)))
	play._marker(thief, "bundle", data.height_m * RarityPlate.HEIGHT_FACTOR + 0.55, str(left), false, true)  # (over its plate)
	play._half_marker(thief)


func _hide_icon() -> void:
	if thief != null and is_instance_valid(thief):
		play._marker(thief, "", 0.0, "")


func _point_arrow() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if _chase_time < ARROW_AFTER or cam == null or not bool(play.game.thief.get("found", true)):
		_arrow.visible = false
		return
	var at: Vector3 = thief.global_position + Vector3(0, data.height_m * 0.6, 0)
	var rect: Rect2 = get_viewport().get_visible_rect()
	var behind: bool = cam.is_position_behind(at)
	var sp: Vector2 = cam.unproject_position(at)
	if not behind and rect.grow(-30).has_point(sp):
		_arrow.visible = false
		return
	var centre: Vector2 = rect.size / 2.0
	var dir: Vector2 = (sp - centre) * (-1.0 if behind else 1.0)
	if dir.length() < 1.0:
		dir = Vector2.UP
	_arrow.aim(centre, dir.normalized(), rect.size)
	_arrow.visible = true


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if phase != Phase.CHASE or thief == null:
		_click_guard(mb)  # (D1125: no thief to catch: a click on a guard opens their card)
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	var at: Vector3 = thief.global_position + Vector3(0, data.height_m * 0.55, 0)
	if cam.is_position_behind(at) or cam.unproject_position(at).distance_to(mb.position) > HIT_PIXELS:
		return
	get_viewport().set_input_as_handled()
	if not _busy:
		_click()


## D1125 (the owner: "the guard characters clickable like the customers and helpers"): a click on a guard (on the
## screen, near its body) opens their card, as a click on a farm helper does.
func _click_guard(mb: InputEventMouseButton) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or play == null or play.places.current != &"market" or not play.held.is_empty():
		return
	# (D1183, the owner: "a click beside the guard still opened his card": the 70 px circle round a point at his waist
	# is gone; the click's ray must meet his own body, a column as tall as he is and about his width)
	var best: String = ""
	var best_d: float = INF
	var from: Vector3 = cam.project_ray_origin(mb.position)
	var dir: Vector3 = cam.project_ray_normal(mb.position)
	var crew: Dictionary = patrol.get(&"guards")
	for who: Variant in crew:
		var c := crew[who] as MarketCharacter
		if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		var d: float = GamePlay.body_column_hit(c, from, dir)
		if d < best_d:
			best_d = d
			best = String(who)
	if best.is_empty():
		return
	get_viewport().set_input_as_handled()
	play.open_helper_info(best)


func _click() -> void:
	_busy = true
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"thief_click", {}))
	_busy = false
	if not r.accepted or thief == null:
		return
	if bool(r.data.get("found", false)):  # (the tanuki: found in a puff of smoke; now he runs)
		var puff: CPUParticles3D = MarketCharacter._make_puff()
		thief.add_child(puff)
		puff.restart()
		play._sound(&"pop")
		_run_on()
		return
	play._sound(&"click")
	_dodge()
	if int(r.data.clicks) >= int(r.data.need):
		await _caught()


## It ducks aside: a short dodge, then away along a new street, sharper the wilder it is.
func _dodge() -> void:
	var side: Vector3 = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * (0.8 + 1.6 * kind.dodge)
	var pts := PackedVector3Array([thief.position + side])
	_route_end = pts[0]
	thief.walk(pts, true)
	thief.play_action(&"dodge")


func _caught() -> void:
	_busy = true
	var r: BackendResult = await play.ask(&"thief_caught", {})
	_busy = false
	if not r.accepted or thief == null:
		return
	_xp_told(r)
	_end_hop()
	_set_phase(Phase.CAUGHT)
	_hide_icon()
	thief.walk(PackedVector3Array())
	thief.play_action(&"give_up")
	_drop_bag()
	play._sound(&"thief_giveup")  # (D1137: the comic give-up, then the catch's fanfare)
	Later.after(self, 1.2).connect(func() -> void: play._sound(&"fanfare"))
	play.notify("thief", tr("You caught the %s!") % tr(kind.display_name))
	_bag_card(String((r.data.bag as Dictionary).id), tr(kind.display_name))


## D1118: guards got to it: the catch asked for in their names; the net, the grab, the bag and the card.
func _caught_by(by: Array) -> void:
	_busy = true
	var r: BackendResult = await play.ask(&"thief_caught", {"by": by})
	_busy = false
	if not r.accepted or thief == null:
		return
	_xp_told(r)
	_set_phase(Phase.CAUGHT)
	_hide_icon()
	thief.walk(PackedVector3Array())
	patrol.call(&"caught", _market(), by, thief.position)
	thief.play_action(&"give_up")
	_drop_bag()
	play._sound(&"thief_giveup")  # (D1137: the comic give-up, then the catch's fanfare)
	Later.after(self, 1.2).connect(func() -> void: play._sound(&"fanfare"))
	_told_bag_at_post(by, r.data.bag as Dictionary, kind)


func _escaped() -> void:
	_busy = true
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"thief_escaped", {}))
	_busy = false
	if not r.accepted:
		return
	var n: int = 0
	for k: Variant in (r.data.get("stolen", {}) as Dictionary):
		n += int(r.data.stolen[k])
	var gone_kind: ThiefData = ThiefRules.kind_of(String(r.data.get("kind", "")))
	var k_name: String = tr(gone_kind.display_name) if gone_kind != null else ""
	play.notify("thief", tr("The %s got away with %d goods.") % [k_name, n])
	if thief != null:
		_go_away()


## D1230: a giant is arriving: a thief in town drops what it stole and runs off (the notice says so).
func flee_from_giant() -> void:
	if play.game.thief.is_empty():
		return
	while _busy:
		await get_tree().process_frame
	_busy = true
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"thief_flee", {}))
	_busy = false
	if not r.accepted:
		return
	play.hud.release_toast()
	var fled: ThiefData = ThiefRules.kind_of(String(r.data.get("kind", "")))
	var n: int = 0
	for k: Variant in (r.data.get("returned", {}) as Dictionary):
		n += int(r.data.returned[k])
	play.notify("thief", tr("The %s ran off in fright when the giant came, dropping what it stole (%d goods back).")
		% [tr(fled.display_name) if fled != null else "", n])
	if thief != null and is_instance_valid(thief) and _market() != null:
		_go_away()
	else:
		_clear()


func _go_away() -> void:
	if thief == null:
		return
	_end_hop()
	_hide_icon()
	thief.stop_action()
	thief.pace = MarketCharacter.WALK_PACE * maxf(kind.run_pace, 1.5)
	_route(thief.position, _market().layout.gate_point)
	_set_phase(Phase.AWAY)


func _clear() -> void:
	_end_hop()
	if _market() != null:
		patrol.call(&"stop", _market())
	if thief != null and is_instance_valid(thief):
		thief.queue_free()
	thief = null
	_arrow.visible = false
	_route_end = Vector3.INF
	_set_phase(Phase.NONE)


## D1170, D1172: the notice in the middle, held while the thief is about. D1183 (the owner: "the notice should be
## clickable; if the player isn't at the market, tell them to click to get there"): a click takes the player to the
## market, or the camera to the thief when already there.
func _thief_toast(where: String) -> void:
	var text: String = tr("A thief is stealing from %s! Catch them! Click here to see them.") % where \
		if play.places.current == &"market" else tr("A thief is stealing from %s! Click here to go to the market.") % where
	var face: String = String(play.event_faces.get("thief", ""))
	play.hud.toast(text, THIEF_TOAST, face if not face.is_empty() else "guard", true, func() -> void: _go_to_thief())


## D1183: the notices show this thief's face.
func _face(k: ThiefData) -> void:
	if k != null and play != null:
		play.event_faces["thief"] = "portrait:%s" % String(k.character)


## D1183: the thief's own highlight: a pulsing ring on the ground under it and a warm red light over it (named "Glow":
## clicks and hovers look past it). Hidden while the tanuki is still in disguise.
func _make_glow(c: MarketCharacter, height: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Glow"
	var ring := MeshInstance3D.new()
	ring.name = "Glow"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.48
	torus.outer_radius = 0.62
	torus.rings = 48
	ring.mesh = torus
	ring.scale = Vector3(1.0, 0.05, 1.0) * clampf(height / 1.4, 0.8, 1.6)
	ring.position.y = 0.08
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(THIEF_TOAST, 0.9)
	ring.material_override = mat  # (on the ground: buildings and people stand in front of it)
	root.add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = THIEF_TOAST
	light.light_energy = 1.6
	light.omni_range = 2.6 + height
	light.position.y = height * 0.9
	light.shadow_enabled = false
	root.add_child(light)
	c.add_child(root)
	if not UiMotion.is_reduced():
		var rest: Vector3 = ring.scale
		var t := ring.create_tween().set_loops()
		t.tween_property(ring, ^"scale", Vector3(rest.x * 1.3, rest.y, rest.z * 1.3), 0.55).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(mat, ^"albedo_color:a", 0.35, 0.55)
		t.tween_property(ring, ^"scale", rest, 0.55).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(mat, ^"albedo_color:a", 0.9, 0.55)
	return root


## D1123: the notice clicked: to the market (the thief is shown there on arrival and the camera finds it), or the
## camera to it when already there.
func _go_to_thief() -> void:
	play.close_all_modals(true)  # (D1188; D1284: even the level-up and reward cards)
	if play.game.thief.is_empty() or (play.places.current == &"market" and thief == null and int(play.game.thief.get("until", 0)) <= 0):
		play.hud.release_toast()  # (D1186: nothing left to see: say so, and the notice goes)
		play.hud.toast(tr("The thief has gone."))
		return
	if play.places.current != &"market":
		_focus_on_spawn = true
		play.places.switch_to(&"market")
		return
	_look_at_thief()


func _look_at_thief() -> void:
	if thief == null or not is_instance_valid(thief):
		return
	if play.places.current != &"market":
		return
	var m := _market()
	m.camera.target_position = Vector3(thief.global_position.x, m.camera.target_position.y, thief.global_position.z)
	m.camera.target_zoom = minf(m.camera.target_zoom, FOCUS_ZOOM)  # (D1183: zoomed in on it)


## The bag it drops: a small sack that hops out and fades (its goods are in the reward card).
func _drop_bag() -> void:
	var bag := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.14
	mesh.height = 0.24
	bag.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.48, 0.3)
	mat.roughness = 1.0
	bag.material_override = mat
	_market().add_child(bag)
	bag.global_position = thief.global_position + Vector3(0.3, 0.12, 0.3)
	var puff: CPUParticles3D = MarketCharacter._make_puff()
	bag.add_child(puff)
	puff.restart()
	var tw := bag.create_tween()
	tw.tween_property(bag, "position:y", bag.position.y + 0.5, 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_property(bag, "position:y", bag.position.y, 0.3).set_ease(Tween.EASE_IN)
	tw.tween_interval(1.5)
	tw.tween_property(bag, "scale", Vector3.ZERO, 0.4)
	tw.tween_callback(bag.queue_free)


## A word over the world that stays readable at any zoom (D1121: fixed on screen, the owner could not see the meter).
func _label3d(fill: Color, outline: Color, size: int) -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.00045  # (D1121: on screen about the size of the game's own markers; 0.0011 covered the view)
	l.font = UiStyle.BODY_FONT
	l.font_size = size
	l.outline_size = 10
	l.modulate = fill
	l.outline_modulate = outline
	l.render_priority = 3
	return l


func _make_dust() -> CPUParticles3D:
	var d := CPUParticles3D.new()
	d.emitting = false
	d.amount = 14
	d.lifetime = 0.6
	d.position = Vector3(0, 0.05, 0)
	d.direction = Vector3(0, 1, 0)
	d.spread = 50.0
	d.initial_velocity_min = 0.2
	d.initial_velocity_max = 0.5
	d.gravity = Vector3(0, 0.3, 0)
	d.scale_amount_min = 0.6
	d.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, DUST_COLOUR)
	fade.set_color(1, Color(DUST_COLOUR, 0.0))
	d.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(0.18, 0.18)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = mat
	d.mesh = quad
	return d


## D1355: a thief caught gives experience: told once the catch is accepted.
func _xp_told(r: BackendResult) -> void:
	if int(r.data.get("xp", 0)) > 0:
		play.hud.toast(tr("+%d XP") % int(r.data.xp))
