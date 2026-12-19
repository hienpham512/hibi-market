class_name FullHeart
extends RefCounted
## D1240 (the owner: "when a customer or a citizen has full hearts, a red filled heart by the character's name"): the
## one picture for it, drawn once: a solid red heart, a darker rim and a soft light at its top left. Used by their name
## in the windows (rect) and on their name plate over the head (RarityPlate).

const RED := Color(0.89, 0.16, 0.24)
const RIM := Color(0.55, 0.06, 0.12)
const SIZE: int = 96

static var _tex: ImageTexture


static func texture() -> ImageTexture:
	if _tex != null:
		return _tex
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y: int in SIZE:
		for x: int in SIZE:
			# (the heart curve (x² + y² − 1)³ − x² y³ ≤ 0, in a box from −1.3 to 1.3, y up)
			var px: float = (x + 0.5) / SIZE * 2.6 - 1.3
			var py: float = 1.25 - (y + 0.5) / SIZE * 2.5
			var f: float = pow(px * px + py * py - 1.0, 3.0) - px * px * py * py * py
			if f > 0.02:
				continue
			var alpha: float = 1.0 if f <= 0.0 else clampf(1.0 - f / 0.02, 0.0, 1.0)  # (a soft edge)
			var rim: float = clampf(1.0 + f / 0.08, 0.0, 1.0)  # (near the edge: the darker rim)
			var c: Color = RED.lerp(RIM, rim * 0.8)
			var shine: float = clampf(1.0 - Vector2(px + 0.45, py - 0.55).length() / 0.35, 0.0, 1.0)
			c = c.lerp(Color(1.0, 0.82, 0.86), shine * 0.6)
			img.set_pixel(x, y, Color(c, alpha))
	_tex = ImageTexture.create_from_image(img)
	return _tex


## The heart as a picture for a row of words, `px` tall.
static func rect(px: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture()
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.tooltip_text = TranslationServer.translate("In your customer collection")
	return r
