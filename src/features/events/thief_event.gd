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
var _meter: Label3D
var _mark: Label3D
var _alarm: Label3D
var _alarm_time: float = 0.0
var _dust: CPUParticles3D
var _arrow: ThiefArrow
var _layer: CanvasLayer
## D1118: the guards (GuardPatrol, loaded by path).
const GUARD_PATROL: GDScript = preload("res://src/features/events/guard_patrol.gd")
var patrol: RefCounted
## A thief sent from the F8 panel (debug builds): comes at the next tick, at any hour.
var debug_sent: bool = false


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
	if play.places.current != &"market":
		return "Go to the market first."
	await _tidy_stale()
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"thief_debug", {"kind": kind_id}))
	if not r.accepted:
		return "A thief is already here." if r.error == &"busy" else "Could not send it."
	debug_sent = true
	_tick = 0.0
	return "Sent: it comes to a stocked stall."


## D1121: a thief on record with none in the world is left from before (the game closed or the scene changed
## mid-event; the save loads after this node's first tick): its goods go back (no offline loss) and the next can come.
## It blocked every thief ("busy") on the owner's save.
func _tidy_stale() -> bool:
	if play.game.thief.is_empty() or thief != null or phase != Phase.NONE:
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
	patrol.call(&"sync", market, game, market != null and play.places.current == &"market")  # (D1118)
	if thief != null and (market == null or play.places.current != &"market"):
		await _let_go(true)  # (the player left the market: it slips away)
		return
	match phase:
		Phase.NONE:
			await _maybe_start(market)
		Phase.CHASE:
			if game.now() > int(game.thief.get("until", 0)):
				await _escaped()


func _market() -> MarketBase:
	return play.places.places.get(&"market") as MarketBase if play.places != null else null


func _maybe_start(market: MarketBase) -> void:
	var game: GameState = play.game
	if market == null or market.layout == null or play.places.current != &"market" or not game.thief.is_empty():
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
	kind = ThiefRules.kind_of(String(r.data.kind))
	data = load("res://data/characters/%s.tres" % String(kind.character)) as CastCharacterData if kind != null else null
	if data == null:
		await Backend.submit(BackendRequest.new(&"thief_escaped", {"left": true}))
		return
	slot = target
	_spawn(market)


func _spawn(market: MarketBase) -> void:
	var layout: PlaceLayout = market.layout
	var c := MarketCharacter.new()
	c.name = "Thief_%s" % kind.id
	c.model_scene = data.model
	c.colour_texture = data.colour_texture
	c.lighting = market.lighting
	c.walk_speed = data.walk_speed_m_s
	c.pause_seconds = 0.0
	c.still_face = data.still_face
	c.shadow_size = 0.42 * data.height_m
	var front: Vector3 = slot.position + slot.front() * 1.7  # (at its counter)
	var start: Vector3 = layout.gate_point
	if not layout.walk_points.is_empty():  # (in from a street nearby, as the customers do)
		var near: Array[Vector2] = []
		for w: Vector2 in layout.walk_points:
			var d: float = w.distance_to(Vector2(front.x, front.z))
			if d > 6.0 and d < 12.0:  # (D1121: near, so the theft comes soon after the alert's plan)
				near.append(w)
		if not near.is_empty():
			var w2: Vector2 = near[randi() % near.size()]
			start = Vector3(w2.x, 0, w2.y)
	c.position = start
	market.add_child(c)
	if not data.effects.is_empty():
		c.add_child(SpiritEffects.from_data(data))
	thief = c
	_meter = _label3d(Color(1.0, 0.95, 0.85), Color(0.25, 0.12, 0.08), 32)
	_meter.position = Vector3(0, data.height_m * 1.12 + 0.25, 0)
	_meter.visible = false
	c.add_child(_meter)
	_mark = _label3d(Color(1.0, 0.92, 0.85), UiStyle.VERMILION, 44)  # (D1121: a bouncing mark over the thief)
	_mark.text = "▼"
	_mark.visible = false
	c.add_child(_mark)
	_dust = _make_dust()
	c.add_child(_dust)
	c.pace = MarketCharacter.WALK_PACE * 1.3  # (a brisk sneak to the stall)
	_route(start, front)
	_set_phase(Phase.APPROACH)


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


