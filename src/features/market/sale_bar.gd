class_name SaleBar
extends Node3D
## D269 (the owner, 11 Dec: "show on top of the stall the progress of selling, like 80% (3 customers leaving), so a
## crowded town needs upgraded or more stalls"): over a place while people wait, a small bar filling with the sale under
## way, with how many wait and how many walked away today. A view only (GamePlay feeds it). Same world size as the
## markers (it shrinks with the zoom), drawn over the world, hidden when nobody waits.

const WIDTH: float = 1.5
const HEIGHT: float = 0.16

var _back: MeshInstance3D
var _fill: MeshInstance3D
var _words: Label3D
var _shown: String = ""


func _ready() -> void:
	name = "SaleBar"
	_back = _quad(Vector2(WIDTH + 0.08, HEIGHT + 0.08), Color(0.06, 0.07, 0.15, 0.8), 2)
	_fill = _quad(Vector2(WIDTH, HEIGHT), Color("ffd27a"), 3)
	_words = Label3D.new()
	_words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_words.no_depth_test = true
	_words.render_priority = 4
	_words.font = UiStyle.BODY_FONT
	_words.font_size = 30
	_words.pixel_size = 0.0075
	_words.outline_size = 8
	_words.outline_modulate = Color(0.05, 0.05, 0.12, 0.9)
	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_words.position = Vector3(0, 0.3, 0)
	add_child(_words)
	visible = false


## progress: the sale under way (0..1, -1 none); waiting: in line; left: walked away today.
func show_state(progress: float, waiting: int, left: int) -> void:
	visible = waiting > 0
	if not visible:
		return
	var p: float = maxf(progress, 0.0)
	var mesh := _fill.mesh as QuadMesh
	mesh.size = Vector2(maxf(0.001, WIDTH * p), HEIGHT)
	mesh.center_offset = Vector3(-(WIDTH - WIDTH * p) / 2.0, 0, 0)
	var text: String = "%d%%  ·  %s" % [int(round(p * 100.0)), tr("%d waiting") % waiting]
	if left > 0:
		text += "  ·  " + tr("%d left") % left
	if text != _shown:
		_shown = text
		_words.text = text
		_words.modulate = Color("ff9a7a") if left > 0 and waiting >= 4 else Color(1, 0.96, 0.88)


func _quad(size: Vector2, colour: Color, priority: int) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.render_priority = priority
	m.albedo_color = colour
	quad.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi
