class_name NameBanner
extends Node3D
## D675 (the owner: "all stalls, stores, restaurants, attractions and factories need a banner with their short name and
## icon on top, glowing at night, so the player knows what the building is; even the pharmacy, the land office…;
## translated"): a small lacquered plate floating over the building, facing the camera: its picture and its short name
## (translated by the Label3D itself, so it follows the language), a thin gold edge. At night it glows: a warm halo
## behind it, the name in lantern gold.

const PIXEL: float = 0.0105
const FONT_SIZE: int = 44
const PLATE := Color(0.10, 0.06, 0.05, 0.9)
const GOLD := Color(1.0, 0.82, 0.44)
const DAY_TEXT := Color(1.0, 0.95, 0.86)

var _label: Label3D
var _halo: Sprite3D
var _plate: Sprite3D
var _check: float = 0.0
var _title: String = ""
var _icon: Texture2D


static func make(title: String, icon: Texture2D) -> NameBanner:
	var b := NameBanner.new()
	b.name = "NameBanner"
	b._title = title
	b._icon = icon
	b._build(title, icon)
	return b


## The language changed: the plate made again to its name's new width.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _label != null:
		for c: Node in get_children():
			c.queue_free()
		_label = null
		_build(_title, _icon)


func _build(title: String, icon: Texture2D) -> void:
	var font: Font = UiStyle.BODY_FONT
	var text_w: float = font.get_string_size(TranslationServer.translate(title), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var icon_w: float = 64.0 if icon != null else 0.0
	var w_px: float = text_w + icon_w + 56.0
	var h_px: float = 84.0
	_halo = Sprite3D.new()
	_halo.texture = SpiritEffects.soft_disc()
	_halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_halo.modulate = Color(1.0, 0.72, 0.36, 0.0)
	_halo.pixel_size = PIXEL * w_px / 64.0 * 1.6
	_halo.shaded = false
	_halo.render_priority = 1
	_halo.position.z = -0.02
	add_child(_halo)
	_plate = Sprite3D.new()
	_plate.texture = _plate_texture()
	_plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_plate.shaded = false
	_plate.render_priority = 2
	_plate.pixel_size = PIXEL
	_plate.scale = Vector3(w_px / 256.0, h_px / 64.0, 1.0)
	add_child(_plate)
	if icon != null:
		var pic := Sprite3D.new()
		pic.texture = icon
		pic.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		pic.shaded = false
		pic.render_priority = 3
		pic.pixel_size = PIXEL * 60.0 / maxf(1.0, icon.get_width())
		pic.offset = Vector2(-(w_px * 0.5 - 20.0 - 30.0) / (60.0 / maxf(1.0, icon.get_width())), 0)
		add_child(pic)
	_label = Label3D.new()
	_label.text = title  # (the Label3D translates it itself: it follows the language)
	_label.font = font
	_label.font_size = FONT_SIZE
	_label.pixel_size = PIXEL
	_label.outline_size = 0
	_label.modulate = DAY_TEXT
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.shaded = false
	_label.render_priority = 4
	_label.offset = Vector2(icon_w * 0.5, 0)
	add_child(_label)
	_glow(_is_night())


## Over the model's top (its emblem included), a little above.
func fit_over(model: Node3D, lift: float = 0.7) -> void:
	var top: float = 1.5
	var inv: Transform3D = model.global_transform.affine_inverse()
	var found := false
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or n.is_ancestor_of(self) or self.is_ancestor_of(n):
			continue
		var b: AABB = inv * mi.global_transform * mi.get_aabb()
		top = b.end.y if not found else maxf(top, b.end.y)
		found = true
	position = Vector3(0, top + lift, 0) / maxf(0.01, model.scale.y)
	scale = Vector3.ONE / maxf(0.01, model.scale.y)  # (one size whatever the building's size)


func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0:
		return
	_check = 1.0
	_glow(_is_night())


static func _is_night() -> bool:
	return not GameState.is_day_hour(GameClock.hour())


func _glow(night: bool) -> void:
	if _label == null:
		return
	_label.modulate = GOLD if night else DAY_TEXT
	_halo.modulate.a = 0.55 if night else 0.0
	_plate.modulate = Color(1.15, 1.05, 0.95) if night else Color.WHITE


static var _plate_tex: ImageTexture


## A lacquer plate with rounded ends and a thin gold edge (256 × 64, stretched to the name's width).
static func _plate_texture() -> ImageTexture:
	if _plate_tex != null:
		return _plate_tex
	var w: int = 256
	var h: int = 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var r: float = 28.0
	for y: int in h:
		for x: int in w:
			var cx: float = clampf(x, r + 2.0, w - r - 3.0)
			var d: float = Vector2(x - cx, y - h * 0.5).length()
			var c := Color(0, 0, 0, 0)
			if d <= r:
				c = PLATE
				if d > r - 3.0:
					c = GOLD
			img.set_pixel(x, y, c)
	_plate_tex = ImageTexture.create_from_image(img)
	return _plate_tex
