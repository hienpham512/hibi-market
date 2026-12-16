class_name HintPointer
extends Control
## Polish-04 #38: the chapter hint's pointer at a button or card: a soft glowing ring round the target and a gold arrow
## bobbing just above it, pointing down; it follows the target and fades after `seconds`. Mouse-transparent.

const GOLD: Color = Color(1.0, 0.82, 0.42)

var target: Control
var seconds: float = 6.0
var _t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 50


func _process(delta: float) -> void:
	_t += delta
	if target == null or not is_instance_valid(target) or _t > seconds:
		queue_free()
		return
	modulate.a = clampf((seconds - _t) * 2.0, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	if target == null or not is_instance_valid(target):
		return
	var r: Rect2 = target.get_global_rect()
	r.position -= get_global_rect().position
	var pulse: float = 0.5 + 0.5 * sin(_t * 3.2)
	# D964 (the owner: "make the pointer and the suggested button look better, fitting the game"): the lantern-night
	# look: a soft warm halo shaped to the button (round, a pill, a card), breathing, with a crisp cream edge
	var corner: float = minf(r.size.x, r.size.y) * 0.5 if minf(r.size.x, r.size.y) < 64.0 else 14.0  # (a card: soft corners)
	for i: int in 4:
		var grow: float = 3.0 + i * 4.0 + pulse * 3.0
		_rounded(r.grow(grow), corner + grow, Color(AMBER, (0.42 - i * 0.09) * (0.65 + 0.35 * pulse)), 4.0)
	_rounded(r.grow(2.0), corner + 2.0, Color(CREAM, 0.85), 2.0)
	# the arrow: rounded, outlined in sumi brown, cream to amber, its soft shadow under it; bobbing gently
	var bob: float = sin(_t * 3.0) * 6.0
	var c: Vector2 = r.get_center()
	var up: bool = r.position.y - 64.0 < 20.0  # (no room above: under it, pointing up)
	var tip := Vector2(c.x, (r.end.y + 10.0 + bob) if up else (r.position.y - 10.0 + bob))
	var d: float = 1.0 if up else -1.0  # (the way from the tip into the arrow's body)
	var pts := PackedVector2Array([tip, tip + Vector2(-17, 21 * d), tip + Vector2(-7, 21 * d), tip + Vector2(-7, 42 * d),
		tip + Vector2(7, 42 * d), tip + Vector2(7, 21 * d), tip + Vector2(17, 21 * d)])
	var shadow := PackedVector2Array()
	for p: Vector2 in pts:
		shadow.append(p + Vector2(2.5, 3.5))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.28))
	draw_polyline(pts + PackedVector2Array([pts[0]]), INK, 5.0, true)
	var cols := PackedColorArray()
	for p: Vector2 in pts:
		cols.append(CREAM.lerp(AMBER, clampf(absf(p.y - tip.y) / 42.0, 0.0, 1.0)))
	draw_polygon(pts, cols)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(INK, 0.9), 2.0, true)


const AMBER: Color = Color(1.0, 0.66, 0.30)
const CREAM: Color = Color(1.0, 0.95, 0.80)
const INK: Color = Color(0.22, 0.13, 0.08)
var _box: StyleBoxFlat


## An outline with rounded corners (a circle round a round button, a pill round a tab, soft corners round a card).
func _rounded(rect: Rect2, radius: float, colour: Color, width: float) -> void:
	if _box == null:
		_box = StyleBoxFlat.new()
		_box.draw_center = false
		_box.anti_aliasing = true
	_box.border_color = colour
	_box.set_border_width_all(int(width))
	_box.set_corner_radius_all(int(minf(radius, minf(rect.size.x, rect.size.y) * 0.5)))
	draw_style_box(_box, rect)
