class_name NameBanner
extends Node3D
## D675 (the owner: "all stalls, stores, restaurants, attractions and factories need a banner with their short name and
## icon on top, glowing at night; even the pharmacy, the land office…; translated").
## D685 ("not the game's text UI: the banner is art; both sides readable").
## D687 ("the banner sits on the rooftop with the iconic picture, not floating; each fits its building, like the real
## banners of old Japan").
## D697 (the owner: "you only redrew the land office's; redraw them all: each building its own style, its short word
## translated and its iconic picture, square, rectangle… by what the building is"): every building has its own sign
## (DESIGNS, by the building's id): its shape and its colours. The shapes:
##   kanban    a wide wooden board in a frame, two faces leaning together, a little tiled cap (a general shop)
##   square    a square board, the picture big over the name (pottery, tofu, the fishmonger…)
##   tall      one upright board standing on the ridge under a small roof, the picture over the name (tea, sweets, the
##             pharmacy's medicine sign, the inn)
##   round     a round board in a ring, a small plate under it with the name (fortune, goldfish, charms, masks)
##   noren     a cloth hung from a bamboo pole in three panels (noodles, sushi, the bathhouse's ゆ…), its own colour
##   chochin   a big red paper lantern on a frame, the picture on it, the name on a plate (izakaya, yakitori, lanterns)
##   fan       a half-open folding fan, its ribs showing (fans and kites)
##   nobori    a board with tall cloth flags on poles at its ends, the building's kanji on them (dango, taiyaki, kakigōri)
##   sugidama  a board with a ball of cedar hung beside it, as sake brewers hang one (the sake shop)
##   umbrella  an open paper umbrella over a small board (the umbrella shop)
## Each stands on the roof's ridge (fit_over), sized to it, both faces readable; its lanterns glow at night.

enum Style { SHOP, RESTAURANT, WORKSHOP, SERVICE, ATTRACTION }

