class_name PaperPanel
extends PanelContainer
## The interface's hand-drawn panels (D73, the owner: "like Spiritfarer"; lighter, colours from the world): light
## watercolour paper in a gently wobbly shape with a thin ink outline and a soft shadow. Kinds: "sheet" (windows,
## the story box), "small" (bubbles, the goals list), "tag" (counters, the clock, messages) and "title" (a muted sage
## tag for section titles). Drawn by tools/ui/make_paper_ui.py (assets/ui/paper).

const DIR: String = "res://assets/ui/paper/"
## kind -> [texture, slice margin, content padding (l, t, r, b)]
const KINDS: Dictionary = {
	&"sheet": ["sheet.png", 34, Vector4(26, 20, 26, 24)],
	&"small": ["sheet_small.png", 28, Vector4(18, 14, 18, 16)],
	&"tag": ["tag.png", 22, Vector4(14, 8, 16, 9)],
	&"title": ["title_tag.png", 18, Vector4(14, 5, 14, 7)],
}
const INK: Color = Color("4a382e")
const ON_TITLE: Color = Color("f6f1e4")

var kind: StringName = &"sheet"
var pad: Vector4 = Vector4(-1, -1, -1, -1)


static func make(panel_kind: StringName = &"sheet", padding: Vector4 = Vector4(-1, -1, -1, -1)) -> PaperPanel:
	var p := PaperPanel.new()
	p.kind = panel_kind
	p.pad = padding
	return p


static func style(panel_kind: StringName, padding: Vector4 = Vector4(-1, -1, -1, -1)) -> StyleBoxTexture:
	var spec: Array = KINDS.get(panel_kind, KINDS[&"sheet"])
	var box := StyleBoxTexture.new()
	box.texture = load(DIR + String(spec[0])) as Texture2D
	var m: float = float(spec[1])
	for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_texture_margin(side, m)
	var c: Vector4 = padding if padding.x >= 0.0 else spec[2]
	box.content_margin_left = c.x
	box.content_margin_top = c.y
	box.content_margin_right = c.z
	box.content_margin_bottom = c.w
	return box


func _ready() -> void:
	add_theme_stylebox_override(&"panel", style(kind, pad))
