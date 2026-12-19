class_name HeartGiftCard
extends CanvasLayer
## D1220 (the owner: "when the hearts are full, the player gets a gift from the customer, the citizen: make it special,
## highlighted, with the customer's avatar on it; anything according to the character's profile"): their gift, once,
## on washi paper in a heart's pink, glowing: their portrait large in a ring of light, their thanks in their words,
## then each thing given with its picture (their keepsake, the goods they love, coins, kokorozuke), a red 縁 seal.
## Closes on ✕ or Esc only (D1011); on close the gifts fly to their counters (as the reward packs, D1193).
## A view only: what is given was given by the rules (MarketRules._heart_gift).

signal closed

const COLOUR := Color(1.0, 0.6, 0.74)

var face: Texture2D
var name_text: String = ""
var words: String = ""
## [[icon id, amount text ("" none), name ("" none), fly to ("coin", "kokorozuke", "storehouse", "build")]]
var gifts: Array = []

var _t: float = 0.0
var _tiles: Array = []  # [icon id, Control, to]


func _ready() -> void:
	ModalGate.join(self)
	layer = 45
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.01, 0.05, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP  # (a click outside does nothing: D1011)
	add_child(shade)
	var fx := OmedetoEffect.new()  # (sakura and a gold glow: the biggest celebration)
	fx.level = 2
	fx.colour = COLOUR
	add_child(fx)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var col: VBoxContainer = WashiCard.make(COLOUR, 470.0)
	var panel: Control = WashiCard.outer_of(col)
	centre.add_child(panel)
	var top := HBoxContainer.new()
	var sub: Label = UiStyle.label(tr("Hearts full!") + "  ♥ ×10", 10, Color(WashiCard.INK, 0.7))
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	top.add_child(sub)
	var x: Button = UiStyle.close_button()
	x.modulate = Color(0.45, 0.3, 0.2)
	x.pressed.connect(close)
	top.add_child(x)
	col.add_child(top)
	col.add_child(WashiCard.band(tr("A gift from %s") % name_text, COLOUR))
	# their face, large, in a ring of soft light that breathes
	var halo := Halo.new()
	halo.custom_minimum_size = Vector2(150, 150)
	halo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	halo.colour = COLOUR
	col.add_child(halo)
	if face != null:
		var pic := TextureRect.new()
		pic.texture = face
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.offset_left = 14
		pic.offset_top = 10
		pic.offset_right = -14
		pic.offset_bottom = -10
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		halo.add_child(pic)
	if not words.is_empty():
		var said: Label = WashiCard.ink(UiStyle.label(String.chr(0x201C) + words + String.chr(0x201D), 12), 0.9)
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		said.custom_minimum_size = Vector2(400, 0)
		said.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		col.add_child(said)
	var grid := GridContainer.new()
	grid.columns = mini(4, maxi(1, gifts.size()))
	grid.add_theme_constant_override(&"h_separation", 22)
	grid.add_theme_constant_override(&"v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var k: int = 0
	for g: Variant in gifts:
		var l: Array = g
		var a: HBoxContainer = Icons.item_tile(String(l[0]), String(l[1]), 56.0, UiPanel.TEXT, String(l[2]))
		var nm := a.find_child("ItemName", true, false) as Label
		if nm != null:
			WashiCard.ink(nm)
		a.modulate.a = 0.0
		grid.add_child(a)
		if l.size() > 3 and not String(l[3]).is_empty():
			_tiles.append([String(l[0]), a, String(l[3])])
		var t := a.create_tween()  # (each gift comes out in turn)
		t.tween_interval(0.35 + 0.14 * k)
		t.tween_property(a, "modulate:a", 1.0, 0.25)
		k += 1
	col.add_child(grid)
	var hint: Label = WashiCard.ink(UiStyle.label(tr("They are in your customer collection now."), 9), 0.6)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(hint)
	col.add_child(WashiCard.seal_row("縁"))  # (en: the bond made)
	panel.pivot_offset = Vector2(235, 220)
	panel.scale = Vector2.ONE * 0.3
	var pop := panel.create_tween()
	pop.tween_property(panel, "scale", Vector2.ONE * 1.06, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(panel, "scale", Vector2.ONE, 0.18)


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
	var hud: GameHud = GameHud.current
	if hud != null and is_instance_valid(hud):
		for t: Array in _tiles:
			var from: Control = t[1]
			if is_instance_valid(from) and from.is_visible_in_tree():
				hud.fly(String(t[0]), from.get_global_rect().get_center(), String(t[2]), 3)
	closed.emit()
	queue_free()


## A soft ring of light round their portrait, breathing.
class Halo extends Control:
	var colour: Color = Color.WHITE
	var _t: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.5
		var breathe: float = 0.5 + 0.5 * sin(_t * 2.2)
		for i: int in 6:  # (soft light, outside in)
			draw_circle(c, r * (1.0 - i * 0.06), Color(colour, 0.05 + 0.03 * breathe))
		draw_circle(c, r * 0.68, Color(1.0, 0.97, 0.93))
		draw_arc(c, r * 0.7, 0.0, TAU, 64, Color(colour.darkened(0.15), 0.9), 3.0, true)
		draw_arc(c, r * 0.76, 0.0, TAU, 64, Color(colour, 0.35 + 0.3 * breathe), 1.5, true)
