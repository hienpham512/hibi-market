class_name PackPick
extends CanvasLayer
## D991 (the owner: "collecting the challenges' pack: 3 cards on the screen, Japanese style, the 3 packs with their
## materials and rewards inside, clear icons; then they shuffle fast; the player chooses one, it is highlighted, scales
## and opens; then the 2 others turn open too, plain, not highlighted; no other pop-up over it: they come once it is
## closed"). A view only: the pack was already drawn and given by the rules (daily_claim, its odds unchanged); the card
## picked shows it, the other two the other packs. Three cards face up (each pack's name, colour and contents), turned
## face down (a night-indigo back with a gold 福), shuffled; a click picks one: it glows, grows and turns, the pack's
## celebration plays; the other two turn after it. Closes on its ✕ or "Got it" only, never by itself.
## D997 (the owner: "the 3 cards appear and wait for the player to click Start, then they shuffle; if the player quits
## without picking it's fine: the pack is only claimed when a card is actually picked"): face up with Start and ✕;
## Start shuffles; the pick asks `claim` (the rules draw and give the pack then); closed before: nothing claimed.

signal closed

const CARD := Vector2(244, 372)
const GAP: float = 34.0
const PAPER := Color(0.97, 0.93, 0.84)
const INK := Color(0.16, 0.11, 0.08)
const GOLD := Color(0.93, 0.76, 0.38)
const KINDS: Array[String] = ["normal", "fine", "grand"]
## (each pack's omikuji fortune on a red seal at its foot: good, better, great luck)
const FORTUNE: Dictionary = {"normal": "吉", "fine": "中吉", "grand": "大吉"}
const _WORDS: Array = ["Pick a pack", "They shuffle…", "Choose one", "Your pack", "Got it", "Orders of the day: all done!", "Start"]  # i18n

var pack: String = "normal"            # (the pack the rules drew and gave, once picked)
var got: Array = []                     # [[icon id, words]]: what was in it
## (D997) (kind) -> Dictionary {pack, got}, awaited when a card is picked: the claim; {} if refused (the card then
## closes). D1085 (the owner: "the cards must be real: when they shuffle, the one chosen opens as the right one"): the
## kind is the picked card's own pack, followed through the shuffle; the rules give that pack.
var claim: Callable
var subtitle: String = ""               # (what the pack is for: the day's orders, a chapter)
var _start: Button
var contents: Callable                  # (kind) -> [[icon id, words]]: what each pack holds
var sound: Callable                     # (id) -> void: the game's sounds

var _cards: Array[Control] = []         # by slot, left to right after the shuffle
var _faces: Array[Control] = []
var _backs: Array[Control] = []
var _kind_of: Array[String] = []        # each card's pack once open
var _stage: Control
var _head: Label
var _close_row: HBoxContainer
var _phase: String = "show"             # show, shuffle, pick, open
var _picked: int = -1                   # (D1195: the card picked, to fly its pack from)
var _x: Button


