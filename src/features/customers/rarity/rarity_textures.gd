class_name RarityTextures
extends RefCounted
## The rarity effects' particle shapes, painted in code (docs/vfx.md: hand-painted soft blobs, petals, leaves,
## sparkles; never hard sprites). Each is a pale greyscale image with soft edges, tinted by the particle's colour, made
## once and shared.

const SIZE: int = 64

static var _cache: Dictionary[StringName, ImageTexture] = {}


## A leaf: a pointed lens with a lighter midrib.
static func leaf() -> ImageTexture:
	return _make(&"leaf", _paint_leaf)


## A sakura petal: rounded, with the little notch at its tip.
static func petal() -> ImageTexture:
	return _make(&"petal", _paint_petal)


## A soft four-pointed sparkle with a round glowing core.
static func sparkle() -> ImageTexture:
	return _make(&"sparkle", _paint_sparkle)


## A soft ring for the idle aura on the ground (transparent in the middle).
static func ring() -> ImageTexture:
	return _make(&"ring", _paint_ring)


static func _make(key: StringName, painter: Callable) -> ImageTexture:
	if not _cache.has(key):
		var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		for y: int in SIZE:
			for x: int in SIZE:
				# -1..1 across the image, y up
				var p := Vector2((x + 0.5) / SIZE * 2.0 - 1.0, 1.0 - (y + 0.5) / SIZE * 2.0)
				image.set_pixel(x, y, painter.call(p) as Color)
		image.generate_mipmaps()
		_cache[key] = ImageTexture.create_from_image(image)
	return _cache[key]


static func _paint_leaf(p: Vector2) -> Color:
	var u: float = p.y  # along the leaf
	var half_width: float = (1.0 - u * u) * 0.42
	var edge: float = 1.0 - smoothstep(half_width - 0.1, half_width, absf(p.x + u * 0.08))
	var rib: float = 1.0 - smoothstep(0.0, 0.05, absf(p.x + u * 0.08))
	var shade: float = lerpf(0.82, 1.0, rib) * lerpf(0.9, 1.0, (u + 1.0) * 0.5)  # a little darker at the stem
	return Color(shade, shade, shade, edge * (1.0 - smoothstep(0.92, 1.0, absf(u))))


static func _paint_petal(p: Vector2) -> Color:
	# a round body, narrower toward the stem (bottom), with a notch at the top
	var q := Vector2(p.x / lerpf(0.45, 0.8, clampf((p.y + 1.0) * 0.6, 0.0, 1.0)), p.y)
	var body: float = 1.0 - smoothstep(0.82, 0.95, q.length())
	var notch: float = smoothstep(0.08, 0.2, absf(p.x) + (0.95 - p.y) * 0.9 - 0.1) if p.y > 0.55 else 1.0
	var shade: float = lerpf(0.88, 1.0, clampf(0.5 + p.y * 0.5, 0.0, 1.0))  # deeper at the base
	return Color(shade, shade, shade, body * notch)


static func _paint_sparkle(p: Vector2) -> Color:
	var r: float = p.length()
	var core: float = exp(-r * r * 14.0)
	var rays: float = exp(-absf(p.x) * 14.0) * exp(-absf(p.y) * 2.6) + exp(-absf(p.y) * 14.0) * exp(-absf(p.x) * 2.6)
	var glow: float = exp(-r * r * 6.0) * 0.55
	var a: float = clampf(core + rays * 0.8 + glow, 0.0, 1.0) * (1.0 - smoothstep(0.85, 1.0, r))
	return Color(1, 1, 1, a)


static func _paint_ring(p: Vector2) -> Color:
	var r: float = p.length()
	var band: float = exp(-pow((r - 0.78) / 0.09, 2.0))
	var fill: float = smoothstep(0.2, 0.75, r) * (1.0 - smoothstep(0.78, 0.9, r)) * 0.22
	return Color(1, 1, 1, clampf(band + fill, 0.0, 1.0) * (1.0 - smoothstep(0.94, 1.0, r)))
