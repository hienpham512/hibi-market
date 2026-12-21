class_name Coach
extends Node
## D962 (the owner: "the first time the player enters, the game asks them to move the camera, with instructions; then
## chapter 1; in chapter 2 a suggestion of exactly where to click: Build, where to place, buy the vegetable stall, place
## it, Done, click the stall, Fill shelf, then the home, the sweets stall; every first action in the game with a
## suggestion and a pointer"): a coach that watches what is on the screen and points at the one next thing to do, with a
## line saying it, until the goal is done; for every goal of a kind the player has not done before (the chapters' first
## times). The camera's lesson first, on a new game. A view only: it never clicks for the player; "Hide tips" stops it.

const TICK: float = 0.25
## A market goal's piece to buy and place (the cheapest of its kind, the one the shop shows first).
const PIECE_FOR: Dictionary = {"build_vegetable_store": "vegetable_stall", "build_sweets_store": "sweets_stall",
	"build_home": "townhouse"}

var play: GamePlay
var _t: float = 0.0
var _layer: CanvasLayer  # (its own, over every window and pop-up: the bubble and the pointer always seen)
var _bubble: PanelContainer
var _line: Label
var _pointer: HintPointer
var _world_at: Node3D
var _world_since: float = 0.0
var _camera: Dictionary = {}  # the lesson's start: {pos, zoom, turn, moved, zoomed, turned}
var _last_text: String = ""
var _card_wanted: bool = false
var _show_line: bool = false  # (D965: a line shown after the lesson too: stop placing, the last one)  # (D963: the step is on the chapter card itself (Claim): the card stays)


func game() -> GameState:
	return play.game


func _ready() -> void:
	_bubble = UiPanel.make(&"tag", Vector4(14, 8, 10, 8))
	_bubble.anchor_left = 0.5
	_bubble.anchor_right = 0.5
	_bubble.anchor_top = 0.0
	_bubble.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bubble.offset_top = 112.0
	_bubble.mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	_bubble.add_child(row)
	var pic: TextureRect = Icons.line("star", 22.0, &"active")
	row.add_child(pic)
	_line = UiStyle.label("", 11, Color("ffe6b0"))
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(320, 0)
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_line)
	var hide_b: Button = UiStyle.button(tr("Hide tips"), 9)
	hide_b.focus_mode = Control.FOCUS_NONE
	hide_b.pressed.connect(func() -> void:
		if not game().guides_seen.has("coach_off"):
			game().guides_seen.append("coach_off")
		_learned()  # (the ? tip too: nothing comes by itself again)
		_guided = null  # (this guide stops; a new ? starts another)
		_window_hint = false
		_hide())
	row.add_child(hide_b)
	_bubble.visible = false
	_layer = CanvasLayer.new()
	_layer.layer = 70
	add_child(_layer)
	_layer.add_child(_bubble)


func _process(delta: float) -> void:
	_t -= delta
	_world_since += delta
	if _t > 0.0:
		return
	_t = TICK
	if play == null or play.game == null or play.places == null or play.hud == null or not play.hud.visible:
		_hide()
		return
	var menu_open: bool = play.places.title != null or (play.places._menu != null and is_instance_valid(play.places._menu))
	# (D1280, the owner: "after Hide tips on the last one, the ? button doesn't work any more": Hide tips stops the tips that
	# come by themselves; a ? the player presses is still guided)
	var asked: bool = _guided != null or _window_hint
	if (game().guides_seen.has("coach_off") and not asked) or play._story_busy or play._overlay_busy or menu_open:  # (D974: never over the menu)
		_hide()
		return
	if play.places._switching or play.places.place_list != null and is_instance_valid(play.places.place_list) and _guided == null:
		_hide()  # (D969: never over the travelling curtain)
		return
	if not _camera_lesson():
		return
	_coach_goal()


## D974: nothing shown at all (the menu, the curtain, a scene): no line, no pointer.
func _hide() -> void:
	_bubble.visible = false
	if _pointer != null and is_instance_valid(_pointer):
		_pointer.queue_free()
	_pointer = null
	_world_at = null


