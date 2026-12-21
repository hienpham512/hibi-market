class_name EventTest
extends Node
## D1115 (the owner: "set up a dev mode I can release the new models to test"): a developer panel in the running game
## (debug builds only, never in a release export) that releases the market events' characters (docs/events.md,
## data/characters/e*.tres) into the place on screen, where the camera looks: walking about or standing, each at its
## game size (giants ×2, D1116), and plays any of their clips. F8 opens and closes it. Nothing here touches the save:
## the characters are only shown, and go when the place is left or with "Remove all".
## Not translated (a developer tool, like the developer place menu).

const GROUPS: String = "e"  # (CastTest.load_cast: the market events' cast)
## D1116 (the owner: "giants will be ×2, others ×1"): each released at its role's size
const GIANT_SIZE: float = 2.0
const GIANT_PLATE: Color = Color(0.5, 0.33, 0.56)  # (D1123: the giants' plates, a soft purple)
const WANDER_RADIUS: float = 3.5

var play: GamePlay
var _layer: CanvasLayer
var _panel: PanelContainer
var _cast: Array[CastCharacterData] = []
var _chosen: int = 0
var _wander: bool = true
var _released: Array[MarketCharacter] = []
var _list: VBoxContainer
var _clips: HFlowContainer
var _strength: OptionButton
var _status: Label


