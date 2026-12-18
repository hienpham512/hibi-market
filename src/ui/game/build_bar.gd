class_name BuildBar
extends Control
## Polish-03 #4–8 (the owner: "same build mode for farm, market and farmhouse, like Hibi Town"): what is on the screen
## while building, the same in every place (and nothing else: the HUD steps aside):
## - bottom left: Place… (the player's own things, and a Shop button); a place may add a few small tools beside it;
## - bottom right: Undo, Redo, Discard, Done (Discard and Done ask first: `ask_done`, `ask_discard`);
## - an ✕ over the thing in hand (it stops placing);
## - over a placed thing that was clicked: its actions (Move, Put back, Sell for half, Destroy), as Hibi Town's pill.
## A view: the place's build mode decides and the rules validate.

signal place_pressed
signal undo_pressed
signal redo_pressed
signal discard_pressed
signal done_pressed
signal drop_pressed               # (the ✕ over the thing in hand)
signal action_pressed(id: String)  # (a pill button: "x", "move", "store", "sell", "destroy", or a place's own)
signal save_pressed                # (polish-04 #13: keep the layout now, stay in build mode)
signal buy_more_pressed            # (polish-04 #14: one more of the thing in hand, paid at once)
signal current_pressed             # (the picture beside Place…: another of the last thing placed in hand)
signal remove_placed(id: String)   # (polish-04 #10: the small ✕ over a thing placed this session)

## The words of the pill's actions (for the translation tool).
## Polish-04 #11: "x" closes the choice (deselects); the others act on the chosen thing.
const ACTIONS: Dictionary = {
	"x": ["close", "Close"], "move": ["move", "Move"], "store": ["store_piece", "Put back"], "sell": ["coin", "Sell (50%)"],
	"destroy": ["close", "Destroy"], "clear": ["cleaning_tool", "Clear (tool)"],
	"size": ["plus", "Size"], "water": ["care_water", "On or under the water"],  # (D570)
}
const _WORDS: Array = ["Close", "Move", "Put back", "Sell (50%)", "Destroy", "Clear (tool)", "Save", "Buy one more", "Take another",  # i18n
	"Size", "On or under the water"]  # i18n
## D570: the sizes' names, smallest to biggest (MarketRules.PIECE_SIZES).
const SIZE_NAMES: Array[String] = ["XS", "S", "M", "L", "XL"]


## D570 (the owner: "each object 3-5 sizes, the player chooses"): the picker of sizes, the current one lit; `picked(size)`.
static func pick_size(current: float, picked: Callable) -> void:
	var options: Array = []
	for i: int in MarketRules.PIECE_SIZES.size():
		options.append(["%s  ·  %d%%" % [SIZE_NAMES[i], roundi(MarketRules.PIECE_SIZES[i] * 100.0)], ""])
	var p := CardPicker.new()
	p.title_text = TranslationServer.translate("Size")
	p.options = options
	p.current = MarketRules.PIECE_SIZES.find(current)
	p.on_pick = func(i: int) -> void: picked.call(MarketRules.PIECE_SIZES[i])
	(Engine.get_main_loop() as SceneTree).root.add_child(p)

var _undo: Button
var _redo: Button
var _x: Button
var _pill: PanelContainer
var _pill_row: HBoxContainer
var _session: BuildSession
var _left_row: HBoxContainer
var _current: HBoxContainer        # (polish-04 #14: the thing in hand, beside Place…, and Buy one more)
var _current_pic: TextureRect
var _current_name: Label
var _buy_more: Button
var _xs: Dictionary = {}           # (polish-04 #10: id -> the small ✕ over a thing placed this session)
var _coins: CoinsTag
var place_button: Button  # (D962: the coach points at them)
var done_button: Button               # (the owner, 12 Dec: the coins left, top left)


## `extras`: [[line icon, tooltip, Callable]], small buttons beside Place… (the farmhouse: turn the view).
static func make(extras: Array = []) -> BuildBar:
	var bar := BuildBar.new()
	bar.name = "BuildBar"
	bar.add_to_group(&"build_ui")
	bar._build(extras)
	return bar


## The owner, 12 Dec: the player's coins top left while building (the HUD steps aside).
func show_coins(game: GameState) -> void:
	if _coins != null:
		return
	var box: UiPanel = UiPanel.make(&"tag", Vector4(14, 6, 14, 6))
	box.name = "CoinsBox"
	box.offset_left = 20
	box.offset_top = 16
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_coins = CoinsTag.make(game, 14)
	box.add_child(_coins)


func coins_tag() -> CoinsTag:
	return _coins


func bind(session: BuildSession) -> void:
	_session = session
	if not session.changed.is_connected(_sync):
		session.changed.connect(_sync)
	_sync()


func _sync() -> void:
	if _session == null or _undo == null:
		return
	_undo.disabled = not _session.can_undo()
	_redo.disabled = not _session.can_redo()
	_undo.modulate.a = 1.0 if not _undo.disabled else 0.45
	_redo.modulate.a = 1.0 if not _redo.disabled else 0.45


## D980 (the owner: "Done and Place should be green and attract the player"): a filled green circle, a cream ring and a
## green glow, breathing gently; brighter on hover, pressed in when clicked.
const GO_GREEN := Color(0.27, 0.62, 0.30)
const GO_LIGHT := Color(0.45, 0.82, 0.42)
const GO_RING := Color(1.0, 0.95, 0.80)


static func go_style(b: Button, size: float) -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(int(size))
		box.anti_aliasing = true
		box.bg_color = GO_GREEN
		box.border_color = Color(GO_RING, 0.9)
		box.set_border_width_all(3)
		box.shadow_color = Color(GO_LIGHT, 0.55)
		box.shadow_size = 10
		match state:
			&"hover":
				box.bg_color = GO_LIGHT
				box.border_color = GO_RING
				box.shadow_color = Color(GO_LIGHT, 0.85)
				box.shadow_size = 16
			&"pressed", &"hover_pressed":
				box.bg_color = GO_GREEN.darkened(0.2)
				box.shadow_size = 5
			&"disabled":
				box.bg_color = Color(0.25, 0.32, 0.26, 0.6)
				box.border_color = Color(1, 1, 1, 0.2)
				box.shadow_size = 0
			&"focus":
				box.draw_center = false
				box.border_width_left = 0
				box.border_width_top = 0
				box.border_width_right = 0
				box.border_width_bottom = 0
				box.shadow_size = 0
		b.add_theme_stylebox_override(state, box)
	for pic: Node in b.get_children():  # (the icon white on the green, never the warm glow: put back after its own hover)
		if pic is TextureRect:
			var tr_pic := pic as TextureRect
			var plain := func() -> void:
				tr_pic.material = null
				tr_pic.modulate = Color(1.0, 1.0, 0.97, 0.5 if b.disabled else 1.0)
			plain.call()
			b.mouse_entered.connect(plain)
			b.mouse_exited.connect(plain)
			b.draw.connect(plain)
	b.ready.connect(func() -> void:
		b.pivot_offset = Vector2(size, size) * 0.5
		var t := b.create_tween().set_loops()
		t.tween_property(b, ^"scale", Vector2.ONE * 1.07, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(b, ^"scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	, CONNECT_ONE_SHOT)


func _build(extras: Array) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left: UiPanel = UiPanel.make(&"tag", Vector4(12, 6, 12, 6))
	left.anchor_top = 1.0
	left.anchor_bottom = 1.0
	left.offset_left = 20
	left.offset_top = -100
	left.offset_bottom = -16
	left.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(left)
	# (D525, the owner: "remove the card background": UiPanel styles itself in its _ready, so it is cleared after that)
	left.ready.connect(func() -> void: left.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new()))
	left.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	_left_row = HBoxContainer.new()
	_left_row.add_theme_constant_override(&"separation", 10)
	left.add_child(_left_row)
	var place: Button = Icons.round_button("build", tr("Place..."), 48.0, &"primary")
	place.name = "Place"
	place_button = place
	go_style(place, 48.0)
	place.pressed.connect(func() -> void: place_pressed.emit())
	_left_row.add_child(Icons.captioned(place, tr("Place..."), 70.0))
	for e: Array in extras:
		var b: Button = Icons.round_button(String(e[0]), tr(String(e[1])), 36.0, &"default")
		b.pressed.connect(e[2] as Callable)
		_left_row.add_child(Icons.captioned(b, tr(String(e[1])).get_slice(" (", 0).get_slice(":", 0), 52.0))
	# polish-04 #14 (the owner: "next to the Place button, show the currently selected item and a Buy one more button")
	_current = HBoxContainer.new()
	_current.name = "Current"
	_current.add_theme_constant_override(&"separation", 8)
	_current.visible = false
	_left_row.add_child(_current)
	_current_pic = TextureRect.new()
	_current_pic.custom_minimum_size = Vector2(52, 52)
	_current_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_current_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_current_pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_current_pic.mouse_filter = Control.MOUSE_FILTER_STOP
	_current_pic.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_current_pic.tooltip_text = tr("Take another")
	_current_pic.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			current_pressed.emit())
	_current.add_child(_current_pic)
	var cur_col := VBoxContainer.new()
	cur_col.add_theme_constant_override(&"separation", 4)
	cur_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_current.add_child(cur_col)
	_current_name = UiStyle.label("", 10, UiPanel.TEXT)
	_current_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_current_name.custom_minimum_size = Vector2(150, 0)
	_current_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cur_col.add_child(_current_name)
	_buy_more = UiStyle.button(tr("Buy one more"), 10)
	_buy_more.name = "BuyMore"
	_buy_more.custom_minimum_size = Vector2(150, 30)
	_buy_more.pressed.connect(func() -> void: buy_more_pressed.emit())
	cur_col.add_child(_buy_more)
	var right: UiPanel = UiPanel.make(&"tag", Vector4(12, 6, 12, 6))
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.anchor_top = 1.0
	right.anchor_bottom = 1.0
	right.offset_right = -20
	right.offset_top = -100
	right.offset_bottom = -16
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(right)
	# (D525, the owner: "remove the card background": UiPanel styles itself in its _ready, so it is cleared after that)
	right.ready.connect(func() -> void: right.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new()))
	right.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	right.add_child(row)
	_undo = Icons.round_button("undo", tr("Undo (Ctrl+Z)"), 40.0, &"default")
	_undo.name = "Undo"
	_undo.pressed.connect(func() -> void: undo_pressed.emit())
	row.add_child(Icons.captioned(_undo, tr("Undo"), 56.0))
	_redo = Icons.round_button("redo", tr("Redo (Ctrl+Y)"), 40.0, &"default")
	_redo.name = "Redo"
	_redo.pressed.connect(func() -> void: redo_pressed.emit())
	row.add_child(Icons.captioned(_redo, tr("Redo"), 56.0))
	var discard: Button = Icons.round_button("close", tr("Discard: undo everything since build mode opened"), 44.0, &"cancel")
	discard.name = "Discard"
	discard.pressed.connect(func() -> void: discard_pressed.emit())
	row.add_child(Icons.captioned(discard, tr("Discard"), 62.0))
	var save: Button = Icons.round_button("save", tr("Save: keep the layout now and go on building"), 44.0, &"default")
	save.name = "Save"
	save.pressed.connect(func() -> void: save_pressed.emit())
	row.add_child(Icons.captioned(save, tr("Save"), 62.0))
	var done: Button = Icons.round_button("check", tr("Done (G)"), 48.0, &"primary")
	done.name = "Done"
	done_button = done
	go_style(done, 48.0)
	done.pressed.connect(func() -> void: done_pressed.emit())
	row.add_child(Icons.captioned(done, tr("Done"), 62.0))
	_x = Icons.round_button("close", tr("Stop placing this"), 30.0, &"cancel")
	_x.name = "DropHeld"
	_x.visible = false
	_x.pressed.connect(func() -> void: drop_pressed.emit())
	add_child(_x)
	_pill = PanelContainer.new()
	_pill.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())  # (polish-04 #11: small buttons, no card behind)
	_pill.name = "PiecePill"
	_pill.visible = false
	add_child(_pill)
	_pill_row = HBoxContainer.new()
	_pill_row.add_theme_constant_override(&"separation", 6)
	_pill.add_child(_pill_row)


