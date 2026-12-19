class_name ThiefBagCard
extends CanvasLayer
## D1124 (the owner: "caught by the player: the pop-up bag; the player clicks Open to open it, then ✕ or Esc closes
## it; a click outside does not close it"; then "like the Japanese style of the reward pack, never off the screen"):
## the caught thief's bag in the reward pack's look (PackCard: its coloured edge and glow, the glowing bundle, the
## Japanese celebration when it opens, the money on one line, the goods as tiles three or four to a row that scroll
## when there are many, so the card always fits the screen). Open is the request (`opener`, returning the accepted
## result). Closes on the ✕ or Esc only; closed unopened, the bag waits at its guard post. One at a time
## (GamePlay._show_overlay). Also opened from a guard post's Bags tab.

signal closed

const COLOUR: Color = Color(1.0, 0.6, 0.42)  # (a thief's bag: warm red-orange, as the packs have their colours)

var thief_name: String = ""
## D1186 (the owner: "this should show the thief's avatar"): the caught thief's face (null: none).
var face: Texture2D
## Where it waits if closed unopened ("" none: opened from the post itself).
var waits_at: String = ""
## func() -> BackendResult: opens the bag (thief_bag_open); its data.got as the reward card reads it.
var opener: Callable
var _t: float = 0.0
var _opened: bool = false
var _col: VBoxContainer
var _open: Button
var _note: Label
var _pic: TextureRect
var _wobble: Tween
var _tiles: Array = []  # [id, Control, to] (D1197)


