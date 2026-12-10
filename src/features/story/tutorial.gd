class_name Tutorial
extends Node
## The tutorial (game-flow.md v3 section 0.4): Village head Kuroda guides the first steps from a small bubble with his
## portrait and a few words; a glowing ring shows the button or the place to use; each step ends when it is really
## done (polled), never by reading. Crops and workshops finish in seconds while it runs (GameState.tutorial_active).
## Steps (game-flow v4 section 0, D102): grow daikon at Grandmother's farm · make mochi · go to the market · build the
## vegetable stall · stock it · the market is open (v5: always) · serve the first in line · look closer (the stall's sales, its front view)
## · Grandma Fumi's special request (mochi; a level up and a first decoration as a gift) · End market and the report ·
## back at the farm. Its order is a real one (take, patience ring, deliver) with a long time. If the market is ended
## before the special request, the tutorial asks to open it again.

signal finished

const STEPS: Array[String] = [
	"Welcome to Grandmother's farm! First, grow something: plant daikon in a field, then harvest it. (Today it grows in seconds.)",  # i18n
	"Now a good: put rice in the sweets kitchen and collect the mochi.",  # i18n
	"Your goods wait in the storehouse. Now go to the market.",  # i18n
	"The market is empty. Open Build and place the vegetable stall by the old road at the gate.",  # i18n
	"Stock it: click the stall and put your daikon on its shelves. The prices are already suggested.",  # i18n
	"Ready! The market is open day and night: customers come, queue and buy.",  # i18n
	"Customers line up at your stall, and it sells by itself. Watch your first sale!",  # i18n
	"Look closer: click your stall to see its sales, then try Front view to watch it from the street.",  # i18n
	"A special request: Grandma Fumi wants mochi. Click her, Take it, then deliver it from Orders.",  # i18n
	"Each day ends at midnight by itself: tap the day sign at the bottom left for its report. Now head back to the farm.",  # i18n
	"Grow and make goods on the farm, and fill your stalls whenever you like: the market never closes. It's yours now!",  # i18n
]

var places: Places
var play: GamePlay
var game: GameState
var step: int = 0
var _panel: UiPanel
var _text: Label
var _count: Label
var _ring: Control
var _marker: Sprite3D
var _poll: float = 0.0
var _opened: Dictionary = {}
var _next: Button


func _ready() -> void:
	step = maxi(game.tutorial_step, 0)
	game.tutorial_active = true
	play.request_opened.connect(func(who: String) -> void: _opened[who] = true)
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_panel = UiPanel.make(&"small", Vector4(14, 10, 16, 12))
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.offset_top = 100
	layer.add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	_panel.add_child(row)
	var face := TextureRect.new()
	face.texture = load("res://assets/textures/portraits/x01_kuroda.png") as Texture2D
	face.custom_minimum_size = Vector2(56, 56)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(face)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 4)
	row.add_child(col)
	_text = UiStyle.label("", 11)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(380, 0)
	col.add_child(_text)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override(&"separation", 10)
	col.add_child(foot)
	_count = UiStyle.label("", 9, UiStyle.MUTED)
	_count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_count)
	_next = UiStyle.night_button(tr("Start playing"), 10)
	_next.visible = false
	_next.pressed.connect(_end)
	foot.add_child(_next)
	var skip := Button.new()
	skip.text = tr("Skip the tutorial")
	skip.flat = true
	skip.add_theme_font_size_override(&"font_size", UiStyle.text_size(9))
	skip.add_theme_color_override(&"font_color", Color(UiPanel.TEXT, 0.6))
	skip.pressed.connect(_end)
	foot.add_child(skip)
	_ring = _make_ring()
	layer.add_child(_ring)
	_show()


static func _make_ring() -> Control:
	var ring := Panel.new()
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = Color("ffd27a")
	box.set_border_width_all(3)
	box.set_corner_radius_all(40)
	box.shadow_color = Color(1.0, 0.75, 0.3, 0.6)
	box.shadow_size = 12
	box.anti_aliasing = true
	ring.add_theme_stylebox_override(&"panel", box)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.visible = false
	return ring


func _show() -> void:
	game.tutorial_step = step
	_text.text = tr(STEPS[step])
	_count.text = "%d / %d" % [step + 1, STEPS.size()]
	_next.visible = step == STEPS.size() - 1
	match step:
		8:
			_ask_for("c04_fumi", "mochi", 1)
		9:
			_records_at = game.records.size()


## The tutorial's order: a real one (take it, its ring, deliver), with ten minutes to do it.
const ORDER_SECONDS: float = 600.0
var _orders: Dictionary = {}  # who -> {item: count}
var _records_at: int = -1


func _ask_for(who: String, item: String, count: int) -> void:
	if not game.residents.has(who):
		game.residents.append(who)
	_orders[who] = {item: count}
	_offer(who)


## The customer carries the order (again, if they walked off before it was taken).
func _offer(who: String) -> void:
	if not _orders.has(who) or game.offers.has(who) or _taken(who) or int(game.hearts.get(who, 0)) > 0:
		return
	var profile: CustomerProfile = play._profile(who)
	game.offers[who] = OrderRules.priced(game, profile, _orders[who], ORDER_SECONDS)


func _taken(who: String) -> bool:
	for o: Variant in game.taken:
		if String((o as Dictionary).who) == who:
			return true
	return false


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = 0.3
		if _done():
			step += 1
			play._sound(&"chime")
			if step >= STEPS.size():
				_end()
				return
			_show()
		_keep_customer()
	_point()


