class_name GiantMeter
extends Node3D
## D1138, D1139 (the owner: "a health bar to know when it is done"; then "make the bar look better, more professional"):
## the giant's satisfaction over its head as a small game panel, drawn with the game's own UI (a SubViewport shown on a
## camera-facing sprite, over the world): its name and the night's strength, a countdown to its time-out (red at the
## end), and a rounded glossy bar that fills as it eats, red to amber to green, its percent inside, a blue mark at the
## share for the fine pack and a pink one at the end for the grand pack. It moves, grows and floats with the giant
## (a child of it). A view only: GiantEvent sets its values.

const W: int = 560
const H: int = 150
const PIXEL_SIZE: float = 0.0078  # (about 4.4 m wide over a giant twice its size)
const PRIORITY: int = 40  # (D1171, the owner: "the health bar always on top": over every sign and ring)
const EMPTY: Color = Color(0.9, 0.33, 0.26)
const HALF: Color = Color(1.0, 0.72, 0.3)
const FULL: Color = Color(0.42, 0.86, 0.46)
const FINE: Color = Color(0.48, 0.74, 1.0)    # (PackCard's colours)
const GRAND: Color = Color(1.0, 0.62, 0.86)
const GOLD: Color = Color(1.0, 0.82, 0.48)

## Set before it enters the tree.
var height: float = 3.0
## D1207 (the owner: "with Ōgama on top of the shop the bar should be on top of him too: stick to the giant"): the
## float its height was set for; the bar rises and falls with the giant's own float (a hop, sitting on a roof).
var base_float: float = 0.0
var giant_name: String = ""
var strength: int = 1
var almost: float = 0.6
## D1321 (the owner: "combine the health bar and the goods bar together on top of the giant"): GiantBar draws it all
## over the giant now; this stays as the point over its head that the panel follows (no picture of its own).
var show_sprite: bool = true

var _vp: SubViewport
var _sprite: Sprite3D
var _bar: Control
var _time: Label
var _share: float = 0.0
var _target: float = 0.0


func _ready() -> void:
	name = "GiantMeter"
	position = Vector3(0, height, 0)
	if not show_sprite:
		return
	_vp = SubViewport.new()
	_vp.size = Vector2i(W, H)
	_vp.transparent_bg = true
	_vp.gui_disable_input = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_vp.add_child(_build())
	_sprite = Sprite3D.new()
	_sprite.texture = _vp.get_texture()
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.no_depth_test = true
	_sprite.render_priority = PRIORITY
	_sprite.pixel_size = PIXEL_SIZE
	_sprite.shaded = false
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_sprite)


func _build() -> Control:
	var root := MarginContainer.new()
	root.size = Vector2(W, H)
	for side: String in ["left", "right", "top", "bottom"]:
		root.add_theme_constant_override("margin_" + side, 10)
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.08, 0.06, 0.14, 0.9)
	box.border_color = Color(GOLD, 0.9)
	box.set_border_width_all(3)
	box.set_corner_radius_all(26)
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 6
	box.content_margin_left = 24
	box.content_margin_right = 24
	box.content_margin_top = 12
	box.content_margin_bottom = 14
	panel.add_theme_stylebox_override(&"panel", box)
	root.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	panel.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 12)
	col.add_child(top)
	var title := Label.new()
	title.text = giant_name
	title.add_theme_font_override(&"font", UiStyle.TITLE_FONT)
	title.add_theme_font_size_override(&"font_size", 30)
	title.add_theme_color_override(&"font_color", Color(1.0, 0.95, 0.88))
	title.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.08))
	title.add_theme_constant_override(&"outline_size", 6)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	top.add_child(title)
	top.add_child(_chip())
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var clock: TextureRect = Icons.line("clock", 30.0)
	clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(clock)
	_time = Label.new()
	_time.add_theme_font_override(&"font", UiStyle.TITLE_FONT)
	_time.add_theme_font_size_override(&"font_size", 30)
	_time.add_theme_color_override(&"font_color", Color(1.0, 0.95, 0.88))
	_time.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	top.add_child(_time)
	_bar = MeterBar.new()
	_bar.custom_minimum_size = Vector2(0, 46)
	_bar.set(&"almost", almost)
	col.add_child(_bar)
	return root


