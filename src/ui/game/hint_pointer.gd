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
	var c: Vector2 = r.get_center()
	var radius: float = maxf(r.size.x, r.size.y) * 0.5 + 6.0
	var pulse: float = 0.5 + 0.5 * sin(_t * 4.0)
	var ratio: float = r.size.x / maxf(1.0, r.size.y)
	if ratio > 1.4 or ratio < 0.7:  # (D962: a wide tab or a tall card: an outline hugging it, not a circle over its neighbours)
		var g1: Rect2 = r.grow(4.0 + pulse * 3.0)
		var g2: Rect2 = r.grow(10.0 + pulse * 5.0)
		draw_rect(g1, Color(GOLD, 0.35 + 0.3 * pulse), false, 4.0, true)
		draw_rect(g2, Color(GOLD, 0.15), false, 6.0, true)
	else:
		draw_arc(c, radius + pulse * 4.0, 0.0, TAU, 48, Color(GOLD, 0.35 + 0.3 * pulse), 4.0, true)
		draw_arc(c, radius + 10.0 + pulse * 6.0, 0.0, TAU, 48, Color(GOLD, 0.15), 6.0, true)
	var tip := Vector2(c.x, r.position.y - 6.0 - absf(sin(_t * 3.2)) * 10.0)
	if tip.y < 40.0:  # (no room above: the arrow points up from under it)
		tip = Vector2(c.x, r.end.y + 6.0 + absf(sin(_t * 3.2)) * 10.0)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-14, 20), tip + Vector2(-5, 20), tip + Vector2(-5, 36),
			tip + Vector2(5, 36), tip + Vector2(5, 20), tip + Vector2(14, 20)]), GOLD)
	else:
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-14, -20), tip + Vector2(-5, -20), tip + Vector2(-5, -36),
			tip + Vector2(5, -36), tip + Vector2(5, -20), tip + Vector2(14, -20)]), GOLD)
