class_name PackCard
extends CanvasLayer
## D671 (the owner: "finishing the orders of the day gives a pack of rewards: kokorozuke, decorations, materials; sometimes
## a better one, at random"): the pack opened: its kind (a reward pack, a fine one, a grand one: its own colour and,
## for the better ones, a bigger celebration: D770), then what was in it, each with its picture. Closes on a click or ✕
## (never by itself); one at a time (GamePlay._show_overlay).

signal closed

const COLOURS: Dictionary = {"normal": Color(1.0, 0.82, 0.48), "fine": Color(0.48, 0.74, 1.0), "grand": Color(1.0, 0.62, 0.86)}
const NAMES: Dictionary = {"normal": "Reward pack", "fine": "Fine reward pack", "grand": "Grand reward pack"}
const _WORDS: Array = ["Reward pack", "Fine reward pack", "Grand reward pack", "Orders of the day: all done!"]  # i18n

var pack: String = "normal"
var coins: int = 0
var kokoro: int = 0
var items: Dictionary = {}
var decor: Array = []   # [[icon id, name]]
var subtitle: String = ""  # (D772: what it is from; the day's orders by default)
## D1189 (the owner: "show the giant's avatar here too"): who it is from (a giant's face), over the pack; null none.
var face: Texture2D

var _t: float = 0.0
## D1193 (the owner: "an animation of the reward pack's items going to the inventory"): the tiles, to fly from.
var _tiles: Array = []  # [id, Control, to]


func _ready() -> void:
	ModalGate.join(self)
	layer = 45
	var colour: Color = COLOURS.get(pack, Color.WHITE)
	var better: bool = pack != "normal"
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.5)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(_on_click)
	add_child(shade)
	# (D770, the owner: "the celebration is copied from Hibi Town: our own, Japanese style": sakura, a gold glow, a
	# bell's ring, hanabi for a grand pack)
	var fx := OmedetoEffect.new()
	fx.level = {"normal": 0, "fine": 1, "grand": 2}.get(pack, 0)
	fx.colour = colour
	add_child(fx)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var panel: UiPanel = UiPanel.make(&"sheet", Vector4(26, 18, 26, 22))
	panel.custom_minimum_size = Vector2(440, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(_on_click)
	var edge := panel.get_theme_stylebox(&"panel").duplicate() as StyleBoxFlat
	if edge != null:
		edge.border_color = colour
		edge.set_border_width_all(3)
		edge.shadow_color = Color(colour, 0.45)
		edge.shadow_size = 22 if better else 10
		panel.add_theme_stylebox_override(&"panel", edge)
	centre.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	panel.add_child(col)
	var top := HBoxContainer.new()
	var sub: Label = UiStyle.label(subtitle if not subtitle.is_empty() else tr("Orders of the day: all done!"), 10, Color(UiPanel.TEXT, 0.75))
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sub)
	var x: Button = UiStyle.close_button()  # (the game's round ✕)
	x.pressed.connect(close)
	top.add_child(x)
	col.add_child(top)
	var head: Label = UiStyle.title(tr({"normal": "Reward pack", "fine": "Fine reward pack", "grand": "Grand reward pack"}.get(pack, "Reward pack")), 18)
	head.add_theme_color_override(&"font_color", colour)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var pics := HBoxContainer.new()  # (D1193: who it is from and the pack side by side: one row, not two)
	pics.alignment = BoxContainer.ALIGNMENT_CENTER
	pics.add_theme_constant_override(&"separation", 22)
	col.add_child(pics)
	if face != null:
		var who := TextureRect.new()
		who.texture = face
		who.custom_minimum_size = Vector2(80, 80)
		who.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		who.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pics.add_child(who)
	var box := Icons.best("bundle")
	var pic := TextureRect.new()
	pic.texture = box
	pic.custom_minimum_size = Vector2(72, 72)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if Icons.is_line("bundle"):
		pic.material = Icons.glow_material(&"active")
	pics.add_child(pic)
	# (D770: the money on one line; the goods and decorations three to a row, scrolling if the pack is very big, so the
	# card always fits the screen)
	var money := HBoxContainer.new()
	money.alignment = BoxContainer.ALIGNMENT_CENTER
	money.add_theme_constant_override(&"separation", 28)
	if coins > 0:  # (D1137: no "0" coins in a pack without money)
		var ca: Control = Icons.amount("coin", Money.t("%d銭") % coins, 26.0, UiPanel.TEXT)
		money.add_child(ca)
		_tiles.append(["coin", ca, "coin"])
	if kokoro > 0:
		var ka: Control = Icons.amount("kokorozuke", Money.t("%d心付") % kokoro, 26.0, UiPanel.TEXT)
		money.add_child(ka)
		_tiles.append(["kokorozuke", ka, "kokorozuke"])
	col.add_child(money)
	var grid := GridContainer.new()
	grid.columns = 4 if items.size() + decor.size() > 6 else 3  # (8 goods in two rows)
	grid.add_theme_constant_override(&"h_separation", 26)
	grid.add_theme_constant_override(&"v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var lines: Array = []
	for id: Variant in items:
		lines.append([String(id), "×%d" % int(items[id]), ""])
	for d: Variant in decor:  # (D765: a decoration as a tile too, its name under it, like the goods)
		lines.append([String((d as Array)[0]), "", String((d as Array)[1])])
	var k: int = 0
	for l: Array in lines:
		var a: HBoxContainer = Icons.item_tile(String(l[0]), String(l[1]), 52.0, UiPanel.TEXT, String(l[2]))
		a.modulate.a = 0.0
		grid.add_child(a)
		if not String(l[1]).is_empty():  # (goods to the storehouse; a decoration to Build's storage, the bag too)
			_tiles.append([String(l[0]), a, "storehouse"])
		var t := a.create_tween()  # (each thing comes out of the pack in turn)
		t.tween_interval(0.25 + 0.12 * k)
		t.tween_property(a, "modulate:a", 1.0, 0.25)
		k += 1
	var rows: int = ceili(float(lines.size()) / grid.columns)
	var room: float = get_viewport().get_visible_rect().size.y - 330.0  # (the card's top, title, picture and money)
	if rows * 96.0 > room:
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(0, maxf(140.0, room))
		scroll.add_child(grid)
		col.add_child(scroll)
	else:
		col.add_child(grid)
	panel.pivot_offset = Vector2(220, 200)
	panel.scale = Vector2.ONE * 0.3
	var pop := panel.create_tween()
	pop.tween_property(panel, "scale", Vector2.ONE * 1.06, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(panel, "scale", Vector2.ONE, 0.18)


func _process(delta: float) -> void:
	_t += delta


func _on_click(e: InputEvent) -> void:
	# (D1011, the owner: "a pop-up closes only with its close button or Esc, not a click": a click does nothing)
	pass


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER] and _t > 0.6:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	# (D1193: everything in it flies to where it goes: the goods to the storehouse, the money to its counters)
	var hud: GameHud = GameHud.current
	if hud != null and is_instance_valid(hud):
		for t: Array in _tiles:
			var from: Control = t[1]
			if is_instance_valid(from) and from.is_visible_in_tree():
				hud.fly(String(t[0]), from.get_global_rect().get_center(), String(t[2]), 3)
	closed.emit()
	queue_free()
