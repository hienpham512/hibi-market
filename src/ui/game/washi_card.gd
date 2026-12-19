class_name WashiCard
extends RefCounted
## D1195 (the owner: "the reward pack's card and the thief's bag should look Japanese, like the reward packs to pick"):
## the pack picker's (PackPick) look for any reward card: cream washi paper, an edge of the pack's colour, a fine ink
## line inside, the name on a band of its colour, ink words, a red seal at its foot.

const PAPER := Color(0.97, 0.93, 0.84)
const INK := Color(0.16, 0.11, 0.08)


## The card: returns its inner box (add the words to it); the whole card is its parent's parent (the outer panel).
static func make(colour: Color, width: float) -> VBoxContainer:
	var outer := PanelContainer.new()
	outer.custom_minimum_size = Vector2(width, 0)
	outer.mouse_filter = Control.MOUSE_FILTER_STOP
	var box := StyleBoxFlat.new()
	box.bg_color = PAPER
	box.border_color = colour.darkened(0.15)
	box.set_border_width_all(5)
	box.set_corner_radius_all(12)
	box.shadow_color = Color(colour, 0.45)
	box.shadow_size = 16
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	outer.add_theme_stylebox_override(&"panel", box)
	var ink := PanelContainer.new()  # (a fine ink line inside the edge, as on a printed card)
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ib := StyleBoxFlat.new()
	ib.draw_center = false
	ib.border_color = Color(INK, 0.35)
	ib.set_border_width_all(1)
	ib.set_corner_radius_all(8)
	ib.content_margin_left = 16
	ib.content_margin_right = 16
	ib.content_margin_top = 12
	ib.content_margin_bottom = 12
	ink.add_theme_stylebox_override(&"panel", ib)
	outer.add_child(ink)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	ink.add_child(col)
	return col


## The card's whole panel (to pop it in, to scale it) from its inner box.
static func outer_of(col: VBoxContainer) -> Control:
	return col.get_parent().get_parent() as Control


## Its name on a band of its colour, ink words.
static func band(text: String, colour: Color) -> PanelContainer:
	var b := PanelContainer.new()
	var bb := StyleBoxFlat.new()
	bb.bg_color = colour.darkened(0.05)
	bb.set_corner_radius_all(6)
	bb.content_margin_top = 5
	bb.content_margin_bottom = 5
	b.add_theme_stylebox_override(&"panel", bb)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: Label = UiStyle.title(text, 15)
	l.add_theme_color_override(&"font_color", INK)
	l.add_theme_constant_override(&"outline_size", 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.add_child(l)
	return b


## A red seal (吉, 中吉, 大吉, 捕…) at the right of a row of its own.
static func seal_row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := Seal.new()
	s.text = text
	s.custom_minimum_size = Vector2(34.0 + 22.0 * (text.length() - 1), 34)
	s.rotation = -0.06
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(s)
	return row


## Ink words on the paper (any label made for the dark windows, recoloured).
static func ink(l: Label, alpha: float = 1.0) -> Label:
	l.add_theme_color_override(&"font_color", Color(INK, alpha))
	l.add_theme_constant_override(&"outline_size", 0)
	return l


class Seal extends Control:
	var text: String = ""

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.78, 0.18, 0.13), true)
		draw_rect(r.grow(-3.0), Color(1, 0.92, 0.86, 0.85), false, 1.5)
		var font: Font = UiStyle.TITLE_FONT
		var fs: int = int(size.y * 0.6)
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2((size.x - tw) * 0.5, size.y * 0.5 + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.95, 0.9))