# --- the camera's lesson (a new game, once) --------------------------------------------------------------------------

## True when the lesson is over (or was never needed).
func _camera_lesson() -> bool:
	# (D963, the owner: "hide the chapter card for the camera's lesson only; when it is done, the chapter on")
	play.hud.coaching = not game().guides_seen.has("camera_lesson")
	if game().guides_seen.has("camera_lesson"):
		return true
	var p: PlaceBase = play.place()
	if p == null or p.camera == null:
		return false
	var cam: MarketCamera = p.camera
	if _camera.is_empty():
		_camera = {"pos": cam.target_position, "zoom": cam.target_zoom, "turn": cam.corner * 1000.0 + cam.yaw_offset,
			"moved": false, "zoomed": false, "turned": false}
	if (cam.target_position as Vector3).distance_to(_camera.pos) > 3.0:
		_camera.moved = true
	if absf(cam.target_zoom - float(_camera.zoom)) > 0.05:
		_camera.zoomed = true
	if absf(cam.corner * 1000.0 + cam.yaw_offset - float(_camera.turn)) > 0.05:
		_camera.turned = true
	if not bool(_camera.moved):
		_say(tr("Welcome! First, the camera: drag with the mouse (or press W A S D) to look around."))
	elif not bool(_camera.zoomed):
		_say(tr("Good! Now zoom: turn the mouse wheel (or pinch on the trackpad)."))
	elif not bool(_camera.turned):
		_say(tr("And turn it: press Q or E (or drag with the right mouse button)."))
	else:
		game().guides_seen.append("camera_lesson")
		game().save_game()
		_say("")
		play.hud.toast(tr("Well done! Now the story begins."))
		play.play_intro()  # (chapter 1, after the lesson)
		return false
	return false


# --- the goals ------------------------------------------------------------------------------------------------------

## D969 (the owner: "no auto move and auto pointer in the first chapters: just one more tip, to click ? on the chapter
## card; then ? shows the right pointer for every chapter and challenge"): after the camera's lesson, one tip points at
## the chapter card's ?, until it is first pressed; from then nothing comes by itself: a ? (the card's, or a task's own)
## guides that one task: its steps pointed out one by one, until it is done, a couple of minutes pass, or a new ? asks.
const GUIDE_SECONDS: float = 120.0
var _guided: GoalData = null
var _guided_until: float = 0.0
var _window_hint: bool = false  # (a challenge's guide window: its first "go" button pointed)


## A chapter goal's ?: its steps pointed out.
func guide(g: GoalData) -> void:
	_learned()
	_guided = g
	_window_hint = false
	_guided_until = Time.get_ticks_msec() / 1000.0 + GUIDE_SECONDS
	_t = 0.0


## A challenge's ?: its guide window is open: its first way there pointed.
func guide_window() -> void:
	_learned()
	_guided = null
	_window_hint = true
	_guided_until = Time.get_ticks_msec() / 1000.0 + GUIDE_SECONDS
	_t = 0.0


func _learned() -> void:
	if not game().guides_seen.has("hint_learned"):
		game().guides_seen.append("hint_learned")


