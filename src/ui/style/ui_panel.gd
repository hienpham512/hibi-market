class_name UiPanel
extends PanelContainer
## The interface's panels (D74, the owner: "transparent, mysterious"; lantern-night look): deep night-indigo you can
## see the world through, a thin warm edge and a soft lantern glow round it; cream text. Kinds: "sheet" (windows, the
## story box), "small" (bubbles, the goals list), "tag" (counters, the clock, messages), "title" (a lantern-red tag for
## section titles). Every panel's look comes from style() here: change it in one place.

const TEXT: Color = Color("f4ecda")
const ON_TITLE: Color = Color("fff4e0")
const NIGHT: Color = Color(0.06, 0.07, 0.15)
const GLOW: Color = Color(1.0, 0.66, 0.32)

var kind: StringName = &"sheet"
var pad: Vector4 = Vector4(-1, -1, -1, -1)


static func make(panel_kind: StringName = &"sheet", padding: Vector4 = Vector4(-1, -1, -1, -1)) -> UiPanel:
	var p := UiPanel.new()
	p.kind = panel_kind
	p.pad = padding
	return p


static func style(panel_kind: StringName, padding: Vector4 = Vector4(-1, -1, -1, -1)) -> StyleBoxFlat:
	# [background alpha, corner, edge alpha, glow alpha, glow size, padding]
	var spec: Array = {
		&"sheet": [0.74, 18, 0.5, 0.22, 16, Vector4(24, 18, 24, 22)],
		&"small": [0.68, 16, 0.45, 0.2, 12, Vector4(16, 12, 16, 14)],
		&"tag": [0.56, 14, 0.35, 0.14, 8, Vector4(12, 6, 14, 7)],
		&"title": [0.0, 10, 0.0, 0.3, 8, Vector4(14, 4, 14, 5)],
	}.get(panel_kind, [0.74, 18, 0.5, 0.22, 16, Vector4(24, 18, 24, 22)])
	var box := StyleBoxFlat.new()
	box.bg_color = Color(NIGHT, float(spec[0])) if panel_kind != &"title" else Color(0.72, 0.24, 0.17, 0.88)
	box.set_corner_radius_all(int(spec[1]))
	box.border_color = Color(GLOW, float(spec[2]))
	box.set_border_width_all(1 if panel_kind == &"tag" else 2)
	if panel_kind == &"title":
		box.set_border_width_all(0)
	box.shadow_color = Color(GLOW if panel_kind != &"title" else Color(0.9, 0.3, 0.2), float(spec[3]))
	box.shadow_size = int(spec[4])
	box.anti_aliasing = true
	var c: Vector4 = padding if padding.x >= 0.0 else spec[5]
	box.content_margin_left = c.x
	box.content_margin_top = c.y
	box.content_margin_right = c.z
	box.content_margin_bottom = c.w
	return box


func _ready() -> void:
	add_theme_stylebox_override(&"panel", style(kind, pad))
