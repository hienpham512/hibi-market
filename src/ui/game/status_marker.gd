class_name StatusMarker
extends Control
## Polish-05 §13, D1301: a challenge's status, the same marker on the Challenges button and on each challenge row.
## Each has its own shape, not only its colour (colour-blind players):
##   NEW      a small white dot (a round shape)
##   URGENT   an orange diamond that pulses, with the time left beside it ("4m")
##   CLAIM    a gold round badge with a ✓
## An ongoing challenge has no marker (its row shows its count, 3/5). The most urgent one wins on the button.

enum Kind { NONE, NEW, URGENT, CLAIM }

const WHITE: Color = Color(0.96, 0.95, 0.9)
const ORANGE: Color = Color(1.0, 0.56, 0.16)
const GOLD: Color = Color(1.0, 0.82, 0.36)

var kind: int = Kind.NONE
var text: String = ""
var _t: float = 0.0


## The marker for this status ("" text: no timer). Anchored to the top-right corner of its parent.
static func make(k: int, words: String = "") -> StatusMarker:
	var m := StatusMarker.new()
	m.kind = k
	m.text = words
	m.name = "StatusMarker"
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.custom_minimum_size = Vector2(14, 14)
	m.size = Vector2(14, 14)
	m.anchor_left = 1.0
	m.anchor_right = 1.0
	m.offset_left = -12
	m.offset_right = 2
	m.offset_top = -4
	m.offset_bottom = 10
	if not words.is_empty():
		var l: Label = UiStyle.label(words, 8, ORANGE)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.position = Vector2(-30, 0)
		l.size = Vector2(28, 14)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_child(l)
	return m


## Puts the marker on `host` (replacing one already there; NONE removes it).
static func put(host: Control, k: int, words: String = "") -> void:
	if host == null:
		return
	var old := host.get_node_or_null("StatusMarker") as StatusMarker
	if old != null:
		if old.kind == k and old.text == words:
			return
		host.remove_child(old)
		old.queue_free()
	if k != Kind.NONE:
		host.add_child(make(k, words))


## The most urgent of several: a reward to claim, then almost out of time, then new.
static func most_urgent(kinds: Array) -> int:
	for k: int in [Kind.CLAIM, Kind.URGENT, Kind.NEW]:
		if kinds.has(k):
			return k
	return Kind.NONE


func _process(delta: float) -> void:
	if kind == Kind.URGENT:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var c: Vector2 = Vector2(7, 7)
	match kind:
		Kind.NEW:
			draw_circle(c, 4.0, Color(0, 0, 0, 0.45))
			draw_circle(c, 3.2, WHITE)
		Kind.URGENT:
			var s: float = 5.5 + 0.9 * sin(_t * 6.0)
			var pts := PackedVector2Array([c + Vector2(0, -s - 1), c + Vector2(s + 1, 0), c + Vector2(0, s + 1), c + Vector2(-s - 1, 0)])
			draw_colored_polygon(pts, Color(0, 0, 0, 0.45))
			pts = PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)])
			draw_colored_polygon(pts, ORANGE)
		Kind.CLAIM:
			draw_circle(c, 7.5, Color(0, 0, 0, 0.45))
			draw_circle(c, 6.5, GOLD)
			draw_polyline(PackedVector2Array([c + Vector2(-3.2, 0.2), c + Vector2(-0.8, 2.6), c + Vector2(3.4, -2.6)]),
				Color(0.25, 0.15, 0.05), 1.8, true)