func _ready() -> void:
	if not OS.is_debug_build():  # (never in a release build)
		queue_free()
		return
	_layer = CanvasLayer.new()
	_layer.layer = 26
	add_child(_layer)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override(&"panel", UiStyle.window_frame())
	_panel.anchor_left = 0.0
	_panel.offset_left = 12
	_panel.offset_top = 80
	_panel.custom_minimum_size = Vector2(300, 0)
	_panel.visible = false
	_layer.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	_panel.add_child(box)
	box.add_child(UiStyle.title("Event characters (dev)", 13))
	# D1121 (the owner released a thief and nothing happened: Release only shows a character): the events first
	box.add_child(UiStyle.label("Market events: send a thief now (to a stocked stall)", 9, UiStyle.MUTED))
	var thieves := HFlowContainer.new()
	thieves.add_theme_constant_override(&"h_separation", 3)
	for t: Variant in ThiefRules.kinds().values():
		var td := t as ThiefData
		thieves.add_child(_button(td.display_name, func() -> void: _send_thief(String(td.id))))
	box.add_child(thieves)
	box.add_child(_button("Send tonight's giant now", _send_giant))  # (D1126)
	var giants_row := HFlowContainer.new()  # (D1130: any giant now, whatever the season and weather)
	var ids: Array = GiantRules.giants().keys()
	ids.sort()
	for id: Variant in ids:
		var gid := String(id)
		giants_row.add_child(_button(GiantRules.giant_of(gid).display_name, func() -> void: _send_giant(gid)))
	box.add_child(giants_row)
	# D1141 (the request's Debug: "each giant at each strength, skip to tonight's arrival window, add liked items")
	var giant_tools := HFlowContainer.new()
	giant_tools.add_theme_constant_override(&"h_separation", 3)
	_strength = OptionButton.new()
	for word: String in ["Tonight's strength", "Calm", "Normal", "Strong"]:
		_strength.add_item(word)
	_strength.focus_mode = Control.FOCUS_NONE
	giant_tools.add_child(_strength)
	giant_tools.add_child(_button("Skip to tonight's window", _skip_to_window))
	giant_tools.add_child(_button("+ its liked goods", _giant_goods))
	giant_tools.add_child(_button("Its time is up now", func() -> void: _say(await giant_time_up())))
	giant_tools.add_child(_button("Market touches on/off", func() -> void:  # (D1311: all four, look only)
		MarketTouches.debug_all = not MarketTouches.debug_all
		_say("Market touches: all shown (look only)." if MarketTouches.debug_all else "Market touches: as the game has them.")))
	giant_tools.add_child(_button("Lantern Festival now", _festival_now))  # (D1310: its scene, 10 minutes)
	box.add_child(giant_tools)
	var guards := HBoxContainer.new()
	guards.add_child(_button("Add a test guard (free)", func() -> void: _add_guard("e02_guard_b")))
	guards.add_child(_button("+ Gonzaemon", func() -> void: _add_guard("e01_guard_a")))
	box.add_child(guards)
	box.add_child(UiStyle.label("Look only: Release shows a character where the camera looks (no event). F8 hides this.", 9, UiStyle.MUTED))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(280, 220)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var walk_sw := CheckButton.new()
	walk_sw.text = "Walk about (off: stand still)"
	walk_sw.button_pressed = _wander
	walk_sw.focus_mode = Control.FOCUS_NONE
	walk_sw.toggled.connect(func(on: bool) -> void:
		_wander = on
		for c: MarketCharacter in _released:
			if is_instance_valid(c):
				_set_walking(c, on))
	box.add_child(walk_sw)
	var row := HBoxContainer.new()
	row.add_child(_button("Release (look only)", _release))
	row.add_child(_button("Remove all", _remove_all))
	box.add_child(row)
	box.add_child(UiStyle.label("Clips of the last released", 9, UiStyle.MUTED))
	_clips = HFlowContainer.new()
	_clips.add_theme_constant_override(&"h_separation", 3)
	_clips.add_theme_constant_override(&"v_separation", 3)
	box.add_child(_clips)
	_status = UiStyle.label("", 9, UiStyle.MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F8:
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	_panel.visible = not _panel.visible
	if _panel.visible and _cast.is_empty():
		_cast = CastTest.load_cast(GROUPS)
	_refresh()


func _button(text: String, on_press: Callable) -> Button:
	var b: Button = UiStyle.button(text, 9)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b


func _refresh() -> void:
	for c: Node in _list.get_children():
		c.queue_free()
	for i: int in _cast.size():
		var data: CastCharacterData = _cast[i]
		var b: Button = _button("%s  ·  %s  ×%d  (%s)" % [data.display_name, data.role, int(size_of(data)), data.id], func() -> void:
			_chosen = i
			_refresh())
		b.toggle_mode = true
		b.button_pressed = i == _chosen
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_list.add_child(b)
	_released = _released.filter(func(c: MarketCharacter) -> bool: return is_instance_valid(c))
	_status.text = "%d released in this place." % _released.size()


## The chosen character, where the camera looks, at its game size (size_of); walking about there or standing.
func _release() -> void:
	var place: PlaceBase = play.place() if play != null else null
	if place == null or _cast.is_empty() or place.camera == null:
		_status.text = "No place on screen."
		return
	var data: CastCharacterData = _cast[clampi(_chosen, 0, _cast.size() - 1)]
	var size: float = size_of(data)
	var at: Vector3 = place.camera.target_position
	at += Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
	var c := MarketCharacter.new()
	c.name = "EventTest_%s" % data.id
	c.model_scene = data.model
	c.colour_texture = data.colour_texture
	c.model_scale = size
	c.lighting = place.lighting
	c.walk_speed = data.walk_speed_m_s * maxf(1.0, sqrt(size))  # (a big one strides further)
	c.still_face = data.still_face
	if not data.special_face.is_empty():
		c.special_face = MarketCharacter.FaceExpression.get(String(data.special_face), MarketCharacter.FaceExpression.HAPPY)
	c.shadow_size = 0.42 * data.height_m * size
	if data.effects.has("float"):
		c.float_height = data.float_height_m
	if String(data.id) == "e12_bakekujira":  # (the ghost whale swims in the air)
		c.float_height = 1.6 * size
	c.position = at
	place.add_child(c)
	var fx := SpiritEffects.from_data(data)
	if fx != null:
		c.add_child(fx)
	var plate_colour: Color = ThiefRules.GUARD_PLATE if data.role == "Guard" else (GIANT_PLATE if data.role == "Giant" else ThiefRules.THIEF_PLATE)
	c.add_child(ThiefRules.event_plate(data.display_name, plate_colour, "", data.height_m * size))  # (D1123: highlighted, as in the game)
	_set_walking(c, _wander)
	_released.append(c)
	_show_clips(c)
	_refresh()


## Its size in the game: a giant twice its built size, everyone else as built (D1116).
static func size_of(data: CastCharacterData) -> float:
	return GIANT_SIZE if data.role == "Giant" else 1.0


func _set_walking(c: MarketCharacter, on: bool) -> void:
	if not on:
		c.walk(PackedVector3Array())
		return
	c.stop_action()
	var home: Vector3 = c.position
	var pts := PackedVector3Array()
	for i: int in 5:
		var a: float = TAU * float(i) / 5.0 + randf_range(-0.3, 0.3)
		pts.append(home + Vector3(cos(a), 0.0, sin(a)) * WANDER_RADIUS * randf_range(0.5, 1.0))
	c.walk(pts, true)


## A button for each of its clips: it stands and plays it (walk is played walking, "run" is the walk faster).
func _show_clips(c: MarketCharacter) -> void:
	for b: Node in _clips.get_children():
		b.queue_free()
	await get_tree().process_frame  # (its model and AnimationPlayer are made in its _ready)
	if not is_instance_valid(c) or c.player == null:
		return
	var names: Array = Array(c.player.get_animation_list()).filter(func(n: Variant) -> bool:
		return String(n) != "RESET" and not String(n).begins_with("_"))
	names.sort()
	for n: Variant in names:
		var clip := StringName(n)
		_clips.add_child(_button(String(clip), func() -> void:
			if not is_instance_valid(c):
				return
			if clip == &"walk":
				c.pace = MarketCharacter.WALK_PACE
				_set_walking(c, true)
				return
			c.walk(PackedVector3Array())
			c.play_action(clip)))
	_clips.add_child(_button("run", func() -> void:
		if is_instance_valid(c):
			c.pace = MarketCharacter.WALK_PACE * 2.2
			_set_walking(c, true)))
	_clips.add_child(_button("stop", func() -> void:
		if is_instance_valid(c):
			c.pace = MarketCharacter.WALK_PACE
			c.walk(PackedVector3Array())
			c.stop_action()))


## D1117: a thief of this kind comes now (ThiefEvent.send_now; debug builds).
func _send_thief(kind_id: String) -> void:
	var ev: Node = play.get_node_or_null(^"ThiefEvent") if play != null else null
	if ev == null:
		_status.text = "No thief event in this game."
		return
	_status.text = String(await ev.call(&"send_now", kind_id))


## D1126: tonight's giant comes now (its window opened at once; at the market). D1130: or the one named, at any level.
func _send_giant(which: String = "") -> void:
	var strength: int = _strength.selected - 1 if _strength != null and _strength.selected > 0 else -1
	_say(await release_giant(which, strength))


func _say(text: String) -> void:
	if _status != null and is_instance_valid(_status):
		_status.text = text


## D1143 (the owner: "an option in dev mode to release the giant to test"): a giant comes now, at the market, at any
## Town level (debug builds): `which` "" tonight's, else that giant; `strength` -1 tonight's, else 0 calm, 1 normal,
## 2 strong. The F8 panel and Settings › Developer both use it. Returns what happened, in words.
func release_giant(which: String = "", strength: int = -1) -> String:
	var game: GameState = play.game
	if play.places.current != &"market":
		play.places.switch_to(&"market")
	if not game.giant.is_empty():
		return "A giant is here already."
	var ev: Node = play.get_node_or_null(^"GiantEvent")
	if ev != null:
		ev.set(&"test_any_level", true)  # (D1130: the test panel brings a giant at any Town level)
	if GiantRules.tonight(game).is_empty():
		await Backend.submit(BackendRequest.new(&"giant_plan", {}))
	if GiantRules.tonight(game).is_empty():  # (below Town level 8 the rules plan nothing: a test plan, debug only)
		game.giant_night = {"day": MarketRules.game_day(game.now()), "giant": "daidarabotchi", "from": game.now(),
			"to": game.now() + 600, "strength": 1}
	var plan: Dictionary = GiantRules.tonight(game)
	if not which.is_empty():
		plan["giant"] = which
	if strength >= 0:
		plan["strength"] = strength
	plan["from"] = game.now()
	plan["to"] = game.now() + 600
	plan.erase("came")
	return "%s comes now (%s)." % [String(plan.giant), String(GiantRules.STRENGTH_WORDS[int(plan.strength)])]


## D1143: the visiting giant's time is up now.
func giant_time_up() -> String:
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"giant_debug_time_up", {}))
	return "Its time is up." if r.accepted else "No giant here now."


## D1141: tonight's window moved to now, as it is (its giant, its strength): the arrival as the game makes it.
func _skip_to_window() -> void:
	var game: GameState = play.game
	if GiantRules.tonight(game).is_empty():
		await Backend.submit(BackendRequest.new(&"giant_plan", {}))
	var plan: Dictionary = GiantRules.tonight(game)
	if plan.is_empty():
		_say("No plan tonight (Town level %d)." % ThiefRules.config().giant_level)
		return
	var length: int = int(plan.to) - int(plan.from)
	plan["from"] = game.now()
	plan["to"] = game.now() + length
	plan.erase("came")
	_say("Tonight's window is now: %s, at the market." % String(plan.giant))


## D1141: 20 of each good tonight's (or the visiting) giant likes, into the storehouse (a debug request).
func _giant_goods() -> void:
	_say(await giant_goods())


func giant_goods() -> String:
	var game: GameState = play.game
	var id: String = String(game.giant.get("giant", GiantRules.tonight(game).get("giant", "daidarabotchi")))
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"giant_debug_items", {"giant": id}))
	return ("Added for %s: %s" % [id, ", ".join((r.data.items as Dictionary).keys())]) if r.accepted else "Could not add goods."


## D1121: a guard hired at no cost (debug builds), on duty at once.
func _add_guard(who: String) -> void:
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"thief_debug_guard", {"who": who}))
	_status.text = ("Guard added: %s. Guards: %d" % [r.data.get("who", who), ThiefRules.guards(play.game).size()]) if r.accepted \
		else ("Every guard post is full (%d each)." % ThiefRules.config().guards_per_post if r.error == &"too_many_guards" else "Could not add a guard.")


func _remove_all() -> void:
	for c: MarketCharacter in _released:
		if is_instance_valid(c):
			c.queue_free()
	_released.clear()
	for b: Node in _clips.get_children():
		b.queue_free()
	_refresh()


## D1310: the Lantern Festival's scene now, for 10 minutes (refused while a giant is here).
func _festival_now() -> void:
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"giant_debug_festival", {}))
	_say("The Lantern Festival is on (10 min): go to the market." if r.accepted else "Not while a giant is here.")
