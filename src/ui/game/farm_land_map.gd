class_name FarmLandMap
extends Control
## D812 (the owner: "like the market's land office: clicking land not bought yet opens it, the land as parts"): the
## farm from above (a live picture of it), its land drawn over it: yours outlined green, each meadow for sale in gold
## (its price), one not open yet in grey (its level); the chosen one bright. A click on a part picks it.

signal picked(id: String)

const YOURS: Color = Color(0.55, 0.9, 0.55)
const SALE: Color = Color(1.0, 0.82, 0.45)
const LATER: Color = Color(0.7, 0.7, 0.72)

var photo: Texture2D
var area: Rect2 = Rect2()           # the world shown (x, z)
var parts: Dictionary = {}          # id -> {rect: Rect2, state: "yours" / "sale" / "later", label: String}
var selected: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _to_map(p: Vector2) -> Vector2:
	return (p - area.position) / area.size * size


func _to_world(p: Vector2) -> Vector2:
	return area.position + p / size * area.size


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.16, 0.1))
	if photo != null:
		draw_texture_rect(photo, Rect2(Vector2.ZERO, size), false)
	var font: Font = get_theme_font(&"font", &"Label")
	for id: Variant in parts:
		var e: Dictionary = parts[id]
		var r := Rect2(_to_map((e.rect as Rect2).position), (e.rect as Rect2).size / area.size * size)
		var c: Color = YOURS if e.state == "yours" else (SALE if e.state == "sale" else LATER)
		var chosen: bool = String(id) == selected
		draw_rect(r, Color(c, 0.22 if chosen else (0.06 if e.state == "yours" else 0.14)))
		draw_rect(r, Color(c, 1.0 if chosen else 0.8), false, 4.0 if chosen else 2.0)
		var text: String = String(e.label)
		if not text.is_empty() and font != null:
			var fs: int = 14
			var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var at: Vector2 = r.get_center() + Vector2(-tw / 2.0, fs * 0.35)
			draw_rect(Rect2(at + Vector2(-6, -fs - 2), Vector2(tw + 12, fs + 8)), Color(0.05, 0.05, 0.1, 0.7))
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.45, 0.32, 0.18), false, 4.0)


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var w: Vector2 = _to_world(mb.position)
	for id: Variant in parts:
		if (parts[id].rect as Rect2).has_point(w):
			selected = String(id)
			queue_redraw()
			picked.emit(selected)
			accept_event()
			return
