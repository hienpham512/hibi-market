class_name NameBanner
extends Node3D
## D675 (the owner: "all stalls, stores, restaurants, attractions and factories need a banner with their short name and
## icon on top, glowing at night; even the pharmacy, the land office…; translated").
## D685 ("not the game's text UI: the banner is art; both sides readable").
## D687 (the owner: "the banner sits on the rooftop with the iconic picture included, not floating, and they don't all
## look the same: each fits its building, like the real banners of old Japan"): the building's own sign, built onto its
## roof along the ridge (its feet on the ridge, never a gap), sized to the roof, carrying the building's iconic picture
## and its short name on both faces (translated by the Label3D). It replaces the old emblem board. Its look by kind:
##   shop        a wooden kanban in a dark frame under a little tiled cap, its two faces leaning together;
##   restaurant  an indigo noren hung from a bamboo pole, split into panels, the name in white;
##   workshop    a dark charred-wood board with a straw rope across its top (the farm's factories and pens);
##   service     black lacquer with a gold frame and gold letters under a small gable (land office, pharmacy, guard post);
##   attraction  a vermilion frame with its beam overhanging like a torii's, a cream board (shrines, the inn, gardens).
## At night its paper lanterns glow and the sign is lit warm.

enum Style { SHOP, RESTAURANT, WORKSHOP, SERVICE, ATTRACTION }

const PIXEL: float = 0.0062
const FONT_SIZE: int = 56
const LANTERN := Color(1.0, 0.62, 0.30)
## Per style: board, frame, ink, cap.
const LOOKS: Dictionary = {
	Style.SHOP: [Color(0.76, 0.6, 0.42), Color(0.16, 0.08, 0.06), Color(0.14, 0.09, 0.07), Color(0.24, 0.26, 0.32)],
	Style.RESTAURANT: [Color(0.13, 0.17, 0.32), Color(0.62, 0.5, 0.3), Color(0.96, 0.94, 0.88), Color(0.62, 0.5, 0.3)],
	Style.WORKSHOP: [Color(0.22, 0.16, 0.12), Color(0.12, 0.08, 0.06), Color(0.94, 0.88, 0.74), Color(0.72, 0.62, 0.4)],
	Style.SERVICE: [Color(0.08, 0.06, 0.06), Color(0.86, 0.68, 0.32), Color(0.92, 0.76, 0.4), Color(0.2, 0.22, 0.28)],
	Style.ATTRACTION: [Color(0.94, 0.9, 0.8), Color(0.78, 0.2, 0.14), Color(0.14, 0.09, 0.07), Color(0.12, 0.1, 0.1)],
}

var style: Style = Style.SHOP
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


static func make(title: String, icon: Texture2D, kind: Style = Style.SHOP) -> NameBanner:
	var b := NameBanner.new()
	b.name = "NameBanner"
	b._title = title
	b._icon = icon
	b.style = kind
	b._build()
	return b