const PIXEL: float = 0.0062
const FONT_SIZE: int = 56
const LANTERN := Color(1.0, 0.62, 0.30)
## Per style: board, frame, ink, cap (the default looks; a design can bring its own).
const LOOKS: Dictionary = {
	Style.SHOP: [Color(0.76, 0.6, 0.42), Color(0.16, 0.08, 0.06), Color(0.14, 0.09, 0.07), Color(0.24, 0.26, 0.32)],
	Style.RESTAURANT: [Color(0.13, 0.17, 0.32), Color(0.62, 0.5, 0.3), Color(0.96, 0.94, 0.88), Color(0.62, 0.5, 0.3)],
	Style.WORKSHOP: [Color(0.22, 0.16, 0.12), Color(0.12, 0.08, 0.06), Color(0.94, 0.88, 0.74), Color(0.72, 0.62, 0.4)],
	Style.SERVICE: [Color(0.08, 0.06, 0.06), Color(0.86, 0.68, 0.32), Color(0.92, 0.76, 0.4), Color(0.2, 0.22, 0.28)],
	Style.ATTRACTION: [Color(0.94, 0.9, 0.8), Color(0.78, 0.2, 0.14), Color(0.14, 0.09, 0.07), Color(0.12, 0.1, 0.1)],
}
const WOOD := Color(0.76, 0.6, 0.42)
const DARK := Color(0.16, 0.08, 0.06)
const INK := Color(0.14, 0.09, 0.07)
const SLATE := Color(0.24, 0.26, 0.32)
const CREAM := Color(0.95, 0.92, 0.84)
const INDIGO := Color(0.13, 0.17, 0.32)
const VERMILION := Color(0.78, 0.2, 0.14)
const GOLD := Color(0.86, 0.68, 0.32)
## Each building's sign: [shape, board, frame, ink, cap/extra colour].
const DESIGNS: Dictionary = {
	# market stalls and stores
	"charm_shop": ["round", CREAM, VERMILION, INK, GOLD],
	"dango_cafe": ["nobori", WOOD, DARK, INK, Color(0.94, 0.62, 0.7)],
	"fans_kites": ["fan", CREAM, INDIGO, INDIGO, Color(0.62, 0.5, 0.3)],
	"fishmonger": ["square", Color(0.84, 0.86, 0.84), INDIGO, INDIGO, Color(0.24, 0.42, 0.62)],
	"flowers": ["round", Color(0.96, 0.93, 0.86), Color(0.3, 0.46, 0.24), Color(0.22, 0.3, 0.16), Color(0.9, 0.5, 0.6)],
	"fortune": ["round", Color(0.16, 0.1, 0.22), GOLD, GOLD, GOLD],
	"goldfish": ["round", Color(0.7, 0.86, 0.94), VERMILION, Color(0.62, 0.12, 0.08), Color(0.94, 0.5, 0.2)],
	"goods_store": ["kanban", WOOD, DARK, INK, SLATE],
	"gyoza": ["noren", CREAM, Color(0.5, 0.36, 0.2), VERMILION, Color(0.5, 0.36, 0.2)],
	"imported_goods": ["tall", Color(0.12, 0.32, 0.32), Color(0.72, 0.56, 0.3), GOLD, Color(0.2, 0.18, 0.16)],
	"izakaya": ["chochin", VERMILION, DARK, CREAM, DARK],
	"kakigori": ["nobori", CREAM, Color(0.2, 0.36, 0.62), Color(0.2, 0.36, 0.62), CREAM],
	"lantern_shop": ["chochin", Color(0.98, 0.84, 0.5), DARK, INK, DARK],
	"masks": ["round", CREAM, Color(0.82, 0.14, 0.12), INK, Color(0.82, 0.14, 0.12)],
	"noodle": ["noren", INDIGO, Color(0.62, 0.5, 0.3), CREAM, Color(0.62, 0.5, 0.3)],
	"oden": ["noren", Color(0.46, 0.3, 0.18), Color(0.3, 0.22, 0.16), CREAM, Color(0.3, 0.22, 0.16)],
	"okonomiyaki": ["noren", Color(0.86, 0.42, 0.16), DARK, CREAM, DARK],
	"pottery": ["square", Color(0.7, 0.48, 0.32), DARK, CREAM, SLATE],
	"sake": ["sugidama", Color(0.3, 0.22, 0.16), DARK, CREAM, Color(0.36, 0.5, 0.24)],
	"sushi": ["noren", CREAM, Color(0.4, 0.3, 0.2), INDIGO, Color(0.4, 0.3, 0.2)],
	"sweets_store": ["tall", Color(0.96, 0.84, 0.86), Color(0.36, 0.2, 0.16), Color(0.42, 0.16, 0.18), Color(0.3, 0.2, 0.18)],
	"taiyaki_stall": ["nobori", WOOD, DARK, INK, Color(0.3, 0.5, 0.78)],
	"takoyaki": ["noren", VERMILION, DARK, CREAM, DARK],
	"tea_store": ["tall", Color(0.5, 0.6, 0.32), DARK, CREAM, Color(0.22, 0.2, 0.16)],
	"tempura": ["noren", Color(0.22, 0.34, 0.24), Color(0.62, 0.5, 0.3), CREAM, Color(0.62, 0.5, 0.3)],
	"tofu_shop": ["square", CREAM, INK, INK, SLATE],
	"umbrella": ["umbrella", WOOD, DARK, INK, VERMILION],
	"vegetable_store": ["kanban", Color(0.8, 0.66, 0.46), Color(0.24, 0.32, 0.16), INK, Color(0.3, 0.44, 0.22)],
	"yakitori": ["chochin", VERMILION, DARK, CREAM, DARK],
	"ryokan": ["tall", Color(0.2, 0.14, 0.1), GOLD, GOLD, Color(0.2, 0.22, 0.28)],
	"sento": ["noren", INDIGO, Color(0.62, 0.5, 0.3), CREAM, Color(0.62, 0.5, 0.3)],
	# the market's services
	"land_office": ["kanban", Color(0.08, 0.06, 0.06), GOLD, GOLD, Color(0.2, 0.22, 0.28)],
	"pharmacy": ["tall", CREAM, INK, INK, Color(0.2, 0.22, 0.28)],
	"bansho": ["square", Color(0.3, 0.24, 0.18), INK, CREAM, SLATE],
	"bathhouse": ["noren", INDIGO, Color(0.62, 0.5, 0.3), CREAM, Color(0.62, 0.5, 0.3)],
	"inn": ["tall", Color(0.2, 0.14, 0.1), GOLD, GOLD, Color(0.2, 0.22, 0.28)],
	"school": ["tall", WOOD, DARK, INK, SLATE],
	"rest_pavilion": ["round", WOOD, DARK, INK, SLATE],
	"town_hall": ["kanban", Color(0.08, 0.06, 0.06), GOLD, GOLD, Color(0.2, 0.22, 0.28)],
	"ruin_temple": ["kanban", CREAM, VERMILION, INK, Color(0.12, 0.1, 0.1)],
	"inari_shrine": ["kanban", CREAM, VERMILION, INK, Color(0.12, 0.1, 0.1)],
}
## The farm's buildings that have no design of their own: one of these by their id (their pens: a square board with a
## straw rope).
const FARM_SHAPES: Array = [
	["tall", Color(0.22, 0.16, 0.12), DARK, CREAM, Color(0.72, 0.62, 0.4)],
	["kanban", Color(0.66, 0.5, 0.34), DARK, INK, Color(0.72, 0.62, 0.4)],
	["square", Color(0.34, 0.26, 0.2), DARK, CREAM, Color(0.72, 0.62, 0.4)],
	["round", Color(0.8, 0.68, 0.5), Color(0.3, 0.22, 0.16), INK, Color(0.72, 0.62, 0.4)],
]