func _coach_goal() -> void:
	_card_wanted = false
	_show_line = false
	if game().chapter > 2 and _guided == null and not _window_hint:  # (D976: after chapter 2, no tips nor pointers)
		_hide()
		return
	if not game().guides_seen.has("hint_learned"):  # (the one tip: the chapter card's ?)
		_show_line = true
		_say(tr("Stuck? Click ? on the chapter card: it shows you where to go, step by step."), play.hud._hint_b)
		return
	# D971 (the owner: "after the ? hint, a hint to click a task to see its details"): a line, once, until a task's
	# details are first opened (any window: the guide's ways there are in it)
	var window_now: bool = play._window != null and is_instance_valid(play._window) and play._window.visible
	if not game().guides_seen.has("details_learned") and window_now:
		game().guides_seen.append("details_learned")
	var now: float = Time.get_ticks_msec() / 1000.0
	if now > _guided_until:
		_guided = null
		_window_hint = false
		_say("", _first_task_row() if not game().guides_seen.has("details_learned") else null)
		return
	if _window_hint:
		var w: CatalogWindow = play._window if play._window != null and is_instance_valid(play._window) and play._window.visible else null
		if w == null:
			_window_hint = false
			_say("")
			return
		_say("", _find_go(w))
		return
	var g: GoalData = _guided
	if g == null or game().goals_done.has(String(g.id)) or game().goal_have(g) >= g.target:
		_guided = null
		_say("")
		return
	# (placed, still in hand: put it down first; nothing in hand: Done: D968)
	var builder: MarketBuilder = play.builder
	if builder != null and builder.active and String(play.places.current) == "market":
		var placed_any: bool = false
		for k: Variant in builder.session.used:
			if int(builder.session.used[k]) > 0:
				placed_any = true
		if placed_any:
			if builder._held_data() != null:
				_show_line = true
				_say(tr("Placed! Right-click or press Esc to stop placing."))
			else:
				_say(tr("Placed! Click Done to finish building."), builder._bar.done_button)
			return
	var kind: String = String(g.kind)
	if PIECE_FOR.has(kind):
		_build_steps(String(PIECE_FOR[kind]))
		return
	if kind == "stock":
		_stock_steps()
		return
	_hint_steps(g)


func _details_line() -> String:
	return tr("Click a task on the chapter card to see its details and where to go.")


func _first_task_row() -> Control:
	if play.hud._goals != null and play.hud._goals.get_child_count() > 0:
		return play.hud._goals.get_child(0) as Control
	return null


## A guide window's first way there (a button ending with its arrow).
static func _find_go(w: CatalogWindow) -> Control:
	for n: Node in w.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and not b.disabled and b.text.strip_edges().ends_with("→"):
			return b
	return null


## Whether the player has never done a goal of this kind before (then it is coached).
func _first_time(g: GoalData) -> bool:
	if game().chapter <= 2:
		return true
	for other: GoalData in play.goals:
		if other.kind == g.kind and other.id != g.id and game().goals_done.has(String(other.id)):
			return false
	return true


## Any other goal: where it is done (the Map first when it is elsewhere), its next step's words, the pointer.
func _hint_steps(g: GoalData) -> void:
	# (D963, the owner's screenshot: a plot's card open and the tip saying to buy seeds: the card's own choice, pointed)
	if play.hud.bubble != null and is_instance_valid(play.hud.bubble) and play.hud.bubble.visible:
		var kind0: String = String(g.kind)
		var words0: String = {"till": tr("Choose Till on the card."), "plant": tr("Choose a seed on the card: it is planted at once."),
			"plant_rice": tr("Choose rice on the card: it is planted at once."), "harvest": tr("Choose Harvest on the card.")}.get(kind0,
			tr("Choose on the card what to do."))
		_say(words0, _first_action(play.hud.bubble))
		return
	var where: String = GoalGuide.where(g)
	if not where.is_empty() and String(play.places.current) != where:
		_travel_to = StringName(where)
		_say(tr("Open the Map (M) and travel to the %s.") % tr(where), _map_target())
		return
	GoalGuide.raw = true  # (the English words, to know which step is the travelling one)
	var english: Array = GoalGuide.steps(g)
	GoalGuide.raw = false
	var steps: Array = GoalGuide.steps(g)
	var line: String = tr(g.text)
	var has_seeds: bool = game().seeds.values().any(func(v: Variant) -> bool: return int(v) > 0)
	for i: int in mini(english.size(), steps.size()):
		var words: String = String(english[i][1])
		if words.begins_with("Press M") or words.contains("travel to"):
			continue  # (already there)
		if String(g.kind) in ["plant", "plant_rice"] and has_seeds and (words.contains("Shop") or words.contains("store")):
			continue  # (seeds already in hand: no shop)
		line = String(steps[i][1])
		break
	var target: Variant = play.hint_target(g)
	if target is String:
		_say(line, play.hud.dock_target(String(target)))
	elif target is Node3D:
		_say(line, null, target as Node3D)
	else:
		_say(line)