## The ✕ just above the thing in hand (`at`: its top on the screen); hidden with INF.
func show_x(at: Vector2) -> void:
	_x.visible = at != Vector2.INF and is_finite(at.x)
	if _x.visible:
		_x.position = (at - Vector2(15, 40)).round()


## The pill of actions over a clicked piece (`at`: its top on the screen): [id, …] from ACTIONS (or [id, icon, words]).
func show_pill(at: Vector2, actions: Array) -> void:
	for c: Node in _pill_row.get_children():
		c.queue_free()
	for a: Variant in actions:
		var id: String = String(a) if not a is Array else String(a[0])
		var spec: Array = ACTIONS.get(id, []) if not a is Array else [a[1], a[2]]
		if spec.is_empty():
			continue
		var kind: StringName = &"cancel" if id in ["destroy", "x"] else (&"primary" if id == "move" else &"default")
		var b: Button = Icons.round_button(String(spec[0]), tr(String(spec[1])), 34.0 if id != "x" else 28.0, kind)
		b.name = "Pill_" + id
		b.pressed.connect(func() -> void: action_pressed.emit(id))
		var holder := CenterContainer.new()  # (polish-04 #11: the buttons alone over the thing, a word as tooltip)
		holder.custom_minimum_size = Vector2(38, 38)
		holder.add_child(b)
		_pill_row.add_child(holder)
	_pill.visible = true
	_pill.reset_size()
	place_pill(at)