## The night's strength as a small coloured chip (calm green, normal amber, strong red).
func _chip() -> Control:
	var chip := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = [Color(0.3, 0.6, 0.38), Color(0.78, 0.55, 0.2), Color(0.8, 0.28, 0.26)][clampi(strength, 0, 2)]
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 2
	sb.content_margin_bottom = 3
	chip.add_theme_stylebox_override(&"panel", sb)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := Label.new()
	l.text = GameLanguage.t(String(GiantRules.STRENGTH_WORDS[clampi(strength, 0, 2)]))
	l.add_theme_font_override(&"font", UiStyle.BODY_FONT)
	l.add_theme_font_size_override(&"font_size", 20)
	l.add_theme_color_override(&"font_color", Color(1, 1, 1))
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	chip.add_child(l)
	return chip


## Its satisfaction now (the bar eases there).
func set_value(value: float, need: float) -> void:
	_target = clampf(value / maxf(need, 0.001), 0.0, 1.0)


## The seconds left before it goes.
func set_time_left(seconds: int) -> void:
	if _time == null:
		return
	var s: int = maxi(0, seconds)
	_time.text = "%d:%02d" % [s / 60, s % 60]
	_time.add_theme_color_override(&"font_color", Color(1.0, 0.45, 0.4) if s <= 20 else Color(1.0, 0.95, 0.88))


func _process(delta: float) -> void:
	var body: Node = get_parent()
	if body != null and &"float_height" in body:
		position.y = height + float(body.get(&"float_height")) - base_float
	if _bar == null or absf(_share - _target) < 0.001:
		return
	_share = move_toward(_share, _target, delta * 0.6)
	_bar.set(&"share", _share)
	_bar.queue_redraw()


## The bar itself: a rounded dark track, the fill in the share's colour with a gloss over its top half, the "almost"
## mark (blue diamond) and the end mark (pink diamond), the percent inside ("Full!" at the end).
class MeterBar:
	extends Control
	var share: float = 0.0
	var almost: float = 0.6
	var font_size: int = 26  # (D1321: smaller in the panel over the giant)
	var diamond: float = 9.0

	func _draw() -> void:
		var r: Rect2 = Rect2(Vector2(0, diamond * 0.9), Vector2(size.x, size.y - diamond * 0.9))
		var rad: float = r.size.y * 0.5
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0.03, 0.02, 0.06, 0.95)
		track.border_color = Color(1.0, 0.86, 0.6, 0.55)
		track.set_border_width_all(2)
		track.set_corner_radius_all(int(rad))
		draw_style_box(track, r)
		var inner: Rect2 = r.grow(-maxf(2.0, r.size.y * 0.09))
		var w: float = inner.size.x * share
		if w > 2.0:
			var c: Color = EMPTY.lerp(HALF, share * 2.0) if share < 0.5 else HALF.lerp(FULL, (share - 0.5) * 2.0)
			var fill := StyleBoxFlat.new()
			fill.bg_color = c
			fill.set_corner_radius_all(int(inner.size.y * 0.5))
			draw_style_box(fill, Rect2(inner.position, Vector2(maxf(w, inner.size.y), inner.size.y)))
			var gloss := StyleBoxFlat.new()  # (a soft light along its top)
			gloss.bg_color = Color(1, 1, 1, 0.22)
			gloss.set_corner_radius_all(int(inner.size.y * 0.25))
			draw_style_box(gloss, Rect2(inner.position + Vector2(inner.size.y * 0.3, 3), Vector2(maxf(w - inner.size.y * 0.6, 2.0), inner.size.y * 0.32)))
		for mark: Array in [[almost, FINE], [1.0, GRAND]]:  # (the packs' marks: fine at "almost", grand at full)
			var x: float = inner.position.x + inner.size.x * float(mark[0]) - (diamond * 0.66 if float(mark[0]) >= 1.0 else 0.0)
			var col: Color = mark[1]
			draw_line(Vector2(x, inner.position.y + 2), Vector2(x, inner.end.y - 2), Color(col, 0.85), maxf(2.0, diamond / 3.0))
			var d: float = diamond
			draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + d, d), Vector2(x, d * 2), Vector2(x - d, d)]), col)
		var pct: int = int(round(share * 100.0))
		var words: String = GameLanguage.t("Full!") if pct >= 100 else "%d%%" % pct
		var font: Font = UiStyle.TITLE_FONT
		var fs: int = font_size
		var tw: Vector2 = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var at := Vector2(r.position.x + (r.size.x - tw.x) * 0.5, r.position.y + r.size.y * 0.5 + fs * 0.36)
		draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(3, fs / 4), Color(0.05, 0.03, 0.08))
		draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.97, 0.92))
