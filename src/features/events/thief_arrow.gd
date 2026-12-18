class_name ThiefArrow
extends Control
## D1117: at the edge of the screen, an arrow pointing to a running thief that is off screen (after 15 s of the chase).

const SIZE: float = 26.0
const MARGIN: float = 44.0
const FILL: Color = Color(0.86, 0.33, 0.24, 0.92)
const LINE: Color = Color(1.0, 0.95, 0.86, 0.95)

var _dir: Vector2 = Vector2.UP


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = Vector2(SIZE * 2.0, SIZE * 2.0)


## Placed on the screen's edge from `centre` along `dir` (unit), inside a screen of `screen` size.
func aim(centre: Vector2, dir: Vector2, screen: Vector2) -> void:
	_dir = dir
	var half: Vector2 = screen / 2.0 - Vector2(MARGIN, MARGIN)
	var k: float = minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	position = centre + dir * k - size / 2.0
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size / 2.0
	var side: Vector2 = Vector2(-_dir.y, _dir.x)
	var pts := PackedVector2Array([c + _dir * SIZE, c - _dir * SIZE * 0.55 + side * SIZE * 0.75, c - _dir * SIZE * 0.55 - side * SIZE * 0.75])
	draw_colored_polygon(pts, FILL)
	pts.append(pts[0])
	draw_polyline(pts, LINE, 3.0, true)