func place_pill(at: Vector2) -> void:
	if not _pill.visible or at == Vector2.INF:
		return
	var screen: Vector2 = get_viewport_rect().size
	var p := Vector2(at.x - _pill.size.x / 2.0, at.y - _pill.size.y - 12.0)
	p.x = clampf(p.x, 8.0, screen.x - _pill.size.x - 8.0)
	p.y = clampf(p.y, 8.0, screen.y - _pill.size.y - 110.0)
	_pill.position = p.round()


func hide_pill() -> void:
	_pill.visible = false


func pill_open() -> bool:
	return _pill.visible


## Done: with nothing bought, "Keep your changes?" (Keep / Back); with things in the cart, their list and the total,
## and the choice to pay for them (Pay and keep), to keep the rest without them (Don't buy) or to go back.
## `on_answer(choice)`: "keep" | "pay" | "skip" | "back".
static func ask_done(parent: Node, session: BuildSession, coins: int, on_answer: Callable) -> void:
	if session.cart.is_empty():
		BuildConfirm.open(parent, GameLanguage.t("Keep your changes?"), GameLanguage.t("Done keeps what you placed and moved."), [], 0, coins,
			[["back", GameLanguage.t("Back")], ["keep", GameLanguage.t("Keep")]], on_answer)
	else:
		BuildConfirm.open(parent, GameLanguage.t("Pay for what you bought?"),
			GameLanguage.t("You bought these in the shop while building. Pay to keep them; without paying, the ones you placed go away and the rest of your changes stay."),
			session.cart_lines(), session.total(), coins, [["back", GameLanguage.t("Back")], ["skip", GameLanguage.t("Don't buy")], ["pay", GameLanguage.t("Pay and keep")]], on_answer)


## The owner, 12 Dec ("Sell takes effect right away, with a confirmation"): "Sell it?" with what comes back; `on_yes`
## after Sell (the place then sends the sale at once; it can't be undone: the coins are paid).
static func ask_sell(parent: Node, item_name: String, back: int, on_yes: Callable) -> void:
	var text: String = Money.t(GameLanguage.t("%s: you get %d銭 back. It can't be undone.")) % [item_name, back]
	BuildConfirm.open(parent, GameLanguage.t("Sell it?"), text, [], 0, 0,
		[["back", GameLanguage.t("Back")], ["sell", GameLanguage.t("Sell")]], func(choice: String) -> void:
			if choice == "sell":
				on_yes.call())


## Discard: "Undo everything since build mode opened?" (Discard / Back); the cart is not bought.
static func ask_discard(parent: Node, session: BuildSession, on_answer: Callable) -> void:
	var text: String = GameLanguage.t("Everything you placed, moved or put away goes back as it was.")
	if not session.cart.is_empty():
		text += " " + GameLanguage.t("Nothing in your cart is bought.")
	BuildConfirm.open(parent, GameLanguage.t("Discard your changes?"), text, [], 0, 0, [["back", GameLanguage.t("Back")], ["discard", GameLanguage.t("Discard")]], on_answer)


## Polish-04 #14: the thing in hand beside Place… (`pic`, `name_text` with how many are left); hidden with null.
## `price` (the owner, 12 Dec: "it should show the price in Buy one more"): one's price on the button (-1: none).
func show_current(pic: Texture2D, name_text: String = "", can_buy: bool = true, price: int = -1) -> void:
	if _current == null:
		return
	_current.visible = pic != null or not name_text.is_empty()
	if not _current.visible:
		return
	_current_pic.texture = pic
	_current_name.text = name_text
	_current_name.tooltip_text = name_text
	_buy_more.visible = can_buy
	var words: String = tr("Buy one more") + ("  " + Money.t("%d銭") % price if price >= 0 else "")
	if _buy_more.text != words:
		_buy_more.text = words


func current_shown() -> bool:
	return _current != null and _current.visible


## Polish-04 #10 (the owner: "every item placed in this session shows a small X above it to remove it"): `spots`:
## {id: screen position of its top} (INF: off screen). The ✕ buttons are kept between frames (no blinking).
func show_session_xs(spots: Dictionary) -> void:
	for id: Variant in _xs.keys():
		if not spots.has(id):
			(_xs[id] as Control).queue_free()
			_xs.erase(id)
	for id: Variant in spots:
		var at: Vector2 = spots[id]
		var b: Button = _xs.get(id) as Button
		if b == null:
			b = Icons.round_button("close", tr("Remove: it goes back"), 22.0, &"cancel")
			b.name = "PlacedX"
			var key: String = String(id)
			b.pressed.connect(func() -> void: remove_placed.emit(key))
			add_child(b)
			_xs[id] = b
		b.visible = at != Vector2.INF and is_finite(at.x) and not _pill.visible
		if b.visible:
			b.position = (at - Vector2(11, 30)).round()


func clear_session_xs() -> void:
	show_session_xs({})