func _ready() -> void:
	ModalGate.join(self)
	layer = 45
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.5)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP  # (a click outside does nothing)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	# (D1195: washi paper, as the reward packs)
	_col = WashiCard.make(COLOUR, 460.0)
	var panel: Control = WashiCard.outer_of(_col)
	centre.add_child(panel)
	var top := HBoxContainer.new()
	var sub: Label = UiStyle.label(tr("Thief caught!") + "  ·  " + thief_name, 10, Color(WashiCard.INK, 0.7))
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	top.add_child(sub)
	var x: Button = UiStyle.close_button()  # (the game's round ✕)
	x.modulate = Color(0.45, 0.3, 0.2)  # (D1195: seen on the paper)
	x.pressed.connect(close)
	top.add_child(x)
	_col.add_child(top)
	_col.add_child(WashiCard.band(tr("The thief's bag"), COLOUR))
	# (D1193, the owner: "it still overflows; put the reward icon and the character's avatar together"): one row
	var pics := HBoxContainer.new()
	pics.alignment = BoxContainer.ALIGNMENT_CENTER
	pics.add_theme_constant_override(&"separation", 22)
	_col.add_child(pics)
	if face != null:
		var who := TextureRect.new()
		who.texture = face
		who.custom_minimum_size = Vector2(84, 84)
		who.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		who.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pics.add_child(who)
	_pic = TextureRect.new()
	_pic.texture = Icons.best("bundle")
	_pic.custom_minimum_size = Vector2(88, 88)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pic.pivot_offset = Vector2(44, 44)
	if Icons.is_line("bundle"):
		_pic.material = Icons.glow_material(&"active")
	_pic.modulate = COLOUR.darkened(0.3)  # (D1195: read on the paper)
	pics.add_child(_pic)
	_open = UiStyle.button(tr("Open"), 14)
	UiStyle.kind(_open, &"primary")
	_open.custom_minimum_size = Vector2(180, 44)
	_open.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_open.pressed.connect(_open_bag)
	_col.add_child(_open)
	if not waits_at.is_empty():
		_note = UiStyle.label(tr("Not opened, it waits at %s.") % waits_at, 9, Color(WashiCard.INK, 0.55))
		_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_col.add_child(_note)
	panel.pivot_offset = Vector2(230, 180)
	panel.scale = Vector2.ONE * 0.3
	var pop := panel.create_tween()
	pop.tween_property(panel, "scale", Vector2.ONE * 1.06, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(panel, "scale", Vector2.ONE, 0.18)
	_wobble = _pic.create_tween().set_loops()  # (the bag wriggles, asking to be opened)
	_wobble.tween_property(_pic, "rotation", 0.12, 0.35).set_trans(Tween.TRANS_SINE)
	_wobble.tween_property(_pic, "rotation", -0.12, 0.35).set_trans(Tween.TRANS_SINE)


func _open_bag() -> void:
	if _opened or not opener.is_valid():
		return
	_open.disabled = true
	var r: BackendResult = await opener.call()
	if r == null or not r.accepted:
		_open.disabled = false
		return
	_opened = true
	_open.queue_free()
	if _note != null:
		_note.queue_free()
	if _wobble != null and _wobble.is_valid():
		_wobble.kill()
	_pic.rotation = 0.0
	_pic.scale = Vector2.ONE * 1.3
	_pic.create_tween().tween_property(_pic, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	var fx := OmedetoEffect.new()  # (the packs' Japanese celebration: sakura, a gold glow, a bell)
	fx.level = 0
	fx.colour = COLOUR
	add_child(fx)
	move_child(fx, 1)
	var coins: int = 0
	var kokoro: int = 0
	var lines: Array = []
	for g: Variant in r.data.get("got", []):
		var c: Array = g
		match String(c[0]):
			"coins":
				coins += int(c[2])
			"kokorozuke":
				kokoro += int(c[2])
			"seed":
				lines.append([String(c[1]), "×%d" % int(c[2]), tr("%s seeds") % Icons.name_of(String(c[1]))])
			_:
				lines.append([String(c[1]), "×%d" % int(c[2]), ""])
	if coins > 0 or kokoro > 0:  # (the money on one line)
		var money := HBoxContainer.new()
		money.alignment = BoxContainer.ALIGNMENT_CENTER
		money.add_theme_constant_override(&"separation", 28)
		if coins > 0:
			var ca: Control = Icons.amount("coin", Money.t("%d銭") % coins, 26.0, WashiCard.INK)
			money.add_child(ca)
			_tiles.append(["coin", ca, "coin"])
		if kokoro > 0:
			var ka: Control = Icons.amount("kokorozuke", Money.t("%d心付") % kokoro, 26.0, WashiCard.INK)
			money.add_child(ka)
			_tiles.append(["kokorozuke", ka, "kokorozuke"])
		_col.add_child(money)
	var grid := GridContainer.new()  # (the goods as tiles, three or four to a row)
	grid.columns = 4 if lines.size() > 6 else 3
	grid.add_theme_constant_override(&"h_separation", 26)
	grid.add_theme_constant_override(&"v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var k: int = 0
	for l: Array in lines:
		var a: HBoxContainer = Icons.item_tile(String(l[0]), String(l[1]), 52.0, UiPanel.TEXT, String(l[2]))
		var nm := a.find_child("ItemName", true, false) as Label
		if nm != null:
			WashiCard.ink(nm)  # (D1195: the name in ink on the paper; the count stays on its dark badge)
		a.modulate.a = 0.0
		grid.add_child(a)
		_tiles.append([String(l[0]), a, "storehouse"])  # (D1197: to fly home on close)
		var t := a.create_tween()  # (each thing comes out of the bag in turn)
		t.tween_interval(0.25 + 0.12 * k)
		t.tween_property(a, "modulate:a", 1.0, 0.25)
		k += 1
	var rows: int = ceili(float(lines.size()) / grid.columns)
	var room: float = get_viewport().get_visible_rect().size.y - 360.0  # (the card's top, title, picture, money, hint)
	if rows * 96.0 > room:  # (never off the screen: a big bag scrolls)
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(0, maxf(140.0, room))
		scroll.add_child(grid)
		_col.add_child(scroll)
	else:
		_col.add_child(grid)
	var hint: Label = UiStyle.label(tr("✕ or Esc to close"), 9, Color(WashiCard.INK, 0.55))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_col.add_child(hint)


func _process(delta: float) -> void:
	_t += delta


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_ESCAPE and _t > 0.6:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	# (D1197, the owner: "the thief's bag flies its items to the inventory when closed too"): opened, its goods fly to
	# the storehouse, its money to the counters
	var hud: GameHud = GameHud.current
	if _opened and hud != null and is_instance_valid(hud):
		for t: Array in _tiles:
			var from: Control = t[1]
			if is_instance_valid(from) and from.is_visible_in_tree():
				hud.fly(String(t[0]), from.get_global_rect().get_center(), String(t[2]), 3)
	closed.emit()
	queue_free()
