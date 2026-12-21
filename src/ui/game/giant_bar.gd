class_name GiantBar
extends CanvasLayer
## D1126 (docs/events.md Phase 2), D1144 (the owner's screenshot: "this bar needs fixing: minimal and more orderly"):
## while a giant spirit visits, one slim strip at the bottom: its round portrait with its name and the night's
## strength; the liked goods the player has as even square tiles (picture, the count in a corner badge, a star on
## favourites, the empty ones faded): D1152 (the owner: "no Feed button, no bell here: feed it by clicking the goods"):
## a click on a good throws it to the giant. Two small lines over the strip: what to do, and the tip about shrines and
## the temple (their bells are over them, when the giant is near). Its satisfaction and time are the meter
## over its head (GiantMeter). A view only: GiantEvent owns the rules side.

signal picked(item: String)
signal feed_pressed  # (D1152: no Feed button any more; kept for older callers)
signal bell_pressed

const COLOUR: Color = Color(0.62, 0.46, 0.84)
const TILE: Vector2 = Vector2(44, 44)  # (D1147, the owner: "make it small")
const GOLD: Color = Color(1.0, 0.82, 0.48)
const STAR: String = "★"
## D1168: the tips over the strip, one after another every few seconds.
const TIPS: Array[String] = ["Tip: build a shrine or the temple in its way, then ring its bell when the giant is near.",  # i18n
	"Tip: the gold circles are the shrines' and the temple's protection: inside, the giant walks slower and needs more hits; at level 3 it can't smash them at all.",  # i18n
	"Tip: upgrade shrines and the temple (temple, Protection) for wider circles and stronger guard."]  # i18n
var _tip_at: float = 0.0
var _tip_i: int = 0

var _items: HBoxContainer
var _selected: String = ""
var _title: Label
var _sub: Label
var _pic: TextureRect
var _tip: Label
var _hint: Label
var _fold: Button
var _body: Array[Control] = []  # (what folds away: the goods, Feed, the bell, the dividers, the hint)
## D1147 (the owner: "minimisable"): folded down to the giant's face and name; remembered for the next giant too.
static var folded: bool = false


## D1321 (the owner's screenshot: "combine the health bar and the goods bar together on top of the giant, make it look
## good"): one card over the giant's head, following it on the screen: its face, name and the night's strength with its
## time left; the bar that fills as it eats; the goods to click; what to do and a tip, small, under them.
var anchor: Node3D  # (the point over its head: GiantMeter, which no longer draws itself)
var _card: PanelContainer
var _meter: Control
var _time: Label
var _chip: PanelContainer
var _chip_label: Label
var _share: float = 0.0
var _target: float = 0.0
var _last_at: Vector2 = Vector2.INF
const CARD_W: float = 400.0
const EDGE: float = 10.0


func _ready() -> void:
	layer = 18
	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.custom_minimum_size = Vector2(CARD_W, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.12, 0.9)
	sb.border_color = Color(GOLD, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 8
	_card.add_theme_stylebox_override(&"panel", sb)
	_card.visible = false  # (until it has its place over the giant)
	add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	_card.add_child(col)
	# who and how long: fold, a round portrait, its name over the night's strength; the clock at the right
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 8)
	col.add_child(top)
	_fold = UiStyle.button("", 9)  # (D1147: fold or open the card)
	_fold.focus_mode = Control.FOCUS_NONE
	_fold.flat = true
	_fold.custom_minimum_size = Vector2(22, 22)
	_fold.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fold.pressed.connect(func() -> void:
		folded = not folded
		_apply_fold())
	top.add_child(_fold)
	_pic = TextureRect.new()
	_pic.custom_minimum_size = Vector2(36, 36)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pic.material = _round_material()
	top.add_child(_pic)
	var who := VBoxContainer.new()
	who.add_theme_constant_override(&"separation", 1)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(who)
	_title = UiStyle.title("", 11, Color(1.0, 0.95, 0.88))
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	who.add_child(_title)
	_chip = PanelContainer.new()  # (the night's strength as a small coloured chip)
	_chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_chip_label = UiStyle.label("", 7, Color(1, 1, 1))
	_chip_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_chip.add_child(_chip_label)
	who.add_child(_chip)
	_sub = _chip_label
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var clock: TextureRect = Icons.line("clock", 18.0)
	clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(clock)
	_time = UiStyle.title("", 11, Color(1.0, 0.95, 0.88))
	_time.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_time.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_time)
	# how full: the bar (fine pack's mark, grand pack's mark, the percent inside)
	_meter = GiantMeter.MeterBar.new()
	_meter.set(&"font_size", UiStyle.text_size(9))
	_meter.set(&"diamond", 6.0)
	_meter.custom_minimum_size = Vector2(0, 30)
	col.add_child(_meter)
	# what to feed it: the goods as small tiles
	var d1 := ColorRect.new()
	d1.color = Color(GOLD, 0.18)
	d1.custom_minimum_size = Vector2(0, 1)
	d1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(d1)
	_items = HBoxContainer.new()
	_items.alignment = BoxContainer.ALIGNMENT_CENTER
	_items.add_theme_constant_override(&"separation", 5)
	col.add_child(_items)
	_hint = UiStyle.label(tr("Click a good to feed it (no food: click the giant, slowly)"), 7, Color(UiPanel.TEXT, 0.85))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_hint)
	_tip = UiStyle.label(tr(TIPS[0]), 7, Color(1.0, 0.86, 0.6, 0.9))
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_tip)
	_body = [d1, _items, _hint, _tip]
	_apply_fold()


