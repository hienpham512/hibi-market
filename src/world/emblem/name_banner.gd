class_name NameBanner
extends Node3D
## D675 (the owner: "all stalls, stores, restaurants, attractions and factories need a banner with their short name and
## icon on top, glowing at night; even the pharmacy, the land office…; translated").
## D685 (the owner: "not the game's text UI: the banner is art; and it has two sides, both readable"): a real kanban
## standing on the building: a wooden board in a dark lacquer frame under a little tiled roof, on two posts; on each of
## its two faces the building's picture and its short name painted in ink (translated by the Label3D, so it follows the
## language). It turns with the building (never toward the camera). At night two paper lanterns at its ends glow and the
## board is lit warm.

const PIXEL: float = 0.0062
const FONT_SIZE: int = 56
const WOOD := Color(0.74, 0.58, 0.40)
const LACQUER := Color(0.16, 0.08, 0.06)
const ROOF := Color(0.24, 0.26, 0.32)
const INK := Color(0.14, 0.09, 0.07)
const LANTERN := Color(1.0, 0.62, 0.30)

var _title: String = ""
var _icon: Texture2D
var _labels: Array[Label3D] = []
var _lanterns: Array[MeshInstance3D] = []
var _board_mat: StandardMaterial3D
var _check: float = 0.0
var _night: int = -1
var _board_h: float = 0.6
var _board_w: float = 1.0


static func make(title: String, icon: Texture2D) -> NameBanner:
	var b := NameBanner.new()
	b.name = "NameBanner"
	b._title = title
	b._icon = icon
	b._build()
	return b


func _build() -> void:
	for c: Node in get_children():
		c.queue_free()
	_labels.clear()
	_lanterns.clear()
	var font: Font = UiStyle.TITLE_FONT
	var text_w: float = font.get_string_size(TranslationServer.translate(_title), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x * PIXEL
	var icon_w: float = 0.5 if _icon != null else 0.0
	var w: float = text_w + icon_w + 0.42
	_board_w = w
	var h: float = _board_h
	var d: float = 0.07
	_board_mat = _mat(WOOD)
	# (D685: two boards leaning together at the top like a tent, so each face tips up toward whoever looks from its
	# side, the camera always being above; a ridge cap where they meet, two feet at each end)
	var lean: float = deg_to_rad(24.0)
	for side: int in [1, -1]:
		var panel := Node3D.new()
		panel.rotation = Vector3(-lean, 0.0 if side > 0 else PI, 0.0)  # (its top leaning in: the face up and out)
		panel.position = Vector3(0, 0, side * (h * 0.5 * sin(lean) + d * 0.5))
		add_child(panel)
		var frame := _box_into(panel, Vector3(w + 0.12, h + 0.12, d * 0.8), Vector3(0, 0, -0.01), _mat(LACQUER))
		frame.name = "Frame"
		_box_into(panel, Vector3(w, h, d), Vector3.ZERO, _board_mat)
		var face := Node3D.new()
		face.position = Vector3(0, 0, d * 0.5 + 0.004)
		panel.add_child(face)
		if _icon != null:
			var pic := Sprite3D.new()
			pic.texture = _icon
			pic.pixel_size = 0.42 / maxf(1.0, _icon.get_width())
			pic.position = Vector3(-w * 0.5 + 0.2 + icon_w * 0.5, 0, 0)
			pic.shaded = true
			pic.double_sided = false
			pic.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			face.add_child(pic)
		var l := Label3D.new()
		l.text = _title  # (the Label3D translates it itself)
		l.font = font
		l.font_size = FONT_SIZE
		l.pixel_size = PIXEL
		l.modulate = INK
		l.outline_size = 0
		l.shaded = true
		l.double_sided = false
		l.position = Vector3(icon_w * 0.5 - 0.02, -0.01, 0)
		face.add_child(l)
		_labels.append(l)
		for x: float in [-w * 0.42, w * 0.42]:  # (its feet)
			_box_into(panel, Vector3(0.06, 0.34, 0.06), Vector3(x, -h * 0.5 - 0.17, 0), _mat(LACQUER))
	_box(Vector3(w + 0.3, 0.07, 0.16), Vector3(0, h * 0.5 * cos(lean) + 0.05, 0), _mat(ROOF))  # (the ridge cap)
	for x: float in [-w * 0.5 - 0.16, w * 0.5 + 0.16]:  # (a paper lantern hanging at each end)
		var lamp := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.11
		ball.height = 0.26
		lamp.mesh = ball
		lamp.position = Vector3(x, -0.1, 0)
		add_child(lamp)
		_lanterns.append(lamp)
	_night = -1
	_glow(_is_night())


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


func _box(size: Vector3, at: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = at
	add_child(mi)


## On the model's roof (its emblem included), its posts standing on the top, facing the building's front.
func fit_over(model: Node3D, lift: float = 0.0) -> void:
	var top: float = 1.5
	var inv: Transform3D = model.global_transform.affine_inverse()
	var found := false
	var box := AABB()
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or self.is_ancestor_of(n):
			continue
		var b: AABB = inv * mi.global_transform * mi.get_aabb()
		top = b.end.y if not found else maxf(top, b.end.y)
		box = b if not found else box.merge(b)
		found = true
	var s: float = maxf(0.01, model.scale.y)
	# (D685: never wider than the building: a small workshop's sign smaller)
	var wide: float = maxf(box.size.x, box.size.z) * s
	var fit: float = clampf(wide * 1.05 / maxf(0.5, _board_w), 0.55, 1.0) if found else 1.0
	position = Vector3(0, top + (_board_h * 0.5 + 0.7 + lift) * fit / s, 0)
	# (square to the map whatever the building's turn: from each of the camera's four corners one face is read at an
	# angle, never the board's edge; one size whatever the building's size)
	basis = model.transform.basis.orthonormalized().inverse() * Basis().scaled(Vector3.ONE * fit / s)


## The language changed: the board made again to its name's new width.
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
	if _board_mat != null:  # (lit warm by its lanterns at night)
		_board_mat.emission_enabled = night
		_board_mat.emission = Color(0.55, 0.34, 0.16)
		_board_mat.emission_energy_multiplier = 0.35