func _ready() -> void:
	set_meta(&"fits_itself", true)  # (D1212: a full screen sized by itself: ModalFit leaves it be)
	ModalGate.join(self)
	layer = 60  # (over the HUD, notifications and the other cards: nothing comes over it)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_head = UiStyle.title(tr("Pick a pack"), 20)
	_head.add_theme_color_override(&"font_color", Color("ffe2a8"))
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_head.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_head.offset_top = 40
	_head.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_head)
	var sub: Label = UiStyle.label(subtitle if not subtitle.is_empty() else tr("Orders of the day: all done!"), 11, Color(UiPanel.TEXT, 0.75))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.offset_top = 80
	sub.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(sub)
	for i: int in 3:
		var card := Control.new()
		card.size = CARD
		card.pivot_offset = CARD * 0.5
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_stage.add_child(card)
		var face: Control = _face(KINDS[i], contents.call(KINDS[i]) if contents.is_valid() else [], false)
		card.add_child(face)
		var back: Control = _back()
		back.visible = false
		card.add_child(back)
		_cards.append(card)
		_faces.append(face)
		_backs.append(back)
		_kind_of.append(KINDS[i])
		var slot: int = i
		card.gui_input.connect(func(e: InputEvent) -> void: _on_card_input(e, card))
		card.mouse_entered.connect(func() -> void: _hover(card, true))
		card.mouse_exited.connect(func() -> void: _hover(card, false))
		card.position = _slot_at(slot)
		card.modulate.a = 0.0
		var t := card.create_tween()
		t.tween_interval(0.08 * i)
		t.tween_property(card, ^"modulate:a", 1.0, 0.25)
	_close_row = HBoxContainer.new()
	_close_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_close_row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_close_row.offset_top = -96
	_close_row.offset_bottom = -50
	_close_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_close_row.visible = false
	add_child(_close_row)
	# (D1025, the owner: "remove Got it: the ✕ closes it"): the cards' ✕ once they are open
	var x: Button = Icons.round_button("close", tr("Close (Esc)"), 40.0)
	x.anchor_left = 1.0
	x.anchor_right = 1.0
	x.offset_left = -76
	x.offset_right = -36
	x.offset_top = 36
	x.offset_bottom = 76
	x.pressed.connect(close)
	_x = x  # (D997: from the start: closed before a pick, nothing is claimed)
	add_child(x)
	_start = UiStyle.button(tr("Start"), 14)  # (D997: the shuffle waits for the player)
	_start.custom_minimum_size = Vector2(200, 50)
	_start.anchor_left = 0.5
	_start.anchor_right = 0.5
	_start.anchor_top = 1.0
	_start.anchor_bottom = 1.0
	_start.offset_left = -100
	_start.offset_right = 100
	_start.offset_top = -100
	_start.offset_bottom = -50
	_start.pressed.connect(func() -> void:
		_start.visible = false
		_run())
	add_child(_start)
	_place_buttons()
	get_viewport().size_changed.connect(_relayout)


## D1023 (the owner: "the button is off the screen: make sure everything is on the screen, nothing overflowing"): the
## cards drawn at the scale that fits the window (never bigger than their own size): the title over them, the three
## cards (room for the picked one's ×1.1) and the button under them, all inside.
const HEAD_ROOM: float = 110.0   # (the title and its line, over the cards)
const BUTTON_ROOM: float = 74.0  # (the gap and the button under the cards)
const EDGE: float = 16.0


func _fit() -> float:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var tall: float = (vp.y - HEAD_ROOM - BUTTON_ROOM - EDGE) / (CARD.y * 1.1)
	var wide: float = (vp.x - EDGE * 2.0) / (CARD.x * 3 + GAP * 2)
	return clampf(minf(tall, wide), 0.35, 1.0)


## A card's place, in the stage's own (scaled) space.
func _slot_at(slot: int) -> Vector2:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var k: float = _fit()
	var total: float = (CARD.x * 3 + GAP * 2) * k
	var spare: float = maxf(0.0, vp.y - HEAD_ROOM - CARD.y * 1.1 * k - BUTTON_ROOM - EDGE)
	var top: float = HEAD_ROOM + spare * 0.5  # (D1019: the cards and the button under them centred together)
	return Vector2((vp.x - total) * 0.5, top) / k + Vector2(slot * (CARD.x + GAP), 0.0)


## D1019: Start and Got it just under the cards, never over them.
func _place_buttons() -> void:
	var k: float = _fit()
	if _stage != null:
		_stage.scale = Vector2.ONE * k  # (D1023: the cards at the scale that fits)
	var below: float = (_slot_at(0).y + CARD.y * 1.1) * k + 12.0  # (the picked card grows ×1.1)
	for c: Control in [_start, _close_row]:
		if c == null:
			continue
		c.anchor_top = 0.0
		c.anchor_bottom = 0.0
		c.offset_top = below
		c.offset_bottom = below + 50.0


func _relayout() -> void:
	_place_buttons()
	if _phase == "shuffle":
		return
	for i: int in _cards.size():
		_cards[i].position = _slot_at(i)