## Buying a market piece and placing it: Market → Build → Place… → its shop section → its card → Buy → Owned → its card
## → a spot on the land → Done.
func _build_steps(piece: String) -> void:
	var d: BuildPieceData = MarketGrid.piece_data(StringName(piece))
	if d == null:
		_say("")
		return
	var name_text: String = tr(d.display_name)
	if String(play.places.current) != "market":
		_travel_to = &"market"
		_say(tr("Open the Map (M) and travel to the market."), _map_target())
		return
	var builder: MarketBuilder = play.builder
	var key: String = "piece:" + piece
	var popup: Node = _buy_popup()
	if popup != null:
		_say(tr("Click Buy."), popup.get("_buy") as Control)
		return
	if builder == null or not builder.active:
		_say(tr("Click Build (G) to start building."), play.hud.dock_target("build"))
		return
	var held: BuildPieceData = builder._held_data()
	var placed: bool = int(builder.session.used.get(key, 0)) > 0
	if held != null and String(held.id) == piece and placed:  # (D965: placed, still in hand: put it down first)
		_show_line = true
		_say(tr("Placed! Right-click or press Esc to stop placing."))
		return
	if held != null and String(held.id) == piece:
		_say(tr("Move the mouse over your land and click an open spot to place the %s (R turns it).") % name_text)
		return
	var w: CatalogWindow = play._window if play._window != null and is_instance_valid(play._window) and play._window.visible else null
	if placed and w == null:
		_say(tr("Placed! Click Done to finish building."), builder._bar.done_button)
		return
	if w == null or w.title != tr("Place"):
		_say(tr("Click Place… to open the shop."), builder._bar.place_button)
		return
	var owned: int = builder.session.left(key, int(game().build_inventory.get(piece, 0)))
	if owned > 0:
		if w.tab != 0:
			_say(tr("It's yours: open Owned."), w._tab_buttons[0] if not w._tab_buttons.is_empty() else null)
		else:
			_say(tr("Click the %s to pick it up.") % name_text, _find_card(w, name_text))
		return
	var section: int = -1
	var sections: Array = builder.shop_sections()
	for i: int in sections.size():
		for e: Dictionary in (sections[i][2] as Array):
			if String(e.key) == key:
				section = i + 1
	if section < 0:
		_say(tr(d.display_name))
		return
	if w.tab != section:
		_say(tr("Open %s.") % String(sections[section - 1][1]), w._tab_buttons[section] if section < w._tab_buttons.size() else null)
		return
	_say(tr("Click the %s to buy it.") % name_text, _find_card(w, name_text))


## Filling the vegetable stall: click it, then Fill shelf.
func _stock_steps() -> void:
	if String(play.places.current) != "market":
		_travel_to = &"market"
		_say(tr("Open the Map (M) and travel to the market."), _map_target())
		return
	var w: CatalogWindow = play._window if play._window != null and is_instance_valid(play._window) and play._window.visible else null
	if w != null:
		var fill: Control = _find_button(w, tr("Fill shelf"))
		if fill != null:
			_say(tr("Click Fill shelf: it puts out what your storehouse has."), fill)
			return
	var market := play.places.places.get(&"market") as MarketBase
	var stall: Node3D = null
	if market != null and market.layout != null:
		for slot: BuildingSlot in market.layout.buildings:
			var t: TownBuildingData = game().lot_type(slot.id)
			if t != null and t.kind == TownBuildingData.Kind.SHOP:
				stall = market.building_nodes.get(slot.id) as Node3D
				break
	if play.builder != null and play.builder.active:
		_say(tr("Click Done to finish building first."), play.builder._bar.done_button)
		return
	_say(tr("Click your stall to open it."), null, stall)


