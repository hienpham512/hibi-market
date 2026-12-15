class_name WashiPage
extends Control
## D802 (the owner: "redraw the collection books, make them look like Japanese art"): a collection book's page dressed
## as old washi paper: warm fibred paper, a thin double ink frame with folded corner mounts, and, once found, a red
## hanko seal (済). Laid over a CatalogWindow card, under its picture and words; never takes a click.

const PAPER: Color = Color(0.94, 0.89, 0.78)
const PAPER_DARK: Color = Color(0.86, 0.79, 0.65)
const INK: Color = Color(0.22, 0.15, 0.1)
const SEAL: Color = Color(0.74, 0.16, 0.12)

var found: bool = false
var seed_n: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # (D807: the card's whole size)
	resized.connect(queue_redraw)  # (D807: drawn again once the card has its size: it was drawn at none)


func _draw() -> void:
	if size.x < 20.0 or size.y < 20.0:
		return
	var r := Rect2(Vector2(3, 3), size - Vector2(6, 6))
	draw_rect(r, PAPER if found else PAPER_DARK.darkened(0.1))
	# paper fibres: short soft strokes, the same on each draw
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	for k: int in 46:
		var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
		var d := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(4.0, 12.0)
		draw_line(p, p + d, Color(INK, 0.06), 1.0, true)
	# a soft darker edge, as old paper
	for k: int in 4:
		draw_rect(r.grow(-k), Color(0.55, 0.42, 0.25, 0.08 - k * 0.018), false, 1.0)
	# the double ink frame
	draw_rect(r.grow(-6), Color(INK, 0.7), false, 1.4)
	draw_rect(r.grow(-9), Color(INK, 0.35), false, 0.8)
	# folded corner mounts (dark triangles, as photo-album corners)
	var m: float = 14.0
	var c: Color = Color(0.32, 0.2, 0.14, 0.85)
	var a: Rect2 = r.grow(-4)
	draw_colored_polygon(PackedVector2Array([a.position, a.position + Vector2(m, 0), a.position + Vector2(0, m)]), c)
	draw_colored_polygon(PackedVector2Array([Vector2(a.end.x, a.position.y), Vector2(a.end.x - m, a.position.y), Vector2(a.end.x, a.position.y + m)]), c)
	draw_colored_polygon(PackedVector2Array([Vector2(a.position.x, a.end.y), Vector2(a.position.x + m, a.end.y), Vector2(a.position.x, a.end.y - m)]), c)
	draw_colored_polygon(PackedVector2Array([a.end, a.end - Vector2(m, 0), a.end - Vector2(0, m)]), c)
	if found:  # the hanko: a red square seal with 済, a little turned, low on the right (the card's "i" is top right)
		var s: float = 22.0
		var at := Vector2(r.end.x - s - 22, r.end.y - s - 10)
		draw_set_transform(at + Vector2(s, s) / 2.0, -0.12)
		draw_rect(Rect2(-Vector2(s, s) / 2.0, Vector2(s, s)), Color(SEAL, 0.88))
		draw_rect(Rect2(-Vector2(s, s) / 2.0 + Vector2(2, 2), Vector2(s - 4, s - 4)), Color(1, 0.92, 0.85, 0.6), false, 1.0)
		var font: Font = get_theme_font(&"font", &"Label")  # (D807: the game's font, which has kanji)
		draw_string(font, Vector2(-7, 5), "済", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.95, 0.9))
		draw_set_transform(Vector2.ZERO)
