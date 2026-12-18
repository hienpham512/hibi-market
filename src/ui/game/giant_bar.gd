class_name GiantBar
extends CanvasLayer
## D1126 (docs/events.md Phase 2), D1144 (the owner's screenshot: "this bar needs fixing: minimal and more orderly"):
## while a giant spirit visits, one slim strip at the bottom: its round portrait with its name and the night's
## strength; the liked goods the player has as even square tiles (picture, the count in a corner badge, a star on
## favourites; the picked one outlined in gold, the empty ones faded); Feed and the temple bell (an icon, its wait when
## resting) the tiles' height. A small line over the strip says what to do. Its satisfaction and time are the meter
## over its head (GiantMeter). A view only: GiantEvent owns the rules side.

signal picked(item: String)
signal feed_pressed
signal bell_pressed  # (D1131: the temple bell)

const COLOUR: Color = Color(0.62, 0.46, 0.84)
const TILE: Vector2 = Vector2(60, 60)
const GOLD: Color = Color(1.0, 0.82, 0.48)

var _items: HBoxContainer
var _feed: Button
var _selected: String = ""
var _title: Label
var _sub: Label
var _pic: TextureRect
var _bell: Button
var _hint: Label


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
	_hint = UiStyle.label(tr("Pick, then click the giant"), 10, Color(UiPanel.TEXT, 0.85))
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
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	strip.add_theme_stylebox_override(&"panel", sb)
	bottom.add_child(strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	strip.add_child(row)
	# who: a round portrait, its name over the night's strength
	_pic = TextureRect.new()
	_pic.custom_minimum_size = Vector2(44, 44)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pic.material = _round_material()
	row.add_child(_pic)
	var who := VBoxContainer.new()
	who.add_theme_constant_override(&"separation", 0)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.custom_minimum_size = Vector2(110, 0)
	row.add_child(who)
	_title = UiStyle.title("", 12, Color(1.0, 0.95, 0.88))
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	who.add_child(_title)
	_sub = UiStyle.label("", 9, Color(0.82, 0.74, 1.0))
	_sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	who.add_child(_sub)
	row.add_child(_divider())
	_items = HBoxContainer.new()
	_items.add_theme_constant_override(&"separation", 6)
	row.add_child(_items)
	row.add_child(_divider())
	_feed = UiStyle.button(tr("Feed"), 12)
	UiStyle.kind(_feed, &"primary")
	_feed.focus_mode = Control.FOCUS_NONE
	_feed.custom_minimum_size = Vector2(84, TILE.y)
	_feed.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_feed.tooltip_text = tr("Give it enough at once (favourites first)")
	_feed.pressed.connect(func() -> void: feed_pressed.emit())
	row.add_child(_feed)
	_bell = UiStyle.button("", 11)  # (D1131: a temple standing: a strong push, a long cooldown)
	_bell.focus_mode = Control.FOCUS_NONE
	_bell.icon = Icons.line_texture("bell")
	_bell.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bell.add_theme_constant_override(&"icon_max_width", 26)
	_bell.custom_minimum_size = Vector2(TILE.y, TILE.y)
	_bell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bell.tooltip_text = tr("Ring the bell") + "\n" + tr("The temple bell pushes the giant back (it does not fill its meter)")
	_bell.pressed.connect(func() -> void: bell_pressed.emit())
	_bell.visible = false
	row.add_child(_bell)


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
	_feed.disabled = list.all(func(e: Array) -> bool: return int(e[1]) <= 0)


## One good: a square tile, its picture in the middle, its count in a badge at the bottom right, a star at the top
## left for a favourite.
func _tile(id: String, have: int, favourite: bool) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = TILE
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = have <= 0
	b.tooltip_text = Icons.name_of(id) + ("  ·  " + tr("Favourite") if favourite else "")
	var picked_now: bool = id == _selected and have > 0
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(1, 1, 1, 0.1 if state == "hover" else 0.05)
		st.set_corner_radius_all(12)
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
	pic.offset_left = 9
	pic.offset_top = 7
	pic.offset_right = -9
	pic.offset_bottom = -11
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var count: Label = UiStyle.label("%d" % have, 9, Color(1, 1, 1) if have > 0 else Color(1, 1, 1, 0.6))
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
		var star: Label = UiStyle.label("★", 11, GOLD)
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
func set_bell(shown: bool, wait: int) -> void:
	_bell.visible = shown
	_bell.disabled = wait > 0
	_bell.text = "" if wait <= 0 else "%ds" % wait


func selected() -> String:
	return _selected