## Its satisfaction now (the bar eases there).
func set_value(value: float, need: float) -> void:
	_target = clampf(value / maxf(need, 0.001), 0.0, 1.0)


## The share for the fine pack (its blue mark).
func set_almost(share: float) -> void:
	if _meter != null:
		_meter.set(&"almost", share)


## The seconds left before it goes (red in the last 20).
func set_time_left(seconds: int) -> void:
	if _time == null:
		return
	var sec: int = maxi(0, seconds)
	_time.text = "%d:%02d" % [sec / 60, sec % 60]
	_time.add_theme_color_override(&"font_color", Color(1.0, 0.45, 0.4) if sec <= 20 else Color(1.0, 0.95, 0.88))


## A little bounce of the card (a click on the giant counted).
func bounce() -> void:
	if _card == null:
		return
	_card.pivot_offset = _card.size * Vector2(0.5, 1.0)
	var tw := _card.create_tween()
	tw.tween_property(_card, "scale", Vector2.ONE * 1.04, 0.06)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.1)


## The card's place: centred over the giant's head on the screen, kept inside the screen and above the bottom bar.
func _place_card() -> void:
	if _card == null:
		return
	# D1330 (the owner: "I change my mind: put it fixed at the right bottom"): no longer over the giant; at the bottom
	# right, just left of the toolkit's button (the dock), its bottom on the screen's
	var screen: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2.ZERO
	if screen == Vector2.ZERO:
		return
	var sz: Vector2 = _card.get_combined_minimum_size()
	_card.size = sz
	var right: float = screen.x - EDGE
	var dock: Control = _dock_button()
	if dock != null:
		right = dock.get_global_rect().position.x - EDGE
	var pos := Vector2(right - sz.x, screen.y - sz.y - EDGE)
	pos.x = maxf(EDGE, pos.x)
	pos.y = maxf(EDGE, pos.y)
	_card.position = pos
	_card.visible = true


var _dock: Control


## The HUD's toolkit button row at the bottom right (its "Dock", the row at its foot), or null.
func _dock_button() -> Control:
	if _dock != null and is_instance_valid(_dock) and _dock.is_visible_in_tree():
		return _dock
	_dock = null
	var d: Node = get_tree().root.find_child("Dock", true, false) if get_tree() != null else null
	if d is Control and (d as Control).is_visible_in_tree() and d.get_child_count() > 0:
		var foot: Node = d.get_child(d.get_child_count() - 1)
		if foot is Control:
			_dock = foot
	return _dock


## Folded: the face, name, time and the bar; open: the goods and the words too.
func _apply_fold() -> void:
	for c: Control in _body:
		c.visible = not folded
	_fold.text = "▸" if folded else "▾"
	_fold.tooltip_text = tr("Open") if folded else tr("Minimise")


func _divider() -> Control:
	var d := ColorRect.new()
	d.color = Color(GOLD, 0.18)
	d.custom_minimum_size = Vector2(1, TILE.y - 12)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return d


static var _round: ShaderMaterial