# --- showing it -----------------------------------------------------------------------------------------------------

func _say(text: String, at: Control = null, world: Node3D = null) -> void:
	# (D971: the words shown: the lesson's; a line that must be read (stop placing, the ? tip); once ? was pressed, until a
	# task's details are opened: "click a task to see its details"; else none: the pointer alone)
	var shown: String = ""
	if not game().guides_seen.has("camera_lesson") or _show_line:
		shown = text
	elif game().guides_seen.has("hint_learned") and not game().guides_seen.has("details_learned") and game().chapter <= 2:
		shown = _details_line()
	if shown != _last_text:
		_last_text = shown
		_line.text = shown
		_bubble.reset_size()
	_bubble.visible = not shown.is_empty()
	# (D963, the owner: "the tip overlays the chapter card": over an open window or while building, at the very top in
	# the middle, clear of its tabs and filters; else at the top right under the top bar, clear of the chapter card)
	var window_open: bool = play._window != null and is_instance_valid(play._window) and play._window.visible
	var top_middle: bool = window_open or (play.builder != null and play.builder.active)
	_bubble.anchor_left = 0.5 if top_middle else 1.0
	_bubble.anchor_right = _bubble.anchor_left
	_bubble.grow_horizontal = Control.GROW_DIRECTION_BOTH if top_middle else Control.GROW_DIRECTION_BEGIN
	_bubble.offset_top = 8.0 if top_middle else 112.0
	_bubble.offset_bottom = _bubble.offset_top
	_bubble.offset_left = 0.0 if top_middle else -24.0
	_bubble.offset_right = 0.0 if top_middle else -24.0
	if at != null and is_instance_valid(at) and at.is_visible_in_tree():
		if _pointer == null or not is_instance_valid(_pointer):
			_pointer = HintPointer.new()
			_pointer.seconds = 1.0e9
			_layer.add_child(_pointer)
		_pointer.target = at
	elif _pointer != null and is_instance_valid(_pointer):
		_pointer.queue_free()
		_pointer = null
	if world != null and is_instance_valid(world):
		if world != _world_at or _world_since > 5.5:  # (the arrow over it, again before it fades)
			_world_at = world
			_world_since = 0.0
			play._point_world(world)
	else:
		_world_at = null


## The card's first choice that can be pressed (not its ✕).
static func _first_action(card: Control) -> Control:
	for n: Node in card.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and not b.disabled and b.name != "Close":
			return b
	return null


## D965 (the owner's screenshot: chapter 2 at the farm, no pointer: "this should point to the Map and then the
## market"): the Map's button in the dock; once the map is open, the pin of the place to go to.
var _travel_to: StringName = &""


func _map_target() -> Control:
	var map := play.places.place_list as WorldMap if play.places.place_list != null and is_instance_valid(play.places.place_list) else null
	if map != null and not map.is_queued_for_deletion() and map._pins.has(_travel_to):
		return map._pins[_travel_to] as Control
	return play.hud.dock_target("map")


func _buy_popup() -> Node:
	for layer: Node in play.hud.get_children():  # (D969: BuyPopup.ask puts it on a layer of its own under the HUD: not the whole tree)
		if layer is CanvasLayer:
			for n: Node in layer.get_children():
				if n is BuyPopup:
					return n
	return null


static func _find_button(root: Node, text: String) -> Control:
	if root == null:
		return null
	for n: Node in root.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and not b.disabled and (b.text.strip_edges().ends_with(text) or b.tooltip_text.begins_with(text)):
			return b
	return null


## A window's card whose name is `name_text`.
static func _find_card(w: CatalogWindow, name_text: String) -> Control:
	for n: Node in w.find_children("*", "Label", true, false):
		var l := n as Label
		if l.text == name_text and l.is_visible_in_tree():
			var up: Node = l.get_parent()
			while up != null and not up is Button and up != w:
				up = up.get_parent()
			if up is Button:
				return up as Control
	return null
