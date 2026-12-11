class_name CurrencyGlyphs
extends RefCounted
## Polish-01 items 40–41 (the owner: "currencies always shown as icons, never as words; one shared price widget"):
## the coin and the 心付け (kokorozuke) pictures as two characters of the interface's fonts (private-use U+E000 and
## U+E001), added as the first fallback of the body, title and sign fonts. So any text that carries them, a label, a
## button, a card, a tooltip, a sign in the world, shows the picture at the text's own height next to the number, in
## every language, with no word. `Money.t` writes amounts this way ("◯ 120"); the pictures are the full painted icons.

const COIN: String = ""
const TIP: String = ""
const SIZE: int = 64
const PICTURES: Array[String] = ["res://assets/ui/art/items/coin.png", "res://assets/ui/art/items/kokorozuke.png"]

static var _font: FontFile


## The two pictures as a scalable bitmap font (made once).
static func font() -> FontFile:
	if _font != null:
		return _font
	var atlas := Image.create_empty(SIZE * PICTURES.size(), SIZE, false, Image.FORMAT_RGBA8)
	for i: int in PICTURES.size():
		var tex := load(PICTURES[i]) as Texture2D
		if tex == null:
			continue
		var img: Image = tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(SIZE - 4, SIZE - 4, Image.INTERPOLATE_LANCZOS)
		atlas.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(i * SIZE + 2, 2))
	var f := FontFile.new()
	f.fixed_size = SIZE
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	var at := Vector2i(SIZE, 0)
	f.set_cache_ascent(0, SIZE, SIZE * 0.82)
	f.set_cache_descent(0, SIZE, SIZE * 0.18)
	f.set_texture_image(0, at, 0, atlas)
	for i: int in PICTURES.size():
		var glyph: int = 0xE000 + i
		f.set_glyph_advance(0, SIZE, glyph, Vector2(SIZE * 1.04, 0))
		f.set_glyph_offset(0, at, glyph, Vector2(0, -SIZE * 0.86))
		f.set_glyph_size(0, at, glyph, Vector2(SIZE, SIZE))
		f.set_glyph_uv_rect(0, at, glyph, Rect2(i * SIZE, 0, SIZE, SIZE))
		f.set_glyph_texture_idx(0, at, glyph, 0)
	_font = f
	return _font


## Adds the pictures to a font (its first fallback).
static func add_to(target: Font) -> void:
	if target == null:
		return
	var fb: Array[Font] = target.fallbacks.duplicate()
	if fb.has(font()):
		return
	fb.push_front(font())
	target.fallbacks = fb
