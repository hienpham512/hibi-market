class_name WashiPanel
extends PanelContainer
## The interface's panels in washi and lacquer (D72, the owner's choice): a window (washi paper in a dark lacquered
## frame with a gold line and gold corner fittings), a small window (the same, slimmer: bubbles, the goals card), a
## plaque (dark lacquer with a gold rim: counters, clock, dock, messages) or a noren (indigo cloth: section titles).
## The pieces are drawn by tools/ui/make_washi_ui.py (assets/ui/washi).

const DIR: String = "res://assets/ui/washi/"
## kind -> [texture, slice margin, content padding (l, t, r, b)]
const KINDS: Dictionary = {
	&"window": ["window.png", 22, Vector4(22, 18, 22, 20)],
	&"small": ["window_small.png", 16, Vector4(16, 12, 16, 14)],
	&"plaque": ["plaque.png", 15, Vector4(12, 7, 14, 8)],
	&"noren": ["noren.png", 8, Vector4(14, 7, 14, 10)],
}
## Text on lacquer and on cloth: warm cream-gold; on washi: ink brown.
const ON_LACQUER: Color = Color("f6e3b0")
const ON_WASHI: Color = Color("3e2a1e")

var kind: StringName = &"window"
var pad: Vector4 = Vector4(-1, -1, -1, -1)


static func make(panel_kind: StringName = &"window", padding: Vector4 = Vector4(-1, -1, -1, -1)) -> WashiPanel:
	var p := WashiPanel.new()
	p.kind = panel_kind
	p.pad = padding
	return p


static func style(panel_kind: StringName, padding: Vector4 = Vector4(-1, -1, -1, -1)) -> StyleBoxTexture:
	var spec: Array = KINDS.get(panel_kind, KINDS[&"window"])
	var box := StyleBoxTexture.new()
	box.texture = load(DIR + String(spec[0])) as Texture2D
	var m: float = float(spec[1])
	box.texture_margin_left = m
	box.texture_margin_top = m
	box.texture_margin_right = m
	box.texture_margin_bottom = m
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	var c: Vector4 = padding if padding.x >= 0.0 else spec[2]
	box.content_margin_left = c.x
	box.content_margin_top = c.y
	box.content_margin_right = c.z
	box.content_margin_bottom = c.w
	return box


func _ready() -> void:
	add_theme_stylebox_override(&"panel", style(kind, pad))
