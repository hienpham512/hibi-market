class_name GlassPanel
extends PanelContainer
## A frosted-glass panel (the screen behind it blurred and tinted, rounded, with a light rim and a soft shadow):
## the interface's windows, counters, dock and bubbles (docs/game-flow.md section 4). Put content in it like any
## PanelContainer; `tint` sets its colour and how see-through it is.

const SHADER: Shader = preload("res://src/ui/style/frosted_glass.gdshader")
const PAD: float = 14.0

var radius: float = 18.0
var tint: Color = Color(1.0, 0.97, 0.9, 0.62)
var margin: Vector4 = Vector4(12, 8, 12, 9)  # left, top, right, bottom


static func make(corner: float = 18.0, colour: Color = Color(1.0, 0.97, 0.9, 0.62), pad: Vector4 = Vector4(12, 8, 12, 9)) -> GlassPanel:
	var g := GlassPanel.new()
	g.radius = corner
	g.tint = colour
	g.margin = pad
	return g


func _ready() -> void:
	var box := StyleBoxEmpty.new()
	box.content_margin_left = margin.x
	box.content_margin_top = margin.y
	box.content_margin_right = margin.z
	box.content_margin_bottom = margin.w
	add_theme_stylebox_override(&"panel", box)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"tint", tint)
	mat.set_shader_parameter(&"radius", radius)
	mat.set_shader_parameter(&"pad", PAD)
	material = mat
	resized.connect(func() -> void:
		mat.set_shader_parameter(&"size", size)
		queue_redraw())


func _draw() -> void:
	(material as ShaderMaterial).set_shader_parameter(&"size", size)
	draw_rect(Rect2(Vector2(-PAD, -PAD), size + Vector2(PAD * 2.0, PAD * 2.0)), Color.WHITE)


func set_tint(colour: Color) -> void:
	tint = colour
	if material != null:
		(material as ShaderMaterial).set_shader_parameter(&"tint", colour)