var style: Style = Style.SHOP
var shape: String = "kanban"
var mark: String = ""  # (the building's kanji, on a nobori's flags)
var _look: Array = []
var _title: String = ""
var _icon: Texture2D
var _labels: Array[Label3D] = []
var _lanterns: Array[MeshInstance3D] = []
var _board_mats: Array[StandardMaterial3D] = []
var _check: float = 0.0
var _night: int = -1
var _board_h: float = 0.6
var _board_w: float = 1.0
var _feet: float = 0.22


var _pen: bool = false


static func make(title: String, icon: Texture2D, kind: Style = Style.SHOP, design: String = "", kanji: String = "",
		farm: bool = false) -> NameBanner:
	var b := NameBanner.new()
	b.name = "NameBanner"
	b._title = title
	b._icon = icon
	b.style = kind
	b.mark = kanji
	b._pen = farm and design.is_empty()  # (D982: an animal pen's straw-roped board)
	var spec: Array = DESIGNS.get(design, [])
	if spec.is_empty() and farm and not design.is_empty():
		spec = FARM_SHAPES[absi(hash(design)) % FARM_SHAPES.size()]
	if spec.is_empty():
		var shape_of: Dictionary = {Style.RESTAURANT: "noren", Style.SERVICE: "kanban", Style.ATTRACTION: "kanban",
			Style.WORKSHOP: "kanban", Style.SHOP: "kanban"}
		b.shape = String(shape_of[kind])
		b._look = LOOKS[kind]
	else:
		b.shape = String(spec[0])
		b._look = spec.slice(1, 5)
	b._build()
	return b


