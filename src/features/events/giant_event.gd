class_name GiantEvent
extends Node
## The giant spirits in the market (docs/events.md Phase 2; D1126): what the player sees and does. Every change goes
## through GiantRules as a request; sounds and the reward follow an accepted result (rule 7).
##
## From Town level 8 a giant comes every night (GiantRules.giant_plan: which one, its window, its strength). At dusk a
## notice names it, its window and its liked items with how many the player has; 30 game minutes before, a warning.
## In its window, with the player at the market, it walks in from the market's edge toward its middle (sales pause
## meanwhile); its banner shows the satisfaction meter and the tray the liked items: pick one and click the giant to
## throw it (it catches and eats, pushed back a step; favourites fill more), or Feed to give enough at once. Full, it
## sits, eats, waves and goes: the reward pack. Sat in the middle unfed for giant_patience seconds: it knocks the
## fullest stalls about (a capped loss) and goes. The player leaving the market lets it go (no loss, no reward). The
## whole visit is one batch request at its end (giant_end).

enum Phase { NONE, WALK, CENTRE, HAPPY, LEAVING }

const TICK: float = 1.0
const SIZE: float = 2.0  # (D1116: the giants twice their built size)
const HIT_PIXELS: float = 170.0
const PUSH_BACK: float = 1.6
const _WORDS: Array = ["calm", "normal", "strong"]  # i18n

var play: GamePlay
var phase: Phase = Phase.NONE
var giant: MarketCharacter
var data: GiantData
var cast: CastCharacterData
var bar: CanvasLayer  # (GiantBar)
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


func _process(delta: float) -> void:
	_time += delta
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
	if game.level < cfg.giant_level:
		return
	var plan: Dictionary = GiantRules.tonight(game)
	if plan.is_empty():
		_busy = true
		await Backend.submit(BackendRequest.new(&"giant_plan", {}))
		_busy = false
		return
	var g: GiantData = GiantRules.giant_of(String(plan.giant))
	if g == null:
		return
	var day: int = int(plan.day)
	var hour: float = MarketRules.hour_of(game.now())
	if hour >= cfg.giant_dusk_hour and _told_dusk != day and game.now() < int(plan.from):
		_told_dusk = day
		_dusk_notice(g, plan)
	# (a game minute is a real second: MARKET_SECONDS 1440)
	if game.now() >= int(plan.from) - int(cfg.giant_warn_minutes) and game.now() < int(plan.from) and _told_near != day:
		_told_near = day
		_near_notice(g)
	var market := _market()
	var at_market: bool = market != null and play.places.current == &"market"
	if giant != null and not at_market:  # (the player left: it goes, no loss, no reward)
		await _end("left")
		return
	if giant == null and game.giant.is_empty() and at_market and market.layout != null \
			and game.now() >= int(plan.from) and game.now() <= int(plan.to) and not bool(plan.get("came", false)):
		await _arrive(market, g)
	if phase == Phase.CENTRE and _at_centre_since >= 0.0 and _time - _at_centre_since >= cfg.giant_patience \
			and _meter < float(game.giant.get("need", INF)):
		await _end("rampage")


## The liked items tonight as words with what the player has: "rice (6), pumpkins (0)".
func _liked_words(g: GiantData) -> String:
	var parts: Array[String] = []
	for id: Variant in GiantRules.liked_now(play.game, g):
		parts.append("%s (%d)%s" % [Icons.name_of(String(id)), play.game.count(StringName(String(id))),
			" ★" if g.favourites.has(String(id)) else ""])
	return ", ".join(parts) if not parts.is_empty() else tr("nothing in season")


func _clock(t: int) -> String:
	var h: float = MarketRules.hour_of(t)
	return "%02d:%02d" % [int(h) % 24, int(round((h - floor(h)) * 60.0)) % 60]


func _dusk_notice(g: GiantData, plan: Dictionary) -> void:
	play.notify("giant", tr("%s may come tonight between %s and %s (%s). It loves: %s.") % [tr(g.display_name),
		_clock(int(plan.from)), _clock(int(plan.to)), tr(String(GiantRules.STRENGTHS[int(plan.strength)])), _liked_words(g)])


func _near_notice(g: GiantData) -> void:
	play.notify("giant", tr("%s is coming soon! Have its favourite goods ready: %s.") % [tr(g.display_name), _liked_words(g)],
		func() -> void: play.open_storehouse())
	play._sound(&"bell")


## It arrives: the visit starts (giant_come), it walks in from the edge toward the market's middle.
func _arrive(market: MarketBase, g: GiantData) -> void:
	_busy = true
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
	_centre = _middle(market)
	_edge = _far_edge(market, _centre)
	var c := MarketCharacter.new()
	c.name = "Giant_%s" % g.id
	c.model_scene = cast.model
	c.colour_texture = cast.colour_texture
	c.model_scale = SIZE
	c.lighting = market.lighting
	c.walk_speed = cast.walk_speed_m_s * sqrt(SIZE)
	c.pace = MarketCharacter.WALK_PACE * g.pace
	c.pause_seconds = 0.0
	c.still_face = cast.still_face
	c.shadow_size = 0.42 * cast.height_m * SIZE
	c.position = _edge
	market.add_child(c)
	if not cast.effects.is_empty():
		c.add_child(SpiritEffects.from_data(cast))
	c.add_child(ThiefRules.event_plate(g.display_name, Color(0.5, 0.33, 0.56), "", cast.height_m * SIZE))
	giant = c
	_walk_to(_centre)
	phase = Phase.WALK
	_at_centre_since = -1.0
	_show_bar()
	play.notify("giant", tr("%s is coming! Customers are running away!") % tr(g.display_name), func() -> void: _look())
	play._sound(&"knock")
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
		if d > far and d < 45.0:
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


func _look() -> void:
	var m := _market()
	if giant != null and is_instance_valid(giant) and m != null and play.places.current == &"market":
		m.camera.target_position = Vector3(giant.global_position.x, m.camera.target_position.y, giant.global_position.z)


func _animate(_delta: float) -> void:
	if giant == null or not is_instance_valid(giant):
		return
	match phase:
		Phase.WALK:
			if _arrived(_centre):
				giant.walk(PackedVector3Array())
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
	bar.call(&"set_giant", tr(data.display_name), tr(String(GiantRules.STRENGTHS[int(plan.get("strength", 1))])),
		CustomerBook.portrait(StringName(String(data.character))))
	bar.connect(&"picked", func(_id: String) -> void: _refresh_bar())
	bar.connect(&"feed_pressed", _feed_all)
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
	bar.call(&"set_meter", _meter, float(play.game.giant.get("need", 1.0)))


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or giant == null or bar == null:
		return
	if phase != Phase.WALK and phase != Phase.CENTRE:
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	var at: Vector3 = giant.global_position + Vector3(0, cast.height_m * SIZE * 0.5, 0)
	if cam.is_position_behind(at) or cam.unproject_position(at).distance_to(mb.position) > HIT_PIXELS:
		return
	get_viewport().set_input_as_handled()
	var id: String = String(bar.call(&"selected"))
	if id.is_empty() or _left(id) <= 0:
		play.hud.toast(tr("Pick one of its favourite goods below first."))
		return
	_throw(id)


## One thrown: it flies in an arc, it catches and eats it, pushed back a step; the meter fills (the storehouse is
## settled at the visit's end, in one batch).
func _throw(id: String) -> void:
	_thrown[id] = int(_thrown.get(id, 0)) + 1
	_meter += GiantRules.fill_of(data, id)
	_fly(id)
	giant.play_action(&"catch_eat")
	var back: Vector3 = (giant.position - _centre)
	back.y = 0.0
	if back.length() < 0.1:
		back = (_edge - _centre)
	giant.position += back.normalized() * PUSH_BACK * (0.5 if phase == Phase.CENTRE else 1.0)
	if phase == Phase.CENTRE:
		_at_centre_since = _time  # (pushed off the middle: its patience starts again)
		phase = Phase.WALK
		_walk_to(_centre)
	play._sound(&"pop")
	_refresh_bar()
	if _meter >= float(play.game.giant.get("need", INF)):
		await _end("full")


## Feed: favourites first, then the rest, until its meter is full (or nothing is left).
func _feed_all() -> void:
	if giant == null or (phase != Phase.WALK and phase != Phase.CENTRE):
		return
	var need: float = float(play.game.giant.get("need", INF))
	var order: Array = GiantRules.liked_now(play.game, data).keys()
	order.sort_custom(func(a: Variant, b: Variant) -> bool:
		return GiantRules.fill_of(data, String(a)) > GiantRules.fill_of(data, String(b)))
	for id: Variant in order:
		while _meter < need and _left(String(id)) > 0:
			_thrown[String(id)] = int(_thrown.get(String(id), 0)) + 1
			_meter += GiantRules.fill_of(data, String(id))
	_fly(String(order[0]) if not order.is_empty() else "rice")
	giant.play_action(&"catch_eat")
	_refresh_bar()
	if _meter >= need:
		await _end("full")
	else:
		play.hud.toast(tr("Not enough of its favourite goods: it is still hungry."))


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
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"giant_end", {"items": _thrown.duplicate(), "how": how}))
	_busy = false
	if not r.accepted:
		if how != "left":  # (refused: let it go rather than leave it standing)
			await Backend.submit(BackendRequest.new(&"giant_end", {"items": {}, "how": "left"}))
		_leave()
		return
	var g_name: String = tr(data.display_name) if data != null else ""
	match how:
		"full":
			phase = Phase.HAPPY
			giant.walk(PackedVector3Array())
			giant.play_action(&"eat")
			play._sound(&"fanfare")
			_reward_pack(r.data.get("got", []), g_name)
			await get_tree().create_timer(2.5).timeout
			if giant != null and is_instance_valid(giant):
				giant.play_action(&"wave")
			await get_tree().create_timer(1.5).timeout
			play.notify("giant", tr("%s ate its fill and goes home happy.") % g_name)
		"rampage":
			var n: int = 0
			for store: Variant in (r.data.get("lost", {}) as Dictionary):
				for k: Variant in (r.data.lost[store] as Dictionary):
					n += int(r.data.lost[store][k])
			play.notify("giant", tr("%s grew tired of waiting and knocked the stalls about: %d goods lost.") % [g_name, n])
			play._sound(&"knock")
	_leave()


func _leave() -> void:
	if bar != null and is_instance_valid(bar):
		bar.queue_free()
	bar = null
	if giant == null or not is_instance_valid(giant):
		_clear()
		return
	giant.stop_action()
	phase = Phase.LEAVING
	_walk_to(_edge)


func _clear() -> void:
	if giant != null and is_instance_valid(giant):
		var g := giant
		var tw := g.create_tween()  # (it fades away as it goes)
		tw.tween_property(g, "scale", Vector3.ONE * 0.01, 0.8)
		tw.tween_callback(g.queue_free)
	giant = null
	phase = Phase.NONE
	if bar != null and is_instance_valid(bar):
		bar.queue_free()
	bar = null


## The reward in the reward pack's card (its money, its goods).
func _reward_pack(got: Array, g_name: String) -> void:
	var card := PackCard.new()
	card.pack = "grand" if int(GiantRules.tonight(play.game).get("strength", 1)) == 2 else "fine"
	card.subtitle = tr("%s is full and happy") % g_name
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
	play._show_overlay(card, card.closed, true)