## The portrait cut to a circle with a thin warm ring.
static func _round_material() -> ShaderMaterial:
	if _round != null:
		return _round
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	vec2 p = UV - vec2(0.5);
	float d = length(p);
	vec4 c = texture(TEXTURE, UV);
	vec4 bg = vec4(0.16, 0.12, 0.24, 1.0);
	c = mix(bg, c, c.a);
	vec4 ring = vec4(1.0, 0.82, 0.48, 0.9);
	c = mix(c, ring, smoothstep(0.43, 0.45, d));
	c.a *= 1.0 - smoothstep(0.48, 0.5, d);
	COLOR = c;
}"""
	_round = ShaderMaterial.new()
	_round.shader = sh
	return _round


## Its picture, its name and the night's strength.
func set_giant(name_text: String, strength_text: String, portrait: Texture2D, strength: int = 1) -> void:
	_title.text = name_text
	_sub.text = strength_text
	_pic.texture = portrait
	var chip := StyleBoxFlat.new()  # (calm green, normal amber, strong red)
	chip.bg_color = [Color(0.3, 0.6, 0.38), Color(0.78, 0.55, 0.2), Color(0.8, 0.28, 0.26)][clampi(strength, 0, 2)]
	chip.set_corner_radius_all(8)
	chip.content_margin_left = 7
	chip.content_margin_right = 7
	chip.content_margin_top = 0
	chip.content_margin_bottom = 1
	_chip.add_theme_stylebox_override(&"panel", chip)


## (older callers: the satisfaction, as set_value)
func set_meter(value: float, need: float) -> void:
	set_value(value, need)


## The liked items: [[id, have, favourite]]; the picked one outlined.
func set_items(list: Array) -> void:
	for c: Node in _items.get_children():
		c.queue_free()
	for e: Array in list:
		_items.add_child(_tile(String(e[0]), int(e[1]), bool(e[2])))


## One good: a square tile, its picture in the middle, its count in a badge at the bottom right, a star at the top
## left for a favourite.
func _tile(id: String, have: int, favourite: bool) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = TILE
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = have <= 0
	b.tooltip_text = tr("Feed it: %s") % Icons.name_of(id) + ("  ·  " + tr("Favourite") if favourite else "")
	var picked_now: bool = false  # (D1152: a click feeds it at once: nothing stays picked)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(1, 1, 1, 0.1 if state == "hover" else 0.05)
		st.set_corner_radius_all(9)
		st.border_color = GOLD if picked_now else Color(1, 1, 1, 0.3 if state == "hover" else 0.12)
		st.set_border_width_all(2 if picked_now else 1)
		if state == "focus":
			st.draw_center = false
			st.set_border_width_all(0)
		b.add_theme_stylebox_override(state, st)
	var pic := TextureRect.new()
	pic.texture = Icons.best(id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 6
	pic.offset_top = 4
	pic.offset_right = -6
	pic.offset_bottom = -8
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var count: Label = UiStyle.label(str(have), 8, Color(1, 1, 1) if have > 0 else Color(1, 1, 1, 0.6))
	count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var badge := PanelContainer.new()
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(0.12, 0.08, 0.18, 0.95) if have > 0 else Color(0.3, 0.12, 0.12, 0.95)
	bs.set_corner_radius_all(8)
	bs.content_margin_left = 5
	bs.content_margin_right = 5
	bs.content_margin_top = 0
	bs.content_margin_bottom = 1
	badge.add_theme_stylebox_override(&"panel", bs)
	badge.add_child(count)
	badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
	badge.offset_right = -3
	badge.offset_bottom = -3
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(badge)
	if favourite:
		var star: Label = UiStyle.label(STAR, 9, GOLD)
		star.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		star.position = Vector2(5, 1)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(star)
	if have <= 0:
		b.modulate = Color(1, 1, 1, 0.45)
	b.pressed.connect(func() -> void:
		_selected = id
		picked.emit(id))
	return b


## D1131: the bell's button: shown when a temple stands; its wait in seconds (0 ready).
## (D1152: the bell is over the shrine or temple the giant is near, not here; kept so older callers do nothing)
func set_bell(_shown: bool, _wait: int) -> void:
	pass


func selected() -> String:
	return _selected


func _process(delta: float) -> void:
	_place_card()
	if _meter != null and absf(_share - _target) >= 0.001:
		_share = move_toward(_share, _target, delta * 0.6)
		_meter.set(&"share", _share)
		_meter.queue_redraw()
	if _tip == null or not _tip.visible:
		return
	_tip_at += delta
	if _tip_at >= 6.0:  # (D1168: the next tip)
		_tip_at = 0.0
		_tip_i = (_tip_i + 1) % TIPS.size()
		_tip.text = tr(TIPS[_tip_i])