## Every frame: the approach, the theft, running from street to street, the meter and the alarm.
func _animate(delta: float) -> void:
	if _alarm != null and is_instance_valid(_alarm):
		_alarm_time += delta
		_alarm.position.x = sin(_alarm_time * 40.0) * 0.08  # (shaking)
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
			if _arrived() or thief.waypoints.is_empty():
				_run_on()
			_show_meter()
			_mark.visible = _meter.visible
			_mark.position = Vector3(0, data.height_m * 1.12 + 0.75 + 0.15 * absf(sin(_phase_time * 6.0)), 0)
			if not _busy:  # (D1118: guards near it give chase; enough of them at it: caught)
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
		_alarm = _label3d(Color(1.0, 0.92, 0.85), UiStyle.VERMILION, 72)
		_alarm.text = "!"
		_alarm.position = Vector3(0, maxf(3.2, float(node.get_meta(&"marker_top", 3.6))) + 0.6, 0)
		node.add_child(_alarm)
		_alarm_time = 0.0
	var where: String = String(play._place_names().get(String(slot.id), tr(slot.display_name)))
	play.notify("thief", tr("A thief is stealing from %s! Catch them!") % where, func() -> void: _look_at_thief())
	play._sound(&"knock")
	_chase_time = 0.0
	_set_phase(Phase.CHASE)
	_run_on()


## Off down another street, away from where it is (its pace by kind; the disguised tanuki strolls).
func _run_on() -> void:
	var market := _market()
	var found: bool = bool(play.game.thief.get("found", true))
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


func _show_meter() -> void:
	var t: Dictionary = play.game.thief
	var found: bool = bool(t.get("found", true))
	_meter.visible = found
	if not found:
		return
	var need: int = maxi(1, int(t.get("need", 1)))
	var got: int = int(t.get("clicks", 0))
	var left: int = maxi(0, int(t.get("until", 0)) - play.game.now())
	_meter.text = "%s%s  %d:%02d" % ["●".repeat(got), "○".repeat(need - got), left / 60, left % 60]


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
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or phase != Phase.CHASE or thief == null:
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
	_set_phase(Phase.CAUGHT)
	_meter.visible = false
	_mark.visible = false
	thief.walk(PackedVector3Array())
	thief.play_action(&"give_up")
	_drop_bag()
	play._sound(&"fanfare")
	var got: Array = r.data.get("got", [])
	play._reward_card(got, tr("Thief caught!"))
	play.notify("thief", tr("You caught the %s!") % tr(kind.display_name))


## D1118: guards got to it: the catch asked for in their names; the net, the grab, the bag and the card.
func _caught_by(by: Array) -> void:
	_busy = true
	var r: BackendResult = await play.ask(&"thief_caught", {"by": by})
	_busy = false
	if not r.accepted or thief == null:
		return
	_set_phase(Phase.CAUGHT)
	_meter.visible = false
	_mark.visible = false
	thief.walk(PackedVector3Array())
	patrol.call(&"caught", _market(), by, thief.position)
	thief.play_action(&"give_up")
	_drop_bag()
	play._sound(&"fanfare")
	play._reward_card(r.data.get("got", []), tr("Thief caught!"))
	var names: Array[String] = []
	for w: Variant in by:
		names.append(play.game.staff_name(String(w)))
	play.notify("thief", tr("%s caught the %s!") % [", ".join(names), tr(kind.display_name)])


func _escaped() -> void:
	_busy = true
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"thief_escaped", {}))
	_busy = false
	if not r.accepted:
		return
	var n: int = 0
	for k: Variant in (r.data.get("stolen", {}) as Dictionary):
		n += int(r.data.stolen[k])
	play.notify("thief", tr("The %s got away with %d goods.") % [tr(kind.display_name), n])
	_go_away()


## The player left the market (or it could not steal): it slips away.
func _let_go(left: bool) -> void:
	_busy = true
	if not play.game.thief.is_empty():
		await Backend.submit(BackendRequest.new(&"thief_escaped", {"left": left}))
	_busy = false
	_clear()


func _go_away() -> void:
	if thief == null:
		return
	_meter.visible = false
	_mark.visible = false
	thief.stop_action()
	thief.pace = MarketCharacter.WALK_PACE * maxf(kind.run_pace, 1.5)
	_route(thief.position, _market().layout.gate_point)
	_set_phase(Phase.AWAY)


func _clear() -> void:
	if _market() != null:
		patrol.call(&"stop", _market())
	if thief != null and is_instance_valid(thief):
		thief.queue_free()
	thief = null
	_arrow.visible = false
	_route_end = Vector3.INF
	_set_phase(Phase.NONE)


func _look_at_thief() -> void:
	if thief == null or not is_instance_valid(thief):
		return
	if play.places.current != &"market":
		return
	var m := _market()
	m.camera.target_position = Vector3(thief.global_position.x, m.camera.target_position.y, thief.global_position.z)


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