## Is the current step really done?
func _done() -> bool:
	if step >= 6 and step <= 8 and game.market_open_at <= 0:  # (the market was ended early: open it again first)
		step = 5
		_show()
		return false
	match step:
		0:
			return game.count(&"daikon") >= 3
		1:
			return game.count(&"mochi") >= 1
		2:
			return places.current == &"market"
		3:
			for p: Variant in game.market_pieces:
				if String(p.id) == "vegetable_stall" and not bool(p.get("bp", false)):
					return true
		4:
			return _stall() != null and game.stock_total(_stall().id) > 0
		5:
			return game.market_open_at > 0
		6:
			return DayRecord.total(game.today.get("sold", {})) >= 1
		7:
			return (play.front != null and is_instance_valid(play.front)) or (play._window != null and is_instance_valid(play._window) \
				and play._window.tabs.size() == GamePlay.STALL_TABS.size())
		8:
			if not _taken("c04_fumi") and int(game.hearts.get("c04_fumi", 0)) > 0:
				if game.level < 2:
					game.add_xp(GameState.xp_for(game.level))  # (the first level up: its card shows what opens next)
				game.build_inventory["decor_lantern_post"] = int(game.build_inventory.get("decor_lantern_post", 0)) + 1
				play.hud.toast(tr("A gift from Kuroda: a street lantern to place (Build, Decorations)."))
				return true
		9:  # (D236: the market never closes; the day's report is on the day sign: back to the farm to go on)
			return places.current == &"farm"
	return false


## The player's vegetable stall in the market (null before it is built).
func _stall() -> BuildingSlot:
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.layout == null:
		return null
	for b: BuildingSlot in market.layout.buildings:
		if b.in_menu:
			return b
	return null


## The customer the step is about stays in town (comes back if they wandered off).
func _keep_customer() -> void:
	for asked: Variant in _orders:
		_offer(String(asked))
	var who: String = "c04_fumi" if step == 8 and not _taken("c04_fumi") else ""
	var market := places.places.get(&"market") as MarketBase
	if who.is_empty() or market == null or market.visitors == null or places.current != &"market":
		return
	if not market.present_ids.has(StringName(who)) and not market.layout.buildings.is_empty():
		for pr: CustomerProfile in market.visitors.profiles:
			if String(pr.id) == who:
				market.visitors.spawn(pr)


## The glowing ring on what to use now (a button), or a bouncing marker over the place (a field, a workshop, a person).
func _point() -> void:
	var target: Control = null
	var world: Node3D = null
	var hud: GameHud = play.hud
	match step:
		0, 1:
			if places.current != &"farm":
				target = _switch_button(&"farm")
			elif step == 0:
				world = _first_field()
			else:
				var farm := places.places.get(&"farm") as FarmBase
				world = farm.building_nodes.get(&"sweets_kitchen") as Node3D if farm != null else null
		2:
			target = _switch_button(&"market")
		3:
			if places.current != &"market":
				target = _switch_button(&"market")
			elif play.builder == null or not play.builder.active:
				target = hud._dock.get("build") as Control
		4, 7:
			var market := places.places.get(&"market") as MarketBase
			if places.current != &"market":
				target = _switch_button(&"market")
			elif _stall() != null and market != null:
				world = market.building_nodes.get(_stall().id) as Node3D
		5, 9:
			target = hud.market_button()
		6:
			var market := places.places.get(&"market") as MarketBase
			if places.current != &"market":
				target = _switch_button(&"market")
			elif market != null and market.visitors != null and _stall() != null:
				var line: Array = market.visitors.queues.get(String(_stall().id), [])
				world = line[0] as Node3D if not line.is_empty() and is_instance_valid(line[0]) else null
		8:
			var market := places.places.get(&"market") as MarketBase
			if places.current != &"market":
				target = _switch_button(&"market")
			elif _taken("c04_fumi"):
				target = hud._dock.get("orders") as Control  # (deliver from the orders)
			else:
				world = market.present_ids.get(&"c04_fumi") as Node3D if market != null else null
				if world == null or not is_instance_valid(world):
					target = hud._dock.get("orders") as Control
					world = null
	_ring.visible = target != null and is_instance_valid(target) and target.is_visible_in_tree()
	if _ring.visible:
		var r: Rect2 = target.get_global_rect().grow(8.0)
		_ring.position = r.position
		_ring.size = r.size
		_ring.modulate.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() / 220.0)
	_place_marker(world)


func _switch_button(place: StringName) -> Control:
	return places.switch_ui._buttons.get(place) as Control


func _first_field() -> Node3D:
	var farm := places.places.get(&"farm") as FarmBase
	if farm == null or places.current != &"farm":
		return null
	for i: int in farm.layout.pieces.size():
		if farm.layout.pieces[i].kind == PlacePiece.Kind.FIELD and i < farm.piece_nodes.size():
			return farm.piece_nodes[i]
	return null


func _place_marker(world: Node3D) -> void:
	if world == null or not is_instance_valid(world) or not world.is_inside_tree():
		if _marker != null and is_instance_valid(_marker):
			_marker.visible = false
		return
	if _marker == null or not is_instance_valid(_marker) or _marker.get_parent() != world.get_parent():
		if _marker != null and is_instance_valid(_marker):
			_marker.queue_free()
		_marker = Sprite3D.new()
		_marker.texture = Icons.line_texture("star")
		_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_marker.fixed_size = true
		_marker.pixel_size = 0.0005
		_marker.no_depth_test = true
		_marker.modulate = Color("ffd27a")
		world.get_parent().add_child(_marker)
	_marker.visible = true
	_marker.global_position = world.global_position + Vector3(0, 3.2 + 0.25 * absf(sin(Time.get_ticks_msec() / 260.0)), 0)


func _end() -> void:
	game.tutorial_active = false
	game.tutorial_step = -1
	if _marker != null and is_instance_valid(_marker):
		_marker.queue_free()
	finished.emit()
	queue_free()