func _build() -> void:
	for c: Node in get_children():
		c.queue_free()
	_labels.clear()
	_lanterns.clear()
	_board_mats.clear()
	var font: Font = UiStyle.TITLE_FONT
	var text_w: float = font.get_string_size(TranslationServer.translate(_title), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x * PIXEL
	var icon_w: float = 0.52 if _icon != null else 0.0
	match shape:
		"noren":
			_noren(text_w, icon_w)
		"square":
			_leaning(maxf(text_w * 0.8 + 0.4, 1.15), 1.15, true, 0.8)
			_cap(_board_w, _top_y(), "tiles")
		"tall":
			_tall(text_w)
		"round":
			_round(text_w)
		"chochin":
			_chochin(text_w)
		"fan":
			_fan(text_w)
		"nobori":
			_leaning(text_w + icon_w + 0.46, 0.6, false, 1.0)
			_cap(_board_w, _top_y(), "tiles")
			_nobori()
		"sugidama":
			_leaning(text_w + icon_w + 0.46, 0.6, false, 1.0)
			_cap(_board_w, _top_y(), "tiles")
			_sugidama()
		"umbrella":
			_leaning(text_w + icon_w + 0.46, 0.6, false, 1.0)
			_umbrella()
		_:
			_leaning(text_w + icon_w + 0.46, 0.6, false, 1.0)
			_cap(_board_w, _top_y(), String({Style.SERVICE: "gable", Style.ATTRACTION: "beam", Style.WORKSHOP: "rope"}.get(style, "tiles")))
	if shape != "chochin":
		for x: float in [-_board_w * 0.5 - 0.2, _board_w * 0.5 + 0.2]:  # (a paper lantern at each end)
			_lantern(Vector3(x, -0.12, 0), 0.11)
	_night = -1
	_glow(_is_night())


# --- the shapes ------------------------------------------------------------------------------------------------------

## Two boards leaning together (their faces tipped up toward each side), in a frame, their feet on the ridge.
func _leaning(w: float, h: float, stack: bool, text_scale: float) -> void:
	_board_w = w
	_board_h = h
	_feet = 0.22
	var d: float = 0.06
	var lean: float = deg_to_rad(14.0)
	for side: int in [1, -1]:
		var panel := Node3D.new()
		panel.rotation = Vector3(-lean, 0.0 if side > 0 else PI, 0.0)
		panel.position = Vector3(0, 0, side * (h * 0.5 * sin(lean) + d * 0.5))
		add_child(panel)
		var frame_th: float = 0.16 if style == Style.ATTRACTION else 0.1
		_box_into(panel, Vector3(w + frame_th, h + frame_th, d * 0.8), Vector3(0, 0, -0.01), _mat(_look[1]))
		var board := _mat(_look[0])
		_board_mats.append(board)
		_box_into(panel, Vector3(w, h, d), Vector3.ZERO, board)
		_face(panel, d * 0.5, w, h, stack, text_scale)
		for x: float in [-w * 0.4, w * 0.4]:  # (its feet, down onto the ridge)
			_box_into(panel, Vector3(0.06, _feet + 0.05, 0.06), Vector3(x, -h * 0.5 - _feet * 0.5, 0), _mat(_look[1]))


func _top_y() -> float:
	return _board_h * 0.5 * cos(deg_to_rad(14.0)) + 0.05


func _cap(w: float, top_y: float, kind: String) -> void:
	match kind:
		"tiles":  # (the little tiled cap along its top)
			_box(Vector3(w + 0.3, 0.07, 0.18), Vector3(0, top_y, 0), _mat(_look[3]))
		"gable":  # (a small gable roof)
			for side: int in [1, -1]:
				var slope := _box(Vector3(w + 0.34, 0.05, 0.22), Vector3(0, top_y + 0.06, side * 0.08), _mat(_look[3]))
				slope.rotation.x = side * 0.5
		"beam":  # (the beam overhanging both ends, torii-like)
			_box(Vector3(w + 0.7, 0.1, 0.16), Vector3(0, top_y + 0.04, 0), _mat(_look[1]))
			_box(Vector3(w + 0.86, 0.06, 0.2), Vector3(0, top_y + 0.12, 0), _mat(_look[3]))
		"rope":  # (a straw rope across its top, its tassels)
			_rod(Vector3(-w * 0.55, top_y, 0), Vector3(w * 0.55, top_y, 0), 0.04, _look[3])
			for x: float in [-w * 0.25, 0.0, w * 0.25]:
				_box(Vector3(0.05, 0.16, 0.03), Vector3(x, top_y - 0.1, 0), _mat(_look[3]))


## A cloth hung from a bamboo pole on two posts, split into three panels; the picture and name on both faces.
func _noren(text_w: float, icon_w: float) -> void:
	var w: float = text_w + icon_w + 0.46
	var h: float = 0.78
	_board_w = w
	_board_h = h
	_feet = 0.5
	var pole_y: float = h * 0.5 + 0.06
	_rod(Vector3(-w * 0.5 - 0.22, pole_y, 0), Vector3(w * 0.5 + 0.22, pole_y, 0), 0.035, Color(0.62, 0.56, 0.32))
	for x: float in [-w * 0.5 - 0.12, w * 0.5 + 0.12]:
		_rod(Vector3(x, pole_y, 0), Vector3(x, -h * 0.5 - _feet + 0.04, 0), 0.03, Color(0.3, 0.22, 0.16))
	var cloth := _mat(_look[0])
	_board_mats.append(cloth)
	_box(Vector3(w, h, 0.03), Vector3.ZERO, cloth)
	for k: int in [-1, 1]:  # (the slits between its three panels)
		_box(Vector3(0.025, h * 0.62, 0.034), Vector3(k * w / 6.0, -h * 0.19, 0), _mat(Color(_look[0]).darkened(0.5)))
	_box(Vector3(w, 0.06, 0.036), Vector3(0, h * 0.5 - 0.03, 0), _mat(_look[3]))  # (its hem along the pole)
	for side: int in [1, -1]:
		_face_on(self, side, 0.016, w, h, false, 1.0)


## One upright board under a small roof, on two legs: the picture over the name.
func _tall(text_w: float) -> void:
	var w: float = maxf(text_w * 0.75 + 0.36, 0.95)
	var h: float = 1.45
	_board_w = w
	_board_h = h
	_feet = 0.3
	var d: float = 0.08
	_box(Vector3(w + 0.14, h + 0.14, d * 0.8), Vector3.ZERO, _mat(_look[1]))
	var board := _mat(_look[0])
	_board_mats.append(board)
	_box(Vector3(w, h, d), Vector3.ZERO, board)
	for side: int in [1, -1]:
		_face_on(self, side, d * 0.5, w, h, true, 0.75)
	for x: float in [-w * 0.36, w * 0.36]:
		_box(Vector3(0.08, _feet + 0.06, 0.08), Vector3(x, -h * 0.5 - _feet * 0.5, 0), _mat(_look[1]))
	for side: int in [1, -1]:  # (its small roof, two slopes)
		var slope := _box(Vector3(w + 0.4, 0.05, 0.26), Vector3(0, h * 0.5 + 0.12, side * 0.1), _mat(_look[3]))
		slope.rotation.x = side * 0.55


## A round board in a ring, its picture in the middle; a small plate under it with the name.
func _round(text_w: float) -> void:
	var r: float = 0.55
	var plate_w: float = maxf(text_w * 0.7 + 0.3, 1.0)
	_board_w = maxf(r * 2.0, plate_w)
	_board_h = r * 2.0 + 0.4
	_feet = 0.2
	var cy: float = 0.2  # (the disc's centre: the plate under it)
	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = r + 0.07
	rm.bottom_radius = r + 0.07
	rm.height = 0.07
	ring.mesh = rm
	ring.material_override = _mat(_look[1])
	ring.rotation.x = PI * 0.5
	ring.position = Vector3(0, cy, -0.005)
	add_child(ring)
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = r
	dm.bottom_radius = r
	dm.height = 0.08
	disc.mesh = dm
	var board := _mat(_look[0])
	_board_mats.append(board)
	disc.material_override = board
	disc.rotation.x = PI * 0.5
	disc.position = Vector3(0, cy, 0)
	add_child(disc)
	_box(Vector3(plate_w + 0.08, 0.34, 0.07), Vector3(0, cy - r - 0.12, 0), _mat(_look[1]))
	var plate := _mat(_look[0])
	_board_mats.append(plate)
	_box(Vector3(plate_w, 0.27, 0.08), Vector3(0, cy - r - 0.12, 0), plate)
	for side: int in [1, -1]:
		var face := _side_node(self, side, 0.045)
		_picture(face, Vector3(0, cy, 0), 0.72)
		_name(face, Vector3(0, cy - r - 0.13, 0), 0.62)
	for x: float in [-0.3, 0.3]:
		_box(Vector3(0.06, _feet + 0.1, 0.06), Vector3(x, -_board_h * 0.5 - _feet * 0.5 + 0.06, 0), _mat(_look[1]))


## A big paper lantern hung in a small frame, its picture on both sides; the name on a plate under it.
func _chochin(text_w: float) -> void:
	var plate_w: float = maxf(text_w * 0.7 + 0.3, 1.0)
	_board_w = maxf(1.2, plate_w)
	_board_h = 1.55
	_feet = 0.2
	var lamp := _lantern(Vector3(0, 0.25, 0), 0.42)
	lamp.scale = Vector3(1.0, 1.25, 1.0)
	for y: float in [0.25 + 0.5, 0.25 - 0.5]:  # (its black rims, top and bottom)
		var rim := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.22
		cm.bottom_radius = 0.22
		cm.height = 0.07
		rim.mesh = cm
		rim.material_override = _mat(_look[1])
		rim.position = Vector3(0, y, 0)
		add_child(rim)
	_rod(Vector3(-0.62, 0.84, 0), Vector3(0.62, 0.84, 0), 0.035, _look[1])  # (the frame it hangs from)
	for x: float in [-0.6, 0.6]:
		_rod(Vector3(x, 0.86, 0), Vector3(x, -_board_h * 0.5 - _feet, 0), 0.03, _look[1])
	_rod(Vector3(0, 0.84, 0), Vector3(0, 0.76, 0), 0.015, _look[1])
	_box(Vector3(plate_w + 0.08, 0.34, 0.07), Vector3(0, -0.5, 0), _mat(_look[1]))
	var plate := _mat(Color(_look[1]).lightened(0.15))
	_board_mats.append(plate)
	_box(Vector3(plate_w, 0.27, 0.08), Vector3(0, -0.5, 0), plate)
	for side: int in [1, -1]:
		var face := _side_node(self, side, 0.43)
		_picture(face, Vector3(0, 0.25, 0), 0.5)
		var plate_face := _side_node(self, side, 0.045)
		var l := _name(plate_face, Vector3(0, -0.51, 0), 0.62)
		l.modulate = _look[2]


## A half-open folding fan: its paper in a ring sector over its ribs, the picture and the name on it.
func _fan(text_w: float) -> void:
	var r_out: float = maxf(1.0, text_w * 0.42 + 0.5)
	var r_in: float = r_out * 0.32
	_board_w = r_out * 2.0
	_board_h = r_out
	_feet = 0.24
	var base_y: float = -r_out * 0.5  # (the rivet, at the bottom middle)
	var paper := _mat(_look[0])
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	_board_mats.append(paper)
	var sheet := MeshInstance3D.new()
	sheet.mesh = _sector_mesh(r_in, r_out, deg_to_rad(15.0), deg_to_rad(165.0), 24)
	sheet.material_override = paper
	sheet.position = Vector3(0, base_y, 0)
	add_child(sheet)
	var edge := MeshInstance3D.new()  # (its coloured border along the top)
	edge.mesh = _sector_mesh(r_out - 0.08, r_out + 0.02, deg_to_rad(15.0), deg_to_rad(165.0), 24)
	var em := _mat(_look[1])
	em.cull_mode = BaseMaterial3D.CULL_DISABLED
	edge.material_override = em
	edge.position = Vector3(0, base_y, 0.004)
	add_child(edge)
	for k: int in 11:  # (the ribs)
		var a: float = deg_to_rad(15.0 + k * 15.0)
		_rod(Vector3(0, base_y, -0.02), Vector3(cos(a) * r_out, base_y + sin(a) * r_out, -0.02), 0.012, _look[3])
	for side: int in [1, -1]:
		var face := _side_node(self, side, 0.03)
		_picture(face, Vector3(0, base_y + r_out * 0.68, 0), 0.42)
		_name(face, Vector3(0, base_y + r_out * 0.45, 0), 0.7)
	for x: float in [-0.25, 0.25]:
		_box(Vector3(0.06, _feet + 0.06, 0.06), Vector3(x, base_y - _feet * 0.5, 0), _mat(_look[1]))


## Two tall cloth flags on poles at the board's ends, the building's kanji down them.
func _nobori() -> void:
	for side: int in [-1, 1]:
		var x: float = side * (_board_w * 0.5 + 0.45)
		_rod(Vector3(x - side * 0.2, -_board_h * 0.5 - _feet, 0), Vector3(x - side * 0.2, 1.35, 0), 0.025, Color(0.62, 0.56, 0.32))
		_rod(Vector3(x - side * 0.2, 1.3, 0), Vector3(x + side * 0.12, 1.3, 0), 0.018, Color(0.62, 0.56, 0.32))
		var cloth := _mat(_look[3])
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		_board_mats.append(cloth)
		_box(Vector3(0.3, 1.15, 0.02), Vector3(x - side * 0.04, 0.7, 0), cloth)
		for f: int in [1, -1]:
			var face := Node3D.new()
			face.position = Vector3(x - side * 0.04, 0.7, f * 0.012)
			face.rotation.y = 0.0 if f > 0 else PI
			add_child(face)
			var l := Label3D.new()
			l.text = "\n".join(mark.split("")) if not mark.is_empty() else ""
			l.font = UiStyle.TITLE_FONT
			l.font_size = 40
			l.pixel_size = PIXEL
			l.modulate = _look[2] if _look[3] != _look[2] else INK
			l.outline_size = 0
			l.shaded = true
			l.double_sided = false
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			l.line_spacing = -6.0
			face.add_child(l)


## A ball of cedar twigs hung on a cord beside the board, as a sake brewer hangs it out.
func _sugidama() -> void:
	var x: float = _board_w * 0.5 + 0.5
	_rod(Vector3(_board_w * 0.5 - 0.1, _top_y() + 0.05, 0), Vector3(x, _top_y() + 0.05, 0), 0.03, _look[1])
	_rod(Vector3(x, _top_y() + 0.05, 0), Vector3(x, _top_y() - 0.15, 0), 0.012, Color(0.3, 0.24, 0.16))
	var ball := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.3
	s.height = 0.6
	ball.mesh = s
	var m := _mat(_look[3])
	m.roughness = 1.0
	ball.material_override = m
	ball.position = Vector3(x, _top_y() - 0.45, 0)
	add_child(ball)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k: int in 26:  # (its twigs sticking out: a ball of needles, never smooth)
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		var tuft := MeshInstance3D.new()
		var t := SphereMesh.new()
		t.radius = 0.08
		t.height = 0.12
		tuft.mesh = t
		tuft.material_override = _mat(Color(_look[3]).lightened(rng.randf_range(-0.1, 0.12)))
		tuft.position = ball.position + dir * 0.29
		add_child(tuft)


## An open paper umbrella over the board, its ribs and its stick.
func _umbrella() -> void:
	var top: float = _top_y() + 0.75
	var canopy := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.02
	c.bottom_radius = maxf(0.75, _board_w * 0.42)
	c.height = 0.42
	c.radial_segments = 16
	canopy.mesh = c
	var m := _mat(_look[3])
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_board_mats.append(m)
	canopy.material_override = m
	canopy.position = Vector3(0, top, 0)
	add_child(canopy)
	for k: int in 16:  # (its ribs, dark lines on the paper)
		var a: float = TAU * k / 16.0
		var rr: float = c.bottom_radius
		_rod(Vector3(0, top + 0.21, 0), Vector3(cos(a) * rr, top - 0.2, sin(a) * rr), 0.01, _look[1])
	_rod(Vector3(0, top + 0.3, 0), Vector3(0, _top_y(), 0), 0.025, _look[1])


# --- faces -----------------------------------------------------------------------------------------------------------

## A leaning panel's face (its front only: the other panel is the back).
func _face(panel: Node3D, front: float, w: float, h: float, stack: bool, text_scale: float) -> void:
	var face := Node3D.new()
	face.position = Vector3(0, 0, front + 0.004)
	panel.add_child(face)
	_lay_out(face, w, h, stack, text_scale)


## A face of a two-sided sign (side 1 the front, -1 the back, turned round).
func _face_on(parent: Node3D, side: int, front: float, w: float, h: float, stack: bool, text_scale: float) -> void:
	_lay_out(_side_node(parent, side, front), w, h, stack, text_scale)


func _side_node(parent: Node3D, side: int, front: float) -> Node3D:
	var face := Node3D.new()
	face.position = Vector3(0, 0, side * (front + 0.004))
	face.rotation.y = 0.0 if side > 0 else PI
	parent.add_child(face)
	return face


## The picture beside the name (a wide board), or over it (a square or tall one).
func _lay_out(face: Node3D, w: float, h: float, stack: bool, text_scale: float) -> void:
	if stack:
		_picture(face, Vector3(0, h * 0.14, 0), minf(w, h) * 0.55)
		_name(face, Vector3(0, -h * 0.3, 0), text_scale)
		return
	var icon_w: float = 0.52 if _icon != null else 0.0
	_picture(face, Vector3(-w * 0.5 + 0.22 + icon_w * 0.5, 0, 0), 0.44)
	_name(face, Vector3(icon_w * 0.5, -0.01, 0), text_scale)


func _picture(face: Node3D, at: Vector3, size: float) -> void:
	if _icon == null:
		return
	var pic := Sprite3D.new()
	pic.texture = _icon
	pic.pixel_size = size / maxf(1.0, _icon.get_width())
	pic.position = at
	pic.shaded = true
	pic.double_sided = false
	pic.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	face.add_child(pic)


func _name(face: Node3D, at: Vector3, text_scale: float) -> Label3D:
	var l := Label3D.new()
	l.text = _title  # (the Label3D translates it itself)
	l.font = UiStyle.TITLE_FONT
	l.font_size = FONT_SIZE
	l.pixel_size = PIXEL * text_scale
	l.modulate = _look[2]
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.position = at
	face.add_child(l)
	_labels.append(l)
	return l


# --- parts -----------------------------------------------------------------------------------------------------------

static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


static func _lamp_mat(lit: bool, colour: Color = Color(0.92, 0.42, 0.26)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour if not lit else colour.lerp(LANTERN, 0.5)
	m.roughness = 0.7
	if lit:
		m.emission_enabled = true
		m.emission = colour.lerp(LANTERN, 0.6)
		m.emission_energy_multiplier = 2.4
	return m


func _lantern(at: Vector3, r: float) -> MeshInstance3D:
	var lamp := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = r * 2.36
	lamp.mesh = ball
	lamp.position = at
	add_child(lamp)
	_lanterns.append(lamp)
	return lamp


## A flat ring sector in the XY plane (a fan's paper), facing +Z.
static func _sector_mesh(r_in: float, r_out: float, a0: float, a1: float, segs: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for i: int in segs:
		var p: float = lerpf(a0, a1, float(i) / segs)
		var q: float = lerpf(a0, a1, float(i + 1) / segs)
		var a := Vector3(cos(p) * r_in, sin(p) * r_in, 0)
		var b := Vector3(cos(p) * r_out, sin(p) * r_out, 0)
		var c := Vector3(cos(q) * r_out, sin(q) * r_out, 0)
		var d := Vector3(cos(q) * r_in, sin(q) * r_in, 0)
		for v: Vector3 in [a, c, b, a, d, c]:
			verts.append(v)
			normals.append(Vector3.BACK)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _box_into(parent: Node3D, size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = at
	parent.add_child(mi)
	return mi


func _box(size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	return _box_into(self, size, at, m)


func _rod(a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = a.distance_to(b)
	mi.mesh = cyl
	mi.material_override = _mat(c)
	add_child(mi)
	mi.position = (a + b) * 0.5
	var up: Vector3 = (b - a).normalized()
	var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(side, up, side.cross(up)).orthonormalized()


func _height() -> float:
	return _board_h


## Onto the model's roof: its feet on the ridge, running along the ridge (the longer way), sized to it.
## D697: the ridge is found from the building's own wide parts (the roof's slopes, its ridge beam: at least 40% of its
## footprint across, and not a whole-height piece). Overlays added on the building (its sale bar, markers: unnamed "@"
## nodes) never count.
## D713 (the owner: "the daikon on the roof belongs to the building's art, and so does the banner: it should include
## that iconic figure, centred and attached to the art; only its words change with the language"): small things standing
## above the ridge are the building's roof figure; the sign stands centred under it, and the figure is lifted to stand on
## the sign's top, one piece (the sign then shows the name only: the figure is its picture).
func fit_over(model: Node3D, _lift: float = 0.0) -> void:
	var inv: Transform3D = model.global_transform.affine_inverse()
	var parts: Array[AABB] = []
	var nodes: Array[MeshInstance3D] = []
	var whole := AABB()
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or self.is_ancestor_of(n) or n.name == "Contact" or String(n.name).begins_with("@") \
				or String(model.get_path_to(n)).contains("SaleBar"):
			continue
		if String(mi.name).begins_with("Merged") and model.has_meta(&"part_boxes"):
			continue  # (D956: a joined mesh: its parts' own boxes below)
		var b: AABB = inv * mi.global_transform * mi.get_aabb()
		whole = b if parts.is_empty() else whole.merge(b)
		parts.append(b)
		nodes.append(mi)
	for pb: Variant in model.get_meta(&"part_boxes", []):  # (D956: the parts as they were before they were joined)
		var b2: AABB = pb
		whole = b2 if parts.is_empty() else whole.merge(b2)
		parts.append(b2)
		nodes.append(null)
	if parts.is_empty():
		return
	var span: float = maxf(whole.size.x, whole.size.z)
	var ridge_top: float = -INF
	# (the roof: wide parts that start high on the building; a piece running its whole height, from the ground, is not;
	# D728, the owner's town hall: a tall upper roof counts, so the sign is on the highest ridge, never half inside it)
	for b: AABB in parts:
		if maxf(b.size.x, b.size.z) >= span * 0.3 and b.position.y > whole.position.y + whole.size.y * 0.3:
			ridge_top = maxf(ridge_top, b.end.y)
	if ridge_top == -INF:
		ridge_top = whole.end.y
	var roof := AABB()
	var roof_found := false
	for b: AABB in parts:  # (the highest roof's own extent: its ridge runs along it)
		if b.end.y >= ridge_top - 0.6 and maxf(b.size.x, b.size.z) >= span * 0.3 and b.end.y <= ridge_top + 0.01 \
				and b.position.y > whole.position.y + whole.size.y * 0.3:
			roof = b if not roof_found else roof.merge(b)
			roof_found = true
	if not roof_found:
		# D947 (the owner's sheep fold: "the banner lies across the whole fold: it should be on the building, like the cow
		# barn"): a wide yard with a small shed has no roof as wide as a third of it; then the highest raised part (the
		# shed's roof) and those near its top carry it, never the whole yard
		var top: float = -INF
		for b: AABB in parts:
			if b.position.y > whole.position.y + whole.size.y * 0.3:
				top = maxf(top, b.end.y)
		if top > -INF:
			for b: AABB in parts:
				if b.position.y > whole.position.y + whole.size.y * 0.3 and b.end.y >= top - 0.6:
					roof = b if not roof_found else roof.merge(b)
					roof_found = true
			ridge_top = top
	var box: AABB = roof if roof_found else whole
	var figure := AABB()
	var figure_nodes: Array[MeshInstance3D] = []
	for i: int in parts.size():  # (small things standing above the ridge: the building's roof figure)
		var b: AABB = parts[i]
		# (D982, the owner's duck house: its ridge log was taken for a figure and lifted off the roof: a figure is compact,
		# never a long thin piece lying along the ridge)
		var compact: bool = maxf(b.size.x, b.size.z) <= 2.5 * maxf(0.05, minf(b.size.x, b.size.z))
		if compact and b.end.y > ridge_top + 0.3 and b.position.y > ridge_top - 1.0 and maxf(b.size.x, b.size.z) < span * 0.4:
			figure = b if figure_nodes.is_empty() else figure.merge(b)
			if nodes[i] != null:  # (D956: a joined part can't be lifted on its own)
				figure_nodes.append(nodes[i])
	var has_figure: bool = not figure_nodes.is_empty()
	if has_figure and _icon != null:  # (the figure is its picture: the board keeps the name only)
		_icon = null
		_build()
	var s: float = maxf(0.01, model.scale.y)
	var along_z: bool = box.size.z > box.size.x * 1.1
	var ridge: float = (box.size.z if along_z else box.size.x) * s
	var most: float = 1.1 if shape in ["kanban", "noren", "nobori", "sugidama", "umbrella"] else 0.75  # (tall and round ones smaller)
	if _pen:  # (D982: "the duck house's banner like the chicken coop's": every pen's board the coop's size, never the
		most = 0.6  # whole long roof's)
	var fit: float = clampf(ridge * 0.7 / maxf(0.5, _board_w + 0.4), 0.35, most)
	var centre: Vector3 = box.get_center()
	if has_figure:  # (centred under the figure, along the ridge)
		if along_z:
			centre.z = figure.get_center().z
		else:
			centre.x = figure.get_center().x
	position = Vector3(centre.x, ridge_top - 0.04 / s + (_height() * 0.5 + _feet) * fit / s, centre.z)
	basis = Basis(Vector3.UP, PI / 2.0 if along_z else 0.0).scaled(Vector3.ONE * fit / s)
	if has_figure:  # (the figure up onto the sign's top edge: standing on it)
		var sign_top: float = position.y + (_height() * 0.5 + 0.08) * fit / s
		var rise: float = sign_top - figure.position.y
		if rise > 0.0:
			for mi: MeshInstance3D in figure_nodes:
				if not mi.has_meta(&"lifted"):
					mi.set_meta(&"lifted", true)
					mi.global_position += model.global_basis * Vector3(0, rise, 0)


## The language changed: the sign made again to its name's new width.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and not _labels.is_empty():
		_build()


func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0:
		return
	_check = 1.0
	_glow(_is_night())


static func _is_night() -> bool:
	return not GameState.is_day_hour(GameClock.hour())


func _glow(night: bool) -> void:
	if _night == int(night):
		return
	_night = int(night)
	for lamp: MeshInstance3D in _lanterns:
		lamp.material_override = _lamp_mat(night, _look[0] if shape == "chochin" else Color(0.92, 0.42, 0.26))
	for m: StandardMaterial3D in _board_mats:  # (lit warm by its lanterns at night)
		m.emission_enabled = night
		m.emission = Color(0.5, 0.32, 0.16)
		m.emission_energy_multiplier = 0.3