## Face up a moment, turned down, shuffled: then the player chooses.
func _run() -> void:
	_head.text = tr("They shuffle…")
	for i: int in 3:
		_turn(i, false, 0.0)
	await get_tree().create_timer(0.45).timeout
	_phase = "shuffle"
	var order: Array[int] = [0, 1, 2]  # (which card stands in each slot)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for k: int in 9:  # (two cards swap places, fast, a little lift as they pass)
		var a: int = rng.randi_range(0, 2)
		var b: int = (a + rng.randi_range(1, 2)) % 3
		var ca: Control = _cards[order[a]]
		var cb: Control = _cards[order[b]]
		var swap: int = order[a]
		order[a] = order[b]
		order[b] = swap
		var t := create_tween().set_parallel(true)
		t.tween_property(ca, ^"position", _slot_at(b), 0.16).set_trans(Tween.TRANS_SINE)
		t.tween_property(cb, ^"position", _slot_at(a), 0.16).set_trans(Tween.TRANS_SINE)
		t.tween_property(ca, ^"rotation", rng.randf_range(-0.08, 0.08), 0.16)
		t.tween_property(cb, ^"rotation", rng.randf_range(-0.08, 0.08), 0.16)
		_sound(&"click")
		await t.finished
		if not is_inside_tree():
			return
	var by_slot: Array[Control] = []
	for s: int in 3:
		by_slot.append(_cards[order[s]])
		_cards[order[s]].rotation = 0.0
	# (the cards' order now is the slots': which pack each shows is set when one is picked)
	var faces: Array[Control] = []
	var backs: Array[Control] = []
	var kinds: Array[String] = []
	for s: int in 3:
		faces.append(_faces[order[s]])
		backs.append(_backs[order[s]])
		kinds.append(_kind_of[order[s]])  # (D1085: each card's own pack goes with it)
	_cards = by_slot
	_faces = faces
	_backs = backs
	_kind_of = kinds
	_phase = "pick"
	_head.text = tr("Choose one")


func _hover(card: Control, on: bool) -> void:
	if _phase != "pick":
		return
	card.create_tween().tween_property(card, ^"scale", Vector2.ONE * (1.05 if on else 1.0), 0.1)


func _on_card_input(e: InputEvent, card: Control) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or _phase != "pick":
		return
	_pick(_cards.find(card))


func _pick(slot: int) -> void:
	if slot < 0:
		return
	_phase = "open"
	_picked = slot
	_x.visible = false  # (claiming: the card stays till it's open)
	pack = _kind_of[slot]  # (D1085: the card picked is the pack given: its own, followed through the shuffle)
	if claim.is_valid():  # (D997: the pack is given now, on the pick)
		var res: Dictionary = await claim.call(pack)
		if res.is_empty():
			close()
			return
		pack = String(res.pack)
		got = res.got
	_head.text = tr("Your pack")
	# (each card keeps its own pack; the picked one shows exactly what was given)
	for s: int in 3:
		var kind: String = pack if s == slot else _kind_of[s]
		var fresh: Control = _face(kind, got if s == slot else (contents.call(kind) if contents.is_valid() else []), s == slot)
		fresh.visible = false
		_cards[s].remove_child(_faces[s])
		_faces[s].queue_free()
		_cards[s].add_child(fresh)
		_cards[s].move_child(fresh, 0)
		_faces[s] = fresh
		_kind_of[s] = kind
	var chosen: Control = _cards[slot]
	chosen.z_index = 5
	var grow := chosen.create_tween()
	grow.tween_property(chosen, ^"scale", Vector2.ONE * 1.1, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_glow(chosen, PackCard.COLOURS.get(pack, GOLD))
	await grow.finished
	_turn(slot, true, 0.0)
	_sound(&"legendary" if pack == "grand" else (&"bell" if pack == "fine" else &"fanfare"))
	var fx := OmedetoEffect.new()  # (its own celebration: bigger for the better packs, D770)
	fx.level = {"normal": 0, "fine": 1, "grand": 2}.get(pack, 0)
	fx.colour = PackCard.COLOURS.get(pack, GOLD)
	add_child(fx)
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree():
		return
	var delay: float = 0.0
	for s: int in 3:
		if s != slot:
			_turn(s, true, delay)
			delay += 0.25
	await get_tree().create_timer(0.6 + delay).timeout
	if is_inside_tree():
		_close_row.visible = true
		_x.visible = true
		CloseCountdown.lock(_x, 3.0)  # (D1281: after the pick, the ✕ and Esc work after 3 s)


## A card turned over (its width to nothing, the other side up, back to its width).
func _turn(slot: int, up: bool, delay: float) -> void:
	var card: Control = _cards[slot]
	var face: Control = _faces[slot]
	var back: Control = _backs[slot]
	var keep: Vector2 = card.scale
	var t := card.create_tween()
	t.tween_interval(delay)
	t.tween_property(card, ^"scale:x", 0.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		face.visible = up
		back.visible = not up
		if up:
			_sound(&"pop"))
	t.tween_property(card, ^"scale:x", keep.x, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _glow(card: Control, colour: Color) -> void:
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.offset_left = -6
	ring.offset_top = -6
	ring.offset_right = 6
	ring.offset_bottom = 6
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = colour.lightened(0.2)
	box.set_border_width_all(4)
	box.set_corner_radius_all(16)
	box.shadow_color = Color(colour, 0.7)
	box.shadow_size = 26
	ring.add_theme_stylebox_override(&"panel", box)
	card.add_child(ring)
	var t := ring.create_tween().set_loops()
	t.tween_property(ring, ^"modulate:a", 0.55, 0.6).set_trans(Tween.TRANS_SINE)
	t.tween_property(ring, ^"modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)


## A pack's face: washi paper inside its colour's border, its name on a band, its bundle, then what it holds.
func _face(kind: String, lines: Array, mine: bool) -> Control:
	var colour: Color = PackCard.COLOURS.get(kind, GOLD)
	var face := Panel.new()
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = PAPER
	box.border_color = colour.darkened(0.15)
	box.set_border_width_all(5)
	box.set_corner_radius_all(12)
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 10
	face.add_theme_stylebox_override(&"panel", box)
	var inner := Panel.new()  # (a fine ink line inside the border, as on a printed card)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 10
	inner.offset_top = 10
	inner.offset_right = -10
	inner.offset_bottom = -10
	var ib := StyleBoxFlat.new()
	ib.draw_center = false
	ib.border_color = Color(INK, 0.35)
	ib.set_border_width_all(1)
	ib.set_corner_radius_all(8)
	inner.add_theme_stylebox_override(&"panel", ib)
	face.add_child(inner)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 18
	col.offset_top = 16
	col.offset_right = -18
	col.offset_bottom = -16
	col.add_theme_constant_override(&"separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(col)
	var band := PanelContainer.new()  # (its name on a band of its colour)
	var bb := StyleBoxFlat.new()
	bb.bg_color = colour.darkened(0.05)
	bb.set_corner_radius_all(6)
	bb.content_margin_top = 4
	bb.content_margin_bottom = 4
	band.add_theme_stylebox_override(&"panel", bb)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_l: Label = UiStyle.title(tr(String(PackCard.NAMES.get(kind, "Reward pack"))), 12)
	name_l.add_theme_color_override(&"font_color", INK)
	name_l.add_theme_constant_override(&"outline_size", 0)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	band.add_child(name_l)
	col.add_child(band)
	var pic := TextureRect.new()
	pic.texture = Icons.best("bundle")
	pic.custom_minimum_size = Vector2(0, 66)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.modulate = colour.lightened(0.1) if not mine else Color.WHITE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(pic)
	# (each thing: its picture, clear, and its words; many things (a pack opened): two compact columns, all inside)
	var many: bool = lines.size() > 5
	var holder: Container = col
	if many:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override(&"h_separation", 8)
		grid.add_theme_constant_override(&"v_separation", 2)
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(grid)
		holder = grid
	for line: Variant in lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4 if many else 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ic := TextureRect.new()
		ic.texture = Icons.best(String(line[0]))
		ic.custom_minimum_size = Vector2(28, 28) if many else Vector2(34, 34)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)
		var words: Label = UiStyle.label(String(line[1]), 8 if many else 10, INK)
		words.add_theme_constant_override(&"outline_size", 0)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(words)
		holder.add_child(row)
	var seal := _Seal.new()
	seal.text = String(FORTUNE.get(kind, "吉"))
	seal.anchor_left = 1.0
	seal.anchor_right = 1.0
	seal.anchor_top = 1.0
	seal.anchor_bottom = 1.0
	var w: float = 34.0 + 22.0 * (seal.text.length() - 1)
	seal.offset_left = -22.0 - w
	seal.offset_right = -22.0
	seal.offset_top = -58.0
	seal.offset_bottom = -24.0
	seal.rotation = -0.06
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(seal)
	return face


## The card's back: night indigo, a gold border and a gold 福 (good fortune) in a ring.
func _back() -> Control:
	var back := Panel.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.1, 0.22)
	box.border_color = GOLD
	box.set_border_width_all(5)
	box.set_corner_radius_all(12)
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 10
	back.add_theme_stylebox_override(&"panel", box)
	var mark := _Fortune.new()
	mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(mark)
	return back


func _sound(id: StringName) -> void:
	if sound.is_valid():
		sound.call(id)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()  # (D1288: taken even while it can't close yet: never the menu behind)
		if _x.visible and CloseCountdown.open(_x):
			close()


func close() -> void:
	if is_queued_for_deletion():
		return
	# (D1195, the owner: "the animation for this too when the pack closes"): what the pack gave flies from its card to
	# the storehouse, the coins and kokorozuke to their counters
	var hud: GameHud = GameHud.current
	if _picked >= 0 and _picked < _cards.size() and hud != null and is_instance_valid(hud):
		var from: Vector2 = _cards[_picked].get_global_rect().get_center()
		for g: Variant in got:
			var icon: String = String((g as Array)[0]) if (g as Array).size() > 0 else ""
			if icon.is_empty() or Icons.best(icon) == null:
				continue
			var to: String = "coin" if icon == "coin" else ("kokorozuke" if icon in ["kokorozuke", "fox"] else "storehouse")
			hud.fly(icon, from + Vector2(randf_range(-40, 40), randf_range(-60, 60)), to, 3)
	closed.emit()
	queue_free()


## The back's mark: an inner gold line, a ring and 福 brushed in gold, small diamonds in the corners.
class _Fortune extends Control:
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-14.0)
		draw_rect(r, Color(PackPick.GOLD, 0.45), false, 1.5)
		var c: Vector2 = size * 0.5
		draw_arc(c, 62.0, 0.0, TAU, 64, Color(PackPick.GOLD, 0.9), 3.0, true)
		draw_arc(c, 54.0, 0.0, TAU, 64, Color(PackPick.GOLD, 0.4), 1.5, true)
		var font: Font = UiStyle.TITLE_FONT
		var fs: int = 66
		var tw: float = font.get_string_size("福", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(c.x - tw * 0.5, c.y + fs * 0.36), "福", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, PackPick.GOLD)
		for corner: Vector2 in [r.position + Vector2(14, 14), Vector2(r.end.x - 14, r.position.y + 14), Vector2(r.position.x + 14, r.end.y - 14), r.end - Vector2(14, 14)]:
			draw_colored_polygon(PackedVector2Array([corner + Vector2(0, -7), corner + Vector2(7, 0), corner + Vector2(0, 7), corner + Vector2(-7, 0)]), Color(PackPick.GOLD, 0.8))


## A red hanko with its fortune brushed in white.
class _Seal extends Control:
	var text: String = ""

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.78, 0.18, 0.13), true)
		draw_rect(r.grow(-3.0), Color(1, 0.92, 0.86, 0.85), false, 1.5)
		var font: Font = UiStyle.TITLE_FONT
		var fs: int = int(size.y * 0.6)
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2((size.x - tw) * 0.5, size.y * 0.5 + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.95, 0.9))
