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


func _ready() -> void:
	layer = 18
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -132  # (above the bottom bar, never over it)
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override(&"separation", 4)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom)
	_hint = UiStyle.label(tr("Click a good to feed it (no food: click the giant, slowly)"), 9, Color(UiPanel.TEXT, 0.85))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override(&"font_outline_color", Color(0.04, 0.03, 0.07, 0.9))
	_hint.add_theme_constant_override(&"outline_size", 5)
	bottom.add_child(_hint)
	var strip := PanelContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_STOP
	strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.12, 0.88)
	sb.border_color = Color(GOLD, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	strip.add_theme_stylebox_override(&"panel", sb)
	bottom.add_child(strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 7)
	strip.add_child(row)
	_fold = UiStyle.button("", 9)  # (D1147: fold or open the strip)
	_fold.focus_mode = Control.FOCUS_NONE
	_fold.flat = true
	_fold.custom_minimum_size = Vector2(22, 22)
	_fold.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fold.pressed.connect(func() -> void:
		folded = not folded
		_apply_fold())
	row.add_child(_fold)
	# who: a round portrait, its name over the night's strength
	_pic = TextureRect.new()
	_pic.custom_minimum_size = Vector2(32, 32)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pic.material = _round_material()
	row.add_child(_pic)
	var who := VBoxContainer.new()
	who.add_theme_constant_override(&"separation", 0)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.custom_minimum_size = Vector2(80, 0)
	row.add_child(who)
	_title = UiStyle.title("", 10, Color(1.0, 0.95, 0.88))
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	who.add_child(_title)
	_sub = UiStyle.label("", 8, Color(0.82, 0.74, 1.0))
	_sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	who.add_child(_sub)
	var d1: Control = _divider()
	row.add_child(d1)
	_items = HBoxContainer.new()
	_items.add_theme_constant_override(&"separation", 4)
	row.add_child(_items)
	_tip = UiStyle.label(tr(TIPS[0]), 8, Color(1.0, 0.86, 0.6, 0.9))
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.add_theme_color_override(&"font_outline_color", Color(0.04, 0.03, 0.07, 0.9))
	_tip.add_theme_constant_override(&"outline_size", 5)
	bottom.add_child(_tip)
	bottom.move_child(_tip, 1)
	_body = [d1, _items, _hint, _tip]
	_apply_fold()


## Folded: only the fold button, the face and the name; open: everything.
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
func set_giant(name_text: String, strength_text: String, portrait: Texture2D) -> void:
	_title.text = name_text
	_sub.text = strength_text
	_pic.texture = portrait


## (D1138: the satisfaction is GiantMeter's, over the giant's head; kept so older callers do nothing)
func set_meter(_value: float, _need: float) -> void:
	pass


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
	if _tip == null or not _tip.visible:
		return
	_tip_at += delta
	if _tip_at >= 6.0:  # (D1168: the next tip)
		_tip_at = 0.0
		_tip_i = (_tip_i + 1) % TIPS.size()
		_tip.text = tr(TIPS[_tip_i])