func _build() -> void:
	for c: Node in get_children():
		c.queue_free()
	_labels.clear()
	_lanterns.clear()
	_board_mats.clear()
	var look: Array = LOOKS[style]
	var font: Font = UiStyle.TITLE_FONT
	var text_w: float = font.get_string_size(TranslationServer.translate(_title), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x * PIXEL
	var icon_w: float = 0.52 if _icon != null else 0.0
	var w: float = text_w + icon_w + 0.46
	_board_w = w
	var h: float = _height()
	var d: float = 0.06
	if style == Style.RESTAURANT:  # (a noren on a bamboo pole: hung straight, its cloth split into panels)
		_feet = 0.5
		var pole_y: float = h * 0.5 + 0.06
		_rod(Vector3(-w * 0.5 - 0.22, pole_y, 0), Vector3(w * 0.5 + 0.22, pole_y, 0), 0.035, Color(0.62, 0.56, 0.32))
		for x: float in [-w * 0.5 - 0.12, w * 0.5 + 0.12]:
			_rod(Vector3(x, pole_y, 0), Vector3(x, -h * 0.5 - _feet + 0.04, 0), 0.03, Color(0.3, 0.22, 0.16))
		var cloth := _mat(look[0])
		_board_mats.append(cloth)
		_box_into(self, Vector3(w, h, 0.03), Vector3.ZERO, cloth)
		for k: int in [-1, 1]:  # (the slits between its three panels)
			_box_into(self, Vector3(0.025, h * 0.62, 0.034), Vector3(k * w / 6.0, -h * 0.19, 0), _mat(Color(look[0]).darkened(0.5)))
		_faces(self, w, 0.03, look, icon_w, false)
	else:
		_feet = 0.22
		var lean: float = deg_to_rad(14.0)
		for side: int in [1, -1]:  # (two boards leaning together: each face tips up toward its side)
			var panel := Node3D.new()
			panel.rotation = Vector3(-lean, 0.0 if side > 0 else PI, 0.0)
			panel.position = Vector3(0, 0, side * (h * 0.5 * sin(lean) + d * 0.5))
			add_child(panel)
			var frame_th: float = 0.16 if style == Style.ATTRACTION else 0.1
			_box_into(panel, Vector3(w + frame_th, h + frame_th, d * 0.8), Vector3(0, 0, -0.01), _mat(look[1]))
			var board := _mat(look[0])
			_board_mats.append(board)
			_box_into(panel, Vector3(w, h, d), Vector3.ZERO, board)
			_faces(panel, w, d, look, icon_w, true)
			for x: float in [-w * 0.4, w * 0.4]:  # (its feet, down onto the ridge)
				_box_into(panel, Vector3(0.06, _feet + 0.05, 0.06), Vector3(x, -h * 0.5 - _feet * 0.5, 0), _mat(look[1]))
		var top_y: float = h * 0.5 * cos(lean) + 0.05
		match style:
			Style.SHOP:  # (the little tiled cap along its top)
				_box(Vector3(w + 0.3, 0.07, 0.18), Vector3(0, top_y, 0), _mat(look[3]))
			Style.SERVICE:  # (a small gable roof)
				for side: int in [1, -1]:
					var slope := _box(Vector3(w + 0.34, 0.05, 0.22), Vector3(0, top_y + 0.06, side * 0.08), _mat(look[3]))
					slope.rotation.x = side * 0.5
			Style.ATTRACTION:  # (the beam overhanging both ends, torii-like)
				_box(Vector3(w + 0.7, 0.1, 0.16), Vector3(0, top_y + 0.04, 0), _mat(look[1]))
				_box(Vector3(w + 0.86, 0.06, 0.2), Vector3(0, top_y + 0.12, 0), _mat(look[3]))
			Style.WORKSHOP:  # (a straw rope across its top, its tassels)
				_rod(Vector3(-w * 0.55, top_y, 0), Vector3(w * 0.55, top_y, 0), 0.04, look[3])
				for x: float in [-w * 0.25, 0.0, w * 0.25]:
					_box(Vector3(0.05, 0.16, 0.03), Vector3(x, top_y - 0.1, 0), _mat(look[3]))
	for x: float in [-w * 0.5 - 0.2, w * 0.5 + 0.2]:  # (a paper lantern at each end)
		var lamp := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.11
		ball.height = 0.26
		lamp.mesh = ball
		lamp.position = Vector3(x * (1.08 if style == Style.RESTAURANT else 1.0), -0.12, 0)
		add_child(lamp)
		_lanterns.append(lamp)
	_night = -1
	_glow(_is_night())


func _height() -> float:
	return 0.78 if style == Style.RESTAURANT else _board_h


## The building's picture and name on a face (or back to back, both faces of a noren).
func _faces(parent: Node3D, w: float, d: float, look: Array, icon_w: float, one_side: bool) -> void:
	for side: int in ([1] if one_side else [1, -1]):
		var face := Node3D.new()
		face.position = Vector3(0, 0, side * (d * 0.5 + 0.004))
		face.rotation.y = 0.0 if side > 0 else PI
		parent.add_child(face)
		if _icon != null:
			var pic := Sprite3D.new()
			pic.texture = _icon
			pic.pixel_size = 0.44 / maxf(1.0, _icon.get_width())
			pic.position = Vector3(-w * 0.5 + 0.22 + icon_w * 0.5, 0, 0)
			pic.shaded = true
			pic.double_sided = false
			pic.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			face.add_child(pic)
		var l := Label3D.new()
		l.text = _title  # (the Label3D translates it itself)
		l.font = UiStyle.TITLE_FONT
		l.font_size = FONT_SIZE
		l.pixel_size = PIXEL
		l.modulate = look[2]
		l.outline_size = 0
		l.shaded = true
		l.double_sided = false
		l.position = Vector3(icon_w * 0.5, -0.01, 0)
		face.add_child(l)
		_labels.append(l)


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


static func _lamp_mat(lit: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.92, 0.42, 0.26) if not lit else LANTERN
	m.roughness = 0.7
	if lit:
		m.emission_enabled = true
		m.emission = LANTERN
		m.emission_energy_multiplier = 2.4
	return m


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


## Onto the model's roof: its feet on the ridge (the model's top), running along the ridge (the longer way), sized to it.
func fit_over(model: Node3D, _lift: float = 0.0) -> void:
	var top: float = 1.5
	var inv: Transform3D = model.global_transform.affine_inverse()
	var found := false
	var box := AABB()
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or self.is_ancestor_of(n) or n.name == "Contact":
			continue
		var b: AABB = inv * mi.global_transform * mi.get_aabb()
		top = b.end.y if not found else maxf(top, b.end.y)
		box = b if not found else box.merge(b)
		found = true
	var s: float = maxf(0.01, model.scale.y)
	var along_z: bool = found and box.size.z > box.size.x * 1.1
	var ridge: float = (box.size.z if along_z else box.size.x) * s if found else 3.0
	var fit: float = clampf(ridge * 0.82 / maxf(0.5, _board_w + 0.4), 0.45, 1.1)
	var centre: Vector3 = box.get_center() if found else Vector3.ZERO
	position = Vector3(centre.x, top - 0.04 / s + (_height() * 0.5 + _feet) * fit / s, centre.z)
	basis = Basis(Vector3.UP, PI / 2.0 if along_z else 0.0).scaled(Vector3.ONE * fit / s)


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
		lamp.material_override = _lamp_mat(night)
	for m: StandardMaterial3D in _board_mats:  # (lit warm by its lanterns at night)
		m.emission_enabled = night
		m.emission = Color(0.5, 0.32, 0.16)
		m.emission_energy_multiplier = 0.3
